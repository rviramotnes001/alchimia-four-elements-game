extends RefCounted
## Specs de las salas del Capítulo 1 (B2 en adelante). Las genera SectorABuilder (build_chapter1 / build_only).
## Cadena principal (solo salidas izquierda/derecha): B1 → B2 → B3 → B4 → C1..C5 → D1..D5 → E1..E5.
## B2 a mano; B3..E5 generadas desde /tmp diseño (23 nov): salas grandes (88..128 columnas) con puzles variados.
## Plan completo en docs/CAPITULO1_SALAS.md. Son un primer borrador para que el creador las limpie:
## aquí no hay pieza de puzzle ni esencias colocadas (no existen sus escenas todavía).

const SW := "res://scenes/water_switch.tscn"   # palanca (needs_water = false)
const GATE := "res://scenes/gate.tscn"
const MPLAT := "res://scenes/moving_platform.tscn"
const CP := "res://scenes/checkpoint.tscn"


static func _f(n: int) -> Dictionary: return {"t": "flat", "n": n}
static func _r(n: int) -> Dictionary: return {"t": "rise", "n": n}
static func _d(n: int) -> Dictionary: return {"t": "drop", "n": n}
static func _u(l: int) -> Dictionary: return {"t": "up", "len": l}
static func _dn(l: int) -> Dictionary: return {"t": "down", "len": l}


## Completa el perfil con suelo plano hasta cubrir la sala (el perfil empieza en x = -2).
static func _pad(cols: int, segs: Array) -> Array:
	var used := 0
	for s in segs:
		if s.t == "flat":
			used += int(s.n)
		elif s.t == "up" or s.t == "down":
			used += int(s.len)
	var out := segs.duplicate()
	out.append(_f(maxi(cols + 6 - 2 - used, 1)))
	return out


static func _lever(name: String, x: int, targets: Array, y := -1) -> Dictionary:
	var o := {"scene": SW, "name": name, "x": x, "props": {"one_shot": true, "needs_water": false, "targets": targets}}
	if y >= 0:
		o["y"] = y
	return o


static func _gate(name: String, x: int, h := 8, open := false) -> Dictionary:
	return {"scene": GATE, "name": name, "x": x, "props": {"height_tiles": h, "open_height": h * 16.0 + 4.0, "is_open": open}}


## Plataforma de tiles (x, y = esquina superior izquierda, en tiles). travel (0,0) = isla fija.
static func _plat(name: String, x: int, y: int, w: int, travel := Vector2.ZERO, speed := 36.0, phase := 0.0) -> Dictionary:
	return {"scene": MPLAT, "name": name, "x": x, "y": y, "dx": 0, "dy": 0,
			"props": {"width_tiles": w, "travel": travel, "speed": speed, "start_phase": phase}}


const PLATE := "res://scenes/pressure_plate.tscn"
const RUNE := "res://scenes/rune.tscn"
const LOCK := "res://scenes/sequence_lock.tscn"


## Palanca con opciones: toggle (alterna), inverse (cierra estas cosas al activarse), timed (se apaga sola).
static func _lever2(name: String, x: int, targets: Array, y := -1, inverse := [], timed := 0.0, one_shot := false) -> Dictionary:
	var props := {"one_shot": one_shot, "needs_water": false, "targets": targets, "inverse_targets": inverse,
			"auto_reset_time": timed}
	var o := {"scene": SW, "name": name, "x": x, "props": props}
	if y >= 0:
		o["y"] = y
	return o


static func _plate(name: String, x: int, targets: Array, latch := 0.0, inverse := []) -> Dictionary:
	return {"scene": PLATE, "name": name, "x": x, "props": {"targets": targets, "inverse_targets": inverse, "latch_time": latch}}


static func _rune(name: String, x: int, lock: String, color: Color, y := -1) -> Dictionary:
	var o := {"scene": RUNE, "name": name, "x": x, "props": {"lock": lock, "rune_color": color}}
	if y >= 0:
		o["y"] = y
	return o


static func _lock(name: String, x: int, order: Array, targets: Array) -> Dictionary:
	return {"scene": LOCK, "name": name, "x": x, "props": {"order": order, "targets": targets}}


## Zona de vistazo de cámara (ver scripts/camera_zone.gd). x, y en tiles = centro de la zona.
static func _zone(name: String, x: int, y: int, w: int, h: int, zoom := 0.5) -> Dictionary:
	return {"script": "res://scripts/camera_zone.gd", "name": name, "x": x, "y": y, "dx": 0, "dy": 0,
			"props": {"size": Vector2(w, h), "zoom_level": zoom}}


