class_name Pickup
extends CharacterBody2D
## Objeto recogible que sueltan los enemigos: monedas, comida (recupera vida) y esencias.
## Salta al aparecer, cae al suelo, flota un poco y se va hacia el jugador si pasa cerca
## (monedas y esencias). Desaparece solo tras un rato (parpadea antes).
## Se crea con Pickup.spawn(...) o Pickup.roll_loot(...).

## Esencia que sueltan los enemigos en el capítulo actual (0 = agua/azul, Capítulo 1).
## Esencia de alquimia (sin elemento): la del Capítulo 1. Las de los 4 elementos (0-3) llegan con cada elemento;
## así nada del camino pide el Agua antes de tenerla (decidido por el creador, 14 dic).
const ALCHEMY_ESSENCE := 4
const CHAPTER_ESSENCE := ALCHEMY_ESSENCE
enum Kind { COIN, HEART, ESSENCE, ARROW, KEY, POTION }

const COIN_TEXTURES := {
	1: "res://art/UI/hud/coin.png",   # moneda nueva (12x12); bronce y plata se distinguen por tinte
	5: "res://art/UI/hud/coin.png",
	10: "res://art/UI/hud/coin.png",
}
const FOOD_TEXTURES := {
	2: "res://art/Collectibles/Apple.png",    # valor = medios corazones que cura
	1: "res://art/Collectibles/Banana.png",
}
## Esencia por color (el orden coincide con Elements.Type: agua, tierra, fuego, aire).
const ESSENCE_TEXTURES := [
	"res://art/UI/hud/essence_agua.png",
	"res://art/UI/hud/essence_tierra.png",
	"res://art/UI/hud/essence_fuego.png",
	"res://art/UI/hud/essence_aire.png",
	"res://art/UI/hud/essence_alquimia.png",
]

## Brillo de cada esencia (agua, tierra, fuego, aire): suave y del color del elemento.
const ESSENCE_GLOW := [Color(0.35, 0.7, 1.0), Color(0.45, 0.9, 0.35), Color(1.0, 0.5, 0.2), Color(0.75, 0.6, 1.0), Color(1.0, 0.8, 0.35)]

## Brillo de las monedas según su valor (bronce, plata, oro): más sutil que el de las esencias.
const COIN_GLOW := {1: Color(1.0, 0.65, 0.35), 5: Color(0.8, 0.9, 1.0), 10: Color(1.0, 0.85, 0.4)}

## Carcaj con flechas (26x32 px): se ve claro a qué objeto es.
const ARROW_TEXTURE := "res://art/Collectibles/arrow_bundle.png"  # 20x26, a tamaño final
## Rebotes al caer, restitución de cada uno y altura a la que flota al quedarse quieto (px).
const MAX_BOUNCES := 3
const BOUNCE_FACTOR := 0.5
const HOVER_HEIGHT := 5.0
const GRAVITY := 700.0
const LIFETIME := 14.0
const BLINK_TIME := 3.0
const MAGNET_RANGE := 42.0
const MAGNET_SPEED := 170.0
## Tamaño en el mundo respecto al dibujo original (los iconos son grandes para el HUD).
const WORLD_SCALE := 0.6

@export var kind: int = Kind.COIN
## Moneda: valor (1, 5, 10). Comida: medios corazones. Esencia: índice del elemento (0-3).
@export var value: int = 1
## Fijo en la sala (no desaparece solo): para flechas colocadas a mano.
@export var persistent := false
## Llave: id de KeyDB (qué cofre abre).
@export var key_id := "silver"
## Objeto importante (llave, pieza de puzzle, mejora...): al RECOGERLO, venga de donde venga, Erek lo levanta con
## el efecto ItemGet. Nunca desaparece solo y, si Erek sale de la sala sin recogerlo, se le da igual.
## Las llaves y la poción de vida máxima ya lo son siempre; para objetos nuevos basta poner important = true.
@export var important := false
## Nombre que sale en el globo al recogerlo (clave de texts.csv o texto). Las llaves usan su nombre de KeyDB.
@export var item_name := ""
## Una línea de qué hace, para el cartel (clave de texts.csv o texto).
@export var item_desc := ""

var _age := 0.0
var _bounces := 0
var _collected := false
var _hover := 0.0
var _glow: Sprite2D
static var _last_full_msg := -10.0
var _sprite: Sprite2D
var _grab: Area2D


