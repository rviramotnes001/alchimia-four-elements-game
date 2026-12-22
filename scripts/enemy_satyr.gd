@tool
class_name EnemySatyr
extends Enemy
## Sátiro guerrero. Patrulla; si te ve (al frente a ~130 px o muy cerca por detrás)
## te PERSIGUE corriendo y, ya cerca, hace un tajo con su espada: primero la levanta
## (tu aviso para saltar o alejarte) y luego corta. No se puede pisar. Pierde el
## interés si te alejas mucho o cambias de nivel, y vuelve a patrullar.

const DIR := "res://art/Enemies/Forest/Satyr/"
const SPRITE_SCALE := 0.6

enum State { PATROL, CHASE, ATTACK, RECOVER }

@export var patrol_speed: float = 22.0
@export var chase_speed: float = 78.0
@export var sight_range: float = 130.0
@export var lose_range: float = 190.0
@export var attack_range: float = 34.0
@export var attack_damage: int = 2
@export var attack_cooldown: float = 1.0
## Cuadros de "attack" en los que la espada hace daño (0-3 = levanta la espada).
@export var slash_frames := Vector2i(4, 5)

var state: State = State.PATROL
var _timer := 0.0
var _atk_cd := 0.0


func _setup() -> void:
	turns_when_hit = true
	max_health = 4
	body_size = Vector2(20, 34)
	contact_damage = 1
	drop_chance = 0.85
	drop_count = Vector2i(2, 3)
	drop_weight_coin = 5.0
	drop_weight_food = 2.0
	drop_weight_essence = 3.0
	sprite_faces = 1
	facing = -1


func _make_frames() -> SpriteFrames:
	var sf := Enemy.new_frames()
	_add_anim(sf, "idle", "idle", 6, 6.0, true)
	_add_anim(sf, "run", "walk", 6, 8.0, true)
	_add_anim(sf, "chase", "walk", 6, 13.0, true)
	_add_anim(sf, "attack", "attack", 7, 10.0, false)
	_add_anim(sf, "hurt", "hurt", 3, 10.0, false)
	_add_anim(sf, "die", "die", 8, 9.0, false)
	return sf


func _add_anim(sf: SpriteFrames, anim: String, folder: String, n: int, fps: float, loop: bool) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for i in n:
		sf.add_frame(anim, load("%s%s/satyr_%s_%02d.png" % [DIR, folder, folder, i]))


func _sprite_anchor() -> Vector2:
	return Vector2(32, 60)  # pies en la base del cuerpo (lienzo 64x64, escala 0.6)


func _ground_sink() -> float:
	return GROUND_SINK


func _sprite_scale() -> float:
	return SPRITE_SCALE


func _build_body() -> void:
	super._build_body()
	build_melee(attack_range, 26.0)


func _think(delta: float) -> void:
	_atk_cd = maxf(_atk_cd - delta, 0.0)
	match state:
		State.PATROL:
			if patrol_paused(delta):
				velocity.x = 0.0
			else:
				if patrol_should_turn():
					facing = -facing
				velocity.x = facing * patrol_speed
			if _spots_player():
				state = State.CHASE
		State.CHASE:
			face_player()
			if absf(dx_to_player()) > lose_range or absf(dy_to_player()) > 40.0:
				state = State.PATROL
			elif _atk_cd <= 0.0 and absf(dx_to_player()) < attack_range and absf(dy_to_player()) < 26.0:
				_start_attack()
			elif absf(dx_to_player()) < 12.0:
				velocity.x = 0.0  # Erek está encima o justo al lado: espera en vez de ir y venir
			elif is_on_floor() and (is_on_wall() or not ground_ahead(6.0)):
				velocity.x = 0.0  # no se tira al vacío ni empuja paredes
			else:
				velocity.x = facing * chase_speed
		State.ATTACK:
			var f := _sprite.frame
			var active := f >= slash_frames.x and f <= slash_frames.y
			velocity.x = facing * 50.0 if active else 0.0
			melee_tick(active, attack_damage)
			if not _sprite.is_playing():
				melee_off()
				state = State.RECOVER
				_timer = 0.5
				velocity.x = 0.0
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				state = State.CHASE if _spots_player() else State.PATROL


func _start_attack() -> void:
	warn_sound(&"satyr_shout", -9.0)  # grito antes del garrotazo
	state = State.ATTACK
	face_player()
	velocity.x = 0.0
	_sprite.play("attack")
	_atk_cd = attack_cooldown


func _spots_player() -> bool:
	if player == null or absf(dy_to_player()) > 30.0:
		return false
	var dx := dx_to_player()
	if absf(dx) < 40.0:
		return true
	return absf(dx) < sight_range and signf(dx) == float(facing)


func _pick_anim() -> String:
	match state:
		State.PATROL:
			return "run" if absf(velocity.x) > 1.0 else "idle"
		State.CHASE:
			return "chase" if absf(velocity.x) > 1.0 else "idle"
		State.ATTACK:
			return "attack"
	return "idle"


func _on_hurt() -> void:
	melee_off()
	if state == State.PATROL:
		state = State.CHASE  # golpe por la espalda: se voltea y va por Erek
	if state == State.ATTACK:
		state = State.RECOVER
		_timer = 0.4
