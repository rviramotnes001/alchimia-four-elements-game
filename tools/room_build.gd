extends RefCounted
## Arma una versión con más niveles de una sala ya hecha (uso desde el juego en ejecución con game_eval):
##   load("res://tools/room_build.gd").build("res://rooms/b1.tscn", bloques, cofres, semillas, enemigos)
## bloques: [[col0, col1, fila0, fila1], ...] (tools/room_carver.gd)
## cofres:  [[nombre, Vector2, loot], ...]          (scripts/chest.gd, detrás de Erek)
## semillas:[[nombre, Vector2, grow_tiles], ...]    (scripts/water_seed.gd: lugar para el Agua)
## enemigos:[[escena, nombre, Vector2], ...]
## Guarda la sala conservando su uid.


static func build(path: String, blocks: Array, chests: Array = [], seeds: Array = [], enemies: Array = []) -> Array:
	var header := FileAccess.open(path, FileAccess.READ).get_line()
	var ps: PackedScene = load(path)
	var r := ps.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var g := r.get_node("ForegroundTile") as TileMapLayer
	var n: int = load("res://tools/room_carver.gd").add_blocks(g, blocks)
	var pz := r.get_node("Puzzle")
	for c in chests:
		var ch := Node2D.new()
		ch.name = c[0]
		ch.set_script(load("res://scripts/chest.gd"))
		ch.z_index = -2
		ch.position = c[1]
		ch.set("loot", c[2])
		pz.add_child(ch)
		ch.owner = r
	for s in seeds:
		var sd := Node2D.new()
		sd.name = s[0]
		sd.set_script(load("res://scripts/water_seed.gd"))
		sd.position = s[1]
		sd.set("grow_tiles", s[2])
		pz.add_child(sd)
		sd.owner = r
	for e in enemies:
		var m: Node = load(e[0]).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		m.name = e[1]
		m.position = e[2]
		var en := r.get_node_or_null("Enemies")
		if en == null:
			en = Node2D.new()
			en.name = "Enemies"
			r.add_child(en)
			en.owner = r
		en.add_child(m)
		m.owner = r
	var out := PackedScene.new()
	if out.pack(r) != OK:
		r.free()
		return ["pack error"]
	var err := ResourceSaver.save(out, path)
	r.free()
	# ResourceSaver quita el uid de la cabecera: se devuelve el original.
	var txt := FileAccess.get_file_as_string(path)
	var nl := txt.find("\n")
	if header.begins_with("[gd_scene") and nl > 0:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(header + txt.substr(nl))
		f.close()
	return [err, n]
