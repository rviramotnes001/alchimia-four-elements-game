class_name PixelCamera
extends Camera2D
## Cámara pixel-perfect que sigue a su padre (el jugador).
## Con aspecto "expand" el ancho visible puede ser impar (p. ej. 745 px), y entonces la esquina de la
## vista cae en medios pixeles: suelo, jugador y fondo se redondean distinto y "tiemblan" 1 px.
## Aquí la esquina superior izquierda de la vista siempre queda en un pixel entero (también contra
## los límites de la sala, que son enteros). Sin suavizado de posición.
##
## Extras (sin temblor, todo con transiciones suaves):
##  - Zonas de vistazo (CameraZone): al entrar la cámara se aleja y puede encuadrar un punto de interés;
##    al salir vuelve al encuadre normal. Se usan poco, solo donde importa informar al jugador.
##  - Enfoque de combate: con un enemigo cerca, el encuadre se desplaza un poco hacia él.

@export var follow_offset := Vector2(0, -72)  # cámara más arriba que Erek: se ve menos tierra negra abajo y más escena
## Suavizado del seguimiento (mayor = más pegada al jugador). Vertical más lento que horizontal.
@export var follow_speed_x := 5.0
@export var follow_speed_y := 3.5
## Adelanto horizontal hacia donde mira el jugador (px) y qué tan suave se mueve.
@export var look_ahead := 60.0  # antes 36: ves antes lo que viene
@export var look_speed := 2.0
## Zona vertical muerta: la cámara ignora saltos pequeños y sigue el nivel del suelo.
@export var up_slack := 56.0
@export var down_slack := 28.0
## Qué tan rápido se acerca el zoom y el encuadre a su objetivo (mayor = más rápido).
@export var blend_speed := 2.2
## Radio y desplazamiento máximo del enfoque de combate (px).
@export var combat_radius := 150.0
@export var combat_pull := 0.3
@export var combat_max_shift := 40.0

## Mirar abajo al caer: con caída rápida la cámara baja antes para ver dónde vas a aterrizar.
@export var fall_look := 72.0
@export var fall_look_speed := 3.0
## Asomarse: quieto en el suelo y manteniendo arriba (flecha / palanca) o abajo, la cámara se asoma.
@export var peek_distance := 72.0
@export var peek_delay := 0.35
@export var peek_speed := 2.5
## "Mostrar la puerta": tiempo que la cámara se queda mirando un punto (ida y vuelta aparte).
@export var show_hold := 0.9
@export var show_speed := 3.0

## El zoom-out de las CameraZone está apagado (se veía feo y con shake); las zonas con `has_focus` siguen
## encuadrando su punto. Poner en true para volver al zoom.
const ZONE_ZOOM_ENABLED := true
## Zoom de zona: transición suave de ZOOM_TIME segundos (smoothstep: arranca y frena gradual, como en Insignia),
## disparada con histéresis para que no parpadee en el borde.
const ZOOM_TIME := 1.15
const ZONE_ENTER := 0.45
const ZONE_EXIT := 0.15

var _target: Node2D
var _zone: Node = null          # CameraZone activa (o null)
var _zoom_value := 1.0
var _zone_on := false
var _zoom_from := 1.0
var _zoom_to := 1.0
var _zoom_t := 1.0
var _focus_weight := 0.0        # 0 = sigue al jugador, 1 = encuadra el punto de la zona
var _combat_shift := Vector2.ZERO
var _combat_timer := 0.0
var _combat_goal := Vector2.ZERO
var _pos := Vector2.ZERO        # centro suavizado de la cámara (antes de redondear al pixel)
var _look := 0.0                # adelanto horizontal suavizado
var _ref_y := 0.0               # nivel del suelo que sigue la cámara en vertical
var _started := false
var _fall := 0.0                # desplazamiento suavizado por caída
var _peek := 0.0                # desplazamiento suavizado por asomarse
var _peek_t := 0.0              # tiempo manteniendo arriba/abajo quieto
var _show_point := Vector2.ZERO
var _show_w := 0.0              # 0 = normal, 1 = mirando _show_point
var _show_left := 0.0           # segundos que quedan mirando (mientras > 0 el peso sube)
var _shake_t := 0.0
var _shake_len := 0.0
var _shake_amp := 0.0


