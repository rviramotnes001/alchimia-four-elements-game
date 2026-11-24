class_name Room
extends Node2D
## Sala del mundo. Cada sala es una escena (rooms/*.tscn) con este script en la raíz y:
##   ForegroundTile (TileMapLayer), Decor (Node2D con sprites),
##   Spawns (Node2D con Marker2D: "default", "left", "right"...),
##   Exits (Node2D con RoomExit), más enemigos/objetos.
## El jugador y el HUD NO viven aquí: los pone el nodo World (scripts/world.gd).

const TILE := 16

@export var room_id: StringName = &""
## Clave de texto del nombre de la sala (se mostrará al entrar; aún sin sistema de textos).
@export var room_title: String = ""
@export var cols: int = 80
@export var rows: int = 24
## 0 = día claro; 1 = noche cerrada. Entre más adentro del bosque, más oscuro (CanvasModulate + linterna del jugador).
@export_range(0.0, 1.0) var darkness: float = 0.0


var _cam_ref: Camera2D
var _bg_orig := {}  # posición original de cada hijo de las capas del fondo


func _ready() -> void:
	_apply_darkness()
	_build_walls()
	_cover_below()
	_fit_background()
	get_viewport().size_changed.connect(_on_viewport_resized)


func _apply_darkness() -> void:
	_tint_sky()
	if darkness <= 0.01:
		return
	var cm := CanvasModulate.new()
	cm.name = "Ambient"
	cm.color = Color(1, 1, 1).lerp(Color(0.30, 0.30, 0.56), darkness)
	add_child(cm)


## El cielo (CanvasLayer "Sky" del mundo) vira a azul-violeta noche según la oscuridad de la sala.
func _tint_sky() -> void:
	var sky := get_tree().root.find_child("Gradient", true, false) as CanvasItem
	if sky != null and sky.get_parent() != null and sky.get_parent().name == "Sky":
		var tw := sky.create_tween()
		tw.tween_property(sky, "modulate", Color(1, 1, 1).lerp(Color(0.42, 0.4, 0.72), darkness), 0.5)


func pixel_size() -> Vector2:
	return Vector2(cols, rows) * TILE


## Punto de entrada (pies del jugador). Cae a "default" si no existe el pedido.
func get_spawn(spawn_name: StringName) -> Vector2:
	var spawns := get_node_or_null("Spawns")
	if spawns:
		var marker := spawns.get_node_or_null(NodePath(String(spawn_name)))
		if marker == null:
			marker = spawns.get_node_or_null("default")
		if marker is Node2D:
			return (marker as Node2D).global_position
	push_warning("Room %s: sin spawn '%s'." % [room_id, spawn_name])
	return global_position + Vector2(32, 0)


func apply_camera_limits(cam: Camera2D) -> void:
	_cam_ref = cam
	var pl := cam.get_parent()
	if pl != null and pl.has_method("set_lantern"):
		pl.set_lantern(darkness)
	var size := pixel_size()
	cam.limit_left = int(global_position.x)
	cam.limit_top = int(global_position.y)
	cam.limit_right = int(global_position.x + size.x)
	# Si la ventana es más alta que la sala, el espacio sobrante queda ABAJO (cubierto por tierra), nunca arriba.
	cam.limit_bottom = int(global_position.y + maxf(size.y, get_viewport_rect().size.y))


## Lados con salida (RoomExit.ExitSide) de esta sala.
func exit_sides() -> Array:
	var sides := []
	for e in find_children("*", "RoomExit", true, false):
		sides.append((e as RoomExit).side)
	return sides


## Muro invisible en cada lado izquierdo/derecho que NO tiene salida.
func _build_walls() -> void:
	var sides := exit_sides()
	var size := pixel_size()
	if not sides.has(RoomExit.ExitSide.LEFT):
		_add_wall(Vector2(-8.0, size.y * 0.5), Vector2(16.0, size.y * 3.0))
	if not sides.has(RoomExit.ExitSide.RIGHT):
		_add_wall(Vector2(size.x + 8.0, size.y * 0.5), Vector2(16.0, size.y * 3.0))


