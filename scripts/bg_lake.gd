class_name BgLake
extends RefCounted
## Lago del fondo vivo (14 dic): el agua empieza donde acaba el bosque del fondo y se mueve con él; encima, el
## reflejo del bosque (volteado, ondulando de píxel en píxel y desvaneciéndose) y una franja de bruma en la orilla.
## Todo vive en la capa "LayerRiver" del ParallaxBackground; se llama antes de ajustar el fondo a la pantalla
## (Room._fit_background duplica los sprites para cubrir pantallas anchas).

const WATER_LINE := 140.0   # fila del dibujo del bosque (nuevo/BG01.png, 168 de alto) donde empieza el agua
const MIST_H := 28.0        # alto de la franja de bruma
## La orilla nunca más abajo que esto (antes de ajustar el fondo): más abajo la tapa el suelo de la sala y no se ve.
const LINE_MAX_Y := 196.0
## Orilla (juncos, piedras, islitas; nuevo/BGShore.png): capa propia un poco más cerca que el lago, con los pies
## dentro del agua SHORE_DEPTH px por debajo de la línea del bosque, y su reflejo.
const SHORE_TEX := "res://art/Background/Forest/nuevo/BGShore.png"
const SHORE_DEPTH := 30.0
const SHORE_MOTION := 0.18


## Cada zona cuenta dónde está Erek (decidido con el creador, 14 dic): al principio el lago se ve lejos y pequeño;
## hacia el lago del Gólem se ve cada vez más cerca y más grande.
##   line_max: la orilla nunca más abajo que esto (más arriba = más lago a la vista).
##   mist / mist_scale: fuerza y alto (escala entera) de la bruma de la orilla.
##   shore_scale / shore_motion / shore_dark: tamaño (entero), cercanía (parallax) y oscuridad de la orilla.
##   refl / wave: fuerza del reflejo del bosque y de sus ondas.
##   light: "sun" o "moon": camino de luz reflejado bajo el sol/luna de la zona (SectorLook.sun_pos).
##   stars: 0 nada, 1 pocas y débiles, 2 cielo estrellado; star_refl: estrellas reflejadas en el agua.
##   fireflies: luciérnagas sobre el agua; birds: bandadas lejanas; glow: destellos turquesa (Gólem de Agua).
const ZONES := {
	"a": {"line_max": 204.0, "mist": 0.8, "birds": true},
	"b": {"mist": 1.6, "mist_scale": 2},
	"c": {"line_max": 180.0, "shore_scale": 2, "shore_motion": 0.24, "light": "sun", "refl": 0.6},
	"d": {"mist": 2.2, "mist_scale": 3, "shore_dark": 0.45, "refl": 0.3, "stars": 1},
	"e": {"line_max": 170.0, "light": "moon", "stars": 2, "star_refl": true, "fireflies": 10, "refl": 0.7,
		"shore_scale": 2, "shore_motion": 0.24},
	"golem": {"wave": 2.2, "glow": true, "refl": 0.6},
}


static func zone(sector: String) -> Dictionary:
	return ZONES.get(sector, {})


