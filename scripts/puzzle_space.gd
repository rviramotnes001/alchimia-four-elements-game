class_name PuzzleSpace
extends RefCounted
## Utilidad para puzzles: oculta (sin borrar) los adornos pequeños de "Decor" que tapan un puzzle.

static func clear_decor(puzzle: Node2D, half_width: float) -> void:
	var n: Node = puzzle.get_parent()
	while n != null and not (n is Room):
		n = n.get_parent()
	if n == null:
		return
	var decor := n.get_node_or_null("Decor")
	if decor == null:
		return
	for c in decor.get_children():
		if c is Node2D and absf(c.position.x - puzzle.position.x) <= half_width \
				and absf(c.position.y - puzzle.position.y) <= 90.0:
			c.visible = false
