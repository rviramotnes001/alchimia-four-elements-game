class_name GrassLayer
extends Node2D
## Capa de pasto procedural: se llena sola sobre las superficies con pasto del ForegroundTile de la sala.
##  - Donde va la mata: se lee el arte real de cada tile (primer píxel opaco de cada columna), así sigue las
##    pendientes y el borde de pasto exacto. Solo se planta donde el borde del tile es verde (la roca no lleva).
##  - Colores: salen de los píxeles de pasto del propio tile (oscuro en la base, claro en la punta), por lo que
##    combina con cualquier sector y con la oscuridad de la sala.
##  - Vida: el viento la mece (viaja en ola, en pasos de 1 px para que sea nítido) y se aparta al pasar el jugador.
##    Algunas matas llevan una florecita.
## Se dibuja por tramos de 192 px y solo se actualiza lo que está en pantalla.

const CHUNK := 192.0
const DENSITY := 0.34  # matas por columna de píxel de superficie
const BEND_RADIUS := 14.0
const FLOWER_COLORS := [Color(0.98, 0.96, 0.85), Color(1.0, 0.86, 0.35), Color(0.95, 0.55, 0.65), Color(0.6, 0.75, 1.0)]

var _chunks := {}
var _player: Node2D
var time := 0.0
var player_pos := Vector2(-9999, -9999)
var player_vel := Vector2.ZERO
var _prev_vy := 0.0
var _was_floor := true


class Chunk extends Node2D:
	var clumps: Array = []
	var grass: GrassLayer
	var base_col := Color(0.2, 0.4, 0.15)
	var tip_col := Color(0.5, 0.75, 0.3)
	var dark_col := Color(0.14, 0.3, 0.12)

	func _ready() -> void:
		set_process(false)
		var n := VisibleOnScreenNotifier2D.new()
		n.rect = Rect2(position.x - 8, -4000, GrassLayer.CHUNK + 16, 9000)
		n.position = -position
		add_child(n)
		n.screen_entered.connect(set_process.bind(true))
		n.screen_exited.connect(set_process.bind(false))

	func _process(delta: float) -> void:
		var pp := grass.player_pos
		var pv := grass.player_vel
		var dt := minf(delta, 0.05)
		for c in clumps:
			var dx: float = c.x - pp.x
			var near := absf(dx) < GrassLayer.BEND_RADIUS and absf(c.y - pp.y) < 14.0
			if near:
				var fall := 1.0 - absf(dx) / GrassLayer.BEND_RADIUS
				# Empujón en la dirección en que camina el jugador + leve apartarse mientras está encima.
				c.vel += clampf(pv.x / 110.0, -1.5, 1.5) * fall * 70.0 * dt
				c.vel += signf(dx if dx != 0.0 else 1.0) * fall * 10.0 * dt
			# Resorte amortiguado (rebota un poco y se calma): se siente suave y orgánico.
			var acc: float = -48.0 * c.bend - 5.5 * c.vel
			c.vel += acc * dt
			c.bend = clampf(c.bend + c.vel * dt, -3.4, 3.4)
			if absf(c.bend) < 0.004 and absf(c.vel) < 0.01:
				c.bend = 0.0
				c.vel = 0.0
		queue_redraw()

	func _draw() -> void:
		var t := grass.time
		for c in clumps:
			var wind := sin(t * 1.35 + c.x * 0.045) + 0.5 * sin(t * 2.6 + c.x * 0.12 + c.phase)
			for b in c.blades:
				var h: int = b.h
				var off := roundf(wind * float(h) * 0.16 + b.lean * float(h) * 0.12 + c.bend * float(h) / 6.0)
				var base_h := int(ceilf(h * 0.5))
				var x: float = c.x + b.dx
				# base (recta) y punta (con el viento): dos tramos, para que se vea pixel-art y no una línea inclinada
				draw_rect(Rect2(x, c.y - base_h + 1.0, 1, base_h), base_col if b.shade == 0 else dark_col)
				var mid := roundf(off * 0.5)
				if h - base_h > 1:
					draw_rect(Rect2(x + mid, c.y - base_h - (h - base_h) / 2 + 1.0, 1, (h - base_h) / 2 + 1), base_col)
				draw_rect(Rect2(x + off, c.y - h, 1, 1), tip_col)
			if c.flower != null:
				var top: float = c.blades[0].h
				var fo := roundf(wind * top * 0.16 + c.bend * top / 6.0)
				draw_rect(Rect2(c.x + c.blades[0].dx + fo - 1.0, c.y - top - 1.0, 2, 2), c.flower)


