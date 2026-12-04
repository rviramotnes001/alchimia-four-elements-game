class_name ConsumableDB
extends RefCounted
## Catálogo de consumibles del jugador (se guardan en el inventario, se EQUIPAN y se usan con `use_item` / R).
## Misma mecánica para todo el juego: solo cambian nombre, arte y efecto. Añadir uno = una línea aquí.
## heal = medios corazones que cura. El jugador solo gasta uno si el efecto sirve (p. ej. no cura con la vida llena).

const ITEMS := {
	"potion": {"name": "Poción de vida", "name_en": "Health potion", "icon": "res://art/Collectibles/Health Poision.png",
			"heal": 6, "desc": "Cura 3 corazones.", "desc_en": "Heals 3 hearts."},
}


static func has(id: String) -> bool:
	return ITEMS.has(id)


static func info(id: String) -> Dictionary:
	return ITEMS.get(id, {})


static func item_name(id: String) -> String:
	var d := info(id)
	if d.is_empty():
		return id
	return String(d["name"] if Localization.language == "es" else d["name_en"])


static func desc(id: String) -> String:
	var d := info(id)
	if d.is_empty():
		return ""
	return String(d["desc"] if Localization.language == "es" else d["desc_en"])


## ¿Sirve usarlo ahora? (para no gastarlo en vano)
static func can_use(id: String, player: Player) -> bool:
	var d := info(id)
	if d.is_empty():
		return false
	if int(d.get("heal", 0)) > 0 and player.health >= player.max_health:
		return false
	return true


## Aplica el efecto (no toca la cantidad: eso lo hace Player.use_consumable).
static func apply(id: String, player: Player) -> void:
	var d := info(id)
	if int(d.get("heal", 0)) > 0:
		player.heal(int(d["heal"]))