## Temblor breve de cámara (impactos fuertes). Se suma al encuadre en pixeles enteros.
func shake(amplitude: float = 3.0, duration: float = 0.18) -> void:
	if amplitude >= _shake_amp * (_shake_t / maxf(_shake_len, 0.001)):
		_shake_amp = amplitude
		_shake_t = duration
		_shake_len = duration


## La cámara va a mirar un punto (p. ej. una puerta que se acaba de abrir) y luego vuelve sola.
func show_point(world_point: Vector2, hold: float = -1.0) -> void:
	_show_point = world_point
	_show_left = show_hold if hold < 0.0 else hold


## ¿La cámara está mostrando otro punto (p. ej. la puerta que abrió una palanca)? Mientras tanto Erek no se mueve,
## hasta que la cámara vuelve casi a él.
func is_showing() -> bool:
	return _show_left > 0.0 or _show_w > 0.08


## ¿Este punto ya se ve en pantalla (con un margen)?
func is_point_visible(world_point: Vector2, margin: float = 24.0) -> bool:
	var half := get_viewport_rect().size * 0.5 / zoom
	var r := Rect2(global_position - half, half * 2.0).grow(-margin)
	return r.has_point(world_point)


## Atajos para llamar desde cualquier script: la cámara activa del juego.
static func current(node: Node) -> PixelCamera:
	var c := node.get_viewport().get_camera_2d() if node.is_inside_tree() else null
	return c as PixelCamera


func _ready() -> void:
	top_level = true
	_target = get_parent() as Node2D
	snap_now()


## En el paso de física, igual que el jugador: así cámara y jugador avanzan sincronizados (sin temblor
## relativo aunque la pantalla vaya a otra frecuencia).
func _physics_process(delta: float) -> void:
	if _target == null:
		return
	_update_blend(delta)
	_follow(delta)
	_apply()


## El zoom corre a la frecuencia de la pantalla (no a la de física) para que no se vea a saltos.
func _process(delta: float) -> void:
	if not ZONE_ZOOM_ENABLED or _target == null or not _started:
		return
	if _zoom_t < 1.0:
		_zoom_t = minf(_zoom_t + delta / ZOOM_TIME, 1.0)
		var k := _zoom_t * _zoom_t * (3.0 - 2.0 * _zoom_t)
		_zoom_value = lerpf(_zoom_from, _zoom_to, k)
		if _zoom_t >= 1.0:
			_zoom_value = _zoom_to
		zoom = Vector2(_zoom_value, _zoom_value)
		_apply()


## La zona avisa al entrar/salir el jugador.
func set_zone(zone: Node) -> void:
	_zone = zone


func clear_zone(zone: Node) -> void:
	if _zone == zone:
		_zone = null


## Al cambiar de sala: sin zona y sin transición.
func reset_view() -> void:
	_zone = null
	_zone_on = false
	_zoom_from = 1.0
	_zoom_to = 1.0
	_zoom_t = 1.0
	_zoom_value = 1.0
	_focus_weight = 0.0
	_combat_shift = Vector2.ZERO
	_started = false
	_fall = 0.0
	_peek = 0.0
	_show_w = 0.0
	_show_left = 0.0
	_shake_t = 0.0
	zoom = Vector2.ONE


# ---------------------------------------------------------------- Primer plano (momentos especiales)
## La cámara se acerca rápido a un punto (p. ej. Erek levantando un objeto importante) y luego vuelve.
## Zoom entero (2x) para que el pixel art quede nítido al terminar de acercarse.
var _close := 0.0          # zoom del primer plano; 0 = sin primer plano
var _close_w := 0.0        # 0..1: cuánto manda el primer plano (suave al entrar y salir)
var _close_point := Vector2.ZERO
var _close_level := 2.0


