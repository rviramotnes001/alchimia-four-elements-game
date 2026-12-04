@tool
class_name Scenery
extends Node2D
## Decorado de agua construido en el terreno. Lo coloca SectorABuilder (basins / falls) o una sala a mano.
##  - "pool": agua animada que se apoya en el fondo de una poza excavada (origen = esquina izquierda del fondo;
##    sube `depth_px`). width_tiles = ancho en tiles.
##  - "waterfall": cascada con su remate de roca (origen = centro, techo de la cueva); cae `length_px`.
##    fall_size 0/1/2 = estrecha / media / ancha.
##  - "bridge": puente de madera por tiles (width_tiles >= 4, cualquier largo) con piso de una sola vía.

@export_enum("waterfall", "pool", "bridge") var kind: String = "pool":
	set(v):
		kind = v
		_rebuild()
@export var width_tiles: int = 6:
	set(v):
		width_tiles = v
		_rebuild()
@export var length_px: float = 96.0:
	set(v):
		length_px = v
		_rebuild()
@export_range(0, 2) var fall_size: int = 1:
	set(v):
		fall_size = v
		_rebuild()
## Cueva oscura tras la cascada: tamaño (ancho, alto) en px del vacío; (0,0) = sin cueva oscura.
@export var dark_px := Vector2.ZERO:
	set(v):
		dark_px = v
		_rebuild()
@export var depth_px: int = 24:
	set(v):
		depth_px = v
		_rebuild()
## Si está activo, la poza se llena sola hasta cerca del borde de la orilla (ignora depth_px). El origen del nodo
## debe estar en el fondo de la poza, en la esquina izquierda.
@export var auto_depth := false:
	set(v):
		auto_depth = v
		_rebuild()
## Altura del agua en tiles de 16 px (como width_tiles). Si es > 0 manda sobre depth_px. 0 = usar depth_px.
@export var height_tiles: int = 0:
	set(v):
		height_tiles = v
		_rebuild()
## Arte de la poza: "classic" = Water0/1 originales (con water_shade); "waterfall" = el agua del estilo de la cascada
## (art/Decorations/pool_tile_blue.png) teñida con WaterColor, para que haga juego con WaterfallAnim.
@export_enum("classic", "waterfall") var pool_art: String = "classic":
	set(v):
		pool_art = v
		_rebuild()
## Oscurece el agua de la poza (1 = como el arte original, menos = más oscura).
@export_range(0.3, 1.2, 0.01) var water_shade := 0.8:
	set(v):
		water_shade = v
		_rebuild()
var _depth := 24
var _fall_body: Sprite2D
var _fall_w := 32.0
var _fall_a := 1.0
var _fall_t := 0.0
var _fall_over: Sprite2D
var _fall_streaks: Node2D
var _fall_len := 60.0
var _fall_splash: CPUParticles2D

const FALL_COLS := [Vector2(0, 29), Vector2(43, 47), Vector2(95, 64)]
const LIP_H := 30
const BODY_SRC_H := 86
## z del chorro: -2 = encima del fondo (BackgroundTile -3) pero detrás del agua de la poza (-1) y del jugador (-1).
const FALL_Z := -2


## Reconstruye el decorado al cambiar una propiedad (así se edita en vivo en el editor, sin darle Play).
func _rebuild() -> void:
	if not is_node_ready():
		return
	for c in get_children():
		c.free()
	_ready()


func _ready() -> void:
	match kind:
		"waterfall":
			_waterfall()
		"pool":
			_pool()
		"bridge":
			_bridge()


