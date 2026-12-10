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
		"anim": &"swing1", "speed": 34.0, "active": Vector2i(8, 10), "damage": 1, "lunge": 70.0,
		"hit_size": Vector2(44, 34), "hit_x": 20.0, "hit_y": -21.0,
		"dur": [1, 1, 1, 0.5, 0.5, 0.5, 0.5, 1, 3.5, 2.0, 1, 1],
	},
	{
		"anim": &"swing2", "speed": 34.0, "active": Vector2i(4, 5), "damage": 1, "lunge": 80.0,
		"hit_size": Vector2(48, 34), "hit_x": 22.0, "hit_y": -21.0,
		"dur": [0.6, 0.6, 1, 1, 3.5, 2.2, 1, 1, 1, 1, 1, 1],
	},
	{
		"anim": &"swing3", "speed": 30.0, "active": Vector2i(5, 8), "damage": 2, "lunge": 120.0,
		"hit_size": Vector2(54, 48), "hit_x": 26.0, "hit_y": -24.0,
		"dur": [1, 1.2, 1.2, 1.2, 1, 2.2, 3.5, 2.0, 1.6, 1, 1, 1],
	},
]


## Ajuste vertical (px) por cuadro de cada transición: en algunos cuadros los pies de Pixellab quedan 1 px más
## abajo que en el idle, y al enderezarse se veía un saltito justo antes de pasar al idle.
const TRANSITION_Y := {
	&"transition1": [0, 0, 0, 0, 0],
	&"transition2": [-1, -1, 0, 0, 0],
	&"transition3": [-1, -1, 0, 0, 0],
}


static func transition_anim(step: int) -> StringName:
	return StringName("transition%d" % (step + 1))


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
	# Transición de salida de cada golpe: arranca en el último cuadro del golpe y termina en la pose idle.
	# Se salta el cuadro 0 porque repite el último cuadro del golpe.
	for n in range(1, SWINGS.size() + 1):
		var tname := StringName("transition%d" % n)
		sf.add_animation(tname)
		sf.set_animation_speed(tname, 30.0)
		sf.set_animation_loop(tname, false)
		for f in range(1, 6):
			sf.add_frame(tname, load("res://art/Player/transition_after%d/transition_after%d_%02d.png" % [n, n, f]))
	sprite.sprite_frames = sf
	# El proyecto usa interpolación de física: al cambiar la posición del sprite entre animaciones (64x64 contra
	# 48x36) el motor la deslizaba durante un tick y Erek "subía y bajaba" un instante. Se desactiva para el sprite.
	sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# La posición del sprite se corrige justo antes de dibujar cada cuadro, así nunca hay un cuadro
	# con la animación nueva y el desplazamiento viejo (eso se veía como un "tick" o salto).
	var fix := func() -> void:
		if not is_instance_valid(sprite):
			return
		if TRANSITION_Y.has(sprite.animation):
			var ys: Array = TRANSITION_Y[sprite.animation]
			sprite.position = SWING_POS + Vector2(0, ys[mini(sprite.frame, ys.size() - 1)])
		elif sprite.animation in anims() or sprite.animation == &"dash":  # el dash también es lienzo 64x64
			sprite.position = SWING_POS
		elif sprite.animation != &"swim":
			sprite.position = BASE_POS
	sprite.animation_changed.connect(fix)
	sprite.frame_changed.connect(fix)
	RenderingServer.frame_pre_draw.connect(fix)
	sprite.tree_exiting.connect(func() -> void: RenderingServer.frame_pre_draw.disconnect(fix))
