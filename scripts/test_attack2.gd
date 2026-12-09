class_name TestAttack2
extends RefCounted
## PRUEBA TEMPORAL (rama test-attack2): agrega la animación "attack2" (segundo golpe del combo) de Pixellab.
## Para quitarla: volver a main y borrar la rama.

const DIR := "res://art/Player/_pixellab/attack2/attack2_%02d.png"
const FRAMES := 8
const BASE_POS := Vector2(5, -18)
const ATTACK_POS := Vector2(6, -32)


static func apply(player: Node) -> void:
	var sprite := player.get("sprite") as AnimatedSprite2D
	if sprite == null:
		return
	var sf: SpriteFrames = sprite.sprite_frames.duplicate(true)
	sf.add_animation(&"attack2")
	sf.set_animation_speed(&"attack2", 16.0)
	sf.set_animation_loop(&"attack2", false)
	for i in FRAMES:
		sf.add_frame(&"attack2", load(DIR % i))
	sprite.sprite_frames = sf
	var fix := func() -> void:
		if sprite.animation == &"attack2":
			sprite.position = ATTACK_POS
		elif sprite.animation != &"swim":
			sprite.position = BASE_POS
	sprite.animation_changed.connect(fix)
	sprite.frame_changed.connect(fix)
