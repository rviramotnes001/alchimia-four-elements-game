@tool
class_name PromptBubble
extends Node
## Aviso de interacción sobre un objeto: solo la tecla/botón de interactuar + texto de la acción. Símbolo "?" = falta algo (se atenúa).
## Se dibuja en una capa propia que sigue la cámara, así la oscuridad de la sala (CanvasModulate) no lo apaga.
## Uso: var b := PromptBubble.attach(self, Vector2(0, -46)); b.show_bubble(true, "!")

const FONT := preload("res://art/Font/Kenney Mini.ttf")
## Botones del mando en texto corto (la tecla se dibuja pequeña; los íconos del atlas eran muy grandes).
const PAD_SHAPES := ["Triangle", "Square", "Circle", "Cross"]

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
	# Erek sin control (diálogo, cámara mostrando una puerta, levantando un objeto): sin avisos.
	var p := get_tree().get_first_node_in_group("player")
	_node.visible = not (p != null and p.has_method("is_frozen") and p.is_frozen())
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
	# Tecla pequeña y plana (11 px, sin brillo) con la letra/botón de interactuar según el dispositivo.
	# Antes se dibujaba la tecla del atlas (26x27 px, casi la altura de Erek) con una etiqueta: se veía enorme.
	# symbol "?" = falta algo: se dibuja atenuada (el porqué lo dice Erek en un globo al intentarlo).
	var dim := symbol == "?"
	var a := 0.5 if dim else 1.0
	var font: Font = FONT
	var txt := InputGlyphs.action_text(&"interact") if InputMap.has_action(&"interact") else "E"
	var pad := InputGlyphs.using_gamepad
	var shape := txt if pad and txt in PAD_SHAPES else ""
	var tw := 5.0 if shape != "" else font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	var w := maxf(11.0, ceilf(tw) + 5.0)
	var r := Rect2(-floorf(w * 0.5), -12, w, 11)
	var edge := Color(0.13, 0.09, 0.08, 0.9 * a)
	var face := Color(0.27, 0.21, 0.19, a)
	var low := Color(0.18, 0.13, 0.12, a)
	var ink := Color(0.97, 0.9, 0.66, a)
	if pad:
		# Botón redondo (8 lados en píxeles).
		_node.draw_rect(Rect2(r.position + Vector2(2, 0), Vector2(r.size.x - 4, r.size.y)), edge)
		_node.draw_rect(Rect2(r.position + Vector2(0, 2), Vector2(r.size.x, r.size.y - 4)), edge)
		_node.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, r.size.y - 2)), edge)
		_node.draw_rect(Rect2(r.position + Vector2(2, 1), Vector2(r.size.x - 4, r.size.y - 2)), face)
		_node.draw_rect(Rect2(r.position + Vector2(1, 2), Vector2(r.size.x - 2, r.size.y - 4)), face)
	else:
		_node.draw_rect(Rect2(r.position + Vector2(1, 0), Vector2(r.size.x - 2, r.size.y)), edge)
		_node.draw_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x, r.size.y - 2)), edge)
		_node.draw_rect(r.grow(-1), face)
		_node.draw_rect(Rect2(r.position.x + 1, r.end.y - 3, r.size.x - 2, 2), low)  # borde inferior de la tecla
	if shape != "":
		_draw_pad_shape(shape, r.position + Vector2(floorf(w * 0.5) - 2.0, 3.0), ink)
		return
	_node.draw_string(font, Vector2(r.position.x + floorf((w - tw) * 0.5), r.position.y + 8), txt,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 8, ink)


## Símbolos de PlayStation en 5x5 píxeles (esquina superior izquierda en `o`).
func _draw_pad_shape(shape: String, o: Vector2, c: Color) -> void:
	var px := []
	match shape:
		"Triangle":
			px = [Vector2(2, 0), Vector2(1, 1), Vector2(3, 1), Vector2(1, 2), Vector2(3, 2), Vector2(0, 3), Vector2(4, 3),
				Vector2(0, 4), Vector2(1, 4), Vector2(2, 4), Vector2(3, 4), Vector2(4, 4)]
		"Square":
			for i in 5:
				px.append_array([Vector2(i, 0), Vector2(i, 4), Vector2(0, i), Vector2(4, i)])
		"Circle":
			px = [Vector2(1, 0), Vector2(2, 0), Vector2(3, 0), Vector2(0, 1), Vector2(4, 1), Vector2(0, 2), Vector2(4, 2),
				Vector2(0, 3), Vector2(4, 3), Vector2(1, 4), Vector2(2, 4), Vector2(3, 4)]
		"Cross":
			for i in 5:
				px.append_array([Vector2(i, i), Vector2(4 - i, i)])
	for p in px:
		_node.draw_rect(Rect2(o + p, Vector2.ONE), c)
