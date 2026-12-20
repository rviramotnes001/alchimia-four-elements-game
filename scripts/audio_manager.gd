extends Node
## Autoload "AudioManager": canales de audio, volumen y reproducción de música y efectos.
## - Canales: Master (general), Music (música), SFX (efectos). Se crean aquí por código, no hace falta un bus layout.
## - Volumen: 0..1 por canal, se guarda en user://settings.cfg ([audio] master/music/sfx) y se aplica al arrancar.
## - Efectos:  AudioManager.play_sfx(&"jump")  -> res://audio/sfx/jump.(ogg|wav|mp3). Si el archivo no existe, no pasa nada.
## - Música:   AudioManager.play_music(&"bosque") -> res://audio/music/bosque.(ogg|mp3|wav), en bucle y con fundido.
##             AudioManager.stop_music(1.0). Si ya suena esa pista no la reinicia.

const SETTINGS_PATH := "user://settings.cfg"
const SFX_DIRS: Array[String] = ["res://audio/sfx/Chapter 1/", "res://audio/sfx/"]
const MUSIC_DIR := "res://audio/music/"
const MIN_CROSSFADE := 0.4
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const KINDS: Array[StringName] = [&"master", &"music", &"sfx"]
const BUS_NAMES := {&"master": "Master", &"music": "Music", &"sfx": "SFX"}
const DEFAULT_VOLUME := 0.8
const SFX_VOICES := 12

var _volume := {&"master": DEFAULT_VOLUME, &"music": DEFAULT_VOLUME, &"sfx": DEFAULT_VOLUME}
var _cache := {}  # ruta -> AudioStream o null (null = no existe)
var _variants := {}  # id -> Array de AudioStream
var _voices: Array[AudioStreamPlayer] = []
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_cur: AudioStreamPlayer
var _music_id: StringName = &""
var _music_tween: Tween
## Ambiente (sonido de fondo en bucle de cada zona: pájaros, río, grillos...). Va por el canal de efectos.
var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _amb_cur: AudioStreamPlayer
var _amb_id: StringName = &""
var _amb_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("Music")
	_ensure_bus("SFX")
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
	_music_a = _make_music_player()
	_music_b = _make_music_player()
	_music_cur = _music_a
	_amb_a = _make_music_player()
	_amb_b = _make_music_player()
	_amb_a.bus = "SFX"
	_amb_b.bus = "SFX"
	_amb_cur = _amb_a
	_load_settings()
	for k in KINDS:
		_apply(k)


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	return p


# ------------------------------------------------------------------ Volumen

## Volumen 0..1 del canal (&"master", &"music" o &"sfx").
func get_volume(kind: StringName) -> float:
	return float(_volume.get(kind, DEFAULT_VOLUME))


func set_volume(kind: StringName, value: float, save: bool = true) -> void:
	if not _volume.has(kind):
		return
	_volume[kind] = clampf(value, 0.0, 1.0)
	_apply(kind)
	if save:
		_save_settings()


## Sube 10 puntos y vuelve a 0 después de 100 (para botones de menú). Devuelve el valor nuevo.
func cycle_volume(kind: StringName) -> float:
	var pct := int(round(get_volume(kind) * 10.0))
	pct = (pct + 1) % 11
	set_volume(kind, float(pct) / 10.0)
	return get_volume(kind)


func volume_percent(kind: StringName) -> int:
	return int(round(get_volume(kind) * 100.0))


func _apply(kind: StringName) -> void:
	var idx := AudioServer.get_bus_index(BUS_NAMES[kind])
	if idx < 0:
		return
	var v := get_volume(kind)
	AudioServer.set_bus_volume_db(idx, linear_to_db(v) if v > 0.001 else -80.0)
	AudioServer.set_bus_mute(idx, v <= 0.001)


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for k in KINDS:
		_volume[k] = clampf(float(config.get_value("audio", String(k), DEFAULT_VOLUME)), 0.0, 1.0)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	for k in KINDS:
		config.set_value("audio", String(k), get_volume(k))
	config.save(SETTINGS_PATH)


