@tool
class_name EnemyGolem
extends Enemy
## Gólem de Agua (jefe del Capítulo 1). Arte: art/Enemies/Forest/Water Golem.
## Tres fases según el % de vida (cada una con su repertorio, sin repetir el mismo ataque dos veces seguidas):
## Fase 1 (>66%): camina hacia ti, golpe cuerpo a cuerpo, onda de choque al suelo (se salta) y a veces un SALTO sobre ti.
## El SALTO lo lleva al otro lado del jugador y al caer lanza dos ondas pequeñas.
## Fase 2 (<=66%): rocas que caen marcadas por una sombra roja y EMBESTIDA (carga en línea recta; queda expuesto al final).
## Fase 3 (<=33%): más rápido; onda de choque DOBLE, lluvia de rocas más densa y embestidas veloces.
## Al caer entrega el Agua y marca "golem_defeated".

## 0 = colores puros; 1 = se oscurece igual que el paisaje.
const SCENERY_BLEND := 0.55
const DIR := "res://art/Enemies/Forest/Water Golem/"
const SCALE_UP := 1.25
const GOLEM_SINK := 5.0
const ANCHOR := Vector2(64, 90)  # pies del dibujo (lienzo de 128x96); el dibujo de Pixellab mira a la DERECHA

enum G { INTRO, WALK, WIND, GEYSERS, CHARGE, JUMP, RECOVER, ROAR, SPIT, TIDE, STUN_IN, STUN }

const PHASE2_AT := 0.66
const PHASE3_AT := 0.33
const CHARGE_SPEED := 150.0
const JUMP_SPEED := 330.0

@export var chase_speed: float = 38.0
@export var attack_range: float = 72.0
@export var attack_damage: int = 2

var g: G = G.INTRO
var phase := 1
var _t := 0.0
var _atk_cd := 0.0
var _special_cd := 3.0
var _wave_done := false
var _wave_mode := false
var _hurt_t := 0.0
var _pat_i := 0  # posición dentro del patrón de la fase
var _tide_side := 1
var _geyser_alt := 0
var _summon_ready := false
var _combo := 0  # ondas extra pendientes (fase 3)
var _charge_t := 0.0
var _trail_t := 0.0
var _charge_wall := false
var _stun_len := 2.4
var _jump_t := 0.0
var _jump_vx := 0.0
var _jump_air := false
var _wall: Node2D
var _press := 0  # golpes recibidos en poco tiempo (si lo spamean de cerca, contraataca)
var _press_t := 0.0
var _minions: Array = []
var _minion_t := 6.0
var _dlg := 0  # 0 sin empezar, 1 en curso, 2 terminado


func _setup() -> void:
	respawns = false  # los jefes no reaparecen
	max_health = 24
	body_size = Vector2(44, 78)
	contact_damage = 1
	knockback = Vector2.ZERO
	drop_chance = 0.0
	sprite_faces = 1
	facing = -1
	stompable = false


func _make_frames() -> SpriteFrames:
	var sf := Enemy.new_frames()
	_ga(sf, "idle", "idle", 6, 6.0, true)
	_ga(sf, "run", "walk", 6, 7.0, true)
	_ga(sf, "attack", "attack", 7, 9.0, false)    # 0-2 levanta, 3-6 golpe al suelo
	_ga(sf, "attack2", "attack2", 10, 12.0, false)  # 0-2 prepara, 3-5 puñetazo (extendido en 4), 6-9 regresa
	_ga(sf, "hurt", "hurt", 3, 12.0, false)
	_ga(sf, "die", "die", 8, 8.0, false)
	_ga(sf, "roar", "roar", 6, 8.0, false)
	_ga(sf, "jump", "jump", 7, 9.0, false)    # 0-1 se agacha, 2-3 en el aire, 4-6 aterriza
	_ga(sf, "charge", "charge", 6, 12.0, true)
	_ga(sf, "spit", "spit", 6, 9.0, false)    # 3-4 sueltan las gotas
	_ga(sf, "stun", "stun", 6, 6.0, true)
	_ga(sf, "stun_in", "stun_in", 4, 8.0, false)
	return sf


