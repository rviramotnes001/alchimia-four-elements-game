class_name CaveGate
extends Node2D
## Puerta de las Cuevas (arena del Gólem), al inicio de la sala. Tres estados, siempre con E:
##   1. Sellada y sin el Agua: Erek la examina (tiene la forma de un elemento).
##   2. Con el Agua (golem_defeated): el elemento sale de Erek, sube y viaja al hueco de la losa; se enciende y la losa se hunde.
##   3. Abierta (flag cave_gate_open): E entra a las Cuevas.

const SINK := 112.0
const ICON := preload("res://art/Elements/water_element.png")
## Centro del hueco con forma de elemento dentro de cave_seal.png (el icono de 32x32 va en (28, 41)).
const SOCKET_CENTER := Vector2(28.0 + 16.0, 41.0 + 16.0)

@onready var _seal: Node2D = $Seal
@onready var _exit: Area2D = $Exit
var _open := false
var _opening := false
var _player: Player = null


func _ready() -> void:
	add_to_group("cave_gate")
	set_meta(&"use_prompt_offset", _exit.position + Vector2(0, -66))
	_exit.body_entered.connect(func(b): if b is Player: _player = b; b.interactable = self)
	_exit.body_exited.connect(_on_exit)
	var w := get_tree().get_first_node_in_group("world")
	if w != null and bool(w.get_flag("cave_gate_open", false)):
		_seal.position.y += SINK
		_open = true


func _on_exit(b: Node) -> void:
	if b is Player:
		if b.interactable == self:
			b.interactable = null
		_player = null
		Usable.show_prompt(self, false)


func _process(_delta: float) -> void:
	if _player != null:
		Usable.show_prompt(self, not _opening)


func interact(p: Node) -> void:
	if _opening:
		return
	var w := get_tree().get_first_node_in_group("world")
	var pl := p as Player
	if w == null or pl == null:
		return
	if _open:
		w.change_room.call_deferred(&"t1", &"default")
	elif bool(w.get_flag("golem_defeated", false)):
		_activate(pl, w)
	else:
		pl.facing = 1 if _exit.global_position.x >= pl.global_position.x else -1
		pl.say(tr("ERK_DOOR_LOOK"), 4.2)


func _make_motes() -> CPUParticles2D:
	var motes := CPUParticles2D.new()
	motes.amount = 28
	motes.lifetime = 0.7
	motes.direction = Vector2.UP
	motes.spread = 180.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 6.0
	motes.initial_velocity_max = 22.0
	motes.scale_amount_min = 1.0
	motes.scale_amount_max = 1.6
	motes.color = Color(0.5, 1.0, 1.0, 0.9)
	motes.material = TreeArt.additive()
	return motes


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