static func apply(pb: ParallaxBackground, sector := "") -> void:
	var z := zone(sector)
	var river := pb.get_node_or_null("LayerRiver") as ParallaxLayer
	var far := pb.get_node_or_null("Layer1_BG01") as ParallaxLayer
	if river == null or far == null or river.has_meta("lake_done"):
		return
	river.set_meta("lake_done", true)
	var far_img := _first_sprite(far)
	var water := _first_sprite(river)
	if far_img == null or water == null or far_img.texture == null:
		return
	var line := minf(far_img.position.y + WATER_LINE * far_img.scale.y, float(z.get("line_max", LINE_MAX_Y)))
	var water_row := (line - far_img.position.y) / far_img.scale.y  # fila del bosque donde queda la orilla
	# El lago está tan lejos como la orilla: se mueve igual que el bosque (si no, el reflejo "patinaba").
	river.motion_scale = Vector2(far.motion_scale.x, 0.0)
	# Agua a escala entera (antes 0.8: píxeles desiguales) y con su borde de arriba (se funde) sobre la orilla.
	water.scale = Vector2.ONE
	water.position.y = line - 6.0

	# Reflejo del bosque.
	var refl := Sprite2D.new()
	refl.name = "Reflejo"
	refl.texture = far_img.texture
	refl.centered = false
	refl.flip_v = true
	refl.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	refl.modulate = far_img.modulate
	var hidden_rows := far_img.texture.get_height() - water_row
	refl.position = Vector2(far_img.position.x, line - hidden_rows)
	var rm := _reflection_material(hidden_rows).duplicate() as ShaderMaterial
	rm.set_shader_parameter("strength", float(z.get("refl", 0.55)))
	rm.set_shader_parameter("wave", float(z.get("wave", 1.0)))
	refl.material = rm
	river.add_child(refl)
	# La orilla está más cerca que el bosque: un poco más oscura (si no, con la bruma se veía detrás de él).
	var dk := float(z.get("shore_dark", 1.0))
	var near_tint := Color(far_img.modulate.r * 0.62 * dk, far_img.modulate.g * 0.66 * dk, far_img.modulate.b * 0.7 * dk, 1.0)
	_add_shore(pb, river, line, near_tint, int(z.get("shore_scale", 1)), float(z.get("shore_motion", SHORE_MOTION)),
		int(z.get("fireflies", 0)))

	# Bruma de la orilla, a franjas (no un degradado liso): se ve pixel art.
	var mist := Sprite2D.new()
	mist.name = "Bruma"
	mist.texture = _mist_texture(far_img.texture.get_width())
	mist.centered = false
	var ms := int(z.get("mist_scale", 1))
	mist.scale = Vector2(1, ms)
	mist.position = Vector2(far_img.position.x, line - MIST_H * ms * 0.6)
	mist.material = _mist_material(float(z.get("mist", 1.0)))
	river.add_child(mist)

	# Lo propio de cada zona.
	var look := SectorLook.get_look(sector)
	if z.get("light", "") != "":
		var lp := LightPath.new()
		lp.name = "CaminoDeLuz"
		lp.frac_x = float(look.get("sun_pos", Vector2(0.8, 0.2)).x)
		lp.col = Color(1.0, 0.72, 0.45) if z["light"] == "sun" else Color(0.82, 0.9, 1.0)
		lp.position.y = line + 2.0
		river.add_child(lp)
	if int(z.get("stars", 0)) > 0:
		_add_stars(pb, int(z["stars"]))
	if z.get("star_refl", false) or z.get("glow", false):
		var g := WaterGlints.new()
		g.name = "Destellos"
		g.top = line + 4.0
		g.turquoise = z.get("glow", false)
		river.add_child(g)
	if z.get("birds", false):
		_add_birds(pb)


static func _add_shore(pb: ParallaxBackground, river: ParallaxLayer, line: float, tint: Color, sc := 1,
		motion := SHORE_MOTION, fireflies := 0) -> void:
	if not ResourceLoader.exists(SHORE_TEX) or pb.get_node_or_null("LayerShore") != null:
		return
	var tex: Texture2D = load(SHORE_TEX)
	var layer := ParallaxLayer.new()
	layer.name = "LayerShore"
	layer.motion_scale = Vector2(motion, 0.0)
	layer.motion_mirroring = Vector2(tex.get_width() * sc, 0)
	pb.add_child(layer)
	pb.move_child(layer, river.get_index() + 1)
	var foot := line + SHORE_DEPTH
	var shore := Sprite2D.new()
	shore.name = "Orilla"
	shore.texture = tex
	shore.centered = false
	shore.modulate = tint
	shore.scale = Vector2.ONE * sc
	shore.position = Vector2(0, foot - tex.get_height() * sc + sc)  # la base entra un píxel en el agua
	# Reflejo de la orilla, debajo de ella (mismo shader que el del bosque, sin filas escondidas y más corto).
	var refl := Sprite2D.new()
	refl.name = "ReflejoOrilla"
	refl.texture = tex
	refl.centered = false
	refl.flip_v = true
	refl.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	refl.modulate = tint
	refl.scale = Vector2.ONE * sc
	refl.position = Vector2(0, foot + sc)
	var m := _reflection_material(0.0).duplicate() as ShaderMaterial
	m.set_shader_parameter("fade_px", 22.0)
	m.set_shader_parameter("strength", 0.45)
	refl.material = m
	layer.add_child(refl)
	layer.add_child(shore)
	if fireflies > 0:
		var ff := Fireflies.new()
		ff.name = "Luciernagas"
		ff.count = fireflies
		ff.foot = foot
		ff.width = tex.get_width() * sc
		layer.add_child(ff)


