# Bitácora de Alchimia and the Four Elements

Estado actual del proyecto (limpia al 20 dic 2026). **El detalle de cada sesión, completo y sin cambios, está en `docs/BITACORA_HISTORIAL.md`.** Aquí solo va lo que hace falta para trabajar hoy: cómo se trabaja, cómo está hecho el juego, qué hay que evitar y qué falta. Las entradas nuevas se agregan en "Registro reciente" (más reciente arriba).

## 1. Cómo se trabaja
- Godot 4.7.2, GDScript, metroidvania 2D cozy. Diseño en `docs/GDD.md` (revisado el 15 dic).
- **Un chat por tarea; todo en español, respuestas breves.** Paso a paso, probando cada pieza hasta que "se sienta bien".
- Skills del proyecto: `diseno-alchimia` (13 principios de gameplay; usar al empezar capítulo, sala, enemigo o al revisar) y `puzzles-alchimia` (antes de crear o rehacer puzzles).
- Arte con Pixellab (el creador lo genera en su terminal; **pedirlo siempre al tamaño final**, una imagen reducida se ve borrosa). Música con Suno y sonidos con ElevenLabs. Cutscenes con imágenes fijas de Google Flow.
- Godot AI (MCP): `project_run` con `autosave:false`; hacer `filesystem_manage scan` tras editar scripts o recursos; `game_eval` tiene límite de 8 s; si la ventana del juego se congela hay que detenerla y lanzarla otra vez. Los scripts con `class_name` nuevos necesitan scan.
- **Git:** sin identidad configurada en este entorno (commit con `-c user.name="Roberto Viramontes" -c user.email="rviramontes001@gmail.com"`); deja `.lock` que se apartan con `mv .git/<x>.lock .git/stale-<n>-<x>.lock`. **Solo commit cuando el creador lo pida; nunca subir a GitHub sin que lo pida.** Rama de trabajo: `bugs-lista`. `Claude outputs/` no es del proyecto, no se commitea.
- Borrar archivos en la carpeta del creador no está permitido por defecto: pedir permiso o mover a un nombre `stale`/`_to_delete`.

## 2. Cómo está hecho el juego (lo esencial)
- **Pantalla:** viewport 640×360, ventana 1280×720, escala entera, filtro nearest, snap a píxel, cámara `PixelCamera`.
- **Física:** capas 1 mundo, 2 jugador, 3 enemigos, 4 hitbox del jugador, 5 hurtbox de enemigos.
- **Controles** (marcados *por revisar* para teclado y mando de consola): mover A/D, saltar Espacio/W (A), atacar J (X), cambiar arma Tab (RB), **interactuar E (Y)**, poder K (B), rueda de elementos Q (LB), elemento directo 0–4. Detalle de reasignación en el historial.
- **Erek** (`scripts/player.gd`): espada y arco (flechas limitadas, carcaj), dash, nado y oxígeno, corazones en medios. Cinemáticas: `input_locked`, `walk_to`, `hand_gesture`. Interacción con E; la animación `interact` solo para lo que se acciona con la mano (válvulas, palancas, cofres, riego, ofrendas, rocas); letreros, puertas y cuerpos se examinan sin animación.
- **Elementos** (`elemental_power.gd`): Agua se obtiene al vencer al Gólem (chorro, respiración, riego). Tierra y Fuego por rediseñar; el Aire da doble salto, planeo y ráfaga. En el Capítulo 1 nada del camino pide elementos. Esencias doradas (alquimia) sirven para puzzles y puertas; ya no hay mejoras por niveles.
- **Salas** (`World`, `Room`, `RoomExit`): 22 del Capítulo 1 (A1–E5) + arena del Gólem (`golem`) + secretas S1 y S4 + `t1` (inicio provisional del Capítulo 2). Cada sala tiene "dos caminos" (bajo con su puzzle, alto en escalones con cofre y nicho del Agua a la vista). `World`: banderas (`set_flag/get_flag`), diálogos (`begin_talk/end_talk`, `play_dialogue`), `change_room`, guardado.
- **Piezas de puzzle con E** (`Usable`, `scripts/usable.gd`): palancas, válvulas, runas, árboles de color y pilares se activan con E, no con golpes; las dianas, con flecha. Pistas: `HintSpot` (Erek las dice al pulsar E). Globo de Erek: `speech_bubble.gd`.
- **Objeto importante** (`ItemGet`): levanta el objeto (máx. 20 px), círculo de luz, cartel de varias líneas; el jingle se apaga al cerrar.
- **Look por zona:** `sector_look.gd` (luz, bruma, tintes) y `atmosphere.gd` (clima). Fondo: nubes → bosque → río. Enemigos con colores reales gracias a `Room.unlit_color`.
- **Audio:** música fija por sala o zona (`sala_<id>` > `zona_<letra>`), ambiente por zona, fundidos de 3 s; sonidos con volumen por distancia (`play_sfx_at`); `play_sfx` devuelve la voz y `fade_out_voice` la apaga.
- **Gólem** (`enemy_golem.gd`, 200 de vida, 3 fases, ventanas de ataque tras cada golpe): al morir, diálogo `golem_end` → cae brillando → E sobre el cuerpo da el Agua → E en la puerta de la cueva (`cave_gate.gd`, ceremonia del elemento) → E entra a `t1`. Sala ampliada a 128 columnas: puerta con montaña al inicio, pasillo y arena al final.
- **Cuevas (Capítulo 2):** tileset `tiles/cave_tileset.tres` (`grass_enabled = false` en esas salas), colores de la puerta de la cueva.
- **Herramientas** (`tools/`): `revisar_regreso.py` (comprueba que cada sala se cruce en los dos sentidos; correr tras mover suelos), `room_carver.gd`, `room_build.gd`, `tile_cells.py`, `slice_puzzle_art.py`, `sheet_slicer.py`.

