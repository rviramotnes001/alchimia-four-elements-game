@tool
class_name InputGlyphs
extends RefCounted
## Íconos y nombres de teclas/botones según el último dispositivo usado (teclado o mando).
## - Teclado: art/Commands/keyboard_dark.png y keyboard_arrows.png.
## - Mando PlayStation/DualShock: art/Commands/playstation_buttons.png (botones grises).
##   Mandos Xbox/Switch: por ahora solo texto (A, B, X, Y...), hasta que se agreguen sus íconos.
## Uso: InputGlyphs.format(tr("TUT_MOVE")) con tokens {accion}; InputGlyphs.action_glyph(&"interact") devuelve la textura.
## InputManager (autoload) llama note_event() con cada entrada para seguir el dispositivo activo.

static var using_gamepad := false
## true si el mando activo es Xbox/Switch (sin íconos propios todavía): se muestran nombres en texto.
static var pad_text_mode := false

const KB_SHEET := "res://art/Commands/keyboard_dark.png"
const KB_ARROWS := "res://art/Commands/keyboard_arrows.png"
const PS_SHEET := "res://art/Commands/playstation_buttons.png"

const PAD_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start", JOY_BUTTON_GUIDE: "Home",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "D-Up", JOY_BUTTON_DPAD_DOWN: "D-Down",
	JOY_BUTTON_DPAD_LEFT: "D-Left", JOY_BUTTON_DPAD_RIGHT: "D-Right",
}

const PS_NAMES := {
	JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options", JOY_BUTTON_GUIDE: "PS",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_TOUCHPAD: "Touchpad",
	JOY_BUTTON_DPAD_UP: "D-Up", JOY_BUTTON_DPAD_DOWN: "D-Down",
	JOY_BUTTON_DPAD_LEFT: "D-Left", JOY_BUTTON_DPAD_RIGHT: "D-Right",
}

# Recortes (px) dentro de playstation_buttons.png.
const PS_RECTS := {
	JOY_BUTTON_A: Rect2i(118, 127, 20, 20),
	JOY_BUTTON_B: Rect2i(135, 111, 20, 20),
	JOY_BUTTON_X: Rect2i(101, 110, 20, 20),
	JOY_BUTTON_Y: Rect2i(118, 94, 20, 20),
	JOY_BUTTON_BACK: Rect2i(30, 34, 16, 25),
	JOY_BUTTON_GUIDE: Rect2i(76, 85, 21, 21),
	JOY_BUTTON_START: Rect2i(127, 34, 16, 25),
	JOY_BUTTON_LEFT_STICK: Rect2i(308, 103, 22, 22),
	JOY_BUTTON_RIGHT_STICK: Rect2i(308, 103, 22, 22),
	JOY_BUTTON_LEFT_SHOULDER: Rect2i(173, 100, 31, 21),
	JOY_BUTTON_RIGHT_SHOULDER: Rect2i(214, 100, 31, 21),
	JOY_BUTTON_TOUCHPAD: Rect2i(51, 37, 71, 42),
	JOY_BUTTON_DPAD_UP: Rect2i(177, 12, 43, 43),
	JOY_BUTTON_DPAD_RIGHT: Rect2i(221, 12, 43, 43),
	JOY_BUTTON_DPAD_DOWN: Rect2i(265, 12, 43, 43),
	JOY_BUTTON_DPAD_LEFT: Rect2i(309, 12, 43, 43),
}

static var _cache := {}


# ------------------------------------------------------------------ Dispositivo activo