static func _first_sprite(n: Node) -> Sprite2D:
	for c in n.get_children():
		if c is Sprite2D:
			return c
	return null


static var _refl_mats := {}

static func _reflection_material(hidden_rows: float) -> ShaderMaterial:
	if _refl_mats.has(hidden_rows):
		return _refl_mats[hidden_rows]
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
// Reflejo del bosque en el lago: ondas horizontales de píxeles enteros, más fuertes lejos de la orilla, líneas
// rotas cada pocas filas (agua pixel art) y se apaga hacia abajo. Más oscuro y verdoso que el bosque.
uniform float hidden_rows = 28.0;
uniform float strength = 0.55;
uniform float fade_px = 64.0;
uniform float wave = 1.0;
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float row = floor(UV.y / px.y);
	float d = row - hidden_rows;
	if (d < 0.0) { discard; }
	float amp = (0.6 + clamp(d / 22.0, 0.0, 2.4)) * wave;
	float off = floor(sin(row * 0.62 + TIME * 1.7 * (0.6 + wave * 0.4)) * amp + 0.5);
	vec4 c = texture(TEXTURE, vec2(UV.x + off * px.x, UV.y));
	float band = (mod(row + floor(TIME * 2.0), 4.0) == 0.0 && d > 6.0) ? 0.35 : 1.0;
	float fade = 1.0 - smoothstep(0.0, fade_px, d);
	fade = floor(fade * 6.0 + 0.5) / 6.0;
	c.rgb = mix(c.rgb * 0.62, vec3(0.16, 0.42, 0.46), 0.35);
	COLOR = vec4(c.rgb, c.a * strength * band * fade) * COLOR;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("hidden_rows", hidden_rows)
	_refl_mats[hidden_rows] = m
	return m


static var _mist_tex: ImageTexture = null

static func _mist_texture(w: int) -> ImageTexture:
	if _mist_tex != null:
		return _mist_tex
	var h := int(MIST_H)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		# Más densa en el centro (la orilla) y se abre arriba y abajo, en escalones de alfa.
		var k := 1.0 - absf((y + 0.5) / h * 2.0 - 1.0)
		var a := floorf(k * 5.0) / 5.0 * 0.55
		for x in w:
			img.set_pixel(x, y, Color(0.86, 0.93, 0.92, a))
	_mist_tex = ImageTexture.create_from_image(img)
	return _mist_tex


static var _mist_mat: ShaderMaterial = null

static func _mist_material(strength := 1.0) -> ShaderMaterial:
	if strength != 1.0:
		var m := _mist_material(1.0).duplicate() as ShaderMaterial
		m.set_shader_parameter("strength", strength)
		return m
	if _mist_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
