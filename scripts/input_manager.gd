extends Node
## Autoload "InputManager": detecta si se juega con teclado o con mando y guarda los botones que el jugador reasigna.
## - Dispositivo activo: el último que se usó (InputGlyphs.using_gamepad). Al abrir el juego, si hay un mando
##   conectado se empieza con mando; en cuanto se pulsa una tecla pasa a teclado, y al revés.
## - Reasignación: set_key() / set_button() cambian la tecla/botón PRINCIPAL de la acción (las alternativas, como las
##   flechas, se conservan). Si la tecla ya la usaba otra acción, se intercambian. Se guarda en user://controls.cfg.

signal device_changed(gamepad: bool)
signal bindings_changed

const SAVE_PATH := "user://controls.cfg"
const KEY_ACTIONS: Array[StringName] = [
	&"move_left", &"move_right", &"move_down", &"jump", &"attack", &"power", &"dash", &"interact",
	&"weapon_swap", &"element_wheel", &"element_1", &"element_2", &"element_3", &"element_4", &"element_0",
	&"use_item", &"inventory", &"map",
]
## Acciones con botón de mando reasignable (el movimiento va en la palanca y la cruceta).
const PAD_ACTIONS: Array[StringName] = [
	&"jump", &"attack", &"power", &"dash", &"interact", &"weapon_swap", &"element_wheel", &"use_item", &"inventory", &"map",
]

var _defaults := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_add_move_up()
	_add_map_action()
	_add_dpad_defaults()
	_add_menu_pad_defaults()
	for a in KEY_ACTIONS:
		_defaults[a] = _copy_events(a)
	_load()
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		InputGlyphs.using_gamepad = true
		InputGlyphs.detect_pad(pads[0])
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _input(event: InputEvent) -> void:
	var before := InputGlyphs.using_gamepad
	InputGlyphs.note_event(event)
	if before != InputGlyphs.using_gamepad:
		device_changed.emit(InputGlyphs.using_gamepad)


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	var before := InputGlyphs.using_gamepad
	if connected:
		InputGlyphs.detect_pad(device)
	elif Input.get_connected_joypads().is_empty():
		InputGlyphs.using_gamepad = false
	if before != InputGlyphs.using_gamepad:
		device_changed.emit(InputGlyphs.using_gamepad)


## "move_up" (mirar arriba): flecha arriba y palanca hacia arriba (W ya es saltar). Se crea aquí si el proyecto no la trae.
func _add_move_up() -> void:
	if InputMap.has_action(&"move_up"):
		return
	InputMap.add_action(&"move_up", 0.5)
	var k := InputEventKey.new()
	k.keycode = KEY_UP
	InputMap.action_add_event(&"move_up", k)
	var m := InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_LEFT_Y
	m.axis_value = -1.0
	InputMap.action_add_event(&"move_up", m)
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_DPAD_UP
	InputMap.action_add_event(&"move_up", b)


## "map" (mapa grande): M y presionar el stick derecho (R3). Se crea aquí para que entre en el panel de controles.
func _add_map_action() -> void:
	if InputMap.has_action(&"map"):
		return
	InputMap.add_action(&"map", 0.5)
	var k := InputEventKey.new()
	k.keycode = KEY_M
	InputMap.action_add_event(&"map", k)
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_RIGHT_STICK
	InputMap.action_add_event(&"map", b)


## La cruceta también mueve al personaje (antes solo la palanca).
func _add_dpad_defaults() -> void:
	for pair in [[&"move_left", JOY_BUTTON_DPAD_LEFT], [&"move_right", JOY_BUTTON_DPAD_RIGHT], [&"move_down", JOY_BUTTON_DPAD_DOWN]]:
		var action: StringName = pair[0]
		if not InputMap.has_action(action) or primary_button(action) == pair[1] or _has_button(action, pair[1]):
			continue
		var ev := InputEventJoypadButton.new()
		ev.button_index = pair[1]
		InputMap.action_add_event(action, ev)


## Los menús (ui_accept / ui_cancel) no traían botones de mando: ✕ acepta y ○ cancela.
func _add_menu_pad_defaults() -> void:
	for pair in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var action: StringName = pair[0]
		if not InputMap.has_action(action) or _has_button(action, pair[1]):
			continue
		var ev := InputEventJoypadButton.new()
		ev.button_index = pair[1]
		InputMap.action_add_event(action, ev)


