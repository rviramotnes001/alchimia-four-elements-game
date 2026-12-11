class_name ForegroundLayer
extends Node2D
## Primer plano: siluetas oscuras (pasto, helechos, arbustos abajo; hojas colgando arriba) delante de la acción.
## - Pegadas al borde de abajo / arriba de la pantalla (en vertical siguen a la cámara).
## - En horizontal tienen parallax: se mueven más rápido que la cámara (PARALLAX > 1), eso da la profundidad.
## - Si Erek queda detrás de una, se aclara para que siempre se le vea.
## Arte: art/Decorations/foreground/ (fg_grass_*, fg_bush_*, fg_leaves_*).

const DIR := "res://art/Decorations/foreground/"
const PARALLAX := 1.45
const SPACING_BOTTOM := Vector2(240, 420)  # separación entre piezas de abajo (px de mundo, mín/máx)
const SPACING_TOP := Vector2(380, 640)
const SINK_BOTTOM := 6.0   # cuánto se esconden bajo el borde de abajo
const LIFT_TOP := 12.0     # cuánto se esconden sobre el borde de arriba (así no estorban tanto al HUD)
const FADE_ALPHA := 0.35   # transparencia con Erek detrás

var room_width := 1280.0
var seed_value := 0
var with_leaves := true
## Puntos con sentido, los calcula la sala: abajo = junto a vegetación real (arbustos, plantas, árboles) con la
## altura del suelo en ese punto; arriba = bajo la copa de los árboles. Nada al azar.
var bottom_anchors: Array = []  # [x, y_suelo]
var top_anchors: Array = []     # [x]
var _items: Array = []  # [sprite, ancla_x, abajo?, y_suelo]


func _ready() -> void:
	z_index = 60
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for a in bottom_anchors:
		var name := ("fg_grass_%02d" % rng.randi_range(0, 2)) if rng.randf() < 0.65 else ("fg_bush_%02d" % rng.randi_range(0, 1))
		_add(name, a[0], true, rng.randf() < 0.5, a[1])
	if with_leaves:
		for x in top_anchors:
			_add("fg_leaves_%02d" % rng.randi_range(0, 2), x, false, rng.randf() < 0.5, 0.0)


func _add(name: String, anchor_x: float, bottom: bool, flip: bool, ground_y: float) -> void:
	if not ResourceLoader.exists(DIR + name + ".png"):
		return
	var s := Sprite2D.new()
	s.texture = load(DIR + name + ".png")
	s.centered = false
	s.flip_h = flip
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	s.modulate.a = 0.0
	_items.append([s, anchor_x, bottom, ground_y])


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var center := cam.get_screen_center_position()
	var half := get_viewport_rect().size * 0.5 / cam.zoom
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var prect := Rect2()
	if player:
		prect = Rect2(player.global_position + Vector2(-10, -30), Vector2(20, 30))
	for it in _items:
		var s: Sprite2D = it[0]
		var tex_size := s.texture.get_size()
		var gx: float = center.x + (float(it[1]) - center.x) * PARALLAX - tex_size.x * 0.5
		var gy: float = (center.y + half.y - tex_size.y + SINK_BOTTOM) if it[2] else (center.y - half.y - LIFT_TOP)
		s.global_position = Vector2(roundf(gx), roundf(gy))
		var visible_now := absf(gx + tex_size.x * 0.5 - center.x) < half.x + tex_size.x
		# Abajo solo tiene sentido si el suelo con pasto de ese punto se ve cerca del borde de abajo de la pantalla
		# (si no, la silueta quedaría sobre la tierra negra o flotando en el aire): se desvanece fuera de esa franja.
		var relevant := true
		if it[2]:
			var screen_bottom := center.y + half.y
			var d: float = screen_bottom - float(it[3])
			relevant = d > -10.0 and d < 110.0
		s.visible = visible_now and (relevant or s.modulate.a > 0.02)
		if s.visible:
			var behind := player != null and Rect2(s.global_position, tex_size).grow(-6).intersects(prect)
			var target := 0.0 if not relevant else (FADE_ALPHA if behind else 1.0)
			s.modulate.a = lerpf(s.modulate.a, target, 0.12)