## Ceremonia: el Agua sube desde Erek, vuela al hueco de la losa, la enciende y la losa se hunde.
func _activate(pl: Player, w: Node) -> void:
	_opening = true
	Usable.show_prompt(self, false)
	w.begin_talk()
	var door_x := _exit.global_position.x
	await pl.walk_to(door_x - 30.0)
	pl.facing = 1
	await _wait(0.25)
	pl.pose = &"item_get"
	pl.say(tr("ERK_DOOR_USE"), 2.2)
	await _wait(0.5)
	# El elemento nace en el pecho de Erek, brilla y sube.
	var fx := Node2D.new()
	fx.z_index = 10
	get_parent().add_child(fx)
	fx.global_position = pl.global_position + Vector2(0, -26)
	var glow := Sprite2D.new()
	glow.texture = TreeArt.soft_glow_texture(64)
	glow.material = TreeArt.additive()
	glow.modulate = Color(0.55, 1.5, 1.5)
	fx.add_child(glow)
	var icon := Sprite2D.new()
	icon.texture = ICON
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.add_child(icon)
	var motes := _make_motes()
	fx.add_child(motes)
	icon.scale = Vector2.ZERO
	glow.scale = Vector2.ZERO
	AudioManager.play_sfx(&"ui_select", -8.0)
	var up := create_tween().set_parallel(true)
	up.tween_property(icon, "scale", Vector2.ONE * 1.4, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(glow, "scale", Vector2.ONE * 1.8, 0.7)
	up.tween_property(fx, "global_position:y", pl.global_position.y - 82.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await up.finished
	var pulse := create_tween().set_loops(2)
	pulse.tween_property(glow, "scale", Vector2.ONE * 2.3, 0.3).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(glow, "scale", Vector2.ONE * 1.6, 0.3).set_trans(Tween.TRANS_SINE)
	await _wait(1.2)
	pl.pose = &""
	# Viaja al hueco con la misma forma.
	var target := _seal.global_position + SOCKET_CENTER
	var fly := create_tween().set_parallel(true)
	fly.tween_property(fx, "global_position", target, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fly.tween_property(icon, "scale", Vector2.ONE, 1.0)
	fly.tween_property(glow, "scale", Vector2.ONE * 1.1, 1.0)
	await fly.finished
	# Encaja y se enciende.
	motes.emitting = false
	fx.remove_child(icon)
	fx.remove_child(glow)
	_seal.add_child(icon)
	_seal.add_child(glow)
	icon.position = SOCKET_CENTER
	glow.position = SOCKET_CENTER
	fx.queue_free()
	AudioManager.play_sfx(&"golem_shockwave", -6.0)
	var cam := get_viewport().get_camera_2d()
	if is_instance_valid(cam) and cam.has_method("shake"):
		cam.shake(3.0, 0.5)
	var ring := Sprite2D.new()
	ring.texture = TreeArt.soft_glow_texture(64)
	ring.material = TreeArt.additive()
	ring.modulate = Color(0.6, 1.6, 1.6, 1.0)
	ring.position = SOCKET_CENTER
	ring.scale = Vector2.ONE * 0.6
	_seal.add_child(ring)
	var boom := create_tween().set_parallel(true)
	boom.tween_property(ring, "scale", Vector2.ONE * 6.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	boom.tween_property(ring, "modulate:a", 0.0, 0.8)
	boom.tween_property(_seal, "self_modulate", Color(1.0, 1.0, 1.0, 1.0), 1.2).from(Color(1.7, 2.0, 2.0, 1.0))
	boom.tween_property(glow, "scale", Vector2.ONE * 1.4, 0.8).from(Vector2.ONE * 3.0)
	await boom.finished
	ring.queue_free()
	await _wait(0.5)
	# La puerta despierta y el elemento regresa a Erek (después lo devolverá a su lugar en el castillo).
	_slide()  # corre en paralelo: la losa baja mientras el elemento vuelve
	await _wait(0.7)
	var back := Node2D.new()
	back.z_index = 10
	get_parent().add_child(back)
	back.global_position = icon.global_position
	icon.reparent(back, true)
	icon.position = Vector2.ZERO
	glow.create_tween().tween_property(glow, "modulate:a", 0.0, 0.6)
	var motes2 := _make_motes()
	back.add_child(motes2)
	var home := pl.global_position + Vector2(0, -26)
	var ret := create_tween()
	ret.tween_property(back, "global_position", home + Vector2(0, -34), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ret.tween_property(back, "global_position", home, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await ret.finished
	AudioManager.play_sfx(&"ui_select", -6.0)
	var pop := Sprite2D.new()
	pop.texture = TreeArt.soft_glow_texture(64)
	pop.material = TreeArt.additive()
	pop.modulate = Color(0.6, 1.6, 1.6, 1.0)
	back.add_child(pop)
	icon.visible = false
	motes2.emitting = false
	var absorb := create_tween().set_parallel(true)
	absorb.tween_property(pop, "scale", Vector2.ONE * 3.0, 0.4).from(Vector2.ONE * 0.5)
	absorb.tween_property(pop, "modulate:a", 0.0, 0.4)
	await absorb.finished
	back.queue_free()
	glow.queue_free()
	while not _open:
		await get_tree().process_frame
	_opening = false
	await w.end_talk()


## Temblor y la losa baja; deja la entrada abierta.
func _slide() -> void:
	var cam := get_viewport().get_camera_2d()
	var tw := create_tween()
	tw.tween_property(_seal, "position:y", _seal.position.y + SINK, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	AudioManager.play_sfx(&"golem_shockwave", -4.0)
	for i in 8:
		if is_instance_valid(cam) and cam.has_method("shake"):
			cam.shake(2.0, 0.3)
		await get_tree().create_timer(0.28).timeout
	if tw.is_running():
		await tw.finished
	_open = true
	var w := get_tree().get_first_node_in_group("world")
	if w != null:
		w.set_flag("cave_gate_open", true)
		w.save_game()