func _ga(sf: SpriteFrames, anim: String, folder: String, n: int, fps: float, loop: bool) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for i in n:
		sf.add_frame(anim, load("%s%s/water_golem_%s_%02d.png" % [DIR, folder, folder, i]))


## Color de la penumbra de la sala del Gólem (blanco si no está dentro de una sala).
func _room_ambient() -> Color:
	var n: Node = self
	while n != null and not (n is Room):
		n = n.get_parent()
	return (n as Room).ambient_color() if n != null else Color.WHITE


func _sprite_anchor() -> Vector2:
	return ANCHOR


func _ready() -> void:
	super._ready()
	if Engine.is_editor_hint():
		return
	var w := get_tree().get_first_node_in_group("world")
	if w != null and bool(w.get_flag("golem_defeated", false)):
		queue_free()
		return
	_t = 1.6  # presentación: quieto e invulnerable un instante
	tree_exiting.connect(_lock_room.bind(false))
	if _sprite != null:
		_sprite.play("idle")  # respira mientras espera / dialoga (sin esto el idle quedaba congelado)


func _build_body() -> void:
	super._build_body()
	# La zona donde recibe golpes cubre sus brazos (antes era solo el torso y había que pegarse a él).
	if hurtbox != null and hurtbox.get_child_count() > 0:
		var hs := hurtbox.get_child(0) as CollisionShape2D
		(hs.shape as RectangleShape2D).size = Vector2(86, 96)
		hs.position = Vector2(0, -48)
	if _sprite != null:
		_sprite.scale = Vector2.ONE * SCALE_UP
		# El pie de atrás del dibujo termina 4 px más arriba que el de adelante: se veía flotando. Se hunde un poco
		# para que ambos pisen el pasto (el pasto, z 5, tapa la punta del pie de adelante).
		_sprite.position = -ANCHOR * SCALE_UP + Vector2(0, GOLEM_SINK)
		# El Gólem es enorme: con sus colores puros resalta demasiado sobre la arena. Toma parte de la penumbra.
		if not Engine.is_editor_hint():
			var shade := Color.WHITE.lerp(_room_ambient(), SCENERY_BLEND)
			_sprite.self_modulate = Room.unlit_color(self) * shade
	build_melee(66.0, 50.0)  # zona de golpe: llega hasta el puño


func _play_intro_dialogue() -> void:
	var w := get_tree().get_first_node_in_group("world")
	if w != null and w.has_method("play_dialogue"):
		await w.play_dialogue(&"golem_intro", false)
	_dlg = 2
	_t = 1.0  # un instante de rugido antes de pelear


func take_damage(amount: int, from_x: float) -> void:
	if g == G.INTRO or dead:
		return
	super.take_damage(amount, from_x)
	_stun = 0.0  # un jefe no se queda aturdido
	_hurt_t = 0.22
	_press += 1
	_press_t = 3.0
	var np := 1 + int(health <= max_health * PHASE2_AT) + int(health <= max_health * PHASE3_AT)
	if np != phase:
		phase = np
		_pat_i = 0
		_special_cd = 1.5
		melee_off()
		g = G.ROAR
		_sprite.play("roar")
		AudioManager.play_sfx(&"golem_roar", -3.0)
		var w := get_tree().get_first_node_in_group("world")
		if w != null and w.has_method("show_toast"):
			w.show_toast(tr("GOLEM_PHASE3") if phase == 3 else tr("GOLEM_PHASE2"))


