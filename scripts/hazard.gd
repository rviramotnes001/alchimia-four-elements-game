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
	var art := "res://art/Puzzle/spikes_small.png"
	if not ResourceLoader.exists(art):
		return
	var vis := get_node_or_null("Visual")
	if vis:
		vis.visible = false
	var spr := Sprite2D.new()
	var t: Texture2D = load(art)
	spr.texture = t
	spr.centered = false
	spr.scale = Vector2(0.72, 0.72)
	spr.position = Vector2(-t.get_width() * 0.36, -t.get_height() * 0.72)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(spr)