## Crea un recogible en `pos` con un saltito.
static func spawn(parent: Node, pos: Vector2, p_kind: int, p_value: int = 1, p_key_id := "") -> Pickup:
	var p := Pickup.new()
	p.kind = p_kind
	p.value = p_value
	if p_key_id != "":
		p.key_id = p_key_id  # antes de entrar al árbol: el dibujo y el color de la llave se eligen en _ready
	# Se agrega en diferido: muchas veces se suelta dentro de un golpe (señal de colisión) y crear cuerpos ahí da
	# error ("Can't change this state while flushing queries"). top_level: la posición ya es la del mundo.
	p.top_level = true
	p.position = pos
	parent.add_child.call_deferred(p)
	p.velocity = Vector2(randf_range(-55.0, 55.0), randf_range(-190.0, -140.0))
	return p


## Tira los dados de un botín: devuelve true si soltó algo.
## Los pesos reparten entre moneda, comida y esencia.
static func roll_loot(parent: Node, pos: Vector2, chance: float, w_coin: float, w_heart: float,
		w_essence: float, count := Vector2i(1, 2)) -> bool:
	if randf() > chance:
		return false
	var total := w_coin + w_heart + w_essence
	if total <= 0.0:
		return false
	for i in randi_range(count.x, count.y):
		var r := randf() * total
		if r < w_coin:
			var c := randf()
			spawn(parent, pos, Kind.COIN, 1 if c < 0.7 else (5 if c < 0.95 else 10))
		elif r < w_coin + w_heart:
			spawn(parent, pos, Kind.HEART, 2 if randf() < 0.5 else 1)
		else:
			spawn(parent, pos, Kind.ESSENCE, CHAPTER_ESSENCE)
	return true


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(6, 6)
	shape.position = Vector2(0, -3)
	add_child(shape)

	_sprite = Sprite2D.new()
	_sprite.texture = load(_texture_path())
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sc := 0.8 if kind == Kind.KEY or kind == Kind.POTION else WORLD_SCALE
	if kind == Kind.ESSENCE or kind == Kind.COIN or kind == Kind.ARROW:
		sc = 1.0  # arte hecho a tamaño final (esencias, monedas y paquete de flechas): sin escalar
	_sprite.scale = Vector2.ONE * sc
	if kind == Kind.COIN:
		_sprite.modulate = {1: Color(1.0, 0.72, 0.55), 5: Color(0.82, 0.92, 1.0)}.get(value, Color.WHITE)
	if kind == Kind.KEY:
		_sprite.modulate = KeyDB.tint(key_id, 0.45)
	var h := _sprite.texture.get_height() * sc
	_sprite.position = Vector2(0, -h / 2.0 - 2.0)
	_sprite.z_index = 3
	add_child(_sprite)

	if kind == Kind.ARROW or kind == Kind.KEY or kind == Kind.POTION:
		_make_glow()
	elif kind == Kind.ESSENCE:
		_make_glow(ESSENCE_GLOW[clampi(value, 0, 4)], 1.15, 0.6)
	elif kind == Kind.COIN:
		_make_glow(COIN_GLOW.get(value, COIN_GLOW[1]), 1.0, 0.5)
	if persistent:
		_snap_to_ground()
	_grab = Area2D.new()
	_grab.collision_layer = 0
	_grab.collision_mask = 2
	var gs := CollisionShape2D.new()
	gs.shape = CircleShape2D.new()
	(gs.shape as CircleShape2D).radius = 11.0
	gs.position = Vector2(0, -8)
	_grab.add_child(gs)
	add_child(_grab)


