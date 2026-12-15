class_name LorePlaque
extends Node2D
## Estela de piedra con una frase de lore (pista dentro del mundo, nunca la solución).
## Cerca: aparece la tecla de interactuar; al pulsarla la estela "habla" en un globo encima de ella. `text` es una clave de
## translations/texts.csv (o texto directo si no existe la clave).

@export_multiline var text: String = ""
@export var hold: float = 4.0

var _bubble: PromptBubble
var _player: Player = null


func _ready() -> void:
	z_index = -2
	var s := Sprite2D.new()
	s.texture = load("res://art/Decorations/sign_text.png")
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	add_child(s)
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(40, 40)
	cs.shape = r
	cs.position = Vector2(0, -20)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(b: Node):
		if b is Player:
			_player = b
			b.interactable = self)
	area.body_exited.connect(func(b: Node):
		if b is Player:
			if b.interactable == self:
				b.interactable = null
			_player = null)
	_bubble = PromptBubble.attach(self, Vector2(0, -s.texture.get_height() - 12))


func _process(_delta: float) -> void:
	if _bubble:
		var talking := get_node_or_null("SpeechBubble") != null
		_bubble.show_bubble(_player != null and not talking, "!")


func interact(_p: Player) -> void:
	var h := (get_child(0) as Sprite2D).texture.get_height() if get_child_count() > 0 and get_child(0) is Sprite2D else 24
	# Se lee como conversación: Erek quieto, sin HUD, y avanza/cierra el jugador (World.talk).
	var w := TreeArt.world_of(self)
	if w != null and w.has_method("talk"):
		w.talk(self, tr(text), Vector2(0, -h - 4))
	else:
		SpeechBubble.say(self, tr(text), Vector2(0, -h - 4), maxf(hold, 2.0 + tr(text).length() * 0.06))