static func _cp(id: StringName, x: int) -> Dictionary:
	return {"scene": CP, "name": "Checkpoint", "x": x, "props": {"checkpoint_id": id}}


static func _trees(cols: int, depth := 0.0) -> Array:
	# Entre más adentro del bosque (depth 0..1), más árboles, más juntos y más oscuros/raros.
	var dim := Color(0.58, 0.68, 0.68).lerp(Color(0.38, 0.44, 0.5), depth)
	var out := []
	var kinds := ["pine_l", "round_l", "willow_l"]
	var step := int(lerpf(22.0, 8.0, depth))
	var i := 0
	for x in range(6, cols - 4, step):
		var col := 0 if depth < 0.45 else (2 if i % 3 == 0 else 0)
		out.append({"tree": kinds[i % 3], "c": col, "x": float(x), "l": "b", "tint": dim, "flip": i % 2 == 1})
		if i % 2 == 0 and x > 12:
			out.append({"tree": "round_l" if i % 4 == 0 else "pine_l", "c": (i / 2) % 4 if depth < 0.4 else ((i / 2) % 2) * 2,
					"x": float(x + 7), "l": "m", "flip": false, "tint": Color(1, 1, 1).lerp(Color(0.7, 0.75, 0.85), depth)})
		i += 1
	# Árboles gigantes al fondo (más grandes que el resto) y adornos que no son suelo: troncos, arbustos y rocas.
	for gx in range(14, cols - 6, int(lerpf(34.0, 22.0, depth))):
		out.append({"tree": kinds[(gx / 7) % 3], "c": 0 if depth < 0.45 else 2, "x": float(gx), "l": "b",
				"scale": 1.55, "tint": dim.darkened(0.12 + 0.2 * depth), "flip": gx % 2 == 0})
	var orn := ["Bushes", "Tronco", "Big Rock", "Bushes", "Small Plant"]
	var oi := 0
	for ox in range(9, cols - 4, 9):
		out.append({"f": orn[oi % orn.size()], "x": float(ox + (oi * 3) % 5), "l": "b", "flip": oi % 2 == 1,
				"tint": Color(0.6, 0.68, 0.74).lerp(Color(0.4, 0.45, 0.62), depth)})
		oi += 1
	if depth > 0.3:
		# Capa extra de troncos lejanos para dar densidad.
		for x in range(3, cols - 2, maxi(step - 2, 6)):
			out.append({"tree": "pine_s" if x % 2 == 0 else "willow_s", "c": 0, "x": float(x), "l": "b", "tint": dim.darkened(0.15), "flip": x % 3 == 0})
	return out


static func _room(id: StringName, title: String, cols: int, rows: int, base: int, segs: Array, prev: StringName,
		next: StringName, enemies: Array, objects: Array, props := []) -> Dictionary:
	var exits := [{"side": RoomExit.ExitSide.LEFT, "room": prev, "spawn": &"right"}]
	if next != &"":
		exits.append({"side": RoomExit.ExitSide.RIGHT, "room": next, "spawn": &"left"})
	return {
		"id": id, "title": title, "cols": cols, "rows": rows, "base": base,
		"segments": [], "profile": _pad(cols, segs), "decor": true, "bg": true,
		"platforms": [], "pillars": [],
		"spawns": {"default": 4, "left": 3, "right": cols - 4},
		"exits": exits, "enemies": enemies, "dummies": [], "fixed": [], "objects": objects,
		"props": _trees(cols, DEPTH.get(id, 0.0)) + props,
		"darkness": DEPTH.get(id, 0.0),
		"river": true,
	}


