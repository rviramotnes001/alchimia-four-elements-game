class_name SpeechBubble
extends Node
## Globo de diálogo pixelado sobre alguien (Erek, un cofre, una estela...). Sustituye a los avisos de arriba de la
## pantalla para todo lo que "dice" el mundo: "me falta la llave", lore de las estelas, pistas.
## Se dibuja en una capa propia que sigue la cámara (la oscuridad de la sala no lo apaga), letra a letra.
## Uso: SpeechBubble.say(nodo, "texto") — si el nodo ya tenía un globo, se reemplaza el texto.
## Dos modos:
##   say():  reacción corta; se cierra sola, no detiene a nadie.
##   talk(): conversación; no se cierra sola: páginas de hasta PAGE_LINES líneas, una flechita ▼ late cuando se
##           puede seguir y el jugador avanza con E / saltar / atacar (primero completa el texto, luego pasa de
##           página, al final cierra y emite `closed`). Usar World.talk(), que además deja a Erek quieto y sin HUD.

signal closed

const ADVANCE: Array[StringName] = [&"interact", &"jump", &"attack", &"ui_accept"]
const PAGE_LINES := 3

const FONT := preload("res://art/Font/Kenney Mini.ttf")
const FONT_SIZE := 8
const LINE_H := 9.0
const MAX_W := 150.0       # ancho máximo del texto antes de partir la línea
const PAD := Vector2(5, 4)
const CHARS_PER_SEC := 45.0
const FILL := Color8(244, 234, 206)
const INK := Color8(44, 32, 30)
const EDGE := Color8(44, 32, 30)
const SHADE := Color8(214, 198, 160)

var _owner2d: Node2D
var _offset := Vector2.ZERO
var _layer: CanvasLayer
var _node: Node2D
var _lines: PackedStringArray = []
var _text := ""
var _shown := 0.0
var _hold := 2.0
var _from := Vector2.INF   # dónde estaba quien habla al empezar (si se aleja mucho, el globo se va antes)
const LEAVE_DIST := 96.0
var _life := 0.0
var _tween: Tween
var _blocking := false
var _pages: Array = []
var _page := 0
var _held := true   # el botón que abrió la conversación aún está pulsado: no cuenta como "avanzar"


## Muestra `text` sobre `speaker` (offset = dónde queda la punta del globo, relativo al nodo).
## hold < 0: el tiempo se calcula con lo largo del texto.
static func say(speaker: Node2D, text: String, offset := Vector2(0, -40), hold := -1.0) -> SpeechBubble:
	if speaker == null or not speaker.is_inside_tree() or text.strip_edges() == "":
		return null
	var b := speaker.get_node_or_null("SpeechBubble") as SpeechBubble
	if b == null:
		b = SpeechBubble.new()
		b.name = "SpeechBubble"
		b._owner2d = speaker
		speaker.add_child(b)
	b._offset = offset
	if b._blocking:  # una conversación abierta se cierra antes de reusar el globo (si no, quien espera se colgaría)
		b._blocking = false
		b.closed.emit()
	b._set_text(text, hold)
	return b


## Conversación que espera al jugador (ver arriba). Normalmente se usa con World.talk().
static func talk(speaker: Node2D, text: String, offset := Vector2(0, -40)) -> SpeechBubble:
	var b := say(speaker, text, offset, 9999.0)
	if b == null:
		return null
	b._blocking = true
	b._held = true
	b._paginate()
	return b


## Oculta el globo de `speaker` si tiene uno.
static func hush(speaker: Node) -> void:
	var b := speaker.get_node_or_null("SpeechBubble") as SpeechBubble if speaker != null else null
	if b != null:
		b._close()


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 0
	_layer.follow_viewport_enabled = true
	add_child(_layer)
	_node = Node2D.new()
	_node.z_index = 55
	_node.draw.connect(_draw_bubble)
	_layer.add_child(_node)
	_node.modulate.a = 0.0


func _set_text(text: String, hold: float) -> void:
	_text = text
	_lines = _wrap(text)
	_pages = []
	_page = 0
	_shown = 0.0
	# Ritmo de lectura de un jugador (~20 letras/s; el texto ya se lee mientras se escribe): tiempo total en
	# pantalla 0.5 s + 0.045 s por letra (1.5 a 4.5 s); _hold es lo que queda después de escribirse.
	if hold > 0.0:
		_hold = hold
	else:
		var total := clampf(0.5 + text.length() * 0.045, 1.5, 4.5)
		_hold = maxf(total - text.length() / CHARS_PER_SEC, 0.8)
	_from = _owner2d.global_position if _owner2d != null and is_instance_valid(_owner2d) else Vector2.INF
	_life = 0.0
	if _tween:
		_tween.kill()
	if not is_node_ready():
		await ready
	_tween = create_tween()
	_tween.tween_property(_node, "modulate:a", 1.0, 0.1)
	_place()
	_node.queue_redraw()


## Parte el texto en páginas de PAGE_LINES líneas (solo en conversación).
func _paginate() -> void:
	var all := _wrap(_text)
	_pages = []
	for i in range(0, all.size(), PAGE_LINES):
		_pages.append(all.slice(i, i + PAGE_LINES))
	_show_page(0)