func _think(delta: float) -> void:
	if g != G.INTRO:
		_minion_tick(delta)
	_hurt_t = maxf(_hurt_t - delta, 0.0)
	_press_t -= delta
	if _press_t <= 0.0:
		_press = 0
	_atk_cd = maxf(_atk_cd - delta, 0.0)
	_special_cd = maxf(_special_cd - delta, 0.0)
	var speed := chase_speed * (1.0 + 0.35 * (phase - 1))
	match g:
		G.INTRO:
			velocity.x = 0.0
			if _dlg == 0:
				if absf(dx_to_player()) > 270.0:
					return  # espera a que Erek llegue
				_dlg = 1
				_lock_room(true)  # la cámara se fija y se cierran los muros al empezar el diálogo
				_play_intro_dialogue()
			if _dlg == 1:
				return
			_t -= delta
			if _t <= 0.0:
				g = G.WALK
		G.WALK:
			face_player()
			if _summon_ready and is_on_floor():
				_start_summon()
				return
			var close := absf(dx_to_player()) < attack_range and absf(dy_to_player()) < 40.0
			if _special_cd <= 0.0:
				_start_special()
			elif close and (_atk_cd <= 0.0 or _press >= 5):
				# Ataque de defensa: el jugador está pegado o lo está golpeando mucho.
				_press = 0
				_start_wind(false)
			elif absf(dx_to_player()) < 170.0 and (dy_to_player() < -36.0 or _player_cornered()):
				# No persigue a quien está en una plataforma o acorralado contra el muro: se queda y lo ataca de lejos.
				velocity.x = 0.0
				_special_cd = minf(_special_cd, 0.8)
			elif absf(dx_to_player()) > 24.0 and is_on_floor():
				velocity.x = facing * speed
			else:
				velocity.x = 0.0
		G.WIND:
			velocity.x = 0.0
			var f := _sprite.frame
			if _wave_mode:
				if f >= 3 and not _wave_done:
					_wave_done = true
					AudioManager.play_sfx(&"golem_shockwave", -4.0)
					var gp := Vector2(global_position.x, global_position.y)
					Shockwave.spawn(get_parent(), gp + Vector2(-40, 0), -1, 1, 105.0 + 20.0 * phase)
					Shockwave.spawn(get_parent(), gp + Vector2(40, 0), 1, 1, 105.0 + 20.0 * phase)
					GolemFx.splash(get_parent(), gp + Vector2(facing * 56, 0), "slam_splash", facing)
			else:
				melee_tick(f >= 3 and f <= 5, attack_damage)
			if not _sprite.is_playing():
				melee_off()
				if _wave_mode and _combo > 0:
					_combo -= 1
					_start_wind(true)  # segunda onda seguida (fase 3)
				else:
					_to_recover(1.9 - 0.2 * phase if _wave_mode else 1.0)  # tras la onda queda expuesto; tras el golpe de defensa no
		G.GEYSERS:
			velocity.x = 0.0
			if _sprite.frame >= 1 and not _wave_done:
				_wave_done = true
				_spawn_geysers()
			if not _sprite.is_playing():
				_to_recover(1.8)  # géiseres: ventana para castigar
		G.SPIT:
			velocity.x = 0.0
			if _sprite.frame >= 3 and not _wave_done:
				_wave_done = true
				_spit_droplets()
			if not _sprite.is_playing():
				_to_recover(1.6)  # escupitajo: ventana
		G.TIDE:
			velocity.x = 0.0
			if _sprite.frame >= 2 and not _wave_done:
				_wave_done = true
				_spawn_tide()
			if not _sprite.is_playing():
				_to_recover(1.8)  # marea: ventana
		G.STUN_IN:
			velocity.x = 0.0
			if not _sprite.is_playing():
				g = G.STUN
				_t = _stun_len
		G.STUN:
			velocity.x = 0.0  # cristal apagado: ventana para castigarlo
			_t -= delta
			if _t <= 0.0:
				_to_recover(0.4)
		G.CHARGE:
			_charge_t -= delta
			if _charge_t > 0.0:
				# aviso (primer tramo): rugido quieto; luego corre en línea recta dejando un charco
				if _charge_t > _charge_len() - 0.55:
					velocity.x = 0.0
				else:
					velocity.x = facing * CHARGE_SPEED * (1.0 + 0.25 * (phase - 2))
					_body_touch(attack_damage)
					_trail_t -= delta
					if _trail_t <= 0.0:
						_trail_t = 0.13
						GolemTrail.spawn(get_parent(), global_position + Vector2(-facing * 14, 0))
				if is_on_wall() and _charge_t < _charge_len() - 0.55:
					_charge_wall = true
					_charge_t = 0.0
			if _charge_t <= 0.0:
				melee_off()
				velocity.x = 0.0
				if _charge_wall or phase >= 3:
					g = G.STUN_IN  # chocó con la pared (o, en fase 3, se sobrecalienta): aturdido y expuesto
					_stun_len = 2.4 if _charge_wall else 1.4
					_sprite.play("stun_in")
					AudioManager.play_sfx(&"golem_shockwave", -6.0)
				else:
					_to_recover(1.8)  # falló: queda expuesto
		G.JUMP:
			_jump_t -= delta
			if _jump_t > 0.0:
				velocity.x = 0.0  # se agacha un instante
				_jump_air = false
				_sprite.pause()
				_sprite.frame = 0 if _jump_t > 0.2 else 1
			else:
				if not _jump_air:
					_jump_air = true
					velocity.y = -JUMP_SPEED
					velocity.x = _jump_vx
					AudioManager.play_sfx(&"golem_roar", -9.0)
				elif is_on_floor() and velocity.y >= 0.0:
					velocity.x = 0.0
					Shockwave.spawn(get_parent(), global_position + Vector2(-34, 0), -1, 1, 95.0)
					Shockwave.spawn(get_parent(), global_position + Vector2(34, 0), 1, 1, 95.0)
					GolemFx.splash(get_parent(), global_position, "slam_splash")
					AudioManager.play_sfx(&"golem_shockwave", -8.0)
					_sprite.pause()
					_sprite.frame = 4
					_sprite.play("jump")  # aterriza: cuadros 4 a 6
					_to_recover(1.9 - 0.2 * phase)  # tras el salto: ventana
				else:
					_sprite.pause()
					_sprite.frame = 2 if velocity.y < 0.0 else 3
					_body_touch(attack_damage)  # cae encima: solo daña su cuerpo
		G.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			_t -= delta
			if _t <= 0.0:
				g = G.WALK
		G.ROAR:
			velocity.x = 0.0
			if not _sprite.is_playing():
				_to_recover(0.4)


