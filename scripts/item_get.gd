class_name ItemGet
extends Node2D
## "¡Obtuviste algo importante!" (llaves, piezas de puzzle, mejoras): la pantalla se oscurece y queda solo un
## círculo de luz sobre Erek, que levanta el objeto con rayos y chispas; abajo sale un cartel con el nombre y qué
## hace. Todo espera (Erek quieto, sin HUD, enemigos quietos: World.begin_talk) hasta que el jugador pulsa.
## El borde del círculo es pixelado y tramado (no un degradado liso).
## Uso: ItemGet.play(player, textura, nombre, color, descripción)

const HEAD := Vector2(0, -50)
const IRIS_R := 96.0      # radio del círculo de luz (px de pantalla, con la cámara acercada al doble)
const CLOSE_ZOOM := 2.0   # primer plano: zoom entero para que el pixel art quede nítido
## Animación de Erek levantando el objeto (art/Player/hd/item_get/); si no existe, se queda en idle.
const POSE := &"item_get"
## Dónde queda el objeto sobre Erek: con la animación, en sus manos arriba; sin ella, sobre la cabeza.
const HANDS := Vector2(9, -32)  # encima de las manos del cuadro final de item_get (lienzo 64, escala 0.5)
const IRIS_TIME := 0.35
const ICON_MAX := 20.0   # tamaño máximo del objeto levantado (px de mundo)
const ADVANCE: Array[StringName] = [&"interact", &"jump", &"attack", &"ui_accept"]

var _player: Player
var _tex: Texture2D
var _name := ""
var _desc := ""
var _tint := Color.WHITE
var _icon: Sprite2D
var _rays: Node2D
var _glow: Sprite2D
var _t := 0.0
var _world: Node
var _layer: CanvasLayer
var _iris: ColorRect
var _panel: Control
var _ready_to_close := false
var _held := true
var _jingle: AudioStreamPlayer
var _fit := 1.0  # escala del objeto: nunca más de ICON_MAX px para no tapar la cara ni las manos de Erek


signal closed


static func play(player: Player, tex: Texture2D, item_name: String, tint := Color.WHITE, desc := "") -> ItemGet:
	if player == null or not player.is_inside_tree():
		return null
	var fx := ItemGet.new()
	fx._player = player
	fx._tex = tex
	fx._name = item_name
	fx._desc = desc
	fx._tint = tint
	player.get_parent().add_child(fx)
	return fx


func _ready() -> void:
	z_index = 40
	top_level = true
	_world = get_tree().get_first_node_in_group("world")
	_rays = Node2D.new()
	_rays.modulate.a = 0.0
	_rays.draw.connect(_draw_rays)
	add_child(_rays)
	_glow = Sprite2D.new()
	_glow.texture = TreeArt.soft_glow_texture(48)
	_glow.material = TreeArt.additive()
	_glow.modulate = Color(_tint.r, _tint.g, _tint.b, 0.0)
	add_child(_glow)
	_icon = Sprite2D.new()
	_icon.texture = _tex
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.scale = Vector2.ZERO
	if _tex != null:
		_fit = minf(1.0, ICON_MAX / maxf(float(_tex.get_width()), float(_tex.get_height())))
		# Sube el objeto para que su borde de abajo quede sobre las manos, no encima de ellas.
		_icon.position.y = -floorf(float(_tex.get_height()) * _fit * 0.5) - 2.0
	add_child(_icon)
	# Los rayos y el brillo salen del CENTRO del objeto (no de las manos de Erek).
	_rays.position = _icon.position
	_glow.position = _icon.position
	_build_overlay()
	if _world != null and _world.has_method("begin_talk"):
		_world.begin_talk()
	else:
		_player.input_locked = true
	# Erek lo levanta (si existe la animación) y la cámara se acerca.
	if _player.sprite.sprite_frames.has_animation(POSE):
		_player.pose = POSE
	var cam := PixelCamera.current(self)
	if cam != null and cam.has_method("close_up"):
		cam.close_up(_player.global_position + Vector2(0, -28), CLOSE_ZOOM)
	_run()


