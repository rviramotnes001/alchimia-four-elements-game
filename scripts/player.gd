class_name Player
extends CharacterBody2D
## Erek: movimiento de plataformas + ataque con espada.
## El origen del nodo está en los PIES del personaje (centro).
## Todos los números de "sensación" están en @export para ajustarlos en el Inspector.

signal attack_started
signal hurt_started
signal died
signal health_changed(current: int, maximum: int)
signal coins_changed(amount: int)
signal essences_changed(total: int)
signal weapon_changed(weapon: int)
signal arrows_changed(current: int, maximum: int)
signal arrows_empty
signal consumables_changed

enum State { NORMAL, ATTACK, HURT, DEAD, USE }
enum Weapon { SWORD, BOW }

@export_group("Movimiento")
@export var run_speed: float = 130.0
@export var ground_accel: float = 1400.0
@export var ground_friction: float = 1800.0
@export var air_accel: float = 1000.0
@export var air_friction: float = 500.0

@export_group("Salto")
@export var jump_velocity: float = -320.0
@export var gravity_up: float = 900.0
@export var gravity_down: float = 1250.0
@export var max_fall_speed: float = 380.0
@export var jump_cut: float = 0.45
@export var coyote_time: float = 0.09
@export var jump_buffer_time: float = 0.1

@export_group("Dash")
@export var dash_speed: float = 330.0   # velocidad inicial; baja suave hasta la de carrera
@export var dash_time: float = 0.28
@export var dash_cooldown: float = 0.5
@export var dash_afterimage: bool = true

@export_group("Ataque")
@export var attack_move_factor: float = 0.35
@export var attack_cooldown: float = 0.08
@export var attack_damage: int = 1
## Cuadros de la animación "attack" (vieja, sin usar con espada) en los que la espada hace daño.
@export var attack_active_frames: Vector2i = Vector2i(4, 8)
## Pausa breve al conectar un golpe (segundos). 0 la desactiva.
@export var hitstop: float = 0.06

@export_group("Arco")
@export var arrow_scene: PackedScene = preload("res://scenes/arrow.tscn")
@export var arrow_damage: int = 1
## Cuadro de "bow_attack" (y de "bow_attack_air") en el que sale la flecha.
@export var bow_release_frame: int = 5
@export var bow_release_frame_air: int = 4
## Al disparar el arco en el suelo el personaje se planta (0 = no se mueve).
@export var bow_ground_move_factor: float = 0.0
## Al disparar en el aire la gravedad se reduce para apuntar (1 = normal).
@export var bow_air_gravity_scale: float = 0.25
@export var bow_muzzle: Vector2 = Vector2(15.0, -17.0)
## Mantener el ataque con el arco: tensa (carga) y se apunta con arriba/abajo. Al soltar sale la flecha.
@export var bow_charge_time: float = 0.7
@export var arrow_speed_min: float = 230.0
@export var arrow_speed_max: float = 330.0
## Píxeles que la flecha vuela recta antes de caer: toque rápido / carga completa.
@export var arrow_range_min: float = 364.0
@export var arrow_range_max: float = 560.0
## Segundos que hay que mantener el ataque para empezar a apuntar (menos = toque rápido, siempre recto al frente).
@export var aim_hold_time: float = 0.15
@export var aim_up_limit_deg: float = 70.0
@export var aim_down_limit_deg: float = 40.0
@export var aim_turn_deg: float = 120.0  # grados por segundo al mantener arriba/abajo
@export var water_jet_scene: PackedScene = preload("res://scenes/water_jet.tscn")
## Fuerza extra del empujón del golpe de espada de agua.
@export var water_sword_push: float = 150.0

@export_group("Agua")
@export var swim_speed_factor: float = 0.6
## Velocidad a la que se hunde sin nadar.
@export var swim_sink_speed: float = 35.0
@export var swim_drag: float = 500.0
## Impulso hacia arriba de cada brazada (botón de salto).
@export var swim_stroke_velocity: float = -130.0
@export var swim_dive_speed: float = 90.0
## Segundos de aire bajo el agua si NO se tiene Respiración acuática.
@export var max_oxygen: float = 6.0
@export var oxygen_regen: float = 6.0
@export var drown_damage: int = 1

@export_group("Vida")
## En MEDIOS corazones: 6 = 3 corazones.
## Vida en puntos (100). Los daños y curas del resto del juego siguen en "medios corazones" y se multiplican por HP_UNIT.
const HP_UNIT := 10
@export var max_health: int = 100
@export var respawn_delay: float = 1.5
## Si es true el jugador reaparece solo al morir (escenas de prueba). World lo pone en false y se encarga él.
var auto_respawn := true

@export_group("Daño")
@export var hurt_time: float = 0.4
@export var knockback: Vector2 = Vector2(110.0, -150.0)
@export var invulnerable_time: float = 1.0

var state: State = State.NORMAL
var _dash_t := 0.0       # >0 mientras dura el dash (con invulnerabilidad)
var _dash_cd := 0.0
var _dash_dir := 1
var _dash_ghost := 0.0
var _air_dash_used := false
var weapon: Weapon = Weapon.SWORD
var facing: int = 1
var _arrow_fired := false
var _water_zone: WaterZone = null
## Lo que hay al alcance para interactuar con E (lo asignan los puntos de riego, NPCs, etc.).
var interactable: Node = null
var oxygen: float = 0.0
## Elemento del golpe/flecha/poder en curso (Elements.NONE = normal).
var _swing_element: int = Elements.NONE
var _cast_element: int = Elements.NONE

var _coyote := 0.0
## Último punto firme donde estuvo el jugador (para dejar la bolsa de monedas ahí si muere cayendo a un foso).
var last_safe_position := Vector2.ZERO
var death_by_fall := false
var _jump_buffer := 0.0
var _attack_cd := 0.0
var _hurt_timer := 0.0
var _invulnerable := 0.0
var _land_timer := 0.0
var _was_on_floor := true
var _prev_vy := 0.0

