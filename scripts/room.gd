class_name Room
extends Node2D
## Sala del mundo. Cada sala es una escena (rooms/*.tscn) con este script en la raíz y:
##   ForegroundTile (TileMapLayer), Decor (Node2D con sprites),
##   Spawns (Node2D con Marker2D: "default", "left", "right"...),
##   Exits (Node2D con RoomExit), más enemigos/objetos.
## El jugador y el HUD NO viven aquí: los pone el nodo World (scripts/world.gd).

const TILE := 16

@export var room_id: StringName = &""
## Clave de texto del nombre de la sala (se mostrará al entrar; aún sin sistema de textos).
@export var room_title: String = ""
@export var cols: int = 80
@export var rows: int = 24
## 0 = día claro; 1 = noche cerrada. Entre más adentro del bosque, más oscuro (CanvasModulate + linterna del jugador).
@export_range(0.0, 1.0) var darkness: float = 0.0


## Arena de jefe: si no está vacío, mientras esté activa (set_arena) la cámara queda fija en este rectángulo.
@export var arena_rect := Rect2()
var _arena_on := false
var _cam_ref: Camera2D
var _bg_orig := {}  # posición original de cada hijo de las capas del fondo


func _ready() -> void:
	_apply_darkness()
	_build_walls()
	_cover_below()
	_add_earth_texture()
	_add_earth_details()
	_add_earth_motes()
	_add_earth_glow()
	_add_earth_shade()
	_add_atmosphere()
	_add_foreground()
	_tint_background()
	_add_river()
	_add_lake_life()
	_river_fill()
	_add_grass()
	_fit_background()
	get_viewport().size_changed.connect(_on_viewport_resized)
	if OS.is_debug_build():
		_launch_if_standalone.call_deferred()


## F6 sobre una sala en el editor: en vez de quedarse sola (sin jugador), abre el mundo en esta sala.
func _launch_if_standalone() -> void:
	if get_tree().current_scene == self and room_id != &"":
		World.test_room = room_id
		get_tree().change_scene_to_file("res://scenes/world.tscn")


@export var grass_enabled := true


func _add_grass() -> void:
	if not grass_enabled:
		return
	var fg := get_node_or_null("ForegroundTile") as TileMapLayer
	if fg == null:
		return
	var g := GrassLayer.new()
	g.name = "Grass"
	g.z_index = 5  # delante de enemigos (z 4) y de Erek (z -1): les cubre los pies
	add_child(g)
	# Donde hay agua no crece pasto (el del fondo de una poza se vería delante del agua).
	var waters: Array[Rect2] = []
	for z in find_children("*", "WaterZone", true, false):
		var cs := z.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs and cs.shape is RectangleShape2D:
			var sz := (cs.shape as RectangleShape2D).size
			waters.append(Rect2(to_local(cs.global_position) - sz * 0.5, sz))
	# Ni sobre los picos: el pasto (z 5) los tapaba y se volvían una sorpresa.
	for hz in find_children("*", "Hazard", true, false):
		waters.append(Rect2(to_local((hz as Node2D).global_position) + Vector2(-22, -18), Vector2(44, 22)))
	g.build(fg, hash(String(room_id)), waters)


func _apply_darkness() -> void:
	_tint_sky()
	if darkness <= 0.01:
		return
	var cm := CanvasModulate.new()
	cm.name = "Ambient"
	cm.color = ambient_color()
	add_child(cm)


## Color de la penumbra de la sala (el del CanvasModulate). Se puede pedir antes de que la sala esté lista.
func ambient_color() -> Color:
	if darkness <= 0.01:
		return Color.WHITE
	var dark_col := Color(0.30, 0.30, 0.56)
	if SectorLook.has_look(_sector()):
		dark_col = SectorLook.get_look(_sector()).get("ambient_dark", dark_col)
	return Color(1, 1, 1).lerp(dark_col, darkness)


## Lo que hay que leer siempre (enemigos, picos) no se apaga con la penumbra: self_modulate = 1 / penumbra,
## así se ve con sus colores reales en todas las zonas. `n` es cualquier nodo dentro de la sala.
static func unlit_color(n: Node) -> Color:
	while n != null and not (n is Room):
		n = n.get_parent()
	if n == null:
		return Color.WHITE
	var c := (n as Room).ambient_color()
	return Color(1.0 / maxf(c.r, 0.05), 1.0 / maxf(c.g, 0.05), 1.0 / maxf(c.b, 0.05))


## Parte de la penumbra de la sala que SÍ afecta a los enemigos (0 = se ven con sus colores puros, 1 = como el resto).
## Con 0.45 siguen leyéndose sobre la decoración pero se sienten dentro de la oscuridad de la sala.
const ENEMY_SHADE := 0.45


## Como unlit_color, pero devolviendo a los enemigos una parte de la oscuridad de su sala.
static func enemy_color(n: Node) -> Color:
	var base := unlit_color(n)
	while n != null and not (n is Room):
		n = n.get_parent()
	if n == null:
		return base
	return base * Color.WHITE.lerp((n as Room).ambient_color(), ENEMY_SHADE)


## El cielo (CanvasLayer "Sky" del mundo) vira a azul-violeta noche según la oscuridad de la sala.
## Interior de la tierra con textura: sobre los tiles de relleno oscuro (y la tierra profunda de abajo) se dibuja
## la piedra "Cave back" del tileset, más visible cerca de la superficie y apagándose hacia lo hondo.
## Así el suelo deja de ser un bloque negro plano. Sin arte nuevo; `earth_texture = false` lo quita.
@export var earth_texture := false  # textura de piedra en la tierra: apagada (al creador le gusta mas el oscuro liso)
const EARTH_TEX := preload("res://art/Tiles/Forest/Most Cave.png")
const EARTH_REGION := Rect2(80, 144, 64, 64)   # piedra de fondo de cueva (sin bordes)
const EARTH_INTERIOR := [Vector2i(2, 4), Vector2i(3, 4), Vector2i(2, 5), Vector2i(3, 5),
	Vector2i(6, 3), Vector2i(13, 3), Vector2i(8, 5), Vector2i(11, 5)]
const EARTH_ALPHA_TOP := 1.0
const EARTH_ALPHA_DEEP := 0.6
const EARTH_FADE_CELLS := 7.0
const EARTH_BRIGHT_TOP := 1.6   # la piedra de cueva es muy oscura: se aclara cerca de la superficie
const EARTH_BRIGHT_DEEP := 1.15
## Tono cálido (café-rojizo) de la tierra: contrasta con el fondo frío (azul-verde) y separa lo jugable.
const EARTH_WARM := Color(1.3, 0.92, 0.78)


