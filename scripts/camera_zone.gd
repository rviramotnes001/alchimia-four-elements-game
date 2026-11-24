@tool
class_name CameraZone
extends Area2D
## Zona de "vistazo": mientras el jugador está dentro, la cámara se aleja (zoom_level < 1) y, si has_focus,
## encuadra un punto de interés en vez de seguir al jugador. Al salir vuelve al encuadre normal.
## Úsala poco: solo donde el jugador necesita ver el conjunto (un puzzle grande, una sala enorme, un jefe).
## Colócala cubriendo el área; `size` es el tamaño del rectángulo y `focus` el punto a encuadrar
## (relativo al centro de la zona).
## Ojo con el pixel art: zoom 0.5 es exacto (cada pixel se ve de la mitad); otros valores se ven un poco
## irregulares mientras la cámara está quieta, así que preferir 0.5 o 1.0 salvo transiciones.

@export var size := Vector2(320, 200):
	set(v):
		size = v
		_refresh()
@export_range(0.4, 1.0, 0.05) var zoom_level := 0.5
## Ancho (px) del borde suave: el zoom crece poco a poco según te adentras, sin salto al cruzar el borde.
@export var feather := 120.0
@export var has_focus := false
@export var focus := Vector2.ZERO


func _ready() -> void:
	_refresh()
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


## 0 en el borde de la zona, 1 a `feather` px hacia dentro (con suavizado). Para mezclar el zoom con el movimiento.
func weight_at(world_pos: Vector2) -> float:
	var local := world_pos - global_position
	var d := minf(size.x * 0.5 - absf(local.x), size.y * 0.5 - absf(local.y))
	return smoothstep(0.0, maxf(feather, 1.0), d)


func focus_world_point() -> Vector2:
	return global_position + focus


func _refresh() -> void:
	if not is_inside_tree():
		return
	var cs := get_node_or_null("Shape") as CollisionShape2D
	if cs == null:
		cs = CollisionShape2D.new()
		cs.name = "Shape"
		add_child(cs)
		cs.shape = RectangleShape2D.new()
	(cs.shape as RectangleShape2D).size = size
	queue_redraw()


func _cam(body: Node) -> PixelCamera:
	if not body.is_in_group("player"):
		return null
	return body.get_node_or_null("Camera2D") as PixelCamera


func _on_enter(body: Node2D) -> void:
	var cam := _cam(body)
	if cam:
		cam.set_zone(self)


func _on_exit(body: Node2D) -> void:
	var cam := _cam(body)
	if cam:
		cam.clear_zone(self)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size * 0.5, size), Color(0.3, 0.8, 1.0, 0.18), true)
		draw_rect(Rect2(-size * 0.5, size), Color(0.3, 0.8, 1.0, 0.8), false, 1.0)
		if has_focus:
			draw_circle(focus, 5.0, Color(1, 0.8, 0.2, 0.9))
