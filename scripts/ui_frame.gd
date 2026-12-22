class_name UiFrame
extends PanelContainer
## Panel con el marco dorado del mapa (art/UI/map/frame_*.png) y fondo oscuro. Se ajusta a su contenido.
## Uso: var f := UiFrame.new(); f.add_child(contenido). Lo usan el menú de pausa y otros paneles.

const ART := "res://art/UI/map/"
const FILL := Color(0.05, 0.04, 0.07, 0.92)

static var _tex := {}

@export var pad := Vector2(22, 16)


func _ready() -> void:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	add_theme_stylebox_override("panel", sb)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)


static func art(n: String) -> Texture2D:
	if not _tex.has(n):
		var p := ART + n + ".png"
		_tex[n] = load(p) if ResourceLoader.exists(p) else null
	return _tex[n]


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r.grow(-3), FILL)
	var corner := art("frame_corner")
	var eh := art("frame_edge_h")
	var ev := art("frame_edge_v")
	if corner == null or eh == null or ev == null:
		draw_rect(r, Color("b98a4a"), false, 2.0)
		return
	var cs := corner.get_size()
	var th := eh.get_height()
	var tv := ev.get_width()
	draw_texture_rect(eh, Rect2(cs.x, 0, r.size.x - cs.x * 2, th), true)
	draw_texture_rect(ev, Rect2(0, cs.y, tv, r.size.y - cs.y * 2), true)
	draw_set_transform(Vector2(0, r.end.y), 0.0, Vector2(1, -1))
	draw_texture_rect(eh, Rect2(cs.x, 0, r.size.x - cs.x * 2, th), true)
	draw_set_transform(Vector2(r.end.x, 0), 0.0, Vector2(-1, 1))
	draw_texture_rect(ev, Rect2(0, cs.y, tv, r.size.y - cs.y * 2), true)
	for f in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var at := Vector2(0.0 if f.x > 0 else r.end.x, 0.0 if f.y > 0 else r.end.y)
		draw_set_transform(at, 0.0, f)
		draw_texture(corner, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