# ------------------------------------------------------------------ Consulta

func primary_key(action: StringName) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey:
			return InputGlyphs.key_code(e)
	return 0


func primary_button(action: StringName) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			return e.button_index
	return -1


func _has_key(action: StringName, code: int) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and InputGlyphs.key_code(e) == code:
			return true
	return false


func _has_button(action: StringName, button: int) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and e.button_index == button:
			return true
	return false


# ------------------------------------------------------------------ Reasignar

func set_key(action: StringName, code: int) -> void:
	var old := primary_key(action)
	if old == code:
		return
	for other in KEY_ACTIONS:
		if other == action or not _has_key(other, code):
			continue
		if primary_key(other) == code and old != 0:
			_put_key(other, old)  # intercambio
		else:
			_remove_key(other, code)
	_put_key(action, code)
	_save()
	bindings_changed.emit()


func set_button(action: StringName, button: int) -> void:
	var old := primary_button(action)
	if old == button:
		return
	for other in PAD_ACTIONS:
		if other == action or primary_button(other) != button:
			continue
		if old != -1:
			_put_button(other, old)
		else:
			_remove_button(other, button)
	_put_button(action, button)
	_save()
	bindings_changed.emit()


func reset_all() -> void:
	for a in KEY_ACTIONS:
		InputMap.action_erase_events(a)
		for e in _defaults[a]:
			InputMap.action_add_event(a, e.duplicate())
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	bindings_changed.emit()


func _put_key(action: StringName, code: int) -> void:
	var events := InputMap.action_get_events(action)
	var replaced := false
	InputMap.action_erase_events(action)
	for e in events:
		if e is InputEventKey:
			if not replaced:
				InputMap.action_add_event(action, _new_key(code))
				replaced = true
				continue
			if InputGlyphs.key_code(e) == code:
				continue
		InputMap.action_add_event(action, e)
	if not replaced:
		InputMap.action_add_event(action, _new_key(code))


func _remove_key(action: StringName, code: int) -> void:
	var events := InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	for e in events:
		if e is InputEventKey and InputGlyphs.key_code(e) == code:
			continue
		InputMap.action_add_event(action, e)


func _put_button(action: StringName, button: int) -> void:
	var events := InputMap.action_get_events(action)
	var replaced := false
	InputMap.action_erase_events(action)
	for e in events:
		if e is InputEventJoypadButton:
			if not replaced:
				InputMap.action_add_event(action, _new_button(button))
				replaced = true
			continue
		InputMap.action_add_event(action, e)
	if not replaced:
		InputMap.action_add_event(action, _new_button(button))


func _remove_button(action: StringName, button: int) -> void:
	var events := InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	for e in events:
		if e is InputEventJoypadButton and e.button_index == button:
			continue
		InputMap.action_add_event(action, e)


func _new_key(code: int) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code as Key
	return k


func _new_button(button: int) -> InputEventJoypadButton:
	var b := InputEventJoypadButton.new()
	b.button_index = button as JoyButton
	return b


func _copy_events(action: StringName) -> Array:
	var out := []
	for e in InputMap.action_get_events(action):
		out.append(e.duplicate())
	return out


# ------------------------------------------------------------------ Guardado

func _save() -> void:
	var cfg := ConfigFile.new()
	for a in KEY_ACTIONS:
		var code := primary_key(a)
		if code != 0 and code != _default_key(a):
			cfg.set_value("keyboard", String(a), code)
	for a in PAD_ACTIONS:
		var b := primary_button(a)
		if b != -1 and b != _default_button(a):
			cfg.set_value("gamepad", String(a), b)
	if cfg.get_sections().is_empty():
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
		return
	cfg.save(SAVE_PATH)


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	for a in KEY_ACTIONS:
		if cfg.has_section_key("keyboard", String(a)):
			_put_key(a, int(cfg.get_value("keyboard", String(a))))
	for a in PAD_ACTIONS:
		if cfg.has_section_key("gamepad", String(a)):
			_put_button(a, int(cfg.get_value("gamepad", String(a))))


func _default_key(action: StringName) -> int:
	for e in _defaults.get(action, []):
		if e is InputEventKey:
			return InputGlyphs.key_code(e)
	return 0


func _default_button(action: StringName) -> int:
	for e in _defaults.get(action, []):
		if e is InputEventJoypadButton:
			return e.button_index
	return -1