func _texture_path() -> String:
	match kind:
		Kind.HEART:
			return FOOD_TEXTURES.get(value, FOOD_TEXTURES[1])
		Kind.ESSENCE:
			return ESSENCE_TEXTURES[clampi(value, 0, 4)]
		Kind.ARROW:
			return ARROW_TEXTURE
		Kind.KEY:
			return KeyDB.texture_path(key_id)
		Kind.POTION:
			return "res://art/Collectibles/Max Health Poision.png" if value == 1 else "res://art/Collectibles/Health Poision.png"
	return COIN_TEXTURES.get(value, COIN_TEXTURES[1])


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_age += delta
	if persistent:
		_persistent_tick()
		return
	if global_position.y > 4000.0:
		queue_free()  # cayó fuera del mundo
		return
	if _age >= LIFETIME and not persistent and not is_important():
		queue_free()
		return
	if _age > LIFETIME - BLINK_TIME and not persistent and not is_important():
		_sprite.visible = int(_age * 12.0) % 2 == 0

	var player := get_tree().get_first_node_in_group("player") as Node2D
	var magnet := false
	if player and kind != Kind.HEART and _age > 0.35 and not _quiver_full(player):
		var to := player.global_position + Vector2(0, -12) - global_position
		if to.length() < MAGNET_RANGE:
			magnet = true
			velocity = to.normalized() * MAGNET_SPEED
	if not magnet:
		velocity.y += GRAVITY * delta
		velocity.x = move_toward(velocity.x, 0.0, 60.0 * delta)
	var was_air := not is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	# Rebota al caer (cada rebote más bajo) y luego queda flotando un poco sobre el suelo.
	if not magnet and is_on_floor() and was_air and _bounces < MAX_BOUNCES and fall_speed > 50.0:
		_bounces += 1
		velocity.y = -fall_speed * BOUNCE_FACTOR
	if is_on_floor() and _bounces >= MAX_BOUNCES or (is_on_floor() and fall_speed <= 50.0):
		_hover = move_toward(_hover, HOVER_HEIGHT, 30.0 * delta)
		_sprite.offset.y = -_hover + sin(_age * 4.0) * 1.2
	_sync_glow()

	if _age > 0.25:
		for body in _grab.get_overlapping_bodies():
			if body.is_in_group("player") and _try_collect(body):
				return


## Las pilas colocadas a mano no se mueven (ni caen ni se imantan): solo esperan a que las recojas.
func _persistent_tick() -> void:
	# Flota sobre el suelo con un vaivén suave, como los demás recogibles.
	_hover = move_toward(_hover, HOVER_HEIGHT, 30.0 * get_physics_process_delta_time())
	_sprite.offset.y = -_hover + sin(_age * 4.0) * 1.2
	_sync_glow()
	if _age < 0.25 or _grab == null:
		return
	for body in _grab.get_overlapping_bodies():
		if body.is_in_group("player") and _try_collect(body):
			return


## Con el carcaj lleno la flecha no se imanta (si no, se quedaría pegada al jugador).
func _quiver_full(player: Node) -> bool:
	return kind == Kind.ARROW and player.arrows >= player.max_arrows


## Las colocadas a mano buscan el suelo bajo ellas (por si el diseño de la sala cambió).
## Brillo suave dorado detrás del carcaj, para que se note que es un objeto recogible.
func _make_glow(color := Color(1.0, 0.85, 0.45), glow_scale := 1.6, strength := 0.9) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(color.r, color.g, color.b, strength))
	gradient.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	_glow = Sprite2D.new()
	_glow.texture = tex
	_glow.scale = Vector2.ONE * glow_scale
	_glow.z_index = 2
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	add_child(_glow)
	var tw := create_tween().set_loops()
	tw.tween_property(_glow, "modulate:a", 0.45, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_glow, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)


func _sync_glow() -> void:
	if _glow:
		_glow.position = _sprite.position + _sprite.offset


func _snap_to_ground() -> void:
	for i in 3:  # el suelo de la sala tarda unos cuadros en registrarse en la física
		if not is_inside_tree():
			return
		await get_tree().physics_frame
	if not is_inside_tree():
		return  # la sala se cambió mientras esperaba (p. ej. F6 sobre una sala suelta)
	# Si quedó colocado DENTRO del suelo, el rayo empezaba dentro de una baldosa, la ignoraba y se pegaba a la de
	# abajo (las flechas de A1 salían 32 px hundidas). Primero se sube hasta salir de la roca.
	var space := get_world_2d().direct_space_state
	var start := global_position + Vector2(0, -6)
	var pq := PhysicsPointQueryParameters2D.new()
	pq.collision_mask = 1
	for k in 8:
		pq.position = start
		if space.intersect_point(pq, 1).is_empty():
			break
		start.y -= 16.0
	var query := PhysicsRayQueryParameters2D.create(start, start + Vector2(0, 40), 1)
	var hit := space.intersect_ray(query)
	if hit:
		global_position = hit.position
	else:
		push_warning("Pickup '%s': no hay suelo bajo su posición." % name)


## Aviso arriba de la pantalla cuando el carcaj está lleno (como máximo uno cada 3 s).
func _notify_full() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_full_msg < 3.0:
		return
	_last_full_msg = now
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("show_toast"):
		world.show_toast(tr("ARROWS_FULL"))


