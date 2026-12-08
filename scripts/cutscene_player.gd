class_name CutscenePlayer
extends CanvasLayer
## Reproduce una cutscene de Cutscenes.LIST: imágenes fijas con movimiento lento, transiciones y
## texto con efecto de máquina de escribir en una caja de diálogo.
##
## Uso:  var cs := CutscenePlayer.play(self, &"intro");  var skipped: bool = await cs.finished
## Se dibuja sobre todo (capa 50) y sigue funcionando con el árbol en pausa (process_mode ALWAYS).
## En el juego se llama con World.play_cutscene(id), que pausa, hace los fundidos y marca la cutscene como vista.
## Formato de los planos y controles: ver scripts/cutscenes.gd.

## Se emite al terminar (o saltar). `skipped` es true si el jugador la saltó.
signal finished(skipped: bool)
signal _advanced
signal _typing_done

const ADVANCE_ACTIONS: Array[String] = ["jump", "attack", "interact", "ui_accept"]
const SKIP_ACTION := "ui_cancel"
const SKIP_HOLD_TIME := 0.8
const CHARS_PER_SECOND := 24.0
const MOTION_ZOOM := 1.06
const DEFAULT_MOTION_TIME := 10.0
## Zoom/paneo dentro del shader (no se mueve ni escala el nodo): el motor redondea la posición de los
## nodos a pixeles enteros y la imagen daba saltos ("shake"); así el movimiento es continuo.
const MOTION_SHADER := "shader_type canvas_item;\nuniform float zoom = 1.0;\nuniform vec2 pan = vec2(0.0);\nvoid fragment() {\n\tvec2 uv = (UV - 0.5) / zoom + 0.5 + pan;\n\tCOLOR = texture(TEXTURE, uv);\n}\n"
const DEFAULT_FADE := 0.7
const DEFAULT_AUTO_NO_TEXT := 3.0
const END_FADE := 0.6
const BOX_TEXTURE := preload("res://art/UI/Dialog Box.png")
const TEXT_COLOR := Color("4a2f1c")
const SPEAKER_COLOR := Color("a4521c")
## Estilo del texto: "subtitle" (degradado oscuro suave + texto con contorno, tapa muy poco) o "box" (pergamino).
const TEXT_STYLE := "subtitle"
const SUB_TEXT_COLOR := Color("fff4dc")
const SUB_SPEAKER_COLOR := Color("ffd27a")
const SUB_OUTLINE_COLOR := Color(0.06, 0.04, 0.03, 0.95)
const SHADE_HEIGHT := 120.0
const SHADE_ALPHA := 0.8
const SUB_HEIGHT := 64.0
const FONT_SIZE := 16
const BOX_HEIGHT := 84.0
const BOX_MAX_WIDTH := 560.0
const BOX_MARGIN := 14.0

var cutscene_id: StringName = &""

var _shots: Array = []
var _skipped := false
var _skip_hold := 0.0
var _typing := false
var _typed_chars := 0
var _accept_input := false
var _shot_id := 0
var _box_on_top := false
var _from_menu := false
var _start_zoom := 0.0
var _bg: ColorRect
var _shade: TextureRect
var _text_tween: Tween
var _motion_tween: Tween
var _arrow_tween: Tween
var _box_tween: Tween

var _root: Control
var _stage: Control
var _cur: TextureRect
var _next: TextureRect
var _black: ColorRect
var _box: NinePatchRect
var _speaker: Label
var _label: Label
var _arrow: Polygon2D
var _skip_label: Label
var _skip_bar: ColorRect
var _sfx: AudioStreamPlayer


## `options` (opcional):
##   from_menu: true  → empieza transparente y el primer plano se funde sobre lo que haya debajo (el menú de inicio)
##   start_zoom: float → zoom inicial del primer plano (para enlazar con el zoom del menú sin salto)
static func play(host: Node, id: StringName, options: Dictionary = {}) -> CutscenePlayer:
	var cs := CutscenePlayer.new()
	cs.cutscene_id = id
	cs._from_menu = bool(options.get("from_menu", false))
	cs._start_zoom = float(options.get("start_zoom", 0.0))
	host.add_child(cs)
	return cs


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_run()


func _process(delta: float) -> void:
	_type_sound()
	if Input.is_action_pressed(SKIP_ACTION):
		_skip_hold += delta
		if _skip_hold >= SKIP_HOLD_TIME:
			_do_skip()
	else:
		_skip_hold = maxf(_skip_hold - delta * 3.0, 0.0)
	var show_hint := _skip_hold > 0.05
	_skip_label.visible = show_hint
	_skip_bar.visible = show_hint
	_skip_bar.size.x = 70.0 * clampf(_skip_hold / SKIP_HOLD_TIME, 0.0, 1.0)


