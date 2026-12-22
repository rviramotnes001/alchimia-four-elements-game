class_name Arrow
extends Area2D
## Flecha del arco: vuela RECTA hacia donde apunta Erek (`velocity`) y solo cae cuando se le acaba el alcance
## (`max_range`). Daña al primer enemigo; en el suelo o una pared se CLAVA (solo la punta dentro) y Erek la recoge
## pasando encima (+1 flecha). Atraviesa desde abajo y de lado las plataformas que Erek también atraviesa, se mueve
## con las plataformas móviles y, si le da a una diana, se clava en ella (si nadie la recoge, vuelve al carcaj).
## Si es elemental (element != NONE) también activa lo que reacciona a ese elemento.

@export var speed: float = 230.0
@export var damage: int = 1
@export var lifetime: float = 6.0
## Píxeles que vuela recta antes de empezar a caer (el jugador lo pone según la carga).
@export var max_range: float = 364.0
## Caída cuando ya se acabó el alcance.
@export var fall_gravity: float = 700.0
## Segundos que la flecha clavada se queda en el mundo antes de desvanecerse.
@export var stuck_time: float = 25.0
## Segundos clavada en una diana antes de volver sola al carcaj.
@export var target_return_time: float = 12.0

## Flecha normal: 22x7, a tamaño final.
const NORMAL_TEXTURE := preload("res://art/Player/Weapons/arrows/normal_px.png")
## Flechas de elemento: 4 filas en el orden de Elements.Type (agua, tierra, fuego, aire) x 4 cuadros de vuelo.
## Celdas de 32x16 con la misma flecha normal en x 8-29, y 4-10; lo demás es el efecto.
const ELEMENT_SHEET := preload("res://art/Player/Weapons/arrows/elements_sheet.png")
const CELL := Vector2i(32, 16)
const BODY_X := 8
const BODY_CENTER := Vector2(19.0, 7.5)
const FLY_FPS := 12.0
const TIP := 10.5  # del centro del dibujo a la punta
const DEPTH := 4.0  # cuánto de la punta queda dentro de la roca (no se dibuja)
const WORLD_MASK := 1
const PLAYER_MASK := 2

var direction: int = 1
## Velocidad inicial (la pone el jugador según apunte y carga). Si queda en cero, sale recta con `speed`.
var velocity := Vector2.ZERO
## Desde dónde se revisa el siguiente tramo. Al disparar es el cuerpo de Erek (pegado a un muro, la flecha no nace
## dentro de él); después, la punta en el cuadro anterior.
var origin := Vector2.INF
var element: int = Elements.NONE
var _anim := 0.0
var _tip_hidden := false
var _travelled := 0.0
var _age := 0.0
var _stuck := false
var _stuck_age := 0.0
var _spent := false  # se soltó de donde estaba clavada: cae sin hacer daño
var _done := false  # ya golpeó, la recogieron o se está desvaneciendo
var _in_target := false
var _anchor: Node2D
var _anchor_offset := Vector2.ZERO
var _anchor_shape: Node


func _ready() -> void:
	process_physics_priority = 10  # después de las plataformas, para moverse con ellas sin retraso
	if velocity == Vector2.ZERO:
		velocity = Vector2(speed * direction, 0.0)
	direction = 1 if velocity.x >= 0.0 else -1
	rotation = velocity.angle()  # el dibujo mira a la derecha: se gira con el vuelo (sin voltear)
	var spr := $Sprite as Sprite2D
	spr.texture = NORMAL_TEXTURE if element == Elements.NONE else ELEMENT_SHEET
	spr.scale = Vector2.ONE
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.flip_v = velocity.x < 0.0  # hacia la izquierda queda girada 180°: así la luz sigue viniendo de arriba
	_update_sprite()
	area_entered.connect(_on_area_entered)
	body_entered.connect(_try_pickup)
	# Evita que la interpolación de física dibuje el primer cuadro con la escala/posición anteriores.
	reset_physics_interpolation()
	$Sprite.reset_physics_interpolation()


func _process(delta: float) -> void:
	if element != Elements.NONE:
		_anim += delta
		_update_sprite()


func _physics_process(delta: float) -> void:
	if _done:
		return
	if _stuck:
		_stay_stuck(delta)
		return
	_age += delta
	if _age > lifetime:
		queue_free()  # se fue fuera del mapa sin tocar nada
		return
	if _spent or _travelled >= max_range:
		velocity.y += fall_gravity * delta
	var step := velocity * delta
	var dir := velocity.normalized()
	# Desde donde estaba la punta el cuadro anterior: si se midiera con el giro nuevo, al caer podría saltarse el suelo.
	var from := origin if origin != Vector2.INF else global_position
	var tip := global_position + step + dir * TIP
	var hit := trace(get_world_2d().direct_space_state, from, tip)
	origin = tip
	if not hit.is_empty():
		_stick(hit, dir)
		return
	global_position += step
	_travelled += step.length()
	rotation = dir.angle()