static func _base_specs() -> Array:
	var F := _f
	var R := _r
	var D := _d
	var U := _u
	var Dn := _dn
	var stone := func(x: float) -> Dictionary:
		return {"f": "Big Element Rock Not Filled", "x": x, "l": "m", "flip": false}
	return [
		# ---------------- Sector B · Claro Cristalino ----------------
		# B2 · Cruce del Claro (SALA GRANDE, 144x54): ascenso en cuatro tramos, cada uno con su puzzle.
		#  1. Una palanca en lo alto de unas islas abre la primera compuerta (alterna: se puede volver a cerrar).
		#  2. Una placa en el valle abre la segunda compuerta solo unos segundos: hay que correr.
		#  3. Un elevador sube a la repisa; allí una palanca con cuenta atrás abre la entrada de la meseta.
		#  4. En la meseta, tres runas hay que golpearlas en el orden que muestra el panel; eso abre la salida.
		_room(&"b2", "ROOM_B2", 144, 54, 46,
			[F.call(20), U.call(4), F.call(14), Dn.call(4), F.call(6), Dn.call(4), F.call(14), U.call(4), F.call(10),
			R.call(6), F.call(12), U.call(4), F.call(16), Dn.call(4), F.call(12), D.call(6)], &"b1", &"b3",
			[{"k": "Rat", "x": 30}, {"k": "Wasp", "x": 104, "air": 3}, {"k": "Rat", "x": 126}],
			[_cp(&"cruce", 28),
			_plat("IslaA", 5, 43, 3), _plat("IslaB", 10, 40, 3),
			_lever2("PalancaA", 11, ["PuertaA"], 40), _gate("PuertaA", 41),
			_plate("Placa", 56, ["PuertaB"], 7.0), _gate("PuertaB", 73),
			_plat("Elevador", 75, 45, 3, Vector2(0, -80), 28.0),
			_lever2("PalancaT", 82, ["PuertaC"], -1, [], 9.0), _gate("PuertaC", 97),
			_rune("Runa1", 100, "Cerradura", Color(1.0, 0.35, 0.3)),
			_plat("IslaC", 103, 33, 3), _rune("Runa2", 104, "Cerradura", Color(0.4, 0.95, 0.45), 33),
			_rune("Runa3", 108, "Cerradura", Color(0.4, 0.6, 1.0)),
			_lock("Cerradura", 103, ["Runa3", "Runa1", "Runa2"], ["PuertaD"]), _gate("PuertaD", 120),
			_zone("Vistazo", 104, 31, 520, 400, 0.5)]),
		# B3 · Pozo de raíces (96x56). 1) 'Vaivén': la palanca abre la segunda compuerta y CIERRA la primera (se puede revertir). 2) Un elevador sube el acantilado de 8 tiles. 3) Islas hasta una palanca con cuenta atrás; hay que bajar y correr a la última compuerta.
		_room(&"b3", "ROOM_B3", 96, 56, 48,
			[F.call(16), U.call(4), F.call(8), R.call(8), F.call(10), Dn.call(4)], &"b2", &"b4",
			[{"k": "Wasp", "x": 46, "air": 3}, {"k": "Rat", "x": 62}],
			[_gate("PuertaA", 7, 8, true),
			_lever2("PalancaV", 11, ["PuertaB"], -1, ["PuertaA"], 0.0, false),
			_gate("PuertaB", 20, 8, false),
			_plat("Elevador", 22, 44, 3, Vector2(0, -128), 30.0, 0.0),
			_cp(&"pozo", 30),
			_plat("IslaA", 34, 33, 3, Vector2(0, 0), 36.0, 0.0),
			_plat("IslaB", 39, 30, 3, Vector2(0, 0), 36.0, 0.0),
			_plat("IslaC", 44, 27, 4, Vector2(0, 0), 36.0, 0.0),
			_lever2("PalancaT", 45, ["PuertaC"], 27, [], 12.0, false),
			_gate("PuertaC", 74, 8, false)]),
		# B4 · Santuario de las piedras (100x40): tres piedras elementales vacías en la terraza alta (meta del capítulo). Sin enemigos; vistazo de cámara sobre la terraza.
		_room(&"b4", "ROOM_B4", 100, 40, 32,
			[F.call(14), U.call(3), F.call(14), U.call(3), F.call(30), Dn.call(3), F.call(8), Dn.call(3)], &"b3", &"c1",
			[],
			[_cp(&"santuario", 8),
			_zone("Vistazo", 49, 24, 520, 300, 0.5)],
			[]),
		# C1 · Orilla (112x44): valle con el primer lobo. Una placa en el fondo abre la compuerta de la salida solo 7 s: hay que subir corriendo.
		_room(&"c1", "ROOM_C1", 112, 44, 34,
			[F.call(14), Dn.call(5), F.call(36), U.call(5), F.call(10), U.call(2), F.call(10)], &"b4", &"c2",
			[{"k": "Wolf", "x": 32}, {"k": "Rat", "x": 88}],
			[_plate("Placa", 46, ["PuertaPlaca"], 7.0, []),
			_gate("PuertaPlaca", 66, 8, false),
			_plat("IslaOrilla", 24, 36, 3, Vector2(0, 0), 36.0, 0.0)]),
		# C2 · Puente roto (128x48): cañón profundo. Plataformas móviles cruzan; una palanca en la isla del medio abre la reja de la meseta. Si caes, subes por la rampa de la izquierda.
		_room(&"c2", "ROOM_C2", 128, 48, 36,
			[F.call(12), Dn.call(8), F.call(36), R.call(8), F.call(14)], &"c1", &"c3",
			[{"k": "Wasp", "x": 40, "air": 4}, {"k": "Gota", "x": 86}, {"k": "Rat", "x": 108}],
			[_plat("H1", 19, 40, 3, Vector2(192, 0), 36.0, 0.0),
			_plat("IslaMedio", 36, 40, 4, Vector2(0, 0), 36.0, 0.0),
			_lever2("PalancaIsla", 38, ["Reja"], 40, [], 0.0, true),
			_plat("H2", 42, 39, 3, Vector2(144, 0), 36.0, 0.5),
			_gate("Reja", 72, 8, false),
			_zone("Vistazo", 40, 36, 720, 420, 0.5)]),
		# C3 · Tras la cascada (104x44): descanso con checkpoint. Una isla ayuda a subir el muro; arriba, una palanca con cuenta atrás abre la reja del final de la rampa.
		_room(&"c3", "ROOM_C3", 104, 44, 36,
			[F.call(12), U.call(4), F.call(12), R.call(6), F.call(10), Dn.call(6), F.call(6)], &"c2", &"c4",
			[{"k": "Gota", "x": 46}, {"k": "Rat", "x": 76}],
			[_cp(&"cascada", 18),
			_plat("IslaA", 22, 29, 3, Vector2(0, 0), 36.0, 0.0),
			_lever2("PalancaT", 30, ["Reja"], -1, [], 8.0, false),
			_gate("Reja", 52, 8, false)]),
		# C4 · Cueva del río (128x52): tres runas (una en lo alto) que se golpean en el orden del panel abren la reja.
		_room(&"c4", "ROOM_C4", 128, 52, 44,
			[F.call(14), U.call(4), F.call(12), U.call(4), F.call(16), Dn.call(4)], &"c3", &"c5",
			[{"k": "Rat", "x": 16}, {"k": "Wolf", "x": 90}],
			[_ctree("Runa1", 20, "round_l", 1, "Cerradura", COL_ORANGE),
			_plat("IslaA", 35, 33, 3, Vector2(0, 0), 36.0, 0.0),
			_ctree("Runa2", 36, "pine_s", 2, "Cerradura", COL_PURPLE, 33),
			_plat("IslaB", 40, 30, 3, Vector2(0, 0), 36.0, 0.0),
			_ctree("Runa3", 41, "pine_s", 1, "Cerradura", COL_RED, 30),
			_lock("Cerradura", 26, ["Runa3", "Runa1", "Runa2"], ["Reja"]),
			_gate("Reja", 62, 8, false)]),
		# C5 · La presa (120x48): compuertas en cadena. Cada palanca abre la siguiente compuerta y CIERRA la anterior (queda sellada atrás): hay que accionarlas en orden.
		_room(&"c5", "ROOM_C5", 120, 48, 40,
			[F.call(14), U.call(3), F.call(22), U.call(3), F.call(22), U.call(3), F.call(16)], &"c4", &"d1",
			[{"k": "Wolf", "x": 36}, {"k": "Wasp", "x": 74, "air": 3}],
			[_cp(&"presa", 8),
			_gate("Compuerta1", 22, 8, true),
			_lever2("Palanca1", 29, ["Compuerta2"], -1, ["Compuerta1"], 0.0, false),
			_gate("Compuerta2", 44, 8, false),
			_lever2("Palanca2", 52, ["Compuerta3"], -1, ["Compuerta2"], 0.0, false),
			_gate("Compuerta3", 58, 8, false),
			_lever2("Palanca3", 76, ["Compuerta4"], -1, ["Compuerta3"], 0.0, false),
			_gate("Compuerta4", 90, 8, false)]),
		# D1 · Entrada a las raíces (112x44): terrazas con un sátiro. Una palanca en la terraza alta abre la reja de bajada.
		_room(&"d1", "ROOM_D1", 112, 44, 36,
			[F.call(14), U.call(3), F.call(14), U.call(3), F.call(14), U.call(3), F.call(14), Dn.call(3), F.call(12)], &"c5", &"d2",
			[{"k": "Satyr", "x": 34}, {"k": "Mandrake", "x": 74}],
			[_cp(&"raices", 8),
			_lever2("Palanca", 58, ["Reja"], -1, [], 0.0, true),
			_gate("Reja", 84, 8, false)]),
		# D2 · Túnel de raíces (88x60): dos elevadores suben dos acantilados. En la repisa alta, una palanca con cuenta atrás abre la reja del descenso.
		_room(&"d2", "ROOM_D2", 88, 60, 52,
			[F.call(18), R.call(8), F.call(12), R.call(8), F.call(10), Dn.call(6), F.call(10)], &"d1", &"d3",
			[{"k": "Gota", "x": 26}, {"k": "Mandrake", "x": 66}],
			[_plat("Elevador1", 12, 52, 3, Vector2(0, -128), 30.0, 0.0),
			_plat("Elevador2", 24, 44, 3, Vector2(0, -128), 30.0, 0.5),
			_lever2("PalancaT", 34, ["Reja"], -1, [], 10.0, false),
			_gate("Reja", 52, 8, false)]),
		# D3 · Jardín de mandrágoras (120x44): suelo plano con mandrágoras. Una placa (7 s) abre la primera reja y una palanca la segunda.
		_room(&"d3", "ROOM_D3", 120, 44, 36,
			[], &"d2", &"d4",
			[{"k": "Mandrake", "x": 28}, {"k": "Mandrake", "x": 62}, {"k": "Mandrake", "x": 80}],
			[_cp(&"jardin", 12),
			_plate("Placa", 34, ["Reja1"], 7.0, []),
			_gate("Reja1", 50, 8, false),
			_lever2("Palanca", 74, ["Reja2"], -1, [], 0.0, true),
			_gate("Reja2", 92, 8, false)]),
		# D4 · Sala de la llave (provisional): cuatro runas en orden abren la reja; luego una palanca con cuenta atrás.
		_room(&"d4", "ROOM_D4", 128, 50, 42,
			[F.call(14), U.call(3), F.call(14), U.call(3), F.call(30), Dn.call(3), F.call(10)], &"d3", &"d5",
			[{"k": "Satyr", "x": 52}, {"k": "Gota", "x": 90}],
			[_ctree("Runa1", 24, "round_l", 2, "Cerradura", COL_BLUE),
			_plat("IslaA", 36, 33, 3, Vector2(0, 0), 36.0, 0.0),
			_ctree("Runa2", 37, "pine_s", 2, "Cerradura", COL_PURPLE, 33),
			_plat("IslaB", 41, 30, 3, Vector2(0, 0), 36.0, 0.0),
			_ctree("Runa3", 42, "pine_s", 3, "Cerradura", COL_YELLOW, 30),
			_ctree("Runa4", 58, "round_l", 3, "Cerradura", COL_PINK),
			_lock("Cerradura", 30, ["Runa2", "Runa4", "Runa1", "Runa3"], ["Reja"]),
			_gate("Reja", 70, 8, false)]),
		# D5 · Guardián de las raíces (100x40): arena en una hondonada (provisional: dos sátiros; aquí irá el mini-jefe).
		_room(&"d5", "ROOM_D5", 100, 40, 32,
			[F.call(20), Dn.call(3), F.call(36), U.call(3), F.call(10)], &"d4", &"e1",
			[{"k": "Satyr", "x": 40}, {"k": "Satyr", "x": 62}],
			[_cp(&"guardian", 10)]),
		# E1 · Sendero al lago (112x44): cuatro escalones de bajada. Una palanca abre la reja a mitad de camino.
		_room(&"e1", "ROOM_E1", 112, 44, 20,
			[F.call(14), Dn.call(4), F.call(12), Dn.call(4), F.call(12), Dn.call(4), F.call(14), Dn.call(3), F.call(12)], &"d5", &"e2",
			[{"k": "Wolf", "x": 30}, {"k": "Wasp", "x": 84, "air": 3}],
			[_lever2("Palanca", 36, ["Reja"], -1, [], 0.0, true),
			_gate("Reja", 70, 8, false)]),
		# E2 · Piedras elementales (104x44): sin enemigos; tres piedras en la terraza. Reja provisional: palanca + placa.
		_room(&"e2", "ROOM_E2", 104, 44, 34,
			[F.call(14), U.call(3), F.call(30), Dn.call(3), F.call(10)], &"e1", &"e3",
			[],
			[_plate("Placa", 24, ["Reja"], 8.0, []),
			_lever2("Palanca", 68, ["Reja"], -1, [], 0.0, false),
			_gate("Reja", 80, 8, false)],
			[]),
		# E3 · Plataformas del lago (128x48): hondonada ancha; tres plataformas móviles largas cruzan. Una palanca en la isla central abre la reja.
		_room(&"e3", "ROOM_E3", 128, 48, 34,
			[F.call(12), Dn.call(8), F.call(48), U.call(8), F.call(12)], &"e2", &"e4",
			[{"k": "Wasp", "x": 52, "air": 4}, {"k": "Gota", "x": 96}],
			[_plat("H1", 20, 38, 3, Vector2(224, 0), 36.0, 0.0),
			_plat("IslaMedio", 40, 38, 4, Vector2(0, 0), 36.0, 0.0),
			_lever2("PalancaIsla", 42, ["Reja"], 38, [], 0.0, true),
			_plat("H2", 46, 38, 3, Vector2(224, 0), 34.0, 0.5),
			_gate("Reja", 104, 8, false),
			_zone("Vistazo", 50, 36, 760, 420, 0.5)]),
		# E4 · Corredor del Gólem (128x44): combate con checkpoint. Una palanca con cuenta atrás abre la reja del final.
		_room(&"e4", "ROOM_E4", 128, 44, 34,
			[F.call(14), U.call(3), F.call(20), Dn.call(3), F.call(20), U.call(3), F.call(30)], &"e3", &"e5",
			[{"k": "Wolf", "x": 36}, {"k": "Satyr", "x": 82}],
			[_cp(&"corredor", 10),
			_lever2("PalancaT", 56, ["Reja"], -1, [], 9.0, false),
			_gate("Reja", 100, 8, false)]),
		# E5 · Antesala (88x36): calma antes del jefe. Puerta del Gólem cerrada (provisional: palanca).
		_room(&"e5", "ROOM_E5", 88, 36, 28,
			[F.call(14), U.call(2), F.call(40)], &"e4", &"",
			[],
			[_cp(&"antesala", 8),
			_lever2("Palanca", 50, ["PuertaGolem"], -1, [], 0.0, true),
			_gate("PuertaGolem", 66, 8, false)]),
	]