func _input(event: InputEvent) -> void:
	if not _accept_input:
		return
	var pressed := false
	if event is InputEventMouseButton:
		pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	elif event.is_pressed() and not event.is_echo():
		for action in ADVANCE_ACTIONS:
			if event.is_action_pressed(action):
				pressed = true
				break
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_finish_typing()
	else:
		_advanced.emit()


# ------------------------------------------------------------------ Flujo

func _run() -> void:
	await get_tree().process_frame
	_shots = Cutscenes.get_shots(cutscene_id)
	if _shots.is_empty():
		push_warning("CutscenePlayer: la cutscene '%s' no existe o no tiene planos." % cutscene_id)
		finished.emit(false)
		queue_free()
		return
	if _from_menu:
		_bg.modulate.a = 0.0
		_black.modulate.a = 0.0
	else:
		_black.modulate.a = 1.0
	var first := true
	for shot in _shots:
		if _skipped:
			break
		await _play_shot(shot, first)
		first = false
	_accept_input = false
	await _hide_box(0.2)
	await _fade_black(1.0, END_FADE)
	finished.emit(_skipped)
	queue_free()


func _play_shot(shot: Dictionary, first: bool) -> void:
	_shot_id += 1
	_accept_input = false
	await _hide_box(0.15)
	var tex := _load_texture(str(shot.get("image", "")))
	var transition: String = str(shot.get("transition", "black" if (first and not _from_menu) else "fade"))
	var fade_time: float = float(shot.get("fade", DEFAULT_FADE))
	if _skipped:
		return

	match transition:
		"cut":
			_set_image(_cur, tex)
			_start_motion(_cur, shot, first)
			_black.modulate.a = 0.0
		"black":
			await _fade_black(1.0, fade_time * 0.5)
			_set_image(_cur, tex)
			_start_motion(_cur, shot, first)
			await _fade_black(0.0, fade_time)
		_:
			# Fundido cruzado: la imagen nueva aparece encima de la anterior.
			_black.modulate.a = 0.0
			_set_image(_next, tex)
			_next.modulate.a = 0.0
			_start_motion(_next, shot, first)
			var tw := create_tween()
			tw.tween_property(_next, "modulate:a", 1.0, fade_time)
			await tw.finished
			_bg.modulate.a = 1.0
			var old := _cur
			_cur = _next
			_next = old
			_next.modulate.a = 0.0
			_stage.move_child(_next, -1)
	if _skipped:
		return

	var sfx_path := str(shot.get("sfx", ""))
	if sfx_path != "" and ResourceLoader.exists(sfx_path):
		_sfx.stream = load(sfx_path)
		_sfx.play()

	var key := str(shot.get("text", ""))
	var auto := float(shot.get("auto", 0.0))
	if key != "":
		await _show_text(shot, key)
		if _skipped:
			return
		_accept_input = true
		if auto > 0.0:
			await _wait_advance_or_time(auto)
		else:
			await _advanced
	else:
		_accept_input = true
		await _wait_advance_or_time(auto if auto > 0.0 else DEFAULT_AUTO_NO_TEXT)
	_accept_input = false


func _show_text(shot: Dictionary, key: String) -> void:
	var speaker_key := str(shot.get("speaker", ""))
	_box_on_top = str(shot.get("box", "bottom")) == "top"
	_speaker.text = tr(speaker_key) if speaker_key != "" else ""
	_label.text = tr(key)
	_label.visible_ratio = 0.0
	_typed_chars = 0
	_arrow.visible = false
	_layout()
	await _show_box(0.2)
	if _skipped:
		return
	_typing = true
	_accept_input = true
	var duration := maxf(float(_label.text.length()) / CHARS_PER_SECOND, 0.25)
	_text_tween = create_tween()
	_text_tween.tween_property(_label, "visible_ratio", 1.0, duration)
	_text_tween.finished.connect(_finish_typing)
	await _typing_done
	_arrow.visible = true


## Sonido de "tecleo": un tic cada 2 letras que aparecen (no en los espacios).
func _type_sound() -> void:
	if not _typing or _label == null:
		return
	var total := _label.text.length()
	var shown := int(_label.visible_ratio * total)
	if shown - _typed_chars < 2:
		return
	var ch := _label.text.substr(maxi(shown - 1, 0), 1)
	_typed_chars = shown
	if ch != " " and ch != "\n":
		AudioManager.play_sfx(&"typing", -6.0, 0.1)


