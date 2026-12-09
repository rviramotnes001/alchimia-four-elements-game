class_name GolemDroplet
extends Area2D
## Gota que lanza el Gólem (ataque "spit"): vuela en arco, daña al jugador y salpica al chocar.

var velocity := Vector2.ZERO
var drop_gravity := 170.0
var damage := 1
var _life := 2.6


static func spawn(parent: Node, pos: Vector2, vel: Vector2, dmg := 1) -> GolemDroplet:
	var d := GolemDroplet.new()
	d.velocity = vel
	d.damage = dmg
	parent.add_child(d)
	d.global_position = pos
	return d


func _ready() -> void:
	collision_layer = 0
	collision_mask = 3  # mundo (1) + jugador (2)
	var cs := CollisionShape2D.new()
	cs.shape = CircleShape2D.new()
	(cs.shape as CircleShape2D).radius = 4.0
	add_child(cs)
	add_child(GolemFx.sprite("droplet", 4, 12.0, true, Vector2(8, 8)))
	z_index = 4
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	velocity.y += drop_gravity * delta
	position += velocity * delta
	_life -= delta
	if _life <= 0.0:
		queue_free()


func _on_body(body: Node) -> void:
	if body.has_method("take_hit"):
		body.take_hit(global_position.x - signf(velocity.x) * 6.0, damage)
	GolemFx.splash(get_parent(), global_position)
	queue_free()
