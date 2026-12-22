class_name World
extends Node2D
## Mundo: contiene la sala actual, al jugador y al HUD (que persisten entre salas).
## Cambia de sala con un fundido: borra la sala vieja, instancia la nueva y coloca al jugador
## en el spawn pedido, con los límites de cámara de la nueva sala.
## Para añadir una sala: crea rooms/<id>.tscn y regístrala en ROOMS.
##
## También lleva la partida: último checkpoint, penalización por muerte (bolsa de monedas
## recuperable), guardado en disco (SaveGame) y `flags` (cosas ya vistas/hechas: cutscenes, tutorial...).

signal room_changed(room: Room)
## Se emite cada vez que cambia una bandera (el HUD la usa para mostrar llaves).
signal flag_changed(key: String)

enum StartMode { AUTO, NEW, CONTINUE }

const ROOMS := {
	&"a1": "res://rooms/a1.tscn",
	&"a2": "res://rooms/a2.tscn",
	&"a3": "res://rooms/a3.tscn",
	&"b1": "res://rooms/b1.tscn",
	&"b2": "res://rooms/b2.tscn",
	&"b3": "res://rooms/b3.tscn",
	&"b4": "res://rooms/b4.tscn",
	&"c1": "res://rooms/c1.tscn",
	&"c2": "res://rooms/c2.tscn",
	&"c3": "res://rooms/c3.tscn",
	&"c4": "res://rooms/c4.tscn",
	&"c5": "res://rooms/c5.tscn",
	&"d1": "res://rooms/d1.tscn",
	&"d2": "res://rooms/d2.tscn",
	&"d3": "res://rooms/d3.tscn",
	&"d4": "res://rooms/d4.tscn",
	&"d5": "res://rooms/d5.tscn",
	&"e1": "res://rooms/e1.tscn",
	&"e2": "res://rooms/e2.tscn",
	&"e3": "res://rooms/e3.tscn",
	&"e4": "res://rooms/e4.tscn",
	&"e5": "res://rooms/e5.tscn",
	&"golem": "res://rooms/golem.tscn",
	&"t1": "res://rooms/t1.tscn",
	&"s1": "res://rooms/s1.tscn",
	&"s4": "res://rooms/s4.tscn",
}
const FADE_TIME := 0.18
## Fracción de las monedas que se pierde al morir (quedan en una bolsa en el sitio de la muerte).
const LOSS_FRACTION := 0.25

## Cómo arranca la partida. El menú de inicio lo pone en NEW o CONTINUE antes de cargar el mundo.
## AUTO (por ahora, sin menú): continúa si hay guardado, si no empieza de cero.
static var start_mode: StartMode = StartMode.AUTO
## Flags con las que empieza una partida NUEVA (el menú anota aquí, p. ej., que la intro ya se vio).
static var new_game_flags: Dictionary = {}
## Prueba de una sala suelta (F6 sobre rooms/xx.tscn en el editor): la pone Room y NO toca el guardado.
static var test_room: StringName = &""
var _test_mode := false

@export var start_room: StringName = &"a1"
@export var start_spawn: StringName = &"default"

var current_room: Room
## Salas ya visitadas (para el mapa que se revela, más adelante).
var visited: Dictionary = {}
## Enemigos vencidos por sala (id de sala -> nombres de nodo): no reaparecen al volver (vida única).
var defeated: Dictionary = {}
## Por sala y enemigo: cuándo se venció por última vez (segundos Unix) y cuántas veces. Sirve para reaparecerlo.
var defeat_info: Dictionary = {}
## Segundos que tienen que pasar para que un enemigo vencido reaparezca al volver a la sala.
const RESPAWN_SECS := 150.0
## Cada vez que reaparece, su botín se multiplica por esto (1.ª vez 0.4, 2.ª 0.16...).
const RESPAWN_LOOT := 0.4
## Último checkpoint activado. Sin checkpoint (id vacío) se reaparece en la entrada de `start_room`.
var checkpoint_room: StringName = &""
var checkpoint_id: StringName = &""
## Bolsa de monedas perdidas: {room, x, y, amount} o vacío.
var lost: Dictionary = {}
## Marcas de progreso (clave -> bool/int/String). Se guardan en disco.
var flags: Dictionary = {}

