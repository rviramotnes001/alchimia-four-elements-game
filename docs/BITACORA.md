# Bitácora de Alchimia and the Four Elements

Estado actual del proyecto (limpia al 20 dic 2026, al corriente al 22 dic). **El detalle de cada sesión, completo y sin cambios, está en `docs/BITACORA_HISTORIAL.md`.** Aquí solo va lo que hace falta para trabajar hoy: cómo se trabaja, cómo está hecho el juego, qué hay que evitar y qué falta. Las entradas nuevas se agregan en "Registro reciente" (más reciente arriba).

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
- **Erek** (`scripts/player.gd`): espada y arco (flechas limitadas; toque = tiro recto, mantener = apuntar; se clavan y se recogen), dash, nado y oxígeno, corazones en medios. Cinemáticas: `input_locked`, `walk_to`, `hand_gesture`. Interacción con E; la animación `interact` solo para lo que se acciona con la mano (válvulas, palancas, cofres, riego, ofrendas, rocas); letreros, puertas y cuerpos se examinan sin animación.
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
11. **Esencias doradas:** ya no salen de cofres normales (reparto en `docs/COFRES_CAP1.md`); el camino necesita 6. Probar jugando que alcancen.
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
20. **Mapa estilo metroidvania:** hecho el 20 dic (minimapa + mapa grande con M). Marco del minimapa de Pixellab ya puesto (`art/UI/map/minimap_frame.png`, 112×68). Falta el resto del arte (`docs/PIXELLAB_MAPA.md`: marco grande, cintillo e iconos), y probarlo recorriendo el capítulo. El botón del mando es R3 (stick derecho) y M en teclado; la acción `map` se crea en `InputManager` y ya aparece en el panel de controles (reasignable).
21. Controles: revisar que funcionen bien con teclado y con mando.
22. Menores: `audio/CREDITOS.txt`; el arco no usa el combo de Erek; `player.gd` es muy grande (dividir cuando haya tiempo).
23. **Prueba en iPad** (solo para que el hijo del creador pruebe con mando de PlayStation): preset web ya creado; falta que el creador instale plantillas y exporte (ver registro).

## 5. Capítulo 2: Cuevas (por definir)
El capítulo ocurre dentro de una montaña; se entra por la puerta que abre el Agua y se llega a `t1` (sin enemigos ni puzzles todavía). Poder del capítulo: Agua (nado). El creador entregará en un chat nuevo la lista de **salas, decoraciones, enemigos, trampas, puzzles e interactivos**, más las piezas clave que quedan en el Capítulo 1 (punto 13). **Opus** diseña el gameplay de los puzzles y el recorrido; **Sonnet** construye y corrige. Se usan las skills `diseno-alchimia` y `puzzles-alchimia`. Idea aprobada: las salas con dos caminos gustaron mucho; repetir la receta y sumar un tercer camino que abra el Agua.

## 6. Registro reciente
### 20 dic
- **Mapa y minimapa** (punto 20). `tools/map_build.py` lee las salas (terreno, salidas, descansos, cofres, puertas secretas, puerta de la cueva, Gólem, nichos del Agua) y genera `scripts/map_layout.gd` + siluetas en `art/UI/map/rooms/` (1 px = 2 tiles). **Correrlo otra vez si se cambia el terreno o las salidas de una sala** (`python3 tools/map_build.py`; `OFFSETS` mueve una sala a mano). `MapView` dibuja: salas visitadas con su forma y color de zona, la actual con borde dorado, las del camino que faltan como contorno punteado, secretas ocultas hasta entrar (con pasadizo punteado), iconos y Erek. `Minimap` (HUD arriba a la derecha, 112×68; las monedas pasaron a la izquierda, a la derecha de la barra de vida (`PlayerHud.POS_COIN`); el contador de cristales de la derecha se quitó porque las esencias ya salen arriba a la izquierda; `RightHud` queda oculto) con destello al descubrir sala. Opción **Minimapa: Siempre / Automático / No** en Opciones (menú de inicio y pausa; se guarda en `user://settings.cfg` [hud] minimap; por defecto Siempre). En Automático aparece 4 s al entrar a una sala y se desvanece (`Minimap.Mode`). `MapScreen` (M, o "Mapa" en la pausa; pausa el juego): mover para recorrer, E/Y cambia el aumento (3→1→2), M/Esc/B cierra; abajo, barra "Camino al Gólem", salas 4/23, cofres y secretos, leyenda. Todo dibujado con código; el arte de Pixellab lo reemplaza solo al poner los PNG (prompts en `docs/PIXELLAB_MAPA.md`). Textos nuevos `MAP_*`, `ZONE_*`, `MENU_MAP`.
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
`docs/GDD.md` (diseño), `docs/BITACORA_HISTORIAL.md` (historial completo), `docs/LISTA_BUGS.md`, `docs/CAPITULO1_SALAS.md`, `docs/COMO_CREAR_SALAS.md`, `docs/RITMO_SALAS.md`, `docs/ENEMIGOS.md`, `docs/MAPA.md`, `docs/CUTSCENES.md`, `docs/AUDIO.md`, `docs/PIXELLAB_PROMPTS.md`, `docs/PIXELLAB_EREK.md`, `docs/PIXELLAB_DETALLES_TIERRA.md`, `docs/PIXELLAB_MAPA.md`, `docs/ARTE_PROMPTS.md`, `docs/SUBIR_A_GITHUB.md`.

