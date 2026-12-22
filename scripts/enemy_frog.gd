@tool
class_name EnemyFrog
extends Enemy
## Rana de río. Patrulla a saltitos; si Erek está al frente a ~150 px se agacha, escupe un chorro de agua en línea
## recta (se salta o se esquiva) y descansa. Se puede PISAR. Reemplaza a la gota de agua.
## Hoja: art/Enemies/Forest/RiverFrog/frog_sheet.png (celdas 48x48: idle 6, hop 6, spit 7, hurt 3, die 8).

const SHEET := preload("res://art/Enemies/Forest/RiverFrog/frog_sheet.png")
const CELL := Vector2i(52, 52)  # 48 + 2 px de margen transparente por lado (evita que el contorno copie píxeles de la celda vecina)
const SPRITE_SCALE := 0.75

enum State { PATROL, AIM, RECOVER }
## Fases del salto: reposo en el suelo, agacharse, en el aire, aterrizar.
enum Hop { REST, WINDUP, AIR, LAND }

@export var hop_speed: float = 62.0
@export var hop_power: float = 135.0
@export var sight_range: float = 150.0
@export var shot_damage: int = 1
@export var shot_speed: float = 120.0
@export var shoot_cooldown: float = 1.8
## Cuadro de "spit" en el que sale el chorro (3-5 = boca abierta).
@export var shoot_frame: int = 3

var state: State = State.PATROL
var hop: Hop = Hop.REST
var _cd := 0.0
var _t := 0.0
var _sq := Vector2.ONE  # aplastar/estirar del cuerpo (suaviza las transiciones entre poses)
var _sq_goal := Vector2.ONE
var _shot_fired := false


func _setup() -> void:
	max_health = 2
	body_size = Vector2(18, 16)
	stompable = true
	drop_chance = 0.6
	drop_weight_coin = 3.0
	drop_weight_food = 1.0
	drop_weight_essence = 6.0
	contact_damage = 1
	sprite_faces = 1  # el dibujo mira a la derecha
	facing = -1 if randf() < 0.5 else 1


func _make_frames() -> SpriteFrames:
	var sf := Enemy.new_frames()
	Enemy.add_sheet_anim(sf, "idle", SHEET, CELL, _row(0, 6), 6.0, true)
	Enemy.add_sheet_anim(sf, "hop", SHEET, CELL, _row(1, 6), 10.0, false)
	Enemy.add_sheet_anim(sf, "attack", SHEET, CELL, _row(2, 7), 9.0, false)
	Enemy.add_sheet_anim(sf, "hurt", SHEET, CELL, _row(3, 3), 12.0, false)
	Enemy.add_sheet_anim(sf, "die", SHEET, CELL, _row(4, 8), 10.0, false)
	return sf


func _row(r: int, n: int) -> Array:
	var a: Array = []
	for i in n:
		a.append(Vector2i(i, r))
	return a


func _sprite_anchor() -> Vector2:
	return Vector2(26, 49)  # patas en la base (celda 52x52 con margen de 2 px, escala 0.75)


func _ground_sink() -> float:
	return GROUND_SINK


func _sprite_scale() -> float:
	return SPRITE_SCALE


func _pose(f: int) -> void:
	# El salto se dibuja cuadro a cuadro según la fase (no por tiempo), para que siga a la física.
	if _sprite.animation != "hop":
		_sprite.animation = "hop"
	_sprite.pause()
	_sprite.frame = f


func _apply_facing() -> void:
	visual.scale = Vector2(facing * sprite_faces * _sq.x, _sq.y)


func _think(delta: float) -> void:
	_cd = maxf(_cd - delta, 0.0)
	_sq = _sq.lerp(_sq_goal, minf(delta * 16.0, 1.0))
	match state:
		State.PATROL:
			_patrol(delta)
		State.AIM:
			velocity.x = 0.0
			if not _shot_fired and _sprite.frame >= shoot_frame:
				_shot_fired = true
				var pos := global_position + Vector2(facing * (body_size.x / 2.0 + 6.0), -body_size.y * 0.6)
				EnemyShot.spawn(get_parent(), pos, facing, shot_damage, shot_speed)
				warn_sound(&"enemy_shoot_water", -6.0)
			if not _sprite.is_playing():
				state = State.RECOVER
				_cd = shoot_cooldown
		State.RECOVER:
			velocity.x = 0.0
			if _cd <= shoot_cooldown - 0.5:
				state = State.PATROL
				hop = Hop.REST
				_t = 0.4


func _patrol(delta: float) -> void:
	match hop:
		Hop.REST:
			velocity.x = 0.0
			_sq_goal = Vector2.ONE
			_t -= delta
			if _cd <= 0.0 and _sees_player():
				state = State.AIM
				_shot_fired = false
				_sprite.play("attack")
			elif _t <= 0.0 and is_on_floor():
				if patrol_should_turn(14.0):
					facing = -facing
				hop = Hop.WINDUP
				_t = 0.16
		Hop.WINDUP:
			velocity.x = 0.0
			_pose(0)  # se agacha
			_sq_goal = Vector2(1.08, 0.86)
			_t -= delta
			if _t <= 0.0:
				velocity = Vector2(facing * hop_speed, -hop_power)
				hop = Hop.AIR
				_t = 0.08  # margen para no "aterrizar" en el mismo cuadro del despegue
		Hop.AIR:
			_t -= delta
			velocity.x = facing * hop_speed
			if velocity.y < -45.0:
				_pose(1)  # estirándose hacia arriba
				_sq_goal = Vector2(0.92, 1.1)
			elif velocity.y < 45.0:
				_pose(2)  # cima
				_sq_goal = Vector2.ONE
			else:
				_pose(3)  # cayendo
				_sq_goal = Vector2(0.95, 1.06)
			if _t <= 0.0 and is_on_floor():
				velocity.x = 0.0
				hop = Hop.LAND
				_t = 0.22
		Hop.LAND:
			velocity.x = 0.0
			_pose(4 if _t > 0.09 else 5)  # amortigua y se endereza
			_sq_goal = Vector2(1.1, 0.88) if _t > 0.09 else Vector2(1.03, 0.96)
			_t -= delta
			if _t <= 0.0:
				hop = Hop.REST
				_t = randf_range(0.5, 1.3)  # descansa entre saltos


func _sees_player() -> bool:
	if player == null:
		return false
	var dx := dx_to_player()
	return absf(dx) < sight_range and absf(dy_to_player()) < 24.0 and signf(dx) == float(facing)


func _pick_anim() -> String:
	if state == State.AIM:
		return _sprite.animation  # el escupitajo controla su animación
	if state == State.PATROL and hop != Hop.REST:
		return "hop"  # el salto se dibuja con _pose()
	return "idle"


func _on_hurt() -> void:
	hop = Hop.REST
	_t = 0.5
	if state == State.AIM:
		state = State.RECOVER
		_cd = shoot_cooldown * 0.5