var _changing := false
var _in_cutscene := false
var _toast: Label
var _toast_tween: Tween
var _hint: RichTextLabel
var _hint_owner: Node
var _hint_key := ""
var _hint_tween: Tween

@onready var holder: Node2D = $RoomHolder
@onready var player: Player = $Player
@onready var fade: ColorRect = $Fade/Rect


func _ready() -> void:
	add_to_group("world")
	fade.modulate.a = 1.0
	_build_toast()
	add_child(PauseMenu.new())
	add_child(MapScreen.new())  # después de la pausa: recibe las teclas antes (M, Esc)
	player.auto_respawn = false
	player.died.connect(_on_player_died)
	if OS.is_debug_build() and test_room != &"" and ROOMS.has(test_room):
		_test_mode = true
		start_room = test_room
		start_spawn = &"default"
		start_mode = StartMode.NEW
		new_game_flags = {"cutscene_intro": true}
		test_room = &""
	checkpoint_room = start_room
	# Las salidas ignoran al jugador mientras se coloca (el motor aún puede tener su posición vieja).
	_changing = true
	if start_mode != StartMode.NEW and SaveGame.exists():
		var data := SaveGame.read()
		if not data.is_empty():
			_apply_save(data)
	if start_mode == StartMode.NEW:
		flags = new_game_flags.duplicate()
		new_game_flags = {}
	if _test_mode:
		# Prueba de sala: nada se guarda. Erek empieza SIN elementos, como en el Capítulo 1 de verdad (antes se
		# desbloqueaban todos y eso escondía cosas que pedían un elemento); F6 los desbloquea si hacen falta.
		show_toast(tr("ROOM_TEST_MODE"))
	_enter_room(checkpoint_room, start_spawn if checkpoint_id == &"" else &"default")
	_move_to_checkpoint()
	await get_tree().physics_frame
	await _fade_to(0.0)
	_changing = false


## ¿Se puede abrir el menú de pausa? No durante cargas, transiciones ni cutscenes.
func can_pause() -> bool:
	return not _changing and not _in_cutscene and player.state != Player.State.DEAD


func _unhandled_input(event: InputEvent) -> void:
	# Depuración: Mayús+Retroceso borra el guardado y empieza de cero.
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and event.shift_pressed and event.keycode == KEY_BACKSPACE:
		SaveGame.delete()
		start_mode = StartMode.NEW
		get_tree().reload_current_scene()
	# Depuración: C reproduce la cutscene "intro".
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and not event.shift_pressed and event.keycode == KEY_C:
		play_cutscene(&"intro", false)
	# Depuración: [ y ] saltan a la sala anterior / siguiente (orden de ROOMS) para revisar cada nivel sin recorrerlo.
	if OS.is_debug_build() and event is InputEventKey and event.pressed and not event.echo \
			and (event.keycode == KEY_BRACKETLEFT or event.keycode == KEY_BRACKETRIGHT):
		var ids: Array = ROOMS.keys()
		var i: int = ids.find(current_room.room_id)
		var step: int = 1 if event.keycode == KEY_BRACKETRIGHT else -1
		change_room(ids[posmod(i + step, ids.size())], &"default")


# ------------------------------------------------------------------ Salas

## Cambia de sala (lo llama RoomExit). Ignora ids sin registrar.
## Mientras el jefe está vivo no se puede salir de su sala (lo activa/desactiva el Gólem).
var boss_locked := false


func change_room(room_id: StringName, spawn_name: StringName) -> void:
	if _changing or boss_locked:
		return
	if not ROOMS.has(room_id):
		push_warning("World: la sala '%s' no está registrada." % room_id)
		return
	_changing = true
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _fade_to(1.0)
	_enter_room(room_id, spawn_name)
	await get_tree().physics_frame
	player.process_mode = Node.PROCESS_MODE_INHERIT
	await _fade_to(0.0)
	_changing = false