func close_up(point: Vector2, level := 2.0) -> void:
	_close = level
	_close_point = point


func end_close_up() -> void:
	_close = 0.0


func _update_blend(delta: float) -> void:
	var goal_zoom := 1.0
	var goal_focus := 0.0
	if _zone != null:
		var w: float = _zone.weight_at(_target.global_position)
		if ZONE_ZOOM_ENABLED:
			_zone_on = w > (ZONE_EXIT if _zone_on else ZONE_ENTER)
			goal_zoom = _zone.zoom_level if _zone_on else 1.0
		goal_focus = w if _zone.has_focus else 0.0
	if ZONE_ZOOM_ENABLED:
		if not is_equal_approx(goal_zoom, _zoom_to):
			_zoom_from = _zoom_value
			_zoom_to = goal_zoom
			_zoom_t = 0.0
	else:
		_zoom_value = lerpf(_zoom_value, goal_zoom, 1.0 - exp(-blend_speed * delta))
		if absf(_zoom_value - goal_zoom) < 0.003:
			_zoom_value = goal_zoom
	_focus_weight = lerpf(_focus_weight, goal_focus, 1.0 - exp(-blend_speed * delta))
	_close_w = move_toward(_close_w, 1.0 if _close > 0.0 else 0.0, delta * 3.0)
	var cw := _close_w * _close_w * (3.0 - 2.0 * _close_w)  # arranca y frena suave
	if _close > 0.0:
		_close_level = _close
	zoom = Vector2.ONE * lerpf(_zoom_value, _close_level, cw)
	# Enfoque de combate: solo con zoom normal, para no mezclar efectos.
	_combat_timer -= delta
	if _combat_timer <= 0.0:
		_combat_timer = 0.15
		_combat_goal = _find_combat_shift() if _zone == null else Vector2.ZERO
	_combat_shift = _combat_shift.lerp(_combat_goal, 1.0 - exp(-2.0 * delta))


