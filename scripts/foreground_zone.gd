@tool
class_name ForegroundZone
extends Node2D
## Zona de primer plano: mientras la cámara está dentro del rectángulo, aparece una franja de follaje oscuro
## delante de la acción (abajo y/o arriba), como el parallax del fondo pero por delante: en horizontal se mueve
## más rápido que la cámara y en vertical va pegada al borde de la pantalla. Aparece y se va suave.
## Colócala en una sala y ajusta `size` (el origen es la esquina superior izquierda). Arte en
## art/Decorations/foreground/fg_strip_bottom_0X.png y fg_strip_top_00.png (se repiten sin costura).

@export var size := Vector2(480, 400):
	set(v):
		size = v
		queue_redraw()
@export var bottom := true
@export_range(0, 1) var bottom_variant: int = 0
@export var top := false
## Velocidad horizontal respecto a la cámara (1 = como el escenario; más = más cerca).
@export var speed := 1.4
## Distancia (px) en la que aparece/desaparece al entrar o salir de la zona.
@export var fade_margin := 120.0

const DIR := "res://art/Decorations/foreground/"

var _bottom: Sprite2D
var _top: Sprite2D
var _w := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	z_index = 60
	z_as_relative = false
	if bottom:
		_bottom = _make("fg_strip_bottom_%02d.png" % bottom_variant)
	if top:
		_top = _make("fg_strip_top_00.png")


func _make(file: String) -> Sprite2D:
	if not ResourceLoader.exists(DIR + file):
		return null
	var s := Sprite2D.new()
	s.texture = load(DIR + file)
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_enabled = true
	s.modulate.a = 0.0
	s.top_level = true
	s.z_index = 60
	add_child(s)
	return s


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.9, 0.5, 0.12), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.9, 0.5, 0.8), false, 2.0)


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c := cam.get_screen_center_position()
	var half := get_viewport_rect().size * 0.5 / cam.zoom
	# Peso: 1 dentro de la zona, baja a 0 en `fade_margin` px fuera de ella (por x).
	var r := Rect2(global_position, size)
	var dx := maxf(r.position.x - c.x, c.x - r.end.x)
	var inside_y := c.y >= r.position.y - fade_margin and c.y <= r.end.y + fade_margin
	var goal := clampf(1.0 - dx / fade_margin, 0.0, 1.0) if inside_y else 0.0
	_w = move_toward(_w, goal, delta * 1.6)
	var k := _w * _w * (3.0 - 2.0 * _w)
	for s in [_bottom, _top]:
		if s == null:
			continue
		var t := s as Sprite2D
		t.visible = k > 0.001
		if not t.visible:
			continue
		var tw := t.texture.get_width()
		var th := t.texture.get_height()
		var left := c.x - half.x
		# Patrón que se desplaza `speed` veces lo que la cámara: el origen del patrón en pantalla.
		var off := fposmod(-left * (speed - 1.0), float(tw))
		t.region_rect = Rect2(0, 0, half.x * 2.0 + tw * 2.0, th)
		var x := left - tw + off
		var y: float
		if t == _bottom:
			y = c.y + half.y - th + (1.0 - k) * th * 0.6  # sube desde abajo al aparecer
		else:
			y = c.y - half.y - (1.0 - k) * th * 0.6
		t.global_position = Vector2(roundf(x), roundf(y))
		t.modulate.a = k
