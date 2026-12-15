@tool
class_name ColorTree
extends Rune
## Árbol de color golpeable (espada o flecha) para puzles de secuencia: se enciende con el brillo
## de su color al acertar y se sacude y apaga si el orden es incorrecto. El panel de su SequenceLock
## muestra los colores en el orden correcto (rune_color).

@export var tree_kind: String = "round_l"
@export var tree_col: int = 0

var _spr: Sprite2D
var _halo: Sprite2D
var _tw: Tween


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	_spr = TreeArt.make(tree_kind, tree_col)
	_spr.z_index = 0
	add_child(_spr)
	_halo = Sprite2D.new()
	_halo.texture = TreeArt.soft_glow_texture(96)
	_halo.material = TreeArt.additive()
	_halo.position = Vector2(0, -_spr.texture.get_height() * 0.55)
	_halo.scale = Vector2.ONE * (_spr.texture.get_width() / 48.0)
	_halo.modulate = Color(rune_color.r, rune_color.g, rune_color.b, 0.0)
	_halo.z_index = 1
	add_child(_halo)
	var hb := Area2D.new()
	hb.collision_layer = 16
	hb.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40, 56)
	cs.shape = rect
	cs.position = Vector2(0, -28)
	hb.add_child(cs)
	add_child(hb)
	set_lit(false)
	if not Engine.is_editor_hint():
		Usable.register(self, Vector2(0, -_spr.texture.get_height() * 0.5))


func set_lit(value: bool) -> void:
	lit = value
	if _spr == null:
		return
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel(true)
	_spr.modulate = Color(1, 1, 1)
	_tw.tween_property(_halo, "modulate:a", 0.2 if value else 0.0, 0.25)
	_tw.tween_property(_spr, "self_modulate", Color(1.25, 1.25, 1.25) if value else Color(0.72, 0.74, 0.8), 0.25)


func flash_wrong() -> void:
	if _spr == null:
		return
	var tw := create_tween()
	for i in 4:
		tw.tween_property(_spr, "position:x", 2.0 if i % 2 == 0 else -2.0, 0.04)
	tw.tween_property(_spr, "position:x", 0.0, 0.04)
	set_lit(false)


func on_plain_hit(source: Node) -> void:
	# Pequeño "sacudón" de hojas al golpearlo.
	var tw := create_tween()
	tw.tween_property(_spr, "scale", Vector2(1.04, 0.97), 0.06)
	tw.tween_property(_spr, "scale", Vector2.ONE, 0.12)
	super.on_plain_hit(source)