func _find_combat_shift() -> Vector2:
	var world := get_tree().get_first_node_in_group("world")
	if world == null or world.get("current_room") == null:
		return Vector2.ZERO
	var enemies = world.current_room.get_node_or_null("Enemies")
	if enemies == null:
		return Vector2.ZERO
	var best: Node2D = null
	var best_d := combat_radius
	for e in enemies.get_children():
		if not (e is Node2D) or not e.is_inside_tree():
			continue
		var d := (e as Node2D).global_position.distance_to(_target.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best == null:
		return Vector2.ZERO
	var pull := (best.global_position - _target.global_position) * combat_pull
	return pull.limit_length(combat_max_shift)


## Objetivo de la cámara (sin suavizar): jugador + adelanto + nivel del suelo + enfoque de combate/zona.
func _goal(delta: float) -> Vector2:
	var p := _target.global_position
	var on_floor: bool = _target.has_method("is_on_floor") and _target.is_on_floor()
	if not _started or on_floor:
		_ref_y = p.y if not _started else lerpf(_ref_y, p.y, 1.0 - exp(-8.0 * delta))
	var y := clampf(p.y, _ref_y - up_slack, _ref_y + down_slack)
	# Si cae más abajo del margen (caída larga), la cámara lo sigue sin límite.
	if p.y > _ref_y + down_slack:
		y = p.y
	var goal := Vector2(p.x + _look, y + _fall + _peek) + follow_offset + _combat_shift
	if _show_w > 0.001:
		goal = goal.lerp(_show_point, _show_w)
	if _zone != null and _zone.has_focus and _focus_weight > 0.0:
		goal = goal.lerp(_zone.focus_world_point(), _focus_weight)
	if _close_w > 0.0:
		goal = goal.lerp(_close_point, _close_w * _close_w * (3.0 - 2.0 * _close_w))
	return _clamp_to_limits(goal)


func _clamp_to_limits(c: Vector2) -> Vector2:
	var half := get_viewport_rect().size * 0.5 / zoom
	var lo_x := limit_left + half.x
	var hi_x := limit_right - half.x
	var lo_y := limit_top + half.y
	var hi_y := limit_bottom - half.y
	c.x = (lo_x + hi_x) * 0.5 if lo_x > hi_x else clampf(c.x, lo_x, hi_x)
	c.y = (lo_y + hi_y) * 0.5 if lo_y > hi_y else clampf(c.y, lo_y, hi_y)
	return c


func _follow(delta: float) -> void:
	var face: float = float(_target.get("facing"))
	var moving: bool = absf(_target.velocity.x) > 20.0 if _target is CharacterBody2D else true
	if moving:
		_look = lerpf(_look, face * look_ahead, 1.0 - exp(-look_speed * delta))
	_update_extras(delta)
	var g := _goal(delta)
	if not _started:
		_pos = g
		_started = true
	else:
		_pos.x = lerpf(_pos.x, g.x, 1.0 - exp(-follow_speed_x * delta))
		_pos.y = lerpf(_pos.y, g.y, 1.0 - exp(-follow_speed_y * delta))


func _update_extras(delta: float) -> void:
	var body := _target as CharacterBody2D
	var vy := body.velocity.y if body else 0.0
	var on_floor := body != null and body.is_on_floor()
	# Caída: a partir de 150 px/s empieza a mirar abajo, al máximo con la caída a tope (~380 px/s).
	var fall_goal := 0.0 if on_floor else clampf((vy - 150.0) / 220.0, 0.0, 1.0) * fall_look
	_fall = lerpf(_fall, fall_goal, 1.0 - exp(-fall_look_speed * delta))
	# Asomarse.
	var dir := 0.0
	if on_floor and body and absf(body.velocity.x) < 5.0:
		if InputMap.has_action(&"move_up") and Input.is_action_pressed(&"move_up"):
			dir = -1.0
		elif Input.is_action_pressed(&"move_down"):
			dir = 1.0
	_peek_t = _peek_t + delta if dir != 0.0 else 0.0
	var peek_goal := dir * peek_distance if _peek_t >= peek_delay else 0.0
	_peek = lerpf(_peek, peek_goal, 1.0 - exp(-peek_speed * delta))
	# Mostrar un punto.
	if _show_left > 0.0:
		if _show_w > 0.9:
			_show_left -= delta
		_show_w = lerpf(_show_w, 1.0, 1.0 - exp(-show_speed * delta))
	else:
		_show_w = lerpf(_show_w, 0.0, 1.0 - exp(-show_speed * delta))
		if _show_w < 0.002:
			_show_w = 0.0
	_shake_t = maxf(_shake_t - delta, 0.0)


## Coloca la cámara ya, sin transición (cambio de sala, reaparecer).
func snap_now() -> void:
	if _target == null:
		return
	_started = false
	_combat_shift = Vector2.ZERO
	_look = 0.0
	var g := _goal(0.016)
	_pos = g
	_started = true
	_apply()


## Aplica _pos redondeado al pixel: la esquina superior izquierda de la vista siempre en pixel entero.
func _apply() -> void:
	var half := get_viewport_rect().size * 0.5 / zoom
	if _zoom_t < 1.0:
		# Durante el zoom no se redondea al píxel (el redondeo con zoom fraccionario es lo que hacía "shake").
		global_position = _pos
	else:
		var sh := Vector2.ZERO
		if _shake_t > 0.0:
			var a := _shake_amp * (_shake_t / maxf(_shake_len, 0.001))
			sh = Vector2(roundf(randf_range(-a, a)), roundf(randf_range(-a, a)))
		global_position = Vector2(
			roundf(_pos.x) + (half.x - floorf(half.x)),
			roundf(_pos.y) + (half.y - floorf(half.y))) + sh
	force_update_scroll()
