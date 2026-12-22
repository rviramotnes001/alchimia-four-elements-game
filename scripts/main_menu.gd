class_name MainMenu
extends Control
## Menú de inicio. El fondo es la primera imagen de la intro (el reino). "Iniciar juego" lanza la
## intro SOBRE ese mismo fondo (fundido continuo, sin corte) y al terminar carga el mundo.
## Botones en una fila abajo (tapan poco): Continuar (solo si hay partida), Iniciar juego, Opciones, Salir.
## Teclado/mando: izquierda/derecha para moverse, aceptar para elegir, cancelar para volver.

const BG_IMAGE := "res://art/Cut Scenes/Intro/intro_01_reino.jpg"
const WORLD_SCENE := "res://scenes/world.tscn"
const INTRO_ID := &"intro"
const CREAM := Color("fff4dc")
const GOLD := Color("ffd27a")
const OUTLINE := Color(0.06, 0.04, 0.03, 0.95)
const ZOOM_MAX := 1.06
const ZOOM_TIME := 40.0
const SETTINGS_PATH := "user://settings.cfg"

var _mat: ShaderMaterial
var _zoom_tween: Tween
var _title: Label
var _subtitle: Label
var _ui: VBoxContainer
var _prompt: Label
var _row: HBoxContainer
var _overlay: Control  # panel de controles a pantalla completa
var _fade: ColorRect
var _state := "main"  # main | options | confirm | controls | audio
var _busy := false


const MUSIC_DB := -6.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_saved_window_mode()
	_build()
	AudioManager.play_music(&"main_theme", 1.5, MUSIC_DB)
	Localization.language_changed.connect(func(_l: String) -> void: _refresh())
	_refresh()
	_fade_in()


func _unhandled_input(event: InputEvent) -> void:
	if _busy or not event.is_action_pressed("ui_cancel"):
		return
	if _state != "main":
		get_viewport().set_input_as_handled()
		_state = "options" if _state == "controls" or _state == "audio" else "main"
		_refresh()


# ------------------------------------------------------------------ Construcción

func _build() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
	var bg := TextureRect.new()
	bg.texture = load(BG_IMAGE) as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = CutscenePlayer.MOTION_SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	bg.material = _mat
	add_child(bg)
	# Zoom muy lento: la intro continúa desde el zoom en el que esté al pulsar "Iniciar juego".
	_zoom_tween = create_tween()
	_zoom_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_zoom_tween.tween_method(func(v: float) -> void: _mat.set_shader_parameter("zoom", v), 1.0, ZOOM_MAX, ZOOM_TIME)

	_add_shade(true, 150.0, 0.6)
	_add_shade(false, 130.0, 0.85)

	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE)
	top.offset_top = 22.0
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	top.add_theme_constant_override("separation", 2)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	_title = _make_label(48, CREAM, 8)
	top.add_child(_title)
	_subtitle = _make_label(16, GOLD, 5)
	top.add_child(_subtitle)

	_ui = VBoxContainer.new()
	_ui.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	_ui.offset_top = -78.0
	_ui.offset_bottom = -16.0
	_ui.alignment = BoxContainer.ALIGNMENT_END
	_ui.add_theme_constant_override("separation", 8)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui)
	_prompt = _make_label(16, GOLD, 5)
	_ui.add_child(_prompt)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 36)
	_ui.add_child(_row)

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _add_shade(on_top: bool, height: float, alpha: float) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0))
	gradient.set_color(1, Color(0, 0, 0, alpha))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.width = 8
	tex.height = 128
	# Arriba: opaco en el borde y se desvanece hacia abajo; abajo, al revés.
	tex.fill_from = Vector2(0, 1) if on_top else Vector2(0, 0)
	tex.fill_to = Vector2(0, 0) if on_top else Vector2(0, 1)
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.custom_minimum_size = Vector2(0, height)
	rect.set_anchors_and_offsets_preset(
		Control.PRESET_TOP_WIDE if on_top else Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	add_child(rect)


func _make_label(font_size: int, color: Color, outline: int) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", outline)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.focus_entered.connect(func() -> void: AudioManager.play_ui_move())
	b.pressed.connect(func() -> void: AudioManager.play_ui_select())
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", GOLD)
	b.add_theme_color_override("font_focus_color", GOLD)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_outline_color", OUTLINE)
	b.add_theme_constant_override("outline_size", 5)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 4
	empty.content_margin_right = 4
	empty.content_margin_bottom = 4
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_width_bottom = 2
	focus.border_color = GOLD
	focus.content_margin_left = 4
	focus.content_margin_right = 4
	focus.content_margin_bottom = 4
	for state in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, empty)
	b.add_theme_stylebox_override("focus", focus)
	b.pressed.connect(on_press)
	b.mouse_entered.connect(func() -> void:
		if not _busy:
			b.grab_focus())
	return b


