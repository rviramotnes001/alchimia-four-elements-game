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
var _wave: Node2D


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
	(cs.shape as RectangleShape2D).size = Vector2(64, 32)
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
			_wave = _make_provisional_wave()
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


## Ola PROVISIONAL dibujada con polígonos (hasta tener el sprite definitivo de Pixellab).
func _make_provisional_wave() -> Node2D:
	var root := Node2D.new()
	var body := Polygon2D.new()
	body.color = Color(0.2, 0.62, 0.8, 0.92)
	body.polygon = PackedVector2Array([
		Vector2(-40, 0), Vector2(-40, -18), Vector2(-28, -24), Vector2(-12, -30), Vector2(4, -38),
		Vector2(20, -40), Vector2(32, -34), Vector2(38, -22), Vector2(40, 0)])
	root.add_child(body)
	var foam := Polygon2D.new()
	foam.color = Color(0.9, 0.98, 1.0, 0.95)
	foam.polygon = PackedVector2Array([
		Vector2(4, -38), Vector2(20, -40), Vector2(32, -34), Vector2(38, -22), Vector2(30, -26),
		Vector2(18, -32), Vector2(6, -30)])
	root.add_child(foam)
	root.scale.x = float(direction)  # el dibujo apunta a la derecha
	return root