## ¿El jugador está pegado a uno de los muros de la arena? (el jefe no lo persigue ahí).
func _player_cornered() -> bool:
	var room := get_parent().get_parent() if get_parent() != null else null
	if not (room is Room) or (room as Room).arena_rect.size == Vector2.ZERO:
		return false
	var r: Rect2 = (room as Room).arena_rect
	var px: float = player.global_position.x - (room as Room).global_position.x
	return px < r.position.x + 56.0 or px > r.end.x - 56.0


## Elige el siguiente ataque especial según la fase, evitando repetir el anterior.
## Ratas que salen de los lados para que el jugador consiga flechas y corazones durante la pelea.
func _minion_tick(delta: float) -> void:
	_minions = _minions.filter(func(m): return is_instance_valid(m) and not m.dead)
	_minion_t -= delta
	if _minion_t > 0.0:
		return
	_minion_t = [0.0, 8.0, 7.0, 6.0][phase]
	if _minions.size() >= (2 if phase == 1 else 3):
		return
	_summon_ready = true


## El Gólem convoca gotas de agua: ruge y brotan a su lado, hacia donde está el jugador.
func _start_summon() -> void:
	_summon_ready = false
	g = G.ROAR
	velocity.x = 0.0
	face_player()
	_sprite.play("roar")
	AudioManager.play_sfx(&"golem_roar", -6.0)
	var n := 1 if phase == 1 else 2
	var lo := 220.0
	var hi := 800.0
	var room := get_parent().get_parent() if get_parent() != null else null
	if room is Room and (room as Room).arena_rect.size != Vector2.ZERO:
		lo = (room as Room).arena_rect.position.x + 28.0
		hi = (room as Room).arena_rect.end.x - 28.0
	for i in n:
		var drop := load("res://scenes/enemy_frog.tscn").instantiate() as Enemy
		drop.boss_loot = true
		var x := clampf(global_position.x + facing * (64.0 + 46.0 * i), lo, hi)
		drop.position = Vector2(x, global_position.y)
		get_parent().add_child(drop)
		GolemFx.splash(get_parent(), Vector2(x, global_position.y))
		_minions.append(drop)


## Patrón FIJO de ataques por fase (se repite en orden), para que el jugador aprenda la pelea.
## Entre uno y otro el Gólem camina hacia ti y golpea si estás cerca (el cooldown también es fijo).
const PATTERNS := {
	1: [&"wave", &"jump", &"wave"],
	2: [&"geysers", &"spit", &"charge", &"wave", &"jump"],
	3: [&"wave2", &"geysers", &"spit", &"tide", &"charge", &"jump"],
}


