@tool
class_name PromptBubble
extends Node
## Aviso de interacción sobre un objeto: solo la tecla/botón de interactuar + texto de la acción. Símbolo "?" = falta algo (se atenúa).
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
	# Solo la tecla/botón de interactuar (según el dispositivo activo) y el texto de la acción.
	# symbol "?" = falta algo: se dibuja atenuado.
	var cream := Color(0.97, 0.9, 0.66)
	var dim := symbol == "?"
	var tint := Color(1, 1, 1, 0.55) if dim else Color.WHITE
	var font := ThemeDB.fallback_font
	var tex := InputGlyphs.action_glyph(&"interact")
	var gw := 0.0
	if tex != null:
		gw = tex.get_size().x
	elif InputMap.has_action(&"interact"):
		gw = InputGlyphs.action_text(&"interact").length() * 6.0 + 4.0
	var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x if label != "" else 0.0
	var total := gw + (4.0 + tw if label != "" else 0.0)
	var x := -total * 0.5
	var mid := -8.0
	if tex != null:
		_node.draw_texture(tex, Vector2(x, mid - tex.get_size().y * 0.5), tint)
	elif InputMap.has_action(&"interact"):
		var txt := InputGlyphs.action_text(&"interact")
		_node.draw_string(font, Vector2(x + 1, mid + 5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.6))
		_node.draw_string(font, Vector2(x, mid + 4), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, cream * tint)
	if label != "":
		var lx := x + gw + 4.0
		_node.draw_string(font, Vector2(lx + 1, mid + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.75))
		_node.draw_string(font, Vector2(lx, mid + 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, cream * tint)
