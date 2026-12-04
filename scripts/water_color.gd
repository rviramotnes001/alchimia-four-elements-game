class_name WaterColor
extends RefCounted
## Tinte compartido del agua: la cascada (WaterfallAnim) y las pozas con arte "waterfall" usan el mismo shader y los
## mismos valores, así hacen juego. Cambia estas constantes para cambiar el color de TODAS a la vez.

const HUE := -52.0
const SAT := 0.9
const VAL := 1.15
const CONTRAST := 0.5

const CODE := """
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


static func make_material() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = CODE
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("hue_shift", HUE)
	m.set_shader_parameter("sat", SAT)
	m.set_shader_parameter("val", VAL)
	m.set_shader_parameter("contrast", CONTRAST)
	return m


## Niebla suave que flota sobre la superficie del agua al pie de una cascada. `half_width` = medio ancho por donde nace.
static func make_fog(half_width: float) -> CPUParticles2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	var p := CPUParticles2D.new()
	p.texture = tex
	p.amount = 18
	p.lifetime = 3.6
	p.preprocess = 3.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(half_width, 2)
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.0
	p.scale_amount_min = 0.9
	p.scale_amount_max = 2.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(0.85, 1, 1, 0.0), Color(0.85, 1, 1, 0.2), Color(0.85, 1, 1, 0.0)])
	p.color_ramp = ramp
	p.z_as_relative = false
	p.z_index = 5
	return p
