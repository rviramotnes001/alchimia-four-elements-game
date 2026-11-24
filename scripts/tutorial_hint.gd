@tool
class_name TutorialHint
extends Area2D
## Zona de aviso del tutorial: mientras el jugador está dentro, muestra un texto arriba de la pantalla.
## `text_key` es una clave de texts.csv; puede llevar tokens {accion} (ej. {jump}) que se cambian por
## la tecla/botón real. Colócala en una sala (nodo Area2D con este script); el origen es el centro.

@export var text_key: String = ""
@export var size: Vector2 = Vector2(96, 96):
	set(value):
		size = value
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size * 0.5, size), Color(1.0, 0.8, 0.2, 0.2))
		draw_rect(Rect2(-size * 0.5, size), Color(1.0, 0.8, 0.2, 0.8), false, 1.0)


func _on_enter(body: Node) -> void:
	if body is Player:
		var world := get_tree().get_first_node_in_group("world") as World
		if world:
			world.show_hint(self, text_key)


func _on_exit(body: Node) -> void:
	if body is Player:
		var world := get_tree().get_first_node_in_group("world") as World
		if world:
			world.hide_hint(self)