func _enter_room(room_id: StringName, spawn_name: StringName) -> void:
	if current_room:
		holder.remove_child(current_room)
		current_room.queue_free()
	_clear_projectiles()
	var scene := load(ROOMS[room_id]) as PackedScene
	current_room = scene.instantiate() as Room
	holder.add_child(current_room)
	var pos := current_room.get_spawn(spawn_name)
	player.global_position = pos
	player.velocity = Vector2.ZERO
	# Si muere, reaparece en el último checkpoint (ver _on_player_died).
	player._spawn_position = pos
	var cam := player.get_node("Camera2D") as Camera2D
	current_room.apply_camera_limits(cam)
	if cam is PixelCamera:
		cam.reset_view()
		cam.snap_now()
	cam.reset_smoothing()
	visited[room_id] = true
	if OS.is_debug_build():
		for problem in EnemyZones.check_room(current_room):
			push_warning("Sala %s: %s" % [room_id, problem])
	_track_enemies(room_id)
	_spawn_lost_bag()
	_play_room_music(room_id)
	room_changed.emit(current_room)


## Quita los enemigos ya vencidos de esta sala y anota los que mueran de ahora en adelante.
## Volumen de cada ambiente (medido: amb_a..e vienen muy bajos, ~-44 dB de media; amb_golem muy alto, ~-19 dB).
## Todos quedan como un fondo suave (~-44 dB) debajo de la música. Se ajusta aquí si alguno se oye mucho o poco.
const AMB_DB := {"amb_a": 0.0, "amb_b": 0.0, "amb_c": -1.0, "amb_d": -2.0, "amb_e": -1.0, "amb_golem": -25.0}


## Música por sala (fija: no cambia por combate). Cada zona tiene su tema, ligado a su arte y su luz:
##   arena del Gólem = jefe; salas secretas = secreto_1 / secreto_2;
##   resto: "sala_<id>" si existe (tema propio de una sala), si no "zona_<letra>" (zona_a ... zona_e),
##   y si aún no existe esa pista, la de antes (bosque; bosque_oscuro en la zona D).
## Las pistas van en res://audio/music/. Salas de la misma zona comparten pista: al pasar de una a otra
## la música sigue sin cortarse.
func _play_room_music(room_id: StringName) -> void:
	var id := str(room_id)
	# Ambiente de la zona (amb_a ... amb_e, amb_golem); salas secretas en silencio de ambiente.
	if id.begins_with("s"):
		AudioManager.play_ambience(&"")
	else:
		var amb := "amb_golem" if id == "golem" else "amb_" + id.left(1)
		AudioManager.play_ambience(StringName(amb), 2.0, AMB_DB.get(amb, -6.0))
	if id == "golem" and not bool(get_flag("golem_defeated", false)):
		AudioManager.play_music(&"jefe_golem", 2.5, -6.0)
		return
	if id == "s1":
		AudioManager.play_music(&"secreto_1", 2.5, -6.0)
		return
	if id == "s4":
		AudioManager.play_music(&"secreto_2", 2.5, -6.0)
		return
	var zone := "e" if id == "golem" else id.left(1)
	for cand in [StringName("sala_" + id), StringName("zona_" + zone)]:
		if AudioManager.has_music(cand):
			AudioManager.play_music(cand, 3.0, -6.0)
			return
	if id.length() == 2 and id.begins_with("d"):
		AudioManager.play_music(&"bosque_oscuro", 3.0, -6.0)  # zona D: raíces
	else:
		AudioManager.play_music(&"bosque", 3.0, -6.0)


## Al vencer al jefe: fanfarria corta y luego vuelve la música de la zona (zona_e en la arena).
func play_victory_music() -> void:
	AudioManager.play_music(&"victoria", 0.4, -4.0, false)
	await get_tree().create_timer(15.5).timeout
	if current_room != null and str(current_room.room_id) == "golem":
		_play_room_music(current_room.room_id)


func _track_enemies(room_id: StringName) -> void:
	var enemies := current_room.get_node_or_null("Enemies")
	if enemies == null:
		return
	var gone: Array = defeated.get(room_id, [])
	var infos: Dictionary = defeat_info.get(room_id, {})
	var now := Time.get_unix_time_from_system()
	for e in enemies.get_children():
		var info: Dictionary = infos.get(String(e.name), {})
		if e.name in gone:
			var can_respawn: bool = bool(e.get("respawns")) and now - float(info.get("t", now)) >= RESPAWN_SECS
			if not can_respawn:
				e.queue_free()
				continue
			gone.erase(e.name)  # vuelve a estar vivo
		if info.has("n") and e.get("drop_scale") != null:
			e.drop_scale = pow(RESPAWN_LOOT, int(info["n"]))  # ya lo vencieron antes: suelta menos
		if e.has_signal("died"):
			e.died.connect(_on_enemy_died.bind(room_id, e.name))


