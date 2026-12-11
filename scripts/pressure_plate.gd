class_name PressurePlate
extends Area2D
## Placa de presión: mientras el jugador está encima abre sus `targets` (y cierra `inverse_targets`).
## Con latch_time > 0 se queda activa ese tiempo después de soltarla (hay que correr a la puerta).

@export var targets: Array[NodePath] = []
@export var inverse_targets: Array[NodePath] = []
@export var latch_time: float = 0.0

var pressed := false
var _count := 0
var _visual: Polygon2D
var _art: Sprite2D
const ART_DIR := "res://art/Puzzle/"
var _timer: SceneTreeTimer
## Ya cumplió su trabajo (sus compuertas quedaron abiertas para siempre): se queda hundida, sin sonido ni efecto.
var _done := false
var _glow: Sprite2D
var _t := 0.0


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	_no_announce.call_deferred()
	_check_done.call_deferred()
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	var base := Polygon2D.new()
	base.color = Color(0.3, 0.27, 0.22)
	base.polygon = PackedVector2Array([Vector2(-14, 0), Vector2(-14, -3), Vector2(14, -3), Vector2(14, 0)])
	add_child(base)
	_visual = Polygon2D.new()
	_visual.color = Color(0.75, 0.6, 0.3)
	_visual.polygon = PackedVector2Array([Vector2(-11, -3), Vector2(-11, -6), Vector2(11, -6), Vector2(11, -3)])
	add_child(_visual)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22, 10)
	cs.shape = rect
	cs.position = Vector2(0, -5)
	add_child(cs)
	if ResourceLoader.exists(ART_DIR + "plate_up.png"):
		base.visible = false
		_visual.visible = false
		rect.size = Vector2(26, 10)
		_art = Sprite2D.new()
		_art.centered = false
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_art)
		_set_art(false)


## Brillo dorado suave sobre la placa mientras sirve para algo (en el juego, lo que brilla se usa):
## así el jugador entiende que es un botón para pisar.
func _add_glow() -> void:
	var img := Image.create(24, 6, false, Image.FORMAT_RGBA8)
	for y in 6:
		for x in 24:
			var dx := absf(x - 11.5) / 12.0
			var a := (1.0 - dx * dx) * (1.0 - y / 6.0)
			if a > 0.05:
				img.set_pixel(x, y, Color(1.0, 0.82, 0.45, snappedf(a, 0.25)))
	_glow = Sprite2D.new()
	_glow.texture = ImageTexture.create_from_image(img)
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glow.material = TreeArt.additive()
	_glow.position = Vector2(0, -12)
	_glow.flip_v = true
	add_child(_glow)


func _process(delta: float) -> void:
	if _glow:
		_t += delta
		_glow.visible = not pressed and not _done
		_glow.modulate.a = 0.5 + 0.4 * sin(_t * 3.0)


## Si todas sus compuertas ya quedaron abiertas (recordadas de antes), la placa ya no hace nada.
func _check_done() -> void:
	if not inverse_targets.is_empty() or targets.is_empty():
		_add_glow()
		return
	var world := get_tree().get_first_node_in_group("world")
	var all_open := true
	for path in targets:
		var t := get_node_or_null(path)
		if not (t is Gate):
			all_open = false
			break
		var key := (t as Gate)._state_key()
		if not (world != null and key != "" and bool(world.flags.get(key, false)) and (t as Gate).is_open):
			all_open = false
			break
	if all_open:
		_done = true
		_set_art(true)
	else:
		_add_glow()


func _set_art(down: bool) -> void:
	if _art == null:
		return
	var tex := load(ART_DIR + ("plate_down.png" if down else "plate_up.png")) as Texture2D
	_art.texture = tex
	_art.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())


func _on_enter(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if _done:
		return
	_count += 1
	_timer = null
	if _count == 1 and not pressed:
		AudioManager.play_sfx(&"plate_down", -5.0)
	_set_pressed(true)


## Segundos antes del cierre en los que las compuertas avisan temblando.
const WARN_TIME := 1.4


func _on_exit(body: Node2D) -> void:
	if not body.is_in_group("player") or _done:
		return
	_count = maxi(_count - 1, 0)
	if _count > 0:
		return
	if latch_time <= 0.0:
		_set_pressed(false)
		return
	_timer = get_tree().create_timer(latch_time)
	var t := _timer
	if latch_time > WARN_TIME:
		get_tree().create_timer(latch_time - WARN_TIME).timeout.connect(func():
			if _timer == t and _count == 0 and pressed:
				for path in targets:
					var tg := get_node_or_null(path)
					if tg and tg.has_method("warn_close"):
						tg.warn_close(WARN_TIME))
	t.timeout.connect(func():
		if _timer == t and _count == 0:
			_set_pressed(false))


func _set_pressed(value: bool) -> void:
	if pressed == value:
		return
	pressed = value
	_set_art(value)
	_visual.position.y = 2.0 if value else 0.0
	_visual.color = Color(0.4, 0.9, 0.7) if value else Color(0.75, 0.6, 0.3)
	# Al soltar la placa la compuerta se cierra pero queda recordada como abierta (persist = false).
	for path in targets:
		var t := get_node_or_null(path)
		if t is Gate:
			(t as Gate).set_open(value, value)
		elif t and t.has_method("set_open"):
			t.set_open(value)
	for path in inverse_targets:
		var t := get_node_or_null(path)
		if t is Gate:
			(t as Gate).set_open(not value, not value)
		elif t and t.has_method("set_open"):
			t.set_open(not value)


## Las puertas que abre algo con tiempo no mueven la cámara para mostrarse (gastaría el tiempo del jugador).
func _no_announce() -> void:
	for path in targets:
		var t := get_node_or_null(path)
		if t is Gate:
			(t as Gate).announce_open = false
