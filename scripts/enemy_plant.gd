@tool
class_name EnemyPlant
extends Enemy
## Planta carnívora: fija en el suelo (no persigue). Se mece con la boca cerrada; si Erek se acerca, abre la boca
## (aviso de ~0.3 s), muerde estirando el tallo hacia él y se repliega. Después descansa: ese es el momento de atacarla.
## NO se puede pisar: tocarla hace daño. Hoja: art/Enemies/Forest/CarnivorousPlant/plant_sheet.png (celdas 64x64: idle 6, attack 7, hurt 3, die 8).

const SHEET := preload("res://art/Enemies/Forest/CarnivorousPlant/plant_sheet.png")
## Mordida de cuello largo (Pixellab, 8 cuadros de 160x64 con 2 px de margen = celdas 164x68). La base va en el mismo
## punto que en la hoja normal, así que sirve el mismo anclaje.
const ATTACK_SHEET := preload("res://art/Enemies/Forest/CarnivorousPlant/plant_attack_longneck_sheet.png")
const ATTACK_CELL := Vector2i(164, 68)
const CELL := Vector2i(68, 68)  # 64 + 2 px de margen por lado (evita sangrado del contorno entre celdas)
const SPRITE_SCALE := 0.75

enum State { IDLE, WINDUP, BITE, REST }

@export var trigger_range: float = 72.0
@export var attack_damage: int = 1
@export var rest_time: float = 1.3
## Aviso antes de morder: se encoge, tiembla y parpadea en rojo (como el lobo) con un crujido.
@export var windup_time: float = 0.45
## Índices de "attack" con daño (4-5: cuello estirado y mordida al regresar).
@export var hit_frames := Vector2i(4, 5)

var state: State = State.IDLE
var _timer := 0.0


func _setup() -> void:
	max_health = 4
	body_size = Vector2(16, 40)
	contact_damage = 1
	stompable = false  # no se pisa: tocarla hace daño, hay que vencerla con la espada
	drop_chance = 0.7
	drop_weight_coin = 3.0
	drop_weight_food = 3.0
	drop_weight_essence = 4.0
	sprite_faces = 1  # el dibujo mira a la derecha
	facing = -1
	knockback = Vector2.ZERO  # arraigada: los golpes no la mueven


func _build_body() -> void:
	super._build_body()
	build_melee(68.0, 26.0)  # el cuello llega ~68 px


func _make_frames() -> SpriteFrames:
	var sf := Enemy.new_frames()
	Enemy.add_sheet_anim(sf, "idle", SHEET, CELL, _row(0, 6), 7.0, true)
	# Versión intermedia: sin los dos cuadros de estiramiento máximo (4 y 5) y con la boca abierta un cuadro más
	# de aviso. El cuello llega ~68 px (dos cuerpos de Erek) en vez de ~100.
	var cells: Array = []
	for i in [0, 1, 2, 2, 3, 6, 7]:
		cells.append(Vector2i(i, 0))
	Enemy.add_sheet_anim(sf, "attack", ATTACK_SHEET, ATTACK_CELL, cells, 9.0, false)
	Enemy.add_sheet_anim(sf, "hurt", SHEET, CELL, _row(2, 3), 12.0, false)
	Enemy.add_sheet_anim(sf, "die", SHEET, CELL, _row(3, 8), 10.0, false)
	return sf


func _row(r: int, n: int) -> Array:
	var a: Array = []
	for i in n:
		a.append(Vector2i(i, r))
	return a


func _sprite_anchor() -> Vector2:
	return Vector2(24, 65)  # base del tallo (celda 68x68 con margen de 2 px, escala 0.75)


func _ground_sink() -> float:
	return GROUND_SINK


func _sprite_scale() -> float:
	return SPRITE_SCALE


func _think(delta: float) -> void:
	velocity.x = 0.0
	touch_hurts = true  # tocarla siempre hace daño (no se puede pisar)
	match state:
		State.IDLE:
			if player:
				face_player()  # siempre mira a Erek
				if absf(dx_to_player()) < trigger_range and absf(dy_to_player()) < 46.0:
					state = State.WINDUP
					_timer = windup_time
					_sprite.play("attack")
					_sprite.pause()
					_sprite.frame = 1  # se echa para atrás: la pose de "voy a morder"
					warn_sound(&"mandrake_dig", -2.0)  # crujido de hojas
		State.WINDUP:
			_timer -= delta
			var k := 1.0 - _timer / windup_time
			# Parpadeo rojo cada vez más rápido y un temblor de 1 px: se lee de lejos, también en salas oscuras.
			var pulse := 0.55 + 0.45 * sin(_time * (18.0 + 26.0 * k))
			visual.modulate = Color.WHITE.lerp(Color(1.9, 0.5, 0.45), clampf(0.35 + 0.65 * pulse, 0.0, 1.0))
			visual.position.x = (1.0 if int(_time * 40.0) % 2 == 0 else -1.0) * (1.0 if k > 0.3 else 0.0)
			if _timer <= 0.0:
				visual.modulate = Color.WHITE
				visual.position.x = 0.0
				state = State.BITE
				_sprite.play("attack")
				_sprite.frame = 2
		State.BITE:
			var f := _sprite.frame
			melee_tick(f >= hit_frames.x and f <= hit_frames.y, attack_damage)
			if not _sprite.is_playing():
				melee_off()
				state = State.REST
				_timer = rest_time
		State.REST:
			_timer -= delta
			if _timer <= 0.0:
				state = State.IDLE


func _pick_anim() -> String:
	if state == State.BITE or state == State.WINDUP:
		return _sprite.animation  # el mordisco controla su propia animación
	return "idle"


func _on_hurt() -> void:
	melee_off()
	visual.position.x = 0.0
	if state == State.WINDUP:
		state = State.REST  # golpearla mientras avisa la interrumpe
		_timer = rest_time * 0.6
		_sprite.play("idle")
	if state == State.BITE:
		state = State.REST
		_timer = rest_time * 0.6
