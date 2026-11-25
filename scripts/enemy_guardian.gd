@tool
class_name EnemyGuardian
extends EnemySatyr
## Guardián de las raíces (mini-jefe de D5). Un sátiro anciano más grande y resistente, con tajo más fuerte.
## Al caer entrega (una sola vez) la llave de la Cripta. Arte provisional: sátiro agrandado con tinte verdoso.

const SCALE_UP := 1.5
@export var reward_key := "cripta"


func _setup() -> void:
	super._setup()
	max_health = 14
	body_size = Vector2(26, 44)
	contact_damage = 1
	attack_damage = 3
	attack_range = 44.0
	chase_speed = 70.0
	sight_range = 190.0
	lose_range = 260.0
	attack_cooldown = 1.3
	drop_chance = 1.0
	drop_count = Vector2i(3, 4)
	drop_weight_coin = 3.0
	drop_weight_food = 4.0
	drop_weight_essence = 4.0


func _build_body() -> void:
	super._build_body()
	if _sprite != null:
		_sprite.scale = Vector2.ONE * SCALE_UP
		_sprite.position = -_sprite_anchor() * SCALE_UP
		_sprite.modulate = Color(0.7, 1.0, 0.7)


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
	w.set_flag(k, int(w.get_flag(k, 0)) + 1)
	if w.has_method("show_toast"):
		w.show_toast("%s — abre algo que ya viste" % KeyDB.key_name(reward_key))