func _on_enemy_died(room_id: StringName, enemy_name: StringName) -> void:
	if not defeated.has(room_id):
		defeated[room_id] = []
	if enemy_name not in defeated[room_id]:
		defeated[room_id].append(enemy_name)
	if not defeat_info.has(room_id):
		defeat_info[room_id] = {}
	var prev: Dictionary = (defeat_info[room_id] as Dictionary).get(String(enemy_name), {})
	defeat_info[room_id][String(enemy_name)] = {"t": Time.get_unix_time_from_system(), "n": int(prev.get("n", 0)) + 1}


func _clear_projectiles() -> void:
	for child in get_children():
		var script := child.get_script() as Script
		if script and script.resource_path in ["res://scripts/arrow.gd", "res://scripts/water_jet.gd"]:
			child.queue_free()


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(fade, "modulate:a", alpha, FADE_TIME)
	await tween.finished


# ------------------------------------------------------------ Checkpoints y muerte

func is_active_checkpoint(id: StringName) -> bool:
	return checkpoint_id != &"" and checkpoint_id == id and current_room != null \
		and current_room.room_id == checkpoint_room


## Lo llama Checkpoint al pulsar E: cura, lo marca como el último y guarda en disco.
func activate_checkpoint(cp: Checkpoint) -> void:
	checkpoint_room = current_room.room_id
	checkpoint_id = cp.checkpoint_id
	for c in get_tree().get_nodes_in_group("checkpoints"):
		c.set_active(c == cp)
	player._spawn_position = cp.global_position
	player.heal(player.max_health)
	player.ensure_min_arrows()
	if save_game():
		show_toast(tr("CHECKPOINT_SAVED"))


## Coloca al jugador en el checkpoint activo de la sala actual (si existe).
func _move_to_checkpoint() -> void:
	if checkpoint_id == &"":
		return
	for c in get_tree().get_nodes_in_group("checkpoints"):
		if c.checkpoint_id == checkpoint_id and current_room.is_ancestor_of(c):
			player.global_position = c.global_position
			player._spawn_position = c.global_position
			player.velocity = Vector2.ZERO
			c.set_active(true)
			return
	push_warning("World: no se encontró el checkpoint '%s' en la sala %s." % [checkpoint_id, checkpoint_room])


func _on_player_died() -> void:
	AudioManager.play_music(&"game_over", 0.4, -4.0, false)
	# Penalización: pierde parte de las monedas; quedan en una bolsa donde murió.
	var lost_amount := int(player.coins * LOSS_FRACTION)
	if lost_amount > 0:
		player.coins -= lost_amount
		player.coins_changed.emit(player.coins)
		# Si murió cayendo a un foso, la bolsa queda en el último suelo firme (alcanzable), no en el abismo.
		var bag_pos: Vector2 = player.global_position
		if player.death_by_fall and player.last_safe_position != Vector2.ZERO:
			bag_pos = player.last_safe_position
		lost = {
			"room": String(current_room.room_id),
			"x": bag_pos.x,
			"y": _ground_y_below(bag_pos),
			"amount": lost_amount,
		}
	await get_tree().create_timer(player.respawn_delay).timeout
	while _changing:
		await get_tree().process_frame
	_changing = true
	await _fade_to(1.0)
	_enter_room(checkpoint_room, start_spawn if checkpoint_id == &"" else &"default")
	_move_to_checkpoint()
	player.respawn()
	await get_tree().physics_frame
	await _fade_to(0.0)
	_changing = false


func _ground_y_below(pos: Vector2) -> float:
	var query := PhysicsRayQueryParameters2D.create(pos + Vector2(0, -8), pos + Vector2(0, 160), 1)
	var hit := player.get_world_2d().direct_space_state.intersect_ray(query)
	return hit.position.y if not hit.is_empty() else pos.y


func _spawn_lost_bag() -> void:
	if lost.is_empty() or StringName(str(lost.get("room", ""))) != current_room.room_id:
		return
	var bag := LostCoins.new()
	bag.amount = int(lost.get("amount", 0))
	current_room.add_child(bag)
	bag.global_position = Vector2(float(lost.get("x", 0.0)), float(lost.get("y", 0.0)))
	bag.collected.connect(_on_bag_collected)


