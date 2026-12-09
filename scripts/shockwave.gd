class_name Shockwave
extends Area2D
## Onda de choque del Gólem: corre pegada al suelo en una dirección y daña al jugador (se salta).
## Se rompe contra el mundo. Se crea con Shockwave.spawn(...). Origen = nivel del suelo.

var direction := 1
var speed := 130.0
var damage := 2
var lifetime := 2.2
var _t := 0.0
const ART := "res://art/Enemies/Forest/Water Boss/packed/"
const WAVE_ART := "res://art/Enemies/Forest/Water Golem/fx/tide_wave/tide_wave_00.png"


static func spawn(parent: Node, pos: Vector2, dir: int, dmg := 2, spd := 130.0) -> Shockwave:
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
	(cs.shape as RectangleShape2D).size = Vector2(34, 22)
	cs.position = Vector2(0, -11)
	add_child(cs)
	if ResourceLoader.exists(WAVE_ART):
		# Versión chica de la marea (mismo dibujo a la mitad): se lee como una ola que rueda, no como un charco plano.
		var wspr := GolemFx.sprite("tide_wave", 6, 10.0, true, Vector2(48, 80))
		wspr.scale = Vector2(0.5, 0.5)
		wspr.flip_h = direction < 0  # el dibujo viaja hacia la derecha
		add_child(wspr)
	elif ResourceLoader.exists(ART + "shockwave-00.png"):
		var sf := SpriteFrames.new()
		sf.add_animation("go")
		sf.set_animation_speed("go", 12.0)
		sf.set_animation_loop("go", true)
		for i in 4:
			sf.add_frame("go", load(ART + "shockwave-%02d.png" % i))
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = sf
		spr.centered = false
		var t0: Texture2D = sf.get_frame_texture("go", 0)
		spr.offset = Vector2(-t0.get_width() / 2.0, -t0.get_height())
		spr.flip_h = direction < 0  # el dibujo rompe hacia la derecha
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(spr)
		spr.play("go")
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
