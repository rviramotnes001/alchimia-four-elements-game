@tool
class_name EnemyMandrake
extends Enemy
## Mandrágora emboscadora. Escondida bajo tierra (solo se ve un brote) hasta que te
## acercas; entonces sale de golpe, te persigue y ataca con sus raíces. Si te alejas
## mucho vuelve a enterrarse. Mientras está enterrada no se le puede dañar.
## Se puede PISAR una vez fuera.

const DIR := "res://art/Enemies/Forest/Mandrake/"
const SPRITE_SCALE := 0.75

enum State { HIDDEN, EMERGE, CHASE, ATTACK, RECOVER, BURROW, RETURN }

## Solo se entierra en suelo PLANO: en una pendiente el cuerpo se apoya en una esquina y el brote queda flotando.
const FLAT_HALF_WIDTH := 10.0   # ancho (a cada lado) que debe ser plano
const FLAT_TOLERANCE := 1.0     # desnivel máximo permitido dentro de ese ancho, en px
const SEARCH_RANGE := 240.0     # hasta dónde busca un lugar plano
const SEARCH_STEP := 4.0
const MAX_SLOPE_STEP := 6.0     # cambio de altura máximo entre dos muestras (más = escalón, no se cruza)
const MAX_HEIGHT_DIFF := 100.0  # el lugar plano puede estar más alto o bajo si se llega caminando por una pendiente

@export var trigger_range: float = 60.0
@export var chase_speed: float = 62.0
@export var attack_range: float = 26.0
@export var attack_damage: int = 1
@export var attack_cooldown: float = 0.9
@export var give_up_range: float = 170.0
## Cuadros de "attack" con daño (0-3 = prepara la raíz).
@export var hit_frames := Vector2i(4, 5)

var state: State = State.HIDDEN
var _timer := 0.0
var _atk_cd := 0.0
var _far_time := 0.0
var _flat_target_x := 0.0
var _return_time := 0.0


func _setup() -> void:
	max_health = 3
	body_size = Vector2(16, 28)
	contact_damage = 1
	stompable = true
	drop_chance = 0.7
	drop_weight_coin = 3.0
	drop_weight_food = 3.0
	drop_weight_essence = 4.0
	sprite_faces = 1
	facing = -1


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		_settle_on_flat.call_deferred()


## Al aparecer en la sala: si quedó en una pendiente o en un borde, se mueve al lugar plano más cercano.
func _settle_on_flat() -> void:
	# F6 sobre una sala cambia de escena justo al arrancar: si ya nos sacaron del árbol, no hacer nada.
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	if _is_flat_at(global_position.x):
		return
	var x := _nearest_flat_x()
	if is_nan(x):
		push_warning("Mandrágora '%s' en terreno inclinado y sin suelo plano cerca." % name)
		return
	push_warning("Mandrágora '%s' estaba en una pendiente: se movió %d px a suelo plano." % [name, int(x - global_position.x)])
	global_position = Vector2(x, _ground_y_at(x))
	velocity = Vector2.ZERO
	_home_x = x


## Altura del suelo en la columna x (INF si no hay suelo cerca de los pies).
func _ground_y_at(x: float) -> float:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
			Vector2(x, global_position.y - 28.0), Vector2(x, global_position.y + 40.0), 1)
	var hit := space.intersect_ray(query)
	return hit.position.y if hit else INF


func _is_flat_at(x: float) -> bool:
	var lo := INF
	var hi := -INF
	for dx in [-FLAT_HALF_WIDTH, 0.0, FLAT_HALF_WIDTH]:
		var y := _ground_y_at(x + dx)
		if is_inf(y):
			return false
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo <= FLAT_TOLERANCE


## Lugar plano más cercano (a pie, sin cruzar escalones ni huecos). NAN si no hay.
func _nearest_flat_x() -> float:
	var feet := global_position.y
	var prev := {1: _ground_y_at(global_position.x), -1: _ground_y_at(global_position.x)}
	var blocked := {1: false, -1: false}
	var d := 0.0
	while d <= SEARCH_RANGE:
		for sign in [1, -1]:
			if blocked[sign]:
				continue
			var x: float = global_position.x + d * sign
			var y := _ground_y_at(x)
			if is_inf(y) or absf(y - prev[sign]) > MAX_SLOPE_STEP:
				blocked[sign] = true
				continue
			prev[sign] = y
			if _is_flat_at(x) and absf(y - feet) <= MAX_HEIGHT_DIFF:
				return x
		if blocked[1] and blocked[-1]:
			break
		d += SEARCH_STEP
	return NAN


func _start_burrow() -> void:
	velocity.x = 0.0
	_set_hidden(true)  # deja de ser dañable mientras se entierra
	state = State.BURROW
	_sprite.play_backwards("show")


