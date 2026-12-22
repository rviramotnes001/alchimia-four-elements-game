class_name ControlsPanel
extends VBoxContainer
## Panel "Controles" para los menús (título y pausa): lista cada acción con el ícono de su tecla o botón.
## Se pulsa una acción y luego la nueva tecla/botón para reasignarla (Esc cancela). Se edita el teclado o el mando
## (empieza por el dispositivo que se esté usando). Guarda vía InputManager.

signal closed

const CREAM := Color("fff4dc")
const GOLD := Color("ffd27a")
const DIM := Color("b9a98a")
const OUTLINE := Color(0.06, 0.04, 0.03, 0.95)

const TEXTS := {
	"title": ["Controls", "Controles"],
	"detected_kb": ["Playing with: keyboard", "Jugando con: teclado"],
	"detected_pad": ["Playing with: gamepad", "Jugando con: mando"],
	"edit_kb": ["Editing: Keyboard  (press to switch)", "Editando: Teclado  (pulsa para cambiar)"],
	"edit_pad": ["Editing: Gamepad  (press to switch)", "Editando: Mando  (pulsa para cambiar)"],
	"press_key": ["Press a key...  (Esc cancels)", "Pulsa una tecla...  (Esc cancela)"],
	"press_btn": ["Press a button...  (Esc cancels)", "Pulsa un botón...  (Esc cancela)"],
	"pad_move": ["Move: left stick / D-pad", "Mover: palanca izquierda / cruceta"],
	"reset": ["Restore defaults", "Restaurar valores"],
	"back": ["Back", "Atrás"],
	"move_left": ["Move left", "Mover a la izquierda"],
	"move_right": ["Move right", "Mover a la derecha"],
	"move_down": ["Crouch / Down", "Agacharse / Bajar"],
	"jump": ["Jump", "Saltar"],
	"attack": ["Attack", "Atacar"],
	"power": ["Power", "Poder"],
	"dash": ["Dash", "Esquivar (dash)"],
	"interact": ["Interact", "Interactuar"],
	"use_item": ["Use item", "Usar objeto"],
	"inventory": ["Inventory", "Inventario"],
	"map": ["Map", "Mapa"],
	"weapon_swap": ["Swap weapon", "Cambiar arma"],
	"element_wheel": ["Element wheel", "Rueda de elementos"],
	"element_0": ["Element 0 (none)", "Elemento 0 (ninguno)"],
	"element_1": ["Element 1", "Elemento 1"],
	"element_2": ["Element 2", "Elemento 2"],
	"element_3": ["Element 3", "Elemento 3"],
	"element_4": ["Element 4", "Elemento 4"],
}

var _pad_mode := false
var _capturing: StringName = &""
var _rows := {}  # action -> {"button": Button, "icon": TextureRect, "label": Label}
var _status: Label
var _detected: Label
var _mode_button: Button
var _scroll: ScrollContainer
var _list: VBoxContainer
var _first: Button


static func t(key: String) -> String:
	var pair: Array = TEXTS.get(key, [key, key])
	return pair[1] if Localization.language == "es" else pair[0]


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_pad_mode = InputGlyphs.using_gamepad
	_detected = _make_label(12, DIM)
	add_child(_detected)
	_mode_button = _make_button("", _toggle_mode)
	add_child(_mode_button)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(420, 170)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 2)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	_status = _make_label(12, GOLD)
	add_child(_status)
	add_child(_make_button(t("reset"), _on_reset))
	add_child(_make_button(t("back"), func() -> void: closed.emit()))
	InputManager.bindings_changed.connect(_refresh)
	Localization.language_changed.connect(func(_l: String) -> void: _rebuild())
	_rebuild()


func first_focus() -> Button:
	return _mode_button


func _toggle_mode() -> void:
	_capturing = &""
	_pad_mode = not _pad_mode
	_rebuild()


func _on_reset() -> void:
	_capturing = &""
	InputManager.reset_all()


func _rebuild() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	var actions: Array = InputManager.PAD_ACTIONS if _pad_mode else InputManager.KEY_ACTIONS
	if _pad_mode:
		var note := _make_label(12, DIM)
		note.text = t("pad_move")
		_list.add_child(note)
	for a in actions:
		_add_row(a)
	_refresh()


func _add_row(action: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var b := _make_button(t(String(action)), _start_capture.bind(action))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	var slot := CenterContainer.new()
	slot.custom_minimum_size = Vector2(96, 30)
	row.add_child(slot)
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	slot.add_child(inner)
	var icon := TextureRect.new()
	icon.stretch_mode = TextureRect.STRETCH_KEEP
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(icon)
	var label := _make_label(12, CREAM)
	inner.add_child(label)
	_list.add_child(row)
	_rows[action] = {"button": b, "icon": icon, "label": label}
	if _first == null or not is_instance_valid(_first):
		_first = b


func _refresh() -> void:
	_detected.text = t("detected_pad") if InputGlyphs.using_gamepad else t("detected_kb")
	_mode_button.text = t("edit_pad") if _pad_mode else t("edit_kb")
	_status.text = ""
	for a in _rows:
		var r: Dictionary = _rows[a]
		var ev := InputGlyphs.action_event(a, _pad_mode)
		var tex := InputGlyphs.event_texture(ev)
		var icon: TextureRect = r.icon
		var label: Label = r.label
		if a == _capturing:
			icon.texture = null
			label.text = "..."
			label.add_theme_color_override("font_color", GOLD)
			_status.text = t("press_btn") if _pad_mode else t("press_key")
		else:
			icon.texture = tex
			label.text = "" if tex != null else (InputGlyphs.event_label(ev) if ev != null else "-")
			label.add_theme_color_override("font_color", CREAM)


func _start_capture(action: StringName) -> void:
	_capturing = action
	_refresh()


func _input(event: InputEvent) -> void:
	if _capturing == &"" or not is_visible_in_tree():
		return
	var action := _capturing
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		_capturing = &""
		if event.keycode != KEY_ESCAPE and not _pad_mode:
			InputManager.set_key(action, InputGlyphs.key_code(event))
		_refresh()
		_focus_row(action)
	elif event is InputEventJoypadButton and event.pressed and _pad_mode:
		get_viewport().set_input_as_handled()
		_capturing = &""
		InputManager.set_button(action, event.button_index)
		_refresh()
		_focus_row(action)


func _focus_row(action: StringName) -> void:
	if _rows.has(action):
		(_rows[action].button as Button).grab_focus.call_deferred()


# ------------------------------------------------------------------ Estilo (igual que los menús)

func _make_label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _make_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_outline_color", OUTLINE)
	b.add_theme_constant_override("outline_size", 5)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_bottom = 3
	empty.content_margin_left = 6
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_width_bottom = 2
	focus.border_color = GOLD
	focus.content_margin_bottom = 3
	focus.content_margin_left = 6
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.add_theme_stylebox_override("focus", focus)
	b.pressed.connect(on_press)
	b.mouse_entered.connect(b.grab_focus)
	return b
