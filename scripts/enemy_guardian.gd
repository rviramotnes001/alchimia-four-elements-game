@tool
class_name EnemyGuardian
extends EnemySatyr
## Guardián de las raíces (mini-jefe de D5). Sátiro anciano enorme con garrote; 14 de vida y golpe fuerte.
## Al caer entrega (una sola vez) la llave de la Cripta. Arte: art/Enemies/Forest/Guardian.

const GDIR := "res://art/Enemies/Forest/Guardian/packed"
const ANCHOR := Vector2(47, 68)  # pies (lienzo 95x68); el dibujo mira a la IZQUIERDA
@export var reward_key := "cripta"


func _setup() -> void:
	super._setup()
	max_health = 14
	body_size = Vector2(30, 56)
	contact_damage = 1
	attack_damage = 3
	attack_range = 52.0
	slash_frames = Vector2i(3, 5)
	chase_speed = 70.0
	sight_range = 190.0
	lose_range = 260.0
	attack_cooldown = 1.3
	drop_chance = 1.0
	drop_count = Vector2i(3, 4)
	drop_weight_coin = 3.0
	drop_weight_food = 4.0
	drop_weight_essence = 4.0


func _make_frames() -> SpriteFrames:
	var sf := Enemy.new_frames()
	Enemy.add_files_anim(sf, "idle", GDIR, "guardian-idle", 4, 6.0)
	Enemy.add_files_anim(sf, "run", GDIR, "guardian-run", 6, 9.0)
	Enemy.add_files_anim(sf, "chase", GDIR, "guardian-run", 6, 12.0)
	Enemy.add_files_anim(sf, "attack", GDIR, "guardian-attack", 7, 9.0, false)  # 0-2 levanta, 3-5 golpe, 6 recupera
	Enemy.add_files_anim(sf, "hurt", GDIR, "guardian-hurt", 3, 10.0, false)
	Enemy.add_files_anim(sf, "die", GDIR, "guardian-die", 8, 8.0, false)
	return sf


func _sprite_anchor() -> Vector2:
	return ANCHOR


func take_damage(amount: int, from_x: float) -> void:
	super.take_damage(amount, from_x)
	_stun = minf(_stun, 0.12)  # casi no se deja aturdir


func _die() -> void:
	super._die()
	var w := get_tree().get_first_node_in_group("world")
	if w == null or reward_key == "":
		return
	var flag := "guardian:%s" % reward_key
	if int(w.get_flag(flag, 0)) > 0:
		return
	w.set_flag(flag, 1)
	var k := KeyDB.flag(reward_key)
	AudioManager.play_sfx(&"key_pickup", 0.0)
	w.set_flag(k, int(w.get_flag(k, 0)) + 1)
	if w.has_method("show_toast"):
		w.show_toast("%s — abre algo que ya viste" % KeyDB.key_name(reward_key))
