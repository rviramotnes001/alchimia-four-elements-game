class_name GolemRock
extends Area2D
## Roca que cae sobre el jugador: primero una sombra roja avisa dónde va a caer y luego baja.
## Se crea con GolemRock.spawn(parent, ground_pos). Origen = punto de impacto en el suelo.

var damage := 2
var warn_time := 0.9
var fall_speed := 320.0
var _t := 0.0
var _falling := false
var _rock: Polygon2D
var _mark: Polygon2D


static func spawn(parent: Node, ground_pos: Vector2, dmg := 2, warn := 0.9) -> GolemRock:
	var r := GolemRock.new()
	r.damage = dmg
	r.warn_time = warn
	parent.add_child(r)
	r.global_position = ground_pos
	return r


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = false
	var cs := CollisionShape2D.new()
	cs.shape = CircleShape2D.new()
	(cs.shape as CircleShape2D).radius = 8.0
	add_child(cs)
	_mark = Polygon2D.new()
	_mark.color = Color(1.0, 0.25, 0.2, 0.5)
	_mark.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(-6, -3), Vector2(6, -3), Vector2(12, 0), Vector2(6, 2), Vector2(-6, 2)])
	add_child(_mark)
	_rock = Polygon2D.new()
	_rock.color = Color(0.5, 0.55, 0.65)
	_rock.polygon = PackedVector2Array([Vector2(-8, -6), Vector2(-3, -14), Vector2(6, -13), Vector2(9, -5), Vector2(4, 2), Vector2(-6, 2)])
	_rock.position = Vector2(0, -230)
	_rock.visible = false
	add_child(_rock)
	z_index = 4
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _falling:
		_mark.modulate.a = 0.5 + 0.5 * sin(_t * 18.0)
		if _t >= warn_time:
			_falling = true
			_rock.visible = true
			monitoring = true
			set_deferred("monitoring", true)
		return
	_rock.position.y += fall_speed * delta
	if _rock.position.y >= 0.0:
		queue_free()
	else:
		position = position  # el área sigue al visual
		for b in get_overlapping_bodies():
			if absf(b.global_position.y - (global_position.y + _rock.position.y)) < 24.0:
				_on_body(b)
				return


func _on_body(body: Node) -> void:
	if _falling and body.has_method("take_hit"):
		body.take_hit(global_position.x, damage)
		queue_free()