func _on_bag_collected(amount: int) -> void:
	lost = {}
	show_toast(tr("COINS_RECOVERED") % amount)


# ------------------------------------------------------------------ Cutscenes

## Reproduce una cutscene (ver scripts/cutscenes.gd): fundido a negro, pausa el juego, la muestra y
## vuelve con otro fundido. Con `once` solo se ve la primera vez (queda en las flags como "cutscene_<id>").
## Con `save_after` guarda la partida al terminar. Se puede llamar con `await` para esperar a que acabe.
func play_cutscene(id: StringName, once: bool = true, save_after: bool = false) -> void:
	var flag := "cutscene_" + String(id)
	if once and get_flag(flag, false):
		return
	if _changing or _in_cutscene:
		return
	if not Cutscenes.exists(id):
		push_warning("World: la cutscene '%s' no está registrada en Cutscenes.LIST." % id)
		return
	_in_cutscene = true
	_changing = true  # bloquea las salidas de sala mientras dura
	await _fade_to(1.0)
	get_tree().paused = true
	var cs := CutscenePlayer.play(self, id)
	fade.modulate.a = 0.0  # el reproductor ya cubre la pantalla de negro (el fundido del mundo está en una capa superior)
	await cs.finished
	fade.modulate.a = 1.0  # tapa el corte cuando el reproductor se libera
	get_tree().paused = false
	set_flag(flag, true)
	if save_after:
		save_game()
	await _fade_to(0.0)
	_changing = false
	_in_cutscene = false


## Diálogo cinemático con retratos (barras arriba/abajo). El jugador y el jefe se quedan quietos hasta que termine.
# ------------------------------------------------------------------ Conversación (Erek quieto, sin HUD)
## Mientras se lee o se habla (estelas, diálogos con retrato): Erek se queda en idle sin control, el HUD se
## oculta, los enemigos esperan (Player.is_frozen) y el texto avanza solo cuando el jugador pulsa. Al terminar,
## el control vuelve cuando se sueltan los botones, para que la pulsación que cierra no haga saltar ni atacar.
## Las reacciones cortas ("me falta la llave") NO usan esto: son globos que no detienen a Erek.
const TALK_BUTTONS: Array[StringName] = [&"jump", &"attack", &"interact", &"ui_accept", &"dash"]
var _talks := 0
var _hud_tween: Tween


func begin_talk() -> void:
	_talks += 1
	if _talks > 1:
		return
	player.input_locked = true
	player.velocity.x = 0.0
	_fade_hud(false)


func end_talk() -> void:
	_talks = maxi(_talks - 1, 0)
	if _talks > 0:
		return
	# Espera a que suelte los botones (como mucho medio segundo) antes de devolver el control.
	var t := 0.0
	while t < 0.5 and TALK_BUTTONS.any(func(a): return InputMap.has_action(a) and Input.is_action_pressed(a)):
		await get_tree().process_frame
		t += get_process_delta_time()
	if _talks == 0:
		player.input_locked = false
		_fade_hud(true)


func is_talking() -> bool:
	return _talks > 0


## Conversación con globo (estelas, personajes del mundo): bloquea hasta que el jugador la cierra.
func talk(speaker: Node2D, text: String, offset := Vector2(0, -40)) -> void:
	begin_talk()
	var b := SpeechBubble.talk(speaker, text, offset)
	if b != null:
		await b.closed
	await end_talk()


func _fade_hud(show: bool) -> void:
	var hud := get_node_or_null("Hud") as CanvasLayer
	if hud == null:
		return
	if _hud_tween:
		_hud_tween.kill()
	_hud_tween = create_tween().set_parallel(true)
	for c in hud.get_children():
		if c is CanvasItem:
			_hud_tween.tween_property(c, "modulate:a", 1.0 if show else 0.0, 0.25)


func play_dialogue(id: StringName, once: bool = true) -> void:
	var flag := "dialogue_" + String(id)
	if once and get_flag(flag, false):
		return
	while _changing or _in_cutscene:
		await get_tree().process_frame
	if not Dialogues.exists(id):
		push_warning("World: el diálogo '%s' no está registrado en Dialogues.LIST." % id)
		return
	_in_cutscene = true
	begin_talk()  # el mundo sigue en marcha; Erek quieto en idle y sin HUD
	var d := DialogueScene.play(self, id)
	await d.finished
	await end_talk()
	set_flag(flag, true)
	_in_cutscene = false


