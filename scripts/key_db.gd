class_name KeyDB
extends RefCounted
## Catálogo de llaves únicas: cada llave abre un solo cofre/puerta (su key_id).
## tier: "silver" (arte Diamond Key) o "gold" (arte Heart Key). color: tinte de la llave y brillo del cofre.
## Los ids "silver" y "gold" son llaves genéricas antiguas.

const KEYS := {
	"raiz": {"name": "Llave de la Raíz", "tier": "silver", "color": Color(0.55, 1.0, 0.6), "hint": "Algo brilla entre las raíces del bosque"},
	"cascada": {"name": "Llave de la Cascada", "tier": "silver", "color": Color(0.5, 0.9, 1.0), "hint": "Un cofre en lo alto guarda algo"},
	"cripta": {"name": "Llave de la Cripta", "tier": "gold", "color": Color(0.8, 0.55, 1.0), "hint": "Un cofre guarda algo valioso"},
	"santuario": {"name": "Llave del Santuario", "tier": "silver", "color": Color(1.0, 0.85, 0.5), "hint": "Las rocas del santuario guardan su llave"},
	"silver": {"name": "Llave de plata", "tier": "silver", "color": Color(0.8, 0.9, 1.0), "hint": ""},
	"gold": {"name": "Llave de oro", "tier": "gold", "color": Color(1.0, 0.8, 0.3), "hint": ""},
}


static func info(id: String) -> Dictionary:
	return KEYS.get(id, KEYS["silver"])


static func key_name(id: String) -> String:
	return String(info(id)["name"])


static func color(id: String) -> Color:
	return info(id)["color"]


static func texture_path(id: String) -> String:
	return "res://art/Collectibles/Keys/Heart Key.png" if info(id)["tier"] == "gold" else "res://art/Collectibles/Keys/Diamond Key.png"


static func flag(id: String) -> String:
	return "keys:%s" % id
