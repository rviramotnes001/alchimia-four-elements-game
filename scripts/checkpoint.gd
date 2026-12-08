class_name Checkpoint
extends Node2D
## Punto de descanso (farol). Con E cerca: cura, activa el checkpoint y guarda la partida.
## Al morir, el jugador reaparece en el último checkpoint activado.
## Colócalo con los pies en el suelo (el origen es la base). `checkpoint_id` debe ser único por sala.
## Es una reliquia: apagada se ve gris, al activarla se enciende con un brillo del color del elemento.
## Por defecto la reliquia azul (Agua); se puede cambiar `relic_texture` y `glow_color`.

@export var checkpoint_id: StringName = &"main"
@export var relic_texture: Texture2D = preload("res://art/Decorations/Blue Reliquia.png")
## Color del brillo y de las chispas cuando está activa (azul = Agua).
@export var glow_color: Color = Color(0.35, 0.85, 1.0)

var active := false

var _player: Player = null
var _prompt: Label
var _t := 0.0


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	add_to_group("checkpoints")
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, 64)
	shape.shape = rect
	shape.position = Vector2(0, -32)
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)
	_prompt = Label.new()
	_prompt.text = tr("CHECKPOINT_REST")
	_prompt.add_theme_font_size_override("font_size", 8)
	_prompt.position = Vector2(-40, -78)
	_prompt.size = Vector2(80, 10)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false
	add_child(_prompt)
	var world := get_tree().get_first_node_in_group("world") as World
	if world:
		active = world.is_active_checkpoint(checkpoint_id)


func _process(delta: float) -> void:
	_prompt.visible = _player != null
	if active:
		_t += delta
		queue_redraw()


## Lo llama el jugador al pulsar E dentro del área.
func interact(_player_node: Player) -> void:
	var world := get_tree().get_first_node_in_group("world") as World
	if world:
		world.activate_checkpoint(self)
		AudioManager.play_sfx(&"checkpoint", 4.0)


func set_active(value: bool) -> void:
	active = value
	queue_redraw()


func _draw() -> void:
	var size := relic_texture.get_size()
	var origin := Vector2(-size.x / 2.0, -size.y)
	if not active:
		# Apagada: gris y sin brillo.
		draw_texture(relic_texture, origin, Color(0.45, 0.48, 0.52))
		return
	var pulse := 0.5 + 0.5 * sin(_t * 2.4)
	var heart := Vector2(0, -size.y + 14.0)  # centro del cristal
	draw_circle(heart, 16.0 + pulse * 3.0, Color(glow_color, 0.10 + 0.06 * pulse))
	draw_circle(heart, 10.0 + pulse * 2.0, Color(glow_color, 0.14 + 0.06 * pulse))
	draw_texture(relic_texture, origin, Color(1.1, 1.1, 1.1))
	# Chispas que suben (3 en ciclo, posiciones enteras para mantener el pixel limpio).
	for k in 3:
		var phase := fposmod(_t * 0.5 + k / 3.0, 1.0)
		var sx := roundf(sin(k * 2.1 + _t * 0.6) * 10.0)
		var sy := roundf(heart.y - phase * 26.0)
		draw_rect(Rect2(sx, sy, 1, 1), Color(glow_color.lightened(0.5), 1.0 - phase))


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player = body
		body.interactable = self


func _on_body_exited(body: Node) -> void:
	if body is Player:
		if body.interactable == self:
			body.interactable = null
		_player = null
