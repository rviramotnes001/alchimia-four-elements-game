class_name MapScreen
extends CanvasLayer
## Mapa grande (M / R3 (stick derecho), o "Mapa" en el menú de pausa). Pausa el juego mientras está abierto.
## Mover (flechas, A/D, stick o cruceta) recorre el mapa; E / Y acerca o aleja; M / R3, Esc o B lo cierran.
## Abajo: cuánto falta para el Gólem (salas del camino visitadas), cofres abiertos y secretos encontrados.
## Arte opcional de Pixellab (ver docs/PIXELLAB_MAPA.md): si existen se usan en vez del dibujo de código.
##   art/UI/map/frame_corner.png (24x24, esquina de arriba a la izquierda; las otras se reflejan)
##   art/UI/map/frame_edge_h.png (32x8, se repite) y frame_edge_v.png (8x32, se repite)
##   art/UI/map/title_banner.png (160x32, detrás de "MAPA") y art/UI/map/icons/*.png

const ART := "res://art/UI/map/"
const CREAM := Color("fff4dc")
const GOLD := Color("ffd27a")
const OUTLINE := Color(0.06, 0.04, 0.03, 0.95)
const VIEW_RECT := Rect2(24, 46, 592, 244)
const PAN_SPEED := 180.0

static var _open := false

var _root: Control
var _view: MapView
var _deco: Control
var _title: Label
var _zone: Label
var _rooms_lbl: Label
var _chests_lbl: Label
var _secrets_lbl: Label
var _hint: Label
var _progress := 0.0
var _chapter := 1  # capítulo que se está viendo


static func is_open() -> bool:
	return _open


func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false
	Localization.language_changed.connect(func(_l: String) -> void:
		if _open:
			_refresh_texts())


func _exit_tree() -> void:
	_open = false


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color("070a10")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	_view = MapView.new()
	_view.position = VIEW_RECT.position
	_view.size = VIEW_RECT.size
	_root.add_child(_view)
	_deco = Control.new()
	_deco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deco.draw.connect(_draw_deco)
	_root.add_child(_deco)
	_title = _label(16, GOLD, Vector2(0, 8), HORIZONTAL_ALIGNMENT_CENTER)
	_zone = _label(8, CREAM, Vector2(0, 30), HORIZONTAL_ALIGNMENT_CENTER)
	_rooms_lbl = _label(8, CREAM, Vector2(246, 302), HORIZONTAL_ALIGNMENT_LEFT)
	_chests_lbl = _label(8, CREAM, Vector2(304, 302), HORIZONTAL_ALIGNMENT_LEFT)
	_secrets_lbl = _label(8, CREAM, Vector2(362, 302), HORIZONTAL_ALIGNMENT_LEFT)
	_hint = _label(8, Color(CREAM, 0.7), Vector2(0, 336), HORIZONTAL_ALIGNMENT_CENTER)
	for l in [_title, _zone, _hint]:
		l.size.x = 640


func _label(sz: int, col: Color, pos: Vector2, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = pos
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 4)
	_root.add_child(l)
	return l


func open() -> void:
	if _open:
		return
	_open = true
	get_tree().paused = true
	var p: Variant = MapView.player_map_pos()
	var w := MapView.world()
	var here := MapView.chapter_of(w.current_room.room_id) if w and w.current_room else 0
	_chapter = here if here > 0 else _chapter
	_show_chapter(_chapter, p as Vector2 if (p != null and here == _chapter) else Vector2.INF)
	_view.zoom = 3
	_root.visible = true
	_root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 1.0, 0.15)
	AudioManager.play_ui_select()


func close() -> void:
	if not _open:
		return
	_open = false
	AudioManager.play_ui_move()
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.12)
	await tw.finished
	if not _open:
		_root.visible = false
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if _open:
		if event.is_action_pressed("map") or event.is_action_pressed("ui_cancel") \
				or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START):
			get_viewport().set_input_as_handled()
			close()
		elif event.is_action_pressed("weapon_swap") or event.is_action_pressed("element_wheel"):
			get_viewport().set_input_as_handled()
			_step_chapter(1 if event.is_action_pressed("weapon_swap") else -1)
		elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_view.zoom = 1 + _view.zoom % 3  # 3 -> 1 -> 2 -> 3
			AudioManager.play_ui_move()
		elif event is InputEventKey or event is InputEventJoypadButton:
			InputGlyphs.note_event(event)
			_hint.text = _hint_text()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and not get_tree().paused:
		var w := MapView.world()
		if w and w.can_pause() and not w.is_talking():
			get_viewport().set_input_as_handled()
			open()