## 3. Cosas que NO hacer (aprendido)
- **No regenerar salas ya editadas a mano:** A1, A2, S1, S4 y `golem` (no correr `golem_build.py`, `secret_rooms.py`, `sector_a_builder`, `chapter1_rooms`, `ch1_*`).
- No usar `TileSet.add_pattern` ni patrones en el tileset (Godot se cierra al abrir). `project_run` con autosave pisa el TileSet: usar `autosave:false`.
- Si un `.tscn` guarda un `uid` viejo de una imagen, Godot carga la anterior: al cambiar una textura a mano, quitar el `uid` del `ext_resource`. En `.tscn`, `max_level` va después de la línea `script` o se ignora.
- Un nodo dentro del Gólem que espere (`await`) se pierde cuando el Gólem se borra al morir: lo que debe sobrevivir va en la puerta o en `World`.
- Saltos: 3 tiles solo pegado a pared; con hueco, máximo 2. Repisas de 12 px de grosor (con 6 px Erek las atraviesa al caer).
- Las imágenes de IA que no nacen en píxeles reales se ven borrosas al reducirlas: pedirlas a tamaño final.

## 4. Capítulo 1: qué falta para dejarlo casi al 100 %
**A. Probar jugando (lo más importante; casi todo está probado por partes, no recorrido completo)**
1. Recorrer el capítulo completo, A1 → Gólem, de corrido, anotando qué estorba.
2. **Pelea real del Gólem** completa y su balance (200 de vida; si sigue duro bajar a ~160 o alargar ventanas, si es fácil subir a 240). El creador la ajustará.
3. Islas de regreso nuevas de A3, B2, D3 y D5 (que no tapen decoración y se vean bien).
4. Contraste de enemigos sin penumbra en las zonas oscuras; volumen y fundido de la música por zona.
5. Tiempo de la palanca de C5, raíces de D2 y plataforma larga de E3 con avispa.
6. Que el aviso `CHAPTER1_DONE` salga al vencer al Gólem (no comprobado).

**B. Arte y ambiente**
7. Montaña de la entrada de la cueva: revisar el hueco gris a la izquierda del pilar y los picos repetidos a la derecha; restos del muro oscuros junto al muro nuevo.
8. Revisión de decoraciones: recorrer cada sala y quitar lo que esté "nomás porque sí".
9. Reemplazar `cave_seal.png` (provisional, hecha con código) por la de Pixellab, mismo hueco de 88×112.
10. Opcionales: agua nueva, que el lago se vea en la arena, variantes de letrero y farol, ataque nadando (`swim_slash_v2` ya existe).

**C. Contenido y diseño**
11. **Esencias doradas:** 88 en 35 cofres + enemigos; el camino necesita 6. Si se siente regalado, bajar a 1–2 por cofre.
12. **Nichos del Agua de la zona B** quedaron de más (B1–B4): decidir si se quita alguno.
13. **Piezas clave para el Capítulo 2 en los cofres del Capítulo 1** (decidido el 13 dic): decidir cuáles cofres las llevan. Lugares: nichos con planta seca en A2, B1, B2, B3, B4, C3, C4, D2, E2, E4; secretas S1 y S4; antorchas que el Agua apaga en C4, D1, E1, E4 (hoy no abren nada).
14. Salas secretas S2 y S3: confirmar si se hacen o se descartan (solo existen S1 y S4).
15. Tienda en el camino (dónde y qué vende) y qué puntos de guardado son manuales: por definir en el GDD.
16. Nombre de las piezas de puzzle coleccionables: por definir.

