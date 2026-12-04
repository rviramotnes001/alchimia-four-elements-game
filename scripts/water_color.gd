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
