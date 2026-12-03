class_name PlayerDust
extends Node2D
## Polvo y tierra del jugador: despegue, aterrizaje, carrera y frenada. Partículas de 1-2 px dibujadas a mano
## (cuadritos nítidos, sin arte). Los colores salen del propio suelo: se toman píxeles reales del tile que se pisa
## (pasto arriba, tierra debajo), así combinan con cualquier sector. Sin sacudida de cámara.

const GRAVITY := 160.0
const DRAG := 3.0

var _p: Array = []  # {pos, vel, age, life, size, col}
var _player: Player
var _was_grounded := true
var _was_swim := false
var _bubble_t := 0.0
var _prev_vy := 0.0
var _prev_vx := 0.0
var _run_t := 0.0
var _pal_cache := {}  # "source:coords" -> [colores de arriba, colores de abajo]
var _img_cache := {}
var _last_palette: Array = [[Color(0.42, 0.62, 0.28)], [Color(0.45, 0.34, 0.24)]]


func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	z_index = 1
	_player = get_parent() as Player
	process_physics_priority = 10  # después de que el jugador se mueva


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	var grounded := _player._grounded()
	var vx := _player.velocity.x
	var normal := _player.state == Player.State.NORMAL or _player.state == Player.State.ATTACK
	if not _player.is_swimming() and _player.state != Player.State.DEAD:
		# Despegue
		if _was_grounded and not grounded and _player.velocity.y < -60.0:
			_burst(5, 0.55, 0.6)
		# Aterrizaje: más fuerte cuanto más rápido caías
		elif not _was_grounded and grounded and _prev_vy > 110.0:
			var k := clampf((_prev_vy - 110.0) / 330.0, 0.0, 1.0)
			_burst(5 + int(k * 9.0), 0.8 + k * 0.9, 1.0)
		# Frenada: cambio brusco de sentido en el suelo
		if grounded and normal and absf(_prev_vx) > 90.0 and signf(vx) != signf(_prev_vx) and absf(vx) < absf(_prev_vx):
			_run_puff(-signf(_prev_vx), 2)
		# Carrera
		if grounded and normal and absf(vx) > 70.0:
			_run_t -= delta
			if _run_t <= 0.0:
				_run_t = clampf(14.0 / absf(vx), 0.07, 0.16)
				_run_puff(-signf(vx), 1 + int(randf() < 0.4))
		else:
			_run_t = 0.0
	var swim := _player.is_swimming() and _player.state != Player.State.DEAD
	if swim != _was_swim:
		_splash(absf(_player.velocity.y) / 260.0 if swim else 0.5)
	_was_swim = swim
	if swim:
		# Burbujitas que suben desde la cabeza; más seguidas si va bajo la superficie.
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble_t = randf_range(0.16, 0.34) if _player.is_head_underwater() else randf_range(0.5, 0.9)
			_bubble(_player.global_position + Vector2(randf_range(-3.0, 3.0), -22.0))
	else:
		_bubble_t = 0.0
	_was_grounded = grounded
	_prev_vy = _player.velocity.y
	_prev_vx = vx
	_step(delta)


func _step(delta: float) -> void:
	var i := 0
	while i < _p.size():
		var q: Dictionary = _p[i]
		q.age += delta
		if q.age >= q.life:
			_p.remove_at(i)
			continue
		if q.get("bubble", false):
			q.pos.x += sin(q.age * 9.0 + q.size * 5.0) * 5.0 * delta
		elif not q.get("puff", false):
			q.vel.y += GRAVITY * delta
		q.vel.x = move_toward(q.vel.x, 0.0, DRAG * absf(q.vel.x) * delta)
		q.vel.y = move_toward(q.vel.y, 0.0, DRAG * (1.2 if q.get("puff", false) else 0.4) * absf(q.vel.y) * delta)
		q.pos += q.vel * delta
		i += 1
	queue_redraw()


func _disc(c: Vector2, r: float, col: Color) -> void:
	var ri := int(ceilf(r))
	for dy in range(-ri, ri + 1):
		var w := int(floorf(sqrt(maxf(r * r - float(dy * dy), 0.0)) + 0.5))
		if w > 0:
			draw_rect(Rect2(c.x - w, c.y + dy, w * 2, 1), col)