var health: int = 0
var _spawn_position := Vector2.ZERO
var _hit_targets: Array[Node] = []

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/Sprite
@onready var sword_hitbox: Area2D = $SwordHitbox
@onready var elemental: ElementalPower = $Elemental
@onready var oxygen_meter: OxygenMeter = $OxygenMeter


func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)
	PlayerSwim.apply(self)
	PlayerCombo.apply(self)
	_add_dash_animation()
	sprite.frame_changed.connect(_on_frame_changed)
	sword_hitbox.area_entered.connect(_on_sword_hit)
	elemental.power_used.connect(_on_power_used)
	add_to_group("player")
	add_child(PlayerDust.new())
	health = max_health
	oxygen = max_oxygen
	_spawn_position = global_position
	sprite.play("idle")
	# Contorno oscuro de 1 px, igual que los enemigos: Erek se lee sobre cualquier fondo (sobre todo en D y E).
	if sprite.material == null:
		sprite.material = Enemy.outline_material(1.0)
	health_changed.emit(health, max_health)
	weapon_changed.emit(weapon)


## Sin control (diálogos): no se mueve ni actúa, pero el mundo sigue vivo.
var input_locked := false
## Meta de una caminata automática (cinemáticas); NAN = ninguna. Solo avanza mientras Erek está sin control.
var auto_walk_x := NAN


## Camina solo hasta la posición x (el jugador debe estar sin control, p. ej. World.begin_talk). Espera a llegar.
func walk_to(x: float, timeout := 8.0) -> void:
	auto_walk_x = x
	var t := 0.0
	while not is_nan(auto_walk_x) and t < timeout:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	auto_walk_x = NAN
## Animación fija mientras dure un momento especial (p. ej. &"item_get"); vacía = animación normal.
var pose: StringName = &""


## Erek está quieto sin control: diálogo, la cámara enseñando una puerta, o levantando un objeto importante.
## Mientras tanto los enemigos esperan y no le hacen daño.
func is_frozen() -> bool:
	if input_locked:
		return true
	var cam := PixelCamera.current(self) if is_inside_tree() else null
	return cam != null and cam.is_showing()


func _physics_process(delta: float) -> void:
	# Pendientes de 45° suaves: límite por encima de 45° y pegado al suelo al bajar.
	floor_max_angle = deg_to_rad(50.0)
	floor_snap_length = 18.0
	floor_constant_speed = true
	_attack_cd = maxf(_attack_cd - delta, 0.0)
	_dash_cd = maxf(_dash_cd - delta, 0.0)
	_land_timer = maxf(_land_timer - delta, 0.0)
	_update_invulnerability(delta)
	_update_oxygen(delta)
	_update_aim(delta)

	match state:
		State.NORMAL, State.ATTACK:
			if is_frozen():
				_apply_gravity(delta)  # diálogo: sin control, se queda quieto en idle
				if not is_nan(auto_walk_x):
					# Cinemática: camina solo hasta auto_walk_x (ver walk_to).
					var dx := auto_walk_x - global_position.x
					if absf(dx) < 3.0:
						auto_walk_x = NAN
						velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
					else:
						facing = 1 if dx > 0.0 else -1
						velocity.x = move_toward(velocity.x, signf(dx) * run_speed * 0.6, ground_accel * delta)
				else:
					velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
			else:
				_move(delta)
		State.HURT:
			_hurt_timer -= delta
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
			if _hurt_timer <= 0.0:
				state = State.NORMAL
		State.DEAD:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
		State.USE:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, ground_friction * delta)
			_use_tick(delta)

	_update_usable()
	_prev_vy = velocity.y
	_try_step_up(delta)
	var was_floor := _grounded()
	move_and_slide()
	_stick_to_slope(was_floor)
	_snap_on_slope()
	_detect_landing()
	_update_animation()


# ---------------------------------------------------------------- Movimiento

## Escalón automático: el suelo plano tiene la colisión hundida unos px y las pendientes de 45°
## empiezan al ras del tile, lo que deja un escalón de ~5 px. Si algo bloquea el avance a esa altura
## y arriba hay espacio, el jugador sube solo.
const STEP_HEIGHT := 6.0


## Suelo "pegado": al bajar una pendiente la caja queda unos px en el aire y Godot pierde el suelo (el
## personaje caía a escalones y la animación pasaba a "caer"). Si el suelo está justo debajo, se baja el
## cuerpo y se cuenta como en el suelo.
var _stuck := false
var _floor_n := Vector2.UP


func _grounded() -> bool:
	return is_on_floor() or _stuck


func _stick_to_slope(was_floor: bool) -> void:
	_stuck = false
	if is_on_floor():
		_floor_n = get_floor_normal()
		return
	if not was_floor or velocity.y < 0.0:
		return
	var col := KinematicCollision2D.new()
	if test_move(global_transform, Vector2(0.0, 18.0), col) and col.get_normal().y < -0.5:
		global_position.y += col.get_travel().y
		velocity.y = 0.0
		_floor_n = col.get_normal()
		_stuck = true


## En pendientes el movimiento sale en fracciones de píxel; con el snap de píxel de Godot, x e y se
## redondean en fotogramas distintos y el sprite "tiembla". Aquí se alinea x a un píxel entero y se
## ajusta y sobre la misma pendiente, así el sprite sube y baja en una escalera limpia de 45°.
func _snap_on_slope() -> void:
	var on_slope := _grounded() and absf(_floor_n.x) >= 0.05
	if not on_slope:
		return
	var n := _floor_n
	if absf(n.y) < 0.1:
		return
	var rx := roundf(global_position.x)
	var dy := -n.x * (rx - global_position.x) / n.y
	global_position = Vector2(rx, floorf(global_position.y + dy))


