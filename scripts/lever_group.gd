class_name LeverGroup
extends Node2D
## Abre `targets` cuando TODAS las palancas de `levers` están activas a la vez (p. ej. dianas con cuenta
## atrás: hay que acertarlas todas antes de que se apaguen). Al lograrlo quedan encendidas para siempre.

@export var levers: Array[NodePath] = []
@export var targets: Array[NodePath] = []

var solved := false
var _flag := ""


func _ready() -> void:
	_flag = "levergroup:%s:%s" % [TreeArt.room_id_of(self), name]
	for p in levers:
		var l := get_node_or_null(p) as WaterSwitch
		if l:
			l.toggled.connect(func(_a: bool): _check())
	var w := TreeArt.world_of(self)
	if w != null and int(w.get_flag(_flag, 0)) > 0:
		_solve.call_deferred(false)


func _check() -> void:
	if solved:
		return
	for p in levers:
		var l := get_node_or_null(p) as WaterSwitch
		if l == null or not l.active:
			return
	_solve(true)


func _solve(fresh: bool) -> void:
	solved = true
	for p in levers:
		var l := get_node_or_null(p) as WaterSwitch
		if l:
			l.auto_reset_time = 0.0
			l._timer = null  # cancela la cuenta atrás pendiente
			l.one_shot = true
			if not l.active:
				l.active = true
				l._apply(false)
	if fresh:
		AudioManager.play_sfx(&"gate_open", -2.0)
		var w := TreeArt.world_of(self)
		if w != null:
			w.set_flag(_flag, 1)
	for p in targets:
		var t := get_node_or_null(p)
		if t and t.has_method("set_open"):
			t.set_open(true)