static func note_event(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		using_gamepad = true
		detect_pad(event.device)
	elif (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		using_gamepad = false


## Mira el nombre del mando para saber si hay íconos PlayStation o solo texto.
static func detect_pad(device: int) -> void:
	var n := Input.get_joy_name(device).to_lower()
	pad_text_mode = n.contains("xbox") or n.contains("x-box") or n.contains("xinput") \
			or n.contains("nintendo") or n.contains("switch") or n.contains("pro controller")


## Nombre del primer mando conectado ("" si no hay).
static func pad_name() -> String:
	var pads := Input.get_connected_joypads()
	return Input.get_joy_name(pads[0]) if not pads.is_empty() else ""


# ------------------------------------------------------------------ Eventos -> texto / textura

static func key_code(ev: InputEventKey) -> int:
	if ev.keycode != 0:
		return ev.keycode
	return DisplayServer.keyboard_get_keycode_from_physical(ev.physical_keycode)


static func action_event(action: StringName, gamepad: bool) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	for ev in InputMap.action_get_events(action):
		if gamepad and (ev is InputEventJoypadButton or ev is InputEventJoypadMotion):
			return ev
		if not gamepad and (ev is InputEventKey or ev is InputEventMouseButton):
			return ev
	return null


static func event_label(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return OS.get_keycode_string(key_code(ev))
	if ev is InputEventJoypadButton:
		var names: Dictionary = PAD_NAMES if pad_text_mode else PS_NAMES
		return names.get(ev.button_index, "Btn %d" % ev.button_index)
	if ev is InputEventJoypadMotion:
		match ev.axis:
			JOY_AXIS_TRIGGER_LEFT:
				return "LT" if pad_text_mode else "L2"
			JOY_AXIS_TRIGGER_RIGHT:
				return "RT" if pad_text_mode else "R2"
			JOY_AXIS_LEFT_X:
				return "Stick ←" if ev.axis_value < 0.0 else "Stick →"
			JOY_AXIS_LEFT_Y:
				return "Stick ↑" if ev.axis_value < 0.0 else "Stick ↓"
		return "Stick"
	if ev is InputEventMouseButton:
		return "Mouse %d" % ev.button_index
	return ev.as_text() if ev != null else "?"


## Textura del ícono del evento (null si no hay ícono: se usa el texto).
static func event_texture(ev: InputEvent) -> Texture2D:
	if ev is InputEventKey:
		return _key_texture(key_code(ev))
	if pad_text_mode:
		return null
	if ev is InputEventJoypadButton and PS_RECTS.has(ev.button_index):
		return _atlas(PS_SHEET, PS_RECTS[ev.button_index])
	if ev is InputEventJoypadMotion:
		match ev.axis:
			JOY_AXIS_TRIGGER_LEFT:
				return _atlas(PS_SHEET, Rect2i(173, 122, 31, 28))
			JOY_AXIS_TRIGGER_RIGHT:
				return _atlas(PS_SHEET, Rect2i(214, 122, 31, 28))
			JOY_AXIS_LEFT_X:
				return _atlas(PS_SHEET, Rect2i(279, 103, 28, 22) if ev.axis_value < 0.0 else Rect2i(331, 103, 28, 22))
			JOY_AXIS_LEFT_Y:
				return _atlas(PS_SHEET, Rect2i(308, 74, 22, 28) if ev.axis_value < 0.0 else Rect2i(308, 126, 22, 28))
	return null


static func action_glyph(action: StringName, gamepad := using_gamepad) -> Texture2D:
	return event_texture(action_event(action, gamepad))


static func action_text(action: StringName, gamepad := using_gamepad) -> String:
	if not InputMap.has_action(action):
		return String(action)
	var ev := action_event(action, gamepad)
	if ev == null:
		return "-"
	return event_label(ev)


## Reemplaza {accion} por el nombre de su tecla/botón.
static func format(text: String) -> String:
	var out := text
	for action in InputMap.get_actions():
		var token := "{%s}" % action
		if out.contains(token):
			out = out.replace(token, "[%s]" % action_text(action))
	return out


## Rellena un RichTextLabel: el texto con cada {accion} sustituida por su ícono (o su nombre si no hay ícono).
static func fill_rich(rtl: RichTextLabel, text: String) -> void:
	rtl.clear()
	rtl.push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
	var re := RegEx.new()
	re.compile("\\{(\\w+)\\}")
	var pos := 0
	for m in re.search_all(text):
		rtl.add_text(text.substr(pos, m.get_start() - pos))
		pos = m.get_end()
		var action := StringName(m.get_string(1))
		if not InputMap.has_action(action):
			rtl.add_text(m.get_string(0))
			continue
		var tex := action_glyph(action)
		if tex != null:
			rtl.add_image(tex)
		else:
			rtl.add_text("[%s]" % action_text(action))
	rtl.add_text(text.substr(pos))
	rtl.pop()


# ------------------------------------------------------------------ Recortes de las hojas

static func _atlas(path: String, rect: Rect2i) -> AtlasTexture:
	var key := "%s:%s" % [path, rect]
	if _cache.has(key):
		return _cache[key]
	var tex := load(path) as Texture2D
	if tex == null:
		return null
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(rect)
	_cache[key] = at
	return at


static func _key_texture(code: int) -> Texture2D:
	if code >= KEY_A and code <= KEY_Z:
		var i := code - KEY_A
		return _atlas(KB_SHEET, Rect2i(10 + 27 * (i % 13), 11 if i < 13 else 39, 26, 27))
	if code >= KEY_0 and code <= KEY_9:
		var col := 9 if code == KEY_0 else code - KEY_1
		return _atlas(KB_SHEET, Rect2i(10 + 27 * col, 71, 26, 27))
	match code:
		KEY_SPACE:
			return _atlas(KB_SHEET, Rect2i(280, 71, 80, 27))
		KEY_ESCAPE:
			return _atlas(KB_SHEET, Rect2i(10, 104, 28, 27))
		KEY_CTRL:
			return _atlas(KB_SHEET, Rect2i(40, 104, 37, 27))
		KEY_ALT:
			return _atlas(KB_SHEET, Rect2i(78, 104, 37, 27))
		KEY_BACKSPACE:
			return _atlas(KB_SHEET, Rect2i(154, 104, 58, 27))
		KEY_ENTER, KEY_KP_ENTER:
			return _atlas(KB_SHEET, Rect2i(213, 104, 39, 40))
		KEY_SHIFT:
			return _atlas(KB_SHEET, Rect2i(253, 104, 35, 27))
		KEY_MENU:
			return _atlas(KB_SHEET, Rect2i(289, 104, 35, 27))
		KEY_META:
			return _atlas(KB_SHEET, Rect2i(325, 104, 35, 27))
		KEY_UP:
			return _atlas(KB_ARROWS, Rect2i(28, 1, 26, 27))
		KEY_LEFT:
			return _atlas(KB_ARROWS, Rect2i(1, 29, 26, 27))
		KEY_DOWN:
			return _atlas(KB_ARROWS, Rect2i(28, 29, 26, 27))
		KEY_RIGHT:
			return _atlas(KB_ARROWS, Rect2i(55, 29, 26, 27))
	return null