**D. Historia y textos**
17. Cutscenes: quedan 4 en el capítulo (apertura, despedida del Rey afuera del castillo, antes del jefe —hecha—, tras el jefe); falta la escena de fin de capítulo y las imágenes de las demás.
18. Textos provisionales que el creador cambiará: diálogo final del Gólem (`DLG_GOLEM_07..11`), textos de la puerta (`ERK_DOOR_LOOK`, `ERK_DOOR_USE`), `CAVE_HINT`.
19. Retrato del Gólem para diálogos (cuántas expresiones, dónde): por definir.

**E. Sistemas**
20. **Mapa estilo metroidvania** (se hace en este capítulo): dónde está Erek, salas visitadas y no visitadas, cuánto falta para el final.
21. Controles: revisar que funcionen bien con teclado y con mando.
22. Menores: `audio/CREDITOS.txt`; el arco no usa el combo de Erek; `player.gd` es muy grande (dividir cuando haya tiempo).
23. **Prueba en iPad** (solo para que el hijo del creador pruebe con mando de PlayStation): preset web ya creado; falta que el creador instale plantillas y exporte (ver registro).

## 5. Capítulo 2: Cuevas (por definir)
El capítulo ocurre dentro de una montaña; se entra por la puerta que abre el Agua y se llega a `t1` (sin enemigos ni puzzles todavía). Poder del capítulo: Agua (nado). El creador entregará en un chat nuevo la lista de **salas, decoraciones, enemigos, trampas, puzzles e interactivos**, más las piezas clave que quedan en el Capítulo 1 (punto 13). **Opus** diseña el gameplay de los puzzles y el recorrido; **Sonnet** construye y corrige. Se usan las skills `diseno-alchimia` y `puzzles-alchimia`. Idea aprobada: las salas con dos caminos gustaron mucho; repetir la receta y sumar un tercer camino que abra el Agua.

## 6. Registro reciente
### 20 dic
- **Montaña sobre la cueva** (`rooms/golem.tscn`, nodos `Montana_*` y `MuroRocas` en `Santuario`): arte de Pixellab `mountain_cliff_3.png` (400×170). Tres filas (fondo, medio, frente) de la puerta hacia la derecha; `cave_wall_rocks.png` tapa los lados de la pared para que la puerta se vea metida en la montaña. Sin uso (se pueden borrar): `mountain_cliff.png`, `mountain_cliff_fix.png`, `mountain_cliff2.png` (borrosa), `mountain_cliff_2.jpg` (referencia).
- **Pies de enemigos al ras del suelo:** `GROUND_SINK` en `enemy.gd` pasó de 2 a 0 px; medido junto a Erek, con 2–4 px los enemigos de Pixellab se veían más abajo que él (solo comprobado con la rata de A1).
- **`ItemGet`:** objeto levantado de máx. 20 px sobre las manos (antes tapaba cara y manos); el sonido de objeto obtenido se apaga al cerrar el cartel (`AudioManager.fade_out_voice`).
- **Versión web para iPad:** `export_presets.cfg` con el preset "Web (prueba iPad)" → `build/web/index.html` (sin hilos, renderer compatible automático). El creador instala las plantillas (Editor → Manage Export Templates → Download and Install), exporta, corre `python3 -m http.server 8080` dentro de `build/web` y abre `http://IP-DE-LA-MAC:8080` en Safari del iPad con el mando emparejado. No hay controles táctiles. `build/` conviene dejarlo en `.gitignore`.
- **Bitácora limpiada:** el texto anterior completo quedó en `docs/BITACORA_HISTORIAL.md`.

### 19 dic
- **Cinemática final del Gólem:** diálogo → cae brillando → E en el cuerpo (Agua con `ItemGet`) → E en la puerta (ceremonia: el elemento sube, encaja en el hueco con forma del icono, la losa se hunde y el elemento regresa a Erek) → E entra a `t1`. Sala `golem` ampliada a 128 columnas con la puerta al inicio.
- **Balance del Gólem:** 300 → 200 de vida; ventanas de ataque de 1.6–1.8 s tras cada golpe; géiseres de 1 de daño en fases 1–2.
- **Gestos de interacción:** `Player.hand_gesture(target)` solo para cosas que se accionan con la mano.
- Commit `c0591b8` en `bugs-lista` (sin subir a GitHub). Lo posterior (montaña, `ItemGet`, audio, bitácora, preset web) está sin commit.

### 16 dic
- Enemigos y Gólem oscuros arreglados (shader de contorno); Gólem toma parte de la penumbra de la arena (`SCENERY_BLEND = 0.55`); fundido de música con potencia constante.
- Arena del Gólem con arte nuevo (`Santuario`); tileset de las Cuevas (`cave_tileset.tres`).