func _waterfall() -> void:
	var tex := load("res://art/Decorations/Cascadas.png") as Texture2D
	var c: Vector2 = FALL_COLS[fall_size]
	var w := c.y
	if dark_px != Vector2.ZERO:
		_dark_cave()
	# Toda la cascada va detrás del agua de la poza y del jugador; solo la capa tenue (_fall_over) va por delante.
	z_index = FALL_Z
	# UNA sola pieza: remate (cabeza del chorro) + cuerpo con el degradado, compuestos en una imagen. El PNG original cambia
	# de tono de golpe en la fila 118 (se veía como una línea), así que del cuerpo solo se usan las filas del degradado.
	var src := tex.get_image()
	var lip_img := src.get_region(Rect2i(int(c.x), 0, int(w), LIP_H))
	var body_img := src.get_region(Rect2i(int(c.x), LIP_H, int(w), BODY_SRC_H))
	var body_h := maxf(length_px - LIP_H + 4.0, 8.0)
	var total_h := int(length_px) + 2  # la imagen empieza 2 px arriba del origen
	var img := Image.create(int(w), total_h, false, Image.FORMAT_RGBA8)
	for y in total_h:
		var sy := clampi(int((float(y - 2) - (LIP_H - 4)) * BODY_SRC_H / body_h), 0, BODY_SRC_H - 1)
		for x in int(w):
			var col := body_img.get_pixel(x, sy)
			if y < LIP_H:
				var lc := lip_img.get_pixel(x, y)
				if lc.a >= 0.5 or y < LIP_H - 4:
					col = lc
			img.set_pixel(x, y, col)
	var fall_tex := ImageTexture.create_from_image(img)
	var body := Sprite2D.new()
	body.texture = fall_tex
	body.centered = false
	body.position = Vector2(-w * 0.5, -2)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body)
	# Brillo del agua: el cuerpo respira un poco (en _process) y se vuelve transparente cuando el jugador pasa por dentro.
	_fall_body = body
	_fall_w = w
	_fall_len = length_px - 6.0
	# Hilos de agua que caen (el arte es una imagen quieta): rayas finas que corren hacia abajo.
	_fall_streaks = Node2D.new()
	_fall_streaks.position = Vector2(-w * 0.5, 4)  # empiezan donde sale el agua, no más abajo
	_fall_streaks.draw.connect(_draw_streaks)
	add_child(_fall_streaks)
	# Capa fina por encima del jugador cuando pasa por dentro del chorro (el cuerpo se pasa detrás de él).
	_fall_over = Sprite2D.new()
	_fall_over.texture = fall_tex
	_fall_over.centered = false
	_fall_over.position = body.position
	_fall_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fall_over.z_as_relative = false
	_fall_over.z_index = 4
	_fall_over.modulate.a = 0.0
	add_child(_fall_over)
	# Gotas que rebotan en la cabeza y hombros del jugador.
	_fall_splash = CPUParticles2D.new()
	_fall_splash.top_level = true
	_fall_splash.emitting = false
	_fall_splash.amount = 12
	_fall_splash.lifetime = 0.45
	_fall_splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fall_splash.emission_rect_extents = Vector2(6, 1)
	_fall_splash.direction = Vector2(0, -1)
	_fall_splash.spread = 70.0
	_fall_splash.gravity = Vector2(0, 160)
	_fall_splash.initial_velocity_min = 25.0
	_fall_splash.initial_velocity_max = 55.0
	_fall_splash.scale_amount_min = 0.8
	_fall_splash.scale_amount_max = 1.4
	_fall_splash.color = Color(0.9, 1.0, 1.0, 0.7)
	_fall_splash.z_as_relative = false
	_fall_splash.z_index = 5
	add_child(_fall_splash)
	set_process(not Engine.is_editor_hint())
	# Gotas que caen desde el punto donde sale el agua (justo bajo el remate de roca) hasta la poza.
	var fall_t := clampf(length_px / 80.0, 0.7, 1.8)
	var drops := CPUParticles2D.new()
	drops.position = Vector2(0, 8)
	drops.amount = int(clampf(length_px / 3.0, 20.0, 48.0))
	drops.lifetime = fall_t
	drops.preprocess = fall_t
	drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	drops.emission_rect_extents = Vector2(w * 0.42, 1)
	drops.direction = Vector2(0, 1)
	drops.spread = 4.0
	drops.gravity = Vector2(0, 90)
	drops.initial_velocity_min = 30.0
	drops.initial_velocity_max = 60.0
	drops.scale_amount_min = 1.0
	drops.scale_amount_max = 1.8
	drops.color = Color(0.9, 1.0, 1.0, 0.85)
	drops.z_index = 1
	add_child(drops)
	# Un poco de chorro que sale hacia afuera al brotar el agua.
	var spray := CPUParticles2D.new()
	spray.position = Vector2(0, 8)
	spray.amount = 10
	spray.lifetime = 0.5
	spray.preprocess = 0.5
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(w * 0.4, 1)
	spray.direction = Vector2(0, 1)
	spray.spread = 25.0
	spray.gravity = Vector2(0, 120)
	spray.initial_velocity_min = 15.0
	spray.initial_velocity_max = 35.0
	spray.scale_amount_min = 1.0
	spray.scale_amount_max = 1.4
	spray.color = Color(0.8, 0.97, 1.0, 0.7)
	spray.z_index = 1
	add_child(spray)
	# Niebla suave sobre el agua al pie de la caída.
	var mist := WaterColor.make_fog(w * 1.1)
	mist.position = Vector2(0, length_px - 4)
	add_child(mist)