func _draw() -> void:
	for q in _p:
		var t: float = q.age / q.life
		if q.get("bubble", false):
			var bc := Vector2(roundf(q.pos.x), roundf(q.pos.y))
			var ba := 0.85 * (1.0 - maxf(0.0, (t - 0.6) / 0.4))
			var bs: float = q.size
			draw_rect(Rect2(bc.x, bc.y, bs, bs), Color(0.75, 0.95, 1.0, ba * 0.55))
			draw_rect(Rect2(bc.x + 1.0, bc.y + 1.0, maxf(bs - 2.0, 1.0), maxf(bs - 2.0, 1.0)), Color(0.12, 0.3, 0.5, ba * 0.5))
			draw_rect(Rect2(bc.x, bc.y, 1, 1), Color(1, 1, 1, ba))
			continue
		if q.get("puff", false):
			# Nube: crece, sube despacio y se disuelve; núcleo claro arriba-izquierda para dar volumen.
			var r: float = lerpf(q.size * 0.6, q.size * 1.7, sqrt(t))
			var a := 0.55 * (1.0 - t) * (1.0 - t * 0.3)
			var pc := Vector2(roundf(q.pos.x), roundf(q.pos.y))
			var base: Color = q.col
			base.a = a
			_disc(pc, r, base)
			var hi := base.lightened(0.3)
			hi.a = a * 0.9
			_disc(pc + Vector2(-r * 0.25, -r * 0.3).round(), r * 0.55, hi)
			continue
		var s: float = q.size * (1.0 - 0.55 * t)
		var px := roundf(s)
		if px < 1.0:
			continue
		var c: Color = q.col
		c.a = 1.0 - maxf(0.0, (t - 0.55) / 0.45)
		draw_rect(Rect2(Vector2(roundf(q.pos.x), roundf(q.pos.y)), Vector2(px, px)), c)


# ------------------------------------------------------------------ Emisión

func _bubble(pos: Vector2) -> void:
	_p.append({"pos": pos, "vel": Vector2(randf_range(-4.0, 4.0), -randf_range(14.0, 26.0)), "age": 0.0,
			"life": randf_range(0.7, 1.2), "size": 3.0 if randf() < 0.35 else 2.0, "col": Color.WHITE, "bubble": true})


## Salpicadura al entrar o salir del agua: gotas que saltan y burbujas.
func _splash(power: float) -> void:
	var k := clampf(power, 0.3, 1.2)
	for i in 6 + int(k * 6.0):
		var sd := -1.0 if i % 2 == 0 else 1.0
		_p.append({"pos": _player.global_position + Vector2(sd * randf_range(1.0, 7.0), -12.0),
				"vel": Vector2(sd * randf_range(10.0, 45.0) * k, -randf_range(40.0, 110.0) * k), "age": 0.0,
				"life": randf_range(0.3, 0.55), "size": 1.0 + float(randi() % 2),
				"col": Color(0.7, 0.92, 1.0).lerp(Color(0.35, 0.65, 0.95), randf() * 0.5)})
	for i in 3:
		_bubble(_player.global_position + Vector2(randf_range(-6.0, 6.0), -14.0))


func _puff(pos: Vector2, vel: Vector2, pal: Array, life: float, size: float) -> void:
	var list: Array = pal[1] if not pal[1].is_empty() else pal[0]
	if list.is_empty():
		list = [Color(0.6, 0.55, 0.45)]
	var col: Color = list[randi() % list.size()].lerp(Color(0.8, 0.76, 0.68), 0.45)
	_p.append({"pos": pos, "vel": vel, "age": 0.0, "life": life, "size": size, "col": col, "puff": true})