func _process(delta: float) -> void:
	if not _open:
		return
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	dir.x += Input.get_axis("move_left", "move_right")
	dir = dir.limit_length(1.0)
	if dir != Vector2.ZERO:
		_view.center += dir * PAN_SPEED * delta / _view.zoom
	var b := MapView.bounds(_chapter).grow(20)
	_view.center = _view.center.clamp(b.position, b.end)
	_deco.queue_redraw()


## Capítulos que ya se pueden ver en el mapa: los que tienen alguna sala visitada (y el actual).
func _available_chapters() -> Array:
	var w := MapView.world()
	var visited: Dictionary = w.visited if w else {}
	var out: Array = []
	for ch in MapLayout.CHAPTERS:
		var seen := false
		for id in MapLayout.CHAPTERS[ch]["path"]:
			if visited.has(id):
				seen = true
				break
		if seen or ch == _chapter:
			out.append(ch)
	out.sort()
	return out


func _step_chapter(dir: int) -> void:
	var list := _available_chapters()
	if list.size() < 2:
		return
	_show_chapter(list[(list.find(_chapter) + dir + list.size()) % list.size()], Vector2.INF)
	AudioManager.play_ui_move()


func _show_chapter(ch: int, focus: Vector2) -> void:
	_chapter = ch
	_view.chapter = ch
	_view.center = focus if focus != Vector2.INF else MapView.bounds(ch).get_center()
	_refresh_texts()


func _refresh_texts() -> void:
	var w := MapView.world()
	_title.text = tr("MAP_TITLE")
	var info: Dictionary = MapLayout.CHAPTERS.get(_chapter, {})
	var path: Array = info.get("path", [])
	var cur := String(w.current_room.room_id) if w and w.current_room else ""
	var zone_text := ""
	if MapView.chapter_of(StringName(cur)) == _chapter:
		var zone: String = MapLayout.ROOMS[StringName(cur)]["zone"]
		var zone_key := "ZONE_" + zone.to_upper()
		zone_text = tr(zone_key) if tr(zone_key) != zone_key else ""
	_zone.text = tr(info.get("title", "MAP_CHAPTER1")) + (("  ·  " + zone_text) if zone_text != "" else "")
	if _available_chapters().size() > 1:
		_zone.text = "< " + _zone.text + " >"
	var visited: Dictionary = w.visited if w else {}
	var main_seen := 0
	for id in path:
		if visited.has(id):
			main_seen += 1
	_progress = float(main_seen) / maxf(path.size(), 1)
	var chests := 0
	var opened := 0
	var secrets := 0
	var found := 0
	for id in MapLayout.ROOMS:
		var r: Dictionary = MapLayout.ROOMS[id]
		if int(r["chapter"]) != _chapter:
			continue
		if r["secret"]:
			secrets += 1
			if visited.has(id):
				found += 1
		for m: Dictionary in r["marks"]:
			if m["kind"] == &"chest":
				chests += 1
				if w and bool(w.get_flag(m["data"], false)):
					opened += 1
	_rooms_lbl.text = "%d/%d" % [main_seen, path.size()]
	_chests_lbl.text = "%d/%d" % [opened, chests]
	_secrets_lbl.text = "%d/%d" % [found, secrets]
	_hint.text = _hint_text()


func _hint_text() -> String:
	return tr("MAP_HINT_PAD") if InputGlyphs.using_gamepad else tr("MAP_HINT_KEYS")


