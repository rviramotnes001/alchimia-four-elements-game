class_name Valve
extends Node2D
## Válvula golpeable (espada o flecha) para puzzles de agua. Emite `pulled` y gira un momento.
## `tint` permite distinguir válvulas (p. ej. azul = sube el agua, rojo = baja).

signal pulled

@export var tint: Color = Color.WHITE
@export var cooldown: float = 0.9

var _spr: Sprite2D
var _busy := false
const ART := "res://art/Puzzle/"


func _ready() -> void:
	z_index = -2
	_spr = Sprite2D.new()
	_spr.centered = false
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.modulate = tint
	add_child(_spr)
	_show(false)
	var hb := Area2D.new()
	hb.collision_layer = 16
	hb.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22, 30)
	cs.shape = rect
	cs.position = Vector2(0, -16)
	hb.add_child(cs)
	add_child(hb)


func _show(on: bool) -> void:
	var t: Texture2D = load(ART + ("valve_on.png" if on else "valve_off.png"))
	_spr.texture = t
	_spr.offset = Vector2(-t.get_width() / 2.0, -t.get_height())


func on_element_hit(_element: int, source: Node) -> void:
	on_plain_hit(source)


func on_plain_hit(_source: Node) -> void:
	if _busy:
		return
	_busy = true
	AudioManager.play_sfx(&"lever_pull", -4.0)
	_show(true)
	pulled.emit()
	await get_tree().create_timer(cooldown).timeout
	if is_instance_valid(self):
		_show(false)
		_busy = false
