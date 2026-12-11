class_name Atmosphere
extends Node2D
## Ambiente de cada sector (sin arte nuevo): da identidad y vida a las salas.
##   A/B (claro): rayos de sol entre los árboles + hojas que caen + polen.
##   C (río): hojas que caen + brillos en el aire más fríos.
##   D (raíces): esporas cálidas flotando y algunas luciérnagas.
##   E (lago) y el Gólem: neblina baja que se mueve + luciérnagas.
## Las partículas siguen a la cámara (solo se crean donde se mira) y quedan en el mundo (no se arrastran con ella).

var sector := "b"
var room_size := Vector2(1280, 448)
var darkness := 0.0
var _emitters: Array[CPUParticles2D] = []
var _rays: Node2D
var _ray_t := 0.0
var _ray_list: Array = []  # [x, ancho, inclinación, fase]
var _fog: CanvasLayer


func _ready() -> void:
	z_index = -1
	match sector:
		"a", "b":
			_add_rays(5)
			_add_leaves(10, Color(0.55, 0.75, 0.35))
			_add_motes(22, Color(1.0, 0.95, 0.7), 0.5)
		"c":
			_add_leaves(8, Color(0.5, 0.7, 0.4))
			_add_motes(26, Color(0.7, 0.9, 1.0), 0.6)
		"d":
			_add_motes(30, Color(1.0, 0.75, 0.45), 0.7)
			_add_fireflies(6)
		_:
			_add_fireflies(14)
			_add_motes(16, Color(0.7, 0.9, 1.0), 0.5)
			_add_fog()


func _exit_tree() -> void:
	if _fog:
		_fog.queue_free()


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		for e in _emitters:
			e.global_position = cam.get_screen_center_position()
	if _rays:
		_ray_t += delta
		_rays.queue_redraw()


# --- Rayos de sol: franjas inclinadas, aditivas, que respiran despacio. ---
func _add_rays(count: int) -> void:
	_rays = Node2D.new()
	_rays.z_index = -3
	_rays.material = TreeArt.additive()
	add_child(_rays)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sector) + int(room_size.x)
	var step := room_size.x / float(count)
	for i in count:
		_ray_list.append([step * (i + rng.randf_range(0.2, 0.8)), rng.randf_range(18, 40), rng.randf_range(0.35, 0.55),
			rng.randf() * TAU])
	_rays.draw.connect(func() -> void:
		var h := room_size.y + 60.0
		for r in _ray_list:
			var a := (0.09 + 0.05 * sin(_ray_t * 0.5 + float(r[3]))) * (1.0 - darkness)
			var x: float = r[0]
			var w: float = r[1]
			var sl: float = float(r[2]) * h
			var top := Color(1.0, 0.95, 0.75, a)
			var bot := Color(1.0, 0.95, 0.75, 0.0)
			_rays.draw_polygon(PackedVector2Array([Vector2(x, -30), Vector2(x + w, -30), Vector2(x + w + sl, h), Vector2(x + sl, h)]),
				PackedColorArray([top, top, bot, bot])))


# --- Partículas ---
func _emitter(amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.local_coords = false
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(380, 220)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(p)
	_emitters.append(p)
	return p


static func _dot(size: int, col: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(col)
	return ImageTexture.create_from_image(img)


func _add_leaves(amount: int, col: Color) -> void:
	var p := _emitter(amount, 9.0)
	var img := Image.create(3, 2, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, col)
	img.set_pixel(1, 0, col.lightened(0.2))
	img.set_pixel(1, 1, col.darkened(0.2))
	img.set_pixel(2, 1, col)
	p.texture = ImageTexture.create_from_image(img)
	p.direction = Vector2(0.4, 1)
	p.spread = 25.0
	p.gravity = Vector2(6, 10)
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 18.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.tangential_accel_min = -6.0
	p.tangential_accel_max = 6.0
	p.color = Color(1, 1, 1, 0.85)
	p.z_index = 1


func _add_motes(amount: int, col: Color, alpha: float) -> void:
	var p := _emitter(amount, 7.0)
	p.texture = _dot(1, Color.WHITE)
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2(0, -2)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(col.r, col.g, col.b, 0.0))
	ramp.add_point(0.5, Color(col.r * 1.4, col.g * 1.4, col.b * 1.4, alpha))
	ramp.set_color(ramp.get_point_count() - 1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = ramp
	p.z_index = -2


func _add_fireflies(amount: int) -> void:
	var p := _emitter(amount, 6.0)
	p.texture = _dot(2, Color.WHITE)
	p.material = TreeArt.additive()
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 9.0
	p.tangential_accel_min = -10.0
	p.tangential_accel_max = 10.0
	var ramp := Gradient.new()
	var c := Color(1.6, 1.8, 0.7)  # >1: brilla aunque la sala esté oscura
	ramp.set_color(0, Color(c.r, c.g, c.b, 0.0))
	ramp.add_point(0.2, Color(c.r, c.g, c.b, 0.9))
	ramp.add_point(0.35, Color(c.r, c.g, c.b, 0.25))
	ramp.add_point(0.55, Color(c.r, c.g, c.b, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(c.r, c.g, c.b, 0.0))
	p.color_ramp = ramp
	p.z_index = 1


# --- Neblina baja (pantalla): franja suave abajo que se mueve con un ruido lento. ---
func _add_fog() -> void:
	_fog = CanvasLayer.new()
	_fog.layer = 1  # delante del juego, detrás del HUD
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform float strength = 0.09;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float band = smoothstep(0.55, 1.0, UV.y);
	float n = noise(vec2(UV.x * 6.0 + TIME * 0.05, UV.y * 3.0)) * 0.6 + noise(vec2(UV.x * 13.0 - TIME * 0.08, UV.y * 7.0)) * 0.4;
	COLOR = vec4(0.72, 0.82, 0.9, band * n * strength * 2.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	_fog.add_child(rect)
	get_tree().root.add_child.call_deferred(_fog)
