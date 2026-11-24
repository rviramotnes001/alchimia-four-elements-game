@tool
class_name CutsceneTrigger
extends Area2D
## Zona que lanza una cutscene cuando el jugador entra (World.play_cutscene).
## Colócala en una sala (instancia scenes/cutscene_trigger.tscn), pon `cutscene_id` (clave de Cutscenes.LIST)
## y ajusta `size`. Con `once` solo se dispara la primera vez (queda anotado en las flags de la partida).
## El origen es el centro de la zona. En el editor se ve un rectángulo morado.

@export var cutscene_id: StringName = &""
@export var once: bool = true
@export var size: Vector2 = Vector2(32, 96):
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
	body_entered.connect(_on_body_entered)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size * 0.5, size), Color(0.7, 0.3, 1.0, 0.25))
		draw_rect(Rect2(-size * 0.5, size), Color(0.7, 0.3, 1.0, 0.8), false, 1.0)


func _on_body_entered(body: Node) -> void:
	if not body is Player:
		return
	var world := get_tree().get_first_node_in_group("world") as World
	if world:
		world.play_cutscene(cutscene_id, once)