### Mapa multi-capítulo (20-dic)
- Capítulos y salas se declaran en `tools/map_chapters.json` (id, título, salas, jefe). Para sumar una sala o capítulo: agregarla ahí y correr `python3 tools/map_build.py`. Las secretas se detectan solas (SecretDoor) y las salas se colocan solas siguiendo sus salidas.
- `MapLayout.CHAPTERS` + `chapter` por sala. El mapa dibuja solo el capítulo actual; en el mapa grande, Q/E (cambio de arma/rueda) cambian de capítulo cuando hay más de uno visitado.
- Una sala que no esté en el mapa NO rompe nada: no se dibuja y el juego avisa con un warning (y el generador avisa si falta alguna de World.ROOMS).
- Iconos por capítulo: `art/UI/map/icons/<tipo>_<capitulo>.png` (ej. `boss_2.png`); si no existe usa `<tipo>.png`.
- Textos nuevos: MAP_CHAPTER2, MAP_PROGRESS_2, ZONE_T (provisionales).
- Iconos de Pixellab del capítulo 1 puestos: hoja `art/UI/map/map_icons.png` (64×32) cortada a `art/UI/map/icons/{erek,save,chest,boss,secret,gate,water}.png` (16×16, centrados). Se cargan solos; si falta uno se usa el dibujo de código.
- Ojo: en `map_screen.gd` las texturas de la leyenda se guardan en `_art_cache`; si se recargan en cada dibujo salen como cuadro blanco.
- Marco del mapa grande: piezas `frame_corner.png` (10×10), `frame_edge_h.png` (12×6), `frame_edge_v.png` (6×12) recortadas de `minimap_frame.png`; mismo estilo que el minimapa. Mapa grande pendiente: `title_banner.png` (opcional).

