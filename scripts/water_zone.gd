@tool
class_name WaterZone
extends Area2D
## Zona de agua (lago, río, sala sumergida). Se dimensiona con el CollisionShape2D (rectángulo).
## El jugador nada dentro; sin Respiración acuática se le acaba el aire bajo la superficie.

@export var color: Color = Color(0.24, 0.55, 0.85, 0.35)
@export var surface_color: Color = Color(0.7, 0.95, 1.0, 0.8)

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	z_index = 10
	if Engine.is_editor_hint():
		return
	_find_falls.call_deferred()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body.has_method("enter_water"):
		body.enter_water(self)


func _on_body_exited(body: Node) -> void:
	if body.has_method("exit_water"):
		body.exit_water(self)


func _rect() -> Rect2:
	var shape := _shape.shape as RectangleShape2D if _shape else null
	if shape == null:
		return Rect2()
	return Rect2(_shape.position - shape.size / 2.0, shape.size)


## Y global de la superficie del agua.
func surface_y() -> float:
	return global_position.y + _rect().position.y


var _t := 0.0
var _falls: Array[Vector2] = []  # rangos x globales de cascadas que caen en esta poza


func _find_falls() -> void:
	var room := get_parent().get_parent() if get_parent() else null
	if room == null:
		return
	for n in room.find_children("*", "Node2D", true, false):
		if str(n.get("kind")) == "waterfall":
			var w := float(n.get("_fall_w"))
			_falls.append(Vector2(n.global_position.x - w * 0.5 - 1.0, n.global_position.x + w * 0.5 + 1.0))


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Altura (en px enteros) de la ola en la columna x: la superficie ondula en vez de ser una línea recta.
func _wave(x: float) -> float:
	return roundf(sin(x * 0.30 + _t * 2.2) * 1.0 + sin(x * 0.11 - _t * 1.4) * 1.0)


func _draw() -> void:
	var r := _rect()
	if r.size == Vector2.ZERO:
		return
	var x := 0.0
	while x < r.size.x:
		var w := minf(2.0, r.size.x - x)
		var px := r.position.x + x
		var off := _wave(px)
		var top := r.position.y + 2.0 + off
		draw_rect(Rect2(px, top, w, r.end.y - top), color)
		var gx := global_position.x + px
		var under_fall := false
		for f in _falls:
			if gx >= f.x and gx <= f.y:
				under_fall = true
		if not under_fall:
			draw_rect(Rect2(px, top - 2.0, w, 2.0), surface_color)
		x += 2.0