## Oscuridad / profundidad en el bosque por sala (0 = claro, 1 = noche cerrada).
## Salas con un río al fondo (capa BGWater del parallax).
const RIVER_ROOMS := [&"b3", &"c2", &"c3", &"c4", &"d4", &"e3"]
const DEPTH := {&"b3": 0.18, &"b4": 0.22, &"c1": 0.28, &"c2": 0.30, &"c3": 0.34, &"c4": 0.38, &"c5": 0.42,
		&"d1": 0.46, &"d2": 0.50, &"d3": 0.52, &"d4": 0.56, &"d5": 0.58, &"e1": 0.60, &"e2": 0.62,
		&"e3": 0.64, &"e4": 0.68, &"e5": 0.70}
const COL_ORANGE := Color(1.0, 0.6, 0.15)
const COL_PURPLE := Color(0.62, 0.32, 0.92)
const COL_RED := Color(0.92, 0.22, 0.2)
const COL_BLUE := Color(0.35, 0.65, 1.0)
const COL_PINK := Color(0.96, 0.42, 0.62)
const COL_YELLOW := Color(0.95, 0.8, 0.25)
const COL_GREEN := Color(0.3, 0.85, 0.4)
const S_CHEST := "res://scripts/chest.gd"
const S_CTREE := "res://scripts/color_tree.gd"
const S_FTREE := "res://scripts/fruit_tree.gd"
const S_ROCK := "res://scripts/element_rock.gd"
const S_LAMP := "res://scripts/lamp.gd"
const S_SCN := "res://scripts/scenery.gd"