### Objetos que recoge Erek (20-dic)
- Primera esencia y primera poción de vida: Erek las levanta (ItemGet, como la llave) y el cartel explica para qué sirven. Banderas `first:essence` y `first:potion` (en `Pickup._try_collect`). Textos ITEM_ESSENCE, ITEMDESC_ESSENCE, ITEMDESC_POTION.
- Frutas (manzana/plátano): se quedan como curación instantánea al tocarlas (no se guardan); la poción es lo que se guarda. Decisión pendiente del creador.
- Prompts de cofres y llaves del Capítulo 1: docs/PIXELLAB_COFRES_LLAVES.md (por conectar cuando existan los PNG). Objeto levantado (ItemGet): rayos/brillo/chispas ahora salen del centro del objeto.
- Cofres: cuerpo base sin anillo + placa de cerradura por llave (locks_ch1.png) con la figura del arco de su llave. Por conectar.
- Cofres y llaves del Cap. 1 conectados (hoja `chest_forest_sheet.png` cortada): `Chest_ch1.png`, `front_chest_ch1.png`, `Keys/key_<id>.png` (raiz, cascada, cripta, santuario), `Decorations/locks/lock_<id>.png`. `Chest.style` ("ch1") elige el arte por capítulo. La placa de la llave se ve en el cofre y se desvanece al abrir; las llaves con arte propio ya no se tiñen (`KeyDB.tint`). Probado con 4 cofres sueltos; falta ver la llave levantada y abrir un cofre en el juego.
- Cofres del Cap.1 rehechos: un solo tipo de premio por cofre, 7 vasijas (antes 14), esencias fuera de cofres normales. Tabla en docs/COFRES_CAP1.md. Los nichos del Agua quedan con 30 monedas de reserva hasta decidir las piezas clave (punto 13). Pendiente: probar jugando.
- Enemigos en salas oscuras: ya no pierden toda la penumbra; `Room.ENEMY_SHADE` = 0.45 (`Room.enemy_color`; subir para oscurecerlos más, bajar para aclararlos). Hazards (picos) siguen sin oscurecerse. Planta carnívora (sustituye a la mandrágora) → prompt en docs/PIXELLAB_PLANTA_CARNIVORA.md; hongo de esporas reservado para las Cuevas.
- Gota de agua fuera de contexto → se reemplaza por rana de río (docs/PIXELLAB_RANA.md). Orden de arte pendiente: planta carnívora, rana, (hoja de cofres ya hecha).
- Planta carnívora conectada (scripts/enemy_plant.gd, scenes/enemy_plant.tscn, hoja en art/Enemies/Forest/CarnivorousPlant/): fija, aviso + mordisco + descanso; reemplazó las 13 mandrágoras de A2, A3, D1–D5 (editando solo la escena del enemigo). Probada solo viéndola en D3; falta jugar el mordisco, daño y balance (son fijas: pueden hacer falta menos o más). El script de la mandrágora sigue en el proyecto por si se quiere volver.
- Rana de río conectada (scripts/enemy_frog.gd, scenes/enemy_frog.tscn, hoja art/Enemies/Forest/RiverFrog/): patrulla a saltos, aviso y escupe agua; reemplazó a las gotas de C2, D2, D4, E1, E3 (el script enemy_water sigue por si acaso). Planta: ya usa la hoja v2 con mejor idle (se quitó el vaivén por código, SWAY/BREATH = 0). Probada solo viéndola cargar en E1; falta ver saltos, escupitajo y daño.
- Rana: salto rehecho (agacharse -> despegar -> cima -> caer -> aterrizar, un cuadro por fase según la física; salto más corto, descansa 0.5-1.3 s entre saltos). Escena de prueba: tools/_preview/frog_test.tscn.
- Arreglos: (1) Enemy._play arranca animaciones en bucle detenidas (el idle de la planta nunca corría); (2) hojas de rana y planta con 2 px de margen transparente por celda (CELL 52 y 68) porque el contorno copiaba píxeles de la celda de arriba (manchas negras); originales en tools/_preview/*_raw.png; (3) planta sin knockback ni push; (4) rana con squash/stretch en agacharse, despegar, caer y aterrizar.
- Pasto programado: las plataformas móviles/elevadores (moving_platform.gd) estaban en z 2 y el pasto del suelo (z 5) se dibujaba sobre su cara cuando quedaban a ras del suelo. Ahora z 6. Herramienta de revisión: tools/_preview/room_snap.tscn (fotografía todas las salas).
- A3: las plataformas chicas usaban un trozo 2x2 de "Most Cave" (colisión sólida que no coincidía con el dibujo). Nuevo terreno de islas: art/Tiles/Forest/nuevo/Island Grass.png (80x32, fuente 4 del forest_tileset): cols 0-2 = isla de 3+ (izq/centro/der), cols 3-4 = isla de 2; fila 0 pasto con colisión one-way, fila 1 roca colgante. Copias de respaldo en tools/_preview/*.bak_antes_islas.
- Planta y rana: aviso sonoro (mandrake_dig al abrir la boca, enemy_shoot_water al escupir).
- Reparto de enemigos (21 dic): B2 -1 avispa y 1 rata→planta; B3 -1 avispa; C1 y C4 1 rata→rana; C2 -1 avispa; D1 -1 planta; D3 -1 planta y 1 planta→rana; D5 -1 planta; E2 sin enemigos (presupuesto 0); E3 -1 avispa; E1 +lobo; E4 +sátiro, avispa y lobo (antes vacía). Plantas 13→10, ratas 22→18, ranas 6→9. Pendiente: A2 (hecha a mano) pasa su presupuesto (4/3) y B1 (2/1). Respaldos en tools/_preview/bak_reparto/.
- Cofres: 41→36; map_build marca los nichos de reserva (ArcaNicho con coin:30) como "chest_later": se dibujan semitransparentes y no cuentan en el progreso (29).
- UI (21 dic): menú de pausa dentro de un panel con el marco dorado del mapa (nueva clase UiFrame, scripts/ui_frame.gd, reutilizable); HUD con placas oscuras detrás de monedas/esencias, números a tamaño 10 y ranura de objeto apagada cuando está vacía.
- Erek: contorno oscuro de 1 px como los enemigos (se lee en salas oscuras) y parpadeo de invulnerabilidad semitransparente (antes desaparecía).
- Pruebas del creador (21 dic):
  - Flechas del suelo hundidas: Pickup._snap_to_ground ahora sube primero si quedó dentro de la roca (A1 salía 32 px abajo).
  - Vasija de vida: la barra de vida crece 12 px por vasija (antes no se notaba nada); monedas se corren a la derecha.
  - Poción en la ranura del HUD: ya no se aplasta (cabe en 18x18 con su proporción).
  - ARCO NUEVO: mantener ataque = tensar (0.7 s) y apuntar con arriba/abajo (nueva acción move_up: W, flecha arriba, cruceta, stick); guía de puntos (scripts/aim_guide.gd). La flecha tiene gravedad (240), gira con su vuelo, se CLAVA en suelo/pared y se recoge pasando encima (+1); desaparece a los 25 s. Mientras se tensa no se salta (W también es saltar). Respaldos: tools/_preview/arrow.gd.bak, player.gd.bak_arco.
  - Planta: tocarla siempre daña; mordida larga (se estira 45% desde la base, alcance 58, aviso desde 90 px).
  - Enemigos que se trababan al saltarlos: Enemy.face_player() con zona muerta de 10 px; el sátiro espera si Erek está encima.
  - Gólem: invoca ranas en vez de gotas; pies hundidos 5 px (el pie de atrás del dibujo está más alto); el círculo alquímico va en el mundo delante de las montañas del Santuario (antes en el cielo, tapado).
- Planta (22 dic): ataque de cuello largo de Pixellab (plant_attack_longneck.png, 8 cuadros 160x64) recortado con margen a plant_attack_longneck_sheet.png (164x68); quitado el estirón por código. Alcance ~100 px (melee 100), aviso desde 104 px, daño en cuadros 3-5. Probado en tools/_preview/plant_test.tscn: el cuello llega a Erek y lo golpea.
- Planta: versión intermedia del ataque (cuadros 0,1,2,2,3,6,7 a 9 fps; alcance ~68 px, aviso desde 72 px, daño en índices 4-5).
- Planta: aviso antes de morder (estado WINDUP 0.45 s): se echa para atrás (cuadro 1 del ataque), pulsa en rojo cada vez más rápido, tiembla 1 px y cruje (mandrake_dig). Golpearla durante el aviso la interrumpe.
- Arco (22 dic, sustituye al tiro con gravedad del 21 dic): la flecha vuela RECTA y solo cae al acabarse su alcance (toque rápido 364 px, carga completa 560; velocidad 300–460). Toque = siempre al frente; mantener más de 0.15 s = apuntar (`aim_hold_time`). La guía es recta y se corta donde chocaría (usa `Arrow.trace`, la misma función que la flecha).
  - Clavado exacto con rayo: solo la punta dentro (`DEPTH` 4 px, recortada del dibujo). Atraviesa las plataformas de un solo sentido salvo por arriba, sigue a las móviles y cae si se quita lo que la sostenía (plataforma que cae, reja que se abre).
  - Dianas: la flecha regresa al carcaj; la zona de golpe ahora cubre el símbolo pintado (antes quedaba fuera).
  - Probado en `tools/_preview/arrow_test.tscn` y en el terreno de A1. Dianas de C5, D1 y E5: comprobado por cálculo que hay tiro libre; falta jugarlas. D1 solo se alcanza apuntando y se puede desde el suelo; E5 (3 dianas en 5 s) puede haber quedado fácil. Respaldos: `tools/_preview/*.gd.bak_recta`.
  - Idea para después: flecha de Tierra pesada, con parábola. La skill `puzzles-alchimia` ya trae los números nuevos.
- Ajustes tras probar (22 dic, tarde): flecha más lenta (230–330 px/s, antes 300–460; mismo alcance). En las dianas la flecha ya NO regresa: se clava en el símbolo o en la palanca y se recoge tocándola; si nadie la recoge en 12 s (`target_return_time`) vuelve sola al carcaj. HUD: quitadas las placas oscuras de monedas y esencias. Probado en `arrow_test.tscn`. Pendiente de arte: `docs/PIXELLAB_FLECHAS.md` (paquete de flechas + flecha).
- Arte de flechas conectado (22 dic): hoja `art/Collectibles/arrows_sheet.png` cortada a `art/Collectibles/arrow_bundle.png` (20x26, paquete recogible) y `art/Player/Weapons/arrows/normal_px.png` (22x7, flecha disparada), las dos a escala 1 y nearest. Las flechas de elemento siguen con el arte viejo reducido (`ELEMENT_SCALE`); `Quiver.png` y `arrows/normal.png` quedan sin uso en el código. Visto en el terreno de A1.
- Flechas de elemento nuevas (22 dic): `arrows/elements_sheet.png` (128x64, filas Agua/Tierra/Fuego/Aire x 4 cuadros de 32x16) conectada en `scripts/arrow.gd`, animada a 12 fps (`FLY_FPS`), escala 1. Al clavarse se ocultan la estela y la punta. Vistas las 4 volando y clavadas en `arrow_test.tscn`; falta disparar la de Agua en el juego real. Ya sin uso: `arrows/{normal,water,earth,fire,air}.png` (de un sitio de sprites gratis, licencia sin confirmar) y `Quiver.png`.
- Arte viejo de flechas (5 flechas + `Quiver.png`) movido a `_to_delete/flechas_viejas/` (22 dic); nada del juego lo usa.
- Git (22 dic): `332779f` flechas; el commit siguiente guarda todo lo del 20–21 dic (mapa, HUD, cofres, planta, rana, salas). `_to_delete/` ignorada por Git y Godot. Sin subir a GitHub.
