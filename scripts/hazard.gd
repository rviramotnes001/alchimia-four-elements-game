class_name Hazard
extends Area2D
## Peligro fijo (pinchos, etc.). Daña al jugador mientras lo toque.
## El jugador tiene invulnerabilidad tras cada golpe, así que no recibe daño en cadena.

## Daño en MEDIOS corazones: 1 = medio corazón (fácil), 2 = un corazón (difícil).
@export var damage: int = 1


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body.has_method("take_hit"):
			body.take_hit(global_position.x, damage)


func _ready() -> void:
	# Picos chicos (32x13, sin brillo: lo que brilla en el juego se usa). El arte grande anterior sigue en spikes.png.
	var art := "res://art/Puzzle/spikes_small.png"
	if not ResourceLoader.exists(art):
		art = "res://art/Puzzle/spikes.png"
	if not ResourceLoader.exists(art):
		return
	var vis := get_node_or_null("Visual")
	if vis:
		vis.visible = false
	var spr := Sprite2D.new()
	var t: Texture2D = load(art)
	spr.texture = t
	spr.centered = false
	spr.position = Vector2(-t.get_width() / 2.0, -t.get_height())  # base abajo al centro, tamaño original
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.self_modulate = Room.unlit_color(self)  # la penumbra de la sala no los apaga
	add_child(spr)
	if art.ends_with("spikes_small.png"):
		_add_glint(spr.position)
	# Zona de daño a la medida del dibujo nuevo (antes 32x18).
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs and art.ends_with("spikes_small.png"):
		var r := RectangleShape2D.new()
		r.size = Vector2(28, 8)
		cs.shape = r
		cs.position = Vector2(0, -6)


## Destello discreto: cada pocos segundos una chispa de 1 px recorre las puntas de izquierda a derecha.
## Avisa de que ahí hay algo filoso sin delatarlo con un letrero.
const TIPS: Array[Vector2] = [Vector2(3, 1), Vector2(11, 3), Vector2(19, 1), Vector2(27, 3)]  # puntas de spikes_small.png


func _add_glint(origin: Vector2) -> void:
	var g := SpikeGlint.new()
	g.origin = origin
	g.tips = TIPS
	g.z_index = 1
	g.modulate = Room.unlit_color(self)
	add_child(g)


class SpikeGlint extends Node2D:
	var origin := Vector2.ZERO
	var tips: Array[Vector2] = []
	var _t := 0.0
	var _next := 0.0

	func _ready() -> void:
		_next = randf_range(0.5, 3.0)  # cada pico empieza a su tiempo, no todos a la vez

	func _process(delta: float) -> void:
		_t += delta
		if _t >= _next + 0.6:
			_t = 0.0
			_next = randf_range(2.5, 4.0)
		queue_redraw()

	func _draw() -> void:
		var k := (_t - _next) / 0.6  # 0..1 durante el barrido
		if k < 0.0 or k > 1.0:
			return
		var i := int(k * tips.size())
		var p := (origin + tips[clampi(i, 0, tips.size() - 1)]).floor()
		draw_rect(Rect2(p, Vector2.ONE), Color(1, 1, 1, 0.95))
		draw_rect(Rect2(p + Vector2(-1, 0), Vector2.ONE), Color(1, 1, 1, 0.35))
		draw_rect(Rect2(p + Vector2(1, 0), Vector2.ONE), Color(1, 1, 1, 0.35))
		draw_rect(Rect2(p + Vector2(0, -1), Vector2.ONE), Color(1, 1, 1, 0.35))

