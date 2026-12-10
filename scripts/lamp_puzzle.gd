class_name LampPuzzle
extends Node2D
## Cinco lámparas y cinco válvulas (D4). El origen es el suelo, en el centro de la fila.
## Cada válvula cambia su lámpara y las dos vecinas (la fila es un círculo: la 1.ª y la 5.ª son vecinas).
## Hay que dejar las cinco encendidas. Con esta regla TODO estado tiene solución (comprobado), así que no hay
## forma de atascarse: si te equivocas, sigue golpeando y se puede arreglar. Al lograrlo se abre `targets`.

signal solved_changed(value: bool)

@export var start: Array[int] = [1, 0, 0, 1, 1]
@export var targets: Array[NodePath] = []
@export var spacing: float = 40.0

var lamps: Array[int] = []
var solved := false
var _lamp_spr: Array[Sprite2D] = []
var _flag := ""
const COUNT := 5
const ART := "res://art/Puzzle/"


func _ready() -> void:
	z_index = 0
	lamps = start.duplicate()
	PuzzleSpace.clear_decor(self, spacing * 3.0)
	_build()
	_flag = "lamps:%s:%s" % [TreeArt.room_id_of(self), name]
	var w := TreeArt.world_of(self)
	if w != null and int(w.get_flag(_flag, 0)) > 0:
		for i in COUNT:
			lamps[i] = 1
		solved = true
		_open(true)
	_refresh()
	queue_redraw()


func _x(i: int) -> float:
	return spacing * (i - (COUNT - 1) * 0.5)


func _build() -> void:
	for i in COUNT:
		var s := Sprite2D.new()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = Vector2(_x(i), -86)
		s.z_index = 1
		add_child(s)
		_lamp_spr.append(s)
		var v := Valve.new()
		v.name = "Valvula%d" % i
		v.position = Vector2(_x(i), 0)
		v.cooldown = 0.35
		v.tint = Color(0.8, 1.0, 1.0)
		add_child(v)
		v.pulled.connect(press.bind(i))


func _draw() -> void:
	var w := spacing * COUNT
	draw_rect(Rect2(-w * 0.5, -102, w, 32), Color(0.1, 0.11, 0.15, 0.92), true)
	draw_rect(Rect2(-w * 0.5, -102, w, 32), Color(0.45, 0.35, 0.22), false, 2.0)


func press(i: int) -> void:
	if solved:
		return
	for d in [-1, 0, 1]:
		var j := posmod(i + d, COUNT)
		lamps[j] = 1 - lamps[j]
	_refresh()
	if not lamps.has(0):
		solved = true
		var w := TreeArt.world_of(self)
		if w != null:
			w.set_flag(_flag, 1)
		AudioManager.play_sfx(&"gate_open", -4.0)
		_open(true)
		solved_changed.emit(true)


func _open(v: bool) -> void:
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method("set_open"):
			t.set_open(v)


func _refresh() -> void:
	for i in COUNT:
		_lamp_spr[i].texture = load(ART + ("lamp_on.png" if lamps[i] == 1 else "lamp_off.png"))
