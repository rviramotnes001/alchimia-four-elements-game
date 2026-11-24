class_name KillZone
extends Area2D
## Zona de muerte (fosos, abismos): si el jugador entra, muere y reaparece en el último checkpoint.
## Colócala bajo el hueco con un CollisionShape2D (capa de máscara = la del jugador).


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if body.has_method("die"):
		body.die()
