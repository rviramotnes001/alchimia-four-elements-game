class_name DialogueScene
extends CanvasLayer
## Diálogo cinemático: barras negras que bajan/suben, retrato + texto tecleado. Funciona con el árbol en pausa.

signal finished

const ADVANCE_ACTIONS: Array[String] = ["jump", "attack", "interact", "ui_accept"]
const BAR_TOP := 64.0
const BAR_BOTTOM := 104.0
const BAR_TIME := 0.7
const CHARS_PER_SECOND := 28.0
const FONT_SIZE := 16
const TEXT_COLOR := Color("fff4dc")
const NAME_COLOR := Color("ffd27a")
const OUTLINE := Color(0.06, 0.04, 0.03, 0.95)
const PORTRAIT_SIZE := 80.0
const FRAME_TEX := preload("res://art/UI/Dialog Box.png")

var _lines: Array = []
var _top: ColorRect
var _bottom: ColorRect
var _frame: NinePatchRect
var _portrait: TextureRect
var _name: Label
var _text: Label
var _typing := false
var _typed := 0.0
var _typed_chars := 0
var _was_pressed := true
var _skip := false


static func play(parent: Node, id: StringName) -> DialogueScene:
	var d := DialogueScene.new()
	d._lines = Dialogues.LIST.get(id, [])
	parent.add_child(d)
	return d


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	_top = _bar(-BAR_TOP, BAR_TOP)
	_bottom = _bar(360.0, BAR_BOTTOM)
	_frame = NinePatchRect.new()
	_frame.texture = FRAME_TEX
	for s in ["left", "right", "top", "bottom"]:
		_frame.set("patch_margin_" + s, 10)
	_frame.size = Vector2(PORTRAIT_SIZE + 8, PORTRAIT_SIZE + 8)
	_frame.modulate.a = 0.0
	_bottom.add_child(_frame)
	_portrait = TextureRect.new()
	_portrait.position = Vector2(4, 4)
	_portrait.size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frame.add_child(_portrait)
	_name = _label(NAME_COLOR)
	_text = _label(TEXT_COLOR)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_run()


func _bar(from_y: float, h: float) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.position = Vector2(0, from_y)
	r.size = Vector2(640, h)
	add_child(r)
	return r


func _label(col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", FONT_SIZE)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 4)
	_bottom.add_child(l)
	return l


func _run() -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_top, "position:y", 0.0, BAR_TIME)
	tw.tween_property(_bottom, "position:y", 360.0 - BAR_BOTTOM, BAR_TIME)
	await tw.finished
	for i in _lines.size():
		if _skip:
			break
		_show_line(i)
		while _typing and not _skip:
			await get_tree().process_frame
		while not _skip and not _advance_edge():
			await get_tree().process_frame
	_text.text = ""
	_name.text = ""
	_frame.modulate.a = 0.0
	var tw2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw2.tween_property(_top, "position:y", -BAR_TOP, BAR_TIME)
	tw2.tween_property(_bottom, "position:y", 360.0, BAR_TIME)
	await tw2.finished
	finished.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_skip = true
		_typing = false


func _any_down() -> bool:
	for a in ADVANCE_ACTIONS:
		if Input.is_action_pressed(a):
			return true
	return false


func _advance_edge() -> bool:
	var down := _any_down()
	var edge := down and not _was_pressed
	_was_pressed = down
	return edge


func _show_line(i: int) -> void:
	var line: Dictionary = _lines[i]
	var info: Dictionary = Dialogues.PORTRAITS.get(line["speaker"], {})
	_portrait.texture = load(info["tex"]) if info.has("tex") else null
	var left: bool = info.get("side", "left") == "left"
	var margin := 12.0
	_frame.position = Vector2(margin if left else 640.0 - margin - _frame.size.x, 8.0)
	_frame.modulate.a = 1.0
	_name.text = tr(info.get("name", ""))
	_text.text = tr(line["text"])
	_text.visible_characters = 0
	var tx := margin + _frame.size.x + 14.0 if left else margin
	var tw := 640.0 - margin * 2.0 - _frame.size.x - 14.0
	_name.position = Vector2(tx, 6.0)
	_name.size = Vector2(tw, 20)
	_text.position = Vector2(tx, 28.0)
	_text.size = Vector2(tw, BAR_BOTTOM - 32.0)
	_typed = 0.0
	_typed_chars = 0
	_typing = true
	_was_pressed = true


func _process(delta: float) -> void:
	if not _typing:
		return
	var total := _text.text.length()
	_typed += delta * CHARS_PER_SECOND
	var n := mini(int(_typed), total)
	if n > _typed_chars:
		for k in range(_typed_chars, n):
			var ch := _text.text[k]
			if ch != " " and ch != "\n" and k % 2 == 0:
				AudioManager.play_sfx(&"typing", -6.0, 0.1)
				break
		_typed_chars = n
	for a in ADVANCE_ACTIONS:
		if Input.is_action_just_pressed(a) and n > 2:
			n = total
	_text.visible_characters = n
	if n >= total:
		_typing = false
		_text.visible_characters = -1
		_was_pressed = true
