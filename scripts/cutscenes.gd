class_name Cutscenes
extends RefCounted
## Registro de cutscenes: imágenes fijas con texto. Se reproducen con CutscenePlayer
## (o con World.play_cutscene(id), que además pausa el juego, hace los fundidos y anota que ya se vio).
##
## Para añadir una cutscene: agrega una entrada a LIST con su lista de "shots" (planos), y escribe
## los textos en translations/texts.csv (una clave por texto, columnas en/es).
##
## Cada shot (todo es opcional salvo `image`):
##   image       ruta de la imagen (16:9; se llena la pantalla recortando lo que sobre)
##   text        clave de texto (texts.csv). Sin texto el plano espera `auto` segundos (3 por defecto)
##   speaker     clave del nombre de quien habla (se muestra sobre el texto)
##   motion      none | zoom_in | zoom_out | pan_left | pan_right | pan_up | pan_down (movimiento lento)
##   motion_time segundos que dura el movimiento (9 por defecto)
##   transition  fade (fundido cruzado, por defecto) | black (pasa por negro; por defecto en el 1er plano) | cut
##   fade        segundos de la transición (0.7 por defecto)
##   box         bottom (por defecto) | top: dónde va la caja de texto (arriba si tapa algo importante)
##   auto        si > 0, avanza solo ese número de segundos después de escribir el texto
##   sfx         ruta de un sonido que suena al empezar el plano
##
## Controles dentro de la cutscene: saltar/atacar/interactuar/aceptar avanzan (la 1.ª pulsación completa
## el texto); mantener Esc (o B en mando) salta toda la cutscene.

const INTRO_DIR := "res://art/Cut Scenes/Intro/"

const LIST := {
	# BORRADOR: orden y textos provisionales (editar en texts.csv, claves CS_INTRO_*).
	&"intro": {
		"shots": [
			{"image": INTRO_DIR + "intro_01_reino.jpg", "text": "CS_INTRO_01", "motion": "zoom_in"},
			{"image": INTRO_DIR + "intro_02_santuarios.jpg", "text": "CS_INTRO_02", "motion": "pan_right"},
			{"image": INTRO_DIR + "intro_03_rey_y_principe.jpg", "text": "CS_INTRO_03", "motion": "zoom_in"},
			{"image": INTRO_DIR + "intro_04_llegada_de_claytor.jpg", "text": "CS_INTRO_04", "motion": "pan_left", "box": "top"},
			{"image": INTRO_DIR + "intro_05_claytor_roba_la_magia.jpg", "text": "CS_INTRO_05", "motion": "zoom_in"},
			{"image": INTRO_DIR + "intro_06_claytor_orbe.jpg", "text": "CS_INTRO_06", "motion": "zoom_out"},
		],
	},
}


static func exists(id: StringName) -> bool:
	return LIST.has(id)


static func get_shots(id: StringName) -> Array:
	return LIST.get(id, {}).get("shots", [])
