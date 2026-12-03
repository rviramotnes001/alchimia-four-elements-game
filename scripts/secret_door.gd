class_name SecretDoor
extends Area2D
## Entrada (o salida) de una sala secreta. Se usa pulsando E de pie junto a ella (no se activa al rozarla).
## style: "trunk" (hueco en un tronco), "falls" (cueva tras la cascada), "cave" (arco de piedra de la salida) o
## "log" (boca de un tronco caído, tapada por maleza hasta que crece la enredadera de `opens_with`).
## requires: "none" (nada), "breathing" (Respiración acuática, se gana al vencer al Gólem).
## Los dibujos son provisionales (código): luego se cambian por arte.

@export var target_room: StringName = &""
@export var target_spawn: StringName = &"default"
@export_enum("trunk", "falls", "cave", "log") var style: String = "trunk"
@export_enum("none", "breathing") var requires: String = "none"
@export var door_size := Vector2(20, 30)
## Punto de riego que debe haber crecido para que la entrada se abra (vacío = siempre abierta).
@export var opens_with: NodePath = NodePath("")
@export var prompt_text := "Entrar"

var _player: Player = null
var _bubble: PromptBubble
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	z_index = -2
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = door_size + Vector2(10, 4)
	cs.shape = rs
	cs.position = Vector2(0, -door_size.y * 0.5)
	add_child(cs)
	body_entered.connect(func(b: Node2D) -> void:
		if b is Player:
			_player = b
			b.interactable = self)
	body_exited.connect(func(b: Node2D) -> void:
		if b is Player:
			if b.interactable == self:
				b.interactable = null
			_player = null)
	if not Engine.is_editor_hint():
		_bubble = PromptBubble.attach(self, Vector2(0, -door_size.y - 22.0))


func _stands(p: Player) -> bool:
	return p != null and (p.is_on_floor() or p.is_swimming())


func _is_open() -> bool:
	if opens_with.is_empty():
		return true
	var n := get_node_or_null(opens_with)
	return n != null and bool(n.get("is_grown"))


func _unlocked(p: Player) -> bool:
	if requires == "breathing":
		return p != null and p.elemental != null and p.elemental.water_breathing
	return true


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if _bubble == null:
		return
	var near := _player != null and _stands(_player) and _is_open()
	if near and not _unlocked(_player):
		_bubble.show_bubble(true, "?", "Respiración acuática")
	else:
		_bubble.show_bubble(near, "!", prompt_text)


## Lo llama el jugador al pulsar E dentro del área.
func interact(player: Player) -> void:
	if not _is_open():
		return
	if not _stands(player):
		return  # saltando junto a la puerta no cuenta: hay que estar apoyado
	if not _unlocked(player):
		var w := TreeArt.world_of(self)
		if w != null and w.has_method("show_toast"):
			w.show_toast("Algo se oculta aquí... aún no puedes respirar bajo el agua.")
		return
	var world := get_tree().get_first_node_in_group("world")
	if world and world.has_method("change_room"):
		world.change_room.call_deferred(target_room, target_spawn)


# ------------------------------------------------------------------ Dibujo provisional

func _draw() -> void:
	var w := door_size.x
	var h := door_size.y
	match style:
		"trunk":
			_draw_trunk(w, h)
		"falls":
			_draw_falls(w, h)
		"log":
			_draw_log(w, h)
		_:
			_draw_cave(w, h)


func _arch(w: float, h: float, col: Color, grow := 0.0) -> void:
	# Arco pixelado: rectángulo con la parte de arriba redondeada.
	var half := w * 0.5 + grow
	var top := -h - grow
	var r := half
	for y in range(int(top), 1):
		var dy := float(y) - top
		var inset := 0.0
		if dy < r:
			inset = r - sqrt(maxf(r * r - (r - dy) * (r - dy), 0.0))
		draw_rect(Rect2(-half + roundf(inset), y, roundf((half - roundf(inset)) * 2.0), 1), col)