func _try_step_up(delta: float) -> void:
	if not _grounded() or velocity.y < 0.0 or absf(velocity.x) < 1.0:
		return
	# En pendientes no hace falta (la colisión es continua) y provocaba saltitos.
	if absf(_floor_n.x) > 0.05:
		return
	var motion := Vector2(velocity.x * delta, 0.0)
	var hit := KinematicCollision2D.new()
	if not test_move(global_transform, motion, hit):
		return
	# Solo escalones: una pendiente (normal inclinada) la resuelve move_and_slide sin saltos.
	if absf(hit.get_normal().y) > 0.3:
		return
	var raised := global_transform.translated(Vector2(0.0, -STEP_HEIGHT))
	if test_move(global_transform, Vector2(0.0, -STEP_HEIGHT)) or test_move(raised, motion):
		return
	global_position.y -= STEP_HEIGHT


func _move(delta: float) -> void:
	var on_floor := _grounded()
	if is_on_floor():
		last_safe_position = global_position
	var swimming := is_swimming()
	if on_floor:
		_air_dash_used = false
	if _dash_tick(delta, on_floor, swimming):
		return
	_apply_gravity(delta)

	# En el agua pero con el cuerpo fuera de la superficie se puede saltar para salir.
	if on_floor or (_water_zone != null and not swimming):
		_coyote = coyote_time
	else:
		_coyote -= delta

	# Salto: buffer + coyote time
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = jump_buffer_time
	else:
		_jump_buffer -= delta
	if swimming:
		_swim_input(delta)
		_jump_buffer = 0.0
	elif _jump_buffer > 0.0 and _coyote > 0.0 and not _aiming:
		velocity.y = jump_velocity
		_jump_buffer = 0.0
		_coyote = 0.0
		AudioManager.play_sfx(&"jump", -7.0, 0.04)
	# Soltar el botón antes corta el salto (altura variable)
	if not swimming and Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut

	# Dirección horizontal
	var dir := Input.get_axis("move_left", "move_right")
	var factor := attack_move_factor if state == State.ATTACK else 1.0
	if state == State.ATTACK and sprite.animation == "bow_attack":
		factor = bow_ground_move_factor
	if swimming:
		factor *= swim_speed_factor
	if dir != 0.0:
		if state == State.NORMAL:
			facing = 1 if dir > 0.0 else -1
		var accel := ground_accel if on_floor else air_accel
		velocity.x = move_toward(velocity.x, dir * run_speed * factor, accel * delta)
	else:
		var fric := ground_friction if on_floor else air_friction
		velocity.x = move_toward(velocity.x, 0.0, fric * delta)

	# Interactuar (E): primero lo que tiene su propia zona (cofres, estelas...), si no, la pieza de puzzle más cercana.
	if state == State.NORMAL and Input.is_action_just_pressed("interact"):
		if interactable != null and interactable.has_method("interact"):
			interactable.interact(self)
		elif _usable != null and on_floor and not swimming:
			_start_use(_usable)

	# Usar el consumible equipado (Q / cruceta arriba)
	if state == State.NORMAL and Input.is_action_just_pressed("use_item") and equipped_consumable != "":
		if not use_consumable(equipped_consumable):
			var w := get_tree().get_first_node_in_group("world")
			if w != null and w.has_method("say"):
				w.say(tr("SAY_FULL_HEALTH"))

	# Cambiar de arma (espada <-> arco)
	if state == State.NORMAL and Input.is_action_just_pressed("weapon_swap"):
		weapon = Weapon.BOW if weapon == Weapon.SWORD else Weapon.SWORD
		weapon_changed.emit(weapon)
		AudioManager.play_sfx(&"weapon_swap", -4.0)

	# Ataque
	if state == State.ATTACK and weapon == Weapon.SWORD and _combo_step < PlayerCombo.SWINGS.size() - 1 \
			and Input.is_action_just_pressed("attack"):
		_combo_queued = true  # siguiente golpe del combo
	if state == State.NORMAL and _attack_cd <= 0.0 and Input.is_action_just_pressed("attack"):
		if weapon == Weapon.BOW and arrows <= 0:
			_attack_cd = 0.3
			arrows_empty.emit()
		else:
			_start_attack()


## Dash (L / botón RB): impulso horizontal corto con invulnerabilidad. En el aire solo uno hasta tocar suelo.
## Devuelve true mientras dura (el resto del movimiento se salta).
func _dash_tick(delta: float, on_floor: bool, swimming: bool) -> bool:
	if _dash_t <= 0.0:
		if state == State.NORMAL and not swimming and _dash_cd <= 0.0 and Input.is_action_just_pressed("dash") \
				and (on_floor or not _air_dash_used):
			var d := Input.get_axis("move_left", "move_right")
			_dash_dir = int(signf(d)) if d != 0.0 else facing
			facing = _dash_dir
			_dash_t = dash_time
			_dash_cd = dash_cooldown
			_dash_ghost = 0.0
			if not on_floor:
				_air_dash_used = true
			AudioManager.play_sfx_or(&"dash_whoosh", -10.0, &"jump", -3.0, 0.1)
		else:
			return false
	_dash_t -= delta
	# Arranca fuerte y se frena suave (ease-out) hasta la velocidad de carrera, sin tirón al terminar.
	var k := clampf(_dash_t / dash_time, 0.0, 1.0)
	velocity.x = _dash_dir * lerpf(run_speed, dash_speed, k * k)
	if not on_floor:
		velocity.y = 0.0
	_dash_ghost -= delta
	if _dash_ghost <= 0.0:
		_dash_ghost = 0.035
		_spawn_afterimage()
	return true


