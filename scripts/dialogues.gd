class_name Dialogues
extends RefCounted
## Registro de diálogos con retratos. Cada línea: speaker (clave de PORTRAITS) y text (clave de translations/texts.csv).

const PORTRAITS := {
	"erek": {"tex": "res://art/Portraits/erek_face.png", "name": "DLG_NAME_EREK", "side": "left"},
	"golem": {"tex": "res://art/Portraits/golem_face.png", "name": "DLG_NAME_GOLEM", "side": "right"},
}

const LIST := {
	&"golem_intro": [
		{"speaker": "golem", "text": "DLG_GOLEM_01"},
		{"speaker": "erek", "text": "DLG_GOLEM_02"},
		{"speaker": "golem", "text": "DLG_GOLEM_03"},
		{"speaker": "erek", "text": "DLG_GOLEM_04"},
		{"speaker": "golem", "text": "DLG_GOLEM_05"},
		{"speaker": "erek", "text": "DLG_GOLEM_06"},
	],
}


static func exists(id: StringName) -> bool:
	return LIST.has(id)