func _process(delta: float) -> void:
	if _fall_body == null:
		return
	_fall_t += delta
	var inside := false
	var pl := get_tree().get_first_node_in_group("player") as Node2D
	if pl != null:
		var d := to_local(pl.global_position)
		inside = absf(d.x) < _fall_w * 0.5 + 6.0 and d.y > -10.0 and d.y < length_px + 24.0
		_fall_splash.global_position = pl.global_position + Vector2(0, -28)
	# Dentro del chorro: el cuerpo pasa detrás del jugador y solo queda encima una capa tenue.
	_fall_a = lerpf(_fall_a, 0.3 if inside else 0.0, minf(1.0, delta * 8.0))
	_fall_over.modulate.a = _fall_a * (0.9 + 0.1 * sin(_fall_t * 5.0))
	_fall_splash.emitting = inside
	_fall_body.modulate.a = 0.93 + 0.07 * sin(_fall_t * 3.5)
	_fall_streaks.queue_redraw()


## Rayas deterministas (sin aleatorio): cada una tiene su columna, velocidad, largo y fase.
func _draw_streaks() -> void:
	var w := int(_fall_w)
	var n := maxi(8, w / 2)
	for i in n:
		var h := hash(i * 7919 + 13)
		var x := 1 + (h % maxi(w - 2, 1))
		var spd := 38.0 + float((h >> 8) % 52)
		var ln := 4.0 + float((h >> 16) % 9)
		var y := floorf(fposmod(float((h >> 4) % 997) + _fall_t * spd, _fall_len + ln)) - ln
		var light := (h >> 20) % 3 != 0
		var col := Color(0.92, 1.0, 1.0, 0.42) if light else Color(0.25, 0.55, 0.75, 0.22)
		var y0 := maxf(y, 0.0)
		var y1 := minf(y + ln, _fall_len)
		if y1 > y0:
			_fall_streaks.draw_rect(Rect2(x, y0, 1, y1 - y0), col)


func _pool() -> void:
	_depth = _auto_depth() if auto_depth else (height_tiles * 16 if height_tiles > 0 else depth_px)
	var w0 := load("res://art/Decorations/Water Anim/Water0.png") as Texture2D
	var w1 := load("res://art/Decorations/Water Anim/Water1.png") as Texture2D
	var n := ceili(width_tiles * 16.0 / 32.0)
	var th := 64  # alto de la textura del agua; las pozas más hondas apilan filas
	var rows := ceili(float(_depth) / float(th))
	for r in rows:
		var rh := mini(th, _depth - r * th)
		var rf := SpriteFrames.new()
		rf.add_animation("flow")
		var styled := pool_art == "waterfall"
		if styled:
			# Cuadros de 32x64 de la hoja; las filas de abajo saltan las 4 de la superficie.
			var sheet := load("res://art/Decorations/pool_tile_blue.png") as Texture2D
			var y0 := 0 if r == 0 else 4
			for f in 8:
				var fat := AtlasTexture.new()
				fat.atlas = sheet
				fat.region = Rect2(f * 32, y0, 32, mini(rh, 64 - y0))
				rf.add_frame("flow", fat)
			rf.set_animation_speed("flow", 6.0)
		else:
			rf.set_animation_speed("flow", 2.2)
			for tex in [w0, w1]:
				var rat := AtlasTexture.new()
				rat.atlas = tex
				rat.region = Rect2(0, 0, 32, rh)
				rf.add_frame("flow", rat)
		var mat: ShaderMaterial = WaterColor.make_material() if styled else null
		# El agua se pasa 8 px por cada lado: queda bajo las paredes (ForegroundTile) y no deja huecos junto a la roca.
		for i in n + 1:
			var s := AnimatedSprite2D.new()
			s.sprite_frames = rf
			s.centered = false
			s.position = Vector2(i * 32.0 - 8.0, -_depth + r * th)
			s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			s.z_index = 3
			if styled:
				s.material = mat
				s.modulate = Color(1, 1, 1, 0.9)
			else:
				s.modulate = Color(water_shade, water_shade, water_shade, 0.86)
			s.play("flow")
			s.frame = i % rf.get_frame_count("flow")
			add_child(s)
	_add_water_zone()


