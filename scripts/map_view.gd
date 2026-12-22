class_name MapView
extends Control
## Dibuja el mapa del capítulo (datos de MapLayout, generados por tools/map_build.py).
## Lo usan el minimapa del HUD (compact = true) y la pantalla de mapa (MapScreen).
## Se revela por salas: las visitadas se ven con su forma (aire y contorno de roca) y sus iconos; las del camino
## que faltan, solo como un contorno punteado (así se ve cuánto falta hasta el Gólem); las secretas no se ven
## hasta entrar. Arte opcional de Pixellab: si existe art/UI/map/icons/<icono>.png se usa en vez del dibujo.

const ROOM_DIR := "res://art/UI/map/rooms/"
const ICON_DIR := "res://art/UI/map/icons/"

const BG := Color("0c1119")
const GRID := Color("161f2c")
const LINE := Color("eadcb6")
const LINE_DIM := Color(0.92, 0.86, 0.71, 0.22)
const GOLD := Color("ffd27a")
## Color del interior de cada zona (apagado: el mapa no debe gritar).
const ZONE_FILL := {
	"a": Color("3e5a3b"), "b": Color("2d5a54"), "c": Color("6b3c34"), "d": Color("4b3566"),
	"e": Color("2a3f68"), "golem": Color("5c2e2b"),
}

## Dibujos de los iconos (1 = color principal, 2 = sombra/borde, 3 = brillo). Se cambian por PNG si existen.
const ICONS := {
	&"save": ["..3..", ".313.", "31113", "21112", ".212.", "..2..", "..2.."],
	&"chest": [".22222.", "2111112", "2333332", "2113112", "2222222"],
	&"secret": ["..1..", "..1..", "11311", "..1..", "..1.."],
	&"gate": [".222.", "21112", "21312", "21112", "21112"],
	&"boss": [".22222.", "2111112", "2131312", "2111112", ".21112.", ".2.2.2."],
	&"water": ["..2..", ".212.", "21112", "21312", ".222."],
	&"erek": [".222.", "21112", "21312", "21112", ".222."],
}
const ICON_COLORS := {
	&"save": [Color("6fe3ff"), Color("1f5f7a"), Color("e8fbff")],
	&"chest": [Color("e0a84a"), Color("5a3218"), Color("ffe08a")],
	&"secret": [Color("c79bff"), Color("4b2a78"), Color("ffffff")],
	&"gate": [Color("8e8a99"), Color("2a2633"), Color("6fe3ff")],
	&"boss": [Color("e9e1d0"), Color("7a1f1f"), Color("ff4a3a")],
	&"water": [Color("4aa8ff"), Color("173a66"), Color("cfeaff")],
	&"erek": [Color("fff4dc"), Color("3a2414"), Color("ffd27a")],
}

## Centro de la vista (px del mapa) y aumento (1 = 1 px del mapa por px de pantalla).
var center := Vector2.ZERO
var zoom := 2
## Minimapa: sin cuadrícula, iconos más pequeños, sin salas pendientes lejanas.
var compact := false
## Capítulo que se dibuja (0 = el de la sala donde está Erek). Cada capítulo tiene su propio mapa y su origen.
var chapter := 0
var _last_chapter := 1

var _tex := {}  # "<id>_fill" -> Texture2D
var _reveal := {}  # sala -> tiempo (s) desde que se reveló (animación)
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	for k in _reveal.keys():
		_reveal[k] += delta
		if _reveal[k] > 1.2:
			_reveal.erase(k)
	queue_redraw()


## Animación de "sala descubierta" (la llama el minimapa al entrar por primera vez).
func reveal(room: StringName) -> void:
	_reveal[room] = 0.0


static func world() -> World:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.get_first_node_in_group("world") as World if tree else null


## Posición de Erek en px del mapa (o null si no se sabe).
static func player_map_pos() -> Variant:
	var w := world()
	if w == null or w.current_room == null or not MapLayout.ROOMS.has(w.current_room.room_id):
		return null
	var r: Dictionary = MapLayout.ROOMS[w.current_room.room_id]
	var local := (w.player.global_position - w.current_room.global_position) / (16.0 * MapLayout.SCALE)
	var size := Vector2(r["size"])
	local = local.clamp(Vector2.ZERO, size - Vector2.ONE)
	return Vector2(r["pos"]) + local


## Capítulo de una sala del mapa (0 si la sala no está en el mapa).
static func chapter_of(room: StringName) -> int:
	return int((MapLayout.ROOMS.get(room, {}) as Dictionary).get("chapter", 0))