## Animación "dash" (Pixellab, opción B, 6 cuadros): se reproduce una vez durante el impulso.
func _add_dash_animation() -> void:
	var sf: SpriteFrames = sprite.sprite_frames
	if sf.has_animation(&"dash"):
		return
	sf.add_animation(&"dash")
	sf.set_animation_speed(&"dash", 14.0)
	sf.set_animation_loop(&"dash", false)
	# Se saltan los cuadros 2 y 3 (la pose más agachada) para que no se agache tanto.
	for i in [0, 1, 4, 5]:
		sf.add_frame(&"dash", load("res://art/Player/dash/dash_%02d.png" % i))


func _spawn_afterimage() -> void:
	if not dash_afterimage:
		return
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null or get_parent() == null:
		return
	var g := Sprite2D.new()
	g.texture = tex
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.centered = sprite.centered
	g.offset = sprite.offset
	g.flip_h = sprite.flip_h
	g.global_transform = sprite.global_transform  # copia exacta (con scale/global_scale la mitad izquierda salía volteada)
	g.modulate = Color(0.55, 0.85, 1.0, 0.55)
	g.z_index = z_index - 1
	get_parent().add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.25)
	tw.tween_callback(g.queue_free)


## Nadar: brazada con el botón de salto, bajar con abajo (S / flecha abajo).
func _swim_input(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		velocity.y = swim_stroke_velocity
		AudioManager.play_sfx(&"swim", -12.0, 0.08)
	elif Input.is_action_pressed("move_down"):
		velocity.y = move_toward(velocity.y, swim_dive_speed, 900.0 * delta)


func enter_water(zone: WaterZone) -> void:
	if _water_zone == null:
		AudioManager.play_sfx(&"splash_in", -10.0, 0.08)
	_water_zone = zone


func exit_water(zone: WaterZone) -> void:
	if _water_zone == zone:
		_water_zone = null
		AudioManager.play_sfx(&"splash_out", -10.0, 0.08)


## Con el cuerpo (centro) bajo la superficie del agua.
func is_swimming() -> bool:
	return _water_zone != null and global_position.y - 14.0 > _water_zone.surface_y()


## Con la cabeza bajo la superficie: aquí se gasta el aire.
func is_head_underwater() -> bool:
	return _water_zone != null and global_position.y - 26.0 > _water_zone.surface_y()


func _update_oxygen(delta: float) -> void:
	if state == State.DEAD:
		return
	if is_head_underwater() and not elemental.water_breathing_active():
		oxygen = maxf(oxygen - delta, 0.0)
		if oxygen <= 0.0:
			take_hit(global_position.x, drown_damage, false)
	else:
		oxygen = minf(oxygen + oxygen_regen * delta, max_oxygen)
	oxygen_meter.set_ratio(oxygen / max_oxygen)


func _apply_gravity(delta: float) -> void:
	if is_swimming():
		velocity.y = move_toward(velocity.y, swim_sink_speed, swim_drag * delta)
		return
	if _grounded():
		return
	var g := gravity_up if velocity.y < 0.0 else gravity_down
	if state == State.ATTACK and sprite.animation == "bow_attack_air":
		g *= bow_air_gravity_scale
	velocity.y = minf(velocity.y + g * delta, max_fall_speed)


## Sonido de paso según el suelo: tiles de pasto (fuentes 0 y 1 del tileset) = pasto; el resto = piedra.
func _step_sound() -> StringName:
	if _water_zone != null:
		return &"step_water"
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var layer := col.get_collider() as TileMapLayer
		if layer == null:
			continue
		var cell := layer.local_to_map(layer.to_local(col.get_position() - col.get_normal() * 2.0))
		var src := layer.get_cell_source_id(cell)
		if src == 0 or src == 1:
			return &"step_grass"
		if src >= 0:
			return &"step_stone"
	return &"step_stone"


func _detect_landing() -> void:
	var on_floor := _grounded()
	if on_floor and not _was_on_floor and _prev_vy > 220.0 and state == State.NORMAL:
		_land_timer = 0.12
		if _water_zone == null:
			AudioManager.play_sfx(&"land", clampf((_prev_vy - 220.0) / 400.0, 0.0, 1.0) * 5.0 - 21.0, 0.05)
	_was_on_floor = on_floor


# -------------------------------------------------------------------- Ataque

var _combo_queued := false
var _combo_step := 0   # 0..2: golpe actual del combo de espada
var _swing_damage := 1


func _start_attack(step: int = 0) -> void:
	_combo_queued = false
	_combo_step = step
	state = State.ATTACK
	_hit_targets.clear()
	_arrow_fired = false
	_cast_element = Elements.NONE
	_swing_element = Elements.NONE
	if weapon == Weapon.BOW:
		sprite.play("bow_attack" if _grounded() else "bow_attack_air")
		AudioManager.play_sfx(&"bow_draw", -8.0, 0.04)
		_aiming = true
		_charge = 0.0
		_aim_angle = 0.0
	else:
		# Espada elemental: gasta un poco de energía si hay elemento activo.
		_swing_element = elemental.try_weapon_element(elemental.weapon_cost_sword)
		_tint_weapon(_swing_element)
		var sw: Dictionary = PlayerCombo.SWINGS[step]
		_swing_damage = attack_damage * int(sw["damage"])
		var shape := sword_hitbox.get_node("CollisionShape2D") as CollisionShape2D
		(shape.shape as RectangleShape2D).size = sw["hit_size"]
		shape.position = Vector2(float(sw["hit_x"]) - 14.0, sw["hit_y"])
		sprite.play(sw["anim"])
		AudioManager.play_sfx(&"sword_swing", 0.0, 0.06)
	attack_started.emit()


## Poder elemental (K): reutiliza la animación del arco y suelta el proyectil en el cuadro de disparo.
func _start_cast(element: int) -> void:
	state = State.ATTACK
	_hit_targets.clear()
	_arrow_fired = false
	_swing_element = Elements.NONE
	_cast_element = element
	if _grounded() and sprite.sprite_frames.has_animation(&"cast"):
		sprite.play(&"cast")  # empuja con la palma; el poder sale en CAST_RELEASE_FRAME
	else:
		sprite.play("bow_attack" if _grounded() else "bow_attack_air")
	attack_started.emit()


var _tint_tween: Tween


func _tint_weapon(element: int) -> void:
	if _tint_tween != null:
		_tint_tween.kill()
		_tint_tween = null
	sprite.self_modulate = Color.WHITE if element == Elements.NONE \
		else Elements.primary(element).lerp(Color.WHITE, 0.55)


func _on_animation_finished() -> void:
	if state == State.ATTACK and (sprite.animation in PlayerCombo.anims() \
			or sprite.animation in ["bow_attack", "bow_attack_air", "cast"]):
		if _combo_queued and sprite.animation in PlayerCombo.anims() and _combo_step < PlayerCombo.SWINGS.size() - 1:
			_start_attack(_combo_step + 1)
		else:
			var was_swing: bool = sprite.animation in PlayerCombo.anims()
			var tr := PlayerCombo.transition_anim(_combo_step)
			_end_attack()
			if was_swing and sprite.sprite_frames.has_animation(tr):
				sprite.play(tr)


func _fire_arrow() -> void:
	_arrow_fired = true
	var spawn_pos := global_position + Vector2(bow_muzzle.x * facing, bow_muzzle.y)
	if _cast_element == Elements.Type.WATER:
		var jet: WaterJet = water_jet_scene.instantiate()
		jet.direction = facing
		jet.global_position = spawn_pos
		get_parent().add_child(jet)
		return
	arrows -= 1
	arrows_changed.emit(arrows, max_arrows)
	AudioManager.play_sfx(&"arrow_shoot", -8.0, 0.05)
	var arrow: Arrow = arrow_scene.instantiate()
	arrow.direction = facing
	if _cast_element == Elements.NONE:
		var aim := Vector2(cos(_aim_angle) * facing, sin(_aim_angle))
		arrow.velocity = aim * lerpf(arrow_speed_min, arrow_speed_max, _charge)
		arrow.max_range = lerpf(arrow_range_min, arrow_range_max, _charge)
	arrow.origin = global_position + Vector2(0, bow_muzzle.y)
	_aiming = false
	_charge = 0.0
	_aim_angle = 0.0
	if _aim_guide:
		_aim_guide.visible = false
	arrow.damage = arrow_damage
	arrow.element = elemental.try_weapon_element(elemental.weapon_cost_arrow)
	arrow.global_position = spawn_pos
	get_parent().add_child(arrow)


func _end_attack() -> void:
	state = State.NORMAL
	_aiming = false
	visual.rotation = 0.0
	if _aim_guide:
		_aim_guide.visible = false
	_combo_step = 0
	_combo_queued = false
	_attack_cd = attack_cooldown
	_swing_element = Elements.NONE
	_cast_element = Elements.NONE
	if sprite.self_modulate != Color.WHITE and sprite.animation in PlayerCombo.anims():
		# El tinte del elemento se desvanece durante la transición en vez de cortarse de golpe.
		_tint_tween = create_tween()
		_tint_tween.tween_property(sprite, "self_modulate", Color.WHITE, 0.2)
	else:
		_tint_weapon(Elements.NONE)
	sword_hitbox.set_deferred("monitoring", false)


## El hitbox solo está activo durante los cuadros del golpe.
func _on_frame_changed() -> void:
	# Pasos: cuadros de apoyo de la carrera (8 cuadros: Erek HD pisa en el 2 y el 6; el viejo en el 1 y el 5).
	var step_frames := [2, 6] if PlayerCombo.HD else [1, 5]
	if sprite.animation == "run" and state == State.NORMAL and is_on_floor() and sprite.frame in step_frames:
		var step_id := _step_sound()
		AudioManager.play_sfx(step_id, -26.0 if step_id == &"step_water" else 4.0, 0.1)
	if state == State.ATTACK and not _arrow_fired:
		if (sprite.animation == "bow_attack" and sprite.frame >= bow_release_frame) \
				or (sprite.animation == "bow_attack_air" and sprite.frame >= bow_release_frame_air) \
				or (sprite.animation == "cast" and sprite.frame >= CAST_RELEASE_FRAME):
			_fire_arrow()
	if not sprite.animation in PlayerCombo.anims() or state != State.ATTACK:
		return
	var sw: Dictionary = PlayerCombo.SWINGS[_combo_step]
	var frames: Vector2i = PlayerCombo.active_frames(_combo_step)
	# Si ya se pidió el siguiente golpe, se corta la recuperación y se encadena de inmediato.
	if _combo_queued and sprite.frame > frames.y and _combo_step < PlayerCombo.SWINGS.size() - 1:
		_start_attack(_combo_step + 1)
		return
	if sprite.frame == frames.x:
		velocity.x = facing * float(sw["lunge"])  # impulso hacia el enemigo al conectar el tajo
	var active := sprite.frame >= frames.x and sprite.frame <= frames.y
	sword_hitbox.set_deferred("monitoring", active)


func _on_sword_hit(area: Area2D) -> void:
	var target := area.get_parent()
	if target == null or target in _hit_targets:
		return
	if Usable.is_hit_blocked(target):
		return  # las piezas de puzzle se usan con E, no con la espada
	var reacts := target.has_method("on_element_hit") and _swing_element != Elements.NONE
	var plain := target.has_method("on_plain_hit") and _swing_element == Elements.NONE
	if not target.has_method("take_damage") and not reacts and not plain:
		return
	_hit_targets.append(target)
	if target.has_method("take_damage"):
		target.take_damage(_swing_damage if weapon == Weapon.SWORD else attack_damage, global_position.x)
		AudioManager.play_sfx(&"sword_hit", 0.0, 0.05)
		if _combo_step == PlayerCombo.SWINGS.size() - 1:  # golpe final del combo: temblor corto
			var cam := PixelCamera.current(self)
			if cam:
				cam.shake(2.0, 0.12)
		elemental.on_hit_landed()
		_hit_stop()
	if reacts:
		target.on_element_hit(_swing_element, self)
	if plain:
		target.on_plain_hit(self)
	if _swing_element == Elements.Type.WATER and target.has_method("push"):
		target.push(facing, water_sword_push)


## Por ahora solo un destello del color del elemento. El efecto real de cada poder
## (Chorro de agua, etc.) se conecta aquí más adelante.
func _on_power_used(element: int) -> void:
	if element == Elements.Type.WATER and state == State.NORMAL:
		_start_cast(element)
	var tween := create_tween()
	sprite.modulate = Elements.primary(element).lerp(Color.WHITE, 0.4)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.25)