func _add_earth_texture() -> void:
	if not earth_texture:
		return
	var fg := get_node_or_null("ForegroundTile") as TileMapLayer
	if fg == null:
		return
	# Todas las capas de terreno ("ForegroundTile", "ForegroundTile2"...): la textura va encima de la última.
	var layers: Array[TileMapLayer] = []
	for n in get_children():
		if n is TileMapLayer and String(n.name).begins_with("ForegroundTile"):
			layers.append(n)
	var interior := {}
	for layer in layers:
		for c in layer.get_used_cells():
			if layer.get_cell_source_id(c) == 0 and layer.get_cell_atlas_coords(c) in EARTH_INTERIOR:
				interior[c] = true
	var cells: Array = []  # [celda, profundidad]
	for c in interior:
		var d := 0
		while d < 12 and interior.has(c + Vector2i(0, -d - 1)):
			d += 1
		# Distancia al borde en cualquier dirección (0 = toca una celda que no es interior): suaviza la textura
		# junto a pendientes y paredes, así no se ve una "escalera" de piedra pegada al borde.
		var edge := 2
		for r in [1, 2]:
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if not interior.has(c + Vector2i(dx, dy)):
						edge = mini(edge, r - 1)
		cells.append([c, d, edge])
	var deep: Array[Rect2] = []
	for n in get_children():
		if n is Control and n.name.begins_with("DeepEarth"):
			deep.append(Rect2(n.position, n.size))
	var node := Node2D.new()
	node.name = "EarthTexture"
	node.position = fg.position
	node.draw.connect(func() -> void:
		var tex_sz := EARTH_REGION.size
		for item in cells:
			var c: Vector2i = item[0]
			var p := Vector2(c) * TILE
			var k := clampf(float(item[1]) / EARTH_FADE_CELLS, 0.0, 1.0)
			var a := lerpf(EARTH_ALPHA_TOP, EARTH_ALPHA_DEEP, k)
			# Región que toca a esta celda dentro de la textura (repetida por coordenadas del mundo, sin costuras
			# entre celdas vecinas).
			var off := Vector2(fposmod(p.x, tex_sz.x), fposmod(p.y, tex_sz.y))
			var src := Rect2(EARTH_REGION.position + off, Vector2(TILE, TILE))
			var b := lerpf(EARTH_BRIGHT_TOP, EARTH_BRIGHT_DEEP, k)
			a *= [0.35, 0.7, 1.0][item[2]]
			node.draw_texture_rect_region(EARTH_TEX, Rect2(p, Vector2(TILE, TILE)), src, Color(b * EARTH_WARM.r, b * EARTH_WARM.g, b * EARTH_WARM.b, a))
		for r in deep:
			var rr := Rect2(r.position - node.position, Vector2(r.size.x, minf(r.size.y, 160.0)))
			var y := rr.position.y
			while y < rr.end.y:
				var x := floorf(rr.position.x / tex_sz.x) * tex_sz.x
				while x < rr.end.x:
					var cell := Rect2(Vector2(x, y), tex_sz).intersection(rr)
					if cell.has_area():
						var src2 := Rect2(EARTH_REGION.position + (cell.position - Vector2(x, y)), cell.size)
						node.draw_texture_rect_region(EARTH_TEX, cell, src2, Color(EARTH_BRIGHT_DEEP * EARTH_WARM.r, EARTH_BRIGHT_DEEP * EARTH_WARM.g, EARTH_BRIGHT_DEEP * EARTH_WARM.b, EARTH_ALPHA_DEEP))
					x += tex_sz.x
				y += tex_sz.y)
	add_child(node)
	move_child(node, layers[-1].get_index() + 1)


## Tierra con vida (sin textura): la tierra de relleno era un solo color plano y ocupaba un tercio de la pantalla.
## Ahora, cerca de la superficie, toma el color de la zona (cálido en A, rojizo en C, violeta en D...) y se
## oscurece hacia lo hondo en escalones de 4 px (se ve pixel art, no un filtro liso). Además lleva muy pocos
## detalles: piedritas y raíces finas en las primeras capas. `earth_shade = false` lo quita en una sala.
@export var earth_shade := false  # apagada por ahora (no convenció); se retoma más adelante
const EARTH_SHADE_DEFAULT := Color(0.34, 0.27, 0.24)


func _add_earth_shade() -> void:
	if not earth_shade or Engine.is_editor_hint():
		return
	var fg := get_node_or_null("ForegroundTile") as TileMapLayer
	if fg == null:
		return
	var tint: Color = SectorLook.get_look(_sector()).get("earth_col", EARTH_SHADE_DEFAULT)
	var layers: Array[TileMapLayer] = []
	for n in get_children():
		if n is TileMapLayer and String(n.name).begins_with("ForegroundTile"):
			layers.append(n)
	# Mapa (1 texel por celda) de dónde va la sombra: celdas de relleno + la tierra profunda de abajo.
	var pad := 8  # celdas extra abajo y a los lados (la tierra profunda sale de la sala)
	var W := cols + pad * 2
	var H := rows + pad * 2
	var mask := Image.create(W, H, false, Image.FORMAT_L8)
	var surf := PackedFloat32Array()
	surf.resize(W)
	surf.fill(1e9)
	for layer in layers:
		for c in layer.get_used_cells():
			var mx := c.x + pad
			if mx < 0 or mx >= W:
				continue
			surf[mx] = minf(surf[mx], float(c.y * TILE))
			if layer.get_cell_source_id(c) == 0 and layer.get_cell_atlas_coords(c) in EARTH_INTERIOR:
				var my := c.y + pad
				if my >= 0 and my < H:
					mask.set_pixel(mx, my, Color(1, 1, 1))
	for n in get_children():
		if n is Control and n.name.begins_with("DeepEarth"):
			var r := Rect2((n as Control).position - fg.position, (n as Control).size)
			for cy in range(int(floor(r.position.y / TILE)), int(ceil(r.end.y / TILE))):
				for cx in range(int(floor(r.position.x / TILE)), int(ceil(r.end.x / TILE))):
					if cx + pad >= 0 and cx + pad < W and cy + pad >= 0 and cy + pad < H:
						mask.set_pixel(cx + pad, cy + pad, Color(1, 1, 1))
	# Columnas sin terreno: superficie de la vecina más cercana (para las orillas de la tierra profunda).
	for i in W:
		if surf[i] > 1e8:
			var best := 1e9
			for d in range(1, W):
				if i - d >= 0 and surf[i - d] < 1e8:
					best = surf[i - d]
					break
				if i + d < W and surf[i + d] < 1e8:
					best = surf[i + d]
					break
			surf[i] = best if best < 1e8 else float(rows * TILE)
	var himg := Image.create(W, 1, false, Image.FORMAT_RF)
	for i in W:
		himg.set_pixel(i, 0, Color(surf[i] / 4096.0, 0, 0))
	var rect := ColorRect.new()
	rect.name = "EarthShade"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = fg.position - Vector2(pad, pad) * TILE
	rect.size = Vector2(W, H) * TILE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D mask_tex : filter_linear;