func _add_wall(pos: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "Wall"
	body.position = pos
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	add_child(body)


func _on_viewport_resized() -> void:
	if _cam_ref != null and is_instance_valid(_cam_ref):
		apply_camera_limits(_cam_ref)
	_fit_background()


const DEEP_COLOR := Color("211b26")  # el interior oscuro de la tierra (Main Grass)


## Cubre el fondo de la sala con tierra oscura: las filas de borde inferior del terreno (con su contorno de
## piedra) quedan tapadas y la tierra sigue hacia abajo, así no se ve un "final" aunque la ventana sea alta.
## Deja las 2 primeras filas bajo la superficie (pasto y contorno) intactas en suelos de poca profundidad.
func _cover_below() -> void:
	if get_node_or_null("ForegroundTile") == null:
		return
	var rect := ColorRect.new()
	rect.name = "DeepEarth"
	rect.color = DEEP_COLOR
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := (rows - 2) * TILE
	rect.position = Vector2(-96, top)
	rect.size = Vector2(cols * TILE + 192, 2400)
	add_child(rect)
	move_child(rect, get_node("ForegroundTile").get_index() + 1)


## Fondo con parallax también vertical: en salas más altas que la pantalla las capas suben y bajan con la
## cámara (cada una a su velocidad horizontal) y el arte cubre todo el recorrido, sin cortes.
## El diseño del arte (posiciones y) vale para la cámara en el FONDO de la sala; al subir, las capas bajan.
## Se recalcula si cambia el tamaño de la ventana.
func _fit_background() -> void:
	var view_h := get_viewport_rect().size.y
	for bg in find_children("*", "ParallaxBackground", false, false):
		var pb := bg as ParallaxBackground
		# El fondo no debe escalarse con el zoom de la cámara (zonas de vistazo): se queda del tamaño de pantalla.
		pb.scroll_ignore_camera_zoom = true
		var extra := maxf(rows * TILE - view_h, 0.0)
		for layer in pb.get_children():
			if not (layer is ParallaxLayer):
				continue
			var pl := layer as ParallaxLayer
			if not _bg_orig.has(pl):
				_bg_orig[pl] = {"k": pl.motion_scale.x}
			var k: float = _bg_orig[pl].k
			if k <= 0.0:
				continue
			_widen_layer(pl)
			pl.motion_scale = Vector2(k, k)
			_tone_layer(pl, k)
			# Vuelve a asignar el espejo para que se repita lo necesario con el tamaño actual de la ventana.
			var m := pl.motion_mirroring
			pl.motion_mirroring = Vector2.ZERO
			pl.motion_mirroring = m
			for c in pl.get_children():
				if not _bg_orig[pl].has(c):
					_bg_orig[pl][c] = (c as CanvasItem).get("position")
				var base: Vector2 = _bg_orig[pl][c]
				if c is Control:
					var ctl := c as Control
					ctl.position = Vector2(base.x, base.y + k * extra)
					ctl.size.y = maxf(ctl.size.y, 2400.0)  # relleno bajo las colinas: cubre toda la caída
				elif c is Node2D:
					(c as Node2D).position = Vector2(base.x, base.y + k * extra)


## El espejo del parallax se queda corto en ventanas muy anchas (se ve el borde del arte). Se amplía el periodo
## a 4 copias (1600 px) para cubrir hasta pantallas ultra anchas.
func _widen_layer(pl: ParallaxLayer) -> void:
	if pl.has_meta("widened"):
		return
	pl.set_meta("widened", true)
	var period := pl.motion_mirroring.x
	if period <= 0.0:
		return
	for c in pl.get_children().duplicate():
		if c is Sprite2D:
			for i in range(1, 4):
				var d := (c as Sprite2D).duplicate() as Sprite2D
				d.position.x += period * i
				pl.add_child(d)
		elif c is ColorRect:
			(c as ColorRect).size.x = period * 4.0
	pl.motion_mirroring = Vector2(period * 4.0, 0.0)



## Fondo apagado y de poco contraste (como en Insignia): menos brillo y saturación cuanto más cerca, así el fondo no
## compite con el jugador y el movimiento del parallax se nota mucho menos.
func _tone_layer(pl: ParallaxLayer, k: float) -> void:
	var o: Dictionary = _bg_orig[pl]
	var tint := Color(0.78, 0.84, 0.9, 0.55).lerp(Color(0.74, 0.6, 0.95, 0.7), darkness)  # nubes lejanas (moradas de noche)
	if k > 0.1 and k < 0.2:
		tint = Color(0.5, 0.62, 0.68, 0.92)          # copa del bosque
	elif k >= 0.2:
		tint = Color(0.4, 0.52, 0.57, 1.0)           # árboles cercanos
	# El ParallaxBackground vive en su propia capa y no lo toca el CanvasModulate: se oscurece aquí (noche azul-violeta).
	var night := Color(1, 1, 1).lerp(Color(0.5, 0.5, 0.82), darkness)
	tint = Color(tint.r * night.r, tint.g * night.g, tint.b * night.b, tint.a)
	for c in pl.get_children():
		# Nubes: el arte tiene el borde superior recto; se desvanece arriba y abajo (se veía cortado con el zoom-out).
		if k < 0.1 and c is Sprite2D:
			(c as Sprite2D).material = _cloud_material()
		if c is CanvasItem:
			if not o.has("mods"):
				o["mods"] = {}
			if not o.mods.has(c.name):
				o.mods[c.name] = c.modulate
			c.modulate = o.mods[c.name] * tint


static var _cloud_mat: ShaderMaterial = null

static func _cloud_material() -> ShaderMaterial:
	if _cloud_mat == null:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tc.a *= smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.45, UV.y);\n\tCOLOR = c * COLOR;\n}\n"
		_cloud_mat = ShaderMaterial.new()
		_cloud_mat.shader = sh
	return _cloud_mat
