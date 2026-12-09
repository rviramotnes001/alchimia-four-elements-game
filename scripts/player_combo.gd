class_name PlayerCombo
extends RefCounted
## Combo de espada de 3 golpes (Pixellab, 12 cuadros cada uno, lienzo 64x64).
## Cada golpe: animación, velocidad, cuadros con daño, multiplicador de daño,
## impulso hacia adelante y hitbox (tamaño y posición) para que el alcance coincida con la espada dibujada.

const DIR := "art/Player/swing%d/swing%d_%02d.png"
const BASE_POS := Vector2(5, -18)
const SWING_POS := Vector2(5, -32)  # lienzo 64x64: pies abajo, cuerpo centrado en el jugador

## "dur" = duración relativa de cada cuadro (más corto = más rápido). Cortos en la preparación, largos en el impacto.
const SWINGS: Array[Dictionary] = [
	{
		"anim": &"swing1", "speed": 44.0, "active": Vector2i(8, 10), "damage": 1, "lunge": 70.0,
		"hit_size": Vector2(44, 34), "hit_x": 20.0, "hit_y": -21.0,
		"dur": [1, 1, 1, 0.5, 0.5, 0.5, 0.5, 1, 1.4, 1.4, 1, 1],
	},
	{
		"anim": &"swing2", "speed": 44.0, "active": Vector2i(4, 5), "damage": 1, "lunge": 80.0,
		"hit_size": Vector2(48, 34), "hit_x": 22.0, "hit_y": -21.0,
		"dur": [0.6, 0.6, 1, 1, 1.5, 1.5, 1, 1, 1, 1, 1, 1],
	},
	{
		"anim": &"swing3", "speed": 38.0, "active": Vector2i(5, 8), "damage": 2, "lunge": 120.0,
		"hit_size": Vector2(54, 48), "hit_x": 26.0, "hit_y": -24.0,
		"dur": [1, 1.2, 1.2, 1.2, 1, 1.4, 1.4, 1.4, 1.2, 1, 1, 1],
	},
]


static func anims() -> Array[StringName]:
	var out: Array[StringName] = []
	for s in SWINGS:
		out.append(s["anim"])
	return out


static func apply(player: Node) -> void:
	var sprite := player.get("sprite") as AnimatedSprite2D
	if sprite == null:
		return
	var sf: SpriteFrames = sprite.sprite_frames.duplicate(true)
	for i in SWINGS.size():
		var sw: Dictionary = SWINGS[i]
		var name: StringName = sw["anim"]
		sf.add_animation(name)
		sf.set_animation_speed(name, sw["speed"])
		sf.set_animation_loop(name, false)
		var durs: Array = sw["dur"]
		for f in durs.size():
			sf.add_frame(name, load("res://" + DIR % [i + 1, i + 1, f]), durs[f])
	# Transición de salida: guarda la espada y termina en la pose idle (6 cuadros).
	sf.add_animation(&"transition")
	sf.set_animation_speed(&"transition", 30.0)
	sf.set_animation_loop(&"transition", false)
	for f in 6:
		sf.add_frame(&"transition", load("res://art/Player/transition/transition_%02d.png" % f))
	sprite.sprite_frames = sf
	var fix := func() -> void:
		if sprite.animation in anims() or sprite.animation == &"transition":
			sprite.position = SWING_POS
		elif sprite.animation != &"swim":
			sprite.position = BASE_POS
	sprite.animation_changed.connect(fix)
	sprite.frame_changed.connect(fix)