uniform sampler2D surf_tex : filter_linear;
uniform vec2 cells;
uniform vec4 tint : source_color;
void fragment() {
	vec2 px = UV * cells * 16.0;            // posición en px dentro del rectángulo
	vec2 p4 = floor(px / 4.0) * 4.0 + 2.0;  // escalones de 4 px (pixel art)
	float m = texture(mask_tex, p4 / (cells * 16.0)).r;
	float surf = texture(surf_tex, vec2(p4.x / (cells.x * 16.0), 0.5)).r * 4096.0;
	float depth = p4.y - (surf + 128.0);    // el rectángulo empieza 8 celdas arriba (pad)
	float a_t = clamp(1.0 - (depth - 28.0) / 110.0, 0.0, 1.0) * step(28.0, depth) * 0.3;
	float a_d = clamp((depth - 90.0) / 220.0, 0.0, 1.0) * 0.5;
	a_t = floor(a_t * 12.0) / 12.0;
	a_d = floor(a_d * 10.0) / 10.0;
	m = floor(m * 4.0) / 4.0;
	vec3 col = mix(vec3(0.0), tint.rgb, a_t / max(a_t + a_d, 0.0001));
	COLOR = vec4(col, (a_t + a_d) * m);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("mask_tex", ImageTexture.create_from_image(mask))
	mat.set_shader_parameter("surf_tex", ImageTexture.create_from_image(himg))
	mat.set_shader_parameter("cells", Vector2(W, H))
	mat.set_shader_parameter("tint", tint)
	rect.material = mat
	add_child(rect)
	# Detalles: piedritas y raíces finas, pocas, en las primeras capas de tierra.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(room_id) + 991
	var bits := Node2D.new()
	bits.name = "EarthBits"
	bits.position = fg.position
	var spots: Array = []
	for layer in layers:
		for c in layer.get_used_cells():
			if layer.get_cell_source_id(c) != 0 or not (layer.get_cell_atlas_coords(c) in EARTH_INTERIOR):
				continue
			var mx := c.x + pad
			var depth := float(c.y * TILE) - (surf[mx] if mx >= 0 and mx < W else 0.0)
			if depth >= 40.0 and depth <= 120.0 and rng.randf() < 0.07:
				spots.append([Vector2(c) * TILE + Vector2(rng.randi_range(2, 11), rng.randi_range(2, 12)), rng.randi_range(0, 2)])
	var stone := Color(tint.r * 1.3, tint.g * 1.3, tint.b * 1.3, 0.5)
	var stone_d := Color(tint.r * 0.6, tint.g * 0.6, tint.b * 0.6, 0.55)
	var root := Color(tint.r * 1.2, tint.g, tint.b * 0.75, 0.45)
	bits.draw.connect(func() -> void:
		for sp in spots:
			var q: Vector2 = sp[0]
			var kind: int = sp[1]
			if kind == 0:  # piedrita
				bits.draw_rect(Rect2(q, Vector2(3, 2)), stone)
				bits.draw_rect(Rect2(q + Vector2(0, 2), Vector2(3, 1)), stone_d)
			elif kind == 1:  # piedra plana
				bits.draw_rect(Rect2(q, Vector2(5, 1)), stone)
				bits.draw_rect(Rect2(q + Vector2(1, 1), Vector2(4, 1)), stone_d)
			else:  # raíz fina
				var x := q.x
				for k in 6:
					bits.draw_rect(Rect2(Vector2(x, q.y + k), Vector2(1, 1)), root)
					x += [0, 1, 0, -1, 0, 1][k])
	add_child(bits)
	# Los brillos y motas de la tierra van por encima de la sombra.
	for nm in ["EarthGlow", "EarthMotes"]:
		var g := get_node_or_null(nm)
		if g:
			move_child(g, get_child_count() - 1)


## Detalles de la tierra (art/Decorations/earth/ajustado/: piezas de Pixellab pasadas a la paleta del tileset):
## pasto colgante bajo cada saliente, raíces colgando de algunos techos y rocas medio enterradas sobre el pasto.
## Se colocan solos (misma semilla = mismo resultado). De momento solo en las salas de EARTH_DETAIL_ROOMS (prueba).
## &"*" = todas las salas. Para quitarlos de una sala, añade su id a EARTH_DECOR_SKIP.
const EARTH_DETAIL_ROOMS: Array[StringName] = [&"*"]
const EARTH_DECOR_SKIP: Array[StringName] = []
const EARTH_DIR := "res://art/Decorations/earth/ajustado/"


func _decor_on(list: Array[StringName]) -> bool:
	return room_id != &"" and not (room_id in EARTH_DECOR_SKIP) and (&"*" in list or room_id in list)


func _add_earth_details() -> void:
	if not _decor_on(EARTH_DETAIL_ROOMS) or not ResourceLoader.exists(EARTH_DIR + "hanging_grass_00.png"):
		return
	var terrain := {}
	var last: Node = null
	for n in get_children():
		if n is TileMapLayer and String(n.name).begins_with("ForegroundTile"):
			for c in (n as TileMapLayer).get_used_cells():
				var sid := (n as TileMapLayer).get_cell_source_id(c)
				if sid != 2:  # sin pilares
					# true = tierra "maciza" (Main Grass); las islas (Small Grass, Most Cave) cuentan como terreno
					# pero no llevan detalles: su dibujo ya tiene fondo de roca y el pasto quedaba flotando debajo.
					terrain[c] = terrain.get(c, false) or sid == 0
			last = n
	if last == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(room_id)) + 77
	# Zonas a respetar: puzzles, salidas, spawns, checkpoints (nada de rocas encima).
	var keep_out: Array[Vector2] = []
	for g in ["Puzzle", "Spawns", "Exits", "Enemies"]:
		var gn := get_node_or_null(g)
		if gn:
			for ch in gn.get_children():
				if ch is Node2D:
					keep_out.append((ch as Node2D).position)
	var node := Node2D.new()
	node.name = "EarthDetails"
	node.z_index = -2
	add_child(node)
	move_child(node, last.get_index() + 1)
	var tex := func(n: String) -> Texture2D: return load(EARTH_DIR + n + ".png")
	var put := func(t: Texture2D, pos: Vector2) -> void:
		var s := Sprite2D.new()
		s.texture = t
		s.centered = false
		s.position = pos
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.add_child(s)
	var cells: Array = terrain.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	# 1) Pasto colgante y raíces bajo cada saliente (celda de tierra con aire debajo), en tramos de 2 celdas.
	var used_under := {}
	for c: Vector2i in cells:
		if c.y >= rows - 2 or terrain.has(c + Vector2i.DOWN) or used_under.has(c) or not terrain[c]:
			continue
		if terrain.get(c + Vector2i.RIGHT, false) and not terrain.has(c + Vector2i(1, 1)):
			used_under[c] = true
			used_under[c + Vector2i.RIGHT] = true
			var base := Vector2(c.x * TILE, (c.y + 1) * TILE - 2)
			put.call(tex.call("hanging_grass_%02d" % rng.randi_range(0, 2)), base)
			if rng.randf() < 0.3:
				put.call(tex.call("roots_%02d" % rng.randi_range(0, 2)), base + Vector2(rng.randi_range(4, 12), 4))
	# (Bajo las islas no se pone nada: al creador no le gustó cómo quedaba.)
	# 2) Rocas medio enterradas sobre suelo plano (3 celdas planas seguidas), espaciadas.
	var next_x := -9999
	var row_y := -9999
	for c: Vector2i in cells:
		if c.y != row_y:
			row_y = c.y
			next_x = -9999
		if terrain.has(c + Vector2i.UP) or c.x < next_x or not terrain[c]:
			continue
		var flat := terrain.has(c + Vector2i.LEFT) and terrain.has(c + Vector2i.RIGHT) \
			and not terrain.has(c + Vector2i(-1, -1)) and not terrain.has(c + Vector2i(1, -1))
		if not flat or rng.randf() > 0.12:
			continue
		var pos := Vector2(c.x * TILE - 8, c.y * TILE - 24 + 9)  # 9 px hundida en el pasto
		var near := false
		for k in keep_out:
			if k.distance_to(pos + Vector2(16, 12)) < 56.0:
				near = true
		if near:
			continue
		put.call(tex.call("big_rock_%02d" % rng.randi_range(0, 2)), pos)
		next_x = c.x + 8


