class_name SaveGame
extends RefCounted
## Guardado en disco: un JSON en user://save.json. Todo estático.
## El contenido lo arma y lo aplica World (ver World.save_game / World._apply_save).

const PATH := "user://save.json"
const VERSION := 1


static func exists() -> bool:
	return FileAccess.file_exists(PATH)


## Escribe primero a un archivo temporal y luego lo renombra, para no dejar un guardado a medias.
static func write(data: Dictionary) -> bool:
	data["version"] = VERSION
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("SaveGame: no se pudo escribir %s (error %d)" % [tmp, FileAccess.get_open_error()])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(PATH)) == OK


## Devuelve el guardado, o {} si no hay o está dañado.
static func read() -> Dictionary:
	if not exists():
		return {}
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}


static func delete() -> void:
	if exists():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
