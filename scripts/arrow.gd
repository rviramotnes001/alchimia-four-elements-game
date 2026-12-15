class_name Arrow
extends Area2D
## Flecha del arco: vuela recta, daña al primer enemigo y desaparece al tocar el mundo.
## Si es elemental (element != NONE) también activa lo que reacciona a ese elemento.

@export var speed: float = 260.0
@export var damage: int = 1
@export var lifetime: float = 1.4

const TEXTURE_DIR := "res://art/Player/Weapons/arrows/"
## Dibujo por elemento (el orden coincide con Elements.Type: agua, tierra, fuego, aire).
const ELEMENT_TEXTURES := ["water", "earth", "fire", "air"]
## Los dibujos miden 96 px de ancho; en el juego ~21 px.
const SPRITE_SCALE := 0.22

var direction: int = 1
var element: int = Elements.NONE


func _ready() -> void:
	$Sprite.flip_h = direction < 0
	var tex_name := "normal"
	if element != Elements.NONE:
		tex_name = ELEMENT_TEXTURES[clampi(element, 0, ELEMENT_TEXTURES.size() - 1)]
	$Sprite.texture = load(TEXTURE_DIR + tex_name + ".png")
	$Sprite.scale = Vector2.ONE * SPRITE_SCALE
	$Sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)
	# Evita que la interpolación de física dibuje el primer cuadro con la escala/posición anteriores.
	reset_physics_interpolation()
	$Sprite.reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	position.x += speed * direction * delta


func _on_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if target == null or Usable.is_hit_blocked(target):
		return  # las piezas de puzzle (palancas, válvulas, runas...) se usan con E; la flecha pasa de largo
	var hit := false
	var passes_through := false
	if target.has_method("take_damage"):
		target.take_damage(damage, global_position.x - direction * 10.0)
		hit = true
	if element != Elements.NONE and target.has_method("on_element_hit"):
		target.on_element_hit(element, self)
		hit = true
		passes_through = not target.has_method("take_damage")
	if element == Elements.NONE and target.has_method("on_plain_hit"):
		target.on_plain_hit(self)
		hit = true
		passes_through = not target.has_method("take_damage")
	if element == Elements.Type.WATER and target.has_method("push"):
		target.push(direction, 90.0)
	# Los objetos del escenario (árbol con fruta, runas...) reaccionan pero no frenan la flecha: si hay un enemigo
	# detrás, también lo alcanza. Solo se consume al dañar algo.
	if hit and not passes_through:
		queue_free()


func _on_body_entered(_body: Node) -> void:
	queue_free()
