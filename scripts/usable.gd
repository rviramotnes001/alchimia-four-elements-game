class_name Usable
extends RefCounted
## Ayudas para las piezas de puzzle que se usan con E (grupo "usable", método use(player)).
## - Aviso: la tecla de interactuar sobre la pieza más cercana (lo decide el jugador).
## - is_hit_blocked: la espada y las flechas ya no activan estas piezas (solo las dianas siguen siendo de flecha).

const GROUP := &"usable"


## Mete `node` en el grupo. `prompt_offset` = dónde sale la tecla (relativo a la pieza).
static func register(node: Node2D, prompt_offset := Vector2(0, -44)) -> void:
	node.add_to_group(GROUP)
	node.set_meta(&"use_prompt_offset", prompt_offset)


static func show_prompt(node: Node2D, value: bool) -> void:
	if node == null or not is_instance_valid(node):
		return
	var b := node.get_node_or_null("UsePrompt") as PromptBubble
	if b == null:
		if not value:
			return
		b = PromptBubble.attach(node, node.get_meta(&"use_prompt_offset", Vector2(0, -44)))
		b.name = "UsePrompt"
	b.show_bubble(value, "!")


## ¿Un golpe de `source` (espada del jugador o flecha) debe ignorarse en `target`?
static func is_hit_blocked(target: Node) -> bool:
	return target != null and (target.is_in_group(GROUP) or target.is_in_group(&"hit_immune"))
