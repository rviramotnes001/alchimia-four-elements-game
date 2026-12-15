@tool
class_name MovingPlatform
extends TileMapLayer
## Plataforma móvil con las 3 plataformas flotantes de "Most Cave.png" (chica 2 tiles, mediana 4, grande 6).
## `width_tiles` elige la pieza: <=2 chica, <=4 mediana, más grande. Se atraviesan desde abajo.
##
## Cómo usarla: instancia scenes/moving_platform.tscn en una sala y ajusta en el Inspector:
##   - width_tiles: ancho en tiles (16 px cada uno).
##   - travel: hasta dónde llega, relativo al punto de partida, en px (ej. (128, 0) horizontal, (0, -64) sube).
##   - speed / pause: velocidad (px/s) y espera en cada extremo (s).
##   - start_phase: de 0 a 1, para que varias plataformas no vayan sincronizadas.
## El origen del nodo es la esquina superior izquierda de la plataforma; la superficie está en su Y.
## Los tiles de isla no traen colisión (las salas fijas usan un cuerpo aparte), así que aquí un
## AnimatableBody2D de un solo sentido, hijo de la capa, se mueve con ella y lleva al jugador encima.

const FOREST_TILESET := preload("res://tiles/forest_tileset.tres")
const TERRAIN_SET := 0
const TERRAIN_ISLAND := 1  # "Small Grass"

@export_range(2, 12) var width_tiles: int = 3:
	set(value):
		width_tiles = value
		if is_node_ready():
			_paint()
			_build_body()
@export var travel: Vector2 = Vector2(96, 0):
	set(value):
		travel = value
		queue_redraw()
@export var speed: float = 40.0
@export var pause: float = 0.6
@export_range(0.0, 1.0) var start_phase: float = 0.0
## Plataforma que cae: se quieta en su sitio; al pisarla parpadea y desaparece, y vuelve a los pocos segundos.
@export var crumble: bool = false
@export var crumble_delay: float = 0.6
@export var crumble_respawn: float = 3.0

var _crumbling := false

var _origin := Vector2.ZERO
var _time := 0.0


func _ready() -> void:
	z_index = 2  # delante del jugador, igual que las islas fijas (al saltar desde abajo queda oculto tras ellas)
	if tile_set == null:
		tile_set = FOREST_TILESET
	use_kinematic_bodies = false
	_paint()
	_build_body()
	if Engine.is_editor_hint():
		return
	_origin = position
	_time = start_phase * _cycle()
	if crumble:
		_build_crumble_sensor()


func _build_crumble_sensor() -> void:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2  # jugador
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(_piece().size.x - 4, 4)
	cs.shape = r
	cs.position = Vector2(_piece().size.x * 0.5, -3)
	a.add_child(cs)
	add_child(a)
	a.body_entered.connect(func(b: Node) -> void:
		if b is Player and not _crumbling:
			_crumble())


func _crumble() -> void:
	_crumbling = true
	var spr := get_node_or_null("Art") as Sprite2D
	var tw := create_tween()
	for i in 4:
		tw.tween_property(spr, "modulate:a", 0.45, crumble_delay / 8.0)
		tw.tween_property(spr, "modulate:a", 1.0, crumble_delay / 8.0)
	tw.tween_callback(_set_solid.bind(false))
	tw.tween_property(spr, "modulate:a", 0.0, 0.2)
	tw.tween_interval(crumble_respawn)
	tw.tween_callback(_set_solid.bind(true))
	tw.tween_property(spr, "modulate:a", 1.0, 0.3)
	tw.tween_callback(func() -> void: _crumbling = false)


func _set_solid(value: bool) -> void:
	var body := get_node_or_null("Body")
	if body and body.get_child_count() > 0:
		(body.get_child(0) as CollisionShape2D).set_deferred("disabled", not value)


func _build_body() -> void:
	var old := get_node_or_null("Body")
	if old:
		old.free()
	if Engine.is_editor_hint():
		return
	var body := AnimatableBody2D.new()
	body.name = "Body"
	body.sync_to_physics = false
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(_piece().size.x, 12)  # 12 px de grueso: con 6 Erek las atravesaba al caer rápido
	cs.shape = rect
	cs.one_way_collision = true
	cs.position = Vector2(_piece().size.x * 0.5, 6)
	body.add_child(cs)
	add_child(body)


## [región en Most Cave.png, ancho de la pieza]. La superficie (pasto) queda en la Y del nodo.
const PIECES := [Rect2i(161, 254, 31, 27), Rect2i(0, 253, 64, 34), Rect2i(65, 254, 95, 34)]
const SURFACE_INSET := 2  # px de la pieza por encima de la superficie caminable


func _piece() -> Rect2i:
	return PIECES[0] if width_tiles <= 2 else (PIECES[1] if width_tiles <= 4 else PIECES[2])


func _paint() -> void:
	clear()
	var old := get_node_or_null("Art")
	if old:
		old.free()
	var at := AtlasTexture.new()
	at.atlas = load("res://art/Tiles/Forest/Most Cave.png") as Texture2D
	at.region = Rect2(_piece())
	var spr := Sprite2D.new()
	spr.name = "Art"
	spr.texture = at
	spr.centered = false
	spr.position = Vector2(0, -SURFACE_INSET)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(spr)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if crumble:
		return
	_time += delta
	position = _origin + travel * _progress()


func _duration() -> float:
	return maxf(travel.length() / maxf(speed, 1.0), 0.01)


func _cycle() -> float:
	return 2.0 * (_duration() + pause)


## 0 = en el punto de partida, 1 = en el extremo. Espera en cada extremo y acelera/frena suave.
func _progress() -> float:
	var t := fposmod(_time, _cycle())
	var dur := _duration()
	if t < pause:
		return 0.0
	if t < pause + dur:
		return smoothstep(0.0, 1.0, (t - pause) / dur)
	if t < 2.0 * pause + dur:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (t - 2.0 * pause - dur) / dur)


## Solo en el editor: marca el recorrido (línea y fantasma del extremo).
func _draw() -> void:
	if not Engine.is_editor_hint():
		return
	var size := Vector2(width_tiles * 16, 16)
	draw_rect(Rect2(travel, size), Color(1, 1, 0, 0.5), false, 1.0)
	draw_line(size * 0.5, travel + size * 0.5, Color(1, 1, 0, 0.6), 1.0)