func _start_special() -> void:
	var pat: Array = PATTERNS[phase]
	var pick: StringName = pat[_pat_i % pat.size()]
	_pat_i += 1
	match pick:
		&"geysers":
			_start_geysers()
		&"spit":
			_start_spit()
		&"tide":
			_start_tide()
		&"charge":
			_start_charge()
		&"jump":
			_start_jump()
		&"wave2":
			_combo = 1
			_start_wind(true)
		_:
			_combo = 0
			_start_wind(true)


func _start_jump() -> void:
	g = G.JUMP
	_jump_t = 0.45
	_jump_air = false
	face_player()
	# salta POR ENCIMA del jugador y cae del otro lado (cambia de lado a ambos)
	var air := 2.0 * JUMP_SPEED / gravity
	var target := player.global_position.x + facing * 70.0 if player else global_position.x
	_jump_vx = clampf((target - global_position.x) / air, -230.0, 230.0)
	_special_cd = 4.0 - 0.4 * phase


## Daño por tocar el cuerpo, ajustado a su collider (solo mientras embiste o cae).
func _body_touch(dmg: int) -> void:
	if player == null or not player.has_method("take_hit"):
		return
	var half_w := body_size.x * 0.5 + 6.0
	var gc := global_position + Vector2(0, -body_size.y * 0.5)
	var pc: Vector2 = player.global_position + Vector2(0, -14)
	if absf(pc.x - gc.x) < half_w and absf(pc.y - gc.y) < body_size.y * 0.5 + 12.0:
		player.take_hit(global_position.x, dmg)


func _charge_len() -> float:
	return 0.55 + 0.9


func _start_charge() -> void:
	g = G.CHARGE
	face_player()
	_charge_t = _charge_len()
	_charge_wall = false
	_trail_t = 0.0
	_special_cd = 4.5 - 0.5 * phase
	AudioManager.play_sfx(&"golem_roar", -6.0)


func _start_wind(wave: bool) -> void:
	g = G.WIND
	_wave_mode = wave
	_wave_done = false
	face_player()
	_sprite.play("attack" if wave else "attack2")
	_atk_cd = 2.0
	if wave:
		_special_cd = 4.0 - 0.6 * phase


func _start_geysers() -> void:
	g = G.GEYSERS
	_wave_done = false
	face_player()
	_sprite.play("roar")
	_special_cd = 5.0 - 0.8 * phase


func _spawn_geysers() -> void:
	_geyser_alt += 1
	var n := phase + 1
	var warn := 0.9 if phase < 3 else 0.75
	for i in n:
		# Alterna entre dos formaciones fijas: una cae justo bajo el jugador y la otra queda a los lados.
		var shift := 26.0 if _geyser_alt % 2 == 1 else 0.0
		var x := player.global_position.x + (i - (n - 1) / 2.0) * 52.0 + shift
		GolemGeyser.spawn(get_parent(), Vector2(clampf(x, 130.0, 930.0), global_position.y), warn, 1 if phase < 3 else 2)


func _start_spit() -> void:
	g = G.SPIT
	_wave_done = false
	face_player()
	_sprite.play("spit")
	_special_cd = 4.2 - 0.5 * phase


func _spit_droplets() -> void:
	AudioManager.play_sfx_or(&"enemy_shoot_water", -10.0, &"enemy_shoot", -2.0, 0.06)
	var origin := global_position + Vector2(facing * 52, -62)
	for vy in [-70.0, -15.0, 35.0]:
		GolemDroplet.spawn(get_parent(), origin, Vector2(facing * 150.0, vy), 1)


func _start_tide() -> void:
	g = G.TIDE
	_wave_done = false
	face_player()
	_sprite.play("roar")
	_special_cd = 6.0 - 0.5 * phase


func _spawn_tide() -> void:
	# Nace fuera de pantalla, al lado contrario del que mira el jugador; la flecha avisa en el borde.
	_tide_side = -_tide_side  # alterna de lado en cada marea
	var dir := _tide_side
	var start := Vector2(player.global_position.x - dir * 340.0, global_position.y)
	GolemTide.spawn(get_parent(), start, dir, 290.0)