# ------------------------------------------------------------------ Flags y guardado

func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value
	flag_changed.emit(key)


func get_flag(key: String, default: Variant = false) -> Variant:
	return flags.get(key, default)


func save_game() -> bool:
	if _test_mode:
		return false
	return SaveGame.write(_build_save())


## Datos que se guardan (separado de la escritura para poder probarlo sin tocar el archivo).
func _build_save() -> Dictionary:
	var defeated_out := {}
	for room in defeated:
		defeated_out[String(room)] = (defeated[room] as Array).map(func(n): return String(n))
	var info_out := {}
	for room in defeat_info:
		info_out[String(room)] = defeat_info[room]
	var visited_out: Array = []
	for room in visited:
		visited_out.append(String(room))
	var essences: Array = []
	for n in player.essence_counts:
		essences.append(n)
	return {
		"room": String(checkpoint_room),
		"checkpoint": String(checkpoint_id),
		"coins": player.coins,
		"essences": essences,
		"max_health": player.max_health,
		"arrows": player.arrows,
		"max_arrows": player.max_arrows,
		"consumables": player.consumables,
		"equipped": player.equipped_consumable,
		"weapon": int(player.weapon),
		"elements": Array(player.elemental.unlocked).map(func(e): return int(e)),
		"element": int(player.elemental.current),
		"powers": {
			"water_jet": player.elemental.water_jet,
			"water_breathing": player.elemental.water_breathing,
			"irrigation": player.elemental.irrigation,
		},
		"defeated": defeated_out,
		"defeat_info": info_out,
		"visited": visited_out,
		"lost": lost,
		"flags": flags,
	}


func _apply_save(data: Dictionary) -> void:
	var room := StringName(str(data.get("room", "")))
	if ROOMS.has(room):
		checkpoint_room = room
	checkpoint_id = StringName(str(data.get("checkpoint", "")))
	player.coins = int(data.get("coins", 0))
	var essences: Array = data.get("essences", [])
	for i in mini(essences.size(), player.essence_counts.size()):
		player.essence_counts[i] = int(essences[i])
	# Partida de antes de la esencia de alquimia (4 valores): las "azules" del Capítulo 1 eran las del capítulo.
	if essences.size() < player.essence_counts.size() and player.elemental.unlocked.is_empty():
		player.essence_counts[Pickup.ALCHEMY_ESSENCE] += player.essence_counts[0]
		player.essence_counts[0] = 0
	var saved_hp := int(data.get("max_health", player.max_health))
	if saved_hp < 50:  # partida vieja en medios corazones (6 = 100 puntos, +2 por contenedor = +20)
		saved_hp = 100 + (saved_hp - 6) * Player.HP_UNIT
	player.max_health = saved_hp
	player.health = player.max_health
	player.max_arrows = int(data.get("max_arrows", player.max_arrows))
	player.arrows = clampi(int(data.get("arrows", player.arrows)), 0, player.max_arrows)
	player.ensure_min_arrows()
	player.consumables = {}
	var cons_in: Dictionary = data.get("consumables", {})
	for cid in cons_in:
		if ConsumableDB.has(String(cid)) and int(cons_in[cid]) > 0:
			player.consumables[String(cid)] = int(cons_in[cid])
	player.equipped_consumable = String(data.get("equipped", ""))
	if not player.consumables.has(player.equipped_consumable):
		player.equipped_consumable = String(player.consumables.keys()[0]) if not player.consumables.is_empty() else ""
	_apply_loadout(data)
	defeated = {}
	var defeated_in: Dictionary = data.get("defeated", {})
	for room_key in defeated_in:
		var names: Array = []
		for n in defeated_in[room_key]:
			names.append(StringName(str(n)))
		defeated[StringName(room_key)] = names
	defeat_info = {}
	var info_in: Dictionary = data.get("defeat_info", {})
	var now := Time.get_unix_time_from_system()
	for room_key in defeated:
		var per: Dictionary = {}
		var saved: Dictionary = info_in.get(String(room_key), {})
		for n in defeated[room_key]:
			# Partidas viejas sin fecha: cuentan como vencidos "ahora" (no reaparecen de golpe al cargar).
			per[String(n)] = saved.get(String(n), {"t": now, "n": 1})
		defeat_info[room_key] = per
	visited = {}
	for room_key in data.get("visited", []):
		visited[StringName(str(room_key))] = true
	lost = data.get("lost", {}) as Dictionary
	flags = data.get("flags", {}) as Dictionary
	player.coins_changed.emit(player.coins)
	player.essences_changed.emit(player.essences_total())
	player.health_changed.emit(player.health, player.max_health)
	player.arrows_changed.emit(player.arrows, player.max_arrows)
	player.consumables_changed.emit()


