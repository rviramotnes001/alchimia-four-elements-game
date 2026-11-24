extends Node2D
## Prueba: reproduce en bucle la animación de ataque de Claytor (hecha con IA).

const FRAMES := preload("res://art/Characters/Claytor/claytor_frames.tres")
const ANCHOR := Vector2(19, 40)  ## punto de los pies dentro de la celda

@export var pause_between := 0.8

var _sprite: AnimatedSprite2D
var _frozen := false

func _ready() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = FRAMES
	_sprite.centered = false
	_sprite.offset = -ANCHOR
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_sprite.animation_finished.connect(_again)
	_sprite.play(&"attack2")

func _again() -> void:
	if _frozen:
		return
	await get_tree().create_timer(pause_between).timeout
	if not _frozen:
		_sprite.play(&"attack2")

## Para capturas: congela un cuadro concreto.
func freeze(frame: int) -> void:
	_frozen = true
	_sprite.play(&"attack2")
	_sprite.set_frame_and_progress(frame, 0.0)
	_sprite.pause()
