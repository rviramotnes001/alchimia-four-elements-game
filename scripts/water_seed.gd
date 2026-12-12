@tool
class_name WaterSeed
extends Node2D
## Lugar "para después" (Capítulo 2): planta seca + piedra con el símbolo del Agua grabado.
## En el Capítulo 1 NO hace nada y NO brilla (regla: lo que brilla se usa; esto aún no se puede usar).
## Cuando Erek tenga el poder del Agua, regarla hará crecer una enredadera de `grow_tiles` de alto para
## subir al lugar marcado (pendiente de programar junto con el poder del Agua).
## El origen es el suelo (base de la planta).

@export var grow_tiles: int = 10   # altura a la que llegará la enredadera (en tiles), hasta el premio


func _ready() -> void:
	z_index = -2
	queue_redraw()


func _draw() -> void:
	# Piedra con el símbolo del agua (apagado: gris azulado, sin brillo), a la izquierda de la planta.
	var st := Color8(78, 86, 92)
	var st_l := Color8(104, 112, 118)
	var st_d := Color8(52, 58, 66)
	var sym := Color8(120, 140, 158)
	draw_rect(Rect2(-18, -14, 12, 14), st)
	draw_rect(Rect2(-18, -14, 12, 1), st_l)
	draw_rect(Rect2(-18, -14, 1, 14), st_l)
	draw_rect(Rect2(-7, -14, 1, 14), st_d)
	# gota grabada
	for p in [Vector2(-12, -11), Vector2(-13, -9), Vector2(-12, -9), Vector2(-11, -9), Vector2(-14, -7),
			Vector2(-13, -7), Vector2(-12, -7), Vector2(-11, -7), Vector2(-10, -7), Vector2(-13, -5),
			Vector2(-12, -5), Vector2(-11, -5), Vector2(-14, -6), Vector2(-10, -6), Vector2(-12, -10)]:
		draw_rect(Rect2(p, Vector2.ONE), sym)
	# Planta seca: tallo café con ramitas secas y hojas marchitas.
	var tw := Color8(112, 84, 52)
	var tw_d := Color8(78, 58, 38)
	var leaf := Color8(128, 112, 64)
	for y in range(-16, 0):
		draw_rect(Rect2(2 + (1 if y < -9 else 0), y, 1, 1), tw)
	for p in [Vector2(3, -12), Vector2(4, -13), Vector2(5, -14), Vector2(1, -7), Vector2(0, -8), Vector2(-1, -9),
			Vector2(4, -5), Vector2(5, -6)]:
		draw_rect(Rect2(p, Vector2.ONE), tw_d)
	for p in [Vector2(6, -15), Vector2(-2, -10), Vector2(6, -7), Vector2(3, -17)]:
		draw_rect(Rect2(p, Vector2(2, 1)), leaf)
	draw_rect(Rect2(-1, -1, 7, 1), tw_d)
