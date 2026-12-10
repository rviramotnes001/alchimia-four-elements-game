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
## válvulas en el orden correcto (la solución más corta usa 12 golpes). Comprobado: no se puede quedar atascado.

signal levels_changed

@export var platforms: Array[NodePath] = []
@export var start_levels: Array[int] = [0, 0, 0]
@export var step: float = 40.0
@export_range(1, 6) var max_level: int = 3
@export var move_time: float = 0.6

var levels: Array[int] = []
var _nodes: Array[Node2D] = []
var _tweens: Array = []


func _ready() -> void:
	_nodes.clear()
	for p in platforms:
		_nodes.append(get_node_or_null(p) as Node2D)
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
	var pole := n.get_node_or_null("Pole") as Line2D
	if pole:
		pole.points = PackedVector2Array([Vector2(0, 6), Vector2(0, step * level_f)])