## Motas de luz (esporas) flotando sobre el interior oscuro de la tierra. `earth_motes = false` las quita.
@export var earth_motes := true


func _add_earth_motes() -> void:
	if not earth_motes:
		return
	var last: Node = null
	var interior := {}
	for n in get_children():
		if n is TileMapLayer and String(n.name).begins_with("ForegroundTile"):
			last = n
			for c in (n as TileMapLayer).get_used_cells():
				if (n as TileMapLayer).get_cell_source_id(c) == 0 and (n as TileMapLayer).get_cell_atlas_coords(c) in EARTH_INTERIOR:
					interior[c] = true
	if last == null or interior.size() < 30:
		return
	var m := EarthMotes.new()
	m.name = "EarthMotes"
	m.z_index = 0  # encima del terreno (z 0, va después en el árbol); el jugador nunca está dentro de la tierra
	add_child(m)
	move_child(m, last.get_index() + 1)
	m.setup(interior.keys(), TILE, hash(String(room_id)) + 5)


## Hongos y cristales que brillan (y algún fósil raro) dentro de la tierra oscura, pegados a la orilla (1–2 celdas
## bajo el borde de piedra), pocos y separados. Hongos y cristales conservan su color (son la luz del subsuelo);
## los fósiles van pasados a la paleta del tileset. De momento solo en EARTH_GLOW_ROOMS (prueba).
const EARTH_GLOW_ROOMS: Array[StringName] = [&"*"]
const EARTH_GLOW_SPACING := 9  # celdas mínimas entre dos piezas


func _add_earth_glow() -> void:
	if not _decor_on(EARTH_GLOW_ROOMS) or not ResourceLoader.exists(EARTH_DIR + "glow_crystal_00.png"):
		return
	var interior := {}
	var last: Node = null
	for n in get_children():
		if n is TileMapLayer and String(n.name).begins_with("ForegroundTile"):
			last = n
			for c in (n as TileMapLayer).get_used_cells():
				if (n as TileMapLayer).get_cell_source_id(c) == 0 and (n as TileMapLayer).get_cell_atlas_coords(c) in EARTH_INTERIOR:
					interior[c] = true
	if last == null or interior.is_empty():
		return
	# Distancia de cada celda interior al borde (0 = toca algo que no es interior), hasta 3.
	var dist := func(c: Vector2i) -> int:
		for r in [1, 2, 3]:
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					if not interior.has(c + Vector2i(dx, dy)):
						return r - 1
		return 3
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(room_id)) + 313
	var near_edge: Array = []
	var deep: Array = []
	for c in interior:
		var d: int = dist.call(c)
		if d <= 1:
			near_edge.append(c)
		elif d >= 3:
			deep.append(c)
	near_edge.shuffle()
	var node := Node2D.new()
	node.name = "EarthGlow"
	node.z_index = 0  # encima del terreno
	add_child(node)
	move_child(node, last.get_index() + 1)
	var placed: Array[Vector2i] = []
	var want := clampi(near_edge.size() / 70, 1, 24)
	for c: Vector2i in near_edge:
		if placed.size() >= want:
			break
		var ok := true
		for q in placed:
			if absi(q.x - c.x) + absi(q.y - c.y) < EARTH_GLOW_SPACING:
				ok = false
				break
		if not ok:
			continue
		placed.append(c)
		var crystal := rng.randf() < 0.5
		var name := ("glow_crystal_%02d" if crystal else "glow_mushroom_%02d") % rng.randi_range(0, 2)
		var holder := Node2D.new()
		holder.position = Vector2(c) * TILE + Vector2(2, 4)
		node.add_child(holder)
		var glow := Sprite2D.new()
		glow.texture = TreeArt.soft_glow_texture(24)
		glow.material = TreeArt.additive()
		glow.position = Vector2(6, 6)
		var col := Color(0.45, 0.85, 1.0) if crystal else Color(0.35, 0.95, 0.85)
		glow.modulate = Color(col.r, col.g, col.b, 0.13)  # sobre roca (no negro) basta un halo suave
		holder.add_child(glow)
		var spr := Sprite2D.new()
		spr.texture = load(EARTH_DIR + name + ".png")
		spr.centered = false
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		holder.add_child(spr)
		# Brillo que late despacio, cada uno a su ritmo.
		var tw := glow.create_tween().set_loops()
		var t := rng.randf_range(1.6, 2.6)
		tw.tween_property(glow, "modulate:a", 0.2, t).set_trans(Tween.TRANS_SINE)
		tw.tween_property(glow, "modulate:a", 0.08, t).set_trans(Tween.TRANS_SINE)
	# Ahora que la tierra es roca (no negro), se le pueden incrustar cosas: fósiles y piedras enterradas,
	# en lo hondo (a 3+ celdas del borde), pocas y separadas. Sin brillo (son decoración).
	deep.shuffle()
	var deco_placed: Array[Vector2i] = []
	var put_deco := func(c: Vector2i, tex_name: String, offs: Vector2) -> void:
		var s := Sprite2D.new()
		s.texture = load(EARTH_DIR + tex_name + ".png")
		s.centered = false
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = Vector2(c) * TILE + offs
		node.add_child(s)
	var n_fossil := clampi(deep.size() / 160, 0, 3)
	var n_stone := clampi(deep.size() / 60, 0, 8)
	for c: Vector2i in deep:
		if n_fossil <= 0 and n_stone <= 0:
			break
		var ok := true
		for q in deco_placed + placed:
			if absi(q.x - c.x) + absi(q.y - c.y) < 7:
				ok = false
				break
		if not ok:
			continue
		deco_placed.append(c)
		if n_fossil > 0:
			n_fossil -= 1
			put_deco.call(c, "fossil_%02d" % rng.randi_range(0, 1), Vector2(rng.randi_range(-4, 4), rng.randi_range(0, 4)))
		else:
			n_stone -= 1
			put_deco.call(c, "buried_stone_%02d" % rng.randi_range(0, 2), Vector2(rng.randi_range(0, 4), rng.randi_range(0, 4)))
	# Tierra profunda de abajo (no son tiles): algunas piedras y, raro, un fósil en la franja que se ve.
	for n in get_children():
		if n is TextureRect and String(n.name).begins_with("DeepEarth"):
			var r := Rect2((n as Control).position, (n as Control).size)
			var count := int(r.size.x / 260.0)
			for i in count:
				var pos := Vector2(r.position.x + rng.randf_range(16, r.size.x - 32), r.position.y + rng.randf_range(20, 110))
				var s := Sprite2D.new()
				var fossil := rng.randf() < 0.15
				s.texture = load(EARTH_DIR + ("fossil_%02d" if fossil else "buried_stone_%02d") % rng.randi_range(0, 1 if fossil else 2) + ".png")
				s.centered = false
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				s.position = pos.floor()
				s.z_index = 1  # la tierra profunda va después en el árbol: así queda encima de ella
				node.add_child(s)


## Ambiente del sector (rayos de sol, hojas, polen, esporas, luciérnagas, neblina). `atmosphere = false` lo quita.
@export var atmosphere := true


func _add_atmosphere() -> void:
	if not atmosphere or room_id == &"" or Engine.is_editor_hint():
		return
	var a := Atmosphere.new()
	a.name = "Atmosphere"
	a.sector = _sector()
	a.room_size = pixel_size()
	a.darkness = darkness
	add_child(a)


