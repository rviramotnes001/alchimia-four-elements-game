class_name EnemyHealthBar
extends Node2D
## Barra de vida flotante sobre el enemigo (rombo oscuro con gema roja + barra roja con borde claro).
## Se muestra cuando el enemigo está herido o el jugador se acerca, y se desvanece al morir.

const BAR_W := 24.0
const BAR_H := 3.0
const NEAR_DIST := 110.0

var _enemy: Enemy
var _alpha := 0.0
var _shown := 0.0  # vida mostrada (baja suavemente)


func setup(enemy: Enemy) -> void:
	_enemy = enemy
	_shown = float(enemy.health)
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if _enemy == null or not is_instance_valid(_enemy):
		return
	var want := 0.0
	if not _enemy.dead:
		var hurt := _enemy.health < _enemy.max_health
		var near := false
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null:
			near = player.global_position.distance_to(_enemy.global_position) < NEAR_DIST
		want = 1.0 if (hurt or near) else 0.0
	_alpha = move_toward(_alpha, want, delta * 4.0)
	_shown = move_toward(_shown, float(maxi(_enemy.health, 0)), delta * 6.0)
	visible = _alpha > 0.01
	if visible:
		queue_redraw()


func _draw() -> void:
	if _enemy == null:
		return
	var a := _alpha
	var frac := clampf(_shown / float(maxi(_enemy.max_health, 1)), 0.0, 1.0)
	var x0 := -BAR_W * 0.5 + 4.0  # la barra queda centrada contando el rombo
	var light := Color(0.96, 0.88, 0.7, a)
	var dark := Color(0.1, 0.06, 0.1, a * 0.95)
	# Barra: borde claro, fondo oscuro, relleno rojo.
	draw_rect(Rect2(x0 - 1, -1, BAR_W + 2, BAR_H + 2), light)
	draw_rect(Rect2(x0, 0, BAR_W, BAR_H), dark)
	draw_rect(Rect2(x0, 0, roundf(BAR_W * frac), BAR_H), Color(0.82, 0.16, 0.2, a))
	draw_rect(Rect2(x0, 0, roundf(BAR_W * frac), 1), Color(0.95, 0.4, 0.35, a))
	# Marcas por punto de vida.
	if _enemy.max_health > 1 and _enemy.max_health <= 8:
		for i in range(1, _enemy.max_health):
			var tx := x0 + roundf(BAR_W * float(i) / float(_enemy.max_health))
			draw_rect(Rect2(tx, 0, 1, BAR_H), dark)
	# Rombo oscuro con gema roja, a la izquierda.
	var cx := x0 - 5.0
	var cy := BAR_H * 0.5
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 5, cy), Vector2(cx, cy - 5), Vector2(cx + 5, cy), Vector2(cx, cy + 5)]), light)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 4, cy), Vector2(cx, cy - 4), Vector2(cx + 4, cy), Vector2(cx, cy + 4)]), dark)
	draw_rect(Rect2(cx - 1, cy - 1, 2, 2), Color(0.9, 0.2, 0.25, a))