## Agua de verdad: el jugador nada, se tiñe de azul bajo la superficie y sin Respiración acuática se le acaba el aire.
func _add_water_zone() -> void:
	if Engine.is_editor_hint():
		return
	var zone := load("res://scenes/water_zone.tscn").instantiate() as WaterZone
	zone.name = "Zona"
	# Con el arte "waterfall" el tinte es turquesa (el azul de antes lo volvía a teñir de azul).
	zone.color = Color(0.165, 0.8, 0.73, 0.2) if pool_art == "waterfall" else Color(0.24, 0.55, 0.85, 0.26)
	add_child(zone)
	# Solo el hueco abierto de la poza: el tinte va por delante de todo, así que no puede cubrir las paredes de roca.
	var span := _open_span() + Vector2(-3.0, 3.0)  # 3 px bajo el borde de la roca: ahí el agua se ve por los píxeles transparentes
	# Si el suelo queda más arriba que el fondo de la poza, la zona (y su tinte) se corta ahí: sin eso el tinte
	# pintaba un rectángulo oscuro sobre el terreno.
	var top := -float(_depth)
	var bottom := _floor_y((span.x + span.y) * 0.5, top)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(span.y - span.x, bottom - top)
	var cs := zone.get_node("CollisionShape2D") as CollisionShape2D
	cs.shape = shape
	cs.position = Vector2((span.x + span.y) * 0.5, (top + bottom) * 0.5)


## Y local (<= 0) donde empieza el suelo sólido bajo la superficie, en la columna x (px desde el origen). 0 si no hay.
func _floor_y(x: float, top: float) -> float:
	var room := get_parent() as Node2D
	var layer := room.get_node_or_null("ForegroundTile") as TileMapLayer if room else null
	if layer == null:
		return 0.0
	var o := room.to_local(global_position)
	var col := floori((o.x + x) / 16.0)
	var r := floori((o.y + top + 2.0) / 16.0)
	var last := floori((o.y - 1.0) / 16.0)
	while r <= last:
		if layer.get_cell_source_id(Vector2i(col, r)) != -1:
			return minf(maxf(float(r) * 16.0 - o.y, top + 8.0), 0.0)
		r += 1
	return 0.0


## Profundidad para llenar la poza hasta ~8 px bajo el borde de la orilla más baja.
func _auto_depth() -> int:
	var room := get_parent() as Node2D
	var layer := room.get_node_or_null("ForegroundTile") as TileMapLayer if room else null
	if layer == null:
		return depth_px
	var o := room.to_local(global_position)
	var row_b := floori((o.y - 2.0) / 16.0)
	var c0 := floori(o.x / 16.0)
	var c1 := ceili((o.x + width_tiles * 16.0) / 16.0)
	var first := -1
	var last := -1
	for c in range(c0, c1):
		if layer.get_cell_source_id(Vector2i(c, row_b)) == -1:
			if first < 0:
				first = c
			last = c
	if first < 0:
		return depth_px
	var rim_low := 0.0  # y de la parte de arriba de la orilla más baja (la mayor y de las dos)
	for bank in [first - 1, last + 1]:
		var r := row_b
		while layer.get_cell_source_id(Vector2i(bank, r)) != -1 and r > row_b - 60:
			r -= 1
		rim_low = maxf(rim_low, float(r + 1) * 16.0)
	return clampi(int(o.y - (rim_low + 8.0)), 16, 400)


## Tramo (x0, x1), en px desde el origen de la poza, donde el terreno está vacío (el agua de verdad). Si no hay
## ForegroundTile cerca, todo el ancho.
func _open_span() -> Vector2:
	var full := Vector2(0.0, width_tiles * 16.0)
	var room := get_parent() as Node2D
	if room == null:
		return full
	var layer := room.get_node_or_null("ForegroundTile") as TileMapLayer
	if layer == null:
		return full
	var o := room.to_local(global_position)
	var row_mid := floori((o.y - _depth * 0.5) / 16.0)
	var row_top := floori((o.y - _depth + 2.0) / 16.0)
	var c0 := floori(o.x / 16.0)
	var c1 := ceili((o.x + full.y) / 16.0)
	var best := Vector2i(-1, -1)
	var run_start := -1
	for c in range(c0, c1 + 1):
		var open := c < c1 and layer.get_cell_source_id(Vector2i(c, row_mid)) == -1 and layer.get_cell_source_id(Vector2i(c, row_top)) == -1
		if open and run_start < 0:
			run_start = c
		elif not open and run_start >= 0:
			if best.x < 0 or (c - run_start) > (best.y - best.x + 1):
				best = Vector2i(run_start, c - 1)
			run_start = -1
	if best.x < 0:
		return full
	return Vector2(maxf(best.x * 16.0 - o.x, 0.0), minf((best.y + 1) * 16.0 - o.x, full.y))


