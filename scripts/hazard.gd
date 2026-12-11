class_name Hazard
extends Area2D
## Peligro fijo (pinchos, etc.). Daña al jugador mientras lo toque.
## El jugador tiene invulnerabilidad tras cada golpe, así que no recibe daño en cadena.

## Daño en MEDIOS corazones: 1 = medio corazón (fácil), 2 = un corazón (difícil).
@export var damage: int = 1


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body.has_method("take_hit"):
			body.take_hit(global_position.x, damage)


func _ready() -> void:
	# Picos chicos (32x13, sin brillo: lo que brilla en el juego se usa). El arte grande anterior sigue en spikes.png.
	var art := "res://art/Puzzle/spikes_small.png"
	if not ResourceLoader.exists(art):
		art = "res://art/Puzzle/spikes.png"
	if not ResourceLoader.exists(art):
		return
	var vis := get_node_or_null("Visual")
	if vis:
		vis.visible = false
	var spr := Sprite2D.new()
	var t: Texture2D = load(art)
	spr.texture = t
	spr.centered = false
	spr.position = Vector2(-t.get_width() / 2.0, -t.get_height())  # base abajo al centro, tamaño original
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(spr)
	# Zona de daño a la medida del dibujo nuevo (antes 32x18).
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs and art.ends_with("spikes_small.png"):
		var r := RectangleShape2D.new()
		r.size = Vector2(28, 8)
		cs.shape = r
		cs.position = Vector2(0, -6)