## Capítulo que se está dibujando: el pedido, o el de la sala actual, o el último que se vio.
func current_chapter() -> int:
	if chapter > 0:
		return chapter
	var w := world()
	var c := chapter_of(w.current_room.room_id) if w and w.current_room else 0
	if c > 0:
		_last_chapter = c
	return _last_chapter


static func bounds(ch := 0) -> Rect2:
	var rect := Rect2()
	var first := true
	for id in MapLayout.ROOMS:
		var r: Dictionary = MapLayout.ROOMS[id]
		if ch > 0 and int(r["chapter"]) != ch:
			continue
		var rr := Rect2(Vector2(r["pos"]), Vector2(r["size"]))
		rect = rr if first else rect.merge(rr)
		first = false
	return rect


func _room_tex(id: StringName, part: String) -> Texture2D:
	var key := String(id) + "_" + part
	if not _tex.has(key):
		var path := ROOM_DIR + key + ".png"
		_tex[key] = load(path) if ResourceLoader.exists(path) else null
	return _tex[key]


func _origin() -> Vector2:
	return (size * 0.5 - center * zoom).floor()


func _draw() -> void:
	var w := world()
	var visited: Dictionary = w.visited if w else {}
	var cur: StringName = w.current_room.room_id if w and w.current_room else &""
	var o := _origin()
	var ch := current_chapter()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	if not compact:
		_draw_grid(o)
	# Salas del camino que faltan: contorno punteado (se ve cuánto falta).
	for id in MapLayout.ROOMS:
		var r: Dictionary = MapLayout.ROOMS[id]
		if int(r["chapter"]) != ch or visited.has(id) or r["secret"]:
			continue
		_dotted_rect(Rect2(o + Vector2(r["pos"]) * zoom, Vector2(r["size"]) * zoom), LINE_DIM)
	# Pasadizos a las secretas ya encontradas.
	for link in MapLayout.LINKS:
		if chapter_of(link[0]) == ch and visited.has(link[1]):
			_dotted_line(o + (Vector2(link[2]) + Vector2(0.5, 0.5)) * zoom, o + (Vector2(link[3]) + Vector2(0.5, 0.5)) * zoom, Color(GOLD, 0.55))
	# Salas visitadas: interior del color de la zona y contorno claro. La actual, más clara y con borde dorado.
	for id in MapLayout.ROOMS:
		if not visited.has(id) or chapter_of(id) != ch:
			continue
		var r: Dictionary = MapLayout.ROOMS[id]
		var p := o + Vector2(r["pos"]) * zoom
		var sz := Vector2(r["size"]) * zoom
		var a := 1.0
		if _reveal.has(id):
			a = clampf(_reveal[id] / 0.6, 0.0, 1.0)
		var fill: Color = ZONE_FILL.get(r["zone"], Color("3a4a5a"))
		var line := LINE
		if id == cur:
			fill = fill.lightened(0.22)
			line = LINE.lerp(GOLD, 0.5 + 0.5 * sin(_t * 3.0))
		var ft := _room_tex(id, "fill")
		var lt := _room_tex(id, "line")
		if ft:
			draw_texture_rect(ft, Rect2(p, sz), false, Color(fill, a))
		else:
			draw_rect(Rect2(p, sz), Color(fill, a))
		if lt:
			draw_texture_rect(lt, Rect2(p, sz), false, Color(line, a))
		if _reveal.has(id):  # destello al descubrirla
			var k := clampf(1.0 - _reveal[id] / 1.2, 0.0, 1.0)
			draw_rect(Rect2(p - Vector2.ONE, sz + Vector2(2, 2)), Color(GOLD, k * 0.8), false, 1.0)
	_draw_marks(o, visited, ch)
	if not compact:
		_draw_zone_names(o, visited, ch)
	# Erek: icono con latido, siempre encima.
	var pp: Variant = player_map_pos()
	if pp != null:
		var q := o + (pp as Vector2) * zoom
		var pulse := 0.5 + 0.5 * sin(_t * 4.0)
		draw_circle(q, 4.0 + pulse * 2.0, Color(GOLD, 0.18 + 0.12 * pulse))
		_icon(&"erek", q)