func _try_collect(player: Node) -> bool:
	match kind:
		Kind.COIN:
			player.add_coins(value)
		Kind.ESSENCE:
			player.add_essence(value)
		Kind.ARROW:
			if not player.add_arrows(value):
				_notify_full()
				return false  # carcaj lleno: se queda en el suelo
		Kind.HEART:
			if player.health >= player.max_health:
				return false  # con la vida llena se queda en el suelo por si la necesitas
			player.heal(value)
		Kind.KEY:
			_give_key()
		Kind.POTION:
			if value == 1:
				_give_max_potion(player)
			else:
				player.add_consumable("potion")  # se guarda en el inventario (y se equipa si no llevas otro)
				var w2 := get_tree().get_first_node_in_group("world")
				if w2 != null and w2.has_method("show_toast"):
					w2.show_toast(ConsumableDB.item_name("potion"))
	_collected = true
	var first := _first_time_flag()
	if first != "":
		# Primera vez que Erek recoge este tipo de objeto: lo levanta y el cartel explica para qué sirve.
		_mark_first(first)
		ItemGet.play(player as Player, _sprite.texture, _first_name(), _first_color(), _first_desc())
		queue_free()
		return true
	if is_important():
		# Lo levanta sobre la cabeza (rayos, chispas y nombre en un globo); el recogible desaparece al instante.
		ItemGet.play(player as Player, _sprite.texture, _display_name(), _display_color(), _display_desc())
		queue_free()
		return true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_sprite, "position:y", _sprite.position.y - 10.0, 0.18)
	tw.tween_property(_sprite, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(queue_free)
	return true


# ---------------------------------------------------------------- Primera vez (esencia, poción)

## Bandera de "primera vez" de este recogible ("" si no aplica o ya se mostró). Una sola por tipo de objeto, así
## que si caen varias esencias juntas el cartel sale una sola vez.
func _first_time_flag() -> String:
	var f := ""
	if kind == Kind.ESSENCE:
		f = "first:essence"
	elif kind == Kind.POTION and value != 1:
		f = "first:potion"
	if f == "" or not is_inside_tree():
		return ""
	var w := get_tree().get_first_node_in_group("world")
	if w == null or bool(w.get_flag(f, false)):
		return ""
	return f


func _mark_first(flag: String) -> void:
	var w := get_tree().get_first_node_in_group("world")
	if w != null:
		w.set_flag(flag, true)


func _first_name() -> String:
	if kind == Kind.ESSENCE:
		return tr("ITEM_ESSENCE")
	return ConsumableDB.item_name("potion")


func _first_desc() -> String:
	return tr("ITEMDESC_ESSENCE") if kind == Kind.ESSENCE else tr("ITEMDESC_POTION")


func _first_color() -> Color:
	if kind == Kind.ESSENCE:
		return ESSENCE_GLOW[clampi(value, 0, 4)]
	return Color(0.95, 0.35, 0.45)


# ---------------------------------------------------------------- Objetos importantes

func is_important() -> bool:
	return important or kind == Kind.KEY or (kind == Kind.POTION and value == 1)


func _display_name() -> String:
	if kind == Kind.KEY:
		return KeyDB.key_name(key_id)
	if kind == Kind.POTION and value == 1:
		return tr("ITEM_MAXPOTION")
	return tr(item_name) if item_name != "" else ""


## Una línea de qué hace (cartel del objeto importante).
func _display_desc() -> String:
	if kind == Kind.KEY:
		return tr("ITEMDESC_KEY")
	if kind == Kind.POTION and value == 1:
		return tr("ITEMDESC_MAXPOTION")
	return tr(item_desc) if item_desc != "" else ""


func _display_color() -> Color:
	if kind == Kind.KEY:
		return KeyDB.color(key_id)
	if kind == Kind.POTION and value == 1:
		return Color(1.0, 0.45, 0.5)
	return Color(1.0, 0.9, 0.6)


func _give_key() -> void:
	var w := get_tree().get_first_node_in_group("world") if is_inside_tree() else null
	if w != null:
		var k := KeyDB.flag(key_id)
		w.set_flag(k, int(w.get_flag(k, 0)) + 1)


func _give_max_potion(player: Node) -> void:
	player.max_health += 2 * Player.HP_UNIT
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)


## Si la sala se descarga con un objeto importante sin recoger (Erek salió antes), se le da igual: nunca se pierde.
func _exit_tree() -> void:
	if _collected or not is_important() or Engine.is_editor_hint():
		return
	_collected = true
	match kind:
		Kind.KEY:
			_give_key()
		Kind.POTION:
			var p := get_tree().get_first_node_in_group("player") if is_inside_tree() else null
			if p != null:
				_give_max_potion(p)
