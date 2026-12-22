class_name AimGuide
extends Node2D
## Guía de puntería del arco: puntitos en línea recta hacia donde irá la flecha. Se alarga con la carga y se
## corta donde la flecha chocaría.

const GAP := 13.0
const LENGTH_MIN := 60.0
const LENGTH_MAX := 260.0

var _from := Vector2.ZERO
var _dir := Vector2.RIGHT
var _length := 0.0
var _charge := 0.0
var _blocked := false


func _ready() -> void:
	z_index = 6
	visible = false


## `from` = salida de la flecha y `body` = centro de Erek a esa altura (los dos relativos a Erek).
func show_path(from: Vector2, dir: Vector2, charge: float, body: Vector2) -> void:
	_from = from
	_dir = dir
	_charge = charge
	_length = lerpf(LENGTH_MIN, LENGTH_MAX, charge)
	var hit := Arrow.trace(get_world_2d().direct_space_state, to_global(body), to_global(from + dir * _length))
	_blocked = not hit.is_empty()
	if _blocked:
		_length = maxf((to_local(hit["position"]) - from).dot(dir), 0.0)
	visible = true
	queue_redraw()


func _draw() -> void:
	var full := lerpf(LENGTH_MIN, LENGTH_MAX, _charge)
	var d := GAP
	while d < _length:
		_dot(_from + _dir * d, (0.5 + 0.5 * _charge) * (1.0 - 0.75 * d / full))
		d += GAP
	if _blocked and _length > 4.0:
		_dot(_from + _dir * _length, 0.5 + 0.5 * _charge)  # dónde se va a clavar


func _dot(p: Vector2, a: float) -> void:
	var q := p.round()
	draw_rect(Rect2(q - Vector2(2, 2), Vector2(4, 4)), Color(0.06, 0.04, 0.08, a * 0.8))
	draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.92, 0.7, minf(a + 0.2, 1.0)))
