extends Node2D
## Sala de prueba: muestra TODAS las animaciones de cada enemigo, una página por enemigo.
## Izq/Der: cambiar enemigo · Espacio: pausa · , y . : frame anterior/siguiente (en pausa)
## 1/2/3: velocidad 0.25x / 0.5x / 1x · G: línea de suelo · R: reiniciar animaciones

var ENEMIES: Array = [
	["Rata (EnemySlime)", EnemySlime],
	["Lobo (EnemyBoar)", EnemyBoar],
	["Avispa (EnemyBat)", EnemyBat],
	["Sátiro (EnemySatyr)", EnemySatyr],
	["Mandrágora (EnemyMandrake)", EnemyMandrake],
	["Gota de agua (EnemyWater)", EnemyWater],
	["Guardián (EnemyGuardian)", EnemyGuardian],
	["Gólem (EnemyGolem)", EnemyGolem],
	["JEFE AGUA (Pixellab, carpeta)", "res://art/Enemies/_pixellab/boss_water_golem"],
]

var _page := 0
var _paused := false
var _speed := 1.0
var _grid := true
var _cells: Array = []
var _ground_lines: Array = []
var _title: Label
var _help: Label


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.18, 0.2)
	bg.size = Vector2(640, 360)
	bg.z_index = -10
	add_child(bg)
	_title = _label(Vector2(6, 3), 10)
	_help = _label(Vector2(6, 346), 7)
	_help.text = "◄ ► enemigo   ESPACIO pausa   , . frame a frame   1/2/3 velocidad   G suelo   R reiniciar"
	_show_page()


func _label(pos: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	add_child(l)
	return l


func _show_page() -> void:
	for c in _cells:
		c["sprite"].queue_free()
		c["label"].queue_free()
	_cells.clear()
	_ground_lines.clear()
	var entry: Array = ENEMIES[_page]
	var sf: SpriteFrames
	var anchor := Vector2.ZERO
	var sc := 1.0
	if entry[1] is String:
		sf = _frames_from_dir(entry[1])
		anchor = Vector2(64, 92)
	else:
		var e: Enemy = entry[1].new()
		sf = e._make_frames()
		anchor = e._sprite_anchor()
		sc = e._sprite_scale()
		e.free()
	var names := sf.get_animation_names()
	var n := names.size()
	var cols := 3 if n <= 6 else 4
	var zoom := 2.0 if cols == 3 else 1.0
	if entry[1] is String:
		zoom = 1.5 if cols == 3 else 1.1
		for an in names:
			sf.set_animation_speed(an, 9.0)
	var rows := int(ceil(float(n) / cols))
	var cw := 640.0 / cols
	var ch := minf(150.0, 320.0 / rows)
	for i in n:
		var an: StringName = names[i]
		var col := i % cols
		var row := i / cols
		var ground := Vector2(col * cw + cw / 2.0, 20.0 + row * ch + ch - 22.0)
		var s := AnimatedSprite2D.new()
		s.sprite_frames = sf
		s.centered = false
		s.scale = Vector2.ONE * sc * zoom
		s.position = ground - anchor * sc * zoom
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(s)
		s.play(an)
		var l := _label(Vector2(col * cw + 4, 20.0 + row * ch + 2), 8)
		_cells.append({"sprite": s, "label": l, "name": an, "wait": 0.0})
		_ground_lines.append([ground + Vector2(-cw / 2.0 + 6, 0), ground + Vector2(cw / 2.0 - 6, 0)])
	_title.text = "%s   (%d/%d)   escala en juego %.2f  ·  vista x%.0f" % [entry[0], _page + 1, ENEMIES.size(), sc, zoom]
	_apply_speed()
	queue_redraw()


## Carga cada subcarpeta de `dir` como una animación (png ordenados). Útil para ver arte nuevo sin integrarlo.
func _frames_from_dir(dir: String) -> SpriteFrames:
	var sf := Enemy.new_frames()
	var d := DirAccess.open(dir)
	if d == null:
		return sf
	var subs := Array(d.get_directories())
	subs.sort()
	for sub in subs:
		if sub == "candidates":
			continue
		var files: Array = []
		for f in DirAccess.get_files_at("%s/%s" % [dir, sub]):
			if f.ends_with(".png"):
				files.append(f)
		files.sort()
		if files.is_empty():
			continue
		var loop: bool = sub in ["idle", "walk", "run", "charge", "stun"]
		sf.add_animation(sub)
		sf.set_animation_speed(sub, 9.0)
		sf.set_animation_loop(sub, loop)
		for f in files:
			sf.add_frame(sub, load("%s/%s/%s" % [dir, sub, f]))
	return sf


func _draw() -> void:
	if not _grid:
		return
	for ln in _ground_lines:
		draw_line(ln[0], ln[1], Color(1, 1, 1, 0.25), 1.0)


func _apply_speed() -> void:
	for c in _cells:
		c["sprite"].speed_scale = _speed


func _process(delta: float) -> void:
	for c in _cells:
		var s: AnimatedSprite2D = c["sprite"]
		var an: StringName = c["name"]
		if not _paused and not s.is_playing() and not s.sprite_frames.get_animation_loop(an):
			c["wait"] += delta
			if c["wait"] > 0.7:
				c["wait"] = 0.0
				s.play(an)
		c["label"].text = "%s  %df  %.0ffps  [%d]" % [an, s.sprite_frames.get_frame_count(an), s.sprite_frames.get_animation_speed(an), s.frame]


func _step(d: int) -> void:
	for c in _cells:
		var s: AnimatedSprite2D = c["sprite"]
		var n := s.sprite_frames.get_frame_count(c["name"])
		s.pause()
		s.frame = posmod(s.frame + d, n)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_RIGHT:
			_page = (_page + 1) % ENEMIES.size()
			_show_page()
		KEY_LEFT:
			_page = (_page - 1 + ENEMIES.size()) % ENEMIES.size()
			_show_page()
		KEY_SPACE:
			_paused = not _paused
			for c in _cells:
				if _paused:
					c["sprite"].pause()
				else:
					c["sprite"].play(c["name"])
		KEY_PERIOD:
			_paused = true
			_step(1)
		KEY_COMMA:
			_paused = true
			_step(-1)
		KEY_1:
			_speed = 0.25
			_apply_speed()
		KEY_2:
			_speed = 0.5
			_apply_speed()
		KEY_3:
			_speed = 1.0
			_apply_speed()
		KEY_G:
			_grid = not _grid
			queue_redraw()
		KEY_R:
			_paused = false
			for c in _cells:
				c["sprite"].play(c["name"])