func _process(delta: float) -> void:
	_t += delta
	_rays.rotation = _t * 0.8
	if _player != null and is_instance_valid(_player):
		var off := HANDS if _player.pose == POSE else HEAD
		off.x *= float(_player.facing)
		global_position = (_player.global_position + off).round()
		# Centro del círculo: Erek en la pantalla (un poco arriba, para que entre el objeto).
		var scr := _player.get_global_transform_with_canvas().origin + Vector2(0, -26)
		(_iris.material as ShaderMaterial).set_shader_parameter("center", scr.round())
	if _ready_to_close:
		var down := false
		for a in ADVANCE:
			if InputMap.has_action(a) and Input.is_action_pressed(a):
				down = true
		if _held:
			_held = down
		elif down:
			_ready_to_close = false
			_finish()
	if _panel != null:
		_panel.queue_redraw()


func _run() -> void:
	var mat := _iris.material as ShaderMaterial
	AudioManager.play_sfx(&"key_pickup", 2.0)
	# 1) Se cierra el círculo de luz sobre Erek.
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("radius", v), 420.0, IRIS_R, IRIS_TIME)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_method(func(v: float): mat.set_shader_parameter("dark", v), 0.0, 0.93, IRIS_TIME)
	# 2) El objeto sube sobre su cabeza, con rayos y chispas.
	tw.tween_callback(func():
		_jingle = AudioManager.play_sfx_or(&"puzzle_solved", -6.0, &"key_pickup", -18.0)
		var cam := PixelCamera.current(self)
		if cam:
			cam.shake(1.5, 0.15)
		_burst())
	tw.set_parallel(true)
	tw.tween_property(_icon, "scale", Vector2.ONE * 1.5 * _fit, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_rays, "modulate:a", 1.0, 0.25)
	tw.tween_property(_glow, "modulate:a", 0.8, 0.25)
	tw.chain().tween_property(_icon, "scale", Vector2.ONE * _fit, 0.12)
	# 3) Cartel con el nombre: espera a que el jugador pulse.
	tw.chain().tween_property(_panel, "modulate:a", 1.0, 0.2)
	tw.chain().tween_callback(func():
		_held = true
		_ready_to_close = true)


func _finish() -> void:
	AudioManager.play_sfx(&"ui_select", -12.0)
	AudioManager.fade_out_voice(_jingle, 0.6)  # el jingle no sigue sonando cuando el jugador cierra el cartel
	var mat := _iris.material as ShaderMaterial
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_panel, "modulate:a", 0.0, 0.15)
	tw.tween_property(_icon, "modulate:a", 0.0, 0.25)
	tw.tween_property(_rays, "modulate:a", 0.0, 0.25)
	tw.tween_property(_glow, "modulate:a", 0.0, 0.25)
	tw.tween_method(func(v: float): mat.set_shader_parameter("radius", v), IRIS_R, 420.0, IRIS_TIME)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float): mat.set_shader_parameter("dark", v), 0.93, 0.0, IRIS_TIME)
	var cam := PixelCamera.current(self)
	if cam != null and cam.has_method("end_close_up"):
		cam.end_close_up()
	if is_instance_valid(_player):
		_player.pose = &""
	await tw.finished
	if _world != null and _world.has_method("end_talk"):
		await _world.end_talk()
	elif is_instance_valid(_player):
		_player.input_locked = false
	_layer.queue_free()
	closed.emit()
	queue_free()


# ---------------------------------------------------------------- Oscuridad con círculo de luz + cartel