## Puente por tiles: remate izquierdo (2 tiles), tramo central de 1 tile repetido (alterna las dos
## variantes de Bridge.png) y remate derecho (2 tiles). width_tiles = ancho total, mínimo 4.
## Con 6 queda idéntico al dibujo original (sin la fila 0 del PNG, que trae píxeles grises sueltos).
## Para que las rampas toquen las dos orillas: las puntas están a 5 px del borde izquierdo y a 6 px
## del derecho, así que  hueco_px = width_tiles * 16 - 11  y  origen_x = borde_izquierdo_del_hueco - 5.
func _bridge() -> void:
	var tex := load("res://art/Decorations/Bridge.png") as Texture2D
	var n := maxi(4, width_tiles)
	_bridge_piece(tex, Rect2(0, 1, 32, 31), 0.0)
	for i in n - 4:
		_bridge_piece(tex, Rect2(32 + 16 * (i % 2), 1, 16, 31), 32.0 + 16.0 * i)
	_bridge_piece(tex, Rect2(64, 1, 32, 31), (n - 2) * 16.0)
	var body := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(n * 16.0, 4)
	cs.shape = rect
	cs.one_way_collision = true
	# Piso 1 px por debajo del dibujo: si el puente queda unas décimas más arriba que la orilla, el
	# personaje igual lo pisa caminando (un escalón de <1 px lo frena en seco).
	cs.position = Vector2(n * 8.0, 3)
	body.add_child(cs)
	add_child(body)


func _bridge_piece(tex: Texture2D, region: Rect2, x: float) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.region_enabled = true
	s.region_rect = region
	s.centered = false
	s.position = Vector2(x, -31)  # la fila 0 del PNG trae píxeles grises semitransparentes: se omite
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = 5
	add_child(s)


## Interior de la cueva con el tile "CAVE BACK" de Most Cave.png (el fondo de roca oscura del tileset), repetido, y una
## viñeta suave encima para dar profundidad. Así la cueva usa el mismo arte que el terreno.
const CAVE_SHEET := "res://art/Tiles/Forest/Most Cave.png"
static var _cave_back: ImageTexture = null


static func cave_back_texture() -> ImageTexture:
	if _cave_back == null:
		var img := (load(CAVE_SHEET) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		_cave_back = ImageTexture.create_from_image(img.get_region(Rect2i(68, 134, 84, 82)))
	return _cave_back


func _dark_cave() -> void:
	var back := Sprite2D.new()
	back.texture = cave_back_texture()
	back.centered = false
	back.region_enabled = true
	back.region_rect = Rect2(0, 0, dark_px.x, dark_px.y)
	back.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.position = Vector2(-dark_px.x * 0.5, 0)
	back.z_index = 2
	add_child(back)
	# Viñeta: más oscuro hacia dentro de la roca y arriba.
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(0.02, 0.02, 0.06, 0.05), Color(0.02, 0.02, 0.06, 0.6)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(1, 0.5)
	gt.width = 64
	gt.height = 64
	var shade := Sprite2D.new()
	shade.texture = gt
	shade.centered = false
	shade.position = back.position
	shade.scale = Vector2(dark_px.x / 64.0, dark_px.y / 64.0)
	shade.z_index = 2
	add_child(shade)
	# Niebla azulada subiendo desde la poza.
	var mist := Sprite2D.new()
	mist.texture = TreeArt.soft_glow_texture(64)
	mist.position = Vector2(0, dark_px.y - 6.0)
	mist.scale = Vector2(dark_px.x / 40.0, 1.2)
	mist.modulate = Color(0.35, 0.55, 0.95, 0.10)
	mist.material = TreeArt.additive()
	mist.z_index = 2
	add_child(mist)
