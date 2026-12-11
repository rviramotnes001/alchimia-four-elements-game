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
	add_to_group("water_zone")
	_find_falls.call_deferred()
	_setup_glints.call_deferred()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


## ¿Este punto (global) está dentro del agua? (lo usan los enemigos de tierra para no quedarse atascados)
func contains_point(p: Vector2) -> bool:
	var sh := _shape.shape as RectangleShape2D
	if sh == null:
		return false
	var local := _shape.global_transform.affine_inverse() * p
	return Rect2(-sh.size * 0.5, sh.size).has_point(local)


func _on_body_entered(body: Node) -> void:
	if body.has_method("enter_water"):
		body.enter_water(self)
		_splash(body, true)


func _on_body_exited(body: Node) -> void:
	if body.has_method("exit_water"):
		body.exit_water(self)
		_splash(body, false)


# --- Vida del agua: brillos en la superficie, ondas y salpicaduras. ---
var _ripples: Array = []   # [x local, tiempo]
var _glints: Array = []    # [x local, fase, velocidad]


func _splash(body: Node, entering: bool) -> void:
	if not (body is Node2D):
		return
	var x := to_local((body as Node2D).global_position).x
	_ripples.append([x, 0.0])
	var vy: float = absf(body.velocity.y) if "velocity" in body else 0.0
	if not entering and vy < 60.0:
		return  # salir caminando: solo la onda
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 10 if entering else 6
	p.lifetime = 0.55
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 35.0
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 50.0 + minf(vy, 300.0) * 0.35
	p.gravity = Vector2(0, 420)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(surface_color.r, surface_color.g, surface_color.b, 0.9)
	p.position = Vector2(x, surface_y() - global_position.y)
	p.z_index = 11
	add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _setup_glints() -> void:
	var r := _rect()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 13.0 + global_position.y)
	var n := int(r.size.x / 22.0)
	for i in n:
		_glints.append([r.position.x + rng.randf() * r.size.x, rng.randf() * TAU, rng.randf_range(1.2, 2.4)])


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
	for rp in _ripples:
		rp[1] += delta
	_ripples = _ripples.filter(func(rp): return rp[1] < 0.9)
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
	# Brillos que parpadean sobre la superficie (luz reflejada).
	for g in _glints:
		var k := sin(_t * float(g[2]) + float(g[1]))
		if k > 0.6:
			var gx: float = g[0]
			var gy := r.position.y + 2.0 + _wave(gx) + 1.0
			var a := (k - 0.6) * 2.0
			draw_rect(Rect2(gx, gy, 2.0 if k > 0.85 else 1.0, 1.0), Color(1, 1, 1, 0.7 * a))
	# Ondas: dos rayitas que se abren desde el punto donde entró/salió algo.
	for rp in _ripples:
		var t: float = rp[1]
		var spread := 4.0 + t * 26.0
		var a2 := 1.0 - t / 0.9
		var y0 := r.position.y + 1.0
		for sgn in [-1.0, 1.0]:
			draw_rect(Rect2(float(rp[0]) + sgn * spread - (3.0 if sgn < 0.0 else 0.0), y0, 3.0, 1.0),
				Color(surface_color.r, surface_color.g, surface_color.b, 0.9 * a2))
