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
	PuzzleSpace.clear_decor(self, 44.0)
	RuneMural.add_stand(self, height)  # pedestal de piedra hasta el suelo: el mural no flota
	var f := Sprite2D.new()
	f.texture = load("res://art/Puzzle/mural_frame.png")
	f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	f.position = Vector2(0, -height)
	add_child(f)
	var s := Sprite2D.new()
	s.texture = load("res://art/Puzzle/symbol_%s.png" % SYMS[symbol])
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(-22, -height)
	s.z_index = 1
	add_child(s)
	var d := Sprite2D.new()
	d.texture = _dot()
	d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	d.z_index = 1
	for i in count:
		var dd := d.duplicate() as Sprite2D
		dd.position = Vector2(4.0 + 12.0 * i, -height)
		add_child(dd)
	d.queue_free()


static func _dot() -> ImageTexture:
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	for y in 9:
		for x in 9:
			var dist := Vector2(x - 4.0, y - 4.0).length()
			if dist <= 4.2:
				img.set_pixel(x, y, Color(0.45, 0.95, 1.0) if dist < 3.0 else Color(0.2, 0.6, 0.75))
	img.set_pixel(3, 3, Color(1, 1, 1))
	return ImageTexture.create_from_image(img)
