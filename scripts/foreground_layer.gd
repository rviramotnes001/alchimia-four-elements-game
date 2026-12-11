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
var _items: Array = []  # [sprite, ancla_x, abajo?]


func _ready() -> void:
	z_index = 60
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var x := rng.randf_range(60, 200)
	while x < room_width + 200:
		var name := ("fg_grass_%02d" % rng.randi_range(0, 2)) if rng.randf() < 0.65 else ("fg_bush_%02d" % rng.randi_range(0, 1))
		_add(name, x, true, rng.randf() < 0.5)
		x += rng.randf_range(SPACING_BOTTOM.x, SPACING_BOTTOM.y)
	if with_leaves:
		x = rng.randf_range(120, 360)
		while x < room_width + 200:
			_add("fg_leaves_%02d" % rng.randi_range(0, 2), x, false, rng.randf() < 0.5)
			x += rng.randf_range(SPACING_TOP.x, SPACING_TOP.y)


func _add(name: String, anchor_x: float, bottom: bool, flip: bool) -> void:
	if not ResourceLoader.exists(DIR + name + ".png"):
		return
	var s := Sprite2D.new()
	s.texture = load(DIR + name + ".png")
	s.centered = false
	s.flip_h = flip
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	_items.append([s, anchor_x, bottom])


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
		s.visible = visible_now
		if visible_now:
			var behind := player != null and Rect2(s.global_position, tex_size).grow(-6).intersects(prect)
			var target := FADE_ALPHA if behind else 1.0
			s.modulate.a = lerpf(s.modulate.a, target, 0.15)
