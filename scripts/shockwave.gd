class_name Shockwave
extends Area2D
## Onda de choque del Gólem: corre pegada al suelo en una dirección y daña al jugador (se salta).
## Se rompe contra el mundo. Se crea con Shockwave.spawn(...). Origen = nivel del suelo.

var direction := 1
var speed := 130.0
var damage := 2
var lifetime := 2.2
var _t := 0.0
const WAVE_ART := "res://art/Enemies/Forest/Water Golem/fx/wave_low/wave_low_00.png"


static func spawn(parent: Node, pos: Vector2, dir: int, dmg := 2, spd := 130.0) -> Shockwave:
	var cam := PixelCamera.current(parent)
	if cam:
		cam.shake(4.0, 0.25)  # el golpe al suelo del Gólem se siente
	var s := Shockwave.new()
	s.direction = dir
	s.damage = dmg
	s.speed = spd
	parent.add_child(s)
	s.global_position = pos
	return s


func _ready() -> void:
	collision_layer = 0
	collision_mask = 3
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	(cs.shape as RectangleShape2D).size = Vector2(36, 16)
	cs.position = Vector2(0, -8)
	add_child(cs)
	if ResourceLoader.exists(WAVE_ART):
		var wspr := GolemFx.sprite("wave_low", 4, 10.0, true, Vector2(24, 17))
		wspr.flip_h = direction < 0  # el dibujo viaja hacia la derecha
		add_child(wspr)
	else:
		var dust := Polygon2D.new()
		dust.color = Color(0.55, 0.85, 1.0, 0.85)
		dust.polygon = PackedVector2Array([Vector2(-8 * direction, 0), Vector2(0, -12), Vector2(8 * direction, 0)])
		add_child(dust)
	z_index = 4
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	_t += delta
	if _t >= lifetime:
		queue_free()


func _on_body(body: Node) -> void:
	if body.has_method("take_hit"):
		body.take_hit(global_position.x - direction * 6.0, damage)
	queue_free()
