class_name LostCoins
extends Area2D
## Bolsa con las monedas que se perdieron al morir. Se queda en el sitio de la muerte hasta que
## el jugador la recoge (no desaparece). Si vuelves a morir, la bolsa nueva reemplaza a la vieja.

signal collected(amount: int)

## Segundos hasta que la bolsa se puede recoger.
const ARM_DELAY := 0.6

var amount: int = 0

var _sprite: Sprite2D
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 14.0
	shape.shape = circle
	shape.position = Vector2(0, -10)
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://art/Collectibles/Gold Coin.png")
	_sprite.scale = Vector2.ONE * Pickup.WORLD_SCALE * 1.3
	_sprite.position = Vector2(0, -10)
	add_child(_sprite)
	var label := Label.new()
	label.text = str(amount)
	label.add_theme_font_size_override("font_size", 8)
	label.position = Vector2(-20, -30)
	label.size = Vector2(40, 10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	body_entered.connect(_on_body_entered)
	# Se activa un instante después de nacer: al reaparecer, el motor aún puede tener al jugador
	# en el sitio de la muerte y la bolsa se recogería sola.
	monitoring = false
	await get_tree().create_timer(ARM_DELAY).timeout
	if is_inside_tree():
		monitoring = true


func _process(delta: float) -> void:
	_t += delta
	_sprite.position.y = roundf(-10.0 + sin(_t * 3.0) * 2.0)
	_sprite.modulate.a = 0.75 + 0.25 * sin(_t * 5.0)


func _on_body_entered(body: Node) -> void:
	if body is Player:
		body.add_coins(amount)
		collected.emit(amount)
		queue_free()
