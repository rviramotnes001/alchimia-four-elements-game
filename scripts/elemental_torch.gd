class_name ElementalTorch
extends Node2D
## Antorcha: el agua la apaga y el fuego la enciende. Puede abrir/cerrar compuertas.

signal extinguished
signal lit_again

@export var lit: bool = true
## Compuertas o cosas con set_open(bool). Se abren cuando la antorcha se apaga.
@export var targets: Array[NodePath] = []

@onready var flame: Node2D = $Flame

const ART := "res://art/Puzzle/"
const SCALE_UP := 0.6
var _spr: AnimatedSprite2D
var _flag := ""


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	if ResourceLoader.exists(ART + "torch_off.png"):
		_build_sprite()
	_flag = "torch:%s:%s" % [TreeArt.room_id_of(self), name]
	var w := TreeArt.world_of(self)
	if w != null and w.flags.has(_flag):
		lit = bool(w.flags[_flag])  # recuerda si la apagaste (o la volviste a encender)
	_apply(false)


func _build_sprite() -> void:
	for n in ["Post", "Bowl"]:
		var c := get_node_or_null(n)
		if c:
			c.visible = false
	for c in flame.get_children():
		c.visible = false
	var sf := SpriteFrames.new()
	sf.add_animation("on")
	sf.set_animation_speed("on", 8.0)
	for i in 4:
		sf.add_frame("on", load(ART + "torch_on-%02d.png" % i))
	sf.add_animation("off")
	sf.add_frame("off", load(ART + "torch_off.png"))
	_spr = AnimatedSprite2D.new()
	_spr.sprite_frames = sf
	_spr.centered = false
	var t: Texture2D = sf.get_frame_texture("off", 0)
	_spr.offset = Vector2(-t.get_width() / 2.0, -t.get_height())
	_spr.scale = Vector2(SCALE_UP, SCALE_UP)
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_spr)


func on_element_hit(element: int, _source: Node) -> void:
	if element == Elements.Type.WATER and lit:
		lit = false
		_remember()
		_apply(true)
		extinguished.emit()
	elif element == Elements.Type.FIRE and not lit:
		lit = true
		_remember()
		_apply(true)
		lit_again.emit()


func _remember() -> void:
	var w := TreeArt.world_of(self)
	if w != null:
		w.flags[_flag] = lit


func _apply(notify: bool) -> void:
	flame.visible = lit and _spr == null
	if _spr:
		_spr.play("on" if lit else "off")
	if notify:
		for path in targets:
			var target := get_node_or_null(path)
			if target and target.has_method("set_open"):
				target.set_open(not lit)