## Primer plano (siluetas con parallax delante de la acción). `foreground = false` lo quita en esta sala;
## `foreground_leaves = false` quita solo las hojas de arriba (p. ej. en cuevas).
@export var foreground := false  # siluetas sueltas: apagadas (no gustaron); se cambia por una franja continua con parallax
@export var foreground_leaves := true
## Pasto/arbustos de abajo: apagados por defecto (sobre la tierra oscura se veían como manchas).
@export var foreground_bottom := false


func _add_foreground() -> void:
	if not foreground or room_id == &"" or Engine.is_editor_hint():
		return
	var f := ForegroundLayer.new()
	f.name = "Foreground"
	f.room_width = pixel_size().x
	f.seed_value = hash(String(room_id)) + 991
	f.with_leaves = foreground_leaves
	_foreground_anchors(f)
	if not foreground_bottom:
		f.bottom_anchors.clear()
	add_child(f)


## Dónde va el primer plano: abajo, junto a vegetación real de la sala (arbustos, plantas, árboles) y con la altura
## del suelo en ese punto; arriba, bajo los árboles grandes. Nunca delante de puzzles, cofres o checkpoints.
func _foreground_anchors(f: ForegroundLayer) -> void:
	var terrain := {}
	for n in get_children():
		if n is TileMapLayer and String(n.name).begins_with("ForegroundTile"):
			for c in (n as TileMapLayer).get_used_cells():
				terrain[c] = true
	var ground_at := func(x: float, near_y: float) -> float:
		# Superficie más cercana por encima/debajo de near_y en esa columna.
		var col := int(floor(x / TILE))
		var row := int(floor(near_y / TILE))
		for dy in range(-3, 6):
			var c := Vector2i(col, row + dy)
			if terrain.has(c) and not terrain.has(c + Vector2i.UP):
				return float(c.y * TILE)
		return near_y
	var avoid: Array[Vector2] = []
	for g in ["Puzzle"]:
		var gn := get_node_or_null(g)
		if gn:
			for ch in gn.get_children():
				if ch is Node2D:
					avoid.append((ch as Node2D).position)
	var free := func(x: float) -> bool:
		for a in avoid:
			if absf(a.x - x) < 110.0:
				return false
		return true
	var veg_words := ["bush", "Bush", "Plant", "plant", "Fern", "fern", "pine", "willow", "round", "Flower"]
	var tree_words := ["pine_l", "willow_l", "round", "Tree", "tree"]
	var bottoms: Array = []
	var tops: Array = []
	for g in ["Decor", "Props_m", "Props_b"]:
		var gn := get_node_or_null(g)
		if gn == null:
			continue
		for ch in gn.get_children():
			if not (ch is Node2D):
				continue
			var nm := String(ch.name)
			var pos := (ch as Node2D).position
			if veg_words.any(func(w): return nm.contains(w)) and free.call(pos.x):
				bottoms.append([pos.x, ground_at.call(pos.x, pos.y)])
			if g != "Decor" and tree_words.any(func(w): return nm.contains(w)) and free.call(pos.x):
				var h := 120.0
				if ch is Sprite2D and (ch as Sprite2D).texture:
					h = (ch as Sprite2D).texture.get_height()
				tops.append([pos.x, pos.y - h * 0.75])
	bottoms.sort_custom(func(a, b): return a[0] < b[0])
	tops.sort_custom(func(a, b): return a[0] < b[0])
	var last := -9999.0
	for b in bottoms:
		if b[0] - last >= 300.0:
			f.bottom_anchors.append(b)
			last = b[0]
	last = -9999.0
	for t in tops:
		if t[0] - last >= 420.0:
			f.top_anchors.append(t)
			last = t[0]


## El fondo (parallax) un poco más oscuro y azul que lo jugable, para que Erek, enemigos y piezas destaquen.
@export var background_tint := Color(0.8, 0.84, 0.95)


const DECOR_DIM := Color(0.86, 0.88, 0.92)


func _sector() -> String:
	return "golem" if room_id == &"golem" else String(room_id).left(1)


func _tint_background() -> void:
	var tint := background_tint
	var props_tint := Color(1, 1, 1).lerp(background_tint, 0.6)
	# Zonas con look propio (SectorLook): su tinte y su luz atmosférica en vez del azul general.
	if SectorLook.has_look(_sector()) and not Engine.is_editor_hint():
		var L := SectorLook.get_look(_sector())
		tint = L["bg_tint"]
		props_tint = L["props_b_tint"]
		var sl := SectorLook.new()
		sl.name = "SectorLook"
		sl.sector = _sector()
		add_child(sl)
		var gt: Color = L.get("ground_tint", Color.WHITE)
		for n in get_children():
			if (n is TileMapLayer and String(n.name).begins_with("ForegroundTile")) \
					or (n is TextureRect and String(n.name).begins_with("DeepEarth")):
				(n as CanvasItem).self_modulate = (n as CanvasItem).self_modulate * gt
	for bg in find_children("*", "ParallaxBackground", false, false):
		for layer in bg.get_children():
			if layer is ParallaxLayer:
				(layer as CanvasItem).modulate = (layer as CanvasItem).modulate * tint
	# Decoración del plano de juego (faroles, flores, árboles chicos, ruinas): un poco más apagada y fría que
	# Erek y los enemigos, para que lo que se mueve siempre se lea por encima de lo que adorna.
	# "Decor" (matas, flores, arbustos sueltos) estaba en z 0: se dibujaba DELANTE de Erek y de los enemigos
	# (z -1) y los tapaba. Va detrás de ellos (z -2); lo que deba ir delante vive en Props_f.
	var decor := get_node_or_null("Decor") as CanvasItem
	if decor and not Engine.is_editor_hint():
		decor.z_index = -2
	if not Engine.is_editor_hint():
		for dn in ["Props_m", "Decor", "Alquimia", "DecorZona"]:
			var d := get_node_or_null(dn) as CanvasItem
			if d:
				d.modulate = d.modulate * DECOR_DIM
	# Árboles grandes de atrás (dentro de la sala, detrás de lo jugable): a medio camino.
	var back := get_node_or_null("Props_b") as CanvasItem
	if back:
		back.modulate = back.modulate * props_tint


func _tint_sky() -> void:
	var sky := get_tree().root.find_child("Gradient", true, false) as CanvasItem
	if sky != null and sky.get_parent() != null and sky.get_parent().name == "Sky":
		var tw := sky.create_tween()
		var target := Color(1, 1, 1).lerp(Color(0.42, 0.4, 0.72), darkness)
		if SectorLook.has_look(_sector()):
			target *= SectorLook.get_look(_sector()).get("sky_tint", Color.WHITE)
		tw.tween_property(sky, "modulate", target, 0.5)


func pixel_size() -> Vector2:
	return Vector2(cols, rows) * TILE


## Punto de entrada (pies del jugador). Cae a "default" si no existe el pedido.
func get_spawn(spawn_name: StringName) -> Vector2:
	var spawns := get_node_or_null("Spawns")
	if spawns:
		var marker := spawns.get_node_or_null(NodePath(String(spawn_name)))
		if marker == null:
			marker = spawns.get_node_or_null("default")
		if marker is Node2D:
			return (marker as Node2D).global_position
	push_warning("Room %s: sin spawn '%s'." % [room_id, spawn_name])
	return global_position + Vector2(32, 0)


