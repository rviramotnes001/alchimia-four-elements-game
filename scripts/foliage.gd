@tool
class_name Foliage
extends Sprite2D
## Follaje grande del escenario (arte en art/Decorations/foliage/ajustado/). Es parte del mundo: se queda fijo
## en su lugar, como el terreno. Se coloca a mano en cada sala (nodo Foliage); el origen es la esquina superior
## izquierda del dibujo.
##  - in_front = false: detrás de Erek y detrás del terreno (un arbusto apoyado en el suelo esconde su base).
##  - in_front = true: delante del terreno y de Erek. Solo donde Erek no camina ni pelea (bordes de acantilado,
##    junto a lagos...), para tapar cortes y dar profundidad.

const DIR := "res://art/Decorations/foliage/ajustado/"
const PIECES := ["big_bush_00", "big_bush_01", "cliff_foliage_00", "cliff_foliage_01", "under_foliage_00", "under_foliage_01"]

@export_enum("big_bush_00", "big_bush_01", "cliff_foliage_00", "cliff_foliage_01", "under_foliage_00", "under_foliage_01")
var piece: int = 0:
	set(v):
		piece = v
		_apply()
@export var in_front := false:
	set(v):
		in_front = v
		_apply()
## Delante de Erek: si Erek pasa detrás, la pieza se vuelve medio transparente para que siempre se le vea.
@export var fade_when_behind := true
@export var flip := false:
	set(v):
		flip = v
		_apply()


func _ready() -> void:
	_apply()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not in_front or not fade_when_behind or texture == null:
		return
	var target := 1.0
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p:
		var r := Rect2(global_position, texture.get_size()).grow(-6)
		if r.has_point(p.global_position + Vector2(0, -12)):
			target = 0.4
	modulate.a = move_toward(modulate.a, target, delta * 4.0)


func _apply() -> void:
	texture = load(DIR + PIECES[clampi(piece, 0, PIECES.size() - 1)] + ".png")
	centered = false
	flip_h = flip
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = 2 if in_front else -2
