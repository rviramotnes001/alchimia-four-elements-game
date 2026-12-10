class_name Gate
extends StaticBody2D
## Compuerta que sube al abrirse (set_open(true)). La usan interruptores y antorchas.

const FOREST_TILESET := preload("res://tiles/forest_tileset.tres")

## Alto en tiles de 16 px (el pilar se dibuja con los tiles del bosque).
@export_range(2, 12) var height_tiles: int = 3
@export var open_height: float = 44.0
@export var open_time: float = 0.5
@export var is_open: bool = false
## Si se abre fuera de pantalla, la cámara va a mostrarla un momento (false para puertas sin importancia).
@export var announce_open: bool = true

@onready var shape: CollisionShape2D = $CollisionShape2D
## Altura (y) con la compuerta cerrada. Se calcula sola; se guarda en la escena para que una compuerta
## guardada abierta no pierda su posición de cierre. Si la mueves a mano en el editor se recalcula.
@export var closed_y: float = INF
var _tween: Tween
var _warn_tween: Tween


func _ready() -> void:
	_build_tiles()
	if closed_y == INF or not (is_equal_approx(position.y, closed_y) or is_equal_approx(position.y, closed_y - open_height)):
		closed_y = position.y
	# Recuerda su estado entre visitas a la sala (guardado en las banderas de la partida).
	var world := get_tree().get_first_node_in_group("world")
	var key := _state_key()
	if world != null and key != "" and world.flags.has(key):
		is_open = bool(world.flags[key])
	position.y = closed_y - open_height if is_open else closed_y
	if is_open:
		shape.set_deferred("disabled", true)


## Aviso de cierre inminente: la compuerta (abierta) tiembla un poco, cada vez más rápido, durante `duration`.
## Los desplazamientos son de píxeles enteros (1 px y luego 2 px) para que se vea nítido.
func warn_close(duration: float) -> void:
	var tiles := get_node_or_null("Tiles") as Node2D
	if not is_open or tiles == null:
		return
	_stop_warn()
	_warn_tween = create_tween()
	_warn_tween.tween_method(func(v: float):
		var phase := TAU * (6.0 * v + 9.0 * v * v) * duration
		var amp := 1.0 if v < 0.6 else 2.0
		tiles.position.x = -8.0 + signf(sin(phase)) * amp, 0.0, 1.0, duration)
	_warn_tween.tween_callback(func(): tiles.position.x = -8.0)


func _stop_warn() -> void:
	if _warn_tween:
		_warn_tween.kill()
		_warn_tween = null
	var tiles := get_node_or_null("Tiles") as Node2D
	if tiles:
		tiles.position.x = -8.0


## Clave de la bandera donde se recuerda el estado (sala + nombre). Vacía si no está dentro de una sala.
func _state_key() -> String:
	var n := get_parent()
	while n != null and not (n is Room):
		n = n.get_parent()
	if n == null or (n as Room).room_id == &"":
		return ""
	return "gate:%s:%s" % [(n as Room).room_id, name]


## `persist` = false para cierres automáticos (cuenta atrás, soltar una placa): la compuerta queda
## recordada como abierta, así se puede volver atrás sin repetir el puzzle.
func set_open(value: bool, persist: bool = true) -> void:
	_stop_warn()
	if persist and value != is_open:
		AudioManager.play_sfx(&"gate_open" if value else &"door_close", -6.0)
		# Anunciar el cambio: si la puerta se abre fuera de pantalla, la cámara va a mostrarla un momento.
		if value and announce_open:
			var cam := PixelCamera.current(self)
			var mid := global_position + Vector2(0, -height_tiles * 8.0)
			if cam and not cam.is_point_visible(mid):
				cam.show_point(mid)
	is_open = value
	if persist:
		var world := get_tree().get_first_node_in_group("world")
		var key := _state_key()
		if world != null and key != "":
			world.flags[key] = value
	if _tween:
		_tween.kill()
	if value:
		shape.set_deferred("disabled", true)
	_tween = create_tween()
	_tween.tween_property(self, "position:y", closed_y - open_height if value else closed_y, open_time)\
		.set_trans(Tween.TRANS_SINE)
	if not value:
		_tween.tween_callback(func(): shape.set_deferred("disabled", false))


## Sustituye el dibujo de relleno por el terreno "Pilar" del tileset y ajusta la colisión a la altura.
func _build_tiles() -> void:
	var h := height_tiles * 16.0
	var rect := shape.shape as RectangleShape2D
	rect = rect.duplicate()
	rect.size = Vector2(16, h)
	shape.shape = rect
	shape.position = Vector2(0, -h * 0.5)
	for n in ["Visual", "Bars"]:
		var old := get_node_or_null(n)
		if old:
			old.queue_free()
	var layer := TileMapLayer.new()
	layer.name = "Tiles"
	layer.tile_set = FOREST_TILESET
	layer.collision_enabled = false  # la colisión es la del Gate, que sí se desactiva al abrir
	layer.position = Vector2(-8, 0)
	add_child(layer)
	# Sin Terrains: columna de Pilares (fuente 2): punta arriba (0,0), cuerpo (0,1..4), punta abajo (0,5).
	for y in height_tiles:
		var piece := 0 if y == 0 else (5 if y == height_tiles - 1 else 1 + (y - 1) % 4)
		layer.set_cell(Vector2i(0, -height_tiles + y), 2, Vector2i(0, piece))