func _burst(count: int, power: float, spread: float) -> void:
	var pal := _ground_palette()
	for i in 3 + int(count / 3):
		var sd := -1.0 if i % 2 == 0 else 1.0
		_puff(_player.global_position + Vector2(sd * randf_range(1.0, 7.0) * spread, -2.0 - randf_range(0.0, 2.0)),
				Vector2(sd * randf_range(14.0, 40.0) * power, -randf_range(3.0, 14.0)), pal, randf_range(0.4, 0.7), randf_range(2.6, 4.2) * (0.8 + 0.4 * power))
	count = int(count / 2)
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var vel := Vector2(side * randf_range(22.0, 70.0) * power, -randf_range(8.0, 46.0) * power)
		_add(_player.global_position + Vector2(side * randf_range(1.0, 8.0) * spread, -1.0), vel, pal, randf_range(0.25, 0.5))


func _run_puff(dir: float, n: int) -> void:
	var pal := _ground_palette()
	_puff(_player.global_position + Vector2(dir * randf_range(3.0, 7.0), -2.0),
			Vector2(dir * randf_range(8.0, 20.0), -randf_range(2.0, 9.0)), pal, randf_range(0.32, 0.5), randf_range(2.0, 3.2))
	n = 1 if randf() < 0.5 else 0
	for i in n:
		var vel := Vector2(dir * randf_range(12.0, 34.0), -randf_range(6.0, 26.0))
		_add(_player.global_position + Vector2(dir * randf_range(2.0, 6.0), -1.0), vel, pal, randf_range(0.2, 0.34))


func _add(pos: Vector2, vel: Vector2, pal: Array, life: float) -> void:
	var from_top := randf() < 0.55
	var list: Array = pal[0] if from_top else pal[1]
	if list.is_empty():
		list = pal[0] if not pal[0].is_empty() else [Color(0.6, 0.55, 0.45)]
	var col: Color = list[randi() % list.size()]
	if randf() < 0.3:
		col = col.lightened(0.25)  # polvo claro
	_p.append({"pos": pos, "vel": vel, "age": 0.0, "life": life, "size": 1.0 + float(randi() % 2) + (1.0 if randf() < 0.15 else 0.0), "col": col})
	if _p.size() > 160:
		_p.remove_at(0)


# --------------------------------------------------- Colores del suelo real

## [colores de la superficie (pasto), colores de más abajo (tierra)] del tile bajo los pies. Si el suelo no es un
## TileMapLayer (plataformas móviles, etc.) se reutiliza la última paleta.
func _ground_palette() -> Array:
	var space := _player.get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(_player.global_position + Vector2(0, -2), _player.global_position + Vector2(0, 10), 1)
	var hit := space.intersect_ray(q)
	if hit.is_empty() or not (hit.collider is TileMapLayer):
		return _last_palette
	var layer := hit.collider as TileMapLayer
	var cell := layer.get_coords_for_body_rid(hit.rid)
	var sid := layer.get_cell_source_id(cell)
	if sid < 0:
		return _last_palette
	var coords := layer.get_cell_atlas_coords(cell)
	var key := "%d:%d,%d" % [sid, coords.x, coords.y]
	if _pal_cache.has(key):
		_last_palette = _pal_cache[key]
		return _last_palette
	var src := layer.tile_set.get_source(sid) as TileSetAtlasSource
	if src == null or src.texture == null:
		return _last_palette
	var img := _image_of(src.texture)
	var rect := src.get_tile_texture_region(coords)
	var tops: Array = []
	var bottoms: Array = []
	for x in range(rect.position.x, rect.end.x):
		var found := 0
		for y in range(rect.position.y, rect.end.y):
			var c := img.get_pixel(x, y)
			if c.a < 0.9:
				continue
			found += 1
			if found <= 3:
				tops.append(Color(c.r, c.g, c.b, 1.0))
			elif found >= 7:
				bottoms.append(Color(c.r, c.g, c.b, 1.0))
	if tops.size() > 24:
		tops = tops.slice(0, 24)
	if bottoms.size() > 24:
		bottoms = bottoms.slice(0, 24)
	var pal := [tops, bottoms]
	_pal_cache[key] = pal
	_last_palette = pal
	return pal


func _image_of(tex: Texture2D) -> Image:
	if not _img_cache.has(tex):
		var im := tex.get_image()
		if im.is_compressed():
			im.decompress()
		_img_cache[tex] = im
	return _img_cache[tex]
