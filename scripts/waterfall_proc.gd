@tool
class_name WaterfallProc
extends Node2D
## Cascada dibujada 100 % por código (sin PNG): color parejo, hilos de agua que caen en píxeles enteros,
## bordes más oscuros, remate redondeado arriba y espuma que se mece abajo.
## El origen del nodo es el CENTRO ARRIBA del chorro (donde sale el agua); `length_px` llega hasta la superficie de la poza.
## Va detrás del agua de la poza y del jugador (z -2); cuando el jugador pasa por dentro se ve a través de una capa tenue.

@export var width_px: int = 32:
	set(v):
		width_px = maxi(v, 8)
		queue_redraw()
@export var length_px: int = 96:
	set(v):
		length_px = maxi(v, 16)
		queue_redraw()

const FALL_Z := -2
const C_BASE := Color("4da6c9")
const C_DARK := Color("2f7ea6")
const C_LIGHT := Color("b4eaf0")
const C_FOAM := Color("eafcff")

var _t := 0.0
var _a := 0.0  # opacidad de la capa que va por delante del jugador
var _over: Node2D
var _splash: CPUParticles2D
var _mist: CPUParticles2D


func _ready() -> void:
	z_index = FALL_Z
	if Engine.is_editor_hint():
		return
	# Capa fina por delante del jugador (solo se ve cuando está dentro del chorro).
	_over = Node2D.new()
	_over.z_as_relative = false
	_over.z_index = 4
	_over.modulate.a = 0.0
	_over.draw.connect(_draw_streaks.bind(_over, 0.55))
	add_child(_over)
	_splash = CPUParticles2D.new()
	_splash.top_level = true
	_splash.emitting = false
	_splash.amount = 12
	_splash.lifetime = 0.45
	_splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_splash.emission_rect_extents = Vector2(6, 1)
	_splash.direction = Vector2(0, -1)
	_splash.spread = 70.0
	_splash.gravity = Vector2(0, 160)
	_splash.initial_velocity_min = 25.0
	_splash.initial_velocity_max = 55.0
	_splash.scale_amount_min = 0.8
	_splash.scale_amount_max = 1.4
	_splash.color = Color(0.9, 1.0, 1.0, 0.7)
	_splash.z_as_relative = false
	_splash.z_index = 5
	add_child(_splash)
	# Neblina en la base.
	_mist = CPUParticles2D.new()
	_mist.position = Vector2(0, length_px - 2)
	_mist.amount = 14
	_mist.lifetime = 1.3
	_mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_mist.emission_rect_extents = Vector2(width_px * 0.4, 2)
	_mist.direction = Vector2(0, -1)
	_mist.spread = 40.0
	_mist.gravity = Vector2(0, -8)
	_mist.initial_velocity_min = 6.0
	_mist.initial_velocity_max = 16.0
	_mist.scale_amount_min = 1.5
	_mist.scale_amount_max = 3.0
	_mist.color = Color(0.85, 1.0, 1.0, 0.3)
	_mist.z_index = 1
	add_child(_mist)


func _process(delta: float) -> void:
	_t += delta
	if not Engine.is_editor_hint() and _over != null:
		var inside := false
		var pl := get_tree().get_first_node_in_group("player") as Node2D
		if pl != null:
			var d := to_local(pl.global_position)
			inside = absf(d.x) < width_px * 0.5 + 6.0 and d.y > -10.0 and d.y < length_px + 24.0
			_splash.global_position = pl.global_position + Vector2(0, -28)
		_a = lerpf(_a, 0.5 if inside else 0.0, minf(1.0, delta * 8.0))
		_over.modulate.a = _a
		_splash.emitting = inside
		_over.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var w := width_px
	var l := length_px
	var x0 := -w / 2
	# Cuerpo: columnas de 1 px con 3 tonos casi iguales (parejo de arriba abajo) y bordes más oscuros.
	for x in w:
		var h := hash(x * 131 + 17)
		var top := 0
		if x == 0 or x == w - 1:
			top = 2
		elif x == 1 or x == w - 2:
			top = 1
		var col := C_BASE
		match h % 3:
			1: col = C_BASE.darkened(0.06)
			2: col = C_BASE.lightened(0.05)
		if x <= 1 or x >= w - 2:
			col = C_DARK
		draw_rect(Rect2(x0 + x, top, 1, l - top), col)
	# Remate: banda clara arriba (donde sale el agua), con las esquinas redondeadas.
	for x in range(2, w - 2):
		draw_rect(Rect2(x0 + x, 0, 1, 3), C_LIGHT if (x + int(_t * 6.0)) % 5 != 0 else C_BASE.lightened(0.25))
	_draw_streaks(self, 1.0)
	# Espuma abajo: bloques que se mecen sobre la superficie.
	var n := w / 3
	for i in n:
		var bob := roundf(sin(_t * 4.0 + i * 1.7) * 1.0)
		var bx := x0 + i * 3 + int(roundf(sin(_t * 1.6 + i) * 1.0))
		draw_rect(Rect2(bx, l - 3 + bob, 3, 2), Color(C_FOAM, 0.9))
	draw_rect(Rect2(x0 + 2, l - 1, w - 4, 1), Color(C_FOAM, 0.6))


## Hilos claros que caen: cada columna tiene sus propios segmentos con velocidad, largo y fase distintos.
func _draw_streaks(ci: CanvasItem, alpha: float) -> void:
	var w := width_px
	var l := length_px
	var x0 := -w / 2
	for x in range(2, w - 2):
		var h := hash(x * 977 + 5)
		var segs := 1 + (h >> 3) % 2
		for k in segs:
			var hk := hash(h + k * 7919)
			var spd := 45.0 + float(hk % 55)
			var ln := 4 + (hk >> 8) % 9
			var phase := float((hk >> 4) % 997)
			var span := float(l - 4 + ln)
			var y := int(floorf(fposmod(phase + _t * spd, span))) - ln + 3
			var y0 := maxi(y, 3)
			var y1 := mini(y + ln, l - 3)
			if y1 > y0:
				var c := C_LIGHT if (hk >> 20) % 3 != 0 else Color("7cc9e0")
				ci.draw_rect(Rect2(x0 + x, y0, 1, y1 - y0), Color(c, alpha * (0.85 if c == C_LIGHT else 0.7)))