func _hit_stop() -> void:
	if hitstop <= 0.0:
		return
	Engine.time_scale = 0.05
	# Este temporizador ignora el time_scale para poder restaurarlo a tiempo.
	await get_tree().create_timer(hitstop, true, false, true).timeout
	Engine.time_scale = 1.0


# ------------------------------------------------------------ Daño y muerte

## Llamar desde enemigos/trampas. from_x = posición X de quien golpea.
## damage va en MEDIOS corazones: 1 = medio corazón (enemigos y trampas fáciles),
## 2 = un corazón (los difíciles).
func take_hit(from_x: float, damage: int = 1, with_knockback: bool = true) -> void:
	if state == State.DEAD or _invulnerable > 0.0 or _dash_t > 0.0:
		return
	if is_frozen() and with_knockback:
		return  # quieto mirando una puerta, un diálogo o un objeto: nadie le hace daño (el ahogo sí cuenta)
	health = maxi(health - damage * HP_UNIT, 0)
	health_changed.emit(health, max_health)
	var cam := PixelCamera.current(self)
	if cam:
		cam.shake(3.0, 0.2)
	AudioManager.play_sfx(&"player_hurt", -2.0, 0.05) if health > 0 else AudioManager.play_sfx(&"player_die", 6.0)
	if health <= 0:
		die()
		return
	if not with_knockback:
		# Daño por ahogo: sin retroceso, solo invulnerabilidad breve.
		_invulnerable = invulnerable_time
		return
	state = State.HURT
	sword_hitbox.set_deferred("monitoring", false)
	_hurt_timer = hurt_time
	_invulnerable = invulnerable_time
	var away := -1.0 if from_x > global_position.x else 1.0
	velocity = Vector2(knockback.x * away, knockback.y)
	facing = -int(away)
	sprite.play("hurt")
	hurt_started.emit()


