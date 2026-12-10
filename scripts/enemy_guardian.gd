@tool
class_name EnemyGuardian
extends EnemySatyr
## Guardián de las raíces (mini-jefe de D5). Sátiro anciano enorme con garrote; 14 de vida y golpe fuerte.
## Al caer entrega (una sola vez) la llave de la Cripta. Arte: art/Enemies/Forest/Guardian.

const GDIR := "res://art/Enemies/Forest/Guardian/native/"  # re-pixelado a la densidad del mundo (originales en la carpeta de arriba, escala 0.7)
const G_SCALE := 1.0
const ANCHOR := Vector2(33, 64)  # pies (lienzo 96x96, escala 0.7); el dibujo de Pixellab mira a la DERECHA
@export var reward_key := "cripta"


func _setup() -> void:
	super._setup()
	respawns = false  # los jefes no reaparecen
	max_health = 14
	sprite_faces = 1
	body_size = Vector2(32, 62)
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
	_g_anim(sf, "idle", "idle", 6, 6.0, true)
	_g_anim(sf, "run", "walk", 6, 5.0, true)
	_g_anim(sf, "chase", "walk", 6, 7.0, true)
	_g_anim(sf, "attack", "attack", 7, 9.0, false)  # 0-2 levanta, 3-5 golpe, 6 recupera
	_g_anim(sf, "hurt", "hurt", 3, 10.0, false)
	_g_anim(sf, "die", "die", 8, 8.0, false)
	return sf


func _g_anim(sf: SpriteFrames, anim: String, folder: String, n: int, fps: float, loop: bool) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for i in n:
		sf.add_frame(anim, load("%s%s/guardian_%s_%02d.png" % [GDIR, folder, folder, i]))


func _sprite_anchor() -> Vector2:
	return ANCHOR


func _sprite_scale() -> float:
	return G_SCALE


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