### 14–15 dic
- Lista de bugs completa (`docs/LISTA_BUGS.md`), segunda lista de 10 puntos, commit `4679ca2` en `main`.
- Piezas de puzzle con E, globos de Erek, objeto importante con foco, pistas con `HintSpot`, enemigos con colores reales, islas de regreso, música por zona (`zona_a … zona_e`), fondo nuevo (nubes → bosque → río), esencia de alquimia.
- Revisión completa del GDD: 4 capítulos (Agua, Tierra, Fuego, Aire); sin castillo hub ni portales; el Rey Chris ya no es narrador; tienda en el camino (por definir).

## 7. Documentos
`docs/GDD.md` (diseño), `docs/BITACORA_HISTORIAL.md` (historial completo), `docs/LISTA_BUGS.md`, `docs/CAPITULO1_SALAS.md`, `docs/COMO_CREAR_SALAS.md`, `docs/RITMO_SALAS.md`, `docs/ENEMIGOS.md`, `docs/MAPA.md`, `docs/CUTSCENES.md`, `docs/AUDIO.md`, `docs/PIXELLAB_PROMPTS.md`, `docs/PIXELLAB_EREK.md`, `docs/PIXELLAB_DETALLES_TIERRA.md`, `docs/ARTE_PROMPTS.md`, `docs/SUBIR_A_GITHUB.md`.

### 22 dic: flechas
- Arco (22 dic, sustituye al tiro con gravedad del 21 dic): la flecha vuela RECTA y solo cae al acabarse su alcance (toque rápido 364 px, carga completa 560; velocidad 300–460). Toque = siempre al frente; mantener más de 0.15 s = apuntar (`aim_hold_time`). La guía es recta y se corta donde chocaría (usa `Arrow.trace`, la misma función que la flecha).
  - Clavado exacto con rayo: solo la punta dentro (`DEPTH` 4 px, recortada del dibujo). Atraviesa las plataformas de un solo sentido salvo por arriba, sigue a las móviles y cae si se quita lo que la sostenía (plataforma que cae, reja que se abre).
  - Dianas: la flecha regresa al carcaj; la zona de golpe ahora cubre el símbolo pintado (antes quedaba fuera).
  - Probado en `tools/_preview/arrow_test.tscn` y en el terreno de A1. Dianas de C5, D1 y E5: comprobado por cálculo que hay tiro libre; falta jugarlas. D1 solo se alcanza apuntando y se puede desde el suelo; E5 (3 dianas en 5 s) puede haber quedado fácil. Respaldos: `tools/_preview/*.gd.bak_recta`.
  - Idea para después: flecha de Tierra pesada, con parábola. La skill `puzzles-alchimia` todavía trae los números viejos de la flecha (260 px/s, 1.4 s).
- Ajustes tras probar (22 dic, tarde): flecha más lenta (230–330 px/s, antes 300–460; mismo alcance). En las dianas la flecha ya NO regresa: se clava en el símbolo o en la palanca y se recoge tocándola; si nadie la recoge en 12 s (`target_return_time`) vuelve sola al carcaj. HUD: quitadas las placas oscuras de monedas y esencias. Probado en `arrow_test.tscn`. Pendiente de arte: `docs/PIXELLAB_FLECHAS.md` (paquete de flechas + flecha).
- Arte de flechas conectado (22 dic): hoja `art/Collectibles/arrows_sheet.png` cortada a `art/Collectibles/arrow_bundle.png` (20x26, paquete recogible) y `art/Player/Weapons/arrows/normal_px.png` (22x7, flecha disparada), las dos a escala 1 y nearest. Las flechas de elemento siguen con el arte viejo reducido (`ELEMENT_SCALE`); `Quiver.png` y `arrows/normal.png` quedan sin uso en el código. Visto en el terreno de A1.
- Flechas de elemento nuevas (22 dic): `arrows/elements_sheet.png` (128x64, filas Agua/Tierra/Fuego/Aire x 4 cuadros de 32x16) conectada en `scripts/arrow.gd`, animada a 12 fps (`FLY_FPS`), escala 1. Al clavarse se ocultan la estela y la punta. Vistas las 4 volando y clavadas en `arrow_test.tscn`; falta disparar la de Agua en el juego real. Ya sin uso: `arrows/{normal,water,earth,fire,air}.png` (de un sitio de sprites gratis, licencia sin confirmar) y `Quiver.png`.
- Arte viejo de flechas (5 flechas + `Quiver.png`) movido a `_to_delete/flechas_viejas/` (22 dic); nada del juego lo usa.
