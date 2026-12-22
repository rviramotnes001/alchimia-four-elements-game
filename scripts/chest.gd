@tool
class_name Chest
extends Node2D
## Cofre: pulsa E junto a él. Si tiene `key` (id de KeyDB, p. ej. "raiz") necesita esa llave exacta (se gasta).
## El botín sale desde dentro hacia arriba (queda detrás del frente del cofre) y luego cae como recogible.
## loot: lista separada por comas: coin:N, heart:N, potion, maxpotion, arrows:N, essence:E:N, key:<id de KeyDB>.
## Una vez abierto se queda abierto aunque salgas y vuelvas a la sala.

@export var key: String = ""
@export var loot: String = "coin:5"
## Estilo del cofre por capítulo: usa art/Decorations/Chest_<style>.png y Chest Component/front_chest_<style>.png.
@export var style: String = "ch1"

var opened := false
var _spr: Sprite2D
var _front: Sprite2D
var _bubble: PromptBubble
var _player: Player = null
var _flag := ""
var _busy := false
var _lock: Sprite2D


func _ready() -> void:
	z_index = -2  # detrás del jugador (el jugador está en z -1) y delante del fondo
	_spr = Sprite2D.new()
	var body := "res://art/Decorations/Chest_%s.png" % style
	_spr.texture = load(body if ResourceLoader.exists(body) else "res://art/Decorations/Chest.png")
	_spr.hframes = 5
	_spr.centered = false
	_spr.offset = Vector2(-16, -32)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_spr)
	_front = Sprite2D.new()
	var fr := "res://art/Decorations/Chest Component/front_chest_%s.png" % style
	_front.texture = load(fr if ResourceLoader.exists(fr) else "res://art/Decorations/Chest Component/front_chest.png")
	_front.centered = false
	_front.offset = Vector2(-15, -16)
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_front.z_index = 0  # mismo z que el cuerpo (-2): siempre detrás del jugador
	_front.visible = false
	add_child(_front)
	# Cofres con llave: brillo del color de la llave en la cerradura.
	if key != "":
		var g := Sprite2D.new()
		g.name = "KeyGlow"
		g.texture = TreeArt.soft_glow_texture(12)  # antes 32: el halo se veía como una luz grande sobre el cofre
		g.material = TreeArt.additive()
		g.modulate = Color(KeyDB.color(key), 0.35)
		g.position = Vector2(0, -12)
		add_child(g)
		# Placa de cerradura con la figura de su llave (si existe su dibujo): se desvanece al abrir.
		var lp := KeyDB.lock_art(key)
		if lp != "":
			_lock = Sprite2D.new()
			_lock.texture = load(lp)
			_lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_lock.position = Vector2(0, -12)
			_lock.z_index = 1
			add_child(_lock)
		var tw := create_tween().set_loops()
		tw.tween_property(g, "modulate:a", 0.1, 1.1).set_trans(Tween.TRANS_SINE)
		tw.tween_property(g, "modulate:a", 0.35, 1.1).set_trans(Tween.TRANS_SINE)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 28)
	cs.shape = rect
	cs.position = Vector2(0, -14)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(b: Node):
		if b is Player and not opened:
			_player = b
			b.interactable = self)
	area.body_exited.connect(func(b: Node):
		if b is Player:
			if b.interactable == self:
				b.interactable = null
			_player = null)
	if Engine.is_editor_hint():
		return  # en el editor solo se ven los sprites
	_bubble = PromptBubble.attach(self, Vector2(0, -38))
	_flag = "chest:%s:%s" % [TreeArt.room_id_of(self), name]
	var w := TreeArt.world_of(self)
	if w != null and w.get_flag(_flag, false):
		opened = true
		_spr.frame = 4
		_front.visible = false
		if _lock != null:
			_lock.visible = false


