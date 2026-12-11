class_name ForegroundLayer
extends Node2D
## Primer plano: siluetas oscuras (pasto, helechos, arbustos abajo; hojas colgando arriba) delante de la acción.
## - Son objetos del mundo, en un plano MÁS CERCANO que la acción: con la cámara se mueven en los dos ejes un poco
##   más rápido que el escenario (PARALLAX > 1), como si estuvieran entre la cámara y Erek.
## - Abajo: delante de la vegetación real de la sala, con la base un poco bajo el suelo. Arriba: ramas a la altura
##   de la copa de los árboles grandes.
## - Si Erek queda detrás de una, se aclara para que siempre se le vea.
## Arte: art/Decorations/foreground/ (fg_grass_*, fg_bush_*, fg_leaves_*).

const DIR := "res://art/Decorations/foreground/"
const PARALLAX := 1.25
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
var top_anchors: Array = []     # [x, y_copa]
var _items: Array = []  # [sprite, ancla_x, abajo?, y_suelo]


func _ready() -> void:
	z_index = 60
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for a in bottom_anchors:
		var name := ("fg_grass_%02d" % rng.randi_range(0, 2)) if rng.randf() < 0.65 else ("fg_bush_%02d" % rng.randi_range(0, 1))
		_add(name, a[0], true, rng.randf() < 0.5, a[1])
	if with_leaves:
		for t in top_anchors:
			_add("fg_leaves_%02d" % rng.randi_range(0, 2), t[0], false, rng.randf() < 0.5, t[1])


func _add(name: String, anchor_x: float, bottom: bool, flip: bool, ground_y: float) -> void:
	if not ResourceLoader.exists(DIR + name + ".png"):
		return
	var s := Sprite2D.new()
	s.texture = load(DIR + name + ".png")
	s.centered = false
	s.flip_h = flip
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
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
		var ts := s.texture.get_size()
		# Punto del mundo donde "vive" la pieza (base centrada para las de abajo, borde de arriba para las hojas).
		var anchor := Vector2(float(it[1]), float(it[3]) + (SINK_BOTTOM + 14.0 if it[2] else -LIFT_TOP))
		# Plano más cercano: se aleja del centro de la cámara PARALLAX veces más que el escenario.
		var shown := center + (anchor - center) * PARALLAX
		var tl := shown - Vector2(ts.x * 0.5, ts.y if it[2] else 0.0)
		s.global_position = tl.round()
		var on_screen := Rect2(center - half, half * 2.0).grow(8).intersects(Rect2(tl, ts))
		s.visible = on_screen
		if on_screen:
			var behind := player != null and Rect2(tl, ts).grow(-6).intersects(prect)
			s.modulate.a = lerpf(s.modulate.a, FADE_ALPHA if behind else 1.0, 0.15)
