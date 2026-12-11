@tool
class_name AlchemyProp
extends Sprite2D
## Ruinas de los alquimistas (art/Decorations/alchemy/): el sello visual del juego. Se colocan a mano en las
## salas (nodo Alquimia), fijas en el mundo, detrás de Erek. El origen es la esquina superior izquierda; la base
## del dibujo es el borde de abajo (ponla a la altura del suelo).
## REGLA DE LECTURA: en este juego lo que BRILLA se puede usar (puzzles, murales, cofres). Por eso la decoración
## va APAGADA por defecto (grabados del color de la piedra, sin brillo): se ve antigua y no parece interactiva.
## `glow = true` solo cuando la pieza sí es parte de algo que el jugador usa (un puzzle, una placa que se lee...).

const DIR := "res://art/Decorations/alchemy/"
const PIECES := ["alchemy_stele_00", "alchemy_stele_01", "alchemy_pedestal_00", "alchemy_circle_floor_00",
	"alchemy_arch_00", "alchemy_alembic_00", "alchemy_pipes_00"]
const GLOWS := ["alchemy_stele_00", "alchemy_stele_01", "alchemy_pedestal_00", "alchemy_circle_floor_00", "alchemy_arch_00"]

@export_enum("estela", "estela_rota", "pedestal_cristal", "losa_circulo", "arco", "alambique", "tubos")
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
@export var glow := false:
	set(v):
		glow = v
		_apply()

var _glow: Sprite2D
var _t := 0.0


func _ready() -> void:
	_apply()
	_t = fmod(position.x * 0.013, TAU)


func _apply() -> void:
	var name_: String = PIECES[clampi(piece, 0, PIECES.size() - 1)]
	texture = load(DIR + ("" if glow else "apagado/") + name_ + ".png")
	centered = false
	flip_h = flip
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = 2 if in_front else -2
	if _glow:
		_glow.queue_free()
		_glow = null
	if glow and name_ in GLOWS and not Engine.is_editor_hint():
		_glow = Sprite2D.new()
		_glow.texture = load(DIR + "glow/" + name_ + ".png")
		_glow.centered = false
		_glow.position = Vector2(-8, -8)
		_glow.flip_h = flip
		_glow.material = TreeArt.additive()
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_glow)


func _process(delta: float) -> void:
	if _glow:
		_t += delta
		_glow.modulate.a = 0.55 + 0.35 * sin(_t * 1.4)
