class_name Dialogues
extends RefCounted
## Registro de diálogos con retratos. Cada línea: speaker (clave de PORTRAITS) y text (clave de translations/texts.csv).

## "tex" = retrato base; "poses" = estados alternos que una línea puede pedir con "pose": "<estado>".
const PORTRAITS := {
	"erek": {
		"tex": "res://art/Portraits/erek_portrait.png", "name": "DLG_NAME_EREK", "side": "left",
		"poses": {
			"talk": "res://art/Portraits/erek_portrait_talk.png",
			"determined": "res://art/Portraits/erek_portrait_determined.png",
			"surprised": "res://art/Portraits/erek_portrait_surprised.png",
		},
	},
	"golem": {
		"tex": "res://art/Portraits/water_golem_portrait.png", "name": "DLG_NAME_GOLEM", "side": "right",
		"poses": {
			"talk": "res://art/Portraits/water_golem_portrait_talk.png",
			"serious": "res://art/Portraits/water_golem_portrait_serious.png",
			"roar": "res://art/Portraits/water_golem_portrait_roar.png",
		},
	},
}

const LIST := {
	&"golem_intro": [
		{"speaker": "golem", "text": "DLG_GOLEM_01", "pose": "serious"},
		{"speaker": "erek", "text": "DLG_GOLEM_02", "pose": "talk"},
		{"speaker": "golem", "text": "DLG_GOLEM_03", "pose": "talk"},
		{"speaker": "erek", "text": "DLG_GOLEM_04", "pose": "talk"},
		{"speaker": "golem", "text": "DLG_GOLEM_05", "pose": "roar"},
		{"speaker": "erek", "text": "DLG_GOLEM_06", "pose": "determined"},
	],
	&"golem_end": [
		{"speaker": "golem", "text": "DLG_GOLEM_07", "pose": "serious"},
		{"speaker": "erek", "text": "DLG_GOLEM_08", "pose": "surprised"},
		{"speaker": "golem", "text": "DLG_GOLEM_09", "pose": "talk"},
		{"speaker": "golem", "text": "DLG_GOLEM_10", "pose": "talk"},
		{"speaker": "erek", "text": "DLG_GOLEM_11", "pose": "determined"},
	],
}


static func exists(id: StringName) -> bool:
	return LIST.has(id)
