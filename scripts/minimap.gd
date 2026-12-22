class_name Minimap
extends Control
## Minimapa del HUD (arriba a la derecha): la zona alrededor de Erek con el mismo dibujo que el mapa grande.
## Marco: art/UI/map/minimap_frame.png (Pixellab, 112x68 con el hueco de 100x56 en (6, 6)) si existe;
## si no, un marco dibujado con los colores del medallón del HUD.
## Debajo, el nombre de la zona/sala al entrar en una nueva. Para el mapa grande: M (MapScreen).

const FRAME := "res://art/UI/map/minimap_frame.png"
const FRAME_SIZE := Vector2(112, 68)
const INNER := Rect2(6, 6, 100, 56)
const BRONZE := Color("b98a4a")
const BRONZE_DARK := Color("4a2e18")
const BRONZE_LIGHT := Color("f0c878")

## Modo (opción del menú, se guarda en user://settings.cfg [hud] minimap): siempre visible, automático (aparece al
## entrar a una sala nueva y se desvanece a los pocos segundos) o apagado.
enum Mode { ALWAYS, AUTO, OFF }
const SETTINGS_PATH := "user://settings.cfg"
const AUTO_SHOW := 4.0
const FADE_SPEED := 4.0

static var mode: Mode = Mode.ALWAYS
static var _loaded := false
static var _peek := 0.0  # segundos que sigue visible en modo automático

var _view: MapView
var _frame_tex: Texture2D
var _seen := {}
var _warned := {}


static func load_mode() -> void:
	if _loaded:
		return
	_loaded = true
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		mode = clampi(int(config.get_value("hud", "minimap", Mode.ALWAYS)), 0, 2) as Mode


## Pasa al siguiente modo (siempre -> automático -> apagado) y lo guarda.
static func cycle_mode() -> void:
	load_mode()
	mode = ((int(mode) + 1) % 3) as Mode
	_peek = AUTO_SHOW  # al cambiar a automático se ve un momento para que se note
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("hud", "minimap", int(mode))
	config.save(SETTINGS_PATH)


static func mode_text() -> String:
	load_mode()
	return tr_mode(mode)


static func tr_mode(m: Mode) -> String:
	return TranslationServer.translate(["MINIMAP_ALWAYS", "MINIMAP_AUTO", "MINIMAP_OFF"][int(m)])


func _ready() -> void:
	load_mode()
	modulate.a = 1.0 if mode != Mode.OFF else 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = FRAME_SIZE
	size = FRAME_SIZE
	_view = MapView.new()
	_view.compact = true
	_view.zoom = 1
	_view.position = INNER.position
	_view.size = INNER.size
	add_child(_view)
	if ResourceLoader.exists(FRAME):
		_frame_tex = load(FRAME)
	var w := MapView.world()
	if w:
		for id in w.visited:
			_seen[id] = true
		w.room_changed.connect(_on_room_changed)


func _on_room_changed(room: Room) -> void:
	if room == null:
		return
	var id := room.room_id
	if not MapLayout.ROOMS.has(id) and id != &"" and not _warned.has(id):
		_warned[id] = true
		push_warning("Mapa: la sala '%s' no está en el mapa (agrégala en tools/map_chapters.json y corre tools/map_build.py)." % id)
	if not _seen.has(id) and MapLayout.ROOMS.has(id):
		_view.reveal(id)
	_seen[id] = true
	_peek = AUTO_SHOW
	_snap()


func _process(delta: float) -> void:
	var p: Variant = MapView.player_map_pos()
	_peek = maxf(_peek - delta, 0.0)
	var want := 1.0
	if mode == Mode.OFF or (mode == Mode.AUTO and _peek <= 0.0):
		want = 0.0
	modulate.a = move_toward(modulate.a, want, delta * FADE_SPEED)
	visible = p != null and modulate.a > 0.01
	if p == null or not visible:
		return
	# Sigue a Erek con suavidad pero sin bailar entre píxeles.
	_view.center = _view.center.lerp(p as Vector2, minf(1.0, delta * 6.0))
	if _view.center.distance_to(p as Vector2) > 60.0:
		_snap()


func _snap() -> void:
	var p: Variant = MapView.player_map_pos()
	if p != null:
		_view.center = p as Vector2


func _draw() -> void:
	if _frame_tex:
		return  # el marco (arte) va encima, como hijo "Frame"
	# Marco dibujado: sombra, aro de bronce con luz arriba y remaches en las esquinas.
	var r := Rect2(Vector2.ZERO, FRAME_SIZE)
	draw_rect(r.grow(1), Color(0, 0, 0, 0.45), false, 1.0)
	draw_rect(Rect2(2, 2, FRAME_SIZE.x - 4, FRAME_SIZE.y - 4), BRONZE_DARK)
	draw_rect(Rect2(3, 3, FRAME_SIZE.x - 6, FRAME_SIZE.y - 6), BRONZE)
	draw_rect(Rect2(3, 3, FRAME_SIZE.x - 6, 1), BRONZE_LIGHT)
	draw_rect(Rect2(3, 3, 1, FRAME_SIZE.y - 6), BRONZE_LIGHT.darkened(0.15))
	draw_rect(Rect2(INNER.position - Vector2.ONE, INNER.size + Vector2(2, 2)), BRONZE_DARK)
	for c in [Vector2(2, 2), Vector2(FRAME_SIZE.x - 6, 2), Vector2(2, FRAME_SIZE.y - 6), Vector2(FRAME_SIZE.x - 6, FRAME_SIZE.y - 6)]:
		draw_rect(Rect2(c, Vector2(4, 4)), BRONZE_DARK)
		draw_rect(Rect2(c + Vector2(1, 1), Vector2(2, 2)), BRONZE_LIGHT)


## Con arte de marco, se pone como hijo encima del mapa.
func _enter_tree() -> void:
	if ResourceLoader.exists(FRAME) and get_node_or_null("Frame") == null:
		var f := TextureRect.new()
		f.name = "Frame"
		f.texture = load(FRAME)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		f.z_index = 1
		add_child.call_deferred(f)
