@tool
class_name EnemyGolem
extends Enemy
## Gólem de Agua (jefe del Capítulo 1). Arte: art/Enemies/Forest/Water Boss (ice-golem).
## Tres fases según el % de vida (cada una con su repertorio, sin repetir el mismo ataque dos veces seguidas):
## Fase 1 (>66%): camina hacia ti, golpe cuerpo a cuerpo, onda de choque al suelo (se salta) y a veces un SALTO sobre ti.
## El SALTO lo lleva al otro lado del jugador y al caer lanza dos ondas pequeñas.
## Fase 2 (<=66%): rocas que caen marcadas por una sombra roja y EMBESTIDA (carga en línea recta; queda expuesto al final).
## Fase 3 (<=33%): más rápido; onda de choque DOBLE, lluvia de rocas más densa y embestidas veloces.
## Al caer entrega el Agua y marca "golem_defeated".

const DIR := "res://art/Enemies/Forest/Water Boss/packed"
const SCALE_UP := 1.6
const ANCHOR := Vector2(52, 80)  # pies del dibujo (lienzo de 96x80); el dibujo mira a la IZQUIERDA

enum G { INTRO, WALK, WIND, ROCKS, CHARGE, JUMP, RECOVER, ROAR }

const PHASE2_AT := 0.66
const PHASE3_AT := 0.33
const CHARGE_SPEED := 150.0
const JUMP_SPEED := 330.0

@export var chase_speed: float = 38.0
@export var attack_range: float = 64.0
@export var attack_damage: int = 2

var g: G = G.INTRO
var phase := 1
var _t := 0.0
var _atk_cd := 0.0
var _special_cd := 3.0
var _wave_done := false
var _wave_mode := false
var _hurt_t := 0.0
var _last_special := &""
var _combo := 0  # ondas extra pendientes (fase 3)
var _charge_t := 0.0
var _jump_t := 0.0
var _jump_vx := 0.0
var _jump_air := false
var _wall: StaticBody2D
var _minions: Array = []
var _minion_t := 6.0
var _dlg := 0  # 0 sin empezar, 1 en curso, 2 terminado


func _setup() -> void:
	max_health = 24
	body_size = Vector2(48, 62)
	contact_damage = 1
	knockback = Vector2.ZERO
	drop_chance = 0.0
	sprite_faces = -1
	facing = -1
	stompable = false


func _make_frames() -> SpriteFrames:
	var sf := Enemy.new_frames()
	Enemy.add_files_anim(sf, "idle", DIR, "golem-idle", 5, 6.0)
	Enemy.add_files_anim(sf, "run", DIR, "golem-run", 6, 9.0)
	Enemy.add_files_anim(sf, "attack", DIR, "golem-attack", 7, 9.0, false)    # 0-2 levanta, 3-6 golpe al suelo
	Enemy.add_files_anim(sf, "attack2", DIR, "golem-attack2", 10, 11.0, false)  # 0-2 prepara, 3-5 puñetazo, 6 brazo en alto
	Enemy.add_files_anim(sf, "hurt", DIR, "golem-hurt", 3, 12.0, false)
	Enemy.add_files_anim(sf, "die", DIR, "golem-die", 8, 7.0, false)
	Enemy.add_files_anim(sf, "roar", DIR, "golem-roar", 6, 8.0, false)
	return sf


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
	_lock_room(true)
	tree_exiting.connect(_lock_room.bind(false))
	if _sprite != null:
		_sprite.play("idle")  # respira mientras espera / dialoga (sin esto el idle quedaba congelado)


func _build_body() -> void:
	super._build_body()
	# La zona donde recibe golpes cubre sus brazos (antes era solo el torso y había que pegarse a él).
	if hurtbox != null and hurtbox.get_child_count() > 0:
		var hs := hurtbox.get_child(0) as CollisionShape2D
		(hs.shape as RectangleShape2D).size = Vector2(92, 104)
		hs.position = Vector2(0, -52)
	if _sprite != null:
		_sprite.scale = Vector2.ONE * SCALE_UP
		_sprite.position = -ANCHOR * SCALE_UP
	build_melee(44.0, 40.0)  # zona de golpe pegada al cuerpo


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
	var np := 1 + int(health <= max_health * PHASE2_AT) + int(health <= max_health * PHASE3_AT)
	if np != phase:
		phase = np
		_special_cd = 1.5
		melee_off()
		g = G.ROAR
		_sprite.play("roar")
		AudioManager.play_sfx(&"golem_roar", -3.0)
		var w := get_tree().get_first_node_in_group("world")
		if w != null and w.has_method("show_toast"):
			w.show_toast("El Gólem se enfurece" if phase == 3 else "El Gólem hace temblar la cueva")


