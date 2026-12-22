class_name SectorLook
extends CanvasLayer
## Identidad visual de cada zona (luz, color y clima), sin tocar cómo se juega.
## Se pone entre el fondo (parallax, capa -5) y la sala (capa 0): baña el cielo y el bosque lejano con la luz de
## la zona (sol/luna + bruma de horizonte), como luz atmosférica. Además cada zona trae:
##   bg_tint / props_b_tint / sky_tint: color del fondo, árboles de atrás y cielo.
##   ground_tint: un toque de color al terreno (pasto/tierra) para que cada zona tenga su "material".
##   ambient_dark: color de la oscuridad de la zona (CanvasModulate) en vez del azul igual para todas.
## Zonas:
##   a  Pradera del amanecer: sol bajo dorado, bruma cálida.
##   b  Ruinas del mediodía: luz alta, clara y verde esmeralda, bruma fresca.
##   c  Río del ocaso (otoño): sol bajo a la derecha, rojo-naranja, cielo rosado.
##   d  Bosque de esporas: violeta, sin sol, brillo bioluminiscente turquesa desde abajo.
##   e  Lago de la luna: noche fría, luna arriba a la derecha, bruma azul.
##   golem  Arena del Gólem: un círculo alquímico gigante girando en el cielo, brasas, luz ámbar inquietante.

const LOOKS := {
	"a": {
		"earth_col": Color(0.55, 0.38, 0.22),
		"sun_pos": Vector2(0.18, 0.12), "sun_col": Color(1.0, 0.78, 0.45), "sun_str": 0.55,
		"haze_col": Color(1.0, 0.72, 0.5), "haze_str": 0.28, "haze_y": 0.62,
		"bg_tint": Color(1.0, 0.93, 0.86), "props_b_tint": Color(1.0, 0.95, 0.9), "sky_tint": Color(1.0, 0.9, 0.84),
		"ground_tint": Color(1.0, 0.98, 0.9),
	},
	"b": {
		"earth_col": Color(0.3, 0.42, 0.3),
		"sun_pos": Vector2(0.55, -0.05), "sun_col": Color(0.85, 1.0, 0.8), "sun_str": 0.35,
		"haze_col": Color(0.55, 0.9, 0.75), "haze_str": 0.2, "haze_y": 0.66,
		"bg_tint": Color(0.82, 0.95, 0.9), "props_b_tint": Color(0.9, 1.0, 0.94), "sky_tint": Color(0.92, 1.0, 0.98),
		"ground_tint": Color(0.92, 1.0, 0.95),
		"ambient_dark": Color(0.4, 0.55, 0.55),
	},
	"c": {
		"earth_col": Color(0.55, 0.27, 0.2),
		"sun_pos": Vector2(0.86, 0.3), "sun_col": Color(1.0, 0.5, 0.3), "sun_str": 0.6,
		"haze_col": Color(1.0, 0.45, 0.45), "haze_str": 0.3, "haze_y": 0.6,
		"bg_tint": Color(0.98, 0.8, 0.78), "props_b_tint": Color(1.0, 0.86, 0.82), "sky_tint": Color(1.0, 0.78, 0.8),
		"ground_tint": Color(1.12, 1.03, 0.96),
		"ambient_dark": Color(0.55, 0.36, 0.45),
	},
	"d": {
		"earth_col": Color(0.42, 0.26, 0.55),
		"sun_pos": Vector2(0.5, 0.82), "sun_col": Color(0.2, 0.85, 0.75), "sun_str": 0.42,
		"haze_col": Color(0.7, 0.3, 0.9), "haze_str": 0.3, "haze_y": 0.55,
		"bg_tint": Color(0.78, 0.66, 0.95), "props_b_tint": Color(0.86, 0.76, 1.0), "sky_tint": Color(0.9, 0.62, 0.95),
		"ground_tint": Color(1.08, 1.02, 1.2),
		"ambient_dark": Color(0.4, 0.28, 0.62),
	},
	"e": {
		"earth_col": Color(0.22, 0.32, 0.55),
		"sun_pos": Vector2(0.8, 0.1), "sun_col": Color(0.65, 0.8, 1.0), "sun_str": 0.4, "moon": true,
		"haze_col": Color(0.4, 0.55, 0.9), "haze_str": 0.22, "haze_y": 0.68,
		"bg_tint": Color(0.66, 0.78, 1.0), "props_b_tint": Color(0.78, 0.86, 1.0), "sky_tint": Color(0.75, 0.85, 1.0),
		"ground_tint": Color(1.04, 1.1, 1.22),
		"ambient_dark": Color(0.26, 0.36, 0.62),
	},
	"t": {  # Cuevas (Capítulo 2): roca terracota, luz cálida de brasas lejanas, sin sol ni cielo
		"earth_col": Color(0.6, 0.34, 0.2),
		"sun_pos": Vector2(0.5, 0.5), "sun_col": Color(1.0, 0.55, 0.3), "sun_str": 0.0,
		"haze_col": Color(0.8, 0.35, 0.25), "haze_str": 0.06, "haze_y": 0.8,
		"bg_tint": Color(0.7, 0.5, 0.45), "props_b_tint": Color(0.8, 0.6, 0.55), "sky_tint": Color(0.5, 0.35, 0.35),
		"ground_tint": Color(1.05, 1.0, 0.98),
		"ambient_dark": Color(0.62, 0.45, 0.44),
	},
	"golem": {
		"earth_col": Color(0.5, 0.24, 0.2),
		"sun_pos": Vector2(0.5, 0.28), "sun_col": Color(1.0, 0.55, 0.25), "sun_str": 0.3,
		"haze_col": Color(0.85, 0.3, 0.2), "haze_str": 0.28, "haze_y": 0.72,
		"bg_tint": Color(0.75, 0.62, 0.66), "props_b_tint": Color(0.85, 0.72, 0.74), "sky_tint": Color(0.8, 0.6, 0.68),
		"ground_tint": Color(1.12, 1.04, 1.0),
		"ambient_dark": Color(0.5, 0.3, 0.34),
		"circle": true,
	},
}

