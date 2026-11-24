@tool
class_name PromptBubble
extends Node
## Globo de interacción sobre un objeto: "!" = puedes interactuar, "?" = falta algo (llave, esencias...).
## Se dibuja en una capa propia que sigue la cámara, así la oscuridad de la sala (CanvasModulate) no lo apaga.
## Uso: var b := PromptBubble.attach(self, Vector2(0, -46)); b.show_bubble(true, "!")

var symbol := "!"
var label := ""
var _layer: CanvasLayer
var _node: Node2D
var _owner2d: Node2D
var _offset := Vector2.ZERO
var _shown := false
var _t := 0.0
var _tween: Tween


static func attach(owner_node: Node2D, offset: Vector2) -> PromptBubble:
	var b := PromptBubble.new()
	b._owner2d = owner_node
	b._offset = offset
	owner_node.add_child(b)
	return b


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 0
	_layer.follow_viewport_enabled = true
	add_child(_layer)
	_node = Node2D.new()
	_node.z_index = 50
	_node.scale = Vector2.ZERO
	_node.draw.connect(_draw_bubble)
	_layer.add_child(_node)


func _process(delta: float) -> void:
	_t += delta
	if _owner2d == null or _node == null:
		return
	_node.global_position = _owner2d.global_position + _offset + Vector2(0, roundf(sin(_t * 3.0)))
	if _node.scale.x > 0.0:
		_node.queue_redraw()


func show_bubble(value: bool, sym := "!", text := "") -> void:
	if sym != symbol or text != label:
		symbol = sym
		label = text
		if _node:
			_node.queue_redraw()
	if value == _shown:
		return
	_shown = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if value:
		_tween.tween_property(_node, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(_node, "scale", Vector2.ZERO, 0.1)


func _draw_bubble() -> void:
	var o := Vector2(-7, -16)
	var border := Color(0.42, 0.3, 0.18)
	var cream := Color(0.97, 0.9, 0.66)
	var shade := Color(0.86, 0.76, 0.5)
	var ink := Color(0.33, 0.22, 0.12)
	# Sombra suave y marco redondeado (esquinas recortadas).
	_node.draw_rect(Rect2(o + Vector2(1, 1), Vector2(12, 14)), Color(0, 0, 0, 0.25))
	_node.draw_rect(Rect2(o + Vector2(1, 0), Vector2(12, 14)), border)
	_node.draw_rect(Rect2(o + Vector2(0, 1), Vector2(14, 12)), border)
	_node.draw_rect(Rect2(o + Vector2(2, 1), Vector2(10, 12)), cream)
	_node.draw_rect(Rect2(o + Vector2(1, 2), Vector2(12, 10)), cream)
	_node.draw_rect(Rect2(o + Vector2(2, 11), Vector2(10, 2)), shade)
	# Colita
	_node.draw_rect(Rect2(o + Vector2(5, 14), Vector2(4, 1)), border)
	_node.draw_rect(Rect2(o + Vector2(6, 15), Vector2(2, 1)), border)
	if symbol == "!":
		_node.draw_rect(Rect2(o + Vector2(6, 3), Vector2(2, 5)), ink)
		_node.draw_rect(Rect2(o + Vector2(6, 9), Vector2(2, 2)), ink)
	else:
		for r in [Rect2(5, 3, 4, 1), Rect2(4, 4, 2, 1), Rect2(8, 4, 2, 1), Rect2(8, 5, 2, 1),
				Rect2(7, 6, 2, 1), Rect2(6, 7, 2, 2), Rect2(6, 10, 2, 1)]:
			_node.draw_rect(Rect2(o + r.position, r.size), ink)
	# Botón/tecla de interactuar a la derecha del globo "!" (según el dispositivo activo: teclado o mando).
	if symbol == "!":
		var tex := InputGlyphs.action_glyph(&"interact")
		var mid := o.y + 7.0
		if tex != null:
			var sz := tex.get_size()
			_node.draw_texture(tex, Vector2(o.x + 18, mid - sz.y * 0.5))
		elif InputMap.has_action(&"interact"):
			var font := ThemeDB.fallback_font
			var txt := InputGlyphs.action_text(&"interact")
			_node.draw_string(font, Vector2(o.x + 19, mid + 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.6))
			_node.draw_string(font, Vector2(o.x + 18, mid + 4), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, cream)
	# Texto de la acción ("Abrir", "Depositar"...) junto al globo.
	if label != "":
		var font2 := ThemeDB.fallback_font
		var gx := o.x + 18.0
		if symbol == "!":
			var t2 := InputGlyphs.action_glyph(&"interact")
			gx += (t2.get_size().x + 3.0) if t2 != null else (InputGlyphs.action_text(&"interact").length() * 6.0 + 4.0)
		else:
			gx = o.x + 18.0
		_node.draw_string(font2, Vector2(gx + 1, o.y + 12), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.7))
		_node.draw_string(font2, Vector2(gx, o.y + 11), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.97, 0.9, 0.66))
