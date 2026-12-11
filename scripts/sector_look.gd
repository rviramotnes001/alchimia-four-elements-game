class_name SectorLook
extends CanvasLayer
## Identidad visual de cada zona (luz y color), sin tocar lo jugable.
## Se pone entre el fondo (parallax, capa -5) y la sala (capa 0): baña el cielo y el bosque lejano con la luz de
## la zona (un sol/brillo y una bruma de horizonte), como luz atmosférica. Erek, enemigos y tiles no se tiñen.
##   a: amanecer dorado (sol bajo arriba a la izquierda, bruma cálida).
## Las demás zonas aún usan el look de antes (se irán agregando aquí).

const LOOKS := {
	"a": {
		"sun_pos": Vector2(0.18, 0.12),     # posición del sol en pantalla (0..1)
		"sun_col": Color(1.0, 0.78, 0.45),  # color del brillo del sol
		"sun_str": 0.55,
		"haze_col": Color(1.0, 0.72, 0.5),  # bruma del horizonte
		"haze_str": 0.28,
		"haze_y": 0.62,                     # altura de la bruma (0 arriba, 1 abajo)
		"bg_tint": Color(1.0, 0.93, 0.86),  # tinte del fondo (en vez del azul de siempre)
		"props_b_tint": Color(1.0, 0.95, 0.9),
		"sky_tint": Color(1.0, 0.9, 0.84),     # cielo un poco más cálido
	},
}

var sector := "a"


static func has_look(s: String) -> bool:
	return LOOKS.has(s)


static func get_look(s: String) -> Dictionary:
	return LOOKS.get(s, {})


func _ready() -> void:
	layer = -4
	var L: Dictionary = LOOKS[sector]
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
render_mode blend_add;
uniform vec2 sun_pos;
uniform vec4 sun_col : source_color;
uniform float sun_str;
uniform vec4 haze_col : source_color;
uniform float haze_str;
uniform float haze_y;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = (uv - sun_pos) * vec2(1.78, 1.0);
	float sun = exp(-dot(d, d) * 5.0) * sun_str + exp(-dot(d, d) * 60.0) * sun_str * 0.6;
	float haze = exp(-pow((uv.y - haze_y) * 4.0, 2.0)) * haze_str;
	vec3 c = sun_col.rgb * sun + haze_col.rgb * haze;
	// tramado ordenado 4x4: el degradado queda en escalones de pixel (no se ve como filtro liso)
	ivec2 p = ivec2(FRAGCOORD.xy / 2.0) % 4;
	float bayer = float((p.x * 4 + p.y * 3 + (p.x * p.y) % 3) % 16) / 16.0 - 0.5;
	c = floor(c * 24.0 + bayer) / 24.0;
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	for k in ["sun_pos", "sun_col", "sun_str", "haze_col", "haze_str", "haze_y"]:
		m.set_shader_parameter(k, L[k])
	rect.material = m
	add_child(rect)
