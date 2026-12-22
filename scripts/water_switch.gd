class_name WaterSwitch
extends Node2D
## Interruptor / palanca. Con needs_water = true solo responde a armas con elemento Agua; con false (palanca)
## basta un golpe normal de espada o flecha. Abre/cierra cosas con set_open(bool): compuertas, etc.
##
## Variantes (todas se configuran en el Inspector o en el spec de la sala):
##  - one_shot: una vez activada ya no se apaga.
##  - targets: se abren cuando la palanca está activa.
##  - inverse_targets: al revés, se CIERRAN cuando está activa (empiezan abiertos, p. ej. Gate con is_open = true).
##  - auto_reset_time > 0: se apaga sola pasado ese tiempo (palanca con cuenta atrás).
## Si la palanca no es one_shot alterna en cada golpe.

signal toggled(active: bool)

@export var active: bool = false
## Si es true, una vez activado ya no se apaga.
@export var one_shot: bool = false
## false = palanca: basta un golpe normal (capítulo 1, antes de tener el Agua).
@export var needs_water: bool = true
## Cosas con set_open(bool): se abren al activarla.
@export var targets: Array[NodePath] = []
## Cosas con set_open(bool): se cierran al activarla (y se abren al apagarla).
@export var inverse_targets: Array[NodePath] = []
## Segundos hasta apagarse sola (0 = no se apaga).
@export var auto_reset_time: float = 0.0
## Palanca "diana": solo responde a FLECHAS (la espada rebota). Se marca con una diana encima.
@export var arrow_only: bool = false

@onready var lamp: Polygon2D = $Lamp
var _timer: SceneTreeTimer
var _art: Sprite2D
const ART_DIR := "res://art/Puzzle/"


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	if auto_reset_time > 0.0:
		_no_announce.call_deferred()
	_build_art()
	# Las palancas normales recuerdan su estado entre visitas (las de cuenta atrás no).
	var world := get_tree().get_first_node_in_group("world")
	var key := _state_key()
	if auto_reset_time <= 0.0 and world != null and key != "" and world.flags.has(key):
		active = bool(world.flags[key])
	_apply(false)
	# Palanca normal: se usa con E (la espada y las flechas ya no la mueven). Diana y palanca de Agua: igual que antes.
	if arrow_only:
		_grow_hurtbox()
	if not needs_water and not arrow_only:
		Usable.register(self, Vector2(0, -48))


## La diana pintada queda por encima de la palanca: la zona de golpe la cubre, para que apuntarle al centro cuente.
func _grow_hurtbox() -> void:
	var cs := get_node_or_null("Hurtbox/CollisionShape2D") as CollisionShape2D
	if cs == null:
		return
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 52)
	cs.shape = rect
	cs.position = Vector2(0, -26)


func use(player: Node) -> void:
	on_plain_hit(player)


## Una palanca de un solo uso ya activada no se puede volver a usar: no se muestra la tecla.
func can_use(_player: Node) -> bool:
	return not (one_shot and active)


func on_element_hit(element: int, source: Node) -> void:
	# Palanca normal (Capítulo 1): el elemento que lleve Erek no importa, cuenta como un golpe normal. Antes
	# una diana solo respondía a flechas sin elemento o de Agua: con otro elemento equipado no se abría.
	if not needs_water:
		on_plain_hit(source)
		return
	if element != Elements.Type.WATER:
		return
	_toggle()


## Golpe normal (sin elemento). Solo cuenta si esto es una palanca.
func on_plain_hit(source: Node) -> void:
	if needs_water:
		return
	if arrow_only and not (source is Arrow):
		_reject()
		return
	_toggle()


## Golpe de espada a una palanca diana: rebota (tiembla un poco y suena metálico).
func _reject() -> void:
	AudioManager.play_sfx_or(&"puzzle_wrong", -14.0, &"sword_hit", -10.0, 0.05)
	var tw := create_tween()
	for i in 4:
		tw.tween_property(self, "position:x", position.x + (1.0 if i % 2 == 0 else -1.0), 0.03)
	tw.tween_property(self, "position:x", position.x, 0.03)


