@tool
class_name PlatformPuzzle
extends Node2D
## Puzzle de plataformas elevadoras (C5, "La presa"). Todo está en la escena para editarlo:
##   `platforms`: las plataformas elevadoras (scenes/lift_platform.tscn). Cada una tiene un nivel 0..max_level
##   y sube `step` px por nivel (nivel 0 = apoyada en el suelo del foso, el origen y = 0 de este nodo).
##   Válvulas (scenes/valve.tscn, en cualquier sitio bajo este nodo): su lista `effects` dice cuánto cambia
##   cada plataforma al golpearla, en el MISMO orden que `platforms` (p. ej. [0, -1, -1] = B baja, C baja).
##   El nivel se queda entre 0 y max_level. Las repisas fijas son dam_shelf.tscn.
## Reto: llegar a la cornisa alta; solo se alcanza desde una plataforma al nivel 3. Hay que combinar las
## válvulas en el orden correcto (la solución más corta usa 11 golpes). Comprobado: no se puede quedar atascado.

signal levels_changed

@export var platforms: Array[NodePath] = []
@export var start_levels: Array[int] = [0, 0, 0]
@export var step: float = 48.0
@export_range(1, 6) var max_level: int = 3
@export var move_time: float = 0.6

var levels: Array[int] = []
var _nodes: Array[Node2D] = []
var _tweens: Array = []


## Lectura del puzzle: cada válvula lleva un cartel con una flecha por plataforma (izquierda→derecha =
## A, B, C, en el color de esa plataforma) y cada plataforma lleva su marca de color. Así se razona, no se adivina.
const COLORS := [Color(0.98, 0.72, 0.25), Color(0.45, 0.92, 0.5), Color(0.72, 0.55, 1.0)]
var _markers: Node2D


func _ready() -> void:
	_nodes.clear()
	for p in platforms:
		_nodes.append(get_node_or_null(p) as Node2D)
	_markers = Node2D.new()  # sin owner: no se guarda en la escena (también se ve en el editor)
	_markers.z_index = -2
	_markers.draw.connect(_draw_markers)
	add_child(_markers)
	if Engine.is_editor_hint():
		return
	PuzzleSpace.clear_decor(self, 150.0)  # oculta adornos pequeños que tapan las válvulas
	levels.clear()
	for i in _nodes.size():
		var l := clampi(start_levels[i] if i < start_levels.size() else 0, 0, max_level)
		levels.append(l)
		_tweens.append(null)
		_set_height(i, float(l))
	for v in find_children("*", "Valve", true, false):
		var valve := v as Valve
		if valve.effects.size() > 0:
			valve.pulled.connect(apply_effects.bind(valve.effects))


func apply_effects(effects: Array) -> void:
	var changed := false
	for i in mini(_nodes.size(), effects.size()):
		var nl := clampi(levels[i] + int(effects[i]), 0, max_level)
		if nl != levels[i]:
			levels[i] = nl
			changed = true
			_move(i, float(nl))
	if changed:
		AudioManager.play_sfx(&"platform_move", -14.0, 0.05)
		levels_changed.emit()


func _move(i: int, target: float) -> void:
	if _tweens[i]:
		(_tweens[i] as Tween).kill()
	var from := -_nodes[i].position.y / step
	var tw := create_tween()
	tw.tween_method(_set_height.bind(i), from, target, move_time * maxf(0.5, absf(target - from)))\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tweens[i] = tw


## Altura en niveles (puede ser decimal mientras se mueve). Alarga el poste que la sostiene.
func _set_height(level_f: float, i: int) -> void:
	var n := _nodes[i]
	if n == null:
		return
	n.position.y = -step * level_f
	if _markers:
		_markers.queue_redraw()
	var pole := n.get_node_or_null("Pole") as Line2D
	if pole:
		pole.points = PackedVector2Array([Vector2(0, 6), Vector2(0, step * level_f)])


func _draw_markers() -> void:
	for i in _nodes.size():
		var n := _nodes[i]
		if n:
			_markers.draw_rect(Rect2(n.position + Vector2(-6, 3), Vector2(12, 4)), COLORS[i % 3], true)
			_markers.draw_rect(Rect2(n.position + Vector2(-6, 3), Vector2(12, 1)), Color(1, 1, 1, 0.5), true)
	for v in get_children():
		if not (v is Valve) or (v as Valve).effects.is_empty():
			continue
		var eff: Array[int] = (v as Valve).effects
		var cnt := eff.size()
		var w := 10.0 * cnt + 4.0
		var o := (v as Node2D).position + Vector2(-w / 2.0, -50)
		_markers.draw_rect(Rect2(o, Vector2(w, 13)), Color(0.12, 0.11, 0.15, 0.95), true)
		_markers.draw_rect(Rect2(o, Vector2(w, 13)), Color(0.55, 0.42, 0.26), false, 1.0)
		for i in cnt:
			var c := o + Vector2(7.0 + 10.0 * i, 6.5)
			var col: Color = COLORS[i % 3]
			if eff[i] > 0:
				_markers.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -4), c + Vector2(4, 2), c + Vector2(-4, 2)]), col)
			elif eff[i] < 0:
				_markers.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 4), c + Vector2(4, -2), c + Vector2(-4, -2)]), col)
			else:
				_markers.draw_rect(Rect2(c + Vector2(-2, -0.5), Vector2(4, 1)), col.darkened(0.5), true)