## Marco, barra de progreso y leyenda (dibujados; el marco de arte, si existe, va encima).
func _draw_deco() -> void:
	var d := _deco
	var font := d.get_theme_default_font()
	var bronze := Color("b98a4a")
	var dark := Color("4a2e18")
	var light := Color("f0c878")
	var corner := _art("frame_corner")
	var eh := _art("frame_edge_h")
	var ev := _art("frame_edge_v")
	var banner := _art("title_banner")
	if banner:
		d.draw_texture(banner, Vector2(320.0 - banner.get_width() * 0.5, 4))
	if corner and eh and ev:
		var r := VIEW_RECT.grow(4)
		var cs := corner.get_size()
		var th := eh.get_height()
		var tv := ev.get_width()
		d.draw_texture_rect(eh, Rect2(r.position.x + cs.x, r.position.y, r.size.x - cs.x * 2, th), true)
		d.draw_texture_rect(ev, Rect2(r.position.x, r.position.y + cs.y, tv, r.size.y - cs.y * 2), true)
		# Borde de abajo y de la derecha: los mismos, reflejados (la luz queda siempre hacia fuera).
		d.draw_set_transform(Vector2(0, r.end.y), 0.0, Vector2(1, -1))
		d.draw_texture_rect(eh, Rect2(r.position.x + cs.x, 0, r.size.x - cs.x * 2, th), true)
		d.draw_set_transform(Vector2(r.end.x, 0), 0.0, Vector2(-1, 1))
		d.draw_texture_rect(ev, Rect2(0, r.position.y + cs.y, tv, r.size.y - cs.y * 2), true)
		# Esquinas: la de arriba a la izquierda, reflejada para las demás.
		for f in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var at := Vector2(r.position.x if f.x > 0 else r.end.x, r.position.y if f.y > 0 else r.end.y)
			d.draw_set_transform(at, 0.0, f)
			d.draw_texture(corner, Vector2.ZERO)
		d.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		# Marco de bronce alrededor del mapa, con esquinas y una línea de luz.
		var r := VIEW_RECT.grow(3)
		d.draw_rect(r.grow(1), dark, false, 1.0)
		d.draw_rect(r, bronze, false, 2.0)
		d.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), light)
		for c in [r.position, Vector2(r.end.x - 7, r.position.y), Vector2(r.position.x, r.end.y - 7), r.end - Vector2(7, 7)]:
			d.draw_rect(Rect2(c, Vector2(7, 7)), dark)
			d.draw_rect(Rect2(c + Vector2(1, 1), Vector2(5, 5)), bronze)
			d.draw_rect(Rect2(c + Vector2(2, 2), Vector2(3, 3)), light)
		# Adornos del título.
		for side in [-1, 1]:
			var x0: float = 320.0 + side * 54.0
			d.draw_rect(Rect2(Vector2(x0 - (60.0 if side < 0 else 0.0), 17), Vector2(60, 1)), Color(bronze, 0.8))
			d.draw_rect(Rect2(Vector2(x0 + side * 62.0 - 2.0, 15), Vector2(4, 4)), light)
	# Camino al Gólem: barra con la calavera al final.
	var bar := Rect2(64, 304, 150, 6)
	if font:
		d.draw_string(font, Vector2(64, 300), tr(MapLayout.CHAPTERS.get(_chapter, {}).get("progress", "MAP_PROGRESS")), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, CREAM)
	d.draw_rect(bar.grow(1), dark)
	d.draw_rect(bar, Color("1a1410"))
	var fw := floorf(bar.size.x * _progress)
	if fw > 0:
		d.draw_rect(Rect2(bar.position, Vector2(fw, bar.size.y)), Color("4aa8ff"))
		d.draw_rect(Rect2(bar.position, Vector2(fw, 1)), Color("cfeaff"))
	_mini_icon(&"erek", bar.position + Vector2(fw, 3))
	_mini_icon(&"boss", bar.end + Vector2(8, -3))
	d.draw_rect(Rect2(236, 304, 7, 5), Color("3e5a3b"))
	d.draw_rect(Rect2(236, 304, 7, 5), Color("eadcb6"), false, 1.0)
	_mini_icon(&"chest", Vector2(298, 307))
	_mini_icon(&"secret", Vector2(356, 307))
	# Leyenda pequeña a la derecha.
	var lx := 412.0
	var items := [[&"save", "MAP_LEG_SAVE"], [&"chest", "MAP_LEG_CHEST"], [&"gate", "MAP_LEG_GATE"], [&"water", "MAP_LEG_WATER"]]
	for i in items.size():
		var q := Vector2(lx + (i % 2) * 86, 302 + int(i / 2) * 12)
		_mini_icon(items[i][0], q + Vector2(3, 3))
		if font:
			d.draw_string(font, q + Vector2(10, 7), tr(items[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(CREAM, 0.85))


var _art_cache := {}


func _art(n: String) -> Texture2D:
	if not _art_cache.has(n):
		var path := ART + n + ".png"
		_art_cache[n] = load(path) if ResourceLoader.exists(path) else null
	return _art_cache[n]


func _mini_icon(kind: StringName, q: Vector2) -> void:
	var rows: Array = MapView.ICONS.get(kind, [])
	var cols: Array = MapView.ICON_COLORS.get(kind, [])
	var path := MapView.ICON_DIR + String(kind) + ".png"
	# Se guarda la textura: si se vuelve a cargar en cada dibujo, sale un cuadro blanco.
	if not _art_cache.has(path):
		_art_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var t: Texture2D = _art_cache[path]
	if t:
		_deco.draw_texture(t, (q - t.get_size() * 0.5).floor())
		return
	if rows.is_empty():
		return
	var tl := (q - Vector2((rows[0] as String).length(), rows.size()) * 0.5).floor()
	for y in rows.size():
		for x in (rows[y] as String).length():
			var ch: String = rows[y][x]
			if ch != ".":
				_deco.draw_rect(Rect2(tl + Vector2(x, y), Vector2.ONE), cols[int(ch) - 1])