func _process(_delta: float) -> void:
	if Engine.is_editor_hint() or _bubble == null:
		return
	var near := _player != null and not opened and not _busy
	var sym := "!"
	if near and key != "":
		var w := TreeArt.world_of(self)
		if w == null or int(w.get_flag(_key_flag(), 0)) <= 0:
			sym = "?"  # falta la llave (al intentarlo, Erek dice cuál)
	_bubble.show_bubble(near, sym)


func _key_flag() -> String:
	return KeyDB.flag(key)


func interact(player: Player) -> void:
	if opened or _busy:
		return
	var w := TreeArt.world_of(self)
	if key != "":
		var have := int(w.get_flag(_key_flag(), 0)) if w != null else 0
		if have <= 0:
			_shake()
			AudioManager.play_sfx_or(&"puzzle_wrong", -14.0, &"rune_hit", -10.0)
			player.say(KeyDB.lock_line(key))
			return
		w.set_flag(_key_flag(), have - 1)
	player.hand_gesture(self)
	_open()


func _shake() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(_spr, "position:x", 1.5 if i % 2 == 0 else -1.5, 0.04)
	tw.tween_property(_spr, "position:x", 0.0, 0.04)


func _open() -> void:
	_busy = true
	AudioManager.play_sfx(&"chest_open", -5.0)
	var w := TreeArt.world_of(self)
	if w != null:
		w.set_flag(_flag, true)
	_front.visible = true
	if _lock != null:
		create_tween().tween_property(_lock, "modulate:a", 0.0, 0.2)
	var tw := create_tween()
	for f in range(1, 5):
		tw.tween_callback(func(): _spr.frame = f)
		tw.tween_interval(0.08)
	await tw.finished
	for token in loot.split(",", false):
		_spawn_item(token.strip_edges())
		await get_tree().create_timer(0.35).timeout
	opened = true
	_busy = false
	if _player != null and _player.interactable == self:
		_player.interactable = null


func _spawn_item(token: String) -> void:
	var parts := token.split(":")
	var kind := Pickup.Kind.COIN
	var value := 1
	var count := 1
	var key_id := "silver"
	match parts[0]:
		"coin":
			var n := int(parts[1]) if parts.size() > 1 else 5
			count = maxi(1, n / 5)
			value = 5 if n >= 5 else 1
		"heart":
			kind = Pickup.Kind.HEART
			value = int(parts[1]) if parts.size() > 1 else 2
		"potion":
			kind = Pickup.Kind.POTION
			value = 0
		"maxpotion":
			kind = Pickup.Kind.POTION
			value = 1
		"arrows":
			kind = Pickup.Kind.ARROW
			value = int(parts[1]) if parts.size() > 1 else 3
		"essence":
			kind = Pickup.Kind.ESSENCE
			value = int(parts[1]) if parts.size() > 1 else 0
			count = int(parts[2]) if parts.size() > 2 else 1
		"key":
			kind = Pickup.Kind.KEY
			key_id = parts[1] if parts.size() > 1 else "silver"
	for i in count:
		_rise_item(kind, value, key_id)


## El objeto sube desde dentro del cofre (detrás del frente) y al salir se convierte en recogible.
func _rise_item(kind: int, value: int, key_id := "silver") -> void:
	var tp := Pickup.new()
	tp.kind = kind
	tp.value = value
	tp.key_id = key_id
	var path := tp._texture_path()
	tp.free()
	var s := Sprite2D.new()
	s.texture = load(path)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2.ONE * 0.8
	s.position = Vector2(randf_range(-5, 5), -10)
	s.z_index = 0
	add_child(s)
	move_child(s, _front.get_index())  # entre el cuerpo y la tapa frontal
	var glow := Sprite2D.new()
	glow.texture = TreeArt.soft_glow_texture(32)
	glow.material = TreeArt.additive()
	glow.scale = Vector2.ONE * 0.9
	glow.modulate = Color(1, 0.95, 0.7, 0.3)
	s.add_child(glow)
	var tw := create_tween()
	tw.tween_property(s, "position:y", -42.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		Pickup.spawn(get_parent(), s.global_position + Vector2(0, 6), kind, value, key_id)
		s.queue_free())
