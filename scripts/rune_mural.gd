class_name RuneMural
extends Node2D
## Mural de pista: muestra los colores (en orden) que hay que golpear en una cerradura de runas de OTRA sala.
## El origen es el suelo; el mural cuelga a `height` px.

@export var colors: Array[Color] = [Color(0.62, 0.32, 0.92), Color(0.35, 0.65, 1.0), Color(0.95, 0.8, 0.25)]
@export var height: float = 56.0


func _ready() -> void:
	z_index = -2
	PuzzleSpace.clear_decor(self, 40.0)
	var s := Sprite2D.new()
	s.texture = load("res://art/Puzzle/mural_frame.png")
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(0, -height)
	s.z_index = 0
	add_child(s)
	var n := colors.size()
	for i in n:
		var g := Sprite2D.new()
		g.texture = _gem(colors[i])
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		g.position = Vector2((i - (n - 1) * 0.5) * 22.0, -height)
		g.z_index = 1
		add_child(g)


## Gema redonda de 14 px con brillo, dibujada a mano (sin arte nuevo).
static func _gem(c: Color) -> ImageTexture:
	var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 14:
			var d := Vector2(x - 6.5, y - 6.5).length()
			if d <= 6.5:
				var col := c.darkened(0.25) if d > 5.0 else c
				if x + y < 11 and d < 4.0:
					col = c.lightened(0.45)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
