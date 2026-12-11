@tool
class_name EnemySlime
extends Enemy
## Rata (el nombre de clase "Slime" se quedó del prototipo). Patrulla de un lado a
## otro y da la vuelta al chocar con una pared o al llegar al borde de una
## plataforma. No te persigue, pero si te acercas mucho se frena, avisa (echa la
## cabeza atrás) y da una mordida con un pequeño salto. Se puede PISAR: muere y te da un rebote.

## Arte de Pixellab: lienzo 64x48, mira a la derecha. Se dibuja a la mitad de tamaño.
const DIR := "res://art/Enemies/Forest/Rat/"
const SPRITE_SCALE := 0.5
const ANCHOR := Vector2(30, 46)  # centro del cuerpo y planta de las patas en el lienzo

enum State { PATROL, ATTACK, RECOVER }

@export var speed: float = 28.0
@export var attack_range: float = 34.0
@export var attack_damage: int = 1
@export var attack_cooldown: float = 1.4
## Cuadros de "attack" en los que muerde (0-2 = echa la cabeza atrás, aviso).
@export var bite_frames := Vector2i(4, 5)

var state: State = State.PATROL
var _timer := 0.0
var _atk_cd := 0.0


func _setup() -> void:
	max_health = 2
	body_size = Vector2(18, 12)
	stompable = true
	drop_chance = 0.55
	drop_weight_coin = 8.0
	drop_weight_food = 1.0
	drop_weight_essence = 1.0
	sprite_faces = 1  # el dibujo mira a la derecha
	facing = -1 if randf() < 0.5 else 1


func _make_frames() -> SpriteFrames:
	var sf := Enemy.new_frames()
	_add_anim(sf, "idle", "idle", 6, 6.0, true)
	_add_anim(sf, "walk", "walk", 6, 10.0, true)
	_add_anim(sf, "attack", "attack", 7, 10.0, false)
	_add_anim(sf, "hurt", "hurt", 3, 10.0, false)
	_add_anim(sf, "die", "die", 8, 10.0, false)
	return sf


func _add_anim(sf: SpriteFrames, anim: String, folder: String, count: int, fps: float, loop: bool) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for i in count:
		sf.add_frame(anim, load("%s%s/rat_%s_%02d.png" % [DIR, folder, folder, i]))


func _sprite_anchor() -> Vector2:
	return ANCHOR


func _ground_sink() -> float:
	return GROUND_SINK


func _sprite_scale() -> float:
	return SPRITE_SCALE


func _build_body() -> void:
	super._build_body()
	build_melee(20.0, 12.0)


func _think(delta: float) -> void:
	_atk_cd = maxf(_atk_cd - delta, 0.0)
	match state:
		State.PATROL:
			if patrol_paused(delta):
				velocity.x = 0.0
			else:
				if patrol_should_turn():
					facing = -facing
				velocity.x = facing * speed
			if _atk_cd <= 0.0 and _player_close():
				_start_attack()
		State.ATTACK:
			var f := _sprite.frame
			var active := f >= bite_frames.x and f <= bite_frames.y
			# Aviso quieta; al morder da un pequeño salto hacia adelante (sin tirarse al vacío).
			velocity.x = facing * 55.0 if active and ground_ahead(6.0) else 0.0
			melee_tick(active, attack_damage)
			if not _sprite.is_playing():
				melee_off()
				state = State.RECOVER
				_timer = 0.4
				velocity.x = 0.0
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
			_timer -= delta
			if _timer <= 0.0:
				state = State.PATROL


func _player_close() -> bool:
	if player == null or absf(dy_to_player()) > 14.0:
		return false
	return absf(dx_to_player()) < attack_range


func _start_attack() -> void:
	warn_sound(&"rat_squeak", -8.0)  # chillido antes de morder
	state = State.ATTACK
	facing = 1 if dx_to_player() >= 0.0 else -1
	velocity.x = 0.0
	_sprite.play("attack")
	_atk_cd = attack_cooldown


func _pick_anim() -> String:
	if state == State.ATTACK:
		return "attack"
	return "walk" if absf(velocity.x) > 1.0 else "idle"


func _on_hurt() -> void:
	melee_off()
	if state == State.ATTACK:
		state = State.RECOVER
		_timer = 0.3