# ------------------------------------------------------------------ Estados del menú

func _refresh() -> void:
	_title.text = tr("TITLE_MAIN")
	_subtitle.text = tr("TITLE_SUB")
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	_prompt.text = ""
	_prompt.visible = false
	var first_button: Button = null
	match _state:
		"controls":
			var panel := ControlsPanel.new()
			panel.closed.connect(func() -> void:
				_state = "options"
				_refresh())
			_overlay = Control.new()
			_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
			var dim := ColorRect.new()
			dim.color = Color(0.03, 0.02, 0.02, 0.96)
			dim.set_anchors_preset(Control.PRESET_FULL_RECT)
			_overlay.add_child(dim)
			var center := CenterContainer.new()
			center.set_anchors_preset(Control.PRESET_FULL_RECT)
			_overlay.add_child(center)
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", 8)
			center.add_child(box)
			var heading := _make_label(24, GOLD, 5)
			heading.text = ControlsPanel.t("title")
			box.add_child(heading)
			box.add_child(panel)
			add_child(_overlay)
			move_child(_overlay, _fade.get_index())
			first_button = panel.first_focus()
		"audio":
			first_button = _add_volume(&"master", "MENU_VOL_MASTER")
			_add_volume(&"music", "MENU_VOL_MUSIC")
			_add_volume(&"sfx", "MENU_VOL_SFX")
			_add(tr("MENU_BACK"), func() -> void:
				_state = "options"
				_refresh())
		"options":
			var lang_name := "Español" if Localization.language == "es" else "English"
			first_button = _add(tr("MENU_LANGUAGE") % lang_name, _toggle_language)
			var on_off := tr("MENU_ON") if _is_fullscreen() else tr("MENU_OFF")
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
			_add(tr("MENU_BACK"), _go_main)
		"confirm":
			_prompt.text = tr("MENU_CONFIRM_NEW")
			_prompt.visible = true
			_add(tr("MENU_YES"), _start_new_game)
			first_button = _add(tr("MENU_NO"), _go_main)
		_:
			if SaveGame.exists():
				first_button = _add(tr("MENU_CONTINUE"), _continue_game)
				_add(tr("MENU_START"), _on_start_pressed)
			else:
				first_button = _add(tr("MENU_START"), _on_start_pressed)
			_add(tr("MENU_OPTIONS"), _open_options)
			_add(tr("MENU_QUIT"), _quit_game)
	first_button.grab_focus.call_deferred()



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
	var b := _make_button(text, on_press)
	_row.add_child(b)
	return b


func _go_main() -> void:
	_state = "main"
	_refresh()


func _open_options() -> void:
	_state = "options"
	_refresh()


func _on_start_pressed() -> void:
	if SaveGame.exists():
		_state = "confirm"
		_refresh()
	else:
		_start_new_game()


func _toggle_language() -> void:
	Localization.set_language("en" if Localization.language == "es" else "es")


func _toggle_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	var full := mode != DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("video", "fullscreen", full)
	config.save(SETTINGS_PATH)
	_refresh()


func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func _apply_saved_window_mode() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK and bool(config.get_value("video", "fullscreen", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


# ------------------------------------------------------------------ Acciones

## Partida nueva: lanza la intro sobre el fondo del menú y, al terminar (o saltarla), carga el mundo.
func _start_new_game() -> void:
	if _busy:
		return
	_busy = true
	if _zoom_tween:
		_zoom_tween.kill()
	var zoom := float(_mat.get_shader_parameter("zoom"))
	World.start_mode = World.StartMode.NEW
	World.new_game_flags = {"cutscene_" + String(INTRO_ID): true}
	var hide := create_tween()
	hide.tween_property(_ui, "modulate:a", 0.0, 0.3)
	AudioManager.play_music(&"introduccion", 1.5, MUSIC_DB)
	var cs := CutscenePlayer.play(self, INTRO_ID, {"from_menu": true, "start_zoom": zoom})
	await cs.finished
	_fade.modulate.a = 1.0
	get_tree().change_scene_to_file(WORLD_SCENE)


func _continue_game() -> void:
	if _busy:
		return
	_busy = true
	World.start_mode = World.StartMode.CONTINUE
	await _fade_out(0.5)
	get_tree().change_scene_to_file(WORLD_SCENE)


func _quit_game() -> void:
	if _busy:
		return
	_busy = true
	await _fade_out(0.35)
	get_tree().quit()


func _fade_in() -> void:
	_fade.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, 0.8)


func _fade_out(time: float) -> void:
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, time)
	await tw.finished
