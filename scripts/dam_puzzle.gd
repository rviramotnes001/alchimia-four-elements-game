class_name DamPuzzle
extends Node2D
## Puzzle de la presa (C5). El origen del nodo es el CENTRO del estanque, a la altura de su fondo.
## Nivel de agua 0..3 (40 px por nivel). Válvulas: de la orilla izquierda (+1, siempre a mano), de la repisa
## baja (+1), de la repisa alta (+1) y una roja (-2) que es una trampa. La plataforma flotante sube con el agua;
## la palanca de la cornisa alta (solo se alcanza con el agua al nivel 3) abre el muro de la salida.
## Para que el nivel 3 sea posible hay que ir subiendo: cada válvula solo se alcanza con el agua en su nivel.

const STEP := 40.0
const MAX_LEVEL := 3
const HALF_W := 96.0

var level := 0
var level_f := 0.0:
	set(v):
		level_f = v
		_place()
		queue_redraw()
var _tween: Tween
var _platform: AnimatableBody2D
var _wall: Gate
var _gauge: Sprite2D
var _lever: WaterSwitch
var valves := {}

signal level_changed(new_level: int)


func _ready() -> void:
	_build()
	_place()


func _static_platform(x0: float, y: float, name_: String) -> void:
	var body := StaticBody2D.new()
	body.name = name_
	body.z_index = -2
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(48, 6)
	cs.shape = rect
	cs.one_way_collision = true
	cs.position = Vector2(24, 3)
	body.add_child(cs)
	body.add_child(_float_sprite())
	body.position = Vector2(x0, y)
	add_child(body)


func _float_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://art/Puzzle/float_platform.png")
	s.centered = false
	s.position = Vector2(0, -2)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s


func _valve(name_: String, pos: Vector2, delta_: int, tint: Color) -> Valve:
	var v := Valve.new()
	v.name = name_
	v.position = pos
	v.tint = tint
	add_child(v)
	v.pulled.connect(change_level.bind(delta_))
	valves[name_] = v
	return v


func _build() -> void:
	z_index = 0
	# Plataforma flotante.
	_platform = AnimatableBody2D.new()
	_platform.name = "Flotante"
	_platform.sync_to_physics = false
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(48, 6)
	cs.shape = rect
	cs.one_way_collision = true
	cs.position = Vector2(0, 3)
	_platform.add_child(cs)
	var fs := _float_sprite()
	fs.position = Vector2(-24, -2)
	_platform.add_child(fs)
	_platform.z_index = -2
	add_child(_platform)
	# Repisas fijas: izquierda baja (nivel 1), derecha baja (nivel 1), derecha alta (nivel 2), cornisa (nivel 3.75).
	_static_platform(-96, -STEP * 1, "RepisaIzq")
	_static_platform(48, -STEP * 1, "RepisaDerBaja")
	_static_platform(48, -STEP * 2, "RepisaDerAlta")
	_static_platform(-72, -150, "Cornisa")
	var up := Color(0.75, 1.0, 1.0)
	var down := Color(1.0, 0.55, 0.5)
	_valve("V1", Vector2(-124, -32), 1, up)
	_valve("V2", Vector2(-80, -STEP * 1), 1, up)
	_valve("V3", Vector2(72, -STEP * 2), 1, up)
	_valve("Trampa", Vector2(72, -STEP * 1), -2, down)
	# Medidor en la orilla derecha.
	_gauge = Sprite2D.new()
	_gauge.texture = load("res://art/Puzzle/water_gauge.png")
	_gauge.centered = false
	_gauge.offset = Vector2(-8, -48)
	_gauge.position = Vector2(112, -32)
	_gauge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_gauge.z_index = -3
	add_child(_gauge)
	# Muro de salida (compuerta de piedra) y palanca de la cornisa.
	_wall = (load("res://scenes/gate.tscn") as PackedScene).instantiate() as Gate
	_wall.name = "PresaMuro"
	_wall.height_tiles = 10
	_wall.open_height = 172.0
	_wall.closed_y = -32.0
	_wall.position = Vector2(124, -32)
	add_child(_wall)
	_lever = (load("res://scenes/water_switch.tscn") as PackedScene).instantiate() as WaterSwitch
	_lever.name = "PalancaCornisa"
	_lever.needs_water = false
	_lever.one_shot = true
	_lever.position = Vector2(-48, -150)
	_lever.targets = [NodePath("../PresaMuro")]
	add_child(_lever)


func change_level(delta_: int) -> void:
	set_level(clampi(level + delta_, 0, MAX_LEVEL))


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
	if _platform:
		_platform.position = Vector2(0, -STEP * level_f)


func _draw() -> void:
	var top := -STEP * level_f
	if level_f > 0.01:
		draw_rect(Rect2(-HALF_W, top, HALF_W * 2.0, -top), Color(0.2, 0.65, 0.8, 0.38))
		draw_rect(Rect2(-HALF_W, top, HALF_W * 2.0, 2.0), Color(0.7, 0.95, 1.0, 0.8))
	# Marcas del medidor (4 rayas, rellena hasta el nivel actual).
	for i in 4:
		var on := float(i) < level_f + 0.01
		draw_rect(Rect2(109, -32 - 5.0 - 9.0 * i, 6, 4), Color(0.35, 0.9, 1.0) if on else Color(0.15, 0.22, 0.28), true)
