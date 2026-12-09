class_name GolemTide
extends Area2D
## Marea del Gólem (fase 3): una flecha parpadea en el borde por donde entra y, después, una ola grande cruza
## la pantalla. Solo la parte baja daña, así que se puede saltar. Origen = suelo; `dir` = hacia dónde viaja.

var direction := 1
var speed := 165.0
var damage := 2
var warn_time := 1.2
var distance := 760.0
var _t := 0.0
var _go := false
var _hit := false
var _arrow: AnimatedSprite2D
var _wave: AnimatedSprite2D


## `start` = donde nace la ola (fuera de pantalla); la flecha de aviso se dibuja `arrow_dx` px por delante de ella.
static func spawn(parent: Node, start: Vector2, dir: int, arrow_dx := 40.0) -> GolemTide:
	var w := GolemTide.new()
	w.direction = dir
	parent.add_child(w)
	w.global_position = start
	w._arrow.position = Vector2(dir * arrow_dx, -22)
	return w


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = false
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	(cs.shape as RectangleShape2D).size = Vector2(52, 32)
	cs.position = Vector2(0, -16)
	add_child(cs)
	_arrow = GolemFx.sprite("tide_warning", 4, 8.0, true, Vector2(8, 8))
	_arrow.flip_h = direction < 0
	_arrow.z_index = 20
	add_child(_arrow)
	z_index = 4


func _physics_process(delta: float) -> void:
	_t += delta
	if not _go:
		if _t >= warn_time:
			_go = true
			_arrow.queue_free()
			_wave = GolemFx.sprite("tide_wave", 6, 10.0, true, Vector2(48, 64))
			_wave.flip_h = direction < 0  # el dibujo rompe hacia la derecha
			add_child(_wave)
			monitoring = true
			AudioManager.play_sfx(&"golem_shockwave", -4.0)
			_t = 0.0
		return
	position.x += direction * speed * delta
	if not _hit:
		for b in get_overlapping_bodies():
			if b.has_method("take_hit"):
				_hit = true
				b.take_hit(global_position.x - direction * 20.0, damage)
				break
	if _t * speed >= distance:
		queue_free()