# ------------------------------------------------------------------ Efectos

## Reproduce un efecto de res://audio/sfx/<id>. `pitch_jitter` varía un poco el tono (0.05 = ±5%) para que no suene repetido.
var _last_select_ms := -10000


## Sonido de mover el cursor por un menú. No suena justo después de elegir una opción (ahí el menú cambia y el
## foco salta solo al primer botón, y eso no es "mover").
func play_ui_move() -> void:
	if Time.get_ticks_msec() - _last_select_ms < 350:
		return
	play_sfx(&"ui_move", 0.0, 0.03)


func play_ui_select() -> void:
	_last_select_ms = Time.get_ticks_msec()
	play_sfx(&"ui_select", -4.0)


func play_sfx(id: StringName, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> AudioStreamPlayer:
	var stream := _pick_sfx(id)
	if stream == null:
		return null
	var voice: AudioStreamPlayer = null
	for p in _voices:
		if not p.playing:
			voice = p
			break
	if voice == null:
		voice = _voices[0]  # todas ocupadas: se corta la más vieja
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	voice.play()
	return voice


## Baja el volumen de una voz que ya suena (la que devolvió play_sfx) hasta apagarla y la detiene.
func fade_out_voice(voice: AudioStreamPlayer, time: float = 0.6) -> void:
	if voice == null or not is_instance_valid(voice) or not voice.playing:
		return
	var tw := create_tween()
	tw.tween_property(voice, "volume_db", -60.0, time)
	tw.tween_callback(func():
		if is_instance_valid(voice):
			voice.stop())


## Sonido con distancia: se oye completo cerca de la cámara y se apaga poco a poco al alejarse
## (NEAR px = volumen completo, FAR px = ya no suena). Para enemigos y cosas del mundo, no para la interfaz.
const SFX_NEAR := 170.0
const SFX_FAR := 620.0
const SFX_FAR_DB := -22.0


func play_sfx_at(id: StringName, world_pos: Vector2, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		play_sfx(id, volume_db, pitch_jitter)
		return
	var d := world_pos.distance_to(cam.get_screen_center_position())
	if d >= SFX_FAR:
		return
	var k := clampf((d - SFX_NEAR) / (SFX_FAR - SFX_NEAR), 0.0, 1.0)
	play_sfx(id, volume_db + SFX_FAR_DB * k * k, pitch_jitter)


## Reproduce `id`; si ese sonido aún no existe en audio/sfx, reproduce `fallback` (con su propio volumen).
func play_sfx_or(id: StringName, volume_db: float, fallback: StringName, fallback_db: float, pitch_jitter: float = 0.0) -> AudioStreamPlayer:
	if has_sfx(id):
		return play_sfx(id, volume_db, pitch_jitter)
	elif fallback != &"":
		return play_sfx(fallback, fallback_db, pitch_jitter)
	return null


## Si existe el sonido `id` lo usa; si no, el de respaldo (para sonidos nuevos que aún no están en audio/sfx).
func has_sfx(id: StringName) -> bool:
	return _pick_sfx(id) != null


# ------------------------------------------------------------------ Música

## Música de res://audio/music/<id>, en bucle, con fundido cruzado. Si ya suena, no hace nada.
func play_music(id: StringName, fade: float = 1.5, volume_db: float = 0.0, loop: bool = true) -> void:
	if id == _music_id and _music_cur.playing:
		return
	var stream := _find_stream(MUSIC_DIR, id)
	if stream == null:
		return
	stream = stream.duplicate()
	if "loop" in stream:
		stream.loop = loop
	var incoming := _music_b if _music_cur == _music_a else _music_a
	var outgoing := _music_cur
	incoming.stream = stream
	incoming.volume_db = -80.0
	incoming.play()
	_music_cur = incoming
	_music_id = id
	if _music_tween != null:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_fade_music(incoming, db_to_linear(volume_db), maxf(fade, MIN_CROSSFADE), true)
	if outgoing.playing:
		_fade_music(outgoing, 0.0, maxf(fade, MIN_CROSSFADE), false)
		_music_tween.chain().tween_callback(outgoing.stop)


## Fundido por amplitud con curva de potencia constante: la canción que sale y la que entra se oyen a la vez.
## (Interpolar volume_db en línea recta dejaba un hueco y sonaba a corte.)
func _fade_music(p: AudioStreamPlayer, to_amp: float, time: float, fading_in: bool) -> void:
	var from_amp := db_to_linear(p.volume_db) if p.volume_db > -79.0 else 0.0
	_music_tween.tween_method(func(t: float) -> void:
		var k := sin(t * PI * 0.5) if fading_in else 1.0 - cos(t * PI * 0.5)
		p.volume_db = maxf(linear_to_db(lerpf(from_amp, to_amp, k)), -80.0), 0.0, 1.0, time)


## Ambiente en bucle (res://audio/sfx/<id>), con fundido cruzado; id vacío = silencio. Si ya suena, no hace nada.
func play_ambience(id: StringName, fade: float = 2.0, volume_db: float = -14.0) -> void:
	if id == _amb_id and (id == &"" or _amb_cur.playing):
		return
	var stream: AudioStream = null
	if id != &"":
		for d in SFX_DIRS:
			stream = _find_stream(d, id)
			if stream != null:
				break
	_amb_id = id if stream != null else &""
	if _amb_tween != null:
		_amb_tween.kill()
	_amb_tween = create_tween().set_parallel(true)
	var outgoing := _amb_cur
	if stream != null:
		stream = stream.duplicate()
		if "loop" in stream:
			stream.loop = true
		var incoming := _amb_b if _amb_cur == _amb_a else _amb_a
		incoming.stream = stream
		incoming.volume_db = -80.0
		incoming.play()
		_amb_cur = incoming
		_amb_tween.tween_property(incoming, "volume_db", volume_db, maxf(fade, 0.01))
	if outgoing.playing and outgoing != _amb_cur or stream == null:
		_amb_tween.tween_property(outgoing, "volume_db", -80.0, maxf(fade, 0.01))
		_amb_tween.chain().tween_callback(outgoing.stop)


## ¿Existe la pista res://audio/music/<id>?
func has_music(id: StringName) -> bool:
	return _find_stream(MUSIC_DIR, id) != null


func stop_music(fade: float = 1.0) -> void:
	_music_id = &""
	if _music_tween != null:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	for p in [_music_a, _music_b]:
		if p.playing:
			_music_tween.tween_property(p, "volume_db", -80.0, maxf(fade, 0.01))
	_music_tween.chain().tween_callback(func() -> void:
		_music_a.stop()
		_music_b.stop())


func current_music() -> StringName:
	return _music_id


## Efecto "id" o, si hay variantes (id_1, id_2, ... hasta id_8), una al azar.
func _pick_sfx(id: StringName) -> AudioStream:
	if not _variants.has(id):
		var list: Array = []
		for d in SFX_DIRS:
			var single := _find_stream(d, id)
			if single != null:
				list.append(single)
			for i in range(1, 9):
				var v := _find_stream(d, StringName("%s_%d" % [id, i]))
				if v != null:
					list.append(v)
		_variants[id] = list
	var options: Array = _variants[id]
	if options.is_empty():
		return null
	return options[randi() % options.size()]


func _find_stream(dir: String, id: StringName) -> AudioStream:
	for ext in EXTENSIONS:
		var path := "%s%s.%s" % [dir, id, ext]
		if _cache.has(path):
			if _cache[path] != null:
				return _cache[path]
			continue
		if ResourceLoader.exists(path):
			_cache[path] = load(path) as AudioStream
			return _cache[path]
		_cache[path] = null
	return null