## Cartera: monedas y esencias (viajan con el jugador entre salas).
var coins: int = 0
## Flechas: límite que crece con mejoras (tienda). Al descansar en un checkpoint se rellena hasta `rest_arrows`.
var max_arrows: int = 10
var arrows: int = 10
const REST_ARROWS := 5
## Píxeles que se hunde el dibujo en una pendiente de 45°.
const SLOPE_SINK := 3.0
## Esencias por elemento (índice = Elements.Type: agua, tierra, fuego, aire).
var essence_counts: Array[int] = [0, 0, 0, 0, 0]  # agua, tierra, fuego, aire, alquimia (Pickup.ALCHEMY_ESSENCE)
## Consumibles guardados {id: cantidad} y el equipado (se usa con la acción `use_item`).
var consumables: Dictionary = {}
var equipped_consumable := ""


func add_arrows(amount: int) -> bool:
	if arrows >= max_arrows:
		return false
	arrows = mini(arrows + amount, max_arrows)
	arrows_changed.emit(arrows, max_arrows)
	return true


## Descansar / reaparecer: asegura un mínimo de flechas para no quedarse sin arco.
func ensure_min_arrows() -> void:
	if arrows < REST_ARROWS:
		arrows = REST_ARROWS
		arrows_changed.emit(arrows, max_arrows)


## Para la tienda: gasta monedas si alcanzan. Devuelve true si se pudo pagar.
func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	return true


func add_coins(amount: int) -> void:
	coins += amount
	if amount > 0:
		AudioManager.play_sfx(&"coin_pickup", -8.0, 0.04)
	coins_changed.emit(coins)


func add_essence(element: int, amount: int = 1) -> void:
	essence_counts[clampi(element, 0, essence_counts.size() - 1)] += amount
	if amount > 0:
		AudioManager.play_sfx(&"essence_pickup", -7.0, 0.04)
	essences_changed.emit(essences_total())


func essences_total() -> int:
	var t := 0
	for n in essence_counts:
		t += n
	return t


func add_consumable(id: String, amount: int = 1) -> void:
	consumables[id] = int(consumables.get(id, 0)) + amount
	if equipped_consumable == "":
		equipped_consumable = id  # el primero que recoges queda equipado
	consumables_changed.emit()


func equip_consumable(id: String) -> void:
	if int(consumables.get(id, 0)) > 0:
		equipped_consumable = id
		consumables_changed.emit()


## Usa un consumible: true si se gastó uno. Si se agota, el equipado pasa a otro que tengas (o queda vacío).
func use_consumable(id: String) -> bool:
	if state == State.DEAD or int(consumables.get(id, 0)) <= 0 or not ConsumableDB.can_use(id, self):
		return false
	ConsumableDB.apply(id, self)
	consumables[id] = int(consumables[id]) - 1
	if int(consumables[id]) <= 0:
		consumables.erase(id)
		if equipped_consumable == id:
			equipped_consumable = String(consumables.keys()[0]) if not consumables.is_empty() else ""
	consumables_changed.emit()
	return true


