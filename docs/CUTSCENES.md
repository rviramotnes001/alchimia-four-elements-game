# Cutscenes (imágenes fijas con texto)

Sistema reutilizable: cada cutscene es una lista de planos (imagen + texto) definida por datos. Se reproduce con fundidos, movimiento lento de cámara, texto tipo máquina de escribir y una caja de diálogo con el arte de `art/UI/Dialog Box.png`.

## Piezas
| Archivo | Qué hace |
|---|---|
| `scripts/cutscenes.gd` (`Cutscenes`) | Registro `LIST`: id → planos. **Aquí se añaden las cutscenes nuevas.** |
| `scripts/cutscene_player.gd` (`CutscenePlayer`) | Reproductor (CanvasLayer 50, funciona con el juego en pausa). `CutscenePlayer.play(nodo, id)`; emite `finished(skipped)`. |
| `World.play_cutscene(id, once=true, save_after=false)` | Para usar en el juego: fundido, pausa, reproduce, reanuda y anota la flag `cutscene_<id>`. Se puede usar con `await`. |
| `scripts/cutscene_trigger.gd` + `scenes/cutscene_trigger.tscn` | Zona que dispara una cutscene al entrar el jugador (`cutscene_id`, `once`, `size`). En el editor se ve como un rectángulo morado. |
| `translations/texts.csv` | Textos (claves `CS_*`, columnas en/es). |

## Añadir una cutscene
1. Pon las imágenes (16:9) en `art/Cut Scenes/<nombre>/` con nombres simples (sin acentos ni símbolos raros).
2. En `Cutscenes.LIST` agrega `&"mi_id": {"shots": [ {...}, {...} ]}`.
3. Agrega las claves de texto a `texts.csv` (en y es) y reimporta el CSV (Godot lo hace al enfocar el editor).
4. Llámala: `world.play_cutscene(&"mi_id")` desde código, o pon un `CutsceneTrigger` en una sala con `cutscene_id = mi_id`.

## Opciones de cada plano (todas opcionales salvo `image`)
| Clave | Valores |
|---|---|
| `image` | ruta de la imagen. Se llena la pantalla recortando lo que sobre. |
| `text` | clave de `texts.csv`. Sin texto, el plano espera `auto` segundos (3 por defecto). |
| `speaker` | clave del nombre de quien habla (se muestra sobre el texto). |
| `motion` | `none`, `zoom_in`, `zoom_out`, `pan_left`, `pan_right`, `pan_up`, `pan_down`. |
| `motion_time` | segundos del movimiento (9). |
| `transition` | `fade` (cruzado, por defecto), `black` (pasa por negro; por defecto en el primer plano), `cut`. |
| `fade` | segundos de la transición (0.7). |
| `box` | `bottom` (por defecto) o `top`: dónde va la caja de texto. |
| `auto` | si > 0, avanza solo esos segundos después de escribir el texto. |
| `sfx` | ruta de un sonido al empezar el plano. |

## Estilo del texto
`CutscenePlayer.TEXT_STYLE` (constante en `scripts/cutscene_player.gd`): `"subtitle"` (por defecto: degradado oscuro suave + texto crema con contorno, tapa muy poco de la imagen) o `"box"` (caja de pergamino con `Dialog Box.png`). Con `box` por plano se elige si va abajo o arriba.

## Controles dentro de una cutscene
- Saltar / atacar / interactuar / aceptar (o clic): la primera pulsación completa el texto, la siguiente avanza.
- Mantener Esc (o B en mando) 0.8 s: salta toda la cutscene (sale una barrita arriba a la derecha).

## Notas
- **Intro** (`&"intro"`): 6 planos con las imágenes de `art/Cut Scenes/Intro/` (`intro_01_reino` ... `intro_06_claytor_orbe`). El orden y los textos son un **borrador**: se cambian en `Cutscenes.LIST` y en las claves `CS_INTRO_01..06` de `texts.csv`.
- Depuración: C reproduce la intro (builds de depuración).
- Las flags de cutscenes vistas se guardan con la partida (se escriben en el siguiente checkpoint, o al instante con `save_after = true`).
- Pendiente: música de fondo por cutscene, nombre de hablante con retrato, efecto de temblor/destello por plano, enganchar la intro al menú de inicio ("Nueva partida").

## Opciones de `CutscenePlayer.play` para el menú
- `from_menu: true`: no tapa con negro; la primera imagen entra en crossfade sobre lo que haya debajo (el menú).
- `start_zoom: float`: zoom inicial del primer plano `zoom_in`, para continuar el zoom del menú sin salto.
