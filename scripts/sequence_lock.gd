class_name SequenceLock
extends Node2D
## Cerradura de secuencia: hay que golpear las runas de `order` en ese orden. Un error las apaga todas.
## Dibuja un panel con los colores del orden correcto (la pista). Al resolverse abre `targets`.

@export var order: Array[NodePath] = []
@export var targets: Array[NodePath] = []
@export var inverse_targets: Array[NodePath] = []

var solved := false
var _idx := 0


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	queue_redraw.call_deferred()


func rune_hit(rune: Rune) -> void:
	if solved:
		return
	var expected := get_node_or_null(order[_idx])
	if rune == expected:
		rune.set_lit(true)
		_idx += 1
		if _idx >= order.size():
			solved = true
			_open_all(true)
		queue_redraw()
	else:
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


## Panel de pista: un cuadrado por runa, en orden; los ya acertados se ven brillantes.
func _draw() -> void:
	var n := order.size()
	var w := 12.0
	var x0 := -n * w * 0.5
	draw_rect(Rect2(x0 - 3, -w - 3, n * w + 6, w + 6), Color(0.15, 0.13, 0.17), true)
	for i in n:
		var r := get_node_or_null(order[i]) as Rune
		var c := r.rune_color if r else Color.GRAY
		if not solved and i >= _idx:
			c = c.darkened(0.2)
		draw_rect(Rect2(x0 + i * w + 1, -w - 1, w - 2, w - 2), c, true)
		if i < _idx or solved:
			draw_rect(Rect2(x0 + i * w + 1, -w - 1, w - 2, 3), Color(1, 1, 1, 0.6), true)