## Arma actual, elementos desbloqueados, elemento activo y poderes de Agua.
func _apply_loadout(data: Dictionary) -> void:
	var elemental := player.elemental
	var powers: Dictionary = data.get("powers", {})
	elemental.water_jet = bool(powers.get("water_jet", false))
	elemental.water_breathing = bool(powers.get("water_breathing", false))
	elemental.irrigation = bool(powers.get("irrigation", false))
	var unlocked: Array[Elements.Type] = []
	for e in data.get("elements", []):
		var element := int(e)
		if element in ElementalPower.WHEEL_SLOTS and not (element as Elements.Type) in unlocked:
			unlocked.append(element as Elements.Type)
	# Capítulo 1: el Agua llega al vencer al Gólem. Una partida guardada sin esa marca no puede traerla
	# (por ejemplo de pruebas antiguas con el altar).
	if not bool((data.get("flags", {}) as Dictionary).get("golem_defeated", false)):
		elemental.water_jet = false
		elemental.water_breathing = false
		elemental.irrigation = false
		unlocked.erase(Elements.Type.WATER)
	elemental.unlocked = unlocked
	var active := int(data.get("element", Elements.NONE))
	elemental.current = active if active in unlocked else (unlocked[0] if not unlocked.is_empty() else Elements.NONE)
	elemental._emit_state.call_deferred()
	var weapon := int(data.get("weapon", Player.Weapon.SWORD))
	player.weapon = (weapon as Player.Weapon) if weapon in [Player.Weapon.SWORD, Player.Weapon.BOW] else Player.Weapon.SWORD
	player.weapon_changed.emit(player.weapon)


# ------------------------------------------------------------------ Aviso en pantalla

func _build_toast() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_toast = Label.new()
	_toast.add_theme_font_size_override("font_size", 10)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	_toast.anchor_right = 1.0
	_toast.anchor_left = 0.0
	_toast.offset_left = 0.0
	_toast.offset_right = 0.0
	_toast.offset_top = 40.0
	_toast.modulate.a = 0.0
	layer.add_child(_toast)
	_hint = RichTextLabel.new()
	_hint.fit_content = true
	_hint.scroll_active = false
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_theme_font_size_override("normal_font_size", 16)
	_hint.add_theme_color_override("default_color", Color("fff4dc"))
	_hint.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.95))
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_top = 68.0
	_hint.modulate.a = 0.0
	layer.add_child(_hint)


## Erek lo dice en un globo sobre su cabeza ("me falta la llave", "ya no hay fruta"...). Preferir esto a
## show_toast para todo lo que sea una reacción a algo que el jugador intentó.
func say(text: String, hold := -1.0) -> void:
	if player != null and is_instance_valid(player):
		player.say(text, hold)


## Texto breve arriba de la pantalla (checkpoint guardado, monedas recuperadas...).
func show_toast(text: String, hold: float = 1.6) -> void:
	if _toast_tween:
		_toast_tween.kill()
	_toast.text = text
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(hold)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


## Aviso fijo del tutorial mientras el jugador está en una zona (TutorialHint).
func show_hint(source: Node, text_key: String) -> void:
	_hint_owner = source
	_hint_key = text_key
	InputGlyphs.fill_rich(_hint, tr(text_key))
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.25)


func hide_hint(source: Node) -> void:
	if source != _hint_owner:
		return
	_hint_owner = null
	_hint_key = ""
	if _hint_tween:
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.3)


func _input(event: InputEvent) -> void:
	var was := InputGlyphs.using_gamepad
	InputGlyphs.note_event(event)
	if was != InputGlyphs.using_gamepad and _hint_key != "":
		InputGlyphs.fill_rich(_hint, tr(_hint_key))
