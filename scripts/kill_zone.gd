class_name KillZone
extends Area2D
## Zona de muerte (fosos, abismos): si el jugador entra, muere y reaparece en el último checkpoint.
## Colócala bajo el hueco con un CollisionShape2D (las capas se ajustan solas).


func _ready() -> void:
	# Siempre detecta al jugador (capa 2) sin necesidad de configurar capas a mano.
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body.has_method("die_falling"):
		body.die_falling()
	elif body.has_method("die"):
		body.die()
