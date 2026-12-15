@tool
class_name Valve
extends Node2D
## Válvula golpeable (espada o flecha) para puzzles de agua. Emite `pulled` y gira un momento.
## `level_change` = cuánto cambia el nivel de agua de la presa (DamPuzzle) al golpearla (+1 sube, -2 baja dos).
## `tint` la distingue (azul = sube, rojo = baja). Se usa desde scenes/valve.tscn.

signal pulled

@export var level_change: int = 1
## Para PlatformPuzzle: cuánto sube/baja cada plataforma (en el orden de su lista `platforms`), p. ej. [0, -1, -1].
@export var effects: Array[int] = []
@export var tint: Color = Color.WHITE:
	set(v):
		tint = v
		if _spr:
			_spr.modulate = v
@export var cooldown: float = 0.9

var _spr: Sprite2D
var _busy := false
const ART := "res://art/Puzzle/"


func _ready() -> void:
	z_index = -2
	_spr = get_node_or_null("Spr") as Sprite2D
	if _spr == null:
		_spr = Sprite2D.new()
		_spr.name = "Spr"
		_spr.centered = false
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_spr)
	_spr.modulate = tint
	_show(false)
	if Engine.is_editor_hint():
		return
	Usable.register(self, Vector2(0, -40))
	if get_node_or_null("Hurtbox") == null:
		var hb := Area2D.new()
		hb.name = "Hurtbox"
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


func use(player: Node) -> void:
	on_plain_hit(player)


func on_plain_hit(_source: Node) -> void:
	if _busy:
		return
	_busy = true
	if AudioManager.has_sfx(&"valve_turn"):
		AudioManager.play_sfx(&"valve_turn", 4.0, 0.06)  # el archivo es bajito (-34 dB de media): se sube
	else:
		AudioManager.play_sfx(&"lever_pull", -4.0)
	_show(true)
	pulled.emit()
	await get_tree().create_timer(cooldown).timeout
	if is_instance_valid(self):
		_show(false)
		_busy = false
