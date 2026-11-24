class_name SparkAltar
extends Node2D
## Altar de la Chispa: al tocarlo con E, Erek recibe la chispa del Agua: su arma equipada (espada o flecha)
## podrá atacar con agua cuando el elemento esté activado. El elemento completo llega al vencer al Gólem.
## Arte provisional: piedra elemental vacía + orbe de agua flotando. Origen = base del altar.
## Se recuerda con la bandera "spark_altar" del World (se guarda en la partida).

const FLAG := "spark_altar"
const ROCK := preload("res://art/Decorations/Big Element Rock Not Filled.png")
const ORB := preload("res://art/Elements/water_element.png")
const GLOW_COLOR := Color(0.35, 0.85, 1.0)

var taken := false

var _player: Player = null
var _prompt: Label
var _orb: Sprite2D
var _glow: Sprite2D
var _t := 0.0


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	var rock := Sprite2D.new()
	rock.texture = ROCK
	rock.centered = false
	rock.offset = Vector2(-ROCK.get_width() / 2.0, -ROCK.get_height())
	rock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(rock)

	_orb = Sprite2D.new()
	_orb.texture = ORB
	_orb.position = Vector2(0, -ROCK.get_height() - 14)
	_orb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_orb)
	_glow = Sprite2D.new()
	_glow.texture = ORB
	_glow.position = _orb.position
	_glow.scale = Vector2(1.8, 1.8)
	_glow.modulate = Color(GLOW_COLOR.r, GLOW_COLOR.g, GLOW_COLOR.b, 0.5)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	add_child(_glow)

	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(56, 72)
	shape.shape = rect
	shape.position = Vector2(0, -36)
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

	_prompt = Label.new()
	_prompt.add_theme_font_size_override("font_size", 8)
	_prompt.position = Vector2(-50, -ROCK.get_height() - 44)
	_prompt.size = Vector2(100, 10)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.visible = false
	add_child(_prompt)

	var world := get_tree().get_first_node_in_group("world") as World
	taken = world != null and bool(world.get_flag(FLAG, false))
	_orb.visible = not taken
	_glow.visible = not taken


func _process(delta: float) -> void:
	_t += delta
	if not taken:
		var bob := sin(_t * 2.2) * 2.5
		_orb.position.y = -ROCK.get_height() - 14 + bob
		_glow.position.y = _orb.position.y
		_glow.modulate.a = 0.4 + 0.2 * sin(_t * 3.0)
	_prompt.visible = _player != null and not taken


## Lo llama el jugador al pulsar E dentro del área.
func interact(player: Player) -> void:
	if taken:
		return
	_grant(player)
	var world := get_tree().get_first_node_in_group("world") as World
	if world:
		world.save_game()


## Da el poder y el elemento (separado de interact para poder probarlo sin escribir el save).
func _grant(player: Player) -> void:
	taken = true
	var world := get_tree().get_first_node_in_group("world") as World
	if world:
		world.set_flag(FLAG, true)
		world.show_toast(InputGlyphs.format(tr("ALTAR_JET_GOT")))
	var power := player.elemental
	power.water_jet = true
	power.unlock(Elements.Type.WATER)
	power.select(Elements.Type.WATER)
	_prompt.visible = false
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_orb, "scale", Vector2(2.4, 2.4), 0.7).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_orb, "modulate:a", 0.0, 0.7)
	tween.tween_property(_glow, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(func():
		_orb.visible = false
		_glow.visible = false)


func _on_body_entered(body: Node) -> void:
	if body is Player:
		_player = body
		body.interactable = self
		_prompt.text = InputGlyphs.format(tr("ALTAR_PROMPT"))


func _on_body_exited(body: Node) -> void:
	if body == _player:
		if _player.interactable == self:
			_player.interactable = null
		_player = null