## La cámara puede bajar un poco más que el borde de la sala (la tierra de abajo ya está cubierta): así, con el
## suelo pegado al fondo de la sala, no queda Erek siempre en el tercio de abajo con medio cielo encima.
@export var camera_extra_bottom := 0.0


func apply_camera_limits(cam: Camera2D) -> void:
	_cam_ref = cam
	var pl := cam.get_parent()
	if pl != null and pl.has_method("set_lantern"):
		pl.set_lantern(darkness)
	if _arena_on and arena_rect.size != Vector2.ZERO:
		# Rectángulo del tamaño de la pantalla: la cámara no se puede mover (queda pegada arriba-izquierda).
		cam.limit_left = int(global_position.x + arena_rect.position.x)
		cam.limit_top = int(global_position.y + arena_rect.position.y)
		cam.limit_right = int(global_position.x + arena_rect.end.x)
		cam.limit_bottom = int(global_position.y + arena_rect.end.y)
		return
	var size := pixel_size()
	cam.limit_left = int(global_position.x)
	cam.limit_top = int(global_position.y)
	cam.limit_right = int(global_position.x + size.x)
	# Si la ventana es más alta que la sala, el espacio sobrante queda ABAJO (cubierto por tierra), nunca arriba.
	cam.limit_bottom = int(global_position.y + maxf(size.y + camera_extra_bottom, get_viewport_rect().size.y))


## Activa/desactiva la cámara fija de la arena (el jefe la llama al empezar y al morir).
func set_arena(on: bool) -> void:
	_arena_on = on
	if _cam_ref != null and is_instance_valid(_cam_ref):
		_cam_ref.limit_smoothed = true  # el encuadre se desliza hacia la arena en vez de saltar
		apply_camera_limits(_cam_ref)


## Lados con salida (RoomExit.ExitSide) de esta sala.
func exit_sides() -> Array:
	var sides := []
	for e in find_children("*", "RoomExit", true, false):
		sides.append((e as RoomExit).side)
	return sides


## Muro invisible en cada lado izquierdo/derecho que NO tiene salida.
func _build_walls() -> void:
	var sides := exit_sides()
	var size := pixel_size()
	if not sides.has(RoomExit.ExitSide.LEFT):
		_add_wall(Vector2(-8.0, size.y * 0.5), Vector2(16.0, size.y * 3.0))
	if not sides.has(RoomExit.ExitSide.RIGHT):
		_add_wall(Vector2(size.x + 8.0, size.y * 0.5), Vector2(16.0, size.y * 3.0))