# ------------------------------------------------------------- Choque con el mundo

## Primer punto sólido entre `from` y `to` (vacío si no hay). Ignora las plataformas de un solo sentido salvo por
## arriba. La usa también la guía de puntería, así la guía y la flecha siempre coinciden.
static func trace(space: PhysicsDirectSpaceState2D, from: Vector2, to: Vector2) -> Dictionary:
	var dir := (to - from).normalized()
	var query := PhysicsRayQueryParameters2D.create(from, to, WORLD_MASK)
	for i in 24:
		var hit := space.intersect_ray(query)
		if hit.is_empty() or not _passes(hit):
			return hit
		var next: Vector2 = hit["position"] + dir * 0.5
		if (to - next).dot(dir) <= 0.0:
			break
		query.from = next
	return {}


static func _passes(hit: Dictionary) -> bool:
	var normal: Vector2 = hit["normal"]
	if normal.y < -0.5:
		return false  # le pegó por arriba: siempre se clava
	var body: Object = hit["collider"]
	if body is TileMapLayer:
		var layer := body as TileMapLayer
		var cell := layer.local_to_map(layer.to_local(hit["position"] - normal))
		var data := layer.get_cell_tile_data(cell)
		if data == null:
			return false
		var one_way := false
		for l in layer.tile_set.get_physics_layers_count():
			for p in data.get_collision_polygons_count(l):
				if not data.is_collision_polygon_one_way(l, p):
					return false
				one_way = true
		return one_way
	if body is CollisionObject2D:
		var obj := body as CollisionObject2D
		return obj.is_shape_owner_one_way_collision_enabled(obj.shape_find_owner(hit["shape"]))
	return false


# ------------------------------------------------------------- Golpes

func _on_area_entered(area: Area2D) -> void:
	# Recién clavada todavía puede golpear: un enemigo o una diana pegados al muro se tocan en el mismo cuadro.
	if _done or _spent or (_stuck and _stuck_age > 0.05):
		return
	var target := area.get_parent()
	if target == null or Usable.is_hit_blocked(target):
		return  # las piezas de puzzle (palancas, válvulas, runas...) se usan con E; la flecha pasa de largo
	var hit := false
	var passes_through := false
	if target.has_method("take_damage"):
		target.take_damage(damage, global_position.x - signf(velocity.x) * 10.0)
		hit = true
	if element != Elements.NONE and target.has_method("on_element_hit"):
		target.on_element_hit(element, self)
		hit = true
		passes_through = not target.has_method("take_damage")
	if element == Elements.NONE and target.has_method("on_plain_hit"):
		target.on_plain_hit(self)
		hit = true
		passes_through = not target.has_method("take_damage")
	if element == Elements.Type.WATER and target.has_method("push"):
		target.push(direction, 90.0)
	if target is WaterSwitch and (target as WaterSwitch).arrow_only:
		_stick_in_target(target as Node2D)
		return
	# Los objetos del escenario (árbol con fruta, runas...) reaccionan pero no frenan la flecha: si hay un enemigo
	# detrás, también lo alcanza. Solo se consume al dañar algo.
	if hit and not passes_through:
		_done = true
		queue_free()


## Le dio a una diana: se clava en ella (en el símbolo o en la palanca, según la altura) y Erek la puede recoger.
func _stick_in_target(target: Node2D) -> void:
	_in_target = true
	if _stuck:
		return  # ya quedó en el muro de atrás en este mismo cuadro
	var dir := velocity.normalized()
	var tip := global_position + dir * TIP
	# Avanza sobre su propia línea hasta el centro de la diana.
	var shift := 8.0
	if absf(dir.x) > 0.35:
		shift = clampf((target.global_position.x - tip.x) / dir.x, -16.0, 16.0)
	tip += dir * shift
	# Entre la palanca y el símbolo no hay dibujo (y arriba del símbolo tampoco): se acomoda al símbolo.
	var h := tip.y - target.global_position.y
	if h < -33.0:
		tip.y = target.global_position.y + clampf(h, -47.0, -41.0)
	_embed(tip, dir, target, null)


## Nadie la recogió de la diana: regresa sola al carcaj, así un puzzle alto nunca lo deja sin flechas.
func _return_to_quiver() -> void:
	_done = true
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or not player.has_method("add_arrows"):
		queue_free()
		return
	_show_tip(true)
	var start := global_position
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(player):
			global_position = start.lerp(player.global_position + Vector2(0, -14), t)
			rotation += 0.35, 0.0, 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(player):
			player.add_arrows(1)
			AudioManager.play_sfx(&"arrow_shoot", -16.0, 0.1)
		queue_free())