func _build_overlay() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 45  # encima de la sala y del fondo; debajo del menú de pausa
	get_tree().root.add_child(_layer)
	_iris = ColorRect.new()
	_iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_iris.size = get_viewport_rect().size
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
// Oscuridad con un círculo de luz alrededor de Erek. Todo en píxeles enteros; el borde es una franja tramada
// (patrón Bayer 4x4) para que se vea pixel art y no un degradado liso.
uniform vec2 center = vec2(320.0, 180.0);
uniform float radius = 400.0;
uniform float dark = 0.0;
uniform vec2 size = vec2(640.0, 360.0);
float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[y * 4 + x]) / 16.0;
}
void fragment() {
	vec2 px = floor(UV * size);
	float d = length(px + 0.5 - center);
	float edge = 10.0;  // ancho de la franja tramada
	float k = clamp((d - radius) / edge, 0.0, 1.0);
	float a = k > bayer(px) ? 1.0 : 0.0;  // 0 dentro del círculo, 1 fuera, tramado en el borde
	COLOR = vec4(0.02, 0.02, 0.05, a * dark);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("size", _iris.size)
	m.set_shader_parameter("radius", 420.0)
	_iris.material = m
	_layer.add_child(_iris)
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.size = get_viewport_rect().size
	_panel.modulate.a = 0.0
	_panel.draw.connect(_draw_panel)
	_layer.add_child(_panel)


const FONT := preload("res://art/Font/Kenney Mini.ttf")
const CREAM := Color8(244, 234, 206)
const INK := Color8(44, 32, 30)
const COPPER := Color8(176, 104, 58)
const GOLD := Color8(150, 96, 28)


func _draw_panel() -> void:
	var vw := _panel.size.x
	var name_w := FONT.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var lines: PackedStringArray = _desc.split("\n") if _desc != "" else PackedStringArray()
	var desc_w := 0.0
	for l in lines:
		desc_w = maxf(desc_w, FONT.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
	var w := ceilf(maxf(maxf(name_w, desc_w) + 28.0, 140.0))
	var h := 30.0 if lines.is_empty() else 34.0 + 10.0 * lines.size()
	var r := Rect2(floorf((vw - w) * 0.5), _panel.size.y - h - 22.0, w, h)
	# Marco: borde oscuro con esquinas recortadas, línea de cobre por dentro, relleno crema.
	_panel.draw_rect(Rect2(r.position + Vector2(1, 0), Vector2(r.size.x - 2, r.size.y)), INK)
	_panel.draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x, r.size.y - 2)), INK)
	var inner := r.grow(-1)
	_panel.draw_rect(inner, COPPER)
	_panel.draw_rect(inner.grow(-1), CREAM)
	_panel.draw_rect(Rect2(inner.position.x + 1, inner.end.y - 2, inner.size.x - 2, 1), CREAM.darkened(0.12))
	# Remaches de cobre en las esquinas.
	for c in [inner.position + Vector2(2, 2), Vector2(inner.end.x - 3, inner.position.y + 2),
			Vector2(inner.position.x + 2, inner.end.y - 3), inner.end - Vector2(3, 3)]:
		_panel.draw_rect(Rect2(c, Vector2.ONE), COPPER)
	# Nombre (dorado) y qué hace (tinta).
	_panel.draw_string(FONT, Vector2(r.position.x + floorf((w - name_w) * 0.5), r.position.y + 17.0), _name,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	for i in lines.size():
		var lw := FONT.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_panel.draw_string(FONT, Vector2(r.position.x + floorf((w - lw) * 0.5), r.position.y + 33.0 + 10.0 * i), lines[i],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, INK)
	# Flechita ▼ que late: ya se puede seguir.
	if _ready_to_close:
		var bob := 1.0 if int(_t * 3.0) % 2 == 0 else 0.0
		var ax := r.end.x - 9.0
		var ay := r.end.y - 8.0 + bob
		_panel.draw_rect(Rect2(ax, ay, 5, 1), INK)
		_panel.draw_rect(Rect2(ax + 1, ay + 1, 3, 1), INK)
		_panel.draw_rect(Rect2(ax + 2, ay + 2, 1, 1), INK)


## Chispas que salen del objeto al llegar arriba.
func _burst() -> void:
	for i in 12:
		var s := Polygon2D.new()
		s.polygon = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
		s.color = _tint.lerp(Color.WHITE, 0.5)
		s.position = _icon.position
		add_child(s)
		var a := TAU * i / 12.0 + randf() * 0.3
		var d := Vector2(cos(a), sin(a)) * randf_range(18.0, 30.0)
		var tw := s.create_tween().set_parallel(true)
		tw.tween_property(s, "position", _icon.position + d, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(s, "modulate:a", 0.0, 0.5).set_delay(0.15)
		tw.chain().tween_callback(s.queue_free)


## Rayos de luz suaves que giran detrás del objeto.
func _draw_rays() -> void:
	var c := Color(_tint.r, _tint.g, _tint.b, 0.35).lerp(Color(1, 1, 0.9, 0.35), 0.4)
	for i in 8:
		var a := TAU * i / 8.0
		var d1 := Vector2(cos(a - 0.12), sin(a - 0.12))
		var d2 := Vector2(cos(a + 0.12), sin(a + 0.12))
		_rays.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, d1 * 22.0, d2 * 22.0]), c)