func _draw() -> void:
	if not arrow_only:
		return
	# Diana: dos anillos rojo/blanco sobre la palanca, el mismo símbolo en todo el juego.
	var c := Vector2(0, -44)
	draw_circle(c, 5.0, Color(0.85, 0.22, 0.2))
	draw_circle(c, 3.4, Color(0.95, 0.92, 0.85))
	draw_circle(c, 1.8, Color(0.85, 0.22, 0.2))


func _toggle() -> void:
	if active and one_shot:
		return
	active = not active
	AudioManager.play_sfx(&"lever_pull", -4.0)
	_apply(true)
	if auto_reset_time <= 0.0:
		var world := get_tree().get_first_node_in_group("world")
		var key := _state_key()
		if world != null and key != "":
			world.flags[key] = active
	toggled.emit(active)
	if active and auto_reset_time > 0.0:
		_timer = get_tree().create_timer(auto_reset_time)
		var t := _timer
		if auto_reset_time > WARN_TIME:
			get_tree().create_timer(auto_reset_time - WARN_TIME).timeout.connect(func():
				if _timer == t and active:
					_warn_targets())
		t.timeout.connect(func():
			if _timer == t and active:
				active = false
				_apply(true, false)
				toggled.emit(active))


## Segundos antes del cierre en los que las compuertas avisan temblando.
const WARN_TIME := 1.4


func _warn_targets() -> void:
	for path in targets:
		var target := get_node_or_null(path)
		if target and target.has_method("warn_close"):
			target.warn_close(WARN_TIME)


func _state_key() -> String:
	var n := get_parent()
	while n != null and not (n is Room):
		n = n.get_parent()
	if n == null or (n as Room).room_id == &"":
		return ""
	return "lever:%s:%s" % [(n as Room).room_id, name]


## Arte de la palanca (art/Puzzle/lever_*.png). Si faltan los archivos se queda el dibujo provisional.
func _build_art() -> void:
	if not ResourceLoader.exists(ART_DIR + "lever_off.png"):
		return
	for n in ["Base", "Stem", "Lamp"]:
		var old := get_node_or_null(n)
		if old:
			old.visible = false
	_art = Sprite2D.new()
	_art.centered = false
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_art)
	_set_art("on" if active else "off")


func _set_art(state: String) -> void:
	if _art == null:
		return
	var tex := load(ART_DIR + "lever_%s.png" % state) as Texture2D
	_art.texture = tex
	_art.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())


func _apply(notify: bool, persist: bool = true) -> void:
	lamp.color = Color("3ed6c8") if active else Color("3a3a48")
	if _art != null:
		if notify:
			_set_art("mid")
			get_tree().create_timer(0.08).timeout.connect(func():
				if is_instance_valid(self):
					_set_art("on" if active else "off"))
		else:
			_set_art("on" if active else "off")
	if not notify:
		return
	for path in targets:
		var target := get_node_or_null(path)
		if target and target.has_method("set_open"):
			_set_target(target, active, persist)
	for path in inverse_targets:
		var target := get_node_or_null(path)
		if target and target.has_method("set_open"):
			_set_target(target, not active, persist)


## Gate acepta `persist`; otros objetos con set_open solo reciben el valor.
func _set_target(target: Node, value: bool, persist: bool) -> void:
	if target is Gate:
		(target as Gate).set_open(value, persist)
	else:
		target.set_open(value)


## Las puertas que abre algo con tiempo no mueven la cámara para mostrarse (gastaría el tiempo del jugador).
func _no_announce() -> void:
	for path in targets:
		var t := get_node_or_null(path)
		if t is Gate:
			(t as Gate).announce_open = false