func _finish_typing() -> void:
	if not _typing:
		return
	_typing = false
	if _text_tween:
		_text_tween.kill()
	_label.visible_ratio = 1.0
	_typing_done.emit()


func _wait_advance_or_time(seconds: float) -> void:
	var token := _shot_id
	get_tree().create_timer(seconds).timeout.connect(func() -> void:
		if token == _shot_id:
			_advanced.emit())
	await _advanced


func _do_skip() -> void:
	if _skipped:
		return
	_skipped = true
	_accept_input = false
	if _motion_tween:
		_motion_tween.kill()
	_finish_typing()
	_advanced.emit()


# ------------------------------------------------------------------ Imágenes y movimiento

func _load_texture(path: String) -> Texture2D:
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	if path != "":
		push_warning("CutscenePlayer: no se encontró la imagen '%s'." % path)
	return null


func _set_image(rect: TextureRect, tex: Texture2D) -> void:
	rect.texture = tex
	rect.modulate.a = 1.0
	_set_motion(rect, 1.0, Vector2.ZERO)


func _set_motion(rect: TextureRect, zoom: float, pan: Vector2) -> void:
	var mat := rect.material as ShaderMaterial
	mat.set_shader_parameter("zoom", zoom)
	mat.set_shader_parameter("pan", pan)


## Movimiento lento (tipo Ken Burns) de la imagen mientras dura el plano.
func _start_motion(rect: TextureRect, shot: Dictionary, first: bool = false) -> void:
	if _motion_tween:
		_motion_tween.kill()
	var motion := str(shot.get("motion", "none"))
	if motion == "none" or motion == "":
		return
	var time := float(shot.get("motion_time", DEFAULT_MOTION_TIME))
	# Margen de la imagen al hacer zoom: lo máximo que se puede desplazar sin ver el borde (en UV).
	var a := (1.0 - 1.0 / MOTION_ZOOM) * 0.5 * 0.9
	var from_zoom := MOTION_ZOOM
	var to_zoom := MOTION_ZOOM
	var from_pan := Vector2.ZERO
	var to_pan := Vector2.ZERO
	match motion:
		"zoom_in":
			from_zoom = _start_zoom if (first and _start_zoom > 0.0) else 1.0
		"zoom_out":
			to_zoom = 1.0
		"pan_right":
			from_pan = Vector2(-a, 0)
			to_pan = Vector2(a, 0)
		"pan_left":
			from_pan = Vector2(a, 0)
			to_pan = Vector2(-a, 0)
		"pan_down":
			from_pan = Vector2(0, -a)
			to_pan = Vector2(0, a)
		"pan_up":
			from_pan = Vector2(0, a)
			to_pan = Vector2(0, -a)
		_:
			return
	_set_motion(rect, from_zoom, from_pan)
	var mat := rect.material as ShaderMaterial
	_motion_tween = create_tween().set_parallel(true)
	_motion_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion_tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("zoom", v), from_zoom, to_zoom, time)
	_motion_tween.tween_method(func(v: Vector2) -> void: mat.set_shader_parameter("pan", v), from_pan, to_pan, time)


func _fade_black(alpha: float, time: float) -> void:
	if time <= 0.0:
		_black.modulate.a = alpha
		return
	var tw := create_tween()
	tw.tween_property(_black, "modulate:a", alpha, time)
	await tw.finished


# ------------------------------------------------------------------ Caja de diálogo

func _show_box(time: float) -> void:
	if _box_tween:
		_box_tween.kill()
	_box.visible = true
	_box_tween = create_tween()
	_box_tween.tween_property(_box, "modulate:a", 1.0, time)
	await _box_tween.finished


func _hide_box(time: float) -> void:
	if not _box.visible:
		return
	if _box_tween:
		_box_tween.kill()
	_box_tween = create_tween()
	_box_tween.tween_property(_box, "modulate:a", 0.0, time)
	await _box_tween.finished
	_box.visible = false


# ------------------------------------------------------------------ Construcción de la interfaz

