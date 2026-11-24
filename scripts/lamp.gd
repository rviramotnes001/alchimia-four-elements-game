@tool
class_name Lamp
extends Node2D
## Farol: poste de piedra ("post") o farol colgante ("hang"). Luz cálida y suave con un parpadeo muy leve.

@export_enum("post", "hang") var style: String = "post"
@export var energy: float = 0.4


func _ready() -> void:
	var spr := Sprite2D.new()
	spr.texture = load("res://art/Decorations/%s.png" % ("Horn Light" if style == "post" else "Bigger Light"))
	spr.centered = false
	var sz := spr.texture.get_size()
	spr.offset = Vector2(-sz.x * 0.5, -sz.y)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.z_index = -1
	add_child(spr)
	var top := Vector2(0, -sz.y + (10.0 if style == "post" else 30.0))
	# Halo suave (solo ambiente, casi imperceptible de día).
	var halo := Sprite2D.new()
	halo.texture = TreeArt.soft_glow_texture(96)
	halo.material = TreeArt.additive()
	halo.modulate = Color(1.0, 0.74, 0.4, 0.10)
	halo.position = top
	halo.scale = Vector2.ONE * 1.0
	halo.z_index = -1
	add_child(halo)
	var light := PointLight2D.new()
	light.texture = TreeArt.soft_glow_texture(128)
	light.color = Color(1.0, 0.78, 0.5)
	light.texture_scale = 2.4
	light.energy = energy
	light.position = top
	light.range_item_cull_mask = 1
	add_child(light)
	var tw := create_tween().set_loops()
	var d := randf_range(1.2, 2.0)
	tw.tween_property(light, "energy", energy * 0.9, d).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(halo, "modulate:a", 0.07, d).set_trans(Tween.TRANS_SINE)
	tw.tween_property(light, "energy", energy, d).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(halo, "modulate:a", 0.10, d).set_trans(Tween.TRANS_SINE)
