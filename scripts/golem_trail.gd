class_name GolemTrail
extends Area2D
## Charco que deja el Gólem al embestir. Daña si lo pisas mientras está fresco (primeros cuadros) y se evapora.

var damage := 1
var _hit := false
var _spr: AnimatedSprite2D


static func spawn(parent: Node, ground_pos: Vector2, dmg := 1) -> GolemTrail:
	var t := GolemTrail.new()
	t.damage = dmg
	parent.add_child(t)
	t.global_position = ground_pos
	return t


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	(cs.shape as RectangleShape2D).size = Vector2(26, 8)
	cs.position = Vector2(0, -4)
	add_child(cs)
	_spr = GolemFx.sprite("water_trail", 6, 4.5, false, Vector2(16, 12))
	add_child(_spr)
	_spr.animation_finished.connect(queue_free)
	z_index = 3


func _physics_process(_delta: float) -> void:
	if _hit or _spr.frame > 3:
		return
	for b in get_overlapping_bodies():
		if b.has_method("take_hit"):
			_hit = true
			b.take_hit(global_position.x, damage)
			break
