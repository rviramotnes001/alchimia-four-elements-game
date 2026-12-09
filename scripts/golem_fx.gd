class_name GolemFx
extends RefCounted
## Utilidades de arte para los ataques del Gólem de Agua (carpeta Water Golem/fx).

const BASE := "res://art/Enemies/Forest/Water Golem/fx/"


static func frames(fx: String, n: int, fps: float, loop: bool) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.add_animation("a")
	sf.set_animation_speed("a", fps)
	sf.set_animation_loop("a", loop)
	for i in n:
		sf.add_frame("a", load("%s%s/%s_%02d.png" % [BASE, fx, fx, i]))
	return sf


## Sprite con el punto `anchor` (px del lienzo) en el origen del nodo. Ya empezó a reproducirse.
static func sprite(fx: String, n: int, fps: float, loop: bool, anchor: Vector2) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames(fx, n, fps, loop)
	s.centered = false
	s.offset = -anchor
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.play("a")
	return s


## Efecto de un solo uso (salpicadura) que se borra al terminar.
static func splash(parent: Node, pos: Vector2, kind: String = "splash", dir: int = 1) -> void:
	var s: AnimatedSprite2D
	if kind == "slam_splash":
		s = sprite("slam_splash", 6, 14.0, false, Vector2(32, 29))
	else:
		s = sprite("splash", 5, 14.0, false, Vector2(12, 22))
	s.flip_h = dir < 0
	s.z_index = 5
	parent.add_child(s)
	s.global_position = pos
	s.animation_finished.connect(s.queue_free)
