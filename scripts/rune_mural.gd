@tool
class_name RuneMural
extends Node2D
## Mural de pista: muestra los colores (en orden) que hay que golpear en una cerradura de runas de OTRA sala.
## El origen es el suelo; el mural cuelga a `height` px.

@export var colors: Array[Color] = [Color(0.62, 0.32, 0.92), Color(0.35, 0.65, 1.0), Color(0.95, 0.8, 0.25)]
@export var height: float = 56.0


func _ready() -> void:
	z_index = -2
	if not Engine.is_editor_hint():  # en el editor solo se dibuja (se ve la losa), no se esconde nada
		PuzzleSpace.clear_decor(self, 40.0)
	var compact := RuneMural.has_stone()
	height = RuneMural.add_body(self, height)
	var n := colors.size()
	for i in n:
		var g := Sprite2D.new()
		g.texture = _gem(colors[i], 10 if compact else 14)
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		g.position = Vector2((i - (n - 1) * 0.5) * (13.0 if compact else 22.0), -height)
		g.z_index = 1
		add_child(g)


## Losas de piedra tallada (Pixellab, 14 dic), apoyadas en el suelo; se alterna entre las dos según el nombre.
## Cada una: [ruta, centro de la cara lisa en x respecto al centro del dibujo, alto de ese centro sobre el suelo].
## La cara lisa mide ~39×20 px: los símbolos van compactos. Sin las losas se usa el marco viejo con pedestal.
const STONES := [
	["res://art/Decorations/alchemy/stone_tablet_00.png", 4.5, 45.5],
	["res://art/Decorations/alchemy/stone_tablet_01.png", 4.0, 45.5],
]


static func has_stone() -> bool:
	return ResourceLoader.exists(STONES[0][0])


## Pone el cuerpo del mural (losa nueva o marco + pedestal) y devuelve la altura a la que van los símbolos.
static func add_body(parent: Node2D, height: float) -> float:
	if has_stone():
		var st: Array = STONES[absi(hash(String(parent.name) + str(parent.position))) % STONES.size()]
		if not ResourceLoader.exists(st[0]):
			st = STONES[0]
		var t: Texture2D = load(st[0])
		var s := Sprite2D.new()
		s.texture = t
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.centered = false
		# La cara lisa queda centrada en x = 0; +2 px: la base se hunde en el pasto.
		s.offset = Vector2(-roundf(t.get_width() / 2.0 + float(st[1])), -t.get_height() + 2.0)
		parent.add_child(s)
		return roundf(float(st[2]) - 2.0)
	RuneMural.add_stand(parent, height)  # pedestal de piedra hasta el suelo: el mural no flota
	var f := Sprite2D.new()
	f.texture = load("res://art/Puzzle/mural_frame.png")
	f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	f.position = Vector2(0, -height)
	parent.add_child(f)
	return height


## Gema redonda de 14 px con brillo, dibujada a mano (sin arte nuevo).
static func _gem(c: Color, size := 14) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := (size - 1) * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x - r, y - r).length()
			if d <= r:
				var col := c.darkened(0.25) if d > r - 1.5 else c
				if x + y < size * 0.8 and d < r * 0.6:
					col = c.lightened(0.45)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## Pedestal de piedra que sostiene un mural desde el suelo (así no flota): un fuste con capitel y base, con musgo.
## `parent` tiene el origen en el suelo; el marco (40 px de alto) está centrado a `height` px.
static func add_stand(parent: Node2D, height: float) -> void:
	var h := int(height - 20.0) + 2  # del borde de abajo del marco al suelo (+2 se hunde en el pasto)
	if h < 6:
		return
	var W := 48
	var img := Image.create(W, h, false, Image.FORMAT_RGBA8)
	var OUT := Color8(34, 44, 66)
	var DARK := Color8(52, 73, 97)
	var MID := Color8(83, 109, 127)
	var LIGHT := Color8(95, 123, 139)
	var HI := Color8(114, 141, 157)
	var MOSS := Color8(74, 110, 52)
	var MOSS2 := Color8(52, 84, 44)
	var rng := RandomNumberGenerator.new()
	rng.seed = h * 31 + 7
	for y in h:
		var half: int
		if y < 4:
			half = 17          # capitel
		elif y >= h - 6:
			half = 22          # base
		else:
			half = 11          # fuste
		for x in range(W / 2 - half, W / 2 + half):
			var lx := x - (W / 2 - half)
			var col := MID
			if lx <= 1:
				col = HI if lx == 1 else OUT
			elif lx >= half * 2 - 2:
				col = DARK if lx == half * 2 - 2 else OUT
			elif lx < half * 0.6:
				col = LIGHT
			if y == 0 or y == 3 or y == h - 6:
				col = OUT if y != 0 else DARK
			img.set_pixel(x, y, col)
	# grietas
	for i in 2:
		var cx := W / 2 + rng.randi_range(-6, 4)
		var cy := rng.randi_range(6, maxi(7, h - 10))
		for k in 4:
			if cy + k < h - 6:
				img.set_pixel(clampi(cx + (k % 2), 0, W - 1), cy + k, DARK)
	# musgo en la base y un poco subiendo
	for x in range(W / 2 - 22, W / 2 + 22):
		if rng.randf() < 0.7:
			img.set_pixel(x, h - 6, MOSS)
		if rng.randf() < 0.35:
			img.set_pixel(x, h - 7, MOSS2 if rng.randf() < 0.5 else MOSS)
	for i in 6:
		var x := W / 2 - 11 + rng.randi_range(1, 20)
		for k in rng.randi_range(1, 4):
			if h - 8 - k > 4:
				img.set_pixel(x, h - 8 - k, MOSS)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.position = Vector2(-W / 2, -float(h) + 2.0)
	s.z_index = -1
	parent.add_child(s)