## Árbol de color golpeable para una SequenceLock (reemplaza a las runas). y = fila fija (isla) o -1 = suelo.
static func _ctree(name: String, x: int, kind: String, col: int, lock: String, color: Color, y := -1) -> Dictionary:
	var o := {"script": S_CTREE, "name": name, "x": x, "dx": 8, "dy": 3,
			"props": {"tree_kind": kind, "tree_col": col, "lock": lock, "rune_color": color}}
	if y >= 0:
		o["y"] = y
	else:
		o["snap"] = 2
	return o


static func _ftree(name: String, x: int, fruit := "apple", count := 3, kind := "round_m", col := 0) -> Dictionary:
	return {"script": S_FTREE, "name": name, "x": x, "dx": 8, "dy": 3, "snap": 2,
			"props": {"tree_kind": kind, "tree_col": col, "fruit": fruit, "count": count}}


## Cofre. key "" o id de KeyDB (raiz, cascada, cripta). above = filas sobre el suelo (para islas), sin above se ajusta al suelo plano.
static func _chest(name: String, x: int, key := "", loot := "coin:5", above := -1) -> Dictionary:
	var o := {"script": S_CHEST, "name": name, "x": x, "props": {"key": key, "loot": loot}}
	if above >= 0:
		o["above"] = above
	else:
		o["snap"] = 1
	return o


