class_name DebugAnimLabel
extends RefCounted
## PRUEBA TEMPORAL (rama test-attack2): muestra en pantalla la animación, el cuadro y las posiciones del jugador
## para poder fotografiar el momento exacto en que algo se ve raro. Se borra junto con la rama.

static func apply(player: CharacterBody2D) -> void:
	var sprite := player.get("sprite") as AnimatedSprite2D
	var visual := player.get("visual") as Node2D
	var layer := CanvasLayer.new()
	layer.layer = 100
	var label := Label.new()
	label.position = Vector2(4, 64)
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 3)
	layer.add_child(label)
	player.add_child(layer)
	var upd := func() -> void:
		if not is_instance_valid(sprite) or not is_instance_valid(player):
			return
		label.text = "%s f%d  spr=(%.0f,%.0f) vis=(%.0f,%.0f)\npy=%.1f vy=%.0f floor=%s st=%s" % [
			sprite.animation, sprite.frame, sprite.position.x, sprite.position.y,
			visual.position.x, visual.position.y, player.global_position.y, player.velocity.y,
			player.is_on_floor(), str(player.get("state"))]
	RenderingServer.frame_pre_draw.connect(upd)
	player.tree_exiting.connect(func() -> void: RenderingServer.frame_pre_draw.disconnect(upd))
