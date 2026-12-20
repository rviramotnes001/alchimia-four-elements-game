extends Node
## Primera vez que Erek entra a las Cuevas: aviso de que el camino sigue (el Capítulo 2 aún no existe).

func _ready() -> void:
	var w := get_tree().get_first_node_in_group("world")
	if w == null or bool(w.get_flag("cave_peek", false)):
		return
	w.set_flag("cave_peek", true)
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(w):
		w.show_toast(tr("CAVE_SOON"), 2.6)