func _draw_marks(o: Vector2, visited: Dictionary, ch: int) -> void:
	var w := world()
	for id in MapLayout.ROOMS:
		var r: Dictionary = MapLayout.ROOMS[id]
		if int(r["chapter"]) != ch:
			continue
		var seen := visited.has(id)
		for m: Dictionary in r["marks"]:
			var kind: StringName = m["kind"]
			var q := o + (Vector2(m["pos"]) + Vector2(0.5, 0.5)) * zoom
			var done := false
			match kind:
				&"chest", &"chest_later":
					done = w != null and bool(w.get_flag(m["data"], false))
				&"secret":
					done = visited.has(StringName(m["data"]))
				&"gate", &"boss":
					done = w != null and bool(w.get_flag(m["data"], false))
			# El jefe se ve siempre (es la meta); lo demás, solo en salas ya visitadas.
			if not seen and kind != &"boss":
				continue
			if compact and kind == &"water":
				continue
			var col := Color.WHITE
			if done:
				col = Color(0.55, 0.55, 0.6, 0.55)
			elif kind == &"water" or kind == &"chest_later":
				col = Color(1, 1, 1, 0.6)  # para cuando Erek tenga el Agua (nichos incluidos)
			elif kind == &"boss" and not seen:
				col = Color(1, 1, 1, 0.5 + 0.35 * sin(_t * 2.5))
			if kind == &"secret" and done:
				continue  # ya está dibujado el pasadizo
			_icon(&"chest" if kind == &"chest_later" else kind, q, col, ch)


## Nombre de cada zona ya visitada, centrado sobre sus salas.
func _draw_zone_names(o: Vector2, visited: Dictionary, ch: int) -> void:
	var font := get_theme_default_font()
	if font == null:
		return
	var zones := {}
	for id in MapLayout.ROOMS:
		var r: Dictionary = MapLayout.ROOMS[id]
		if int(r["chapter"]) != ch or not visited.has(id) or r["secret"]:
			continue
		var rr := Rect2(Vector2(r["pos"]), Vector2(r["size"]))
		zones[r["zone"]] = (zones[r["zone"]] as Rect2).merge(rr) if zones.has(r["zone"]) else rr
	for z in zones:
		var rr: Rect2 = zones[z]
		var key := "ZONE_" + String(z).to_upper()
		var text := tr(key)
		if text == key:
			continue  # zona sin nombre todavía: no se escribe la clave
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		var q := (o + Vector2(rr.get_center().x * zoom - tw * 0.5, rr.position.y * zoom - 5)).floor()
		draw_string_outline(font, q, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, 4, Color(0.03, 0.04, 0.06, 0.95))
		draw_string(font, q, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.92, 0.86, 0.71, 0.85))


## PNG del icono: el del capítulo (icons/boss_2.png) si existe, si no el general (icons/boss.png), si no null.
func _icon_tex(kind: StringName, ch: int) -> Texture2D:
	for path in [ICON_DIR + "%s_%d.png" % [kind, ch], ICON_DIR + String(kind) + ".png"]:
		if ch <= 0 and path.contains("_0.png"):
			continue
		if not _tex.has(path):
			_tex[path] = load(path) if ResourceLoader.exists(path) else null
		if _tex[path] != null:
			return _tex[path]
	return null


## Icono centrado en `q` (PNG de Pixellab si existe; si no, el dibujo de ICONS).
func _icon(kind: StringName, q: Vector2, mod := Color.WHITE, ch := 0) -> void:
	var t: Texture2D = _icon_tex(kind, ch)
	if t:
		draw_texture(t, (q - t.get_size() * 0.5).floor(), mod)
		return
	var rows: Array = ICONS.get(kind, [])
	if rows.is_empty():
		return
	var cols: Array = ICON_COLORS[kind]
	var h := rows.size()
	var wd := (rows[0] as String).length()
	var tl := (q - Vector2(wd, h) * 0.5).floor()
	for y in h:
		var row: String = rows[y]
		for x in wd:
			var cell := row[x]
			if cell == ".":
				continue
			var c: Color = cols[int(cell) - 1]
			draw_rect(Rect2(tl + Vector2(x, y), Vector2.ONE), c * mod)


func _draw_grid(o: Vector2) -> void:
	var step := 8
	var off := Vector2(posmod(int(o.x), step), posmod(int(o.y), step))
	var y := off.y
	while y < size.y:
		var x := off.x
		while x < size.x:
			draw_rect(Rect2(Vector2(x, y), Vector2.ONE), GRID)
			x += step
		y += step


func _dotted_rect(r: Rect2, c: Color) -> void:
	var a := r.position.floor()
	var b := (r.end - Vector2.ONE).floor()
	_dotted_line(a, Vector2(b.x, a.y), c)
	_dotted_line(Vector2(b.x, a.y), b, c)
	_dotted_line(b, Vector2(a.x, b.y), c)
	_dotted_line(Vector2(a.x, b.y), a, c)


func _dotted_line(a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in range(0, n + 1, 3):
		var p := a.lerp(b, float(i) / maxf(n, 1)).floor()
		draw_rect(Rect2(p, Vector2.ONE), c)
