class_name PlayerCombo
extends RefCounted
## Combo de espada de 3 golpes (Pixellab, 12 cuadros cada uno, lienzo 64x64).
## Cada golpe: animación, velocidad, cuadros con daño, multiplicador de daño,
## impulso hacia adelante y hitbox (tamaño y posición) para que el alcance coincida con la espada dibujada.

const DIR := "art/Player/swing%d/swing%d_%02d.png"
const BASE_POS := Vector2(5, -18)

## Erek nuevo (Pixellab HD, ver docs/PIXELLAB_EREK.md): lienzos de 64 (cuerpo) y 128 (espada) que se dibujan a
## escala 0.5 exacta. Cada animación HD que exista en art/Player/hd/ sustituye a la vieja; las que aún no
## existen siguen con el dibujo viejo. HD = false vuelve todo al Erek viejo.
const HD := true
const HD_DIR := "res://art/Player/hd/%s/%s_%02d.png"
const HD_SCALE := 0.5
const HD_POS := Vector2(1, -16)        # lienzo 64 a escala 0.5: pies abajo, cuerpo centrado
const HD_SWING_POS := Vector2(1, -32)  # lienzo 128 a escala 0.5
## Cuerpo (64): nombre -> [velocidad, loop]
const HD_BODY := {&"idle": [6.0, true], &"run": [12.0, true], &"jump": [8.0, false], &"apex": [8.0, false],
	&"fall": [8.0, true], &"land": [16.0, false], &"hurt": [10.0, false], &"dead": [8.0, false], &"swim": [10.0, true],
	&"interact": [14.0, false], &"crouch": [14.0, false], &"cast": [14.0, false], &"item_get": [12.0, false]}
## Golpes HD: cuadros con daño y duración relativa de cada cuadro (el tajo del dibujo nuevo está en el cuadro 5).
const HD_SWINGS := {
	&"swing1": {"active": Vector2i(5, 6), "dur": [1, 0.8, 0.8, 0.8, 0.6, 3.0, 2.0, 1, 1, 1, 1, 1]},
	&"swing2": {"active": Vector2i(5, 7), "dur": [0.8, 0.8, 0.8, 0.8, 0.6, 2.5, 2.0, 1.5, 1, 1, 1, 1]},
	&"swing3": {"active": Vector2i(4, 5), "dur": [1, 1, 1.2, 1.2, 3.5, 2.0, 1.2, 1, 1, 1, 1, 1]},
}
## Arco HD (lienzo 128): nombre -> [velocidad, loop]. La flecha sale en el mismo cuadro que antes
## (bow_release_frame 5 de pie, 4 en el aire), que coincide con el dibujo nuevo.
const HD_WIDE := {&"bow_attack": [18.0, false], &"bow_attack_air": [12.0, false]}
## Dash HD (lienzo 128): cuadros que se usan (los últimos son la recuperación, se saltan) y su velocidad.
const HD_DASH_FRAMES := [0, 1, 2, 3]
const HD_DASH_FPS := 14.0
static var hd_anims: Array[StringName] = []
static var hd_swing_anims: Array[StringName] = []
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
	if HD:
		_apply_hd(sf)
	sprite.sprite_frames = sf
	# El proyecto usa interpolación de física: al cambiar la posición del sprite entre animaciones (64x64 contra
	# 48x36) el motor la deslizaba durante un tick y Erek "subía y bajaba" un instante. Se desactiva para el sprite.
	sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# La posición del sprite se corrige justo antes de dibujar cada cuadro, así nunca hay un cuadro
	# con la animación nueva y el desplazamiento viejo (eso se veía como un "tick" o salto).
	var fix := func() -> void:
		if not is_instance_valid(sprite):
			return
		if sprite.animation in hd_swing_anims:
			sprite.scale = Vector2.ONE * HD_SCALE
			sprite.position = HD_SWING_POS
			return
		if sprite.animation in hd_anims:
			sprite.scale = Vector2.ONE * HD_SCALE
			sprite.position = HD_POS
			return
		sprite.scale = Vector2.ONE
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



## Sustituye por el dibujo HD cada animación que ya exista en art/Player/hd/.
static func _apply_hd(sf: SpriteFrames) -> void:
	hd_anims.clear()
	hd_swing_anims.clear()
	for name in HD_BODY:
		var frames := _hd_frames(name)
		if frames.is_empty():
			continue
		if sf.has_animation(name):
			sf.remove_animation(name)
		sf.add_animation(name)
		sf.set_animation_speed(name, HD_BODY[name][0])
		sf.set_animation_loop(name, HD_BODY[name][1])
		for t in frames:
			sf.add_frame(name, t)
		hd_anims.append(name)
	for name in HD_SWINGS:
		var frames := _hd_frames(name)
		if frames.is_empty():
			continue
		var durs: Array = HD_SWINGS[name]["dur"]
		sf.clear(name)
		for f in frames.size():
			sf.add_frame(name, frames[f], durs[mini(f, durs.size() - 1)])
		hd_swing_anims.append(name)
	# Guardar la espada: una sola animación HD sirve para los 3 golpes (se salta el cuadro 0, igual que antes).
	var tr := _hd_frames(&"transition_after")
	for n in range(1, SWINGS.size() + 1):
		var tname := StringName("transition%d" % n)
		if not (StringName("swing%d" % n) in hd_swing_anims):
			continue
		if sf.has_animation(tname):
			sf.remove_animation(tname)
		if tr.is_empty():
			continue  # sin transición HD: del golpe se vuelve directo al idle
		sf.add_animation(tname)
		sf.set_animation_speed(tname, 30.0)
		sf.set_animation_loop(tname, false)
		for f in range(1, tr.size()):
			sf.add_frame(tname, tr[f])
		hd_swing_anims.append(tname)
	for name in HD_WIDE:
		var frames := _hd_frames(name)
		if frames.is_empty():
			continue
		if sf.has_animation(name):
			sf.remove_animation(name)
		sf.add_animation(name)
		sf.set_animation_speed(name, HD_WIDE[name][0])
		sf.set_animation_loop(name, HD_WIDE[name][1])
		for t in frames:
			sf.add_frame(name, t)
		hd_swing_anims.append(name)
	# Dash HD.
	var dash := _hd_frames(&"dash")
	if not dash.is_empty():
		if sf.has_animation(&"dash"):
			sf.remove_animation(&"dash")
		sf.add_animation(&"dash")
		sf.set_animation_speed(&"dash", HD_DASH_FPS)
		sf.set_animation_loop(&"dash", false)
		for i in HD_DASH_FRAMES:
			if i < dash.size():
				sf.add_frame(&"dash", dash[i])
		hd_swing_anims.append(&"dash")


static func _hd_frames(name: StringName) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var i := 0
	while ResourceLoader.exists(HD_DIR % [name, name, i]):
		out.append(load(HD_DIR % [name, name, i]))
		i += 1
	return out


## Cuadros con daño del golpe (HD si existe).
static func active_frames(step: int) -> Vector2i:
	var sw: Dictionary = SWINGS[step]
	if HD and sw["anim"] in hd_swing_anims:
		return HD_SWINGS[sw["anim"]]["active"]
	return sw["active"]
