class_name SequenceLock
extends Node2D
## Cerradura de secuencia: hay que golpear las runas de `order` en ese orden. Un error las apaga todas.
## Dibuja un panel con los colores del orden correcto (la pista). Al resolverse abre `targets`.

@export var order: Array[NodePath] = []
@export var targets: Array[NodePath] = []
@export var inverse_targets: Array[NodePath] = []
## true = el panel no revela los colores: la pista está en un mural de otra sala (solo se ilumina lo ya acertado).
@export var hide_hint: bool = false

var solved := false
var _idx := 0
var _plate: Sprite2D
var _flag := ""


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	if not Engine.is_editor_hint():
		_flag = "lock:%s:%s" % [TreeArt.room_id_of(self), name]
		var w := TreeArt.world_of(self)
		if w != null and int(w.get_flag(_flag, 0)) > 0:
			_restore_solved.call_deferred()
	queue_redraw.call_deferred()


## Al volver a la sala (p. ej. tras morir) un puzzle ya resuelto sigue resuelto, igual que su compuerta.
func _restore_solved() -> void:
	solved = true
	_idx = order.size()
	for p in order:
		var r := get_node_or_null(p) as Rune
		if r:
			r.set_lit(true)
	_open_all(true)
	queue_redraw()


func rune_hit(rune: Rune) -> void:
	if solved:
		return
	var expected := get_node_or_null(order[_idx])
	if rune == expected:
		rune.set_lit(true)
		_idx += 1
		if _idx >= order.size():
			solved = true
			var w := TreeArt.world_of(self)
			if w != null:
				w.set_flag(_flag, 1)
			_open_all(true)
		queue_redraw()
	else:
		AudioManager.play_sfx(&"puzzle_wrong", -14.0)  # orden equivocado
		_idx = 0
		for p in order:
			var r := get_node_or_null(p) as Rune
			if r:
				r.flash_wrong()
		queue_redraw()


func _open_all(value: bool) -> void:
	for path in targets:
		var t := get_node_or_null(path)
		if t and t.has_method("set_open"):
			t.set_open(value)
	for path in inverse_targets:
		var t := get_node_or_null(path)
		if t and t.has_method("set_open"):
			t.set_open(not value)


## Panel de pista: la placa de piedra tiene 3 huecos redondos (centros a 12.5, 25.5 y 38.5 px del borde
## izquierdo y a 15 px del borde superior); cada runa del orden pone su color en un hueco. Con otro número de
## runas no hay arte que encaje, así que se dibuja un panel liso con un cuadro por runa.
const PLATE_SIZE := Vector2(50, 30)
const HOLE_X := [12.5, 25.5, 38.5]
const HOLE_Y := 15.0


func _draw() -> void:
	var n := order.size()
	var art := "res://art/Puzzle/lock_solved.png" if solved else "res://art/Puzzle/lock_locked.png"
	var use_art := n == 3 and ResourceLoader.exists(art)
	if _plate == null and use_art:
		_plate = Sprite2D.new()
		_plate.centered = false
		_plate.show_behind_parent = true
		_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_plate)
	if _plate:
		_plate.visible = use_art
		if use_art:
			_plate.texture = load(art)
			_plate.position = Vector2(-PLATE_SIZE.x / 2.0, -PLATE_SIZE.y)
	if use_art:
		for i in n:
			var center := Vector2(-PLATE_SIZE.x / 2.0 + HOLE_X[i], -PLATE_SIZE.y + HOLE_Y)
			var c := _rune_color(i)
			if not solved and i >= _idx:
				c = Color(0.14, 0.15, 0.2) if hide_hint else c.darkened(0.45)
			draw_circle(center, 3.4, c)
			if i < _idx or solved:
				draw_circle(center + Vector2(-1, -1), 1.1, Color(1, 1, 1, 0.8))
		return
	var w := 12.0
	var x0 := -n * w * 0.5
	draw_rect(Rect2(x0 - 3, -w - 3, n * w + 6, w + 6), Color(0.15, 0.13, 0.17), true)
	for i in n:
		var c := _rune_color(i)
		if not solved and i >= _idx:
			c = Color(0.14, 0.15, 0.2) if hide_hint else c.darkened(0.2)
		draw_rect(Rect2(x0 + i * w + 1, -w - 1, w - 2, w - 2), c, true)
		if i < _idx or solved:
			draw_rect(Rect2(x0 + i * w + 1, -w - 1, w - 2, 3), Color(1, 1, 1, 0.6), true)


func _rune_color(i: int) -> Color:
	var r := get_node_or_null(order[i]) as Rune
	return r.rune_color if r else Color.GRAY
