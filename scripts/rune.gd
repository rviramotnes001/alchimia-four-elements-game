class_name Rune
extends Node2D
## Runa golpeable (espada o flecha) para puzzles de secuencia. Avisa a su SequenceLock.

@export var lock: NodePath
@export var rune_color: Color = Color(1, 0.4, 0.3)

var lit := false
var _gem: Polygon2D


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	var stem := Polygon2D.new()
	stem.color = Color(0.3, 0.3, 0.36)
	stem.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(-3, -12), Vector2(3, -12), Vector2(3, 0)])
	add_child(stem)
	_gem = Polygon2D.new()
	_gem.polygon = PackedVector2Array([Vector2(0, -26), Vector2(7, -19), Vector2(0, -12), Vector2(-7, -19)])
	add_child(_gem)
	var hb := Area2D.new()
	hb.collision_layer = 16
	hb.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 34)
	cs.shape = rect
	cs.position = Vector2(0, -17)
	hb.add_child(cs)
	add_child(hb)
	set_lit(false)


func set_lit(value: bool) -> void:
	lit = value
	_gem.color = rune_color if value else rune_color.darkened(0.65)


func flash_wrong() -> void:
	_gem.color = Color(1, 1, 1)
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_callback(func(): set_lit(false))


func on_plain_hit(_source: Node) -> void:
	var l := get_node_or_null(lock)
	if l and l.has_method("rune_hit"):
		l.rune_hit(self)