var _exposed := false  # recuperación larga: cristal apagado = ya puedes atacar


func _to_recover(time: float) -> void:
	g = G.RECOVER
	_exposed = time >= 1.2
	_t = maxf(time, 0.3)


func _pick_anim() -> String:
	if _hurt_t > 0.0 and g in [G.WALK, G.RECOVER]:
		return "hurt"
	match g:
		G.INTRO:
			return "idle" if _dlg != 2 else "roar"  # quieto durante el diálogo; ruge al empezar
		G.ROAR:
			return "roar"
		G.WALK:
			return "run" if absf(velocity.x) > 1.0 else "idle"
		G.WIND:
			return "attack" if _wave_mode else "attack2"
		G.GEYSERS, G.TIDE:
			return "roar"
		G.SPIT:
			return "spit"
		G.STUN_IN:
			return "stun_in"
		G.STUN:
			return "stun"
		G.JUMP:
			return "jump"
		G.RECOVER:
			if _sprite.animation == "jump" and _sprite.is_playing():
				return "jump"  # termina de aterrizar
			if _exposed:
				return "stun"
		G.CHARGE:
			return "roar" if _charge_t > _charge_len() - 0.55 else "charge"
	return "idle"


## El cuerpo del Gólem no hace daño por tocarlo: solo sus ataques (golpe, onda, rocas, embestida).
func _check_contact() -> void:
	pass


func _on_hurt() -> void:
	pass


## Encierra al jugador en la arena mientras el Gólem viva: bloquea el cambio de sala y pone un muro a la izquierda.
func _lock_room(on: bool) -> void:
	var w := get_tree().get_first_node_in_group("world") if is_inside_tree() else null
	if w != null:
		w.boss_locked = on
	var room := get_parent().get_parent() as Room if get_parent() != null and get_parent().get_parent() is Room else null
	if room != null:
		room.set_arena.call_deferred(on)
	if on:
		if _wall == null and room != null:
			# Muros invisibles a ambos lados de la arena (si la sala no define arena: uno a la izquierda).
			var r := room.arena_rect
			var xs: Array = [r.position.x - 12.0, r.end.x + 12.0] if r.size != Vector2.ZERO else [-4.0]
			_wall = Node2D.new()
			_wall.name = "ArenaWalls"
			for x in xs:
				var body := StaticBody2D.new()
				body.collision_layer = 1
				body.collision_mask = 0
				var cs := CollisionShape2D.new()
				cs.shape = RectangleShape2D.new()
				(cs.shape as RectangleShape2D).size = Vector2(24, 800)
				body.add_child(cs)
				body.position = Vector2(x, 300)
				_wall.add_child(body)
			room.add_child.call_deferred(_wall)  # la sala aún está montando sus hijos
	elif _wall != null and is_instance_valid(_wall):
		_wall.queue_free.call_deferred()
		_wall = null


## Al llegar a 0 de vida NO desaparece: se arrodilla, habla, se derrumba y se queda ahí. Erek recibe el Agua
## y la usa para abrir la puerta de las Cuevas (todo en una cinemática). El cuerpo se queda en la arena.
func _die() -> void:
	dead = true
	AudioManager.play_sfx_at(&"enemy_die", global_position, 0.0, 0.06)
	visual.modulate = Color.WHITE
	contact.set_deferred("monitoring", false)
	hurtbox.set_deferred("monitorable", false)
	collision_layer = 0
	label.visible = false
	for m in _minions:
		if is_instance_valid(m):
			m.queue_free()
	melee_off()
	_drop_loot()
	died.emit()
	if _has_anim("stun"):
		_sprite.play("stun")
	_ending()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


var _glow: Sprite2D
var _taken := false


