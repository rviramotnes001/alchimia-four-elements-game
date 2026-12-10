@tool
class_name DamPuzzle
extends Node2D
## Puzzle de la presa (C5). TODO está en la escena para editarlo en el editor:
##   Agua (WaterZone, solo dibujo: su CollisionShape2D marca el ancho y la altura MÁXIMA del agua),
##   Flotante (plataforma que sube con el agua), repisas (dam_shelf.tscn), válvulas (valve.tscn),
##   Medidor (dibujo), Muro (Gate de salida) y PalancaCornisa (la palanca que abre el Muro).
## El origen de este nodo es el FONDO del estanque (el agua llena de y = 0 hacia arriba).
## Cada válvula (nodo Valve, en cualquier sitio bajo este nodo) tiene `level_change`: lo que sube/baja el agua.
## El nivel va de 0 a max_level y cada nivel sube el agua `step` px.

signal level_changed(new_level: int)

@export var step: float = 40.0
@export_range(1, 6) var max_level: int = 3
@export_range(0, 6) var start_level: int = 0

var level := 0
var level_f := 0.0:
	set(v):
		level_f = v
		_place()
		queue_redraw()
var _tween: Tween
var _platform: Node2D
var _platform_y := 0.0
var _water: Node2D
var _shape: CollisionShape2D
var _full_size := Vector2(192, 120)


func _ready() -> void:
	_platform = get_node_or_null("Flotante") as Node2D
	_water = get_node_or_null("Agua") as Node2D
	if _platform:
		_platform_y = _platform.position.y
	if Engine.is_editor_hint():
		return  # en el editor se ve la escena tal como está (agua a la altura máxima)
	_shape = _water.get_node("CollisionShape2D") as CollisionShape2D if _water else null
	if _shape:
		_shape.shape = (_shape.shape as RectangleShape2D).duplicate()
		_full_size = (_shape.shape as RectangleShape2D).size
	for v in find_children("*", "Valve", true, false):
		v.pulled.connect(change_level.bind((v as Valve).level_change))
	level = clampi(start_level, 0, max_level)
	level_f = float(level)


func change_level(delta_: int) -> void:
	set_level(clampi(level + delta_, 0, max_level))


func set_level(l: int) -> void:
	if l == level:
		return
	level = l
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "level_f", float(l), 0.5 + 0.35 * absf(float(l) - level_f))\
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	level_changed.emit(l)


func _place() -> void:
	if Engine.is_editor_hint():
		return
	if _platform:
		_platform.position.y = _platform_y - step * level_f
	if _shape:
		var h := maxf(step * level_f, 0.5)
		(_shape.shape as RectangleShape2D).size = Vector2(_full_size.x, h)
		_shape.position = Vector2(_shape.position.x, -h * 0.5)


## Marcas del medidor (una por nivel; se rellenan hasta el nivel actual).
func _draw() -> void:
	var g := get_node_or_null("Medidor") as Node2D
	if g == null:
		return
	for i in max_level:
		var on := float(i) < level_f + 0.01 if not Engine.is_editor_hint() else false
		var c := Color(0.35, 0.9, 1.0) if on else Color(0.15, 0.22, 0.28)
		draw_rect(Rect2(g.position + Vector2(-3, -9.0 - 9.0 * i), Vector2(6, 4)), c, true)
