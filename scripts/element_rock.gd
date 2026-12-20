@tool
class_name ElementRock
extends Node2D
## Gran roca elemental (vacía). Pulsa E cerca con esencias del elemento: las absorbe y la roca se va
## llenando y brillando. Cuando se llena abre `targets` y deja una marca en la partida.
## En el Capítulo 1 pide esencias de alquimia (doradas, sin elemento); las sueltan los enemigos y los cofres.

@export var element: int = Pickup.ALCHEMY_ESSENCE  # 4 = alquimia (Capítulo 1); 0-3 = elementos
@export var required: int = 4
@export var targets: Array[NodePath] = []
## Llave que se entrega (una sola vez) cuando TODAS las rocas hermanas con la misma `reward_key` están llenas.
@export var reward_key: String = ""

var filled := 0
var _empty: Sprite2D
var _full: Sprite2D
var _halo: Sprite2D
var _light: PointLight2D
var _bubble: PromptBubble
var _player: Player = null
var _flag := ""
var _depositing := false
var _pulse: Tween


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	_empty = Sprite2D.new()
	_empty.texture = load("res://art/Decorations/Big Element Rock Not Filled.png")
	_empty.centered = false
	_empty.offset = Vector2(-16, -61)
	_empty.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_empty)
	_full = Sprite2D.new()
	# Runas doradas si pide esencia de alquimia; turquesa (dibujo original) para la de Agua.
	_full.texture = load("res://art/Decorations/Big Element Rock Gold.png" if element == Pickup.ALCHEMY_ESSENCE \
		else "res://art/Decorations/Big Element Rock.png")
	_full.centered = false
	_full.offset = Vector2(-16, -61)
	_full.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_full.modulate.a = 0.0
	add_child(_full)
	_halo = Sprite2D.new()
	_halo.texture = TreeArt.soft_glow_texture(96)
	_halo.material = TreeArt.additive()
	_halo.position = Vector2(0, -30)
	_halo.scale = Vector2.ONE * 1.6
	_halo.modulate = Color(_col().r, _col().g, _col().b, 0.0)
	add_child(_halo)
	_light = PointLight2D.new()
	_light.texture = TreeArt.soft_glow_texture(128)
	_light.color = _col()
	_light.texture_scale = 1.9
	_light.energy = 0.0
	_light.position = Vector2(0, -30)
	add_child(_light)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 40)
	cs.shape = rect
	cs.position = Vector2(0, -20)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(b: Node):
		if b is Player:
			_player = b
			b.interactable = self)
	area.body_exited.connect(func(b: Node):
		if b is Player:
			if b.interactable == self:
				b.interactable = null
			_player = null)
	if Engine.is_editor_hint():
		return  # en el editor solo se ven los sprites
	_bubble = PromptBubble.attach(self, Vector2(0, -68))
	_flag = "rock:%s:%s" % [TreeArt.room_id_of(self), name]
	var w := TreeArt.world_of(self)
	if w != null:
		filled = int(w.get_flag(_flag, 0))
	_refresh(false)
	if filled >= required:
		_open_targets.call_deferred()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _bubble == null:
		return
	var near := _player != null and filled < required and not _depositing
	var sym := "!" if (_player != null and _player.essence_counts[element] > 0) else "?"
	_bubble.show_bubble(near, sym)


func is_full() -> bool:
	return filled >= required


func interact(player: Player) -> void:
	if filled >= required or _depositing:
		return
	var have: int = player.essence_counts[element]
	if have <= 0:
		player.say(tr("SAY_NEED_ESSENCE"))
		return
	player.hand_gesture(self)
	_depositing = true
	var n := mini(have, required - filled)
	for i in n:
		player.essence_counts[element] -= 1
		player.essences_changed.emit(player.essences_total())
		filled += 1
		var w := TreeArt.world_of(self)
		if w != null:
			w.set_flag(_flag, filled)
		_refresh(true)
		await get_tree().create_timer(0.35).timeout
	_depositing = false
	if filled >= required:
		_open_targets()


func _refresh(animate: bool) -> void:
	var k := float(filled) / float(maxi(required, 1))
	var dur := 0.4 if animate else 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_full, "modulate:a", k, dur)
	tw.tween_property(_halo, "modulate:a", 0.04 + 0.14 * k if filled > 0 else 0.0, dur)
	tw.tween_property(_light, "energy", 0.4 * k, dur)
	if animate:
		var f := Sprite2D.new()
		f.texture = TreeArt.soft_glow_texture(32)
		f.material = TreeArt.additive()
		f.modulate = Color(_col().r, _col().g, _col().b, 0.9)
		f.position = Vector2(0, -34)
		add_child(f)
		var t2 := create_tween().set_parallel(true)
		t2.tween_property(f, "scale", Vector2.ONE * 3.5, 0.45)
		t2.tween_property(f, "modulate:a", 0.0, 0.45)
		t2.chain().tween_callback(f.queue_free)
	if filled >= required and _pulse == null:
		_pulse = create_tween().set_loops()
		_pulse.tween_property(_halo, "scale", Vector2.ONE * 1.75, 1.4).set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(_halo, "scale", Vector2.ONE * 1.5, 1.4).set_trans(Tween.TRANS_SINE)


func _grant_reward() -> void:
	if reward_key == "":
		return
	for sib in get_parent().get_children():
		if sib is ElementRock and sib.reward_key == reward_key and not sib.is_full():
			return
	var w := TreeArt.world_of(self)
	if w == null:
		return
	var flag := "rockkey:%s:%s" % [TreeArt.room_id_of(self), reward_key]
	if int(w.get_flag(flag, 0)) > 0:
		return
	w.set_flag(flag, 1)
	# La llave sale de la roca y cae al suelo: al recogerla, Erek la levanta (efecto de objeto importante).
	AudioManager.play_sfx_or(&"puzzle_solved", -6.0, &"gate_open", -8.0)
	Pickup.spawn(get_parent(), global_position + Vector2(0, -40), Pickup.Kind.KEY, 1, reward_key)


func _open_targets() -> void:
	_grant_reward()
	# Una puerta con varias rocas solo se abre cuando TODAS sus rocas están llenas.
	for p in targets:
		var t := get_node_or_null(p)
		if t == null or not t.has_method("set_open"):
			continue
		var all_full := true
		for sib in get_parent().get_children():
			if sib is ElementRock and sib.targets.has(p) and not sib.is_full():
				all_full = false
		if all_full:
			t.set_open(true)


## Color del brillo: el de la esencia que pide (dorado para la de alquimia).
func _col() -> Color:
	return Pickup.ESSENCE_GLOW[clampi(element, 0, Pickup.ESSENCE_GLOW.size() - 1)]
