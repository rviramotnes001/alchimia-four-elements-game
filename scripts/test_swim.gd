class_name TestSwim
extends RefCounted
## PRUEBA TEMPORAL (rama test-swim): agrega la animación "swim" de Pixellab.
## Para quitarla: borrar este archivo y la línea `TestSwim.apply(self)` y el bloque "swim" de player.gd (o volver a main).

const DIR := "res://art/Player/_pixellab/swim/swim_%02d.png"
const FRAMES := 8
const BASE_POS := Vector2(5, -18)
const SWIM_POS := Vector2(-6, -30)  # cuerpo centrado en el jugador y a la altura de la superficie


static func apply(player: Node) -> void:
	var sprite := player.get("sprite") as AnimatedSprite2D
	if sprite == null:
		return
	var sf: SpriteFrames = sprite.sprite_frames.duplicate(true)
	sf.add_animation(&"swim")
	sf.set_animation_speed(&"swim", 10.0)
	sf.set_animation_loop(&"swim", true)
	for i in FRAMES:
		sf.add_frame(&"swim", load(DIR % i))
	sprite.sprite_frames = sf
	var fix := func() -> void:
		sprite.position = SWIM_POS if sprite.animation == &"swim" else BASE_POS
	sprite.animation_changed.connect(fix)
	sprite.frame_changed.connect(fix)
