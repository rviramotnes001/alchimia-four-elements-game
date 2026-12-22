class_name PauseMenu
extends CanvasLayer
## Menú de pausa. Esc / Start lo abre durante el juego (no en cutscenes ni transiciones).
## Reanudar, Opciones (idioma, pantalla completa), Volver al título y Salir.
## Pausa el árbol; el menú sigue funcionando con process_mode ALWAYS.

const CREAM := Color("fff4dc")
const GOLD := Color("ffd27a")
const OUTLINE := Color(0.06, 0.04, 0.03, 0.95)
const TITLE_SCENE := "res://scenes/main_menu.tscn"
const SETTINGS_PATH := "user://settings.cfg"

var _root: Control
var _title: Label
var _list: VBoxContainer
var _state := "main"  # main | options | controls
var _open := false
var _leaving := false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	# Panel con el mismo marco dorado del mapa (antes era texto suelto sobre el juego).
	var frame := UiFrame.new()
	frame.set_anchors_preset(Control.PRESET_CENTER)
	frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	frame.grow_vertical = Control.GROW_DIRECTION_BOTH
	frame.custom_minimum_size = Vector2(190, 0)
	_root.add_child(frame)
	frame.add_child(box)
	_title = _label(24, GOLD)
	box.add_child(_title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 4)
	box.add_child(_list)
	Localization.language_changed.connect(func(_l: String) -> void:
		if _open:
			_refresh())


func _unhandled_input(event: InputEvent) -> void:
	if _leaving:
		return
	var pressed: bool = event.is_action_pressed("ui_cancel") \
			or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)
	if not pressed:
		return
	# Con el inventario o el mapa abiertos, Esc/Start los cierra a ellos (no se abre la pausa encima).
	if not _open and (InventoryPanel.any_open(get_tree()) or MapScreen.is_open()):
		return
	if _open:
		get_viewport().set_input_as_handled()
		if _state == "controls":
			_state = "options"
			_refresh()
		elif _state == "audio":
			_state = "options"
			_refresh()
		elif _state == "options":
			_state = "main"
			_refresh()
		else:
			_close()
	else:
		var world := get_tree().get_first_node_in_group("world")
		if world and world.has_method("can_pause") and world.can_pause():
			get_viewport().set_input_as_handled()
			_show()


func _show() -> void:
	_open = true
	_state = "main"
	get_tree().paused = true
	_root.visible = true
	_refresh()


func _close() -> void:
	_open = false
	_root.visible = false
	# Si debajo sigue abierto el inventario, el juego sigue en pausa.
	if not InventoryPanel.any_open(get_tree()):
		get_tree().paused = false


func _refresh() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var first: Button
	if _state == "controls":
		_title.text = ControlsPanel.t("title")
		var panel := ControlsPanel.new()
		panel.closed.connect(func() -> void:
			_state = "options"
			_refresh())
		_list.add_child(panel)
		first = panel.first_focus()
	elif _state == "audio":
		_title.text = tr("MENU_AUDIO")
		first = _add_volume(&"master", "MENU_VOL_MASTER")
		_add_volume(&"music", "MENU_VOL_MUSIC")
		_add_volume(&"sfx", "MENU_VOL_SFX")
		_add(tr("MENU_BACK"), func() -> void:
			_state = "options"
			_refresh())
	elif _state == "options":
		_title.text = tr("MENU_OPTIONS")
		var lang := "Español" if Localization.language == "es" else "English"
		first = _add(tr("MENU_LANGUAGE") % lang, func() -> void:
			Localization.set_language("en" if Localization.language == "es" else "es"))
		var on_off := tr("MENU_ON") if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else tr("MENU_OFF")
		_add(tr("MENU_FULLSCREEN") % on_off, _toggle_fullscreen)
		_add(tr("MENU_MINIMAP") % Minimap.mode_text(), func() -> void:
			Minimap.cycle_mode()
			_refresh())
		_add(tr("MENU_AUDIO"), func() -> void:
			_state = "audio"
			_refresh())
		_add(ControlsPanel.t("title"), func() -> void:
			_state = "controls"
			_refresh())
		_add(tr("MENU_BACK"), func() -> void:
			_state = "main"
			_refresh())
	else:
		_title.text = tr("PAUSE_TITLE")
		first = _add(tr("MENU_RESUME"), _close)
		_add(tr("MENU_MAP"), _open_map)
		_add(tr("MENU_OPTIONS"), func() -> void:
			_state = "options"
			_refresh())
		_add(tr("MENU_TO_TITLE"), _to_title)
		_add(tr("MENU_QUIT"), _quit)
	if first != null:
		(func() -> void:
			if is_instance_valid(first) and first.is_inside_tree():
				first.grab_focus()).call_deferred()


func _open_map() -> void:
	_close()
	for n in get_tree().get_nodes_in_group("world"):
		var m := n.get_node_or_null("MapScreen") as MapScreen
		if m == null:
			for c in n.get_children():
				if c is MapScreen:
					m = c
		if m:
			m.open()
			return


func _toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("video", "fullscreen", full)
	config.save(SETTINGS_PATH)
	_refresh()


func _to_title() -> void:
	_leaving = true
	await _fade_black()
	get_tree().paused = false
	get_tree().change_scene_to_file(TITLE_SCENE)


func _quit() -> void:
	_leaving = true
	await _fade_black()
	get_tree().quit()


func _fade_black() -> void:
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.modulate.a = 0.0
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(rect)
	var tw := create_tween()
	tw.tween_property(rect, "modulate:a", 1.0, 0.35)
	await tw.finished


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 5)
	return l



## Botón de volumen: cada pulsación sube 10 puntos (0..100) y cambia su propio texto, sin reconstruir el menú
## (así el foco no salta al primer botón).
func _add_volume(kind: StringName, key: String) -> Button:
	var holder: Array = []
	var b := _add(tr(key) % AudioManager.volume_percent(kind), func() -> void:
		AudioManager.cycle_volume(kind)
		(holder[0] as Button).text = tr(key) % AudioManager.volume_percent(kind))
	holder.append(b)
	return b


func _add(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.focus_entered.connect(func() -> void: AudioManager.play_ui_move())
	b.pressed.connect(func() -> void: AudioManager.play_ui_select())
	b.text = text
	b.flat = true
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_outline_color", OUTLINE)
	b.add_theme_constant_override("outline_size", 5)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_bottom = 4
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_width_bottom = 2
	focus.border_color = GOLD
	focus.content_margin_bottom = 4
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	b.add_theme_stylebox_override("focus", focus)
	b.pressed.connect(on_press)
	b.mouse_entered.connect(b.grab_focus)
	_list.add_child(b)
	return b
