class_name EnemyHealthBar
extends Node2D
## Barra de vida flotante sobre el enemigo (rombo oscuro con gema roja + barra roja con borde claro).
## Se muestra cuando el enemigo está herido o el jugador se acerca, y se desvanece al morir.
## Al recibir daño: la barra roja baja de golpe, una estela clara la sigue más lento, la barra "da un golpe"
## (crece un instante) y sube el número de daño (ver popup).

const BAR_W := 24.0
const BAR_W_BOSS := 44.0
const BAR_H := 3.0
const NEAR_DIST := 110.0
const GHOST_DELAY := 0.35  # la estela espera un momento antes de empezar a bajar

var _enemy: Enemy
var _alpha := 0.0
var _last := 0.0     # vida del cuadro anterior (para detectar golpes)
var _ghost := 0.0    # estela clara que baja despacio detrás de la barra roja
var _hold := 0.0
var _bump := 0.0
var _flash := 0.0
var _w := BAR_W


func setup(enemy: Enemy) -> void:
	_enemy = enemy
	_last = float(enemy.health)
	_ghost = _last
	_w = BAR_W_BOSS if enemy.max_health >= 150 else BAR_W
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	if _enemy == null or not is_instance_valid(_enemy):
		return
	var hp := float(maxi(_enemy.health, 0))
	if hp < _last:
		_hold = GHOST_DELAY
		_bump = 0.14
		_flash = 0.12
	_last = hp
	if _hold > 0.0:
		_hold -= delta
	elif _ghost > hp:
		_ghost = maxf(hp, _ghost - float(_enemy.max_health) * 0.7 * delta)
	if _ghost < hp:
		_ghost = hp
	_bump = maxf(_bump - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	scale = Vector2.ONE * (1.0 + 0.5 * (_bump / 0.14))
	var want := 0.0
	if not _enemy.dead:
		var hurt := _enemy.health < _enemy.max_health
		var near := false
		var player := get_tree().get_first_node_in_group("player") as Node2D
		if player != null:
			near = player.global_position.distance_to(_enemy.global_position) < NEAR_DIST
		want = 1.0 if (hurt or near) else 0.0
	_alpha = move_toward(_alpha, want, delta * 4.0)
	visible = _alpha > 0.01
	if visible:
		queue_redraw()


func _draw() -> void:
	if _enemy == null:
		return
	var a := _alpha
	var mx := float(maxi(_enemy.max_health, 1))
	var frac := clampf(_last / mx, 0.0, 1.0)
	var gfrac := clampf(_ghost / mx, 0.0, 1.0)
	var x0 := -_w * 0.5 + 4.0  # la barra queda centrada contando el rombo
	var light := Color(0.96, 0.88, 0.7, a)
	var dark := Color(0.1, 0.06, 0.1, a * 0.95)
	# Barra: borde claro (blanco un instante al golpe), fondo oscuro, estela, relleno rojo.
	draw_rect(Rect2(x0 - 1, -1, _w + 2, BAR_H + 2), Color(1, 1, 1, a) if _flash > 0.0 else light)
	draw_rect(Rect2(x0, 0, _w, BAR_H), dark)
	draw_rect(Rect2(x0, 0, roundf(_w * gfrac), BAR_H), Color(1.0, 0.85, 0.4, a))
	draw_rect(Rect2(x0, 0, roundf(_w * frac), BAR_H), Color(0.82, 0.16, 0.2, a))
	draw_rect(Rect2(x0, 0, roundf(_w * frac), 1), Color(0.95, 0.4, 0.35, a))
	# Marcas cada 25 puntos de vida (pequeñas) para ver cuánto falta.
	var step := 25.0 if _enemy.max_health <= 120 else 50.0
	var k := step
	while k < mx:
		draw_rect(Rect2(x0 + roundf(_w * k / mx), 0, 1, BAR_H), Color(dark.r, dark.g, dark.b, a * 0.7))
		k += step
	# Rombo oscuro con gema roja, a la izquierda.
	var cx := x0 - 5.0
	var cy := BAR_H * 0.5
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 5, cy), Vector2(cx, cy - 5), Vector2(cx + 5, cy), Vector2(cx, cy + 5)]), light)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - 4, cy), Vector2(cx, cy - 4), Vector2(cx + 4, cy), Vector2(cx, cy + 4)]), dark)
	draw_rect(Rect2(cx - 1, cy - 1, 2, 2), Color(0.9, 0.2, 0.25, a))


## Número de daño que sube y se desvanece junto al enemigo (dorado y más grande si el golpe es fuerte).
static func popup(parent: Node, pos: Vector2, amount: int) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var big := amount >= 20
	var l := Label.new()
	l.text = str(amount)
	l.z_index = 40
	l.add_theme_font_size_override("font_size", 12 if big else 9)
	l.add_theme_color_override("font_color", Color(1.0, 0.82, 0.3) if big else Color(1, 1, 1))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.08))
	l.add_theme_constant_override("outline_size", 3)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.reset_size()
	parent.add_child(l)
	l.global_position = pos + Vector2(randf_range(-8.0, 8.0) - 6.0, -8.0)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 22.0, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tw.chain().tween_callback(l.queue_free)
