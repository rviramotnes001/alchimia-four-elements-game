@tool
class_name TreeArt
extends RefCounted
## Recorta árboles del atlas "Trees TileSet" (4 columnas de 96 px = 4 colores) y los ancla por la base.
## Sirve a ColorTree y FruitTree (los árboles de decoración los recorta SectorABuilder).

const SHEET := "res://art/Decorations/Trees/Trees TileSet.png"
## [y, alto] de cada fila del atlas.
const KINDS := {"willow_s": [4, 93], "willow_l": [98, 126], "round_m": [224, 98],
		"round_l": [322, 128], "pine_s": [452, 94], "pine_l": [548, 124]}

static var _img: Image = null


## Sprite del árbol `kind` color `col` (0-3). Origen en la base del tronco, centrado en x.
static func make(kind: String, col: int) -> Sprite2D:
	var tex := load(SHEET) as Texture2D
	if _img == null:
		_img = tex.get_image()
		if _img.is_compressed():
			_img.decompress()
	var t: Array = KINDS.get(kind, KINDS["round_l"])
	var region := Rect2i(clampi(col, 0, 3) * 96, t[0], 96, t[1])
	var used := _img.get_region(region).get_used_rect()
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2(region.position + used.position, used.size)
	var spr := Sprite2D.new()
	spr.texture = at
	spr.centered = false
	spr.offset = Vector2(-used.size.x * 0.5, -used.size.y)
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return spr


## Brillo radial (aditivo) reutilizable.
static func glow_texture(size := 64) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = size
	tex.height = size
	return tex


## Brillo con caída suave (más natural para luces): fuerte al centro, se desvanece sin borde.
static func soft_glow_texture(size := 128) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color(1, 1, 1, 0.34))
	g.add_point(0.65, Color(1, 1, 1, 0.08))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = size
	tex.height = size
	return tex


static func additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


## Clave de partida de la sala que contiene `node` (para recordar estados).
static func room_id_of(node: Node) -> String:
	var n := node.get_parent()
	while n != null:
		if n is Room:
			return String((n as Room).room_id)
		n = n.get_parent()
	return ""


static func world_of(node: Node) -> Node:
	return node.get_tree().get_first_node_in_group("world")