func _add_wall(pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "Wall"
	body.position = pos
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	add_child(body)


func _on_viewport_resized() -> void:
	if _cam_ref != null and is_instance_valid(_cam_ref):
		apply_camera_limits(_cam_ref)
	_fit_background()


const BG_NEAR_SCALE := 2.0  # escala del arte de árboles cercanos (capa con relleno)
const DEEP_COLOR := Color("211b26")  # el interior oscuro de la tierra (Main Grass)


## Cubre el fondo de la sala con tierra oscura: las filas de borde inferior del terreno (con su contorno de
## piedra) quedan tapadas y la tierra sigue hacia abajo, así no se ve un "final" aunque la ventana sea alta.
## Deja las 2 primeras filas bajo la superficie (pasto y contorno) intactas en suelos de poca profundidad.
## Roca del relleno (tiles interiores 2..3 x 4..5 del atlas "Main Grass") como textura repetible para la
## tierra profunda. Si no se puede leer, color liso como antes.
static var _deep_tex: Texture2D


static func _deep_earth_texture(fg: TileMapLayer) -> Texture2D:
	if _deep_tex != null:
		return _deep_tex
	var src := fg.tile_set.get_source(0) as TileSetAtlasSource if fg.tile_set and fg.tile_set.has_source(0) else null
	if src and src.texture:
		var img := src.texture.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			# 8x8 tiles elegidos al azar entre los 4 de relleno (como hace el tilemap): así no se nota un patrón
			# repetido cada 32 px.
			var big := Image.create(128, 128, false, img.get_format())
			var rng := RandomNumberGenerator.new()
			rng.seed = 4242
			for ty in 8:
				for tx in 8:
					var v := Vector2i(2 + rng.randi_range(0, 1), 4 + rng.randi_range(0, 1))
					big.blit_rect(img, Rect2i(v * 16, Vector2i(16, 16)), Vector2i(tx, ty) * 16)
			_deep_tex = ImageTexture.create_from_image(big)
			return _deep_tex
	var plain := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	plain.fill(DEEP_COLOR)
	_deep_tex = ImageTexture.create_from_image(plain)
	return _deep_tex


func _cover_below() -> void:
	var fg := get_node_or_null("ForegroundTile") as TileMapLayer
	if fg == null:
		return
	var top := (rows - 2) * TILE
	# Fosos: columnas sin terreno en las filas de abajo (entre dos columnas con terreno, hasta 12 de ancho)
	# se dejan sin tierra para que el hueco no se vea tapado de negro.
	var used := {}
	for c in fg.get_used_cells():
		if c.y >= rows - 2:
			used[c.x] = true
	var segments: Array = []   # [x_ini_px, x_fin_px]
	var pit_walls: Array = []  # [columna_izq, columna_der] de las paredes de cada foso
	var start := -96.0
	if not used.is_empty():
		var xs: Array = used.keys()
		xs.sort()
		for i in range(1, xs.size()):
			var gap: int = xs[i] - xs[i - 1] - 1
			if gap > 0 and gap <= 12:
				# La tierra oscura no tapa la columna de pared del foso: así la pared de roca sigue hacia abajo.
				# Se respetan también la columna de pared y la de al lado (con el degradado de sombra del tile).
				var l_col: int = xs[i - 1]
				var r_col: int = xs[i]
				var l_in: int = 1 if fg.get_cell_source_id(Vector2i(l_col - 1, rows - 2)) >= 0 else 0
				var r_in: int = 1 if fg.get_cell_source_id(Vector2i(r_col + 1, rows - 2)) >= 0 else 0
				segments.append([start, float((l_col - l_in) * TILE)])
				pit_walls.append([l_col, r_col, l_in, r_in])
				start = float((r_col + 1 + r_in) * TILE)
	segments.append([start, cols * TILE + 96.0])
	var idx := fg.get_index() + 1
	# Pozas (Scenery) que llegan a las 2 filas de abajo: la tierra oscura empieza en el fondo de la poza, no encima.
	var pools: Array = []  # [x_ini, x_fin, y_fondo]
	for n in find_children("*", "Node2D", true, false):
		if str(n.get("kind")) == "pool" and n.get("width_tiles") != null and (n as Node2D).position.y > top:
			var o := (n as Node2D).position
			pools.append([o.x - 8.0, o.x + float(n.get("width_tiles")) * 16.0 + 8.0, o.y])
	for seg in segments:
		# Cortes en x: los bordes de cada poza dentro del tramo.
		var cuts: Array = [seg[0], seg[1]]
		for pl in pools:
			for x in [pl[0], pl[1]]:
				if x > seg[0] and x < seg[1]:
					cuts.append(x)
		cuts.sort()
		for i in range(cuts.size() - 1):
			var x0: float = cuts[i]
			var x1: float = cuts[i + 1]
			if x1 - x0 < 0.5:
				continue
			var y0: float = top
			for pl in pools:
				if (x0 + x1) * 0.5 > pl[0] and (x0 + x1) * 0.5 < pl[1]:
					y0 = maxf(y0, pl[2])
			# Tierra profunda (debajo de los tiles): la misma roca del relleno del tileset, repetida.
			var rect := TextureRect.new()
			rect.name = "DeepEarth"
			rect.texture = _deep_earth_texture(fg)
			rect.stretch_mode = TextureRect.STRETCH_TILE
			rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rect.position = Vector2(x0, y0)
			rect.size = Vector2(x1 - x0, 2400 - (y0 - top))
			add_child(rect)
			move_child(rect, idx)
			idx += 1
	# Las paredes del foso siguen hacia abajo (sin la esquina redondeada del borde de la sala), así no se
	# ven cortadas: se prolongan con el tile de pared de roca y el de sombra que va a su lado.
	for w in pit_walls:
		# [columna, columna interior (sombra) o -1, tile x de pared, tile x de sombra]
		var cols_def: Array = [[w[0], w[0] - 1, 5, 4, w[2]], [w[1], w[1] + 1, 0, 1, w[3]]]
		for cd in cols_def:
			var ref_src: int = fg.get_cell_source_id(Vector2i(cd[0], rows - 2))
			if ref_src < 0:
				continue
			# Solo filas 4-5 del bloque (la 3 lleva la roca bajo el pasto; la 6 y la 7, la franja inferior).
			for y in range(rows - 2, rows + 40):
				var k: int = 4 + (int(cd[0]) * 7 + y * 13) % 2
				if y >= rows - 1:
					fg.set_cell(Vector2i(cd[0], y), ref_src, Vector2i(cd[2], k))
				if cd[4] == 1:
					fg.set_cell(Vector2i(cd[1], y), ref_src, Vector2i(cd[3], k))


const RIVER_TEXTURE := "res://art/Background/Forest/nuevo/BGWater.png"

# ---------------------------------------------------------------- Fondo (decidido por el creador, 14 dic)
## Fondo de Pixellab (art/Background/Forest/nuevo/): solo nubes, bosque del fondo y el río delante de él. La fila
## de árboles cercanos (Layer2_BG01) está apagada en las salas: no quedaba bien con el arte nuevo.
## Bajo el río sigue el agua hasta abajo (para que nunca se vea el cielo debajo): las últimas filas del dibujo del
## agua repetidas hacia abajo, con la misma corriente, oscureciéndose a escalones. Antes era un rectángulo de un
## solo color y se veía como una franja plana con un corte recto.
const DEEP_ROWS := 36  # filas de abajo de nuevo/BGWater.png que se repiten


## Lago vivo (reflejo del bosque, bruma y orilla, BgLake) y nubes que avanzan solas.
func _add_lake_life() -> void:
	if Engine.is_editor_hint():
		return
	for bg in find_children("*", "ParallaxBackground", false, false):
		BgLake.apply(bg as ParallaxBackground, _sector())
		var clouds := (bg as ParallaxBackground).get_node_or_null("Layer0_BGClouds") as ParallaxLayer
		if clouds != null and get_node_or_null("CloudDrift") == null:
			var d := BgLake.CloudDrift.new()
			d.name = "CloudDrift"
			d.layer = clouds
			add_child(d)


func _river_fill() -> void:
	for bg in find_children("*", "ParallaxBackground", false, false):
		var river := (bg as ParallaxBackground).get_node_or_null("LayerRiver") as ParallaxLayer
		if river == null or river.get_node_or_null("Deep") != null:
			continue
		var img: Sprite2D = null
		for c in river.get_children():
			if c is Sprite2D:
				img = c
				break
		if img == null or img.texture == null:
			continue
		var src := img.texture.get_image()
		if src == null:
			continue
		if src.is_compressed():
			src.decompress()
		var rows := mini(DEEP_ROWS, src.get_height())
		var band := src.get_region(Rect2i(0, src.get_height() - rows, src.get_width(), rows))
		var deep := Sprite2D.new()
		deep.name = "Deep"
		deep.texture = ImageTexture.create_from_image(band)
		deep.centered = false
		deep.region_enabled = true
		deep.region_rect = Rect2(0, 0, src.get_width(), 600)
		deep.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		deep.modulate = img.modulate
		deep.material = _deep_material()
		# Empieza donde acaba el dibujo del agua (el agua ya no se funde por abajo: sigue en esta capa).
		deep.position = Vector2(img.position.x, img.position.y + src.get_height() * img.scale.y)
		river.add_child(deep)
		river.move_child(deep, img.get_index() + 1)


static var _deep_mat: ShaderMaterial = null

static func _deep_material() -> ShaderMaterial:
	if _deep_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
// Agua honda: la misma corriente lenta que el río y más oscura hacia abajo, a escalones (pixel art, sin degradado).
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float row = floor(UV.y / px.y);
	vec2 uv = UV;
	uv.x += TIME * 0.012 + floor(sin(row * 0.5 + TIME * 0.9) + 0.5) * px.x;
	vec4 c = texture(TEXTURE, uv);
	float luma = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 teal = vec3(0.14, 0.80, 0.74) * (0.55 + luma * 0.55);
	c.rgb = mix(c.rgb * 0.78, teal, 0.45);
	float dark = floor(clamp(row / 90.0, 0.0, 1.0) * 4.0) / 4.0;
	c.rgb *= 1.0 - dark * 0.35;
	c.a *= 0.85;
	COLOR = c * COLOR;
}
"""
		_deep_mat = ShaderMaterial.new()
		_deep_mat.shader = sh
	return _deep_mat


const RIVER_Y := 214.0        # altura (en pantalla, antes del parallax vertical) de la parte alta del río
const RIVER_SCALE_Y := 0.8    # alto del río respecto al arte


## Río lejano entre los árboles del fondo: una capa de parallax entre Layer1_BG01 y Layer2_BG01 con el agua
## (BGWater), ondulación suave, brillos y bordes difuminados. Se ve por los huecos de los árboles cercanos.
func _add_river() -> void:
	for bg in find_children("*", "ParallaxBackground", false, false):
		var pb := bg as ParallaxBackground
		var far := pb.get_node_or_null("Layer1_BG01")
		var near := pb.get_node_or_null("Layer2_BG01")
		if far == null or near == null or pb.get_node_or_null("LayerRiver") != null:
			continue
		# Salas con río ya en el fondo (Layer3_BGWater): se reutiliza esa capa, con el mismo estilo y lugar.
		var old := pb.get_node_or_null("Layer3_BGWater") as ParallaxLayer
		if old != null:
			old.name = "LayerRiver"
			old.motion_scale = Vector2(0.18, 0.0)
			for c in old.get_children():
				if c is Sprite2D:
					var os := c as Sprite2D
					os.position = Vector2(os.position.x, RIVER_Y)
					os.scale = Vector2(1.0, RIVER_SCALE_Y)
					os.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
					os.material = _river_material()
			pb.move_child(old, near.get_index())
			continue
		var tex := load(RIVER_TEXTURE) as Texture2D
		if tex == null:
			continue
		var layer := ParallaxLayer.new()
		layer.name = "LayerRiver"
		layer.motion_scale = Vector2(0.18, 0.0)
		layer.motion_mirroring = Vector2(tex.get_width(), 0)
		var spr := Sprite2D.new()
		spr.name = "Img"
		spr.texture = tex
		spr.centered = false
		spr.position = Vector2(0, RIVER_Y)
		spr.scale = Vector2(1.0, RIVER_SCALE_Y)
		spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		spr.material = _river_material()
		layer.add_child(spr)
		pb.add_child(layer)
		pb.move_child(layer, near.get_index())


static var _river_mat: ShaderMaterial = null  # (cambia el shader -> reinicia el juego para ver el cambio)

static func _river_material() -> ShaderMaterial:
	if _river_mat == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
// Agua lejana: corriente lenta, ondulación, destellos y bordes que se funden con el bosque.
void fragment() {
	vec2 uv = UV;
	uv.x += TIME * 0.012 + sin(uv.y * 26.0 + TIME * 0.9) * 0.004;
	uv.y += sin(uv.x * 18.0 + TIME * 0.7) * 0.006;
	vec4 c = texture(TEXTURE, uv);
	float glint = smoothstep(0.93, 1.0, sin(uv.x * 140.0 + TIME * 1.6) * sin(uv.y * 55.0 - TIME * 1.1));
	// Un poco más oscuro y más turquesa (como el agua de las pozas) pero conservando el color y los destellos del arte.
	float luma = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 teal = vec3(0.14, 0.80, 0.74) * (0.55 + luma * 0.55);
	c.rgb = mix(c.rgb * 0.78, teal, 0.45);
	c.rgb += vec3(0.30, 0.42, 0.42) * glint * 0.6;
	float edge = smoothstep(0.0, 0.28, UV.y);  // solo se funde arriba (orilla); abajo sigue el agua honda
	c.a *= edge * 0.85;
	COLOR = c * COLOR;
}
"""
		_river_mat = ShaderMaterial.new()
		_river_mat.shader = sh
	return _river_mat