// La bruma respira y se desplaza muy despacio; claros y espesuras a lo largo de la orilla.
uniform float strength = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float w = 0.7 + 0.3 * sin(UV.x * 12.566 + TIME * 0.25) * sin(UV.x * 31.4 - TIME * 0.11);
	w = floor(w * 5.0 + 0.5) / 5.0;
	COLOR = vec4(c.rgb, min(c.a * w * strength, 0.92)) * COLOR;
}
"""
		_mist_mat = ShaderMaterial.new()
		_mist_mat.shader = sh
	return _mist_mat


## Las nubes avanzan solas, muy despacio (además del parallax).
class CloudDrift extends Node:
	var layer: ParallaxLayer
	var speed := -3.0

	func _process(delta: float) -> void:
		if layer != null and is_instance_valid(layer):
			layer.motion_offset.x += speed * delta



# ---------------------------------------------------------------- Piezas por zona

static func _add_stars(pb: ParallaxBackground, level: int) -> void:
	if pb.get_node_or_null("LayerStars") != null:
		return
	var layer := ParallaxLayer.new()
	layer.name = "LayerStars"
	layer.motion_scale = Vector2(0.02, 0.0)
	layer.motion_mirroring = Vector2(Stars.W, 0)
	pb.add_child(layer)
	pb.move_child(layer, 0)  # detrás de las nubes
	var st := Stars.new()
	st.level = level
	layer.add_child(st)


static func _add_birds(pb: ParallaxBackground) -> void:
	if pb.get_node_or_null("LayerBirds") != null:
		return
	var layer := ParallaxLayer.new()
	layer.name = "LayerBirds"
	layer.motion_scale = Vector2(0.05, 0.0)
	pb.add_child(layer)
	var b := Birds.new()
	layer.add_child(b)


## Camino de luz del sol o la luna sobre el lago: rayitas horizontales que titilan, más anchas hacia abajo (más
## cerca), siempre bajo el astro (se queda en su x de pantalla aunque el lago se mueva con el parallax).
class LightPath extends Node2D:
	var frac_x := 0.8
	var col := Color.WHITE
	var depth := 96
	var _t := 0.0
	var _step := -1

	func _ready() -> void:
		material = TreeArt.additive()  # la luz se suma al agua (brilla también entre la bruma)

	func _process(delta: float) -> void:
		_t += delta
		global_position.x = roundf(get_viewport_rect().size.x * frac_x)
		var st := int(_t * 7.0)
		if st != _step:
			_step = st
			queue_redraw()

	func _draw() -> void:
		for r in range(0, depth, 2):
			var k := float(r) / depth
			var half := 3.0 + r * 0.28
			var a := (1.0 - k * 0.8) * 0.9
			a = floorf(a * 4.0 + 0.5) / 4.0
			if a <= 0.0:
				continue
			var h := absi(hash(Vector2i(r, _step)))
			var n := 1 + h % 3
			for i in n:
				var hh := absi(hash(Vector2i(r * 7 + i, _step / 2)))
				var w := 2.0 + float(hh % int(maxf(half, 3.0)))
				var x := float(hh % int(half * 2.0 + 1.0)) - half
				draw_rect(Rect2(roundf(x - w * 0.5), r, roundf(w), 1), Color(col.r, col.g, col.b, a))


## Cielo estrellado (estático, titila): nivel 1 pocas y débiles, nivel 2 muchas.
class Stars extends Node2D:
	const W := 1600.0
	var level := 2
	var _pts: Array = []
	var _t := 0.0
	var _step := -1

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242
		for i in (40 if level == 1 else 120):
			_pts.append([Vector2(rng.randi_range(0, int(W)), rng.randi_range(2, 150)), rng.randf(), rng.randi_range(0, 9)])

	func _process(delta: float) -> void:
		_t += delta
		var st := int(_t * 4.0)
		if st != _step:
			_step = st
			queue_redraw()

	func _draw() -> void:
		var base := 0.45 if level == 1 else 1.0
		for p in _pts:
			var tw := 0.5 + 0.5 * sin(_t * (1.0 + p[1] * 2.0) + p[1] * 20.0)
			var a := floorf((0.35 + tw * 0.65) * base * 4.0) / 4.0
			var c := Color(0.86, 0.9, 1.0, a)
			var pos: Vector2 = p[0]
			draw_rect(Rect2(pos, Vector2.ONE), c)
			if p[2] == 0 and level == 2:  # algunas grandes: cruz de 3 px
				draw_rect(Rect2(pos + Vector2(-1, 0), Vector2(3, 1)), Color(c.r, c.g, c.b, a * 0.5))
				draw_rect(Rect2(pos + Vector2(0, -1), Vector2(1, 3)), Color(c.r, c.g, c.b, a * 0.5))


## Destellos sobre el agua: estrellas reflejadas (noche) o brillo turquesa del Gólem de Agua.
class WaterGlints extends Node2D:
	var top := 0.0
	var turquoise := false
	var _t := 0.0
	var _step := -1

	func _process(delta: float) -> void:
		_t += delta
		var st := int(_t * 5.0)
		if st != _step:
			_step = st
			queue_redraw()

	func _draw() -> void:
		var n := 70 if turquoise else 45
		var col := Color(0.45, 1.0, 0.92) if turquoise else Color(0.85, 0.9, 1.0)
		for i in n:
			var h := absi(hash(Vector2i(i, _step / 3 + i % 5)))
			if h % 3 != 0:
				continue
			var x := float(h % 1600)
			var y := top + float((h / 1600) % 70)
			var a := 0.55 - (y - top) / 70.0 * 0.35
			draw_rect(Rect2(x, roundf(y), 1 + (h % 2), 1), Color(col.r, col.g, col.b, a))


## Luciérnagas sobre el agua (zona E): puntitos que flotan y laten cerca de la orilla.
class Fireflies extends Node2D:
	var count := 10
	var foot := 0.0
	var width := 400.0
	var _pts: Array = []
	var _t := 0.0

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for i in count:
			_pts.append([rng.randf() * width, rng.randf_range(-40.0, 30.0), rng.randf() * TAU, rng.randf_range(0.5, 1.2)])

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for p in _pts:
			var pos := Vector2(p[0] + sin(_t * 0.4 * p[3] + p[2]) * 14.0, foot + p[1] + sin(_t * 0.9 * p[3] + p[2] * 2.0) * 6.0).round()
			var a := 0.5 + 0.5 * sin(_t * 2.3 * p[3] + p[2])
			a = floorf(a * 3.0 + 0.5) / 3.0
			if a <= 0.0:
				continue
			var c := Color(0.85, 1.0, 0.5, a)
			draw_rect(Rect2(pos, Vector2.ONE), c)
			draw_rect(Rect2(pos + Vector2(-1, 0), Vector2(3, 1)), Color(c.r, c.g, c.b, a * 0.35))
			draw_rect(Rect2(pos + Vector2(0, -1), Vector2(1, 3)), Color(c.r, c.g, c.b, a * 0.35))


## Bandadas lejanas (zona A): 3–5 pájaros en V que cruzan el cielo de vez en cuando, aleteando.
class Birds extends Node2D:
	var _flock: Array = []
	var _wait := 4.0
	var _t := 0.0
	var _x := 0.0
	var _y := 0.0
	var _dir := 1.0

	func _process(delta: float) -> void:
		_t += delta
		if _flock.is_empty():
			_wait -= delta
			if _wait <= 0.0:
				_start()
			return
		_x += _dir * 24.0 * delta
		if absf(_x) > 440.0:
			_flock.clear()
			_wait = randf_range(14.0, 26.0)
		queue_redraw()

	func _start() -> void:
		_dir = 1.0 if randf() < 0.5 else -1.0
		_x = -420.0 * _dir
		_y = randf_range(30.0, 90.0)
		var n := randi_range(3, 5)
		for i in n:
			_flock.append(Vector2(-i * 9.0 * _dir + randf_range(-2, 2), (i % 2) * 5.0 + i * 2.0 + randf_range(-1, 1)))

	func _draw() -> void:
		var vw := get_viewport_rect().size.x
		for i in _flock.size():
			var o: Vector2 = _flock[i]
			var p := Vector2(vw * 0.5 + _x + o.x, _y + o.y).round()
			var up := int(_t * 6.0 + i) % 2 == 0
			var c := Color(0.12, 0.16, 0.2, 0.75)
			# V de 5 px de ancho: el cuerpo y dos alas que suben y bajan.
			var wing := -1.0 if up else 1.0
			draw_rect(Rect2(p, Vector2.ONE), c)
			draw_rect(Rect2(p + Vector2(-1, minf(wing, 0.0)), Vector2.ONE), c)
			draw_rect(Rect2(p + Vector2(1, minf(wing, 0.0)), Vector2.ONE), c)
			draw_rect(Rect2(p + Vector2(-2, wing), Vector2.ONE), c)
			draw_rect(Rect2(p + Vector2(2, wing), Vector2.ONE), c)