static func _rock(name: String, x: int, required := 3, targets := []) -> Dictionary:
	return {"script": S_ROCK, "name": name, "x": x, "dy": 0, "snap": 1, "props": {"required": required, "targets": targets}}


static func _lamp(name: String, x: int, style := "post") -> Dictionary:
	return {"script": S_LAMP, "name": name, "x": x, "dy": 2, "snap": 0, "props": {"style": style}}


## kind: waterfall (fall_size 0-2) | pool (width_tiles, depth_px) | bridge (width_tiles múltiplo de 6).
static func _scn(name: String, x: int, kind: String, props := {}, z := 0) -> Dictionary:
	var p := props.duplicate()
	p["kind"] = kind
	return {"script": S_SCN, "name": name, "x": x, "dx": 0, "dy": 0, "snap": 1, "props": p}


## Isla fija a `above` filas sobre el suelo local.
static func _platu(name: String, x: int, above: int, w := 3) -> Dictionary:
	return {"scene": MPLAT, "name": name, "x": x, "above": above, "dx": 0, "dy": 0,
			"props": {"width_tiles": w, "travel": Vector2.ZERO, "speed": 36.0, "start_phase": 0.0}}


## Escalera de islas hacia arriba (cada paso: +da filas, separadas `gap` tiles). Devuelve las islas.
static func _climb(prefix: String, x0: int, n: int, a0 := 3, da := 2, w := 3, gap := 2) -> Array:
	var out := []
	for i in n:
		out.append(_platu("%s%d" % [prefix, i + 1], x0 + i * (w + gap), a0 + i * da, w))
	return out


