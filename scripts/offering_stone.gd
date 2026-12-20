class_name OfferingStone
extends Node2D
## Piedra de ofrendas (E2). Tiene grabado un símbolo y exige una cantidad EXACTA de esencias (de alquimia en el Capítulo 1).
## La cantidad está en un mural escondido en otra sala (el mismo símbolo + puntos). Se juega así:
##  - E (cerca): mete una esencia en la piedra (se ven como orbes).
##  - Si pasan JUDGE_DELAY segundos sin meter otra, la piedra juzga la ofrenda (ya no se golpea: al pelear cerca
##    se activaba sin querer). Si la cantidad es exacta se enciende para siempre; si no, la rechaza y DEVUELVE
##    todas las esencias (no se pierde nada).
## Cuando todas las piedras hermanas están encendidas se abren sus `targets`.

@export var symbol: int = 0  # 0 gota, 1 hoja, 2 sol, 3 luna
@export var required: int = 2
@export var element: int = Pickup.ALCHEMY_ESSENCE  # 4 = alquimia (Capítulo 1); 0-3 = elementos
@export var targets: Array[NodePath] = []

const JUDGE_DELAY := 2.0

var pending := 0
var lit := false
var _judge_t := -1.0
var _spr: Sprite2D
var _sym: Sprite2D
var _halo: Sprite2D
var _bubble: PromptBubble
var _player: Player = null
var _flag := ""
const ART := "res://art/Puzzle/"
const SYMS := ["drop", "leaf", "sun", "moon"]


func _ready() -> void:
	z_index = -2
	PuzzleSpace.clear_decor(self, 22.0)
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_spr)
	_halo = Sprite2D.new()
	_halo.texture = TreeArt.soft_glow_texture(96)
	_halo.material = TreeArt.additive()
	_halo.position = Vector2(0, -26)
	_halo.modulate = Color(_col().r, _col().g, _col().b, 0.0)
	add_child(_halo)
	_sym = Sprite2D.new()
	_sym.texture = load(ART + "symbol_%s.png" % SYMS[symbol])
	_sym.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sym.position = Vector2(0, -58)
	add_child(_sym)
	var hb := Area2D.new()
	hb.collision_layer = 16
	hb.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(30, 40)
	cs.shape = rect
	cs.position = Vector2(0, -22)
	hb.add_child(cs)
	add_child(hb)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs2 := CollisionShape2D.new()
	var r2 := RectangleShape2D.new()
	r2.size = Vector2(60, 44)
	cs2.shape = r2
	cs2.position = Vector2(0, -22)
	area.add_child(cs2)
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
	_bubble = PromptBubble.attach(self, Vector2(0, -78))
	add_to_group(&"hit_immune")
	_flag = "offer:%s:%s" % [TreeArt.room_id_of(self), name]
	var w := TreeArt.world_of(self)
	if w != null and int(w.get_flag(_flag, 0)) > 0:
		lit = true
		_open_if_all.call_deferred()
	_refresh()


func _process(delta: float) -> void:
	if _judge_t >= 0.0:
		_judge_t -= delta
		if _judge_t < 0.0:
			_judge()
	if _bubble == null:
		return
	if lit or _player == null:
		_bubble.show_bubble(false)
		return
	_bubble.show_bubble(true, "!" if _player.essence_counts[element] > 0 else "?")


func interact(player: Player) -> void:
	if lit:
		return
	if player.essence_counts[element] <= 0:
		if pending == 0:
			player.say(tr("SAY_NEED_ESSENCE"))
		return
	player.hand_gesture(self)
	player.add_essence(element, -1)
	pending += 1
	_judge_t = JUDGE_DELAY
	AudioManager.play_sfx(&"essence_pickup", -5.0, 0.05)
	_refresh()
	_pulse(_col())


func _judge() -> void:
	if lit or pending <= 0:
		return
	if pending == required:
		lit = true
		var w := TreeArt.world_of(self)
		if w != null:
			w.set_flag(_flag, 1)
		AudioManager.play_sfx_or(&"puzzle_solved", -4.0, &"gate_open", -4.0)
		pending = 0
		_refresh()
		_pulse(_col().lerp(Color.WHITE, 0.4))
		_open_if_all()
	else:
		# Cantidad equivocada: la piedra rechaza la ofrenda y devuelve las esencias.
		if _player != null:
			_player.add_essence(element, pending)
		else:
			var p := get_tree().get_first_node_in_group("player")
			if p != null and p.has_method("add_essence"):
				p.add_essence(element, pending)
		pending = 0
		AudioManager.play_sfx(&"rune_hit", -2.0)
		_refresh()
		_pulse(Color(1.0, 0.4, 0.35))


func _pulse(c: Color) -> void:
	var f := Sprite2D.new()
	f.texture = TreeArt.soft_glow_texture(32)
	f.material = TreeArt.additive()
	f.modulate = Color(c.r, c.g, c.b, 0.9)
	f.position = Vector2(0, -30)
	add_child(f)
	var t := create_tween().set_parallel(true)
	t.tween_property(f, "scale", Vector2.ONE * 3.5, 0.45)
	t.tween_property(f, "modulate:a", 0.0, 0.45)
	t.chain().tween_callback(f.queue_free)


func _open_if_all() -> void:
	for sib in get_parent().get_children():
		if sib is OfferingStone and not sib.lit:
			return
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method("set_open"):
			t.set_open(true)


func _refresh() -> void:
	var tex := load(ART + ("offering_stone_lit.png" if lit else "offering_stone.png")) as Texture2D
	_spr.texture = tex
	_spr.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	_halo.modulate.a = 0.22 if lit else (0.05 * pending)
	queue_redraw()


func _draw() -> void:
	# Orbes depositados, en fila sobre el símbolo.
	for i in pending:
		var x := (i - (pending - 1) * 0.5) * 9.0
		draw_circle(Vector2(x, -74), 3.2, _col())
		draw_circle(Vector2(x - 0.8, -75), 1.1, Color(1, 1, 1, 0.85))


func _col() -> Color:
	return Pickup.ESSENCE_GLOW[clampi(element, 0, Pickup.ESSENCE_GLOW.size() - 1)]