func _think(delta: float) -> void:
	if g != G.INTRO:
		_minion_tick(delta)
	_hurt_t = maxf(_hurt_t - delta, 0.0)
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
				_play_intro_dialogue()
			if _dlg == 1:
				return
			_t -= delta
			if _t <= 0.0:
				g = G.WALK
		G.WALK:
			facing = 1 if dx_to_player() >= 0.0 else -1
			if _special_cd <= 0.0:
				_start_special()
			elif _atk_cd <= 0.0 and absf(dx_to_player()) < attack_range and absf(dy_to_player()) < 40.0:
				_start_wind(false)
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
					Shockwave.spawn(get_parent(), gp + Vector2(-34, 0), -1, 1, 105.0 + 20.0 * phase)
					Shockwave.spawn(get_parent(), gp + Vector2(34, 0), 1, 1, 105.0 + 20.0 * phase)
			else:
				melee_tick(f >= 3 and f <= 5, attack_damage)
			if not _sprite.is_playing():
				melee_off()
				if _wave_mode and _combo > 0:
					_combo -= 1
					_start_wind(true)  # segunda onda seguida (fase 3)
				else:
					_to_recover(0.9 - 0.15 * phase)
		G.ROCKS:
			velocity.x = 0.0
			if _sprite.frame >= 6 and not _wave_done:
				_wave_done = true
				var n := 1 + phase
				for i in n:
					var x := player.global_position.x + (i - n / 2.0) * 38.0 + randf_range(-10.0, 10.0)
					GolemRock.spawn(get_parent(), Vector2(x, global_position.y), 1, 1.1)
			if not _sprite.is_playing():
				_to_recover(0.9)
		G.CHARGE:
			_charge_t -= delta
			if _charge_t > 0.0:
				# aviso (primer tramo): rugido quieto; luego corre en línea recta
				if _charge_t > _charge_len() - 0.55:
					velocity.x = 0.0
				else:
					velocity.x = facing * CHARGE_SPEED * (1.0 + 0.25 * (phase - 2))
					_body_touch(attack_damage)
				if is_on_wall() and _charge_t < _charge_len() - 0.55:
					_charge_t = 0.0
			if _charge_t <= 0.0:
				melee_off()
				velocity.x = 0.0
				_to_recover(1.3)  # queda expuesto: ventana para castigarlo
		G.JUMP:
			_jump_t -= delta
			if _jump_t > 0.0:
				velocity.x = 0.0  # se agacha un instante
				_jump_air = false
			else:
				if not _jump_air:
					_jump_air = true
					velocity.y = -JUMP_SPEED
					velocity.x = _jump_vx
					AudioManager.play_sfx(&"golem_roar", -9.0)
				elif is_on_floor() and velocity.y >= 0.0:
					velocity.x = 0.0
					Shockwave.spawn(get_parent(), global_position + Vector2(-30, 0), -1, 1, 95.0)
					Shockwave.spawn(get_parent(), global_position + Vector2(30, 0), 1, 1, 95.0)
					AudioManager.play_sfx(&"golem_shockwave", -8.0)
					_to_recover(0.9 - 0.1 * phase)
				else:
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
	var rat := load("res://scenes/enemy_slime.tscn").instantiate() as Enemy
	rat.boss_loot = true
	var side := 1 if randf() < 0.5 else -1
	if player != null and absf(player.global_position.x - 110.0) < 90.0:
		side = 1
	elif player != null and absf(player.global_position.x - 950.0) < 90.0:
		side = -1
	rat.position = Vector2(110.0 if side == -1 else 950.0, global_position.y)
	get_parent().add_child(rat)
	_minions.append(rat)


func _start_special() -> void:
	var pool: Array = []
	match phase:
		1:
			pool = [[&"wave", 3], [&"jump", 1]]
		2:
			pool = [[&"wave", 3], [&"rocks", 4], [&"charge", 3], [&"jump", 2]]
		_:
			pool = [[&"wave2", 3], [&"rocks", 3], [&"charge", 4], [&"jump", 3]]
	var pick: StringName = _roll(pool)
	if pick == _last_special and pool.size() > 1:
		pick = _roll(pool)
	_last_special = pick
	match pick:
		&"rocks":
			_start_rocks()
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


func _roll(pool: Array) -> StringName:
	var total := 0
	for e in pool:
		total += int(e[1])
	var r := randi() % maxi(total, 1)
	for e in pool:
		r -= int(e[1])
		if r < 0:
			return e[0]
	return pool[0][0]


func _start_jump() -> void:
	g = G.JUMP
	_jump_t = 0.45
	_jump_air = false
	facing = 1 if dx_to_player() >= 0.0 else -1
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
	facing = 1 if dx_to_player() >= 0.0 else -1
	_charge_t = _charge_len()
	_special_cd = 4.5 - 0.5 * phase
	AudioManager.play_sfx(&"golem_roar", -6.0)


func _start_wind(wave: bool) -> void:
	g = G.WIND
	_wave_mode = wave
	_wave_done = false
	facing = 1 if dx_to_player() >= 0.0 else -1
	_sprite.play("attack" if wave else "attack2")
	_atk_cd = 2.0
	if wave:
		_special_cd = 4.0 - 0.6 * phase


func _start_rocks() -> void:
	g = G.ROCKS
	_wave_done = false
	facing = 1 if dx_to_player() >= 0.0 else -1
	_sprite.play("attack2")
	_special_cd = 5.0 - 0.8 * phase


func _to_recover(time: float) -> void:
	g = G.RECOVER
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
		G.ROCKS:
			return "attack2"
		G.JUMP:
			return "idle" if _jump_t > 0.0 else "run"
		G.CHARGE:
			return "roar" if _charge_t > _charge_len() - 0.55 else "run"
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
	if on:
		if _wall == null and get_parent() != null and get_parent().get_parent() != null:
			_wall = StaticBody2D.new()
			_wall.collision_layer = 1
			_wall.collision_mask = 0
			var cs := CollisionShape2D.new()
			cs.shape = RectangleShape2D.new()
			(cs.shape as RectangleShape2D).size = Vector2(24, 800)
			_wall.add_child(cs)
			_wall.position = Vector2(-4, 300)
			get_parent().get_parent().add_child.call_deferred(_wall)  # la sala aún está montando sus hijos
	elif _wall != null and is_instance_valid(_wall):
		_wall.queue_free.call_deferred()
		_wall = null


func _die() -> void:
	_lock_room(false)
	for m in _minions:
		if is_instance_valid(m):
			m.queue_free()
	melee_off()
	super._die()
	_grant_water()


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
	if w.has_method("show_toast"):
		w.show_toast("¡Obtuviste el elemento Agua!")
		await get_tree().create_timer(3.2).timeout
		if is_instance_valid(w):
			w.show_toast("Capítulo 1 completado")