static func _sign(x: float) -> Dictionary:
	return {"f": "Tall Sign", "x": x, "l": "m", "flip": false}


## Añadidos de la ronda "bosque que se oscurece": faroles, carteles, frutales, cofres, roca elemental,
## agua y cascadas, y ruta alta por islas. Se suman a las salas base de arriba.
static func _extras() -> Dictionary:
	return {
		&"b3": {"objects": [_lamp("Farol1", 5), _lamp("Farol2", 33),
				_ftree("Manzano", 14, "apple", 2),
				_chest("ArcaPlata", 46, "", "key:raiz,essence:0:3", 13)]
				+ _climb("Alta", 52, 4, 3, 2) + [_chest("ArcaAlta", 68, "", "potion,coin:10,essence:0:2", 9)],
			"props": [_sign(3.0)]},
		&"b4": {"objects": [_rock("Roca1", 40, 2, ["PuertaSantuario"]), _rock("Roca2", 49, 2, ["PuertaSantuario"]),
				_rock("Roca3", 58, 2, ["PuertaSantuario"]), _gate("PuertaSantuario", 86),
				_lamp("Farol1", 36), _lamp("Farol2", 62), _lamp("Farol3", 12),
				_ftree("Platano", 22, "banana", 2),
				]
				+ _climb("Alta", 16, 3, 3, 2) + [_chest("ArcaAlta", 27, "", "essence:0:3,coin:10", 7)],
			"props": [_sign(3.0), _sign(80.0)]},
		&"c1": {"objects": [_lamp("Farol1", 10), _lamp("Farol2", 44, "hang"), _lamp("Farol3", 98),
				_ftree("Manzano", 24, "apple", 2),
				_chest("ArcaPlata", 25, "raiz", "key:cripta,essence:0:2", 3)],
			"props": [_sign(3.0)]},
		&"c2": {"objects": [_lamp("Farol1", 6), _lamp("Farol2", 118),
				_lamp("Farol3", 90, "hang")],
			"props": [_sign(3.0)]},
		&"c3": {"objects": [_lamp("Farol1", 8), _lamp("Farol2", 40), _lamp("Farol3", 86),
				_ftree("Platano", 40, "banana", 3)]
				+ _climb("Alta", 56, 4, 3, 2) + [_chest("ArcaAlta", 72, "", "key:cascada,heart:2", 9)],
			"props": [_sign(3.0)]},
		&"c4": {"objects": [_lamp("Farol1", 8), _lamp("Farol2", 30), _lamp("Farol3", 70, "hang"),
				_scn("Puente", 54, "bridge", {"width_tiles": 6})],
			"props": [_sign(3.0)]},
		&"c5": {"objects": [_lamp("Farol1", 14), _lamp("Farol2", 100),
				_ftree("Manzano", 68, "apple", 2)],
			"props": [_sign(3.0)]},
		&"d1": {"objects": [_lamp("Farol1", 6), _lamp("Farol2", 40), _lamp("Farol3", 90),
				_ftree("Manzano", 20, "apple", 3, "round_l", 0), _ftree("Platano", 100, "banana", 2, "round_m", 0)]
				+ _climb("Alta", 50, 3, 3, 2) + [_chest("ArcaAlta", 61, "", "heart:2,coin:10", 7)],
			"props": [_sign(3.0)]},
		&"d2": {"objects": [_lamp("Farol1", 8), _lamp("Farol2", 60, "hang"), _ftree("Manzano", 5, "apple", 2)],
			"props": [_sign(3.0)]},
		&"d3": {"objects": [_lamp("Farol1", 6), _lamp("Farol2", 44), _lamp("Farol3", 86), _lamp("Farol4", 108),
				_chest("ArcaOro", 104, "cripta", "maxpotion,coin:20,essence:0:3")],
			"props": [_sign(3.0)]},
		&"d4": {"objects": [_lamp("Farol1", 8), _lamp("Farol2", 48, "hang"), _lamp("Farol3", 90),
				],
			"props": [_sign(3.0)]},
		&"d5": {"objects": [_lamp("Farol1", 16), _lamp("Farol2", 50, "hang"), _lamp("Farol3", 86),
				_ftree("Manzano", 8, "apple", 3, "round_l", 0)],
			"props": [_sign(3.0)]},
		&"e1": {"objects": [_lamp("Farol1", 6), _lamp("Farol2", 44), _lamp("Farol3", 94),
				_chest("ArcaPlata", 100, "cascada", "potion,arrows:6,essence:0:3")],
			"props": [_sign(3.0)]},
		&"e2": {"objects": [_rock("Roca1", 30, 3, ["PuertaRocas"]), _rock("Roca2", 38, 3, ["PuertaRocas"]),
				_rock("Roca3", 52, 3, ["PuertaRocas"]), _gate("PuertaRocas", 92),
				_lamp("Farol1", 8), _lamp("Farol2", 44, "hang"), _lamp("Farol3", 70)],
			"props": [_sign(3.0)]},
		&"e3": {"objects": [_lamp("Farol1", 6), _lamp("Farol2", 120), _lamp("Farol3", 62, "hang"),
				_ftree("Manzano", 8, "apple", 2)],
			"props": [_sign(3.0)]},
		&"e4": {"objects": [_lamp("Farol1", 6), _lamp("Farol2", 30), _lamp("Farol3", 70, "hang"), _lamp("Farol4", 112),
				_chest("ArcaFinal", 108, "", "potion,essence:0:3,coin:10")],
			"props": [_sign(3.0), _sign(98.0)]},
		&"e5": {"objects": [_lamp("Farol1", 12), _lamp("Farol2", 30, "hang"), _lamp("Farol3", 56),
				_ftree("Manzano1", 24, "apple", 3, "round_l", 0), _ftree("Manzano2", 40, "apple", 3, "round_l", 0)],
			"props": [_sign(3.0), _sign(60.0)]},
	}


## Agua construida en el terreno (ver SectorABuilder: basins = poza excavada en suelo plano; falls = cueva con
## cascada en un muro vertical, la cima del muro es `wall`).
const WATER := {
	&"b3": {"falls": [{"wall": 26, "w": 0, "size": 1, "nw": 6, "top": 2, "dark": true}]},
	&"c1": {"basins": [{"x": 35, "w": 10}]},
	&"c2": {"falls": [{"wall": 54, "w": 10, "size": 1, "top": 2}]},
	&"c3": {"falls": [{"wall": 26, "w": 6, "size": 1, "top": 2}]},
	&"c4": {"basins": [{"x": 54, "w": 6}]},
	&"d4": {"basins": [{"x": 38, "w": 8}]},
	&"e1": {"basins": [{"x": 50, "w": 8}]},
	&"e3": {"basins": [{"x": 28, "w": 16}]},
}


static func specs() -> Array:
	var out := _base_specs()
	var ex := _extras()
	for s in out:
		if WATER.has(s.id):
			for k in WATER[s.id]:
				s[k] = WATER[s.id][k]
		if ex.has(s.id):
			s.objects = s.objects + ex[s.id].get("objects", [])
			s.props = s.props + ex[s.id].get("props", [])
	return out