# ------------------------------------------------------------- Clavada

## Se clava donde chocó, solo con la punta dentro, y se vuelve recogible.
func _stick(hit: Dictionary, dir: Vector2) -> void:
	var holder: Node = null
	if hit["collider"] is CollisionObject2D:
		var obj := hit["collider"] as CollisionObject2D
		holder = obj.shape_owner_get_owner(obj.shape_find_owner(hit["shape"])) as Node
	_embed(hit["position"] + dir * DEPTH, dir, hit["collider"] as Node2D, holder)


## Deja la flecha fija con la punta en `tip`, sujeta a `anchor` (se mueve con él; cae si `holder` se desactiva).
func _embed(tip: Vector2, dir: Vector2, anchor: Node2D, holder: Node) -> void:
	_stuck = true
	_stuck_age = 0.0
	global_position = tip - dir * TIP
	rotation = dir.angle()
	_show_tip(false)
	_anchor = anchor
	_anchor_shape = holder
	if _anchor != null:
		_anchor_offset = _anchor.to_local(global_position)
	# Zona de recoger más generosa que la punta.
	var shape := RectangleShape2D.new()
	shape.size = Vector2(22, 12)
	$CollisionShape2D.set_deferred("shape", shape)
	$CollisionShape2D.set_deferred("position", Vector2.ZERO)
	AudioManager.play_sfx_at(&"rune_hit", global_position, -14.0, 0.15)
	var rest := rotation
	var tw := create_tween()
	tw.tween_property(self, "rotation", rest + 0.06, 0.05)
	tw.tween_property(self, "rotation", rest - 0.04, 0.05)
	tw.tween_property(self, "rotation", rest, 0.05)


func _stay_stuck(delta: float) -> void:
	_stuck_age += delta
	if _stuck_age > 0.05 and collision_mask != PLAYER_MASK:
		collision_mask = PLAYER_MASK  # desde ahora solo "ve" al jugador
	# Lo que la sostenía desapareció (plataforma que cae, reja que se abre): se suelta y cae.
	if not is_instance_valid(_anchor) or (_anchor_shape is CollisionShape2D and (_anchor_shape as CollisionShape2D).disabled):
		_drop()
		return
	if not (_anchor is TileMapLayer):
		global_position = _anchor.to_global(_anchor_offset)
	if _in_target and _stuck_age > target_return_time:
		_return_to_quiver()
		return
	if _stuck_age > stuck_time:
		_done = true
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.6)
		tw.tween_callback(queue_free)
		return
	for b in get_overlapping_bodies():
		_try_pickup(b)


func _drop() -> void:
	_stuck = false
	_spent = true
	_age = 0.0
	_anchor = null
	collision_mask = PLAYER_MASK
	velocity = Vector2(cos(rotation) * 6.0, 10.0)
	origin = Vector2.INF
	_show_tip(true)


func _show_tip(value: bool) -> void:
	_tip_hidden = not value
	_update_sprite()


## Elige qué parte del dibujo se ve. Clavada: sin la punta (queda dentro de la roca) ni la estela del elemento.
func _update_sprite() -> void:
	var spr := $Sprite as Sprite2D
	var cut := DEPTH if _tip_hidden else 0.0
	var size := NORMAL_TEXTURE.get_size()
	spr.region_enabled = true
	if element == Elements.NONE:
		spr.region_rect = Rect2(0, 0, size.x - cut, size.y)
		spr.offset = Vector2(-cut * 0.5, 0.0)
		return
	var x0 := float(BODY_X) if _tip_hidden else 0.0
	var x1 := BODY_X + size.x - cut if _tip_hidden else float(CELL.x)
	var cell := Vector2(int(_anim * FLY_FPS) % 4, clampi(element, 0, 3)) * Vector2(CELL)
	spr.region_rect = Rect2(cell.x + x0, cell.y, x1 - x0, CELL.y)
	var y := CELL.y * 0.5 - BODY_CENTER.y
	spr.offset = Vector2((x0 + x1) * 0.5 - BODY_CENTER.x, -y if spr.flip_v else y)


func _try_pickup(body: Node) -> void:
	if _done or not (_stuck or _spent) or not body.has_method("add_arrows"):
		return
	if not body.add_arrows(1):
		return  # carcaj lleno: se queda clavada
	_done = true
	AudioManager.play_sfx(&"arrow_shoot", -16.0, 0.1)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(self, "global_position", (body as Node2D).global_position + Vector2(0, -14), 0.12)
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.chain().tween_callback(queue_free)