## Cura en MEDIOS corazones (1 = medio corazón, 2 = corazón completo).
func heal(half_hearts: int) -> void:
	if state == State.DEAD:
		return
	health = mini(health + half_hearts * HP_UNIT, max_health)
	health_changed.emit(health, max_health)
	AudioManager.play_sfx(&"heal", -2.0)


## Rebote al pisar un enemigo (o un resorte): como una plataforma que te lanza.
## Si mantienes el botón de salto subes más.
func bounce(force: float, force_held: float = -1.0) -> void:
	if state == State.DEAD:
		return
	var f := force_held if force_held > 0.0 and Input.is_action_pressed("jump") else force
	velocity.y = -f
	_coyote = 0.0
	_jump_buffer = 0.0


## Muerte por caída a un foso (KillZone): la bolsa de monedas queda en el último suelo firme, no en el abismo.
func die_falling() -> void:
	if state == State.DEAD:
		return
	death_by_fall = true
	die()


func die() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	_invulnerable = 0.0
	velocity.x = 0.0
	sword_hitbox.set_deferred("monitoring", false)
	sprite.visible = true
	sprite.play("dead")
	died.emit()
	if not auto_respawn:
		return
	await get_tree().create_timer(respawn_delay).timeout
	respawn()


## Reaparece con la vida llena en `_spawn_position` (World lo pone en el último checkpoint).
func respawn() -> void:
	death_by_fall = false
	global_position = _spawn_position
	velocity = Vector2.ZERO
	health = max_health
	oxygen = max_oxygen
	health_changed.emit(health, max_health)
	ensure_min_arrows()
	state = State.NORMAL
	_invulnerable = 1.0
	sprite.play("idle")


func _update_invulnerability(delta: float) -> void:
	if _invulnerable <= 0.0:
		sprite.visible = true
		visual.modulate.a = 1.0
		return
	_invulnerable -= delta
	# Parpadeo mientras es invulnerable: medio transparente, nunca desaparece del todo (antes se perdía de vista).
	visual.modulate.a = 1.0 if (int(_invulnerable * 20.0) % 2 == 0 or state == State.DEAD) else 0.35


# ---------------------------------------------------------------- Animación

func _update_animation() -> void:
	visual.scale.x = float(facing)
	sword_hitbox.position.x = 14.0 * facing
	# En pendientes el cuerpo (con esquinas) queda un poco por encima del suelo bajo los pies:
	# se hunde el dibujo unos píxeles para que los pies toquen la ladera.
	# Se mide el suelo justo bajo los pies: en llano (o en el borde de una cuesta) no se hunde nada.
	var slope_sink := 0.0
	if is_on_floor() and absf(get_floor_normal().x) > 0.2:
		var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -6), global_position + Vector2(0, 10), 1)
		var hit := get_world_2d().direct_space_state.intersect_ray(q)
		if hit:
			slope_sink = clampf(hit.position.y - global_position.y, 0.0, SLOPE_SINK)
	visual.position.y = move_toward(visual.position.y, roundf(slope_sink), 1.0)
	# La animación de muerte es más alta (50 px) y necesita subirse 7 px.
	sprite.offset.y = -7.0 if sprite.animation == "dead" and not (&"dead" in PlayerCombo.hd_anims) else 0.0

	if state != State.NORMAL:
		return
	# Pose fija pedida desde fuera (levantar un objeto importante): manda sobre todo lo demás.
	if pose != &"":
		if sprite.animation != pose and sprite.sprite_frames.has_animation(pose):
			sprite.play(pose)
		return

	var anim := "idle"
	if not _grounded():
		if velocity.y < -40.0:
			anim = "jump"
		elif velocity.y < 60.0:
			anim = "apex"
		else:
			anim = "fall"
	elif _land_timer > 0.0 and absf(velocity.x) < 10.0:
		anim = "land"
	elif absf(velocity.x) <= 12.0 and not is_frozen() and Input.is_action_pressed("move_down") \
			and sprite.sprite_frames.has_animation(&"crouch"):
		anim = "crouch"  # quieto con abajo: se agacha (la cámara también mira hacia abajo); solo dibujo
	elif absf(velocity.x) > 12.0:
		anim = "run"

	# Nota: idle_bow, jump_bow, apex_bow y fall_bow existen en erek_frames.tres
	# pero no se usan (muy pocos cuadros). El arco solo se ve al disparar.

	if is_swimming() and sprite.sprite_frames.has_animation(&"swim"):
		anim = "swim"
	if _dash_t > 0.0:
		anim = "dash" if sprite.sprite_frames.has_animation(&"dash") else "run"
	# Tras un golpe, "transition" guarda la espada y vuelve a la pose idle (se corta si el jugador se mueve).
	if String(sprite.animation).begins_with("transition") and sprite.is_playing() and anim == "idle":
		return
	if sprite.animation != anim:
		sprite.play(anim)


## Linterna: halo cálido alrededor del jugador, más fuerte entre más oscura es la sala.
func set_lantern(darkness: float) -> void:
	var l := get_node_or_null("Lantern") as PointLight2D
	if l == null:
		l = PointLight2D.new()
		l.name = "Lantern"
		l.texture = TreeArt.soft_glow_texture(128)
		l.color = Color(1.0, 0.88, 0.65)
		l.position = Vector2(0, -16)
		add_child(l)
	l.visible = darkness > 0.01
	l.energy = 0.25 + 0.35 * darkness
	l.texture_scale = 2.4 + 1.0 * darkness


# ---------------------------------------------------------------- Usar piezas de puzzle (E)
## Palancas, válvulas, runas, árboles de color y pilares ya NO se activan con la espada (al pelear cerca de un
## puzzle se activaban sin querer): Erek se acerca, pulsa E y hace la animación "use". Las dianas siguen siendo
## solo de flecha. Las piezas se apuntan al grupo "usable" y tienen use(player).

