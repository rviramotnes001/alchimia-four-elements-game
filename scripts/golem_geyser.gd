class_name GolemGeyser
extends Area2D
## Chorro de agua del Gólem: una marca en el suelo avisa y, pasado `warn_time`, brota un chorro vertical.
## Solo daña mientras la columna está arriba (cuadros 2 a 5). Origen = punto del suelo.

var damage := 2
var warn_time := 0.9
var _t := 0.0
var _erupting := false
var _hit := false
var _warn: AnimatedSprite2D
var _col: AnimatedSprite2D


static func spawn(parent: Node, ground_pos: Vector2, warn := 0.9, dmg := 2) -> GolemGeyser:
	var g := GolemGeyser.new()
	g.warn_time = warn
	g.damage = dmg
	parent.add_child(g)
	g.global_position = ground_pos
	return g


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	(cs.shape as RectangleShape2D).size = Vector2(18, 62)
	cs.position = Vector2(0, -33)
	add_child(cs)
	_warn = GolemFx.sprite("geyser_warning", 4, 8.0, true, Vector2(16, 11))
	add_child(_warn)
	z_index = 4


func _physics_process(delta: float) -> void:
	if not _erupting:
		_t += delta
		if _t >= warn_time:
			_erupting = true
			_warn.queue_free()
			_col = GolemFx.sprite("geyser", 8, 12.0, false, Vector2(16, 91))
			add_child(_col)
			_col.animation_finished.connect(queue_free)
			AudioManager.play_sfx(&"golem_shockwave", -10.0, 0.1)
		return
	if _hit or _col == null:
		return
	if _col.frame >= 2 and _col.frame <= 5:
		for b in get_overlapping_bodies():
			if b.has_method("take_hit"):
				_hit = true
				b.take_hit(global_position.x, damage)
				break