func _viewport_size() -> Vector2:
	return get_viewport().get_visible_rect().size


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_bg = ColorRect.new()
	_bg.color = Color.BLACK
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_bg)

	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_stage)
	_cur = _make_image_rect()
	_next = _make_image_rect()
	_next.modulate.a = 0.0
	_stage.add_child(_cur)
	_stage.add_child(_next)

	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)

	_box = NinePatchRect.new()
	_box.texture = BOX_TEXTURE
	for side in ["left", "right", "top", "bottom"]:
		_box.set("patch_margin_" + side, 10)
	_box.visible = false
	_box.modulate.a = 0.0
	_root.add_child(_box)

	var subtitle := TEXT_STYLE == "subtitle"
	var text_color := SUB_TEXT_COLOR if subtitle else TEXT_COLOR
	if subtitle:
		_box.texture = null
		var gradient := Gradient.new()
		gradient.set_color(0, Color(0, 0, 0, 0))
		gradient.set_color(1, Color(0, 0, 0, SHADE_ALPHA))
		var gtex := GradientTexture2D.new()
		gtex.gradient = gradient
		gtex.fill = GradientTexture2D.FILL_LINEAR
		gtex.width = 8
		gtex.height = 128
		_shade = TextureRect.new()
		_shade.texture = gtex
		_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_shade.stretch_mode = TextureRect.STRETCH_SCALE
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(_shade)

	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", FONT_SIZE)
	_speaker.add_theme_color_override("font_color", SUB_SPEAKER_COLOR if subtitle else SPEAKER_COLOR)
	_box.add_child(_speaker)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	_label.add_theme_color_override("font_color", text_color)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if subtitle:
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		for l in [_label, _speaker]:
			l.add_theme_color_override("font_outline_color", SUB_OUTLINE_COLOR)
			l.add_theme_constant_override("outline_size", 5)
	_box.add_child(_label)

	_arrow = Polygon2D.new()
	_arrow.polygon = PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(4, 5)])
	_arrow.color = text_color
	_arrow.visible = false
	_box.add_child(_arrow)
	_arrow_tween = create_tween().set_loops()
	_arrow_tween.tween_property(_arrow, "modulate:a", 0.25, 0.5)
	_arrow_tween.tween_property(_arrow, "modulate:a", 1.0, 0.5)

	_skip_bar = ColorRect.new()
	_skip_bar.color = Color(1, 1, 1, 0.85)
	_skip_bar.size = Vector2(0, 3)
	_skip_bar.visible = false
	_root.add_child(_skip_bar)
	_skip_label = Label.new()
	_skip_label.text = tr("CS_SKIP_HINT")
	_skip_label.add_theme_font_size_override("font_size", 8)
	_skip_label.visible = false
	_root.add_child(_skip_label)

	_sfx = AudioStreamPlayer.new()
	_sfx.bus = "SFX"
	add_child(_sfx)


func _make_image_rect() -> TextureRect:
	var rect := TextureRect.new()
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Filtro suave: son ilustraciones, no pixel art (el proyecto usa "nearest" por defecto).
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var shader := Shader.new()
	shader.code = MOTION_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	return rect


## Ajusta tamaños a la ventana actual (el área visible cambia con la ventana).
func _layout() -> void:
	var vp := _viewport_size()
	for rect in [_cur, _next]:
		rect.size = vp
	var subtitle := TEXT_STYLE == "subtitle"
	var height := SUB_HEIGHT if subtitle else BOX_HEIGHT
	var margin := 12.0 if subtitle else BOX_MARGIN
	var width := minf(vp.x - BOX_MARGIN * 4.0, BOX_MAX_WIDTH)
	_box.size = Vector2(width, height)
	var box_y := margin if _box_on_top else vp.y - height - margin
	_box.position = Vector2(roundf((vp.x - width) * 0.5), roundf(box_y))
	if _shade:
		# El degradado ocupa todo el ancho y se desvanece hacia el centro de la imagen.
		var shade_top := 0.0 if _box_on_top else vp.y - SHADE_HEIGHT
		_shade.position = Vector2(-_box.position.x, shade_top - _box.position.y)
		_shade.size = Vector2(vp.x, SHADE_HEIGHT)
		var gtex := _shade.texture as GradientTexture2D
		gtex.fill_from = Vector2(0, 1) if _box_on_top else Vector2(0, 0)
		gtex.fill_to = Vector2(0, 0) if _box_on_top else Vector2(0, 1)
	_layout_box_text(_speaker.text != "")
	_skip_bar.position = Vector2(vp.x - 80.0, 10.0)
	_skip_label.position = Vector2(vp.x - 80.0, 16.0)


func _layout_box_text(has_speaker: bool) -> void:
	var subtitle := TEXT_STYLE == "subtitle"
	var pad := 6.0 if subtitle else 14.0
	var top := pad - 2.0
	_speaker.position = Vector2(pad, top - 2.0)
	_speaker.size = Vector2(_box.size.x - pad * 2.0, 18)
	var label_top := top + (16.0 if has_speaker else 0.0)
	_label.position = Vector2(pad, label_top)
	_label.size = Vector2(_box.size.x - pad * 2.0, _box.size.y - label_top - pad + 4.0)
	_arrow.position = Vector2(_box.size.x - pad - 10.0, _box.size.y - pad - 4.0)