var sector := "a"
var _circle: Node2D
var _t := 0.0


static func has_look(s: String) -> bool:
	return LOOKS.has(s)


static func get_look(s: String) -> Dictionary:
	return LOOKS.get(s, {})


func _ready() -> void:
	layer = -4
	var L: Dictionary = LOOKS[sector]
	if L.get("circle", false):
		_add_circle()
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
uniform bool moon;
void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = (uv - sun_pos) * vec2(1.78, 1.0);
	float r2 = dot(d, d);
	float sun = exp(-r2 * 5.0) * sun_str + exp(-r2 * 60.0) * sun_str * 0.6;
	if (moon) {
		// disco de luna nítido + halo
		sun = exp(-r2 * 9.0) * sun_str * 0.7 + step(r2, 0.0016) * 0.55 + exp(-r2 * 900.0) * 0.2;
	}
	float haze = exp(-pow((uv.y - haze_y) * 4.0, 2.0)) * haze_str;
	vec3 c = sun_col.rgb * sun + haze_col.rgb * haze;
	// tramado ordenado: el degradado queda en escalones de pixel (no se ve como filtro liso)
	ivec2 p = ivec2(FRAGCOORD.xy / 2.0) % 4;
	float bayer = float((p.x * 4 + p.y * 3 + (p.x * p.y) % 3) % 16) / 16.0 - 0.5;
	c = floor(c * 24.0 + bayer) / 24.0;
	COLOR = vec4(max(c, vec3(0.0)), 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	for k in ["sun_pos", "sun_col", "sun_str", "haze_col", "haze_str", "haze_y"]:
		m.set_shader_parameter(k, L[k])
	m.set_shader_parameter("moon", L.get("moon", false))
	rect.material = m
	add_child(rect)


var _circle_world := Vector2.INF


func _process(delta: float) -> void:
	if _circle:
		_t += delta
		_circle.rotation = _t * 0.05
		_circle.modulate.a = 0.75 + 0.25 * sin(_t * 0.8)
		if _circle_world == Vector2.INF:
			var vp := get_viewport().get_visible_rect().size
			_circle.position = Vector2(vp.x * 0.5, vp.y * 0.3)


# --- Círculo alquímico gigante (Gólem): círculos, cuadrado, triángulo y los 4 símbolos de los elementos. ---
func _add_circle() -> void:
	_circle = Node2D.new()
	_circle.material = TreeArt.additive()
	# En la arena del Gólem las montañas (nodo "Santuario") tapaban el círculo del cielo: ahí va en el mundo,
	# justo delante de las montañas y detrás de muros, pilares y jugadores, fijo sobre el centro de la arena.
	var room := get_parent() as Room
	var sant := room.get_node_or_null("Santuario") if room else null
	if sant != null:
		var last := -1
		for ch in sant.get_children():
			if String(ch.name).begins_with("Montana_"):
				last = ch.get_index()
		sant.add_child(_circle)
		if last >= 0:
			sant.move_child(_circle, last + 1)
		var ar: Rect2 = room.arena_rect
		var c := ar.get_center() if ar.size != Vector2.ZERO else Vector2(room.cols * 8.0, room.rows * 4.0)
		_circle_world = Vector2(c.x, (ar.position.y if ar.size != Vector2.ZERO else 0.0) + 360.0 * 0.28)
		_circle.position = _circle_world
		_circle.self_modulate = Room.unlit_color(room) * 1.8  # que la penumbra no lo apague y se lea sobre la roca
	else:
		add_child(_circle)
	_circle.draw.connect(func() -> void:
		var c := Color(1.0, 0.6, 0.3, 0.22)
		var c2 := Color(1.0, 0.7, 0.4, 0.14)
		var R := 120.0
		_circle.draw_arc(Vector2.ZERO, R, 0, TAU, 96, c, 2.0)
		_circle.draw_arc(Vector2.ZERO, R - 8, 0, TAU, 96, c2, 1.0)
		_circle.draw_arc(Vector2.ZERO, R * 0.5, 0, TAU, 64, c, 1.0)
		# cuadrado inscrito y triángulo
		var sq := PackedVector2Array()
		for i in 5:
			sq.append(Vector2.from_angle(TAU * i / 4.0 + PI / 4.0) * (R - 8))
		_circle.draw_polyline(sq, c2, 1.0)
		var tri := PackedVector2Array()
		for i in 4:
			tri.append(Vector2.from_angle(TAU * i / 3.0 - PI / 2.0) * (R - 8))
		_circle.draw_polyline(tri, c, 1.0)
		# los 4 elementos en los puntos cardinales: fuego ▲, agua ▼, aire ▲ con barra, tierra ▼ con barra
		for i in 4:
			var p := Vector2.from_angle(TAU * i / 4.0 - PI / 2.0) * (R + 18)
			var up := i % 2 == 0
			var s := 9.0
			var a := p + Vector2(0, -s if up else s)
			var b := p + Vector2(-s * 0.9, s * 0.6 if up else -s * 0.6)
			var d := p + Vector2(s * 0.9, s * 0.6 if up else -s * 0.6)
			_circle.draw_polyline(PackedVector2Array([a, b, d, a]), c, 1.0)
			if i >= 2:
				_circle.draw_line(p + Vector2(-s * 0.7, 0), p + Vector2(s * 0.7, 0), c, 1.0)
			_circle.draw_arc(p, s + 4, 0, TAU, 24, c2, 1.0)
		# marcas en el anillo
		for i in 48:
			var ang := TAU * i / 48.0
			_circle.draw_line(Vector2.from_angle(ang) * (R - 8), Vector2.from_angle(ang) * (R - (4 if i % 4 else 1)), c2, 1.0))