func _draw_trunk(w: float, h: float) -> void:
	# Tronco grueso detrás: de la base (suelo 44 px más abajo) hasta un poco por encima del hueco.
	var bark := Color(0.36, 0.25, 0.16)
	var bark_dark := Color(0.24, 0.16, 0.11)
	var bark_light := Color(0.47, 0.34, 0.22)
	var bottom := 46.0
	var top := -h - 30.0
	var tw := w + 22.0
	draw_rect(Rect2(-tw * 0.5, top, tw, bottom - top), bark)
	draw_rect(Rect2(-tw * 0.5, top, 3, bottom - top), bark_light)
	draw_rect(Rect2(tw * 0.5 - 4, top, 4, bottom - top), bark_dark)
	for i in 5:
		var vx := -tw * 0.5 + 6.0 + float(i) * (tw - 12.0) / 4.0
		draw_rect(Rect2(roundf(vx), top + 3.0 + float((i * 7) % 11), 1, 20.0 + float((i * 5) % 13)), bark_dark)
	# Raíces que se abren al pie.
	draw_rect(Rect2(-tw * 0.5 - 4, bottom - 6, 4, 6), bark_dark)
	draw_rect(Rect2(tw * 0.5, bottom - 6, 4, 6), bark_dark)
	# Copa de hojas arriba para que no parezca un poste.
	var leaf := Color(0.28, 0.55, 0.26)
	var leaf_dark := Color(0.2, 0.42, 0.2)
	draw_rect(Rect2(-tw * 0.5 - 8, top - 6, tw + 16, 8), leaf_dark)
	draw_rect(Rect2(-tw * 0.5 - 4, top - 10, tw + 8, 6), leaf)
	# El hueco (marco claro, interior oscuro y un destello suave).
	_arch(w, h, bark_dark, 2.0)
	_arch(w, h, Color(0.04, 0.03, 0.05))
	var glow := 0.18 + 0.1 * sin(_t * 2.0)
	draw_rect(Rect2(-w * 0.5 + 2.0, -5.0, w - 4.0, 5.0), Color(1.0, 0.9, 0.55, glow))


func _draw_falls(w: float, h: float) -> void:
	# Hueco en la pared de roca, medio escondido por el agua; un brillo azul lo delata.
	var rock := Color(0.2, 0.22, 0.3)
	_arch(w, h, rock, 3.0)
	_arch(w, h, Color(0.03, 0.05, 0.1))
	var glow := 0.22 + 0.12 * sin(_t * 1.7)
	draw_rect(Rect2(-w * 0.5 + 2.0, -h * 0.5, w - 4.0, h * 0.5), Color(0.3, 0.9, 0.95, glow))
	for i in 3:
		var yy := -h + 5.0 + float(i) * 8.0 + 2.0 * sin(_t * 2.0 + float(i))
		draw_rect(Rect2(-w * 0.5 + 3.0, roundf(yy), w - 6.0, 1), Color(0.6, 0.95, 1.0, 0.25))


func _draw_cave(w: float, h: float) -> void:
	var rock := Color(0.3, 0.27, 0.3)
	_arch(w, h, rock, 3.0)
	_arch(w, h, Color(0.06, 0.05, 0.08))
	var glow := 0.16 + 0.08 * sin(_t * 2.2)
	draw_rect(Rect2(-w * 0.5 + 2.0, -6.0, w - 4.0, 6.0), Color(1.0, 0.85, 0.5, glow))


func _draw_log(w: float, h: float) -> void:
	# Boca del tronco caído (mira a la derecha): óvalo oscuro. Cerrada = maleza; abierta = hueco con un destello.
	var cx := 0.0
	var cy := -h * 0.5
	var rx := w * 0.35
	var ry := h * 0.5
	if _is_open():
		for y in range(int(-ry), int(ry) + 1):
			var ww := roundf(rx * sqrt(maxf(1.0 - pow(float(y) / ry, 2.0), 0.0)))
			draw_rect(Rect2(cx - ww - 1.0, cy + y, ww * 2.0 + 2.0, 1), Color(0.24, 0.16, 0.11))
			if ww > 1.0:
				draw_rect(Rect2(cx - ww, cy + y, ww * 2.0, 1), Color(0.04, 0.03, 0.05))
		var glow := 0.2 + 0.1 * sin(_t * 2.0)
		draw_rect(Rect2(cx - rx + 2.0, cy + 2.0, rx * 2.0 - 4.0, ry - 2.0), Color(1.0, 0.9, 0.55, glow))
	else:
		var leaf := Color(0.26, 0.52, 0.24)
		var leaf_dark := Color(0.18, 0.38, 0.18)
		for i in 9:
			var lx := cx - rx + float((i * 5) % 11) - 2.0
			var ly := cy - ry + float(i) * 3.2
			draw_rect(Rect2(lx, ly, 6, 3), leaf if i % 2 == 0 else leaf_dark)
		for i in 4:
			draw_rect(Rect2(cx - rx + 2.0 + float(i) * 4.0, cy - ry, 1, ry * 2.0), leaf_dark)