func build(layer: TileMapLayer, seed_value: int, waters: Array[Rect2] = []) -> void:
	if layer == null or layer.tile_set == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var tile_size := float(layer.tile_set.tile_size.x)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.022
	var images := {}
	var surface_cache := {}  # "sid:x,y" -> PackedInt32Array con la Y del borde por columna (-1 = no pasto)
	var greens: Array = []
	var clumps: Array = []
	for cell in layer.get_used_cells():
		if layer.get_cell_source_id(cell + Vector2i.UP) != -1:
			continue
		var sid := layer.get_cell_source_id(cell)
		var coords := layer.get_cell_atlas_coords(cell)
		var key := "%d:%d,%d" % [sid, coords.x, coords.y]
		if not surface_cache.has(key):
			surface_cache[key] = _scan_tile(layer, sid, coords, images, greens)
		var cols: PackedInt32Array = surface_cache[key]
		if cols.is_empty():
			continue
		var origin := layer.position + Vector2(cell) * tile_size
		for cx in cols.size():
			if cols[cx] < 0:
				continue
			# Parches: el ruido decide dónde hay pasto (denso) y dónde queda el suelo limpio.
			var patch := smoothstep(0.38, 0.62, noise.get_noise_1d(origin.x + cx) * 0.5 + 0.5)
			if rng.randf() > DENSITY * 2.1 * patch:
				continue
			var under_water := false
			for wr in waters:
				if wr.has_point(Vector2(origin.x + cx, origin.y + cols[cx] - 2.0)):
					under_water = true
					break
			if under_water:
				continue
			var blades: Array = []
			for k in rng.randi_range(1, 3):
				blades.append({"dx": k - 1 if k > 0 else 0, "h": rng.randi_range(2, 6) - (1 if k > 2 else 0),
						"lean": rng.randf_range(-1.0, 1.0), "shade": rng.randi() % 3 if k > 0 else 0})
			var tallest := 0
			for b in blades:
				tallest = maxi(tallest, b.h)
			blades.sort_custom(func(a, b): return a.h > b.h)
			clumps.append({"x": origin.x + cx, "y": origin.y + cols[cx], "blades": blades, "bend": 0.0, "vel": 0.0,
					"phase": rng.randf() * TAU, "flower": FLOWER_COLORS[rng.randi() % FLOWER_COLORS.size()] if rng.randf() < 0.05 else null})
	if clumps.is_empty():
		return
	# Paleta a partir del pasto real: oscuro / medio / claro por luminosidad.
	greens.sort_custom(func(a: Color, b: Color): return a.get_luminance() < b.get_luminance())
	var dark := Color(0.14, 0.3, 0.12)
	var mid := Color(0.22, 0.45, 0.16)
	var light := Color(0.5, 0.75, 0.3)
	if greens.size() >= 6:
		dark = greens[int(greens.size() * 0.1)]
		mid = greens[int(greens.size() * 0.45)]
		light = greens[int(greens.size() * 0.9)]
	for c in clumps:
		var ci := int(c.x / CHUNK)
		if not _chunks.has(ci):
			var ch := Chunk.new()
			ch.grass = self
			ch.position = Vector2(ci * CHUNK, 0)
			ch.base_col = mid
			ch.tip_col = light
			ch.dark_col = dark
			_chunks[ci] = ch
			add_child(ch)
		# Las coordenadas del chunk son del mundo: el nodo se queda en el origen y solo se usa para agrupar.
		(_chunks[ci] as Chunk).clumps.append(c)
	for ch in _chunks.values():
		ch.position = Vector2.ZERO


func _process(delta: float) -> void:
	time += delta
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node2D
	if _player:
		player_pos = _player.global_position - global_position
		var body := _player as CharacterBody2D
		if body:
			player_vel = body.velocity
			var on_floor := body.is_on_floor()
			if on_floor and not _was_floor and _prev_vy > 90.0:
				_land_pulse(player_pos, clampf((_prev_vy - 90.0) / 300.0, 0.15, 1.0))
			_was_floor = on_floor
			_prev_vy = body.velocity.y


## Al aterrizar, las matas cercanas se agitan hacia afuera con más fuerza cuanto más fuerte la caída.
func _land_pulse(pos: Vector2, strength: float) -> void:
	for ch in _chunks.values():
		for c in (ch as Chunk).clumps:
			var dx: float = c.x - pos.x
			if absf(dx) < 26.0 and absf(c.y - pos.y) < 16.0:
				c.vel += signf(dx if dx != 0.0 else (1.0 if randf() < 0.5 else -1.0)) * (1.0 - absf(dx) / 26.0) * 16.0 * strength


## Para cada columna del tile: Y (en px del tile) del primer píxel opaco si es verde, o -1. Vacío si ninguna columna sirve.
func _scan_tile(layer: TileMapLayer, sid: int, coords: Vector2i, images: Dictionary, greens: Array) -> PackedInt32Array:
	var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
	if src == null or src.texture == null:
		return PackedInt32Array()
	if not images.has(src.texture):
		var im := src.texture.get_image()
		if im.is_compressed():
			im.decompress()
		images[src.texture] = im
	var img: Image = images[src.texture]
	var rect := src.get_tile_texture_region(coords)
	var out := PackedInt32Array()
	var any := false
	for x in rect.size.x:
		var found := -1
		for y in mini(rect.size.y, 12):
			var c := img.get_pixel(rect.position.x + x, rect.position.y + y)
			if c.a > 0.9:
				if c.g > c.r * 1.05 and c.g > c.b * 1.1:
					found = y
					if greens.size() < 400:
						greens.append(Color(c.r, c.g, c.b, 1.0))
						var c2 := img.get_pixel(rect.position.x + x, rect.position.y + mini(y + 1, rect.size.y - 1))
						if c2.a > 0.9:
							greens.append(Color(c2.r, c2.g, c2.b, 1.0))
				break
		out.append(found)
		any = any or found >= 0
	return out if any else PackedInt32Array()
