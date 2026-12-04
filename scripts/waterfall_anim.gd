@tool
class_name WaterfallAnim
extends Node2D
## Cascada animada con arte propio (art/Decorations/waterfall_anim.png: 8 cuadros de 32 px, ver tools/slice_waterfall.py).
## El origen del nodo es el CENTRO ARRIBA del chorro; `length_px` llega hasta la superficie de la poza.
## Se arma al cargar: remate de arriba + un tramo del cuerpo (se recorta al largo pedido) + espuma de abajo.
## Va detrás del agua de la poza y del jugador (z -2); si el jugador pasa por dentro se ve a través de una capa tenue.

@export var length_px: int = 96:
	set(v):
		length_px = maxi(v, 40)
		if is_inside_tree():
			_build()
@export var fps: float = 8.0
## Cambio de color para que combine con la poza: gira el tono (azul -> turquesa = -40), y ajusta saturación y brillo.
@export_range(-180.0, 180.0, 1.0) var hue_shift := 0.0:
	set(v):
		hue_shift = v
		_apply_color()
@export_range(0.0, 2.0, 0.01) var saturation := 1.0:
	set(v):
		saturation = v
		_apply_color()
@export_range(0.0, 2.0, 0.01) var brightness := 1.0:
	set(v):
		brightness = v
		_apply_color()
## Contraste: 1 = el arte original (oscuros muy oscuros y destellos blancos); menos = más plano y suave, como el agua de la poza.
@export_range(0.0, 1.5, 0.01) var contrast := 1.0:
	set(v):
		contrast = v
		_apply_color()

## Hoja de cuadros (tira horizontal, todos del mismo ancho) y cómo cortarla.
@export_file("*.png") var sheet_path := "res://art/Decorations/waterfall_anim.png"
@export var frames := 8
## Filas de arriba que se conservan tal cual (remate o arco de roca por donde sale el agua).
@export var top_rows := 10
## Filas de abajo que se conservan tal cual (espuma de la base).
@export var bot_rows := 26

const COLOR_SHADER := """
shader_type canvas_item;
uniform float hue_shift = 0.0;
uniform float sat = 1.0;
uniform float val = 1.0;
uniform float contrast = 1.0;
vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}
vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec3 h = rgb2hsv(t.rgb);
	h.x = fract(h.x + hue_shift / 360.0);
	h.y = clamp(h.y * sat, 0.0, 1.0);
	h.z = mix(0.72, h.z, contrast);
	h.y = mix(0.75, h.y, mix(1.0, contrast, 0.6));
	h.z = clamp(h.z * val, 0.0, 1.0);
	COLOR = vec4(hsv2rgb(h), t.a) * COLOR;
}
"""
const BELOW := 8       # px que se esconden bajo la superficie de la poza
const FALL_Z := -2

var FW := 32
var _mat: ShaderMaterial
var _tex: Array[Texture2D] = []
var _spr: Sprite2D
var _over: Sprite2D
var _splash: CPUParticles2D
var _mist: CPUParticles2D
var _t := 0.0
var _a := 0.0


func _ready() -> void:
	z_index = FALL_Z
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_spr)
	if not Engine.is_editor_hint():
		_over = Sprite2D.new()
		_over.centered = false
		_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_over.z_as_relative = false
		_over.z_index = 4
		_over.modulate.a = 0.0
		add_child(_over)
		_splash = CPUParticles2D.new()
		_splash.top_level = true
		_splash.emitting = false
		_splash.amount = 12
		_splash.lifetime = 0.45
		_splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_splash.emission_rect_extents = Vector2(6, 1)
		_splash.direction = Vector2(0, -1)
		_splash.spread = 70.0
		_splash.gravity = Vector2(0, 160)
		_splash.initial_velocity_min = 25.0
		_splash.initial_velocity_max = 55.0
		_splash.scale_amount_min = 0.8
		_splash.scale_amount_max = 1.4
		_splash.color = Color(0.9, 1.0, 1.0, 0.7)
		_splash.z_as_relative = false
		_splash.z_index = 5
		add_child(_splash)
		_mist = CPUParticles2D.new()
		_mist.amount = 10
		_mist.lifetime = 1.3
		_mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_mist.emission_rect_extents = Vector2(FW * 0.4, 2)
		_mist.direction = Vector2(0, -1)
		_mist.spread = 40.0
		_mist.gravity = Vector2(0, -8)
		_mist.initial_velocity_min = 6.0
		_mist.initial_velocity_max = 16.0
		_mist.scale_amount_min = 1.5
		_mist.scale_amount_max = 3.0
		_mist.color = Color(0.85, 1.0, 1.0, 0.25)
		_mist.z_index = 1
		add_child(_mist)
	_build()
	_apply_color()


func _build() -> void:
	if _spr == null or not ResourceLoader.exists(sheet_path):
		return
	var sheet := (load(sheet_path) as Texture2D).get_image()
	FW = sheet.get_width() / frames
	var h := length_px + BELOW
	var mid := h - top_rows - bot_rows
	var src_h := sheet.get_height()
	var src_mid := src_h - top_rows - bot_rows  # tramo del cuerpo que se repite hacia abajo si la cascada es más larga
	_tex.clear()
	for f in frames:
		var out := Image.create(FW, top_rows + mid + bot_rows, false, Image.FORMAT_RGBA8)
		if top_rows > 0:
			out.blit_rect(sheet, Rect2i(f * FW, 0, FW, top_rows), Vector2i(0, 0))
		var y := 0
		while y < mid:
			var n := mini(src_mid, mid - y)
			out.blit_rect(sheet, Rect2i(f * FW, top_rows, FW, n), Vector2i(0, top_rows + y))
			y += n
		out.blit_rect(sheet, Rect2i(f * FW, src_h - bot_rows, FW, bot_rows), Vector2i(0, top_rows + mid))
		_tex.append(ImageTexture.create_from_image(out))
	_spr.position = Vector2(-FW * 0.5, 0)
	if _over != null:
		_over.position = _spr.position
	if _mist != null:
		_mist.position = Vector2(0, length_px - 2)
	_show_frame(0)


func _apply_color() -> void:
	if _spr == null:
		return
	if _mat == null:
		var sh := Shader.new()
		sh.code = COLOR_SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	_mat.set_shader_parameter("hue_shift", hue_shift)
	_mat.set_shader_parameter("sat", saturation)
	_mat.set_shader_parameter("val", brightness)
	_mat.set_shader_parameter("contrast", contrast)
	var changed := not is_equal_approx(hue_shift, 0.0) or not is_equal_approx(saturation, 1.0) or not is_equal_approx(brightness, 1.0) or not is_equal_approx(contrast, 1.0)
	_spr.material = _mat if changed else null
	if _over != null:
		_over.material = _mat if changed else null


func _show_frame(i: int) -> void:
	if _tex.is_empty():
		return
	_spr.texture = _tex[i % _tex.size()]
	if _over != null:
		_over.texture = _spr.texture


func _process(delta: float) -> void:
	_t += delta
	_show_frame(int(_t * fps))
	if Engine.is_editor_hint() or _over == null:
		return
	var inside := false
	var pl := get_tree().get_first_node_in_group("player") as Node2D
	if pl != null:
		var d := to_local(pl.global_position)
		inside = absf(d.x) < FW * 0.5 + 6.0 and d.y > -10.0 and d.y < length_px + 24.0
		_splash.global_position = pl.global_position + Vector2(0, -28)
	_a = lerpf(_a, 0.45 if inside else 0.0, minf(1.0, delta * 8.0))
	_over.modulate.a = _a
	_splash.emitting = inside