func _show_page(i: int) -> void:
	_page = i
	_lines = _pages[i]
	_text = " ".join(_lines)
	_shown = 0.0
	if _node != null:
		_node.queue_redraw()


func _close() -> void:
	if _blocking:
		_blocking = false
		closed.emit()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_node, "modulate:a", 0.0, 0.2)
	_tween.tween_callback(queue_free)
	_text = ""


func _process(delta: float) -> void:
	if _owner2d == null or not is_instance_valid(_owner2d) or _text == "":
		return
	var total := _text.length()
	if _blocking:
		_blocking_input()
		if _text == "":
			return
	if _shown < total:
		_shown = minf(_shown + CHARS_PER_SEC * delta, total)
		_node.queue_redraw()
	elif _blocking:
		_life += delta
		_node.queue_redraw()  # la flechita ▼ late
	else:
		_life += delta
		var left := _from != Vector2.INF and _owner2d.global_position.distance_to(_from) > LEAVE_DIST
		if _life >= _hold or (left and _life >= _hold * 0.4):
			_close()
			return
	_place()


func _blocking_input() -> void:
	var down := false
	for a in ADVANCE:
		if InputMap.has_action(a) and Input.is_action_pressed(a):
			down = true
	if _held:
		_held = down
		return
	if not down:
		return
	_held = true
	if _shown < _text.length():
		_shown = _text.length()  # primero: mostrar todo el texto
		_node.queue_redraw()
	elif _page + 1 < _pages.size():
		_show_page(_page + 1)
		AudioManager.play_sfx(&"ui_move", -10.0)
	else:
		AudioManager.play_sfx(&"ui_select", -12.0)
		_close()


func _place() -> void:
	if _owner2d != null and is_instance_valid(_owner2d):
		_node.global_position = (_owner2d.global_position + _offset).round()


func _wrap(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" ", false):
			var probe := word if line == "" else line + " " + word
			if line != "" and _w(probe) > MAX_W:
				out.append(line)
				line = word
			else:
				line = probe
		out.append(line)
	return out


func _w(s: String) -> float:
	return FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x


func _draw_bubble() -> void:
	if _lines.is_empty():
		return
	var tw := 0.0
	for l in _lines:
		tw = maxf(tw, _w(l))
	var size := Vector2(ceilf(tw) + PAD.x * 2.0, _lines.size() * LINE_H + PAD.y * 2.0 - 1.0)
	if _blocking:
		size += Vector2(4, 3)  # sitio para la flechita ▼
	# La punta queda en (0,0); el cuerpo encima, centrado (se corre si se sale de la pantalla).
	var x := -floorf(size.x * 0.5)
	var view := _node.get_viewport_rect().size
	var cam := _node.get_viewport().get_camera_2d()
	if cam != null:
		var half := view * 0.5 / cam.zoom
		var left := cam.get_screen_center_position().x - half.x + 4.0
		var right := cam.get_screen_center_position().x + half.x - 4.0
		var gx := _node.global_position.x
		x = clampf(x, left - gx, right - gx - size.x)
		x = clampf(x, -size.x + 8.0, -8.0)
	var r := Rect2(Vector2(x, -size.y - 4.0), size)
	# Borde de 1 px con esquinas recortadas (pixel art), relleno crema y sombra interior abajo.
	draw_rect_px(Rect2(r.position + Vector2(1, 0), Vector2(r.size.x - 2, r.size.y)), EDGE)
	draw_rect_px(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x, r.size.y - 2)), EDGE)
	var inner := r.grow(-1)
	draw_rect_px(inner, FILL)
	draw_rect_px(Rect2(inner.position.x, inner.end.y - 1, inner.size.x, 1), SHADE)
	# Colita hacia abajo, hacia quien habla.
	for i in 4:
		var w := 7 - i * 2
		var px := -floorf(w * 0.5)
		draw_rect_px(Rect2(px - 1, -4 + i, w + 2, 1), EDGE)
		if w > 0:
			draw_rect_px(Rect2(px, -4 + i, w, 1), FILL if i > 0 else SHADE)
	# Conversación: flechita ▼ que late abajo a la derecha cuando ya se puede seguir.
	if _blocking and _shown >= _text.length():
		var bob := 1.0 if int(_life * 3.0) % 2 == 0 else 0.0
		var ax := r.end.x - 7.0
		var ay := r.end.y - 7.0 + bob
		draw_rect_px(Rect2(ax, ay, 5, 1), INK)
		draw_rect_px(Rect2(ax + 1, ay + 1, 3, 1), INK)
		draw_rect_px(Rect2(ax + 2, ay + 2, 1, 1), INK)
	# Texto letra a letra.
	var left_chars := int(_shown)
	var y := r.position.y + PAD.y + 6.0
	for l in _lines:
		if left_chars <= 0:
			break
		var part := l.substr(0, left_chars)
		_node.draw_string(FONT, Vector2(r.position.x + PAD.x, y), part, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)
		left_chars -= l.length() + 1
		y += LINE_H


func draw_rect_px(rect: Rect2, c: Color) -> void:
	_node.draw_rect(Rect2(rect.position.round(), rect.size.round()), c)