func _make_frames() -> SpriteFrames:
	var sf := Enemy.new_frames()
	_add_anim(sf, "idle", "idle", 6, 6.0, true)
	_add_anim(sf, "show", "show", 5, 10.0, false)
	_add_anim(sf, "run", "walk", 6, 10.0, true)
	_add_anim(sf, "attack", "attack", 7, 11.0, false)
	_add_anim(sf, "hurt", "hurt", 3, 10.0, false)
	_add_anim(sf, "die", "die", 8, 10.0, false)
	return sf


func _add_anim(sf: SpriteFrames, anim: String, folder: String, n: int, fps: float, loop: bool) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for i in n:
		sf.add_frame(anim, load("%s%s/mandrake_%s_%02d.png" % [DIR, folder, folder, i]))


func _sprite_anchor() -> Vector2:
	return Vector2(32, 43)  # pies en la base del cuerpo (lienzo 64x48, escala 0.75)


func _ground_sink() -> float:
	return GROUND_SINK


func _sprite_scale() -> float:
	return SPRITE_SCALE


func _build_body() -> void:
	super._build_body()
	build_melee(attack_range, 22.0)
	if not Engine.is_editor_hint():
		_set_hidden(true)
	elif _sprite:
		_sprite.animation = "show"
		_sprite.frame = 0  # en el editor se ve el brote


## Escondida: solo se ve el brote, sin daño ni colisión con ataques.
func _set_hidden(h: bool) -> void:
	contact.set_deferred("monitoring", not h)
	hurtbox.set_deferred("monitorable", not h)
	if h and _sprite:
		_sprite.animation = "show"
		_sprite.frame = 0
		_sprite.pause()


func _think(delta: float) -> void:
	_atk_cd = maxf(_atk_cd - delta, 0.0)
	match state:
		State.HIDDEN:
			velocity.x = 0.0
			if player and absf(dx_to_player()) < trigger_range and absf(dy_to_player()) < 30.0:
				state = State.EMERGE
				warn_sound(&"mandrake_dig", 0.0)  # la tierra se mueve antes de que salga
				facing = 1 if dx_to_player() >= 0.0 else -1
				_sprite.play("show")
		State.EMERGE:
			velocity.x = 0.0
			if not _sprite.is_playing():
				_set_hidden(false)
				state = State.CHASE
				_far_time = 0.0
		State.CHASE:
			facing = 1 if dx_to_player() >= 0.0 else -1
			if absf(dx_to_player()) > give_up_range or absf(dy_to_player()) > 50.0:
				_far_time += delta
			else:
				_far_time = 0.0
			if _far_time > 2.0:
				if _is_flat_at(global_position.x):
					_start_burrow()
				else:
					# No se entierra en una pendiente: camina hasta el suelo plano más cercano.
					var target := _nearest_flat_x()
					if is_nan(target):
						_far_time = 1.5  # reintenta en medio segundo
					else:
						_flat_target_x = target
						_return_time = 0.0
						state = State.RETURN
			elif _atk_cd <= 0.0 and absf(dx_to_player()) < attack_range and absf(dy_to_player()) < 26.0:
				state = State.ATTACK
				velocity.x = 0.0
				_sprite.play("attack")
				_atk_cd = attack_cooldown
			elif is_on_floor() and (is_on_wall() or not ground_ahead(6.0)):
				velocity.x = 0.0
			else:
				velocity.x = facing * chase_speed
		State.ATTACK:
			velocity.x = 0.0
			var f := _sprite.frame
			melee_tick(f >= hit_frames.x and f <= hit_frames.y, attack_damage)
			if not _sprite.is_playing():
				melee_off()
				state = State.RECOVER
				_timer = 0.4
		State.RECOVER:
			velocity.x = 0.0
			_timer -= delta
			if _timer <= 0.0:
				state = State.CHASE
		State.RETURN:
			_return_time += delta
			facing = 1 if _flat_target_x >= global_position.x else -1
			if player and absf(dx_to_player()) < trigger_range and absf(dy_to_player()) < 30.0:
				state = State.CHASE  # el jugador volvió: sigue la pelea
				_far_time = 0.0
			elif absf(_flat_target_x - global_position.x) < 2.0:
				if _is_flat_at(global_position.x):
					_start_burrow()
				else:
					state = State.CHASE
					_far_time = 1.5
			elif _return_time > 4.0 or (is_on_floor() and is_on_wall()):
				state = State.CHASE  # se atoró: vuelve a intentarlo desde la persecución
				_far_time = 1.5
			else:
				velocity.x = facing * chase_speed
		State.BURROW:
			velocity.x = 0.0
			if not _sprite.is_playing():
				state = State.HIDDEN
				_set_hidden(true)


func _pick_anim() -> String:
	match state:
		State.HIDDEN, State.EMERGE, State.BURROW, State.ATTACK:
			return _sprite.animation  # estos estados controlan su propia animación
		State.CHASE, State.RETURN:
			return "run" if absf(velocity.x) > 1.0 else "idle"
	return "idle"


func _on_hurt() -> void:
	melee_off()
	if state == State.ATTACK:
		state = State.RECOVER
		_timer = 0.3
