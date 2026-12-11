@tool
class_name ZoneProp
extends Sprite2D
## Piezas propias de cada zona (art/Decorations/zones/): lo que hace que cada zona tenga objetos únicos.
## Se colocan a mano (nodo DecorZona en cada sala), fijas en el mundo, detrás de Erek. El origen es la esquina
## superior izquierda; el borde de abajo del dibujo es la base (ponlo a la altura del suelo).
## No brillan: son decoración (en este juego lo que brilla se usa).

const DIR := "res://art/Decorations/zones/"
const PIECES := ["b_column_00", "b_statue_00", "c_waterwheel_00", "c_leafpile_00", "d_mushroom_giant_00",
	"d_roots_00", "e_shrine_00", "e_reeds_00", "golem_pillar_00", "golem_rubble_00"]

@export_enum("B_columna", "B_estatua", "C_rueda_agua", "C_hojas", "D_hongo_gigante", "D_raices", "E_santuario",
	"E_juncos", "Golem_pilar", "Golem_escombros")
var piece: int = 0:
	set(v):
		piece = v
		_apply()
@export var flip := false:
	set(v):
		flip = v
		_apply()
## Delante de Erek (solo donde no camina). Normalmente detrás.
@export var in_front := false:
	set(v):
		in_front = v
		_apply()


func _ready() -> void:
	_apply()


func _apply() -> void:
	texture = load(DIR + PIECES[clampi(piece, 0, PIECES.size() - 1)] + ".png")
	centered = false
	flip_h = flip
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = 2 if in_front else -2
