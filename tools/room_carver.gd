extends RefCounted
## Agrega bloques de terreno (Main Grass, fuente 0) a una sala ya hecha, sin Terrain Set (el tileset no lo
## tiene): cada celda elige su pieza del atlas según qué lados tienen tierra (como "Match Sides"), las celdas
## viejas que tocan lo nuevo se vuelven a elegir, y la sombra interior se recalcula con TerrainTools.shade.
## Uso (desde el juego en ejecución, sala instanciada con GEN_EDIT_STATE_MAIN):
##   load("res://tools/room_carver.gd").add_blocks(ground_layer, [[col0, col1, fila0, fila1], ...])
## Bloques = rectángulos inclusivos en celdas. Se recomienda mínimo 2x2 (el atlas no tiene piezas de 1 tile).


static func pick(solid: Dictionary, c: Vector2i) -> Vector2i:
	var u := solid.has(c + Vector2i.UP)
	var r := solid.has(c + Vector2i.RIGHT)
	var d := solid.has(c + Vector2i.DOWN)
	var l := solid.has(c + Vector2i.LEFT)
	var h := absi((c.x * 73856093) ^ (c.y * 19349663))
	if not u and r and d and l: return Vector2i(1 + h % 4, 2)
	if not u and r and d and not l: return Vector2i(0, 2)
	if not u and not r and d and l: return Vector2i(5, 2)
	if u and r and d and not l: return Vector2i(0, 3 + h % 4)
	if u and not r and d and l: return Vector2i(5, 3 + h % 4)
	if u and r and not d and l: return Vector2i(1 + h % 4, 7)
	if u and r and not d and not l: return Vector2i(0, 7)
	if u and not r and not d and l: return Vector2i(5, 7)
	if not u and not d: return Vector2i(1 + h % 4, 2)
	return Vector2i(2 + h % 2, 4 + (h / 2) % 2)


static func _mask(solid: Dictionary, c: Vector2i) -> int:
	return int(solid.has(c + Vector2i.UP)) | int(solid.has(c + Vector2i.RIGHT)) << 1 \
			| int(solid.has(c + Vector2i.DOWN)) << 2 | int(solid.has(c + Vector2i.LEFT)) << 3


static func add_blocks(g: TileMapLayer, blocks: Array) -> int:
	var old := {}
	for c in g.get_used_cells():
		old[c] = true
	var solid := old.duplicate()
	var newc := {}
	for b in blocks:
		for y in range(b[2], b[3] + 1):
			for x in range(b[0], b[1] + 1):
				var c := Vector2i(x, y)
				if not old.has(c):
					newc[c] = true
				solid[c] = true
	# Celdas viejas cuyo contorno cambió (tocan lo nuevo): se vuelven a elegir.
	var touched := {}
	for c in newc:
		for dv in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + dv
			if old.has(n) and _mask(old, n) != _mask(solid, n) and g.get_cell_source_id(n) == 0:
				touched[n] = true
	# Capa temporal: lo nuevo + lo tocado + un anillo de celdas viejas (para que la sombra vea a sus vecinos).
	var tmp := TileMapLayer.new()
	tmp.tile_set = g.tile_set
	var ring := {}
	for c in newc.keys() + touched.keys():
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var n := Vector2i(c.x + dx, c.y + dy)
				if old.has(n) and not touched.has(n):
					ring[n] = true
	for c in ring:
		tmp.set_cell(c, g.get_cell_source_id(c), g.get_cell_atlas_coords(c), g.get_cell_alternative_tile(c))
	for c in newc.keys() + touched.keys():
		tmp.set_cell(c, 0, pick(solid, c))
	TerrainTools.shade(tmp)
	for c in newc.keys() + touched.keys():
		g.set_cell(c, 0, tmp.get_cell_atlas_coords(c))
	tmp.free()
	return newc.size()
