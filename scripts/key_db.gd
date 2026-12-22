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


## Nombre traducido (translations/texts.csv: KEY_<ID>); si falta la clave, el nombre en español de la tabla.
static func key_name(id: String) -> String:
	var k := "KEY_%s" % id.to_upper()
	var t := TranslationServer.translate(k)
	return String(info(id)["name"]) if t == k else t


## Pista corta de dónde está la llave (inventario). KEY_<ID>_HINT en texts.csv.
static func hint(id: String) -> String:
	var k := "KEY_%s_HINT" % id.to_upper()
	var t := TranslationServer.translate(k)
	return String(info(id)["hint"]) if t == k else t


## Lo que dice Erek ante un cofre/puerta con esta cerradura sin tener la llave (KEY_<ID>_LOCK, con pista).
static func lock_line(id: String) -> String:
	var k := "KEY_%s_LOCK" % id.to_upper()
	var t := TranslationServer.translate(k)
	return TranslationServer.translate("SAY_LOCKED") % key_name(id) if t == k else t


static func color(id: String) -> Color:
	return info(id)["color"]


## Dibujo propio de la llave (art/Collectibles/Keys/key_<id>.png); si no existe, el genérico plata/oro.
static func own_art(id: String) -> String:
	var p := "res://art/Collectibles/Keys/key_%s.png" % id
	return p if ResourceLoader.exists(p) else ""


## Placa de cerradura del cofre de esta llave (art/Decorations/locks/lock_<id>.png), o "".
static func lock_art(id: String) -> String:
	var p := "res://art/Decorations/locks/lock_%s.png" % id
	return p if ResourceLoader.exists(p) else ""


## Tinte para dibujar la llave: ninguno si tiene su propio dibujo a color; si no, su color suavizado.
static func tint(id: String, mix: float) -> Color:
	return Color.WHITE if own_art(id) != "" else color(id).lerp(Color.WHITE, mix)


static func texture_path(id: String) -> String:
	if own_art(id) != "":
		return own_art(id)
	return "res://art/Collectibles/Keys/Heart Key.png" if info(id)["tier"] == "gold" else "res://art/Collectibles/Keys/Diamond Key.png"


static func flag(id: String) -> String:
	return "keys:%s" % id