## Parte 1: despedida, se derrumba y queda brillando. Erek recupera el control y debe acercarse e interactuar.
func _ending() -> void:
	var w := get_tree().get_first_node_in_group("world")
	var p := get_tree().get_first_node_in_group("player") as Player
	if w == null or p == null:
		_lock_room(false)
		return
	z_index = -2  # el cuerpo queda detrás de Erek (los enemigos se dibujan por delante)
	w.begin_talk()
	await _wait(0.9)
	await w.play_dialogue(&"golem_end", false)
	if _has_anim("die"):
		_sprite.play("die")
		var sf := _sprite.sprite_frames
		await _wait(sf.get_frame_count("die") / maxf(sf.get_animation_speed("die"), 1.0) + 0.15)
	_sprite.position.y += 3.0  # el cuerpo caído se hunde un poco: apoya en el suelo, no flota
	var cam := get_viewport().get_camera_2d()
	if cam != null and cam.has_method("shake"):
		cam.shake(3.0, 0.4)
	await _wait(0.8)
	# Algo brilla en su pecho.
	_glow = Sprite2D.new()
	_glow.texture = TreeArt.soft_glow_texture(64)
	_glow.material = TreeArt.additive()
	_glow.modulate = Color(0.55, 1.5, 1.5)
	_glow.position = Vector2(0, -22)
	_glow.z_index = 6
	_glow.scale = Vector2.ZERO
	add_child(_glow)
	var gt := _glow.create_tween()
	gt.tween_property(_glow, "scale", Vector2.ONE * 1.3, 0.6)
	gt.tween_callback(func():
		var lt := _glow.create_tween().set_loops()
		lt.tween_property(_glow, "scale", Vector2.ONE * 1.5, 0.7).set_trans(Tween.TRANS_SINE)
		lt.tween_property(_glow, "scale", Vector2.ONE * 1.0, 0.7).set_trans(Tween.TRANS_SINE))
	await _wait(0.8)
	_make_interactable()
	await w.end_talk()  # Erek vuelve a moverse; la sala sigue cerrada hasta que tome el Agua


func _make_interactable() -> void:
	set_meta(&"use_prompt_offset", Vector2(0, -62))
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(190, 70)
	cs.shape = rs
	cs.position = Vector2(0, -30)
	a.add_child(cs)
	add_child(a)
	a.body_entered.connect(func(b): if b is Player and not _taken: _offer(b))
	a.body_exited.connect(func(b): if b is Player: _unoffer(b))
	await get_tree().physics_frame
	await get_tree().physics_frame
	for b in a.get_overlapping_bodies():
		if b is Player and not _taken:
			_offer(b)


func _offer(b: Player) -> void:
	b.interactable = self
	Usable.show_prompt(self, true)


func _unoffer(b: Player) -> void:
	if b.interactable == self:
		b.interactable = null
	Usable.show_prompt(self, false)


## Parte 2 (E sobre el cuerpo): toca el brillo y recibe el Agua con su explicación. Luego queda libre.
func interact(p: Player) -> void:
	if not dead or _taken:
		return
	_taken = true
	_unoffer(p)
	var w := get_tree().get_first_node_in_group("world")
	if w == null:
		return
	w.begin_talk()
	p.facing = 1 if global_position.x > p.global_position.x else -1
	await _wait(0.5)
	if _glow != null:
		_glow.create_tween().tween_property(_glow, "modulate:a", 0.0, 0.5)
	_grant_water()
	var desc := tr("GOT_WATER_DESC1") + "\n" + tr("GOT_WATER_DESC2")
	var ig := ItemGet.play(p, load("res://art/Elements/water_element.png"), tr("ELEMENT_WATER"),
		Elements.primary(Elements.Type.WATER), desc)
	if ig != null:
		await ig.closed
	if _glow != null:
		_glow.queue_free()
	_lock_room(false)
	if w.has_method("show_toast"):
		w.show_toast(tr("CHAPTER1_DONE"))
	await w.end_talk()
	await _wait(3.4)
	if w.has_method("show_toast"):
		w.show_toast(tr("CAVE_HINT"))


func _grant_water() -> void:
	var w := get_tree().get_first_node_in_group("world")
	if w == null:
		return
	w.set_flag("golem_defeated", true)
	if w.has_method("play_victory_music"):
		w.play_victory_music()
	w.set_flag("chapter1_done", true)
	var p := get_tree().get_first_node_in_group("player")
	if p != null and p.get("elemental") != null:
		var e = p.elemental
		e.water_jet = true
		e.water_breathing = true
		e.irrigation = true
		e.unlock(Elements.Type.WATER)
		e.select(Elements.Type.WATER)
	w.save_game()
