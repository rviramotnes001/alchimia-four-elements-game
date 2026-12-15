class_name PillarPuzzle
extends Node2D
## Pilares giratorios (D5). El origen es el suelo, en el centro de la fila de pilares.
## Cada pilar muestra un símbolo (0 gota, 1 hoja, 2 sol, 3 luna). Un golpe de espada o flecha gira el pilar golpeado
## y también el que está a su derecha (el último pilar gira solo). Hay que dejar los símbolos como el mural.
## Con esa regla todo estado se puede resolver (de izquierda a derecha), así que no hay forma de atascarse.
## Una lámpara sobre cada pilar se enciende cuando ese pilar ya coincide con el mural.

signal solved_changed(value: bool)

@export var target: Array[int] = [2, 0, 3, 1]
@export var start: Array[int] = [3, 2, 1, 0]
@export var targets: Array[NodePath] = []
@export var spacing: float = 40.0

var state: Array[int] = []
var solved := false
var _pillars: Array[Node2D] = []
var _lamps: Array[Sprite2D] = []
var _flag := ""
const ART := "res://art/Puzzle/"
const SYMS := ["drop", "leaf", "sun", "moon"]


class PillarNode extends Node2D:
	var owner_puzzle: PillarPuzzle
	var idx := 0

	func on_plain_hit(_source: Node) -> void:
		owner_puzzle.hit(idx)

	func use(_player: Node) -> void:
		owner_puzzle.hit(idx)

	func can_use(_player: Node) -> bool:
		return not owner_puzzle.solved

	func on_element_hit(_element: int, _source: Node) -> void:
		owner_puzzle.hit(idx)


func _ready() -> void:
	state = start.duplicate()
	PuzzleSpace.clear_decor(self, spacing * 2.5)
	_build()
	_flag = "pillars:%s:%s" % [TreeArt.room_id_of(self), name]
	var w := TreeArt.world_of(self)
	if w != null and int(w.get_flag(_flag, 0)) > 0:
		state = target.duplicate()
		solved = true
		_open(true)
	_refresh()


func _tex(path: String) -> Texture2D:
	return load(ART + path + ".png")


func _build() -> void:
	var n := target.size()
	# Mural con la solución.
	var mural := Sprite2D.new()
	mural.texture = _tex("mural_frame")
	mural.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mural.position = Vector2(0, -110)
	mural.z_index = -2
	add_child(mural)
	for i in n:
		var s := Sprite2D.new()
		s.texture = _tex("symbol_" + SYMS[target[i]])
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = Vector2(spacing * (i - (n - 1) * 0.5) * 0.5, -110)
		s.z_index = -1
		add_child(s)
	# Pilares y lámparas.
	for i in n:
		var x := spacing * (i - (n - 1) * 0.5)
		var p := PillarNode.new()
		p.owner_puzzle = self
		p.idx = i
		p.position = Vector2(x, 0)
		p.z_index = -2
		var spr := Sprite2D.new()
		spr.name = "Spr"
		spr.centered = false
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		p.add_child(spr)
		var hb := Area2D.new()
		hb.collision_layer = 16
		hb.collision_mask = 0
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(26, 46)
		cs.shape = rect
		cs.position = Vector2(0, -24)
		hb.add_child(cs)
		p.add_child(hb)
		add_child(p)
		Usable.register(p, Vector2(0, -64))
		_pillars.append(p)
		var lamp := Sprite2D.new()
		lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lamp.position = Vector2(x, -58)
		lamp.z_index = -2
		add_child(lamp)
		_lamps.append(lamp)
	# Lectura de la regla: una flecha tallada entre cada pilar y el de su derecha (giran juntos).
	var links := Node2D.new()
	links.z_index = -2
	links.draw.connect(func():
		for i in n - 1:
			var a := Vector2(spacing * (i - (n - 1) * 0.5) + 10, -8)
			var b := a + Vector2(spacing - 20, 0)
			links.draw_line(a, b, Color(0.85, 0.7, 0.4), 2.0)
			links.draw_colored_polygon(PackedVector2Array([b + Vector2(3, 0), b + Vector2(-3, -4), b + Vector2(-3, 4)]), Color(0.85, 0.7, 0.4)))
	add_child(links)


func hit(i: int) -> void:
	if solved:
		return
	AudioManager.play_sfx(&"rune_hit", -2.0)
	state[i] = (state[i] + 1) % 4
	if i + 1 < state.size():
		state[i + 1] = (state[i + 1] + 1) % 4
	_refresh()
	for j in [i, i + 1]:
		if j < _pillars.size():
			var p := _pillars[j]
			p.modulate = Color(1.6, 1.6, 1.6)
			create_tween().tween_property(p, "modulate", Color.WHITE, 0.25)
	if state == target:
		_solve()


func _solve() -> void:
	solved = true
	var w := TreeArt.world_of(self)
	if w != null:
		w.set_flag(_flag, 1)
	AudioManager.play_sfx_or(&"puzzle_solved", -4.0, &"gate_open", -4.0)
	_open(true)
	_refresh()
	solved_changed.emit(true)


func _open(v: bool) -> void:
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method("set_open"):
			t.set_open(v)


func _refresh() -> void:
	for i in _pillars.size():
		var spr := _pillars[i].get_node("Spr") as Sprite2D
		var t := _tex("pillar_%d" % state[i])
		spr.texture = t
		spr.offset = Vector2(-t.get_width() / 2.0, -t.get_height())
		var ok: bool = state[i] == target[i]
		_lamps[i].texture = _tex("lamp_on" if ok else "lamp_off")
		_lamps[i].modulate = Color(1.5, 1.5, 1.4) if ok else Color(0.55, 0.58, 0.65)
