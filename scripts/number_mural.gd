@tool
class_name NumberMural
extends Node2D
## Mural escondido que dice cuántas esencias quiere una piedra de ofrendas: el símbolo de la piedra y esa cantidad de puntos.
## El origen es el suelo. `height` = a cuántos px del suelo cuelga.

@export var symbol: int = 0
@export var count: int = 2
@export var height: float = 52.0
const SYMS := ["drop", "leaf", "sun", "moon"]


func _ready() -> void:
	z_index = -2
	if not Engine.is_editor_hint():  # en el editor solo se dibuja (se ve la losa), no se esconde nada
		PuzzleSpace.clear_decor(self, 44.0)
	var compact := RuneMural.has_stone()  # la cara lisa de la losa mide ~39 px: símbolo y puntos más juntos
	height = RuneMural.add_body(self, height)  # losa de piedra en el suelo (o marco viejo con pedestal)
	var s := Sprite2D.new()
	s.texture = load("res://art/Puzzle/symbol_%s.png" % SYMS[symbol])
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(-11 if compact else -22, -height)
	s.z_index = 1
	add_child(s)
	var d := Sprite2D.new()
	d.texture = _dot(5 if compact else 9)
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.z_index = 1
	for i in count:
		var dd := d.duplicate() as Sprite2D
		dd.position = Vector2((5.0 + 7.0 * i) if compact else (4.0 + 12.0 * i), -height)
		add_child(dd)
	d.queue_free()


static func _dot(size := 9) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := (size - 1) * 0.5
	for y in size:
		for x in size:
			var dist := Vector2(x - r, y - r).length()
			if dist <= r + 0.2:
				# Dorado: es la cantidad de esencias de alquimia que pide la piedra.
				img.set_pixel(x, y, Color(1.0, 0.85, 0.42) if dist < r - 1.0 else Color(0.72, 0.48, 0.16))
	img.set_pixel(int(r) - 1, int(r) - 1, Color(1, 1, 1))
	return ImageTexture.create_from_image(img)
