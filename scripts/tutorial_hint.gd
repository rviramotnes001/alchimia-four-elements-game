@tool
class_name TutorialHint
extends Area2D
## Zona de aviso del tutorial: mientras el jugador está dentro, muestra un texto arriba de la pantalla.
## `text_key` es una clave de texts.csv; puede llevar tokens {accion} (ej. {jump}) que se cambian por
## la tecla/botón real. Colócala en una sala (nodo Area2D con este script); el origen es el centro.

@export var text_key: String = ""
@export var size: Vector2 = Vector2(96, 96):
	set(value):
		size = value
		queue_redraw()


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)
	if _is_puzzle_hint():
		_make_spot.call_deferred()


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(-size * 0.5, size), Color(1.0, 0.8, 0.2, 0.2))
		draw_rect(Rect2(-size * 0.5, size), Color(1.0, 0.8, 0.2, 0.8), false, 1.0)


## Pistas de puzzle (HINT_*): ya no salen sueltas arriba de la pantalla. Las dice Erek en su globo, una vez
## por visita a la sala, para que se sientan parte del mundo. Los avisos de controles (TUT_*) siguen arriba.
var _said := false


func _is_story_hint() -> bool:
	return text_key.begins_with("HINT_")


## Frases de ambiente: Erek las dice solo al pasar. Las demás HINT_* son pistas de puzzle: se leen con E.
const AMBIENT_HINTS: Array[String] = ["HINT_E1", "HINT_E4"]


func _is_puzzle_hint() -> bool:
	return _is_story_hint() and not text_key in AMBIENT_HINTS


## Pista de puzzle: un punto que se examina con E (aviso de la tecla, Erek se agacha a mirar y dice la pista).
## Se pega a la pieza del puzzle más cercana (cerradura, mural, cofre...) si hay una a mano; si no, al suelo
## bajo el centro de la zona. Se puede volver a leer cuantas veces se quiera.
func _make_spot() -> void:
	var room := get_parent()
	while room != null and not (room is Room):
		room = room.get_parent()
	var at := global_position
	if room != null:
		var puzzle := room.get_node_or_null("Puzzle")
		var best := INF
		if puzzle != null:
			for c in puzzle.get_children():
				var n2 := c as Node2D
				if n2 == null or not n2.visible or n2.is_in_group(Usable.GROUP) or n2 is Gate:
					continue
				var d := n2.global_position - global_position
				if absf(d.x) <= 96.0 and absf(d.y) <= 80.0 and d.length() < best:
					best = d.length()
					at = n2.global_position + Vector2(0, -8)
	var q := PhysicsRayQueryParameters2D.create(at, at + Vector2(0, 320), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		at = hit.position
	var spot := HintSpot.new()
	spot.name = "HintSpot"
	spot.text_key = text_key
	spot.top_level = true
	add_child(spot)
	spot.global_position = at.round()


class HintSpot extends Node2D:
	var text_key := ""

	func _ready() -> void:
		Usable.register(self, Vector2(0, -36))

	func use(player: Node) -> void:
		if player is Player:
			(player as Player).say(tr(text_key))


func _on_enter(body: Node) -> void:
	if body is Player:
		if _is_puzzle_hint():
			return  # se lee con E en su punto (HintSpot)
		if _is_story_hint():
			if not _said:
				_said = true
				(body as Player).say(tr(text_key))
			return
		var world := get_tree().get_first_node_in_group("world") as World
		if world:
			world.show_hint(self, text_key)


func _on_exit(body: Node) -> void:
	if body is Player and not _is_story_hint():
		var world := get_tree().get_first_node_in_group("world") as World
		if world:
			world.hide_hint(self)