## Fondo con parallax también vertical: en salas más altas que la pantalla las capas suben y bajan con la
## cámara (cada una a su velocidad horizontal) y el arte cubre todo el recorrido, sin cortes.
## El diseño del arte (posiciones y) vale para la cámara en el FONDO de la sala; al subir, las capas bajan.
## Se recalcula si cambia el tamaño de la ventana.
func _fit_background() -> void:
	var view_h := get_viewport_rect().size.y
	for bg in find_children("*", "ParallaxBackground", false, false):
		var pb := bg as ParallaxBackground
		# El fondo no debe escalarse con el zoom de la cámara (zonas de vistazo): se queda del tamaño de pantalla.
		pb.scroll_ignore_camera_zoom = true
		var extra := maxf(rows * TILE - view_h, 0.0)
		for layer in pb.get_children():
			if not (layer is ParallaxLayer):
				continue
			var pl := layer as ParallaxLayer
			if not _bg_orig.has(pl):
				_bg_orig[pl] = {"k": pl.motion_scale.x}
			var k: float = _bg_orig[pl].k
			if k <= 0.0:
				continue
			_widen_layer(pl)
			pl.motion_scale = Vector2(k, k)
			_tone_layer(pl, k)
			# Vuelve a asignar el espejo para que se repita lo necesario con el tamaño actual de la ventana.
			var m := pl.motion_mirroring
			pl.motion_mirroring = Vector2.ZERO
			pl.motion_mirroring = m
			for c in pl.get_children():
				if not _bg_orig[pl].has(c):
					_bg_orig[pl][c] = (c as CanvasItem).get("position")
				var base: Vector2 = _bg_orig[pl][c]
				if c is Control:
					var ctl := c as Control
					ctl.position = Vector2(base.x, base.y + k * extra)
					ctl.size.y = maxf(ctl.size.y, 2400.0)  # relleno bajo las colinas: cubre toda la caída
				elif c is Node2D:
					(c as Node2D).position = Vector2(base.x, base.y + k * extra)


## El espejo del parallax se queda corto en ventanas muy anchas (se ve el borde del arte). Se amplía el periodo
## a 4 copias (1600 px) para cubrir hasta pantallas ultra anchas.
func _widen_layer(pl: ParallaxLayer) -> void:
	if pl.has_meta("widened"):
		return
	pl.set_meta("widened", true)
	var period := pl.motion_mirroring.x
	if period <= 0.0:
		return
	# La capa con relleno verde (árboles cercanos) se agranda para que el arte cubra hasta abajo (fosos, bajo las
	# colinas) y no se vea el relleno plano. Se ancla arriba, así la copa de los árboles queda a la misma altura.
	# Solo la fila de árboles cercanos (su relleno se llama "Fill"); el agua honda del río también es un ColorRect.
	if pl.get_node_or_null("Fill") is ColorRect:
		for c in pl.get_children():
			if c is Sprite2D:
				(c as Sprite2D).scale *= BG_NEAR_SCALE
		period *= BG_NEAR_SCALE
		pl.motion_mirroring = Vector2(period, pl.motion_mirroring.y)
		for c in pl.get_children():
			if c is ColorRect:
				pl.move_child(c, 0)
	for c in pl.get_children().duplicate():
		if c is Sprite2D:
			for i in range(1, 4):
				var d := (c as Sprite2D).duplicate() as Sprite2D
				d.position.x += period * i
				pl.add_child(d)
		elif c is ColorRect:
			(c as ColorRect).size.x = period * 4.0
	pl.motion_mirroring = Vector2(period * 4.0, 0.0)



## Fondo apagado y de poco contraste (como en Insignia): menos brillo y saturación cuanto más cerca, así el fondo no
## compite con el jugador y el movimiento del parallax se nota mucho menos.
func _tone_layer(pl: ParallaxLayer, k: float) -> void:
	var o: Dictionary = _bg_orig[pl]
	var tint := Color(0.78, 0.84, 0.9, 0.55).lerp(Color(0.74, 0.6, 0.95, 0.7), darkness)  # nubes lejanas (moradas de noche)
	if k > 0.1 and k < 0.2:
		tint = Color(0.5, 0.62, 0.68, 0.92)          # copa del bosque
	elif k >= 0.2:
		tint = Color(0.4, 0.52, 0.57, 1.0)           # árboles cercanos
	# El ParallaxBackground vive en su propia capa y no lo toca el CanvasModulate: se oscurece aquí (noche azul-violeta).
	var night := Color(1, 1, 1).lerp(Color(0.5, 0.5, 0.82), darkness)
	tint = Color(tint.r * night.r, tint.g * night.g, tint.b * night.b, tint.a)
	for c in pl.get_children():
		# Nubes: el arte tiene el borde superior recto; se desvanece arriba y abajo (se veía cortado con el zoom-out).
		if k < 0.1 and c is Sprite2D:
			(c as Sprite2D).material = _cloud_material()
		if c is CanvasItem:
			if not o.has("mods"):
				o["mods"] = {}
			if not o.mods.has(c.name):
				o.mods[c.name] = c.modulate
			c.modulate = o.mods[c.name] * tint


static var _cloud_mat: ShaderMaterial = null

static func _cloud_material() -> ShaderMaterial:
	if _cloud_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tc.a *= smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.45, UV.y);\n\tCOLOR = c * COLOR;\n}\n"
		_cloud_mat = ShaderMaterial.new()
		_cloud_mat.shader = sh
	return _cloud_mat