const CAST_RELEASE_FRAME := 3  # cuadro de "cast" con la palma extendida: sale el poder
const USE_REACH_X := 26.0     # distancia horizontal máxima a la pieza (desde los pies)
const USE_REACH_UP := 64.0    # la pieza puede estar hasta aquí por encima de los pies (palanca en la pared)
const USE_REACH_DOWN := 14.0
const USE_TIME := 0.42        # duración de la acción
const USE_HIT_AT := 0.18      # momento en que la pieza reacciona

var _usable: Node2D = null
var _use_target: Node2D = null
var _use_t := 0.0
var _use_done := false


func _update_usable() -> void:
	var best: Node2D = null
	if state == State.NORMAL and interactable == null and not input_locked and _grounded() and not is_swimming():
		var best_d := INF
		for n in get_tree().get_nodes_in_group("usable"):
			var u := n as Node2D
			if u == null or not u.is_visible_in_tree():
				continue
			if u.has_method("can_use") and not u.can_use(self):
				continue
			var d: Vector2 = u.global_position - global_position
			if absf(d.x) > USE_REACH_X or d.y < -USE_REACH_UP or d.y > USE_REACH_DOWN:
				continue
			if absf(d.x) < best_d:
				best_d = absf(d.x)
				best = u
	if best != _usable:
		if _usable != null and is_instance_valid(_usable):
			Usable.show_prompt(_usable, false)
		_usable = best
	if _usable != null:
		Usable.show_prompt(_usable, true)


## Gesto de mano (animación "interact") para lo que se toca o acciona con la mano: cofres, piedras de ofrenda...
## Lo que se lee o se examina (letreros, placas, puertas) no lo usa: ahí Erek solo se queda quieto.
func hand_gesture(target: Node2D) -> void:
	if state == State.NORMAL and _grounded() and not is_swimming():
		_start_use(target)


func _start_use(target: Node2D) -> void:
	state = State.USE
	_use_target = target
	_use_t = 0.0
	_use_done = false
	Usable.show_prompt(target, false)
	if absf(target.global_position.x - global_position.x) > 2.0:
		facing = 1 if target.global_position.x > global_position.x else -1
	visual.scale.x = float(facing)
	if sprite.sprite_frames.has_animation(&"interact"):
		sprite.play(&"interact")
	else:
		# Sin arte todavía: pose de reposo y un pequeño impulso del cuerpo hacia la pieza.
		sprite.play(&"idle")
		var tw := create_tween()
		tw.tween_property(sprite, "offset:x", 3.0, 0.1)
		tw.tween_interval(0.12)
		tw.tween_property(sprite, "offset:x", 0.0, 0.16)


func _use_tick(delta: float) -> void:
	_use_t += delta
	if not _use_done and _use_t >= USE_HIT_AT:
		_use_done = true
		if _use_target != null and is_instance_valid(_use_target) and _use_target.has_method("use"):
			_use_target.use(self)
	if _use_t >= USE_TIME:
		state = State.NORMAL
		_use_target = null
		sprite.offset.x = 0.0


## Lo que Erek dice en voz alta (globo sobre su cabeza).
func say(text: String, hold := -1.0) -> void:
	SpeechBubble.say(self, text, Vector2(0, -38), hold)


# ------------------------------------------------------------- Arco: tensar y apuntar

var _aiming := false
var _charge := 0.0
var _aim_angle := 0.0  # radianes; negativo = hacia arriba
var _aim_guide: AimGuide


## Mientras se mantiene el ataque con el arco, Erek se queda con la cuerda tensa (cuadro antes del disparo),
## la carga sube y arriba/abajo cambian el ángulo; izquierda/derecha lo voltean. Al soltar sigue la animación
## y la flecha sale recta en esa dirección (más carga = más rápida y más lejos). Un toque rápido dispara al frente.
func _update_aim(delta: float) -> void:
	if not _aiming:
		return
	var bow_anim := sprite.animation == "bow_attack" or sprite.animation == "bow_attack_air"
	if state != State.ATTACK or not bow_anim or _arrow_fired:
		_aiming = false
		if _aim_guide:
			_aim_guide.visible = false
		return
	if _aim_guide == null:
		_aim_guide = AimGuide.new()
		add_child(_aim_guide)
	var rf := bow_release_frame if sprite.animation == "bow_attack" else bow_release_frame_air
	if Input.is_action_pressed("attack") and not is_frozen():
		if sprite.frame >= rf - 1:
			sprite.frame = rf - 1
			sprite.pause()
		_charge = minf(_charge + delta / maxf(bow_charge_time, 0.05), 1.0)
		var aiming_now := _charge * bow_charge_time >= aim_hold_time
		var v := Input.get_axis("move_up", "move_down") if aiming_now else 0.0
		_aim_angle = clampf(_aim_angle + v * deg_to_rad(aim_turn_deg) * delta,
				-deg_to_rad(aim_up_limit_deg), deg_to_rad(aim_down_limit_deg))
		var dir := Input.get_axis("move_left", "move_right")
		if dir != 0.0:
			facing = 1 if dir > 0.0 else -1
			visual.scale.x = float(facing)
		var muzzle := Vector2(bow_muzzle.x * facing, bow_muzzle.y)
		var aim := Vector2(cos(_aim_angle) * facing, sin(_aim_angle))
		if aiming_now:
			_aim_guide.show_path(muzzle, aim, _charge, Vector2(0, bow_muzzle.y))
		# El cuerpo se inclina un poco hacia donde apunta (el dibujo del arco es horizontal).
		visual.rotation = _aim_angle * 0.25 * facing
	else:
		_aiming = false
		visual.rotation = 0.0
		_aim_guide.visible = false
		if not sprite.is_playing():
			sprite.play()
		AudioManager.play_sfx(&"bow_draw", -12.0 + 6.0 * _charge, 0.04)
