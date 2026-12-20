# Historial completo de la bitácora (archivo)

Copia íntegra de `docs/BITACORA.md` hasta el 20 dic 2026, guardada sin cambios antes de limpiar la bitácora. Aquí está el detalle de cada sesión; el estado actual y los pendientes están en `docs/BITACORA.md`.

# Bitácora (versión anterior)

Resumen de todo lo hecho hasta ahora (actualizada 2026-12-14). Las entradas nuevas se agregan arriba de la sección "Historial" (más reciente primero; las entradas del 18-nov hacia abajo están en orden aproximado).

## 1. Proyecto y herramientas
- Godot 4.7.2, GDScript, Forward+, Jolt. Metroidvania 2D cozy. Diseño en `docs/GDD.md`.
- Método: paso a paso, probando cada pieza hasta que "se sienta bien". Salas una por una; tiles con cuidado más adelante.
- Se trabaja con el addon Godot AI (MCP). Notas: `script_patch`, `node_set_property` y `scene_save` fallan con el juego corriendo (detenerlo primero). Después de crear scripts con `class_name` correr `filesystem_manage scan`. Errores de parseo intermedios entre patches son normales; importa el diagnóstico del último.
- Render pixel-clean: viewport 640×360, ventana 1280×720, stretch `canvas_items`, aspect `expand`, scale_mode `integer`, filtro nearest, snap de transforms/vértices a píxel, cámara sin smoothing.
- Física: capas 1 mundo, 2 jugador, 3 enemigos, 4 hitbox del jugador, 5 hurtbox de enemigos.
- Localización: CSV `translations/texts.csv` → autoload `Localization`, inglés por defecto, F1 cambia idioma. Fuente Kenney Mini. Hitstop con `Engine.time_scale`.

## 2. Controles
| Acción | Teclado | Gamepad |
|---|---|---|
| Mover | A/D, flechas | stick izq |
| Agacharse/bajar | S, Down | stick abajo |
| Saltar | Espacio, W | A |
| Atacar | J | X |
| Cambiar arma | Tab | RB |
| Interactuar | E | Y |
| Poder elemental | K | B |
| Rueda de elementos | Q (tap = siguiente, mantener = rueda) | LB |
| Elemento directo | 0 (ninguno), 1–4 | — |

## 3. Jugador (`scripts/player.gd`)
- Estados NORMAL, ATTACK, HURT, DEAD. Origen en los pies, sprite 48×36, `Visual` volteado con `scale.x`.
- Salud en medios corazones (6 = 3 corazones), daño 1 = medio corazón, knockback, invulnerabilidad, muerte.
- Espada: hitbox, hitstop, movimiento reducido (0.35) al atacar.
- Arco: animaciones `bow_attack` (suelo) y `bow_attack_air` (aire) con frame de disparo, flecha (`scripts/arrow.gd`, daño 1, velocidad 260). En suelo no se mueve al disparar; en aire gravedad reducida. Poses normales con ambas armas (el arco solo se ve al disparar).
- Cambio de arma con `weapon_swap`; el HUD muestra el icono del arma.
- Interacción con E (`interactable`).
- Nado: `water_zone` (Área2D). Más lento (×0.6), hundimiento suave, brazada, buceo; reusa poses de salto (sin arte de nado aún).
- Oxígeno: 6 burbujas sobre la cabeza (`oxygen_meter.gd`), se gasta con la cabeza bajo el agua, se rellena fuera; al llegar a 0 hace 1 de daño por ahogo. No se gasta con Respiración acuática activa.

## 4. HUD
- Corazones, icono de arma, ranura de ítems (llaves, etc.), monedas/esencias, barra de energía con chip de elemento (`element_energy.gd`), rueda de elementos (`element_wheel.gd`). Todo dibujado con rects para mantener pixeles limpios.

## 5. Elementos y energía (`elemental_power.gd`, `elements.gd`)
- Elementos: Agua (turquesa/azul), Tierra (naranja/magenta), Fuego (rojo/amarillo), Aire (verde azulado/blanco). No se combinan.
- Energía 100, se recarga (14/s tras 0.8 s), no gasta esencias. Golpear recarga 6.
- K = poder principal del elemento activo; los demás poderes son automáticos o al interactuar.
- Armas elementales automáticas: con Agua activa, la espada/flechas se cargan de agua (cuesta 3 y 5 de energía).
- Q tap cicla NINGUNO → elementos desbloqueados. Mantener Q abre la rueda (stick derecho o mouse; centro = ninguno). 0 = ninguno, 1–4 directos.
- Sin elemento: nada elemental funciona (ni Respiración ni Riego); el agua sí te ahoga.

## 6. Poderes de Agua (completos)
- **Chorro de agua** (K, 25 energía): `water_jet.tscn`, empuja sin dañar, apaga antorchas, activa interruptores, riega semillas.
- **Espada/flechas de agua**: empujan y activan props.
- **Respiración acuática**: permite estar bajo el agua sin gastar oxígeno (requiere Agua seleccionada).
- **Riego**: E sobre un punto de riego (20 energía) hace crecer una enredadera con plataforma de una vía (`irrigation_point`, 44 px, 0.9 s).

## 7. Props y nivel de prueba
- `training_dummy`, `hazard` (pinchos), `gate` (`set_open`), `water_switch`, `elemental_torch` (agua apaga, fuego enciende), `water_zone`, `irrigation_point`.
- Interfaz de props: Hurtbox Area2D capa 16 cuyo padre expone `take_damage(amount, from_x)`, `on_element_hit(element, source)`, `push(direction, force)`.
- `scenes/test_level.tscn` (escena principal): piso en y=80, 3 plataformas, 2 dummies, pinchos, 2 puertas, interruptor de agua → puerta 1, antorcha → puerta 2, piscina a la izquierda, punto de riego.

## 8. Valores temporales (revertir antes del juego real)
- `elemental_power.gd`: `water_jet`, `water_breathing`, `irrigation` en true y los 4 elementos en `unlocked` solo para pruebas. Debe empezar vacío y desbloquearse con el Altar de la Chispa (Chorro) y el Gólem (Respiración + Riego).
- Costos de poder (`jet_cost=25`, `irrigation_cost=20`) provisionales.

## 9. Decisiones de diseño
- K es el poder principal; los secundarios son automáticos.
- Esencias solo para mejoras/puertas; energía aparte y recargable. Piezas de puzzle son otro sistema.
- Muerte = reaparecer en el último checkpoint y perder ~25% de monedas (recuperables). Flechas limitadas según GDD.

## 10. Estado actual (2026-11-21) y pendientes
**Hecho:** jugador completo (espada, arco, nado, oxígeno), HUD, poderes de Agua, rueda de elementos, armas elementales (4 colores), 6 enemigos con sprites (Rata, Lobo, Avispa, Sátiro, Mandrágora, Gota), botín, zonas/ritmo de enemigos (`EnemyZones`), patrullas designadas, sistema de salas (`World`/`Room`/`RoomExit`), Terrains + pendientes de 45° + capas traseras, Sector A (A1→A2→A3) rediseñado con props autorales y fondo en capas.
**Pendiente (por prioridad sugerida):**
1. ~~Checkpoints, muerte con penalización y guardado en disco~~ (hecho 2026-11-21).
2. ~~Sistema de cutscenes~~ (hecho 2026-11-21, ver `docs/CUTSCENES.md`); siguiente: menú de inicio (que lance la intro en "Nueva partida") y tutorial.
3. Flechas limitadas (y recarga de energía con flechas).
4. Sector B (Claro Cristalino): B1 cuelga de la cima de A3 (su salida derecha sigue con muro).
5. Revertir valores temporales (sección 8) y atarlos al Altar de la Chispa / Gólem.
6. Efectos de Tierra, Fuego y Aire (poder K y efecto sobre enemigos); hoy solo el Agua tiene chorro y empuja.
7. Arte de nado, usos de las esencias, llaves/pociones (arte en `art/Collectibles`), textos de letreros, `room_title` → Localization.
8. Detalles: masa oscura bajo las laderas de A3; `player.gd` muy grande (dividir); acentos/ñ en Kenney Mini; todo probado con input simulado, falta sentir a mano (gamepad, nado con flechas, zonas de agua solapadas).
**Avisos de trabajo:** A1 fue editada a mano: no regenerar con `sector_a_builder`. Para colocar enemigos en el editor, instanciar `scenes/enemy_*.tscn`, no duplicar uno ya colocado.

## 11. Roadmap
Hecho: sistema de salas, enemigo base (y 6 tipos), botín, tiles/Terrains, sala A1-A3.
Siguiente: ver sección 10 (checkpoints → flechas limitadas → guardado → Sector B).
Después: poderes de Tierra, Fuego y Aire, arte de nado, esencias/coleccionables, diálogos, jefes (Gólem de Agua, mini-jefe del sector D).

## 12. Mapa de archivos
- `scenes/`: world (principal), player, hud, test_level (prueba), enemy_slime/boar/bat/satyr/mandrake/water, arrow, water_jet, props (gate, hazard, torch, switch, water_zone, irrigation_point, training_dummy).
- `rooms/`: a1, a2, a3. `_old_rooms*/`: respaldos de generaciones anteriores.
- `scripts/`: player, elemental_power, elements, element_*, oxygen_meter, hud, arrow, water_jet; world, room, room_exit; enemy + tipos, enemy_shot, enemy_zones, pickup; terrain_tools, terrain_shapes, forest_ground; props; localization.
- `tools/sector_a_builder.gd`: generador de salas (props autorales, fondo, capas traseras).
- `tiles/forest_tileset.tres` (con respaldos `.before_*`), `art/`, `translations/texts.csv`.
- Docs: GDD, BITACORA, ENEMIGOS, MAPA, COMO_CREAR_SALAS, ARTE_PROMPTS, SUBIR_A_GITHUB.

## Historial
### 2026-11-21 · Cutscenes: texto tipo subtítulo de cine
- La caja de pergamino tapaba parte de la imagen. Ahora el texto por defecto es un subtítulo: degradado oscuro suave en el borde (se desvanece hacia la imagen) + texto crema con contorno, centrado y más compacto. La caja anterior sigue disponible cambiando `CutscenePlayer.TEXT_STYLE` a `"box"`.
### 2026-11-21 · Cutscenes: movimiento sin "shake"
- El zoom/paneo moviendo y escalando el `TextureRect` daba saltos: el motor redondea la posición de los nodos a pixeles enteros (`snap_2d_transforms_to_pixel`) y la imagen grande brincaba de pixel en pixel. Ahora el movimiento va **dentro de un shader** (`zoom` y `pan` en UV; el nodo no se mueve) con filtro lineal, y las 6 imágenes de la intro tienen mipmaps. Zoom máximo 1.06 (antes 1.08), 10 s por defecto. Medido: el zoom avanza en pasos continuos y el nodo se queda en posición/escala fijas.
- Si aun así no gusta, quitar `motion` de los planos en `Cutscenes.LIST` (queda solo el fundido).
### 2026-11-21 · Sistema de cutscenes (imágenes fijas con texto)
- Ver `docs/CUTSCENES.md`. `Cutscenes.LIST` (registro por datos) + `CutscenePlayer` (fundido cruzado/negro/corte, movimiento lento tipo Ken Burns, texto con máquina de escribir en caja con el arte de `Dialog Box.png`, saltar manteniendo Esc) + `World.play_cutscene(id, once, save_after)` + `CutsceneTrigger` para las salas. Las cutscenes vistas quedan en `World.flags` (`cutscene_<id>`).
- Intro: las 6 imágenes de `art/Cut Scenes/Intro/` se renombraron a `intro_01_reino.jpg` ... `intro_06_claytor_orbe.jpg` (algunas tenían un "…" en el nombre; se mantuvieron los UID). Orden y textos (`CS_INTRO_01..06`) son un borrador.
- Aprendido: el `Fade` del mundo está en la capa 100 (encima de la cutscene, capa 50): al empezar una cutscene se apaga porque el reproductor ya cubre la pantalla de negro, y al terminar se pone a 1 antes de liberarlo para que no haya corte. Kenney Mini sí trae á é ñ ¿ ¡ (ya se puede quitar de pendientes).
- Probado: intro completa con capturas, avance (1.ª pulsación completa el texto), saltar con Esc, `once`, trigger de sala y reanudación del juego.
### 2026-11-21 · Cámara pixel-perfect y parallax más estable (arregla el "shake")
- Causa: con aspecto `expand` el ancho visible puede ser impar (en la ventana de prueba 745 px). La cámara seguía al jugador con el centro en un entero, así que la esquina de la vista caía en medios pixeles (suelo en `x.5`, jugador en `380.5`) y el redondeo de empates a pixel (`snap_2d_transforms_to_pixel`) era distinto por objeto: temblor de 1 px y fondo que "se recorre raro". En el límite de la sala la cámara se pegaba a un entero + 0.5 y el salto entre ambos modos se notaba.
- `scripts/pixel_camera.gd` (`PixelCamera`, en `Player/Camera2D`): `top_level`, sigue al jugador con `follow_offset` (0,-20) y redondea para que la esquina superior izquierda de la vista siempre sea un pixel entero (también contra los límites, que son enteros). `World._enter_room` llama a `snap_now()` tras aplicar los límites. Medido: 0 cuadros con suelo en posición fraccionaria en A1, A2 y A3.
- Parallax: `motion_scale` de las capas pasó de 0.05/0.12/0.3 a 1/16, 1/8 y 1/4 (potencias de 2) en `a1`, `a2`, `a3` y en `tools/sector_a_builder.gd`; con la esquina entera las capas avanzan en pasos regulares.
- Nota: el `Camera2D` ya no hereda la posición del jugador (`top_level`); el desfase vertical se controla con `follow_offset`.
### 2026-11-21 · Paso 1: checkpoints, muerte con penalización y guardado en disco
- `scripts/save_game.gd` (`SaveGame`, estático): JSON en `user://save.json` (escribe a `.tmp` y renombra). `World.save_game()` / `World._apply_save()` guardan sala y checkpoint, monedas, esencias, `max_health`, enemigos vencidos, salas visitadas, bolsa perdida y `flags`.
- `scripts/checkpoint.gd` + `scenes/checkpoint.tscn` (`Checkpoint`): es una **reliquia** (decisión: reliquia azul = Agua, el primer elemento; la amarilla/Aire queda decorativa). Apagada se ve gris; al activarla se enciende con brillo y chispas (`relic_texture`, `glow_color` configurables para otros elementos). E cerca: cura, lo marca como último y guarda ("Progreso guardado"). `checkpoint_id` único por sala. Colocados: A2 `altar` (440,275; sustituye a la `BlueReliquia_9` decorativa) y A3 `mirador` (920,213). Se coloca con los pies en el suelo; para uno nuevo, instanciar la escena en la sala.
- Muerte: `Player.auto_respawn` (true en escenas de prueba, `World` lo pone en false). Al morir pierde 25 % de las monedas (`World.LOSS_FRACTION`); quedan en una bolsa (`scripts/lost_coins.gd`, `LostCoins`) donde murió, que se recoge caminando encima y no desaparece. Una muerte nueva con monedas reemplaza la bolsa vieja; sin monedas que perder, la vieja se queda. Fundido, reaparece en el último checkpoint (sin checkpoint: entrada de `start_room`), vida y oxígeno al máximo. Los enemigos vencidos siguen vencidos.
- `World.start_mode` (`AUTO`/`NEW`/`CONTINUE`, estático): el menú de inicio lo fijará antes de cargar el mundo. Mientras no haya menú, `AUTO` continúa si hay guardado. Mayús+Retroceso (solo debug) borra el guardado y reinicia.
- `World.flags` + `set_flag(key, valor)` / `get_flag(key, default)`: marcas de progreso guardadas en disco (para cutscenes vistas, tutorial, etc.). `World.show_toast(texto)` para avisos breves.
- Bugs encontrados al probar: (1) la bolsa se recogía sola al reaparecer porque el motor aún tenía al jugador en el sitio de la muerte: la bolsa se activa 0.6 s después de nacer; (2) al cargar directo en A2 el jugador tocaba la salida izquierda con su posición vieja y saltaba a A1: `World._changing` bloquea las salidas hasta que el jugador está colocado.
- Probado con game_eval: checkpoint guarda el JSON esperado, continuar carga sala/monedas/checkpoint, morir lejos deja 75 de 100 monedas y reaparece en el altar, la bolsa (25) aparece en el lugar y se recupera.
- Pendiente: guardar poderes/elementos desbloqueados (cuando se reviertan los valores temporales), guardar arma actual, pantalla de muerte opcional, arte real del checkpoint, textos de `COINS_RECOVERED` en otros idiomas.
### 2026-11-21 · Rediseño de A1/A2/A3 (salas tranquilas y compuestas a mano)
- Pedido: menos plataformas/repetición, salas únicas y con detalle profesional.
- `tools/sector_a_builder.gd`: nuevo sistema de **props autorales** (`props` en cada spec): `{f|tree+c, x, l (b/m/f), tint, flip, row, dy}`. Recorta cada sprite a su rect opaco y lo ancla por la base al suelo. Capas: `Props_b` (z -4, árboles lejanos teñidos), `Props_m` (z -1), `Props_f` (z 3, plantas pequeñas al frente). Árboles salen de `Trees TileSet.png` (filas willow_s/willow_l/round_m/round_l/pine_s/pine_l, 4 colores).
- **A1 Claro de entrada**: sendero casi plano bajo sauces, cartel, cerco, tronco, farol y roca elemental al fondo; 2 islas pequeñas con plantas. Ratas + Gota.
- **A2 Altar del bosque**: santuario central (2 reliquias, roca elemental vacía, faroles) entre coníferas rojas/moradas; 2 islas. Sátiro, Mandrágora, Avispa, Lobo.
- **A3 La ladera**: 6 terrazas amplias de 3 tiles, sin plataformas, un árbol distinto por terraza y un mirador arriba.
- Respaldo de las salas anteriores: `_old_rooms2/` (y `_old_rooms/`).
- Ajuste posterior: decoración reducida a ~10 props por sala (un árbol protagonista + 1-2 hitos); el relleno de suelo ahora baja 10 filas bajo la sala para que el borde rocoso inferior no se vea.
- Ajuste: se quitaron las plataformas flotantes de A1–A3 y la decoración se agrupó en rincones con sentido (entrada con cartel y cerco, arboleda, santuario de salida/altar); sin árboles de fondo, porque ya hay background.
### 2026-11-19 · A1 rehecha desde cero (prueba de estilo)
- Problema visto en las salas viejas: cielo en degradado plano sin fondo en capas (el arte `art/Background/Forest/BG01.png` no se usaba), suelo como franja delgada sobre un vacío oscuro liso, terreno casi plano y decoración suelta.
- `tools/sector_a_builder.gd`: nuevo spec `"bg": true` → `_build_background()` crea un `ParallaxBackground` (capas: nubes con desvanecido hacia abajo, colinas BG01 lejanas más claras y colinas BG01 cercanas; `motion_scale.y = 0`, repetición horizontal de 400 px).
- A1 (80x24, base 20): camino plano → loma de 4 tiles con pendientes de 45° → hondonada con 2 plataformas finas (Small Grass) → subida con un escalón hasta la salida; salida más alta que la entrada. Props: cartel y cerco, árboles lejanos tintados en capa `b`, sauce en la loma, tronco, flores, faroles y roca elemental. Enemigos: Rata x21, Rata x40, Gota x68.
- Nota: el perfil de `TerrainShapes` empieza en x=-2 (OVERSCAN) y los tramos deben sumar cols+4 para cubrir hasta la salida.
- Props asentados: `_build_props` ahora comprueba que haya suelo plano (misma altura y sin tiles de pendiente) bajo todo el ancho del prop (solo el tronco en árboles) y, si no, lo mueve hasta 6 tiles al lugar válido más cercano sin solaparse con otros props; si no hay, avisa con `push_warning`. Antes los props en pendientes o bordes de escalón flotaban de un lado.
- Feedback del usuario aplicado: (1) se quitó el arbusto chico (`smallBush`) de A1; (2) enemigos trabados en el suelo: en `enemy.gd` `floor_max_angle = 50°` (las pendientes de 45° exactos contaban como pared) y `floor_snap_length = 10` (0 en voladores); `ground_ahead()` ahora lanza el rayo desde 12 px arriba de los pies (antes arrancaba dentro del tile en las subidas y el enemigo daba media vuelta). Probado 100 s simulados a 4x con un monitor: ningún enemigo se queda quieto más que su pausa de patrulla ni cambia de altura; (3) plataformas flotantes: ahora hay una meseta de roca que nace del suelo de la hondonada (R3/F3/D3) y encima dos plataformas finas en escalera (filas 17 y 15). El salto del jugador llega a ~3.5 tiles (320²/2/900 px).
- Los eval de `editor_manage game_eval` se abortan a los 8 s: para pruebas largas, agregar un nodo monitor con `GDScript.new()` + `set_script` y leerlo después.
### 2026-11-19 · A2 y A3 rehechas + capas de terreno traseras + acabado de pendientes
- **A1 la editó el usuario a mano: NO volver a correr el generador sobre A1** (copia en `_old_rooms3/a1_user_edit.tscn`). Comparando su A1 con la generada se vio qué hizo: bajo cada diagonal de pendiente, 2 filas debajo de ella, puso una pieza de roca que sigue la diagonal: atlas (8,4) bajo las bajadas y (11,4) bajo las subidas (el resto de diferencias eran solo variantes al azar de los tiles planos).
- `TerrainTools._place_underside` automatiza ese acabado para todo lo que se pinte con `paint()`.
- **Capas traseras** (`back` y `platforms_back` en el spec): TileMapLayers `GroundBack`, `GrassTipsBack`, `PlatformsBack` con z=-3 y tinte `BACK_TINT`, para que los salientes se vean detrás del suelo. `GroundBack` NO tiene colisión (primer intento con colisión creó paredes sólidas y los enemigos nacían dentro y se hundían); en su lugar `BackLedges` (StaticBody2D de una vía) pone colisión solo sobre la superficie de cada saliente: se sube saltando desde abajo y se pasa por delante. Probado: salto desde la terraza (y=496) aterriza en el saliente (y=464). `PlatformsBack` usa tiles de Small Grass (ya son de una vía).
- Fondo: la última capa de colinas lleva un `ColorRect` de relleno por debajo (en salas altas se veía el degradado del cielo abajo).
- **A2** (80x24): entrada baja → dos pasos a la meseta del altar (fila 17) con un risco trasero en dos escalones donde están las reliquias y la roca elemental → dos arenas de combate (filas 19 y 21) con un saliente trasero y una plataforma → subida de 4 hasta la salida. Enemigos: Mandrágora x22, Sátiro x36, Avispa x45 (aire), Lobo x62.
- **A3** (64x40): ladera de la fila 35 a la 13 alternando pendientes de 45° y escalones de 2 tiles, con salientes traseros y 2 plataformas traseras por terraza y un mirador arriba. Enemigos: Sátiro x13, Mandrágora x27, Avispa x34 (aire), Lobo x60.
- Enemigos: `ground_ahead` ahora llega 28 px bajo los pies (la colisión de las pendientes está ~5 px abajo; con 14 px el enemigo no bajaba pendientes y se quedaba parado en el borde). Probado en A3: el Sátiro persigue bajando la pendiente; ningún enemigo se hunde en el suelo.
- Lección: no poner enemigos ni props dentro de tiles con colisión; los bloques traseros no deben ser sólidos.
- Pendiente: la masa oscura bajo las laderas de A3 es muy grande (el tile no tiene textura de relleno).
### 2026-11-19 · Enemigos por zonas y ritmo
- Petición: demasiados enemigos, que no se sienta atacado todo el tiempo; que haya secciones (más adentro del bosque, enemigos distintos) y flow.
- `scripts/enemy_zones.gd` (`EnemyZones`): `SECTORS` (A-E, profundidad y tipos permitidos según el GDD), `ROOMS` (sector + presupuesto por sala; Lobo y Sátiro cuentan doble), reglas: separación mínima 20 tiles entre enemigos, 12 tiles de entradas/salidas, máx. 1 volador. `check()` devuelve los problemas; el generador y `World._enter_room` (solo builds de depuración) los muestran con `push_warning`. Guía de diseño en `docs/ENEMIGOS.md`.
- Sector A ahora: A1 = 1 enemigo (Rata en la loma; se quitaron Rata2 y Gota a mano en `a1.tscn`, sin regenerarla), A2 = 2 (Mandrágora que guarda el altar + Rata en la arena baja), A3 = 2 (Rata en la terraza media + Mandrágora cerca de la cima). Antes: 3 + 4 + 4 = 11; ahora 5. Sin Lobo/Sátiro/Avispa/Gota en A (llegan en B-D).
- Probado: las tres salas pasan `check_room` sin problemas y un caso malo genera los avisos esperados.
- Ajuste 2026-11-20 (1 por sala era poco): presupuestos A1 = 2, A2 = 3, A3 = 3 (8 en total, antes 11 al inicio y 5 tras el primer recorte); `MIN_GAP` 16 y `MIN_FROM_SPAWN` 10. A1: Rata x21 y Rata x47 (la segunda se duplicó a mano en `a1.tscn`, sin regenerar). A2: Mandrágora x26 (altar), Rata x44 (arena baja), Rata x62 (tramo final). A3: Rata x14, Mandrágora x30, Rata x48.
- Bug de la "planta enterrada flotando en una plataforma": en A3 la planta rosa, las flores rojas y la mandrágora enterrada quedaban justo delante de la plataforma trasera. El generador ahora evita las "zonas bajo plataformas traseras" (hasta 5 tiles sobre el suelo): los props se reubican o se omiten, y un enemigo ahí produce un aviso en `zone_problems`.
### 2026-11-20 · Zonas de patrulla + colisionador del jugador
- **Patrulla designada** (`enemy.gd`): `patrol_radius` (px, defecto 56 = ±3.5 tiles desde donde se coloca el enemigo; 0 = sin límite; en el spec del generador, `"range"` en tiles). `patrol_should_turn()` da la vuelta en pared, borde, límite de la zona y **al empezar una pendiente o escalón** (la patrulla es siempre en plano, caminar inclinado se veía raro); si algo lo saca de su zona (persecución, golpe) regresa a casa antes de seguir. Lo usan Rata, Lobo, Sátiro y Gota en su estado de patrulla; la persecución sí puede cruzar pendientes. `ground_y_ahead()` devuelve la altura del suelo adelante. Probado a 4x: ratas de A1 y A3 se quedan dentro de su radio y `y` constante.
- **Jugador se veía a través del tile**: el sprite mide ~25 px de ancho (cuerpo denso x -5..+8, capa hasta -12/-15, frente hasta +12) pero el colisionador era de 8 px, así que ~8 px del sprite quedaban dentro del muro. Ahora el colisionador es de **14x28** (`scenes/player.tscn`); sigue cabiendo en huecos de 1 tile (16 px). Probado con un bot (corre a la derecha y salta al topar): A1 llega a la salida y A3 sube hasta la cima sin atascarse, igual que antes. Queda un solo borde de ~5 px (la punta de la nariz/mano) que puede rozar el muro.
### 2026-11-20 · Rata con sprite doble en A1 + notas para reutilizar en otros capítulos
- **Bug**: la `Rat2` de A1 se hizo duplicando `Rat1` desde el editor; como los enemigos son `@tool` y construyen su cuerpo por código, el duplicado guardó en `a1.tscn` los hijos creados en ejecución (`_CollisionShape2D_…`, `_Node2D_…`, `_AnimatedSprite2D_…`, `Hurtbox`, `Contact`, `_Label_…`) y al jugar se construía otro cuerpo encima: sprite y colisiones dobles. Se reemplazó por una instancia limpia de `enemy_slime.tscn` (respaldo del archivo anterior en `_old_rooms3/a1_before_rat_fix.tscn`). Verificado: Rat1 y Rat2 tienen cada uno 1 sprite y los mismos 5 hijos.
- **Prevención**: `Enemy._build_body()` descarta cualquier hijo guardado en la escena antes de construir el cuerpo (las escenas de enemigos no traen hijos propios). Aun así, para colocar un enemigo nuevo en el editor: instanciar la escena (`scenes/enemy_*.tscn`), no duplicar uno ya colocado.
- **Para los capítulos siguientes** (enemigos y tiles distintos), lo reutilizable es data, no código:
  - Enemigos nuevos: un script que extienda `Enemy` (`_setup`, `_make_frames`, `_think`; en patrulla usar `patrol_should_turn()`), su escena en `scenes/`, su clave en `SectorABuilder.ENEMY_SCENES` y su tipo en `EnemyZones.SECTORS[...].kinds` (más `TOUGH` si es duro).
  - Zonas/ritmo: capítulos o sectores nuevos = nuevas entradas en `EnemyZones.SECTORS` y `EnemyZones.ROOMS` (presupuesto por sala); reglas en `docs/ENEMIGOS.md`.
  - Tiles nuevos: cada spec del generador acepta `"tileset": "res://tiles/<capitulo>_tileset.tres"` (por defecto el del bosque). `TerrainTools` asume el atlas del bosque (Terrain Set modo Match Sides, pendientes de 45° en (8..11, 2..5), roca en (2..3, 4..5)); un tileset con otro atlas necesita su propio mapa de piezas en `TerrainTools` (o una copia por capítulo).
  - Fondo: `SectorABuilder._build_background` y `BG_DIR` (colinas/nubes del bosque); cambiar la lista de capas por las del capítulo.
  - Salas con capas traseras: `back` / `platforms_back` en el spec (ver arriba); las salas editadas a mano NO se regeneran.
- Respaldo de la A1 anterior: `_old_rooms3/a1.tscn`. A2 y A3 NO se regeneraron (siguen como estaban). Si el estilo gusta, se aplica `"bg": true` y el mismo enfoque a A2/A3.
- Pendiente de decidir: el relleno oscuro bajo el pasto es del arte del tile (Main Grass).
### 2026-11-18 · Salas rehechas con casi nada de pendientes + enemigos que no reaparecen
- Petición: menos tiles inclinados, más escalones/plataformas, menos enemigos, y "vida única" (interpretado como: un enemigo vencido NO reaparece al volver a la sala; si se refería a otra cosa, ajustar).
- `tools/sector_a_builder.gd` regenerado (sobrescribió a1/a2/a3, incluidas las ediciones manuales del usuario en A1/A2; copia anterior en `_old_rooms/`, con `.gdignore` para que Godot no la escanee). Nuevo spec `enemies: [{k, x, row?, air?}]` (k = Rat, Wolf, Wasp, Satyr, Mandrake, Gota) que los coloca en el nodo `Enemies` con nombres únicos (Rat1, Rat2...).
- A1 (80x24): escalones de 1 tile, una colina corta de pendiente (2 tiles) y 9 islas + 1 pilar. Enemigos 3: Rata (x21), Gota (x47), Rata (x66).
- A2 (80x24): escalones hasta una arena elevada, bajada escalonada, una colina de pendiente corta, 11 islas y 3 pilares bajos. Enemigos 4: Sátiro (x27), Mandrágora (x43), Avispa (x36, en el aire), Lobo (x66).
- A3 (64x40): escalera de acantilados de 2-3 tiles (sin pendientes) con 6 islas como ruta alterna. Enemigos 4: Sátiro (x24), Mandrágora (x39), Avispa (x46), Lobo en la cima (x62).
- Verificado con un bot (camina y salta): atraviesa A1 y A2 hasta la salida y sube A3 hasta arriba; capturas de las tres salas revisadas.
- `World.defeated` (sala -> nombres de enemigos vencidos) + `_track_enemies()`: al entrar a una sala se quitan los vencidos y se anotan los que mueren. Vive mientras dure la partida (aún no se guarda en disco).
- Nota: A3 quedó como una escalera grande y lisa; falta variedad (más islas, entrantes) cuando se decore.

### 2026-11-18 · Botín de enemigos + enemigos en las salas
**Botín (`scripts/pickup.gd`, `Pickup`)**
- Al morir, cada enemigo tira los dados (`Enemy._drop_loot`, en diferido porque la muerte puede venir de una señal de colisión). Exports del grupo "Botín": `drop_chance`, `drop_count` (mín-máx), y pesos `drop_weight_coin / food / essence`.
- Tipos: **moneda** (bronce 1 con 70 %, plata 5 con 25 %, oro 10 con 5 %), **comida** (manzana cura 2 medios corazones, plátano 1; no se recoge con la vida llena, se queda en el suelo) y **esencia** (azul/verde/roja/amarilla = Agua/Tierra/Fuego/Aire, índice = `Elements.Type`).
- Comportamiento: salta al aparecer, rebota una vez, flota, monedas y esencias se atraen al jugador a 42 px, desaparecen a los 14 s (parpadean los últimos 3). Tamaño en el mundo 0.6 del icono (`WORLD_SCALE`).
- Jugador: `coins`, `essence_counts[4]`, `add_coins`, `add_essence`, `essences_total`, `heal(medios_corazones)`, señales `coins_changed` y `essences_changed`; el HUD se conecta solo (contadores de monedas y esencias de la derecha). El jugador persiste entre salas, así que la cartera también.
- Tablas por tipo (prob. / reparto moneda-comida-esencia): rata 55 % (8/1/1), avispa 45 % (5/1/4), lobo 90 % x2-3 (5/3/2), sátiro 85 % x2-3 (5/2/3), mandrágora 70 % (3/3/4), gota 60 % (3/1/6).
- Probado: soltó 5 objetos, el jugador cobró monedas y esencias y se curó de 2 a 6.
- Pendiente: usos de las esencias (energía de elemento, tienda...), llaves y pociones (arte listo en `art/Collectibles`), guardar la cartera.

**Enemigos en las salas** (nodo `Enemies` en cada sala; posiciones = pies, medidas con rayos sobre tramos planos)
- A1 (suave): Rata (432,240), Rata (1096,304), Gota (832,272), Avispa (640,240).
- A2 (combate): Rata (232,304), Sátiro (472,240), Mandrágora (744,272), Gota (824,240), Lobo (1096,304), Avispa (576,250).
- A3 (subida): Rata (352,448), Sátiro (288,496), Mandrágora (600,352), Gota (656,304), Avispa (700,270), Lobo (928,176 en la cima).
- Verificado: todos aterrizan sobre el suelo. Las salas se instancian de nuevo al entrar, así que los enemigos reaparecen cada vez (persistencia de estado entre salas sigue pendiente).

### 2026-11-18 · Armas elementales con los 4 elementos
- Bug: solo el Agua se aplicaba a la espada y las flechas (`ElementalPower.WEAPON_ELEMENTS = [WATER]`); con Tierra, Fuego o Aire las flechas salían normales aunque el elemento estuviera activo. Ahora los 4 elementos tiñen la espada y las flechas con su color, gastan energía (3 por golpe, 5 por flecha) y activan lo que reacciona (`on_element_hit`: p. ej. Fuego enciende la antorcha, Agua la apaga). Verificado: las flechas de los 4 elementos salen con `element` y color correctos.
- **Decisión del usuario: se define más adelante, según avance el desarrollo** (ideas sin comprometer: Fuego daño extra/quemadura, Tierra aturdimiento, Aire empuje/levantar). Pendiente: el efecto propio de Tierra/Fuego/Aire sobre los enemigos (hoy solo el Agua empuja); el chorro de poder (K) solo existe para Agua.

### 2026-11-18 · Enemigos base + terreno de Sector A (sesión larga)
**Enemigos (técnica base)**
- `scripts/enemy.gd` (`Enemy`, extiende CharacterBody2D): crea solo cuerpo, `Hurtbox` (capa 16, lo que golpean espada y flechas) y zona `Contact` (máscara 2, daña con `take_hit(x, contact_damage)`). Mismo contrato que `TrainingDummy`: `take_damage(amount, from_x)` y `push(dir, force)`. Los tipos sobreescriben `_setup()` (datos: tamaño/color/vida, se llama ANTES de construir el cuerpo) y `_think(delta)` (IA). Ayudas: `dx_to_player()`, `ground_ahead()`, `_stun`, destello al golpe, señal `died`. Por ahora son polígonos de color (sin arte).
- `EnemySlime` (limo): patrulla, da la vuelta en pared o borde. 2 vida, 1 medio corazón.
- `EnemyBoar` (jabalí): patrulla; si ve al jugador al frente (130 px, mismo nivel) avisa 0.5 s parpadeando rojo, embiste 0.7 s y se aturde 0.9 s (ventana para golpearlo). 3 vida, daño 2. Un golpe lo saca de la embestida.
- `EnemyBat` (murciélago): vuela sin gravedad, flota en su origen, pica hacia donde estabas al detectarte (110 px) y vuelve; 1 vida.
- Escenas `scenes/enemy_slime|boar|bat.tscn`, colocadas en `scenes/test_level.tscn` (x 560 / 820 / 700, a la derecha). Probado con un runner: patrullas, estados del jabalí y del murciélago, daño al jugador y muerte.
- **Sprites** (`art/Enemies/Forest/`): Limo→**Rata** (hoja `Rat/rat-Sheet.png`, celdas 42x22), Jabalí→**Lobo** (`Wolf/werewolf-*`), Murciélago→**Avispa** (`Wasp/*`). Las clases conservan los nombres viejos (EnemySlime/Boar/Bat). Las animaciones se arman por código (`Enemy.add_files_anim` / `add_sheet_anim`) en `_make_frames()`; si un tipo no devuelve frames se dibuja la caja de color. `sprite_faces` indica hacia dónde mira el dibujo original (todos miran a la izquierda).
- **Animación de muerte**: al morir se reproduce `die`, el cuerpo deja de colisionar con el jugador pero cae al suelo, y luego se desvanece y se libera.
- **Pisotón**: export `stompable` (+ `stomp_bounce` 260, `stomp_bounce_held` 360 manteniendo salto). Rata y avispa se pisan: mueren y llaman a `Player.bounce(force, force_held)` (nuevo en `player.gd`). El lobo NO se pisa (daña también desde arriba). La detección usa el historial de 6 cuadros de la Y del jugador, porque el contacto del Area2D llega con 1-2 cuadros de retraso y el jugador cae rápido; un golpe de lado nunca cuenta como pisotón. Probado: rata muerta, rebote de -260.
- **Ajustes de animación**: rata = fila 1 de la hoja para caminar (fila 0 quieta, fila 3 golpe, fila 5 aplastada para morir). Avispa: patrulla de lado a lado (±45 px de su origen) con la animación `move`, picada con `attack`; antes cambiaba de dirección cada cuadro por el vaivén y se veía mal. Lobo: nuevo estado ATTACK, un zarpazo cuando el jugador está a menos de 36 px (animación `attack` de 7 cuadros: 0-2 preparación con el brazo atrás, 3-5 garra activa con daño 2 y pequeño impulso adelante, enfriamiento 0.9 s). Funciona desde patrulla y también a mitad de la embestida. Probado: ATTACK→RECOVER→PATROL y daño al jugador.
- **Pausas de patrulla**: `Enemy.patrol_paused(delta)` (grupo Patrulla: `patrol_walk_time` 2.5-4.5 s, `patrol_pause_time` 0.8-1.6 s, al azar). Rata, lobo y avispa se detienen en idle y luego siguen; si ven al jugador durante la pausa reaccionan igual.
- **Avispa tras la picada**: nuevo estado PAUSE: se queda quieta en idle `recover_time` (1 s) antes de volver a patrullar; es la ventana para golpearla. Un golpe la manda directo a RETURN.
- **Tres enemigos más** (en `test_level`; los 6 enemigos están juntos a la IZQUIERDA del jugador, después del estanque: Rata x=-400, Sátiro -500, Mandrágora -600, Gota -690, Lobo -790, Avispa -880; a la derecha las compuertas Gate1/Gate2 bloquean el paso):
  - `EnemySatyr`: guerrero de 4 vida. Patrulla; si te ve (130 px al frente o <40 px) te persigue (78 px/s), se detiene en bordes/paredes, y cerca (34 px) tajo con espada: levanta (cuadros 0-2) y corta (3-4, daño 2). Pierde el interés a 190 px o si cambias de nivel. No pisable.
  - `EnemyMandrake`: emboscadora. Enterrada (se ve un brote, sin daño ni colisión) hasta que te acercas a 60 px; sale (`show`), persigue y ataca con raíces (cuadros 4-5, daño 1); si estás lejos 2 s se vuelve a enterrar. Pisable.
  - `EnemyWater` (Gota de agua) + `EnemyShot`: patrulla lento; si te ve al frente (150 px) se prepara y dispara una gota (`EnemyShot.spawn`, 120 px/s, daño 1, se rompe en paredes). Pisable. Su dibujo mira a la derecha (`sprite_faces = 1`). La fila 0 de la hoja se usó como caminar (sin confirmar).
- Base: helpers `build_melee(reach, h)` / `melee_tick(active, dmg)` / `melee_off()` para golpes cuerpo a cuerpo; `death_puff` (por defecto NO, el usuario prefirió el fade out): si se activa, al terminar su animación de muerte aparece la nube de estrellas `art/Enemies/Forest/enemy-deadth.png` (6 cuadros de 40x41) y el enemigo se libera. Arreglo: no consultar `get_overlapping_bodies` con monitoring apagado (error en consola).
- Enemigos con `@tool`: se ven en el editor al colocarlos (sin IA).
- Sprites aún sin usar: Sátiro (`Satyr/`), Mandrágora (`Plant/`, tiene run/jump/attack/show) y elemento de agua (`Mini Element/`, hoja 640x320 de celdas 64x64 + proyectil). Pendientes de convertir en tipos.
- Pendiente: drops (monedas), reaparición por sala y estado entre salas.

**Terreno y salas**
- Terrains nuevos en `forest_tileset.tres`: "Small Grass" (plataformas finas one-way, fila 2) y "Pilar" (columnas). `TerrainTools`: rocas bajo pendientes, capas de pasto frontal (`GrassFront` con shader, z 2) y `Platforms` (z 2).
- A1/A2/A3 rehechas solo con tiles (sin decoración); A1/A2 luego editadas por el usuario: no regenerar.
- Colisión de pendientes bajada 5 px y suelos completos con tope en -3; jugador con `_snap_on_slope`, `_stick_to_slope`/`_grounded()`, cuerpo 8x28 y `floor_snap_length` 18: subir y bajar pendientes ya es suave.
- one_way de Small Grass restaurado en disco: reiniciar Godot (Cmd+Q, No guardar) antes de guardar el TileSet.

### TileSet rehecho por el usuario (video de terrains): modo Match Corners
- El usuario siguió el video sbv35boXqac (Match Corners, pintar por dentro de cada tile) y rehizo el Terrain Set en modo 1 con las 36 piezas del marco. Se conserva ese diseño. Copia previa a mis arreglos: `tiles/forest_tileset.tres.user_corners_v2`.
- Arreglos aplicados: (0,4) y (0,5) no tenían `terrain = 0` (hueco en la pared izquierda); las 12 piezas del anillo con sombra (cols 1/4 filas 3-6 y (2,3),(3,3),(2,6),(3,6)) tienen `probability = 0.0` para que el pincel no las reparta al azar: las coloca `TerrainTools.shade` / `ForestGround`.
- Verificado en juego: bloque con hueco, escalera, L y la galería con pendientes cierran bien en modo Corners.
- Pendiente del lado del usuario: reiniciar Godot (Cmd+Q, No guardar) para que cargue el TileSet del disco; mientras tanto su copia en memoria es la anterior a estos arreglos.

### ForestGround: acabado automático al pintar en el editor
- `scripts/forest_ground.gd` (`ForestGround`, @tool, extiende TileMapLayer): revisa la capa cada 0.25 s en el editor y, si cambió, aplica `TerrainTools.shade` + `rebuild_tips` sobre la capa hermana `GrassTips`. Verificado pintando con tilemap_manage: las sombras se colocan solas.
- La señal `changed` NO se dispara en el editor al pintar con las herramientas; por eso se usa polling por firma.
- Lienzo de pintado: `rooms/_autoshade_test.tscn` (Ground = ForestGround + GrassTips, TileSet forest). Para otras escenas: TileMapLayer + este script.
- Piezas fuera del Terrain por diseño: anillo con sombra (cols 1/4, filas 3/6; las coloca `shade`) y pendientes de 45° (script/bloques 2x2).

### Relleno con sombra + script de acabado
- El anillo interior del atlas (cols 1 y 4, filas 3 y 6) son piezas de relleno con sombra de borde; Terrain no puede ubicarlas, así que `TerrainTools.shade(ground)` las coloca según los vecinos de borde (se llama dentro de `paint`).
- Para pintado a mano: `tools/shade_terrain.gd` (EditorScript, Archivo > Ejecutar) aplica `shade` y reconstruye `GrassTips`.
- Importante: `project_run` con autosave=true pisó el TileSet con la copia en memoria del editor; usar `autosave:false`. Para recargar un TileSet cambiado por fuera hay que reiniciar Godot (`editor_manage quit` no guarda).

### Terrain en modo Match Sides (arregla el pintado a mano)
- El Terrain Set pasó de "Corners and Sides" a **Match Sides** (`terrain_set_0/mode = 2`): como el atlas no trae esquinas interiores, el modo con esquinas dejaba huecos y cortes al pintar con el pincel. Con 4 lados no hace falta ningún parche. Copia anterior: `tiles/forest_tileset.tres.before_sides`.
- Roles (bits de lados con terreno): TL cap (0,2); T (1-4,2); TR cap (5,2); L (0,3..6); R (5,3..6); BL (0,7); B (1-4,7); BR (5,7); relleno (2-3,4-5).
- `TerrainTools.LEGACY_FIXES = false` (fix_step_feet ya no se usa). Se mantiene la limpieza de relleno bajo pendientes.
- Las pendientes (8,2)/(9,2)/(9,3)/(8,3) y (10,2)/(11,2)/(10,3)/(11,3) NO son Terrain: se colocan con `TerrainTools`/`TerrainShapes` (o a mano en bloques 2x2).

### Galería de terrenos y generador de formas
- `scripts/terrain_shapes.gd` (`TerrainShapes`): perfiles por segmentos (flat, up, down, rise, drop, gap) → `profile()` / `paint_profile()`. Pendientes con `len` par.
- `rooms/terrain_gallery.tscn`: 17 formas (escaleras, colinas, valles 4/8, rampa 12, zigzag, meseta, torre, fosos, cañón…) + 6 islas flotantes. Se regenera con `TerrainShapes.build_gallery(ground, tips)`.
- TileSet: creados tiles (9,2) y (10,2) (piezas puente, sin colisión); quitado el Terrain de las piezas de arte de columnas 6-13 (contaminaban el relleno). Copias: `forest_tileset.tres.before_bridges`, `.before_strip`, `.user_backup`.
- `TerrainTools`: relleno interior en toda la capa (celdas con 4 vecinos sólidos), porque el atlas no trae esquinas internas.
- Godot se cerró una vez al abrir con patrones guardados en el TileSet: no usar `TileSet.add_pattern`.

### Terrain corregido + pendientes de 45°
- El TileSet editado a mano había perdido `terrain = 0` (centro) y los bits de borde; se reaplicaron los roles (copia en `tiles/forest_tileset.tres.user_backup`). Se sacaron del Terrain las piezas raras/columna 6.
- Pendientes: tiles (8,2)/(9,3) bajan a la derecha y (11,2)/(10,3) suben; rellenos oscuros del atlas ahora con colisión. `TerrainTools.paint(ground, tips, cells, slopes)` con `slopes=[{x,y,len,dir}]` (dir 1 baja a la derecha, -1 sube); `_fill_under_slopes` evita paredes sueltas bajo la pendiente.
- Player: auto-escalón de 6 px (`_try_step_up`) para el desnivel suelo/pendiente.

### 2026-11-18 · Sistema de salas conectadas (Sector A)
- Nuevo `scenes/world.tscn` (escena principal): sala actual + jugador y HUD persistentes + cielo en degradado + fundido. `World.change_room(id, spawn)`; `World.ROOMS` registra las salas.
- `Room` (límites de cámara, spawns, muros invisibles sin salida) y `RoomExit` (franja en el borde, enum `ExitSide`; no se puede llamar `Side`, choca con el enum global de Godot).
- `tools/sector_a_builder.gd` genera `rooms/a1`, `a2`, `a3` (terreno con `TerrainTools`, decoración automática solo sobre tramos planos, dummies, spawns y salidas). A1→A2→A3 y el regreso probados cruzando los bordes.
- La escena de prueba vieja sigue en `scenes/test_level.tscn` (no es la principal).
- Docs: `docs/COMO_CREAR_SALAS.md` reescrita al sistema real; `docs/MAPA.md` con el mapa de conexiones.
- Pendiente: pendientes diagonales y cuevas (pieza en V de Main Grass, colisión diagonal), fondo en capas (lo aporta el usuario), plataformas finas con Small Grass, checkpoints y reaparición por sala, enemigo base, estado entre salas (monedas, enemigos), B1.
### 2026-11-18 · A1 descartada: se rehace con Terrains (autotile)
- Se armó `rooms/a1.tscn` colocando tiles a mano por código (cols 1-4 al azar, caps, paredes). No gustó: terreno plano y repetitivo, pasto mal puesto y decoración mal colocada. Se borró A1 (está en la papelera) y `test_level` vuelve a ser la escena principal.
- Se conserva `scripts/room.gd` (`Room`: límites de cámara y muros invisibles) y `tiles/forest_tileset.tres` (atlas + colisión, SIN terrains todavía).
- Aprendido del video "Simple Auto-Tile in Godot 4.4" (Mostly Mad Productions): TileSet con Physics Layer (colisión por tile) + Terrain Set con un Terrain, pintar los bits de vecindad en cada tile y luego pintar el mapa con Terrains en modo Connect; así Godot elige solo bordes y esquinas. Filtro de textura en Nearest para pixel art.
- Hecho: `tiles/forest_tileset.tres` ahora tiene el Terrain Set 0 (modo Match Corners and Sides) con el terreno "Ground". Main Grass: fila 2 = borde superior y esquinas, cols 0 y 5 filas 3-6 = paredes, fila 7 = borde inferior, interior solo cols 2-3 filas 4-5 (y 2-3 filas 3 y 6 con probabilidad 0.12 como parches de roca). Cols 1 y 4 NO están en el terrain (hacían rayas). Se configuró por script con `editor_manage game_eval` (API `TileData.set_terrain_peering_bit`) y se guardó con `ResourceSaver.save`.
- Prueba: `rooms/terrain_test.tscn` (60x24 tiles) pintada con `TileMapLayer.set_cells_terrain_connect(cells, 0, 0)`; las puntas de pasto (fila 1) van en la capa GrassTips (z 1) sobre cada tile de fila 2. Los escalones, paredes, bordes inferiores y bloques flotantes (2 y 4 de grosor) salen con bordes correctos solos.
- Ajuste: se quitaron los parches de roca del relleno (tiles 2-3 filas 3 y 6 salieron del terrain). El atlas NO tiene esquinas interiores: al pie de un escalón Godot ponía borde derecho + pared izquierda y quedaba una grieta oscura. Se arregló con `scripts/terrain_tools.gd` (`TerrainTools.paint(ground, tips, celdas)`): pinta con Terrains, luego `fix_step_feet` convierte el pie en borde plano y da pared de roca a la masa alta, y `rebuild_tips` repone las puntas de pasto. Probado subiendo y bajando escalones en `rooms/terrain_test.tscn`.
- Siguiente: plataformas finas con Small Grass (segundo terrain) y rehacer A1 con `TerrainTools`
- Notas del atlas Main Grass: fila 2 = borde con pasto; fila 1 = solo puntas de pasto (2 px, sin colisión); fila 3 = roca bajo el pasto; filas 4-5 = relleno oscuro; fila 6 = roca del fondo; fila 7 = borde inferior; la pieza en V (cols 8-11) no se usó.
- `docs/COMO_CREAR_SALAS.md` describe un sistema de salas por datos (`rooms/*.gd`) que NO es el real; las salas son escenas.
### 2026-11-18 · Agua completa y base de elementos
- Poderes de Agua, rueda, opción sin elemento, props de prueba, HUD ajustado.
### 2026-11-17 · Arco y render
- Arco con animaciones, cambio de arma, icono en HUD, render pixel-clean.
### Antes · Base
- Movimiento, espada, vida/daño, HUD inicial, localización.

## Menú principal (2026-11-21)
- `scenes/main_menu.tscn` + `scripts/main_menu.gd` (`MainMenu`) es ahora la escena principal (F6 sigue corriendo `world.tscn`).
- Fondo = `intro_01_reino.jpg` con zoom lento (shader de `CutscenePlayer`). Título ALCHIMIA, subtítulo y fila de botones: Continuar (solo si hay partida), Iniciar juego, Opciones (idioma, pantalla completa guardada en `user://settings.cfg`), Salir. Esc/cancelar vuelve atrás.
- Iniciar juego (con confirmación si hay partida) lanza la intro desde el mismo fondo (`from_menu`, `start_zoom`) sin corte y luego carga el mundo con `World.start_mode = NEW` y `new_game_flags = {cutscene_intro: true}`.
- `Localization` no estaba registrado como autoload: ahora sí.
- Textos nuevos en texts.csv: TITLE_*, MENU_*.
- Siguiente: menú de pausa.

## Menú de pausa (2026-11-21)
- `scripts/pause_menu.gd` (`PauseMenu`, CanvasLayer 60, process_mode ALWAYS), creado por `World._ready`. Esc / Start lo abre y cierra; pausa el árbol.
- Opciones: Reanudar, Opciones (idioma, pantalla completa), Volver al título (fundido, sin guardar), Salir.
- `World.can_pause()` lo bloquea durante cargas, transiciones, cutscenes y muerte.
- Textos nuevos: PAUSE_TITLE, MENU_RESUME, MENU_TO_TITLE.
- Siguiente: tutorial en A1/A2.

## Tutorial: avisos con glifos de entrada (2026-11-21)
- `scripts/input_glyphs.gd` (`InputGlyphs`): `format("Salta: {jump}")` cambia `{accion}` por la tecla o el botón real según el último dispositivo usado (teclado o mando; `World._input` lo sigue).
- `scripts/tutorial_hint.gd` (`TutorialHint`, @tool Area2D): zona con `text_key` y `size`; mientras el jugador está dentro, `World.show_hint` pone el texto arriba (capa 30).
- A1: Mover, Saltar, Espada, Arco (cambiar arma). A2: descansar en la reliquia (`interact`). Textos TUT_* en texts.csv.
- Arreglado: `element_wheel` (Q, LB) y `weapon_swap` (Tab, RB) usaban índices de mando de Godot 3 (4 y 5); ahora 9 y 10.
- Pendiente del tutorial: revertir valores temporales de `elemental_power.gd`, flechas limitadas con recarga.

## Valores temporales revertidos (2026-11-21)
- `elemental_power.gd`: `unlocked` empieza vacío y `water_jet`, `water_breathing`, `irrigation` en false. El jugador arranca sin elementos ni poderes.
- Depuración: la tecla U (solo builds de debug) llama `debug_unlock_all()`: los 4 elementos y los poderes de agua.
- Sin elementos no hay forma de desbloquearlos todavía: falta el Altar de la Chispa (Sector B) y el Gólem. Los poderes/elementos tampoco se guardan en disco aún.
- Siguiente: flechas limitadas con recarga de energía.

## Flechas limitadas (2026-11-21)
- Diseño: la energía es solo para los elementos; las flechas son un recurso aparte. Empiezas con 10 (máximo 10, sube con mejoras de la futura tienda).
- `Player`: `arrows`, `max_arrows`, `add_arrows()`, `ensure_min_arrows()` (mínimo `REST_ARROWS` = 5), `spend_coins(n)` (para la tienda), señales `arrows_changed` y `arrows_empty`. Sin flechas el arco no dispara y el contador parpadea en rojo. El Chorro de agua (poder del Agua en el slot del arco) no gasta flechas.
- `Pickup.Kind.ARROW`: flechas sueltas; con `persistent` quedan fijas en la sala (A1 una pila cerca del aviso del arco, A2 dos). Los enemigos sueltan 2 flechas con 12% (`Enemy.ARROW_DROP_CHANCE`). Con el carcaj lleno no se recogen.
- HUD: contador `n/máx` en el icono del arma, solo con el arco equipado.
- Checkpoint y reaparecer rellenan hasta 5 flechas como mínimo. Se guardan `arrows` y `max_arrows` en disco.
- Probado: disparar gasta, a 0 no dispara y emite `arrows_empty`, recoger suma. SIN probar: relleno/guardado en checkpoint (evité sobrescribir tu guardado real).
- La tienda del castillo (flechas, pociones, mejoras con monedas) queda pendiente; ya existe `Player.spend_coins`.

### Arreglo flechas recogibles (2026-11-21)
- Las flechas fijas colocadas a mano caían bajo el mundo (una estaba sobre un hueco): ahora, con `persistent`, buscan el suelo bajo ellas con un rayo al nacer (espera 3 cuadros de física) y se asientan. Todo `Pickup` que cae por debajo de y=4000 se elimina.
- Con el carcaj lleno la flecha ya no se imanta hacia el jugador (se quedaba pegada y sin poder recogerse): `_quiver_full()`.

### Arte de flechas por elemento (2026-11-21)
- Nuevos dibujos del usuario en `art/Player/Weapons/{normal,fire,water,earth,air}-arrow.png` (2730x1536, 4-6 MB cada uno). Se dejaron como originales y se generaron versiones de juego recortadas a su contenido y reducidas a 96 px de ancho en `art/Player/Weapons/arrows/{normal,water,earth,fire,air}.png`.
- `Arrow`: usa la textura según `element` (sin elemento = normal), ya no se tiñe con color. `SPRITE_SCALE` 0.22 (~21 px). Colisión 12x4. La flecha recogible del suelo usa `normal.png`.
- Probado con disparos reales: sin elemento -> normal, Agua -> water, Tierra -> earth, Fuego -> fire, Aire -> air; cada disparo gasta 1 flecha y 5 de energía si hay elemento.
- Sugerencia: borrar o mover los originales gigantes fuera del proyecto si no se usan (hacen pesado el repo y se importan en vano).

### Jugador "flotando" en pendientes (2026-11-21)
- Causa: (1) el cuerpo era un rectángulo de 14 px: en una ladera de 45° se apoya en una esquina y el centro queda ~7 px sobre el suelo; (2) el dibujo estaba 3 px hacia delante del centro del cuerpo, así que al mirar cuesta abajo los pies quedaban aún más en el aire (medido: hasta 10 px; cuesta arriba, ~0).
- Arreglo: cuerpo `ConvexPolygonShape2D` con la base achaflanada (4 px de ancho abajo); `Sprite` movido de x=8 a x=5 (pies centrados en el cuerpo); `SwordHitbox` 17 -> 14 y `bow_muzzle.x` 18 -> 15 para conservar la alineación con el dibujo; y `SLOPE_SINK` (3 px): en `_update_animation` el dibujo se hunde hasta 3 px según la inclinación del suelo.
- Medido en una ladera de 45°: espacio entre pies y suelo de 3.5–10.5 px (cuesta abajo) a -2.5..3.5 px, simétrico en ambos sentidos. En plano no cambia nada.

### Ajustes tras probar (2026-11-21)
- `SLOPE_SINK` ya no depende solo de la inclinación: se mide con un rayo el suelo bajo los pies y el dibujo se hunde solo esa distancia (máx. 3 px). En llano y en el borde superior de una cuesta no se hunde (antes la capa/pies se metían bajo el pasto de `GrassFront`). Medido en A2: 2-3 px en la cuesta, 0 arriba.
- Pilas de flechas (`persistent`): estáticas (sin gravedad ni imán, solo esperan a ser recogidas) y con filtro suave. Se ajustan al suelo con un rayo corto desde su posición; una estaba posada sobre un farol de piedra. Posiciones: A1 (580,352), A2 (300,272) y (900,272).

### Drops con rebote y flotando (2026-11-22)
- `Pickup`: al caer rebota hasta 3 veces (`MAX_BOUNCES`, cada rebote con la mitad de velocidad, `BOUNCE_FACTOR` 0.5) y al quedarse quieto sube a flotar 5 px sobre el suelo (`HOVER_HEIGHT`) con el vaivén suave de siempre. Las pilas fijas de las salas no cambian.

### Carcaj en vez de flechas sueltas (2026-11-22)
- Las flechas tiradas (pilas y drops) no se entendían como objeto. Ahora todo recogible de flechas usa un carcaj (`art/Collectibles/Quiver.png`, 26x32, pixel art propio) a escala 0.75, flotando como las monedas. Las pilas fijas conservan su posición pero ya no están "tiradas".
- El arte es un primer borrador generado por código: si tienes uno mejor, reemplaza `Quiver.png`.

### Carcaj: brillo y aviso de "lleno" (2026-11-22)
- Los recogibles de flechas llevan un brillo dorado suave detrás (`Pickup._make_glow`, mezcla aditiva, pulsa) para que se note que son objetos.
- Con el carcaj lleno, al tocar uno sale el aviso "Carcaj lleno" / "Quiver full" arriba (`ARROWS_FULL`, a lo más uno cada 3 s) y el carcaj se queda en el suelo.

### Capa detrás del suelo (2026-11-22)
- `Player.z_index = -1`: el jugador se dibuja detrás de las capas de suelo (`Ground` z 0, `GrassTips` 1, `GrassFront` 2) y delante de los props de fondo (z -1 o menos, por orden en el árbol). Así la parte que se hunde en una cuesta (capa, botas) queda tapada por el terreno en vez de pasar por encima.
- Efecto secundario esperado: enemigos y objetos con z 0 se dibujan sobre el jugador si se solapan. SIN verificar a ojo todavía (la partida del editor estaba en uso); revisar cuestas, bordes y el checkpoint.
- Si no gusta: volver a z_index 0 en `scenes/player.tscn` (y bajar `SLOPE_SINK`).
- Verificado (2026-11-22): tras corregir el .tscn, `Player.z_index` = -1 en juego. Aviso: en archivos `.tscn` los comentarios van con `;`, no con `#`; un `#` hace que Godot ignore la propiedad siguiente en silencio (así se perdió el primer intento).

## Prueba de sprites con IA: Claytor (experimento)
- Hoja original: `art/Characters/Claytor/Claytor Sprite Sheet.png` (2730x1536, conservada).
- Atlas procesado: `claytor_atlas.png` (celdas 144x56; idle 5, attack1-3 6, hurt 4, die 6) + `claytor_frames.tres` (SpriteFrames).
- Preview en `scenes/test_level.tscn` (nodo `ClaytorPreview`, `scripts/claytor_preview.gd`, método `freeze(anim, frame)` para capturas).
- Hallazgos: segmenta limpio, tamaño coherente con Erek (~34 px), efectos (bola de fuego, chispas) sobreviven; NO es rejilla de píxel real (se ve un poco más suave); no trae walk/jump; celdas anchas por los efectos.
- Veredicto: viable para jefe/NPC estático con ataques; para algo con movimiento hay que generar walk/cast aparte.

### Claytor: limpieza (22 nov)
Se borró la hoja vieja y todo lo de la prueba anterior. Solo queda el ataque nuevo (fuego desde el suelo, 10 cuadros):
- `art/Characters/Claytor/claytor_attack_source.png` (original de la IA, fondo verde), `claytor_attack_atlas.png` (10 celdas de 44x49, fondo quitado, escala 0.16), `claytor_frames.tres` (animación `attack2`, 10 fps).
- Preview en bucle en `scenes/test_level.tscn` (`ClaytorPreview`, `scripts/claytor_preview.gd`, `freeze(frame)` para capturas).

### Claytor: ataque v2 (22 nov)
Ataque de fuego rehecho con la IA: 14 cuadros (antes 10), con intermedios del bastón subiendo y bajando. Se quita el fondo verde, cada cuadro se alinea por la cabeza (la IA no los centra igual y el cuerpo temblaba) y los tiempos por cuadro son distintos (carga larga, golpe corto, pico del fuego largo). Celda 42x42, 12 fps, anclaje en (19,40).

## Guardado de poderes, elementos y arma (22 nov)
- `World._build_save()` (separado de `save_game()` para poder probarlo sin escribir el archivo) ahora incluye: `weapon`, `elements` (desbloqueados), `element` (activo) y `powers` (`water_jet`, `water_breathing`, `irrigation`).
- `World._apply_loadout(data)` los restaura al cargar y vuelve a emitir las señales para que el HUD se actualice. Los saves viejos sin esos campos cargan con espada y sin elementos.
- Probado en el juego: ida y vuelta por JSON, save viejo y valores inválidos (se ignoran). No probado con el archivo real en disco ni con un reinicio completo.

## Sector B: sala B1 y Altar de la Chispa (22 nov)
- `rooms/b1.tscn` (80x24, generada con `SectorABuilder.build_only(tree, &"b1")`, que genera una sala sin tocar A1 a A3) y registrada en `World.ROOMS` y `EnemyZones.ROOMS` (sector B, presupuesto 1: una rata). A3 tiene ahora `ExitRight` hacia B1.
- Contenido de B1 (nodos añadidos a mano al .tscn): `AltarChispa` (`scripts/spark_altar.gd`), `Checkpoint` `claro`, `Puzzle/Switch` + `Puzzle/Gate` (compuerta de ~97 px, no se salta) y un aviso `TUT_JET`.
- Altar: con E da `water_jet`, desbloquea y selecciona el elemento Agua, pone la bandera `spark_altar` (se guarda) y guarda la partida. Textos nuevos: ALTAR_PROMPT, ALTAR_JET_GOT, TUT_JET.
- Probado en el juego: altar (`_grant`, sin escribir el save), Chorro que abre la compuerta, ida y vuelta A3 <-> B1.
- Arte provisional: Big Element Rock Not Filled + water_element.png (altar), polígonos (interruptor, compuerta). Falta: arte propio del altar, interruptor y compuerta; la compuerta abierta se queda flotando arriba (conviene que se desvanezca); el estado de la compuerta no se guarda.

## Cambio de diseño: el Agua actúa a través del arma equipada (22 nov)
Decidido con el creador: el Altar de la Chispa da solo la chispa (el elemento completo, con Respiración acuática y Riego, llega al vencer al Gólem), y el Chorro de agua **ya no es un disparo aparte**.
- Con el elemento Agua activado (Q), el ataque del arma equipada es de agua: espada = golpe de agua (cuerpo a cuerpo); arco = flecha de agua. Con el elemento apagado todo es normal. Cuesta energía como antes.
- `ElementalPower.try_weapon_element` no aplica el Agua si falta la chispa (`water_jet`); `use_power` (tecla K) no hace nada con Agua (queda para los otros elementos).
- Código del disparo viejo (`water_jet.gd`, `Player._start_cast`) sigue en el proyecto pero ya no se usa; se puede borrar.
- `scenes/water_switch.tscn`: el área de golpe del interruptor ahora es de 16x34 para que las flechas (salen a la altura del arco) le den.
- Textos nuevos: ALTAR_JET_GOT y TUT_JET hablan de activar el Agua con {element_wheel} y golpear con la espada o una flecha.
- Probado en el juego: espada de agua abre la compuerta, espada normal no; flecha de agua la abre (3 de 3 intentos en la última tanda; hubo una tanda previa que falló), flecha normal no; sin la chispa el Agua no se aplica; K con Agua no dispara ni gasta energía.

## Mandrágora solo en plano + plataformas móviles
- `enemy_mandrake.gd`: solo se entierra en suelo plano (3 puntos a ±10 px con diferencia ≤1 px). Al spawnear se acomoda al plano más cercano; si está lejos de un plano, pasa al estado RETURN y camina hasta uno antes de enterrarse. Ya no queda "flotando" en pendientes.
- `scenes/moving_platform.tscn` + `scripts/moving_platform.gd`: plataforma móvil pintada con los tiles Small Grass del bosque. Los tiles no traen colisión, así que un AnimatableBody2D one-way (hijo) viaja con la capa. Parámetros: width_tiles, travel, speed, pause, start_phase. Verificado en test_level: el jugador viaja encima (posición relativa constante) y está en el suelo.

## Compuerta con tiles
- `gate.gd`: el pilar de relleno se sustituye por el terreno "Pilar" del tileset (columna de piedra con tope de pasto). Nuevo export `height_tiles` (alto en tiles de 16 px); la colisión se ajusta sola. B1 usa `height_tiles = 6` (sin escalar el nodo).

## Capítulo 1 sin chispa (22 nov)
- Decisión del creador: el Agua solo llega al derrotar al Gólem. Se quita el Altar de la Chispa de B1 (el script `spark_altar.gd` queda sin usar).
- `water_switch.gd` tiene `needs_water` (false = palanca): responde a golpe normal vía `on_plain_hit` (player.gd y arrow.gd lo llaman). B1 usa la palanca; verificado en juego que un golpe de espada abre la compuerta.
- Texto del tutorial nuevo `TUT_LEVER`. Plan de 22 salas + arena + 4 secretas en `docs/CAPITULO1_SALAS.md`.

## Herramienta de arte IA: PixelLab (decisión 22 nov)
- El creador usará **PixelLab** (pixellab.ai) para personajes, enemigos, animaciones y tilesets provisionales; luego él limpia. Se conecta al agente con su servidor MCP (`https://api.pixellab.ai/mcp`, cabecera `Authorization: Bearer <token>`), con el token de su cuenta; el token no se pasa por el chat.
- Pendiente: que el creador cree la cuenta y conecte el MCP; después, prueba pequeña (un enemigo o tile) antes de usarlo en serio.

## Capítulo 1: 18 salas generadas (22 nov)
- `tools/chapter1_rooms.gd` (nuevo) con los specs de B2–E5; `SectorABuilder` ahora soporta `objects` (palancas, compuertas, plataformas móviles, checkpoints) y `build_chapter1`. Registradas en `World.ROOMS` y `EnemyZones.ROOMS` (presupuestos por sala). B1 ya tiene salida derecha → B2.
- Todo es borrador para que el creador limpie. No regenerar una sala ya editada a mano.

## Fondo vertical + cámara de vistazo (22 nov)
- `room.gd` (`_fit_background`): el parallax ahora también es vertical (cada capa se mueve en Y a su velocidad horizontal) y el arte se desplaza para que el diseño original valga con la cámara abajo; al subir las capas bajan y el relleno bajo las colinas cubre toda la caída. Se aplica a TODAS las salas sin regenerarlas. Además `scroll_ignore_camera_zoom` para que el fondo no se descuadre con el zoom.
- `scripts/camera_zone.gd` (nuevo, `CameraZone`): zona de vistazo. Al entrar el jugador la cámara se aleja (`zoom_level`, por defecto 0.5, exacto para pixel art) y opcionalmente encuadra un punto (`has_focus` + `focus`); al salir vuelve a 1.0 exacto. Úsala poco, solo donde haga falta informar.
- `pixel_camera.gd`: zoom suave, encuadre a la zona y **enfoque de combate** (con un enemigo a menos de 150 px el encuadre se desplaza hasta 40 px hacia él, sin zoom ni temblor). `World` reinicia la vista al cambiar de sala.
- Verificado en juego: zona de prueba en C1 (zoom 0.5 con fondo intacto, regreso a 1.0 exacto) y desplazamiento de 35 px junto a una rata. No añadí zonas reales a las salas todavía.

## Cámara suave + fondo/terreno sin bordes (22 nov, noche)
- Causa de "el fondo se corta y el terreno tiene un final": la ventana del creador es más alta que 16:9 (modo `expand`), así que la vista es mayor que 640x360 y la sala (384 px de alto) quedaba más baja que la pantalla; además el espejo del parallax (2 copias de 400 px) se quedaba corto en pantallas muy anchas.
- `room.gd`: `_cover_below` pone tierra oscura (#211b26) bajo cada sala (tapa el borde inferior del terreno); `apply_camera_limits` deja el espacio sobrante SIEMPRE abajo (nunca se ve más allá del techo); `_fit_background` usa la altura real de la ventana, se recalcula al redimensionar y el espejo se amplía a 1600 px. Verificado en juego emulando 945x457.
- `pixel_camera.gd` reescrita: seguimiento suave con deslizamiento (X 5, Y 3.5), adelanto hacia donde mira el jugador (36 px), zona muerta vertical (la cámara sigue el nivel del suelo, no los saltos), corre en el paso de física junto al jugador (sin temblor relativo) y mantiene la posición final redondeada al pixel. Valores ajustables en el Inspector de la cámara del jugador.

## Mecánicas de puzzle nuevas + B2 grande (22 nov, noche)
- `WaterSwitch` (palanca): `inverse_targets` (cierra al activarse), `auto_reset_time` (cuenta atrás), alterna salvo `one_shot`. Nuevos: `PressurePlate` (`latch_time`: sigue abierta unos segundos tras soltarla), `Rune` + `SequenceLock` (runas golpeables en un orden; el panel de la cerradura muestra los colores del orden y un error apaga todas). Escenas en `scenes/`. `Gate` admite `is_open` (empieza abierta).
- Builder: `objects` acepta `script` (para `CameraZone`), y convierte `targets`, `inverse_targets`, `order` y `lock` de nombres a NodePath. Helpers en `tools/chapter1_rooms.gd`: `_lever2`, `_plate`, `_rune`, `_lock`, `_zone`.
- **B2 Cruce del Claro rehecha como sala grande (144x54 tiles)**: 4 tramos con puzzles distintos (palanca que alterna, placa con tiempo, elevador + palanca con cuenta atrás, runas en secuencia), 3 enemigos, checkpoint y zona de vistazo en la meseta. Verificado por script: palanca alterna, orden erróneo reinicia, orden correcto abre, la placa mantiene 7 s y se cierra, la palanca temporizada se apaga. Vista de la zona con zoom 0.5 comprobada en pantalla.
- Pendiente: caja empujable; el terreno del generador es una sola superficie por columna (sin cuevas ni techos), así que el relieve multinivel se logra con islas; para algo tipo la referencia de cuevas habría que añadir bloques de terreno sueltos.

## Ajustes tras probar B2 (22 nov, noche)
- **Zona de vistazo suave:** el zoom depende de cuánto te adentras en la zona (`feather` 120 px, con suavizado) además del suavizado en el tiempo; al cruzar el borde no hay salto. B2: zona 520x400.
- **Compuertas más altas:** 8 tiles (128 px) en vez de 5–6; con salto de ~57 px más una pendiente de 16 px aún se podía rozar por encima. Parcheadas B1 y las salas generadas.
- **El Agua solo con el Gólem:** `World._apply_loadout` quita Agua (chispa, respiración, riego y elemento) de cualquier partida guardada sin la marca `golem_defeated`. Esa marca la pondrá la cinemática del jefe. Así las partidas de pruebas con el altar ya no la traen.

## 22 Nov 2026 (noche) — Intentos de arreglar el fondo REVERTIDOS
- Se probaron: parallax cuantizado, zoom con muelle, interpolación de física, SubViewport con scroll sub-píxel y vista amplia con fundido. El usuario los rechazó (peor aspecto) y se revirtió todo a la cámara anterior (`pixel_camera.gd` con zoom por peso de zona, redondeo a píxel; `room.gd` con motion_scale (k,k); sin game_view/shader; sin physics_interpolation).
- Pendiente: pedir al usuario una referencia concreta (video/juego) de cómo quiere que se vea el fondo y el zoom antes de volver a tocar la cámara.
- Referencia del usuario: video "Insignia gameplay" (GogetaSuperx), min 5+. Fondo oscuro y de poco contraste, vista amplia, sin zoom animado visible.
- Aplicado (22:50): `room.gd::_tone_layer` apaga las 3 capas del parallax (nubes 0.55 alfa, copa más oscura, árboles cercanos aún más). Reversible: quitar la llamada `_tone_layer(pl, k)` en `_fit_background`.
- Pendiente (a decisión del usuario): quitar el zoom-out de CameraZone y subir la resolución base (p. ej. 768x432) para ver más escenario sin zoom.
- Zoom-out de CameraZone APAGADO (`PixelCamera.ZONE_ZOOM_ENABLED := false`). La zona "Vistazo" de B2 queda inerte (no tiene `has_focus`). No se subió la resolución base: con ventana de 720 px de alto el escalado entero solo da 2x a 360 de alto; con 432 caería a 1x y todo se vería diminuto. Para ver más escenario hay que diseñar las salas/encuadres (zonas con focus) o usar monitor/ventana mayor.
- Enemigos legibles (22:58): contorno claro de 1 px (`shaders/enemy_outline.gdshader`, color/alfa ajustables con `outline_color`) aplicado a todos los sprites de enemigos desde `enemy.gd` (`_outline_material()`). Para quitarlo: borrar la línea `_sprite.material = ...` en `enemy.gd`.
- Contorno de enemigos REVERTIDO (al usuario no le gustó; shader borrado).
- Barra de vida de enemigos (23:05): `scripts/enemy_health_bar.gd` (class EnemyHealthBar), creada en `enemy.gd::_build_body` como hijo "HealthBar" (no se voltea con el sprite). Rombo oscuro con borde claro y gema roja + barra roja con marcas por punto de vida (si max_health <= 8). Se muestra si el enemigo está herido o el jugador está a < 110 px (`NEAR_DIST`), con fundido; desaparece al morir. La vida mostrada baja suavemente. Ajustes: posición en `enemy.gd` (`-top - 13`), tamaño `BAR_W/BAR_H`.
- Zoom de zona de nuevo ACTIVO pero como corte seco (23:10): `ZONE_ZOOM_ENABLED := true` en `pixel_camera.gd`; al entrar (peso > 0.45) pasa de golpe a `zoom_level` (0.5 en B2) y al salir (peso < 0.15) vuelve de golpe a 1.0, sin animación. Ajustar `ZONE_ENTER`/`ZONE_EXIT`. Para apagarlo: `ZONE_ZOOM_ENABLED := false`.
- Zoom de zona estilo Insignia (23:25): el usuario rechazó el corte seco y mandó un video de referencia (zoom suave ~0.8 s, arranque y frenado graduales). Ahora: transición smoothstep de `ZOOM_TIME := 0.85` s, avanzada en `_process` (frecuencia de pantalla) y SIN redondear la cámara al píxel mientras dura el zoom (el redondeo con zoom fraccionario causaba el shake); al terminar vuelve al redondeo. Medido: 1.0→0.5 en ~0.7 s sin saltos, y de vuelta igual. Diferencia con el video: allá el fondo también escala con el zoom; aquí el fondo conserva su tamaño de pantalla.
- Ajustes tras probar el zoom (23:35): `ZOOM_TIME` 0.85 -> 1.15 s (algo más lento). Las nubes (capa k<0.1) ahora se desvanecen también por ARRIBA (`room.gd::_cloud_material`, reemplaza el shader de cada sala): con zoom-out se veía el borde superior recto del arte.
- Reliquias amarillas quitadas (23 Nov): se borró el decorado "Yellow Reliquia" de `rooms/a2.tscn` y `rooms/b1.tscn` y de las listas de `tools/sector_a_builder.gd`. Los checkpoints azules (Checkpoint, reliquia azul) se mantienen. La reliquia amarilla se reservará para una interacción futura (el sprite `art/Decorations/Yellow Reliquia.png` sigue en el proyecto).
- Encuadre vertical (23 Nov): `follow_offset.y` -20 -> -30 en `pixel_camera.gd`; el jugador queda ~60% de la altura de pantalla (un poco por debajo del centro, más cielo/arriba visible). En salas donde la cámara topa con el límite inferior queda más abajo (hasta ~70%).
- Aviso de cierre en puzles con cuenta atrás (23 Nov): `Gate.warn_close(duration)` hace temblar la compuerta abierta (±1 px y luego ±2 px, cada vez más rápido) los últimos `WARN_TIME := 1.4` s antes de cerrarse. Lo disparan `WaterSwitch` (palanca con `auto_reset_time`) y `PressurePlate` (con `latch_time`) sobre sus `targets`. Probado en B2 (PalancaT → PuertaC): empieza 1.4 s antes, termina en su sitio y cierra bien. Solo avisa si el tiempo total > 1.4 s.

## 23 Nov 2026 — Capítulo 1: salas B3–E5 rehechas como salas grandes
- B3–E5 (17 salas) regeneradas desde `tools/chapter1_rooms.gd` (80–128 tiles de ancho, relieve con islas/pendientes), con puzzles variados: palancas que alternan, con cuenta atrás, placas con tiempo, runas en secuencia (C4, D4), elevadores (B3, D2), compuertas encadenadas (C5), doble puerta placa+palanca (D3, E2). D5 = arena con 2 sátiros; E5 = antesala de la puerta del Gólem. B2 intacta (pendiente de revisión del usuario).
- Persistencia: compuertas y palancas no temporizadas guardan su estado en `world.flags` (`gate:<sala>:<nombre>`, `lever:<sala>:<nombre>`); al volver a una sala siguen como se dejaron (evita quedar atrapado al retroceder). `Gate.set_open(value, persist)`; plate/timer no sobrescriben el estado recordado.
- `Gate.closed_y`: posición cerrada explícita; arregla compuertas generadas abiertas que se cerraban en una y equivocada (B3, C5). Verificado por script.
- Verificado: todas cargan y colocan al jugador en el suelo; lógica de B3, C4 y C5. NO jugadas a mano: la viabilidad de saltos se comprobó solo por geometría.

## 23 Nov 2026 (noche) — Ronda "bosque que se oscurece" (B3–E5)
- **Scripts nuevos** (`scripts/`): `tree_art.gd` (recorta árboles del atlas, brillos), `color_tree.gd` (árbol de color golpeable para `SequenceLock`; sustituye a las runas en C4 y D4), `fruit_tree.gd` (golpéalo y cae fruta que cura; recuerda lo tumbado en `world.flags`), `chest.gd` (cofre con animación de 5 frames; el botín sube desde dentro, tapado por `front_chest`; llaves "silver"/"gold" que se gastan; queda abierto), `element_rock.gd` (roca elemental: E deposita esencias azules, se llena con brillo/luz; abre sus `targets` solo cuando TODAS las rocas de esa puerta están llenas), `lamp.gd` (farol "post"/"hang" con luz y parpadeo), `scenery.gd` (cascada, charco/río animado, puente).
- **Pickup**: nuevos `KEY` (0 plata = Diamond Key, 1 oro = Heart Key; contador en `world.flags["keys:silver|gold"]`) y `POTION` (0 cura 3 corazones, 1 poción máxima +1 corazón). Las esencias de enemigos son siempre azules (`CHAPTER_ESSENCE = 0`).
- **Luz**: `Room.darkness` (0–1) pone un `CanvasModulate` azul-oscuro y `Player.set_lantern()` una linterna cálida; B3 0.18 → E5 0.70 (tabla `DEPTH` en `chapter1_rooms.gd`). Más árboles y más oscuros/violetas entre más profundo (`_trees(cols, depth)`). Lobos, sátiros y ratas ganan ojos brillantes en salas con darkness ≥ 0.25 (`Enemy._add_eyes`).
- **Constructor**: objetos aceptan `snap` (busca columna plana) y `above` (filas sobre el suelo local). `_extras()` en `chapter1_rooms.gd` añade a cada sala faroles, carteles (Tall Sign), frutales, cofres, agua/cascadas/puente y "rutas altas" de islas (`_climb`).
- **Progresión**: B4 = 3 rocas (2 esencias c/u) que abren `PuertaSantuario`; E2 = 3 rocas (3 c/u) abren `PuertaRocas`. Llaves: B3 (plata) → cofre de plata en C1 (da llave de oro) → cofre de oro en D3 (poción máxima). Más llave de plata en C3 alta → cofre de plata en E1.
- Verificado en juego: cofre sin llave abre y suelta llave+esencias, manzano suelta fruta, roca se llena y la puerta espera a las 3, secuencia de árboles de D4. Sin probar a mano: saltos de las escaleras de islas, cofre con llave, llave de oro, ni la poción máxima en HUD.

## 23 Nov 2026 (madrugada) — Ajustes tras revisar: luces, ojos y agua en el terreno
- Ojos brillantes de enemigos QUITADOS (`_add_eyes` borrado de `enemy.gd`).
- Luces más suaves: `TreeArt.soft_glow_texture` (caída suave) en faroles, linterna del jugador, rocas, árboles de color y cofres; menos energía y halo casi imperceptible.
- Agua construida en el terreno: `SectorABuilder` acepta en el spec `basins` (poza excavada en suelo plano: x, w, depth=2) y `falls` (cueva con cascada en un muro vertical: wall = columna de la cima, w = ancho de la poza, size 0-2, top = filas bajo la cima donde empieza el techo). Excava celdas ANTES de pintar el terreno (el Terrain dibuja los bordes), recalcula la superficie y evita decorado en esas zonas. Agua animada = `Scenery` (pool/waterfall/bridge). Definidas en `WATER` de `tools/chapter1_rooms.gd`: pozas en C1, C4 (con puente), D4, E1, E3; cascadas en cuevas de muro en C2 y C3.
- Cascada: remate de roca + cuerpo recortado a la caída, gotas y neblina; cae dentro de la cueva hasta la poza.

## Ambiente nocturno, globos de interacción, río de fondo y cascada oscura
- **Globos de interacción** (`scripts/prompt_bubble.gd`, `PromptBubble`): "!" = se puede interactuar; "?" = falta algo (cofre sin llave, roca sin esencias). Van en una capa propia, así la oscuridad de la sala no los apaga. Sustituyen a las etiquetas "E" de `chest.gd` y `element_rock.gd`.
- **Mini inventario del HUD**: 3 ranuras (`hud.gd`, `_build_item_slots`/`_refresh_items`) que muestran llaves de plata y oro (vertical, con `xN` si hay varias). `World.set_flag` emite `flag_changed`. Reservadas para comida, pociones, etc.
- **Brillos tipo "emission"**: farolas, rocas y árboles de color con halos más anchos y mucho más tenues (lamp halo 0.10, luz 0.4 / escala 2.4; roca 0.04–0.18; árbol de color 0.2).
- **Noche azul-violeta**: `Room._apply_darkness` tiñe a (0.30, 0.30, 0.56); el parallax (que no recibe CanvasModulate) se oscurece en `_tone_layer`, las nubes viran a morado y el cielo (`Sky/Gradient`) se tiñe con `_tint_sky`.
- **Río de fondo**: capa `BGWater` del parallax (`spec.river`, lista `RIVER_ROOMS` en `chapter1_rooms.gd`: b3, c2, c3, c4, d4, e3).
- **Árboles gigantes** (prop `scale`, 1.55) y **adornos de fondo** (arbustos, troncos, rocas, plantas; capa "b") generados por `_trees`.
- **Cascada con cueva oscura** (`Scenery.dark_px`, falls `{"dark": true, "nw": N}`): panel negro-azulado con niebla; nueva en B3 (muro x=26). Las de C2/C3 no se tocaron.
- Salas B3–E5 reconstruidas con estos cambios (B2 sigue intacta).

## Depuración: saltar entre salas
- Solo builds de debug: `]` va a la sala siguiente y `[` a la anterior (orden de `World.ROOMS`, aparece en el spawn "default"). Sirve para revisar cada nivel sin recorrerlo. Otros atajos de debug: `C` intro, `U` desbloquea todo, Mayús+Retroceso borra guardado.

## Terrains de Most Cave + decoración (TileSet `tiles/forest_tileset.tres`)
- Investigación: el Terrain Set usa modo "Match Corners and Sides" (8 vecinos). Cada tile lleva sus bits (lados y esquinas) asignados a un terreno; un bit sin asignar = "no importa". Se configuran por script con `TileData.set_terrain_peering_bit`.
- Unity viejo (`Alchimia Adventure (Official Chapter 1) (2019 )`): no usaba Rule Tiles sino tiles sueltos en una paleta y estos tilemaps: `Foreground` (collider + composite), `Bridge` (collider), `Wall (No Collider)` / `Structs` / `Wall To Be Alpha` (fondo sin collider), `Back Decorations` (orden 1) y `Front Decorations` (orden 2, árboles de `Trees TileSet`). Es la base de las capas nuevas.
- Terrenos del set 0: 0 `Ground (Main Grass)` y 1 `Island (Small Grass)` (con colisión, sin cambios), 2 `Pilar`, y nuevos SIN colisión: 3 `Cave Back` (fondo, bloque 4..9 × 8..13), 4 `Cave Frame` (marco de roca, 8..15 × 2..7; relleno central 10..11 × 4..5), 5 `Cave Ceiling` (techos 6..11 y 12..15 × 0..1), 6 `Cave Platform` (3 plataformas de Most Cave: 4, 6 y 2 tiles de ancho, 2 filas de alto).
- Fuentes de atlas: 0 Main Grass, 1 Small Grass, 2 Pilares, 3 Most Cave (216 tiles), 4 Trees TileSet (739 tiles de 16×16 para decorar pieza por pieza).
- Cómo pintar: pestaña Terrains del panel TileSet → elige el terreno → pinta; bloques mínimos: Cave Back 2×2+, Frame 3×3+, Plataforma 2 de ancho × 2 de alto.
- Backup previo: `tiles/forest_tileset.tres.bak_antes_terrains`.
- Pendiente: capas del generador (quitar `GrassTips`/`GrassFront` y renombrar a Ground / Background / Decor), terrains finos para piezas sueltas (diamante, trozos de borde).

## Patrones de suelo (TileSet → pestaña Patterns)
- El Terrain de Godot solo mira a los 8 vecinos inmediatos, así que no puede saber "qué tan lejos del borde" está un tile. Por eso el bloque de Main Grass pintado con Terrain pierde el anillo interior de sombra del original (tiles (1..4,3..6) del borde interior) y queda plano.
- Solución: 24 patrones guardados en el TileSet, que reproducen el bloque original con sus tiles intermedios: anchos 6, 8, 10, 12, 16, 20 × altos 6, 8, 10, 12. Anillo exterior de roca/pasto + anillo de sombra + núcleo oscuro aleatorio. Uso: pestaña **Patterns** del panel TileMap → elige el tamaño → pinta (un clic estampa el bloque).
- El Terrain `Ground` sigue disponible para formas irregulares; los patrones son para bloques grandes con el acabado original.

## Crash de Godot al abrir el proyecto (diagnóstico)
- Godot 4.7.2 se cerraba ~4 s después de abrir (null deref durante carga de recursos) tras ampliar `tiles/forest_tileset.tres`.
- Para aislar la causa, el TileSet se redujo: se quitaron los 24 `TileMapPattern` y la fuente 4 (Trees TileSet, 739 tiles). Se conservan Most Cave (fuente 3) y los Terrains 0–6.
- Backups: `forest_tileset.tres.bak_antes_terrains` (original), `forest_tileset.tres.bak_con_patrones` (con patrones + Trees).
- Si sigue fallando: restaurar el original y reañadir pieza por pieza (Most Cave → terrains → patrones → Trees).
- Confirmado: con el TileSet reducido Godot abre bien. Culpable = patrones o fuente Trees TileSet. Siguiente prueba: candidato `forest_tileset.tres.cand_patrones` (patrones sin Trees).
- Probando candidato con patrones sin Trees (copia del reducido: forest_tileset.tres.bak_reducido).
- Candidato con patrones: Godot CIERRA al abrir. Revertido al reducido. Culpable = patrones (TileMapPattern).
- Auditoría de terrains (TileSet reducido): Main Grass 36/66 tiles con bits; Small Grass 20/40 con bits (32 con terrain_set); Pilares 6/6; Most Cave 108/216 (el resto son tiles sueltos/decoración).
- Sospecha del crash: en los TileMapPattern generados, el 3er valor de cada celda trae la palabra alta 0xFFFF (alternative_tile=65535); Godot lo lee mal. No verificado.
- Small Grass (terrain 1 Island): filas 3 y 4 (cols 0–5) ahora son "medio" (top+bottom) y la fila 5 es el "fondo" (solo top), igual que cols 6–7. Islas con mínimo 3 de alto. Backup: forest_tileset.tres.bak_antes_bits.
- Main Grass: 12 tiles del borde interior (1..4, 3..6) tienen probability 0.0 → el terrain nunca los pone (por eso al pintar falta el degradado del interior). Sin patrones, solo se puede igualar subiéndoles probability (no es exacto).
- tools/_preview/ contiene capturas temporales ampliadas de los sheets (se pueden borrar).
- Eliminadas las capas GrassTips, GrassFront y GrassTipsBack de las 22 salas (backup en rooms/_bak_grass/, con .gdignore). El generador ya no las guarda; forest_ground.gd solo hace el sombreado interior. Los Terrains del TileSet NO se tocaron.
- TileSet: borrados TODOS los terrains (Terrain Set 0), bits y probabilities. Tiles/colisiones intactos. Backup con terrains: forest_tileset.tres.bak_con_terrains.
## Capas de tiles renombradas (todas las salas)
- ForegroundTile = antes Ground + Platforms (suelo con colisión donde pisa el jugador; las plataformas ya no van delante del jugador).
- BackgroundTile (z -3) = antes BackWall + DecorBack + TileBack + GroundBack + PlatformsBack. Para fondo/cascadas/decoración. Con colisión activada: solo chocan los tiles que tengan polígono de colisión en el TileSet (así "solo algunos" se pueden pisar). En A2/A3 la colisión está desactivada y se mantienen los salientes de una vía (BackLedges); conservan el tinte oscuro.
- FrontgroundTile (z 3, sin colisión) = antes DecorFront. Dibujos delante del jugador.
- Backups: rooms/_bak_capas/ (con .gdignore). tools/sector_a_builder.gd queda como LEGADO (ya no hay terrains).
- A1: el .tscn guardado desde Godot ya no traía TileBack; copia con él en rooms/_bak_grass/a1.tscn.
- gate.gd: columna de pilares ahora con set_cell explícito (fuente 2) en vez de terrain.
- Cofres: z_index -2 en chest.gd para que el jugador se dibuje delante. Cofres en b3 (ArcaPlata, ArcaAlta), b4, c1, c3, d1, d3, e1, e4.
## Controles: teclado / mando, prompts y reasignación
- Íconos de `art/Commands`: keyboard_dark + keyboard_arrows (teclado) y playstation_buttons (DualShock, botones grises). Mandos Xbox/Switch: de momento solo texto (A/B/X/Y); hay sheets xbox/switch en la carpeta para agregarlos después.
- `scripts/input_glyphs.gd` (@tool, estático): dispositivo activo, recortes de las hojas, `action_glyph()`, `action_text()`, `fill_rich()` (texto con íconos en RichTextLabel).
- `scripts/input_manager.gd` (autoload `InputManager`): detecta teclado vs mando por la última entrada (al abrir, mando si hay uno conectado), señal `device_changed`; añade la cruceta al movimiento; reasigna con `set_key` / `set_button` (cambia la tecla principal, intercambia si hay conflicto) y guarda en `user://controls.cfg`; `reset_all()`.
- `scripts/controls_panel.gd`: sección "Controles" (Opciones → Controles, en título y pausa). Clic en una acción → pulsa tecla/botón (Esc cancela). Cambia entre editar Teclado y Mando.
- Interacción: el globo "!" de cofres y rocas muestra al lado la tecla/botón de `interact` (E / Triángulo). Los avisos del tutorial (world.gd) ahora son RichTextLabel con íconos.

## Resumen de la sesión (commit)
- TileSet: terrains y patrones eliminados (los patrones causaban el crash al abrir Godot); quedan 4 fuentes (Main Grass, Small Grass, Pilares, Most Cave) con colisiones intactas.
- Capas de tiles: ForegroundTile / BackgroundTile / FrontgroundTile en las 22 salas; GrassTips/GrassFront eliminadas. Generador `sector_a_builder.gd` marcado como legado.
- Agua detrás del suelo: Z Index -6 en el nodo del agua. Cofres con z -2 (el jugador se dibuja delante).
- Controles: autoload InputManager, íconos de teclado/DualShock, prompts de interacción con ícono, menú Controles con reasignación (ver sección anterior).
- Pendiente: íconos Xbox/Switch, probar con DualShock físico, colisión en tiles de fondo elegidos (Most Cave), probabilidad/degradado del interior de Main Grass, plataformas ya no delante del jugador (revisar).

## Clean up de rooms (aprendido de A1–B1)
- Comparé tus A1/A2/A3/B1 con mis versiones: quitaste bloques sueltos, separaste bloques con huecos y pusiste borde de roca en todos los lados.
- `tools/retile.py` recalcula los tiles de borde de Main Grass (bloque 0–5 × 2–7) según vecinos. Fuera de la room cuenta como aire. Con esa regla tus 4 rooms quedan casi sin cambios (0–3 celdas), así que la regla coincide con la tuya.
- Aplicado a B2–E4 (excepto D3 y E5, que ya estaban bien): 1–3 celdas por room, sobre todo esquinas TR→top. Backups en `rooms/_bak_retile/`.
- Pendiente de diseño (manual): separar bloques con huecos como en B1, y quitar islas sueltas como la de A1.

## Fosos, fondo y río (2026-11-24)
- **KillZone** (`scripts/kill_zone.gd`, class_name KillZone): Area2D que llama `die()` al jugador (layer 0, mask 2). Puesta en B2 bajo el foso (y = rows·16 + 32). Para otros fosos: copiar el nodo o añadir un Area2D con el script y un CollisionShape2D.
- **Fosos y tierra oscura** (`Room._cover_below`): la tierra oscura del fondo ya no tapa los fosos (columnas sin terreno de hasta 12 tiles entre dos columnas con terreno) ni la columna de pared del foso, así la roca baja completa. Probé un fade negro en el foso y no gustó; se quitó.
- **Fondo cercano**: la capa con relleno verde (Layer2_BG01) se escala `BG_NEAR_SCALE = 2.0` (anclada arriba, espejo ajustado) para cubrir hasta abajo sin relleno plano.
- **Río** (`Room._add_river`, `_river_material`): capa de parallax `LayerRiver` entre Layer1_BG01 y Layer2_BG01 con BGWater, shader de corriente lenta, ondulación, brillos y bordes suaves. Constantes `RIVER_Y`, `RIVER_SCALE_Y`. En B3–E5 se reutiliza la capa `Layer3_BGWater` existente; en A1–B2 se crea.
- **Clean up de rooms**: `tools/retile.py` retilea bordes de Main Grass según vecinos (coincide con tu limpieza de A1–B1); aplicado a B2–E4 (1–3 celdas por room). Backups en `rooms/_bak_retile/`.
- Pendiente: capa duplicada `ForegroundTile2` en B2 (idéntica a ForegroundTile); KillZone en otros fosos (B1 y los que hagas); separar bloques/quitar islas a mano en el resto de rooms.

## Bolsa de monedas al morir en un foso
- Problema: si el jugador muere cayendo a un foso, la bolsa de monedas quedaba en el abismo (inalcanzable).
- `Player.last_safe_position` guarda el último punto sobre suelo; `Player.die_falling()` (la usa `KillZone`) marca `death_by_fall`. `World._on_player_died` deja la bolsa ahí cuando la muerte fue por caída. Muertes normales no cambian.

## Decoración a ras del suelo
- La decoración (Sprite2D en Decor/Props_b/m/f) estaba 3–4 px bajo la superficie del suelo. `tools/decor_raise.py` la sube hasta ras del tile (862 sprites en las 22 salas; la que ya estaba a ras no se toca). Backups en `rooms/_bak_decor/`. `tools/decor_check.py` muestra la distribución de alturas por sala.
- B3 `Bushes_13` ahora usa solo el arbusto grande de `Bushes.png` (la imagen trae dos).
- Arbustos: `Bushes.png` trae 2 arbustos; `tools/bushes_split.py` deja cada `Bushes_N` con uno solo (N impar = grande, N par = chico). 77 sprites en B3–E5. Backups en `rooms/_bak_bushes/`.
- **Jugador delante de lo interactivo**: checkpoint, palanca/interruptor, placa, runa, cerradura de secuencia, antorcha, punto de riego, altar de la chispa, piedra elemental, árbol de color y árbol de fruta ahora fijan `z_index = -2` en `_ready` (jugador en -1, como el cofre). Compuertas y plataformas móviles no cambian.

- **Cofre y frutales (ajustes)**: la tapa frontal del cofre y el objeto que sube quedan al mismo z (-2) con orden de nodos cuerpo→objeto→tapa, así el jugador siempre va delante. Frutales: fruta más pequeña (0.4), `drop_chance` 0.6 por golpe, `fruit_look` auto/visible/hidden (auto = por nombre del árbol, estable: unos muestran fruta y otros no, pero todos pueden soltarla al golpearlos). Marca de consistencia: todos los árboles de fruta tienen un destello dorado suave y periódico en la copa; los demás árboles no.
- **Avisos de interacción**: `PromptBubble` ya no dibuja "!" ni "?": muestra solo la tecla/botón (atenuado si falta algo) y texto de la acción junto al glifo de la tecla/botón ("Abrir", "Falta llave de plata", "Depositar esencia", "Falta esencia"); "!" = puedes, "?" = falta algo. Frutal sin fruta: aviso "Este árbol ya no tiene fruta" al seguir golpeándolo. Checkpoint, punto de riego y altar conservan su propio aviso.

## Llaves únicas (KeyDB)
- `scripts/key_db.gd`: catálogo de llaves; cada una abre un solo cofre (`key` del cofre = id). Ids: `raiz`, `cascada`, `cripta` (+ genéricas `silver`/`gold`). Cada llave tiene nombre, tier (arte Diamond/Heart Key), color (tinte de la llave, HUD y brillo del cofre) y pista.
- Botín `key:<id>`; bandera `keys:<id>`; `Pickup.key_id`; el HUD recorre el catálogo.
- Cadena del capítulo 1: B3 (cofre libre) → `raiz` → cofre C1 → `cripta` → cofre de oro D3 (poción máxima). C3 (cofre alto, ruta de islas) → `cascada` → cofre E1.
- (Ver sección Inventario.) Sin arte nuevo: se reutilizan Chest.png y las dos llaves con tinte. Pendiente: NPC de trueque, llave por mini-jefe, pistas (`hint`) para más llaves.

## Inventario (panel) y HUD sin cajas de objetos
- Se quitó el marco `ItemHolder` de 3 ranuras del HUD (las llaves se salían de las cajas). El HUD queda con arma, corazones, energía elemental, monedas y esencias.
- `scripts/inventory_panel.gd` (`InventoryPanel`, hijo del Hud): acción nueva `inventory` (tecla **I**, mando **Select/Back**) abre un panel pausado con lista vertical por secciones (Llaves, Esencias, Cartera), cursor ↑/↓ y descripción a la derecha; Esc/I cierra. Las llaves salen de `KeyDB`.
- Gancho para el futuro: cada ítem puede traer `use` (Callable) y Enter/aceptar llama a `use_selected()` (pociones, comida...). Pendiente: añadir "inventory" a la lista de controles reasignables (`input_manager.gd` / `controls_panel.gd`), icono de ayuda en el HUD y arte propio del panel.
- Punto de retorno antes de este cambio: etiqueta git `pre-inventario` (commit 8a65f83).

## Consumibles equipables (regla única para todo el juego)
- **Interacción con el mundo** (llaves, esencias, objetos de misión): automática, solo se interactúa con el objeto y él consulta/gasta del inventario. Sin equipar.
- **Consumibles del jugador** (pociones, y futura comida/elixires): se guardan en el inventario (`Player.consumables {id: cantidad}`), uno queda **equipado** (`equipped_consumable`, el primero que recoges se equipa solo) y se usa con la acción `use_item` (**Q** / cruceta arriba). No se gasta si no sirve (vida llena → aviso).
- `scripts/consumable_db.gd` (`ConsumableDB`): catálogo (nombre, icono, `heal`, descripción). Añadir uno nuevo = una línea; la mecánica es igual con otro arte.
- Panel de inventario: sección Consumibles; **Aceptar** equipa (marca [E]), **Y / E / interactuar** lo usa ahora.
- HUD: un único slot bajo los corazones con icono y cantidad del consumible equipado (oculto si no hay).
- La poción de vida ya no se bebe al recogerla (se guarda); la poción máxima sigue siendo instantánea; la fruta sigue curando al recogerla.
- Guardado: `consumables` y `equipped` en la partida. Controles: `use_item` e `inventory` añadidos a los reasignables (teclado y mando).

## A3 rediseñada: "Ladera con cueva" (ruta doble)
- Respaldo del A3 anterior: `rooms/_bak_a3/a3.tscn` (git-ignored). Generador: `tools/a3_build.py` (parte del respaldo, `--apply` escribe `rooms/a3.tscn`).
- **Ruta alta**: entrada en la meseta izquierda (fila 25) y 6 terrazas que suben hasta la salida derecha (fila 13); ratas al aire libre; checkpoint "mirador" arriba como antes.
- **Ruta baja (opcional)**: una grieta de 2 tiles (x10-11) cae a una cueva (suelo fila 34) con 2 mandrágoras y un cofre `ArcaCueva` con esencia + corazón. Se vuelve a subir por una chimenea (x34-38) de repisas 2x2 alternadas cada 2 filas, que sale a la ruta alta; esa chimenea también es el cruce de la ruta alta, así que caer en ella lleva a la cueva sin morir (no hay KillZone).
- Props existentes conservan su x y se desplazaron con el desnivel; fondo de cueva en `BackgroundTile`.
- Probado: caída por la grieta aterriza en el suelo de la cueva; caída en la chimenea aterriza en una repisa. Sin probar a mano: recorrido completo y combates en la cueva.
- **A3 decoración ordenada**: árboles, letrero, tronco, rocas y flores se recolocaron a mano sobre cada terraza (base = fila de superficie × 16, sin flotar ni cruzar la grieta/chimenea); la cueva lleva plantas y rocas en el suelo. Nota: `tools/a3_build.py` regenera terreno pero NO conserva esta decoración (reaplicar posiciones si se vuelve a ejecutar).

## A3 v2 (112×48) y ritmo de salas
- A3 pasó de 64×40 a 112×48 con tres momentos: **combate en terrazas** (ratas, grieta a la cueva), **caverna abierta** con 5 piedras flotantes (caer no mata: abajo hay ratas y la cueva con 2 mandrágoras y el cofre de esencia) y **ascenso final** con checkpoint "mirador". Retorno de la caverna por 7 repisas escalonadas. Fondo de cueva aclarado (`BackgroundTile` modulate 1.7/1.8/2.1). Generador actualizado (`tools/a3_build.py`, con decoración incluida).
- Nuevo `docs/RITMO_SALAS.md`: propósito/tipo/tamaño por sala y salas fill. Pendiente: recorrer A3 a mano y ajustar saltos.

## Rediseño de salas B4, C1–C5, D1–D5, E1–E4 (tools/ch1_tail.py)
- El generador viejo (sector_a_builder/chapter1_rooms) quedó obsoleto (sin TileSets); revertido, no usar.
- `tools/ch1_tail.py` reemplaza la segunda mitad del terreno (escalones, colinas, valles), reubica objetos que cuelgan del suelo (props, puertas, plataformas) y añade enemigos (Rat/Wolf/Mandrake/Gota/Satyr) clonando plantillas de otras salas.
- Verificado cargando cada sala en el juego. Avisos de presupuesto de amenaza/MIN_GAP en `EnemyZones` (solo debug): ajustar a mano al acomodar salas.
- A1, A2, B1, B2, B3 no se tocaron. E5 queda tranquila. Ajuste manual pendiente (props/enemigos).

## Propósitos de sala, llaves con regreso y carteles (tools/ch1_purpose.py)
- Cadena de llaves (la llave se gana DESPUÉS del cofre que abre): B3→raíz→C1 (adelante); B4 (llenar las 3 rocas, `reward_key` en ElementRock)→santuario→cofre de A3; E1 (cofre libre)→cascada→cofre alto de C3; D5 (cofre del guardián)→cripta→cofre de oro de D3. Nueva llave "santuario" en KeyDB.
- Fill/descanso con menos enemigos: B4 (solo rata), C3 (2 ratas), E1 (solo gota), E4 (sin enemigos).
- Carteles de pista (TutorialHint, textos HINT_* en texts.csv) en B4, A3, C3, D3, E1, E4. Pendiente: pistas de C5, D4, E2 (hay que verificar su solución antes), jefe real de D5, plataformas móviles/que caen.

## Final del Capítulo 1 jugable (25 nov)
- **Arena del Gólem** (`rooms/golem.tscn`, generada con `tools/golem_build.py` desde e5): E5 tiene ahora salida derecha (tras abrir PuertaGolem con la palanca) → arena; checkpoint `arena_golem`; muro derecho.
- **Gólem** (`scripts/enemy_golem.gd`, `scenes/enemy_golem.tscn`): 30 de vida, 3 fases (>20, <=20, <=10). Camina hacia el jugador, tajo cuerpo a cuerpo y onda de choque al suelo (`shockwave.gd`, se salta); desde la fase 2 hace caer rocas con aviso rojo (`golem_rock.gd`). No se aturde. Al morir: flags `golem_defeated` y `chapter1_done`, desbloquea Agua (chorro, respiración, riego), guarda y avisa "Capítulo 1 completado". Sprite real del jefe: art/Enemies/Forest/Water Boss (ice-golem idle/run/attack/attack2; mira a la izquierda; escala 1.6).
- **Guardián de D5** (`enemy_guardian.gd`): sátiro x1.5 con 14 de vida; al caer entrega la llave Cripta (una vez, flag `guardian:cripta`). Se quitó el cofre provisional y los 4 sátiros sueltos.
- Las "piezas de puzzle" 1 y 2 se descartan: las piedras de E2 se llenan con esencias. Revisado: toda puerta/reja de B4–E5 tiene quien la abra.
- Pendiente: arte real del Gólem y guardián, plataformas que caen en D2, pistas de C5/D4/E2, cutscene de entrada/final, balance con playtest, salas secretas S1–S4.

## Arte de palanca y placa de presión (art/Puzzle)
- Las hojas generadas (`Palanca.jpg` 3 estados, `Placa de presión.jpg` 2 estados, fondo magenta) se recortan con `tools/slice_puzzle_art.py` → `lever_off/mid/on.png` (27×34) y `plate_up/down.png` (33×7, vista lateral), base abajo al centro.
- `water_switch.gd` usa el sprite (off → mid 0.08 s → on); `pressure_plate.gd` alterna up/down. Si faltan los PNG se queda el dibujo provisional. Probado en B1 (palanca abre la compuerta) y C1 (placa se presiona).

## Arte conectado: jefe, guardián, proyectiles
- Golem (art/Enemies/Forest/Water Boss/packed): idle/run/attack/attack2/hurt/die/roar con ANCHOR (52,80); onda de choque (shockwave-00..03), roca con aviso/rotura (rock*, rock_warning*, rock_break*).
- Guardián de D5: frames reales (art/Enemies/Forest/Guardian/packed), sin tinte ni escala; tajo en frames 3–5.
- Gota enemiga: water_shot-00/01 en enemy_shot.gd.
- Todo con fallback a polígonos si faltan los PNG. Probado en juego (golem y guardián sin errores).
- Antorcha (torch_on/off), semilla+enredadera (seed, vine-00..05) y pinchos (spikes_small) conectados en elemental_torch.gd, irrigation_point.gd y hazard.gd; probados instanciándolos (ninguna sala los usa aún).
- Herramienta: tools/sheet_slicer.py y tools/slice_puzzle_art.py.

## Pulido final de capítulo 1
- Fix: Rune usaba `_spr` y chocaba con ColorTree (parse error) → renombrado `_rune_spr`.
- Golem: 24 de vida, onda y rocas de medio corazón, ataques más espaciados, ruge al aparecer.
- B3: PalancaV ya no cierra PuertaA (quita el soft-lock).
- MovingPlatform tiene modo `crumble` (parpadea y cae, vuelve a los 3 s); D2 tiene `Puente1`.
- tools/ch1_hazards.py: pinchos en C1, C2, D3, E3 y antorchas decorativas en C4, D1, E1, E4.
- Pistas nuevas: HINT_C5, HINT_D4, HINT_E2.
- Pendiente: cutscenes de arena/fin (faltan imágenes), salas secretas S1–S4, balance probado a mano.

## Ajuste de enemigos (tools/enemy_tune.py)
Quita enemigos hasta cumplir el presupuesto y la separación de EnemyZones (12 tiles entre enemigos, 10 de la entrada), conservando los más variados/valiosos. No toca A1, A2, B1, B2, B3, D5, E2, E5 ni la arena del Golem. Cambios: a3 8→3, c1 5→4, c2 5→4, d2 5→3, d4 5→4, e3 4→3. Las salas ya no emiten avisos de presupuesto ni de enemigos juntos.

## Polvo del jugador y pasto procedural (prototipo sin arte)
- `scripts/player_dust.gd` (PlayerDust, hijo del Player): partículas dibujadas por código al despegar, aterrizar (según velocidad de caída), derrapar y correr. Los colores salen de los píxeles reales del tile bajo los pies.
- `scripts/grass_layer.gd` (GrassLayer, lo añade `Room._add_grass`): matas de pasto sobre el borde verde del ForegroundTile, con viento, reacción al jugador y flores ocasionales. Se desactiva por sala con `grass_enabled = false`.

## Salas secretas S1 y S4, D4 a 3 runas, pasto vivo (2 dic)
- **Pasto**: ahora cada mata es un resorte amortiguado: se empuja en la dirección en que camina el jugador, rebota un poco y se calma; al aterrizar las matas cercanas se agitan según la fuerza de la caída (`grass_layer.gd`).
- **D4**: Runa4 eliminada; la cerradura pide 3 runas (Runa2, Runa1, Runa3).
- **`scripts/secret_door.gd` (SecretDoor)**: entrada/salida de salas secretas, se usa con E de pie. `style`: trunk/falls/cave/log; `requires = "breathing"` (Respiración acuática); `opens_with` = punto de riego que debe haber crecido. Dibujo provisional por código.
- **S1 Tras la cascada** (`rooms/s1.tscn`): entrada en C3 detrás de la cascada (`S1_Entrada`, requiere Respiración acuática, spawn `from_s1`). Gruta con poza y cofre con mejora de vida (maxpotion).
- **S4 Tronco hueco** (`rooms/s4.tscn`): entrada en B3, boca del tronco caído (`S4_Entrada`), tapada con maleza hasta regar la semilla `S4_Semilla` (spawn `from_s4`). Dos cofres: monedas abajo, esencias arriba.
- Generador: `tools/secret_rooms.py` (sobrescribe s1/s4: no regenerar tras editarlas a mano).
- F6 ahora usa `debug_unlock_all()` (elementos + chorro + respiración + riego).
- Pendiente: S2 (jardín de enredaderas, junto a D2) y S3 (cueva sumergida, junto a E3); arte real de puertas y salas.

## Agua de verdad en las pozas (2 dic)
- Las pozas de `Scenery` (kind "pool") no tenían zona de agua: el jugador las atravesaba "de frente". Ahora crean un `WaterZone` (nada, tiñe de azul por delante del jugador, y sin Respiración acuática gasta el aire: burbujas sobre la cabeza y, a 0, baja la vida de 1 en 1 por segundo). `depth_px` admite pozas más hondas (hasta apilar filas de agua).
- `PlayerDust`: salpicadura al entrar/salir del agua y burbujas que suben mientras nada.
- El pasto ya no crece dentro del agua (`GrassLayer.build(..., waters)`).


## Audio del capítulo 1 (5-7 dic)
- **Sistema**: autoload `AudioManager` (`scripts/audio_manager.gd`): buses Master/Música/Efectos en código, volúmenes en `user://settings.cfg` ([audio]) y en Opciones (menú principal y pausa). `play_sfx(id, volumen_db, variación_de_tono)` con variantes `id_1..id_8` al azar; `play_music(id, fundido, volumen_db)` con fundido cruzado y bucle. Busca primero en `res://audio/sfx/Chapter 1/` y luego en `res://audio/sfx/`; ogg, wav y mp3 (en ese orden). Si falta un archivo no pasa nada. Lista completa en `docs/AUDIO.md`.
- **Efectos elegidos a mano** (todo en `audio/sfx/Chapter 1/`): salto, caída (`land`, no suena dentro del agua), chapuzón (`splash_in` subido de tono) y salida, nado, pasos (pasto y piedra según el tile bajo los pies: fuentes 0 y 1 del tileset = pasto; `step_water` en el agua), espada, golpe, daño y muerte del jugador, flecha, monedas, esencias, llaves, curación, cambio de arma, cofre, checkpoint, palanca, placa, compuerta (`gate_open` / `door_close`), runa, enemigos (`enemy_hurt`, `enemy_die` 1-2, `enemy_slash` al empezar cada golpe cuerpo a cuerpo), Gólem (`golem_roar`, `golem_shockwave`, `golem_hurt` aún sin conectar), menús (`ui_move`, `ui_select`) y `typing`. Varios se generaron con ElevenLabs (conector MCP, modelo `eleven_text_to_sound_v3`). Sin sonido a propósito: `bow_draw`.
- **Volúmenes**: cada llamada a `play_sfx` lleva su ajuste en dB para que todo suene parejo (los pasos van +4, el agua -10/-12, `land` -21..-16, etc.). Si algo se oye desparejo, se corrige ahí (player.gd, enemy.gd, gate.gd...).
- **Música** (`audio/music/`, mp3 de Suno): `main_theme` en el menú y durante la intro; `bosque` en todas las salas; `jefe_golem` en la arena del Gólem. Las salas secretas (s1, s4) no cambian la pista. Volumen de música -6 dB.
- **Cutscene**: el texto aparece más lento (24 letras/s) y suena un tic de teclado cada 2 letras (`typing`).
- **Menús**: `ui_move` no suena justo después de `ui_select` (el foco salta solo al abrir otra pantalla).
- **Flecha**: los objetos del escenario (árbol con fruta, runas) reaccionan pero ya no frenan la flecha; si hay un enemigo detrás, también lo alcanza.
- **Botín**: cada enemigo suelta un solo objeto, moneda o esencia (sin corazones); las flechas solo si no cayó otra cosa.
- **Git**: `audio/all/` (paquetes de origen, licencias sin revisar) y `audio/_descartados/` no se versionan. Conviene crear `audio/CREDITOS.txt` con las licencias de lo que se usa.
- **Pendiente de audio**: pistas de salas secretas, `victoria`, `game_over`, `final_capitulo`; ambientes (viento, cascada, pozas); `golem_hurt` y `golem_die`; quitar el sonido de `enemy_die` del Gólem y darle uno propio.

## Ideas para después
- **El Rey se despide de Erek afuera del castillo**: escena nueva (cutscene o diálogo) antes de empezar la aventura, con el Rey despidiendo a Erek en la entrada del castillo. Sin fecha; anotado para cuando se retome la historia de la intro.
- **Portraits e interacciones con el Gólem**: retrato del Gólem (como los de los personajes) para diálogos antes y después de la pelea. Por definir: cuántas expresiones, dónde aparecen y cómo se muestran.


## Diálogo cinemático del Gólem (7 dic)
- Nuevo sistema de diálogos con retratos: `scripts/dialogues.gd` (registro de retratos y líneas), `scripts/dialogue_scene.gd` (barras negras arriba/abajo que se deslizan, retrato enmarcado, nombre y texto tecleado con sonido `typing`) y `World.play_dialogue(id)` (pausa el juego hasta que acaba; se reproduce una sola vez, flag `dialogue_<id>`).
- Retratos recortados en `art/Portraits/` (`erek_face.png`, `golem_face.png`, este último volteado para mirar a Erek).
- `enemy_golem.gd`: en INTRO espera a que termine el diálogo `golem_intro` y luego ruge y empieza la pelea.
- Textos en `translations/texts.csv` (`DLG_NAME_*`, `DLG_GOLEM_01..06`).
- Pendiente: más diálogos (Claytor, el Rey) reutilizando el mismo sistema.

### Estado al cierre del 7 dic (noche)
- Probado por el usuario: el diálogo previo al Gólem funciona y se ve bien.
- Música cableada: menú, intro, bosque, zona oscura (d1-d5), salas secretas, jefe, victoria, game over.
- Pendiente: `combate` (elegir sala: E4 o D3), `final_capitulo` (falta escena de fin de capítulo), `enemy_shoot`, sonidos de golem_hurt/golem_die, ambientes, `audio/CREDITOS.txt`.
- Ideas: despedida del Rey a Erek afuera del castillo; más diálogos con retratos (Claytor, Rey).

## Gólem: 3 fases y control (7 dic, noche)
- Fases por % de vida (66% y 33%) con repertorio propio: F1 onda + golpe; F2 onda/rocas/embestida; F3 onda doble/lluvia de rocas/embestida veloz. No repite el mismo ataque dos veces seguidas. La embestida deja al Gólem expuesto 1.3 s al final.
- Control de PS: ✕ acepta y ○ cancela en menús (`InputManager._add_menu_pad_defaults`).
- Gólem: el diálogo ahora se dispara cuando Erek se acerca (<420 px), se repite en cada intento (ui_cancel/○ lo salta) y luego empieza la pelea. Salen ratas por los lados (máx. 1 en fase 1, 2 en fases 2-3) que siempre sueltan flechas o corazón (`Enemy.boss_loot`).
- Gólem: tocarlo ya no hace daño; solo sus ataques.
- Fix: `World.play_dialogue` se había perdido de `world.gd` (por eso el diálogo no salía); restaurado.
- Gólem: nuevo ataque SALTO (pasa sobre el jugador y cae del otro lado con dos ondas pequeñas); la embestida y la caída solo dañan con el collider del cuerpo; zona de golpe más pegada al cuerpo; las rocas solo dañan cuando llegan a la altura del jugador (antes dañaban desde que aparecía la sombra).
- Diálogo del Gólem: barras más delgadas (32 arriba / 92 abajo) para no tapar a los personajes; se dispara a 270 px para que el Gólem ya esté en pantalla.
- Diálogos: ya no pausan el juego; Erek (`Player.input_locked`) y el Gólem se quedan quietos en idle. Retratos sin marco.
- Retratos de diálogo: bustos grandes sin fondo (`art/Portraits/erek_bust.png`, `golem_bust.png`, recortados de los originales) apoyados en el borde inferior; barra inferior de 130 px.
- Gólem: el idle ahora se anima durante el diálogo (antes quedaba congelado en el cuadro 0). Retratos un poco más chicos (148 px).
- Gólem: la sala se bloquea mientras vive (muro a la izquierda + World.boss_locked); hurtbox más grande (cubre los brazos); más ratas con 75% de flechas.


## Animaciones nuevas de Erek con Pixellab (8 dic)
- **Nado**: animación `swim` (8 cuadros, `art/Player/swim/`) que se usa cuando `is_swimming()`. Código en `scripts/player_swim.gd`.
- **Combo de espada de 3 golpes** (`scripts/player_combo.gd`, cuadros en `art/Player/swing1..3/`, 12 cuadros de 64x64 cada uno). Se encadena pulsando ataque otra vez durante el golpe; si ya se pidió el siguiente se corta la recuperación. Daño 1/1/2, impulso hacia adelante por golpe y hitbox más grande por golpe (alcance acorde a la espada dibujada). El cuadro del impacto dura más ("cámara lenta") para dar peso. Datos de cada golpe (velocidad, cuadros con daño, duración por cuadro, hitbox) en `PlayerCombo.SWINGS`.
- **Transiciones** `transition1..3` (`art/Player/transition_after1..3/`): al terminar un golpe sin encadenar, guardan la espada y terminan idénticas al primer cuadro del idle. Se cortan si el jugador se mueve o ataca. El tinte del elemento se desvanece durante la transición.
- **Lecciones**: el proyecto tiene `physics_interpolation=true`; al cambiar la posición del sprite entre animaciones de distinto tamaño (64x64 contra el idle de 48x36) el motor la deslizaba un tick y Erek "subía y bajaba". Solución: `sprite.physics_interpolation_mode = OFF` y corregir la posición justo antes de dibujar (`frame_pre_draw`). Los lienzos de Pixellab van con los pies abajo; el sprite se coloca en (5,-32) (el idle en (5,-18)).
- Pendiente: animaciones `cast` y `crouch`; el arco no usa el combo.
- Los archivos originales de Pixellab quedan en `art/Player/_pixellab/` (sin versionar).

## Enemigos nuevos con Pixellab (9 dic)

Se recrean los enemigos del bosque con el estilo de Erek (arte en `art/Enemies/_pixellab/`, copiado a `art/Enemies/Forest/<Nombre>/<anim>/`).
- **Hechos:** rata (`enemy_slime`, 0.5, muerde al acercarse), lobo (`enemy_boar`, 0.75), avispa (`enemy_bat`, 0.5), sátiro (`enemy_satyr`, 0.6), mandrágora (`enemy_mandrake`, 0.75, anim `show`), gota de agua (`enemy_water`, 0.5).
- **Pendiente:** Guardián y Gólem (jefes, siguen con arte viejo).
- **Convención:** cada script define `SPRITE_SCALE`, `_sprite_scale()`, `_sprite_anchor()` (pies en la base del lienzo), `sprite_faces = 1` (el arte mira a la derecha) y `_ground_sink()` (2 px).
- **Pies/pasto:** los enemigos usan `z_index = -1` como Erek para que el pasto procedural les cubra los pies; el dibujo se hunde `GROUND_SINK` (2 px) en `enemy.gd`.
- **Sala de prueba:** `scenes/test_enemigos.tscn` (F6) muestra todas las animaciones por enemigo (pausa, frame a frame, velocidad, línea de suelo).
- Ojo: los frames editados a mano de mandrágora (walk/attack/hurt/die) tienen los pies 2-4 px más arriba que el reposo.

## Gólem de Agua rebuild, cámara y limpieza (9 dic)
- Pelea del Gólem de Agua rehecha con arte de Pixellab: patrón fijo de ataques por fase (ola, salto, géiseres, escupitajo, carga, marea), choque con el muro = aturdimiento, convoca gotas de agua (no ratas), contraataca si lo spamean y no persigue a quien está acorralado.
- Arena fija: `Room.arena_rect` + `Room.set_arena()`; la cámara se fija y salen muros a los lados cuando empieza el diálogo del jefe.
- Cámara: `follow_offset` -65 (el jugador queda más abajo en pantalla); barra del diálogo 112 px.
- Limpieza: arte original sin referencias, salas/backups viejos, scripts sin uso (SparkAltar, WaterfallProc, ForestGround). `art/**/_pixellab/` sigue sin versionar.

## Revisión de arte e identidad por zona (10-11 dic)
- **Identidad por zona** (`scripts/sector_look.gd`): cada zona (A–E y Gólem) tiene su propia luz/sol, bruma, tinte del fondo, del cielo y del terreno, color de la penumbra y del brillo de la tierra. `scripts/atmosphere.gd` añade clima propio (A rayos y semillas, C hojas de otoño, D esporas, E luciérnagas y niebla, Gólem brasas).
- **Lo que brilla se usa**: la decoración (`Decor`, `Props_m`, `Alquimia`, `DecorZona`) va detrás de Erek y enemigos (z -2) y un poco apagada; los enemigos tienen contorno de 1 px y se aclaran en salas oscuras.
- **Arreglos de juego**: inventario y pausa ya no mueven a Erek; Erek queda quieto mientras la cámara enseña una puerta lejana; murales de pista sobre pedestal; los enemigos que caen al agua o se pierden regresan a su sitio; lobo y sátiro se voltean al recibir golpe por la espalda; la placa de presión no vuelve a cerrar una reja ya abierta y brilla solo mientras sirve; pinchos más chicos (`art/Puzzle/spikes_small.png`).
- **Para después**: ataque nadando (necesita animación), color de la tierra (`earth_shade`, apagado), arena propia del Gólem.

## Sonido (11 dic)
- **Música fija por sala/zona** (`world.gd`): `sala_<id>` > `zona_<letra>` > bosque/bosque_oscuro; Gólem `jefe_golem`; secretas `secreto`. Se quitó la música de combate.
- **Ambiente en bucle por zona** (`amb_a`..`amb_e`, `amb_golem`) con fundido cruzado; salas secretas en silencio.
- **Sonidos nuevos (ElevenLabs)** en `audio/sfx/Chapter 1/`: avisos de ataque (gruñido del lobo, grito del sátiro, tierra de la mandrágora, zumbido de avispa, chillido de rata), válvula, arco, dash, disparo de la gota, farol, plataforma, puzzle resuelto/fallido. Volumen por distancia en enemigos (`AudioManager.play_sfx_at`) y respaldo si falta un archivo (`play_sfx_or`).
- Arreglo: el disparo de la gota fallaba por un error en una función estática.
- ~~Pendiente: canciones de Suno por zona~~ (hechas y conectadas el 14 dic: `audio/music/zona_a … zona_e.mp3`).

## Salas con más niveles: dos caminos (12 dic, rama `niveles`)
- Reglas nuevas (en `.claude/skills/diseno-alchimia`): Erek no tiene poderes en el Capítulo 1 (solo salto, dash, espada y arco); el Agua se obtiene al vencer al Gólem y se usa sobre todo en el Capítulo 2. Salto: 3 tiles solo pegado a la pared; con hueco, máximo 2.
- **Rediseñadas**: D3, B1, D5, E2, E5. Camino bajo (el de siempre, con su puzzle) y camino alto en escalones con cofre de premio, techos y rocas colgantes, muros que impiden saltarse las rejas por arriba, repisas que se ven antes de poder alcanzarlas. Todos los saltos probados.
- **Lugares para después**: `scripts/water_seed.gd` (piedra con el símbolo del agua apagado y planta seca) en B1 y E2; crecerá cuando Erek tenga el Agua. Los cofres de esos lugares guardarán piezas de un puzzle del Capítulo 2.
- **Herramientas**: `tools/room_carver.gd` (pinta bloques de terreno eligiendo el tile por sus vecinos; el tileset no tiene terrenos) y `tools/room_build.gd` (cofres, semillas y enemigos).
- **Aprobado para el Capítulo 2**: al creador le gustaron mucho las salas con dos caminos; usar la misma receta y sumar un tercer camino que abra el Agua.
- **Tileset nuevo con roca** (`art/Tiles/Forest/nuevo/`, los originales se conservan): la tierra profunda de abajo es la misma roca (bloques al azar), con fósiles y piedras enterradas (`art/Decorations/earth/ajustado/`) además de hongos y cristales; tierra más clara en las zonas oscuras (C, D, E, Gólem).

## Todas las salas planas con dos caminos (13 dic)
- **Hechas** (commit pendiente hasta que el creador revise todas a mano): A2, B2, B3, B4, C1–C5, D1, D2, E1, E3, E4. Commits ya hechos de A2 (`1d75050`), zona B (`f51b114`), zona C (`3c53167`) y zona D (`6841f5c`); la zona E está sin commit.
- **Lección de A2**: la primera versión (rocas sueltas flotando) no gustó y se revirtió. Lo que sí gusta: la receta de B1/D3 — repisas existentes o islas que llevan a **una repisa gruesa** con cofre, techos de roca colgando y nicho del Agua a la vista pero inalcanzable.
- **Cada sala con algo propio de su zona** (pedido del creador tras ver la zona C "casi igual"):
  - A2: repisa gruesa con cofre y avispa, techos, nicho del Agua sobre la entrada.
  - B2: camino alto después de la reja D (isla + repisa con cofre y avispa). B3: la última isla alta pasa a repisa gruesa con cofre. B4 (descanso): solo techos y columna enmarcando las 3 rocas.
  - C1 Orilla: troncos que se hunden (`crumble`, 4 tiles de ancho). C2 Puente roto: plataforma que va y viene + avispa. C3 Tras la cascada: cueva escondida con techo bajo, sin enemigos. C4 Cueva del río: techo de cueva y túnel con pinchos (techo a 5 filas: con menos, el salto chocaba y caía sobre los pinchos). C5 La presa: palanca con tiempo (8 s) que abre una reja chica en la repisa, con dintel encima.
  - D1: puente de raíz hacia atrás con mandrágora enterrada. D2: subida en zigzag por 4 raíces que se rompen.
  - E1: mirador, puente de piedra alto sobre el descenso. E3: plataforma larga que va y viene + dintel sobre la reja. E4: rincón escondido con cofre de pociones antes del Gólem.
- **Reglas que se respetaron**: el camino alto nunca deja saltarse una reja (va después de la reja o lleva dintel); los puzzles, rejas y enemigos existentes no se movieron; los nichos del Agua no se alcanzan ni con dash. Todos los saltos se probaron con un bot (Godot 4.7.1 headless sobre una copia del proyecto).
- **Nichos del Agua**: 1–2 por zona en C (C3, C4), D (D2) y E (E2, E4). En la zona B quedaron de más (B1, B2, B3, B4): decidir si se quita alguno.
- **C5, trampa de la presa arreglada** (13 dic): desde las repisas altas se podía pegar a la palanca de la cornisa saltando, sin mover válvulas (la espada alcanza ~96 px hacia arriba al saltar, medido). Cornisa y palanca suben a -248, plataformas hasta nivel 4 (`max_level = 4`, va DESPUÉS de la línea `script` en el .tscn o Godot la ignora), muro de 12 tiles (si no, se brincaba desde la plataforma en nivel 4) y efectos nuevos de válvulas: solución mínima de 6 vueltas usando las 5 (Foso → Orilla der. → Orilla izq. → Alta der. → Alta izq. → Alta der.), sin estados de atasco (solver con regla nueva: "golpear la palanca" cuenta si estás ≤100 px abajo y al lado).
- **Agua en el Capítulo 1**: revisado que nada del camino principal la necesita (palancas sin `needs_water`, antorchas sin targets, secretas opcionales, llaves solo para cofres, pozas abiertas de ≤40 px).
- **Por revisar a mano**: cómo se ve todo con el arte real; tiempo de la palanca de C5; dificultad de las raíces de D2 (aguantan 0.6 s) y de la plataforma larga de E3 con la avispa.

## Arte nuevo de Pixellab conectado (14 dic)
- **Fondo nuevo (decidido 14 dic)**: solo **nubes → bosque del fondo → río**, con el arte de `art/Background/Forest/nuevo/` (BG01, BGClouds, BGWater) grabado en las 23 salas (se ve igual en el editor). La fila de árboles cercanos (`Layer2_BG01`) está apagada en todas: se probaron dos dibujos con claros (`BGForestNear.png`, `BGForestNearLarge.png`, se conservan) y no quedaban bien puestos. El río va delante del bosque del fondo y debajo sigue el agua hasta abajo (`Room._river_fill`: las últimas 36 filas de BGWater repetidas, con la misma corriente y oscureciéndose a escalones; antes era un rectángulo de un color con un corte recto que no gustó) para que nunca se vea el cielo bajo el agua. Se quitó la prueba con F8. El fondo viejo sigue en `art/Background/Forest/` sin uso. **Lago vivo** (`scripts/bg_lake.gd`, BgLake): la orilla empieza donde acaba el bosque del fondo (fila 140 del dibujo, nunca más abajo de y 196 para que el suelo no la tape) y el lago se mueve igual que el bosque; encima va el reflejo del bosque (volteado, ondas de píxel entero, líneas rotas y se apaga hacia abajo) y una franja de bruma en escalones que respira. Las nubes avanzan solas (`BgLake.CloudDrift`, 3 px/s). El agua ya no se escala a 0.8 (píxeles desiguales). Ojo: `_widen_layer` solo trata como fila cercana la capa con un nodo `Fill`. **Orilla** (`nuevo/BGShore.png`, Pixellab, 400×64: juncos, piedras, islitas con árbol): capa propia `LayerShore` (parallax 0.18, un poco más cerca que el lago), con los pies 30 px dentro del agua bajo la línea del bosque, más oscura que el bosque para leerse delante, y con su reflejo. **Fondo por zona** (`BgLake.ZONES`, cuenta el viaje: el lago se ve lejos al principio y cada vez más cerca): A lago fino + bandadas lejanas que cruzan; B bruma más espesa; C lago más alto, orilla al doble y más cerca, camino de luz del sol (aditivo, bajo `SectorLook.sun_pos`); D niebla densa, orilla oscura, estrellas débiles; E lago enorme, orilla al doble, camino de luz de la luna, cielo estrellado, estrellas reflejadas y luciérnagas sobre el agua; Gólem ondas fuertes y destellos turquesa. En la arena del Gólem el lago casi no se ve (lo tapan los árboles de la sala).
- **Erek**: `interact` (usar piezas con E, 6 cuadros), `crouch` (quieto con abajo se agacha mientras la cámara mira abajo; solo dibujo, no cambia la colisión) y `cast` (poder K en el suelo; el poder sale en el cuadro 3; en el aire sigue el arco). Cargados en `PlayerCombo.HD_BODY`.
- **Murales de piedra**: `art/Decorations/alchemy/stone_tablet_00/01.png` (67×82 y 65×79; cara lisa ~39×20 a 45 px del suelo). `RuneMural.add_body` alterna entre las dos, apoyadas en el suelo; gemas y puntos más chicos para caber. El mural de B4 se movió de encima del cofre de Alta3 al suelo bajo esa isla (440, 464).
- **Listo pero sin conectar**: `art/Player/hd/swim_slash_v2/` (ataque nadando, para el Capítulo 2) y `art/Decorations/golem/` (pilar roto, piezas de suelo, fondo de la arena) para el punto 6 de "Qué sigue".

### Arte opcional (por decidir si se hace; prompts en `docs/PIXELLAB_PROMPTS.md`)
- Agua nueva: superficie y cuerpo de poza, cascada y espuma (sección 4).
- Objetos más detallados: poción, poción de vida máxima, carcaj, manzana, plátano (sección 6).
- Variantes de letrero y farol para que no se repitan (sección 7).

## Objeto importante con foco (14 dic)
- Al recoger algo importante (`Pickup.important`, llaves, vasija de vida, piezas futuras): la pantalla se oscurece y queda un círculo de luz sobre Erek (borde pixelado con trama Bayer, no degradado), que levanta el objeto con rayos y chispas; abajo un cartel crema con borde de cobre: nombre en dorado + una línea de qué hace (`ITEMDESC_*`, `Pickup.item_desc`) y la flechita ▼. Espera a que el jugador pulse (Erek quieto, sin HUD, enemigos quietos vía `World.begin_talk`), luego el círculo se abre. Inspirado en una referencia del creador, con estilo propio. Además la cámara se acerca al doble sobre Erek (`PixelCamera.close_up` / `end_close_up`, zoom entero) y Erek usa la pose `item_get` (`Player.pose`) si existe `art/Player/hd/item_get/` (prompt en `docs/PIXELLAB_PROMPTS.md`, sección 9); sin ella se queda en idle con el objeto sobre la cabeza. **Arte `item_get` ya generado (6 cuadros) y conectado:** el objeto se dibuja sobre las manos (`ItemGet.HANDS = (9, -32)`), probado con la llave santuario.

## Conversaciones sin frustrar (14 dic)
- Dos tipos de mensaje: **reacciones cortas** (`SpeechBubble.say`, "me falta la llave", pistas HINT_*) no detienen a Erek; **lectura y conversación** (`World.talk` para estelas, `World.play_dialogue` para diálogos con retrato) sí.
- En conversación (`World.begin_talk` / `end_talk`, con contador): Erek queda en idle sin control, el HUD se oculta con fundido, los enemigos esperan (`Player.is_frozen`), el texto no se cierra solo. E / saltar / atacar: primero completa el texto, luego pasa de página (globos de hasta 3 líneas) y al final cierra. Una flechita ▼ late cuando se puede seguir (también en el diálogo con retratos). Al cerrar, el control vuelve cuando el jugador suelta los botones (la pulsación que cierra no salta ni ataca).

## Esencia de alquimia (14 dic)
- **Problema**: las rocas de B4 (6 esencias, abren `PuertaSantuario`) y las piedras de ofrenda de E2 (abren `PuertaRocas`) están en el camino obligatorio y pedían esencias AZULES (de Agua): rompía la regla de que nada del Capítulo 1 pide el Agua, y al quitar que los enemigos soltaran esencias de Agua podía dejar al jugador sin suficientes.
- **Solución (elegida por el creador)**: nueva **esencia de alquimia**, dorada y sin elemento (`Pickup.ALCHEMY_ESSENCE` = 4, `CHAPTER_ESSENCE` = 4). `player.essence_counts` tiene 5 valores; la sueltan los enemigos y los cofres (todas las salas: `essence:0:N` → `essence:4:N`). Rocas y piedras piden esta por defecto (`element` = 4), con brillos dorados, runas doradas (`art/Decorations/Big Element Rock Gold.png`) y puntos dorados en los murales de números. Ícono `art/UI/hud/essence_alquimia.png` (12×12, la de agua recoloreada), siempre visible a la izquierda de la fila de esencias del HUD. Partidas viejas: las azules se pasan a alquimia al cargar si Erek no tiene elementos. Las esencias de los 4 elementos quedan para sus capítulos.
- De paso: `Pickup.spawn` agrega el objeto en diferido (al golpear el árbol de fruta daba error "flushing queries").

## Lista de bugs del creador (13-14 dic, rama `bugs-lista`)
Lista completa y estado en `docs/LISTA_BUGS.md`. Resumen:
- **Piezas de puzzle con E** (decidido por el creador): palancas, válvulas, runas, árboles de color y pilares ya no se activan con la espada ni con flechas (al pelear cerca se activaban solas). Erek se acerca, sale una tecla pequeña sobre la pieza más cercana y pulsa E (estado `USE`, `Usable` en `scripts/usable.gd`, grupo `usable`, método `use()`). Las dianas siguen siendo solo de flecha. Piedra de ofrendas: E mete esencias y a los 2 s juzga sola. Falta la animación `use` (art/Player/hd/use/use_00..png, lienzo 64, se carga sola si existe).
- **Globo de diálogo** (`scripts/speech_bubble.gd`, `Player.say`, `World.say`): reemplaza los avisos en español de arriba. Cofres con llave, rocas sin esencia, puerta secreta, árbol sin fruta: lo dice Erek. Las estelas hablan en su globo. Las pistas HINT_* las dice Erek al entrar en la zona; los TUT_* siguen arriba.
- **Objeto importante al recogerlo** (`scripts/item_get.gd`, `Pickup.important`): cualquier objeto importante (llaves, poción de vida máxima y, más adelante, piezas de puzzle) se levanta sobre la cabeza al recogerlo. Nunca caduca ni se pierde al salir de la sala. La roca de B4 y el guardián sueltan su llave al suelo.
- Enemigos sin esencias hasta tener el elemento; enemigos en z 4 y pasto en z 5; aviso de interactuar de 11 px; rejas que Erek cruzó abiertas se quedan abiertas; enemigos quietos y Erek sin daño mientras está quieto (`Player.is_frozen()`).
- Punto 9 resuelto (14 dic): las palancas normales aceptan golpes con cualquier elemento (antes solo sin elemento o de Agua) y la prueba de sala ya no desbloquea los elementos. Regla: en el Capítulo 1 nada del camino pide elementos.
- Punto 11 arreglado a mano por el creador; punto 12: C5 se queda como está. **Lista de bugs completa** (quedan las ideas para después en `docs/LISTA_BUGS.md`).

## Revisión del GDD con el creador (15 dic)
Se revisó `docs/GDD.md` completo, sección por sección, y se quitó o cambió lo que ya no quería el creador o ya no coincidía con el juego.
- **Nombre y duración:** el título es *Alchimia and the Four Elements*; el juego completo son 4 capítulos (Agua, Tierra, Fuego, Aire), empezando por el Capítulo 1. Pilares sin cambio.
- **Personajes:** el Rey Chris **ya no es narrador**; es un personaje de cutscenes y diálogos. La revelación de que Claytor es su hermano llega **hacia el final** (Capítulo 4). Más personajes quedan como expansión futura.
- **Esencias:** se agregó la **esencia de alquimia** dorada (Capítulo 1). **Ya no hay mejora de poderes por niveles ni con esencias**: las habilidades se desbloquean al obtener el elemento de cada jefe. La barra de energía elemental se queda y se activa conforme se obtienen los elementos. Las esencias sirven para puzzles y puertas elementales.
- **Poderes:** el Aire da **doble salto, planeo y ráfaga** (el dash y el salto ya son base de Erek). Tierra y Fuego quedan **por rediseñar** al llegar a esos capítulos. El chorro de agua ya no sale de un Altar de la Chispa: llega al vencer al Gólem.
- **Piezas de puzzle:** conviven dos ideas: mecánicas del mapa con **E** (palancas, válvulas, runas, pilares) y piezas coleccionables de zona (nombre por definir).
- **Mundo:** **sin castillo hub y sin viajes rápidos por portales**. Se guarda conforme se avanza, con puntos automáticos y otros manuales (cuáles, por definir). Quizá el Aire dé otra forma de moverse. Hay **tienda en el camino** (dónde y qué vende, por definir). Muerte igual: ~25 % de monedas recuperables donde se murió.
- **Capítulo 1:** tamaño real escrito (22 salas, arena del Gólem, 4 secretas, salas con dos caminos); el **mapa en pantalla se hace en este capítulo**; catálogo de puzzles separado en antes y después del jefe; tras vencer al Gólem el jugador **sigue explorando** (sin regresar al castillo); fases del Gólem detalladas según `enemy_golem.gd` (patrón fijo por fase).
- **Cutscenes:** quedan 4 en el Capítulo 1: apertura, despedida del Rey y Erek afuera del castillo, antes del jefe (diálogo con retratos, ya hecho) y tras el jefe. Arte fijo con Google Flow, solo texto. Música por zona con Suno y sonidos con ElevenLabs. Sección 7 (progresión) reescrita con el orden real.
- **Controles:** se dejan como están pero marcados **por revisar**, para que funcionen bien en teclado y en mando de consola.
- **Por definir:** dónde está la tienda y qué vende, qué puntos de guardado son manuales, nombre de las piezas de puzzle, qué da el Aire para moverse por el mundo, estilo final de las cutscenes.
- Pendiente de git: `docs/GDD.md` modificado, sin commit.

## Enemigos oscuros y fundido de música (16 dic)
- **Enemigos y Gólem oscuros:** la causa era el shader del contorno (`Enemy.outline_material`): `COLOR = c * COLOR` multiplicaba la textura dos veces. Ahora usa el tinte guardado en `vertex()`. Comprobado en la arena del Gólem y en E1.
- **Gólem, ajuste tras probarlo:** con colores puros desentonaba con el paisaje. Toma parte de la penumbra de la arena (`SCENERY_BLEND = 0.55` en `enemy_golem.gd`; 0 = puro, 1 = como el paisaje). Los demás enemigos no cambian.
- **Música:** el fundido entre canciones usa amplitud con potencia constante (las dos se oyen a la vez) y dura 3 s entre zonas y 2.5 s para jefe y salas secretas. Comprobado midiendo los volúmenes; falta que el creador lo escuche.
- Las islas de regreso (A3, B2, D3, D5) las revisa el creador al jugar. Sin commit.

## Arena del Gólem conectada (16 dic)
- Nodo `Santuario` (z -4) en `rooms/golem.tscn`: muro con arco al centro, dos restos laterales, dos pilares con runa y adornos de suelo. `arena_wall.png` y `arena_ruin.png` son recortes de `arena_back.png` con el borde superior roto.
- Para que la pelea se lea: se quitaron los árboles, flores y troncos de dentro de la arena y se apagó el pasto de la sala (tapaba avisos del suelo y lo que sueltan las gotas).
- Comprobado en juego: géiseres, gotas y onda se ven sobre el fondo. Falta que el creador pelee la pelea completa. El lago sigue sin verse en la arena.
- No volver a correr `tools/golem_build.py`: regeneraría la sala y borraría esto.

## Tileset de las Cuevas, Capítulo 2 (16 dic)
- `tiles/cave_tileset.tres` + `art/Tiles/Cave/` (Main Cave, Small Cave, Cave Back, cave_pillars). Colores tomados de la puerta (`art/Decorations/zones/sanctuary_cave_wall.png`).
- Misma distribución y colisiones que el del bosque: sirven `room_carver.gd` y el pintado a mano. En salas de cueva poner `grass_enabled = false`.
- Las piezas salen de recolorear y repintar las del bosque; falta que el creador las apruebe y probarlas en una sala.
- Pendiente: conectar la puerta nueva en la arena y la losa que la sella (`cave_seal.png`, sin generar).

## Puerta de las Cuevas y fin del Gólem (19 dic)
- La arena usa `sanctuary_cave_wall.png` (la puerta del creador). `scripts/cave_gate.gd` (nodo `CaveGate` en `rooms/golem.tscn`): losa provisional `art/Decorations/golem/cave_seal.png` (hecha con código, se cambia por la de Pixellab cuando exista, mismo hueco de 88×112) que sella la puerta mientras el Gólem viva. Al vencerlo, 5 s después (tras los avisos de Agua y capítulo) tiembla la cámara, la losa se hunde y la entrada se activa. Si el Gólem ya fue vencido, la puerta nace abierta. Erek puede volver (spawn `cave` en la arena).
- Sala nueva `t1` (Las Cuevas, `rooms/t1.tscn`): corredor corto con el tileset de cueva y una zona de luz propia `t` en `sector_look.gd` (cálida). Primera vez que se entra sale "Las Cuevas te esperan..." (`cave_entry.gd`, bandera `cave_peek`). Aún sin enemigos ni puzzles: es el inicio provisional del Capítulo 2.
- Hallazgo: el Gólem se borra al terminar de morir, así que lo que espere dentro de su propio código (`await`) se pierde; por eso la puerta espera sola. El aviso `CHAPTER1_DONE` puede no salir por lo mismo (sin comprobar).
- Probado: muerte simulada del Gólem, apertura, paso a t1. Falta pelea real completa y revisar a mano los restos del muro (oscuros junto al muro nuevo).

## Balance del Gólem, primera pasada (19 dic)
El creador no podía vencerlo: 300 de vida (~30 golpes) contra 5 golpes recibidos, y sin ventana para atacar (recuperación de 0.45-0.75 s).
- Vida 300 → 200 (`HP_TABLE` en `enemy.gd`, entrada 24).
- Tras la onda, géiseres, escupitajo, marea, salto y embestida fallida el Gólem queda expuesto 1.6-1.8 s (la onda: 1.7 / 1.5 / 1.3 s según la fase) con la pose `stun` (cristal apagado) como señal de "ya puedes atacar". Tras su golpe de defensa solo 1.0 s.
- Contraataque por spam: de 3 a 5 golpes seguidos.
- Géiseres hacen 1 de daño en fases 1-2 (2 en la 3). Onda ya era 1.
- Sin probar jugando: lo prueba el creador. Si sigue duro, bajar vida a ~160 o alargar ventanas; si queda fácil, subir a 240. Copias: `/tmp` no se conserva; el cambio es chico y está en `git diff`.

## Cinemática final del Gólem y sala ampliada (19 dic)
- **Sala `golem` ampliada** de 64 a 128 columnas (2048 px): la **puerta de la cueva queda al inicio** (plaza con muro, ruinas y pilares, x≈420), luego un pasillo con árboles y al final la **arena** (`arena_rect` 1344..1984; el Gólem nace en x=1916 y su intro se activa al acercarse). Checkpoint `arena_golem` movido a x=1180. Marcador `cave` (regreso desde t1) en x=420. Arena con fondo oscuro (`arena_wall.png`), ruinas y pilares propios. Copia de seguridad previa: no persistente (`/tmp`).
- **Puerta** (`CaveGate`) siempre con E, tres estados: (1) sin el Agua, Erek la examina y dice `ERK_DOOR_LOOK` (tiene forma de elemento); (2) con el Agua (`golem_defeated`), ceremonia: Erek alza las manos, el icono del Agua nace en su pecho, sube, vuela al hueco y encaja; destello y temblor; la losa se hunde (flag `cave_gate_open`, se guarda) mientras el **elemento se despega del hueco y regresa a Erek** (se lo queda: lo devolverá a su lugar en el castillo); (3) abierta: E entra a `t1`.
- `cave_seal.png` rehecho: el hueco ya no es una gota sino la **silueta del icono del elemento Agua** (icono de 32x32 en (28,41) de la losa; `SOCKET_CENTER` en `cave_gate.gd`).
- **Gólem al morir** (tres pasos, el jugador decide): diálogo `golem_end` (`DLG_GOLEM_07..11`, textos provisionales) → se derrumba y queda brillando (z -2, hundido 3 px) → **E sobre el cuerpo**: Erek recibe el Agua con `ItemGet` (panel de varias líneas: `GOT_WATER_DESC1/2`, K y 1/Q) → sala abierta, toasts `CHAPTER1_DONE` y `CAVE_HINT` (regresa a la puerta).
- `Player.walk_to(x)` / `auto_walk_x` para cinemáticas. Al volver con `golem_defeated` el cuerpo ya no aparece.

### Gestos de interacción (19 dic)
- Regla: la animación `interact` (mano al frente) solo se usa en lo que se **toca o acciona con la mano**: válvulas y palancas (grupo `usable`, ya lo hacían), y ahora también **cofres, punto de riego, piedra de ofrenda y roca elemental** (`Player.hand_gesture(target)`). Lo que se **lee o examina** (letreros, placas, la puerta de las Cuevas, el cuerpo del Gólem) no mueve a Erek: queda quieto. La animación `touch` que probé se quitó.

## Montaña de la entrada, elemento y web (20 dic)
- **Montaña sobre la cueva** (`rooms/golem.tscn`, nodos `Montana_*` y `MuroRocas` dentro de `Santuario`): arte de Pixellab `art/Decorations/zones/mountain_cliff_3.png` (400×170, fondo transparente, lados en pendiente). Tres filas (fondo, medio, frente) repetidas de la puerta hacia la derecha hasta pasar al Gólem; el frente sin oscurecer y las filas de atrás un poco más oscuras. `cave_wall_rocks.png` (rocas con borde irregular) tapa los lados y las esquinas de la pared para que la puerta se vea metida en la montaña. Pendiente: hueco gris a la izquierda del pilar y picos repetidos a la derecha (revisar jugando).
- Archivos de intentos anteriores que ya no se usan: `mountain_cliff.png`, `mountain_cliff_fix.png`, `mountain_cliff2.png` (borrosa, salió de un JPG reducido) y `mountain_cliff_2.jpg` (referencia).
- **Aprendido:** una imagen que no nace en píxeles reales se ve borrosa al reducirla; mejor pedirla en Pixellab al tamaño final. Y si el `.tscn` guarda un `uid` viejo, Godot carga la imagen anterior: al cambiar una textura a mano, quitar el `uid` del `ext_resource`.
- **Objeto obtenido (`ItemGet`)**: el objeto levantado mide como máximo 20 px (`ICON_MAX`) y queda justo sobre las manos; ya no tapa la cara de Erek. El sonido de "objeto obtenido" baja de volumen y se apaga al cerrar el cartel (`AudioManager.play_sfx`/`play_sfx_or` ahora devuelven la voz; nuevo `fade_out_voice`).
- **Versión web para pruebas en iPad** (solo para que lo pruebe el hijo del creador, con control de PlayStation por Bluetooth): `export_presets.cfg` con el preset "Web (prueba iPad)" que exporta a `build/web/` (sin hilos, no necesita cabeceras especiales). No se cambió el renderer (Godot usa el compatible en web). Falta que el creador instale las plantillas y exporte; no hay controles táctiles.

## Plan del Capítulo 2: Cuevas (por definir, 20 dic)
**Idea general:** el Capítulo 2 ocurre dentro de una montaña (la entrada ya se ve como montaña en la sala del Gólem). El jugador entra por la puerta que abre el Agua y llega a `t1`. Tileset de cuevas listo (16 dic). El poder nuevo del capítulo es el Agua (nado; el ataque nadando `swim_slash_v2` ya está generado y sin conectar).

**Lo que el creador quiere definir (lista que entregará):**
1. **Salas (rooms):** cuántas, cómo se conectan, cuál es el camino principal y cuáles los secretos.
2. **Decoraciones:** qué lleva cada sala para que parezca el interior de una montaña (cada adorno con razón de estar).
3. **Enemigos:** tipos nuevos y dónde van.
4. **Trampas:** tipos y dónde.
5. **Puzzles:** uno por sala o por zona, con su pista y su solución.
6. **Interactivos:** palancas, válvulas, cofres, letreros, puertas, etc., y lo que abren.
7. **Regreso al Capítulo 1:** qué cofres con el Agua guardan piezas clave para este capítulo (ver pendiente 9 de "Qué sigue").

**Forma de trabajo acordada:**
- El creador entrega la lista de todo lo funcional (arriba) en un chat nuevo, con las habilidades `diseno-alchimia` y `puzzles-alchimia`.
- **Opus** diseña el gameplay de los puzzles (y el recorrido de las salas).
- **Sonnet** construye y corrige lo que el creador pida después.
- Un chat por tarea; todo en español.

## Qué sigue (al 15 dic)
Forma de trabajo: **una conversación nueva por tarea**. GDD ya revisado y actualizado (ver arriba). Estado: todo lo de las listas de bugs quedó en `main` (commit `4679ca2`, local; falta subirlo a GitHub cuando el creador quiera).
1. ~~Revisar a mano las salas nuevas y unir con `main`~~ (hecho).
2. ~~Lista de bugs y mejoras~~ (hecha: 12 puntos + segunda lista de 10; quedan las ideas en `docs/LISTA_BUGS.md`).
3. **Revisar jugando lo último** (lo probé por partes, no recorrido completo): las islas de regreso nuevas de A3, B2, D3 y D5 (solo vi B1 en el juego; mirar que no tapen decoración); si los enemigos ya sin penumbra contrastan demasiado en las zonas oscuras (se puede dejar un punto intermedio); que la música de cada zona suene en su sala y el volumen esté bien.
4. **Esencias doradas**: hay 88 en 35 cofres + las de enemigos; el camino necesita 6 (rocas de B4 y E2). El creador dijo que así está bien; si se siente regalado, bajar a 1–2 por cofre.
5. **Revisión de decoraciones**: recorrer cada sala y quitar o cambiar lo que esté "nomás porque sí"; cada adorno debe tener razón de estar.
6. ~~Fondo nuevo~~ (hecho 14 dic: nubes → bosque → lago, con variación por zona). **Agua nueva** sigue pendiente (opcional, sección 4 de `PIXELLAB_PROMPTS.md`).
7. **Mapa estilo metroidvania** (cuando sea su momento): que muestre dónde está Erek y cuánto falta para el final del capítulo; tiene que verse bonito, con salas visitadas/no visitadas.
8. ~~Arena del Gólem~~ (arte conectado 16 dic); pendiente si se quiere: que el lago se vea en la arena.
9. **Regreso al Capítulo 1 con el Agua** (decidido 13 dic): algunos cofres de los lugares del Agua guardarán piezas clave para el Capítulo 2. Lugares: nichos con planta seca en A2, B1, B2, B3, B4, C3, C4, D2, E2, E4; salas secretas S4 y S1; antorchas que el Agua apaga en C4, D1, E1, E4 (hoy no abren nada). Falta decidir qué cofres llevan piezas clave.
10. **Arte opcional** (el creador decide): agua nueva, objetos más detallados, variantes de letrero y farol (`docs/PIXELLAB_PROMPTS.md`, secciones 4, 6 y 7). Ya generado y sin conectar: `swim_slash_v2` (ataque nadando, Capítulo 2).
11. **Pendientes menores**: `audio/CREDITOS.txt`; escena de fin de capítulo; el arco no usa el combo de Erek.
12. **Herramientas nuevas**: `tools/revisar_regreso.py` (comprueba que cada sala se pueda cruzar en los dos sentidos; correrlo tras mover suelos o plataformas) y `tools/tile_cells.py` (lector de tiles que usa).
13. **Git en este entorno**: sin identidad configurada (el commit se hizo con el autor de los commits anteriores) y deja archivos `.lock` que se apartan con `mv .git/<x>.lock .git/stale-<n>-<x>.lock`.

### 14 dic (noche) · Segunda lista del creador (10 puntos) — commit `4679ca2` en `main` y `bugs-lista`
1. **Enemigos oscuros:** la penumbra de la sala (CanvasModulate) ya no los apaga: `Room.ambient_color()` + `Room.unlit_color(n)` (self_modulate = 1/penumbra). Se ven con sus colores reales en todas las zonas.
2. **Cofres con esencias de elemento:** las salas ya daban `essence:4`; el generador `tools/chapter1_rooms.gd` aún tenía `essence:0` (7) → corregido.
3. **Plataformas pequeñas:** las repisas de A2 coinciden con el dibujo; el fallo era el grosor (6 px, Erek cae a ~6.3 px/cuadro y podía atravesarlas). Repisas (BackLedges), `dam_shelf` y `moving_platform` ahora miden 12 px (misma superficie).
4. **Puertas que encierran:** `gate.gd` detecta el cruce en una franja más alta y, si Erek está del lado contrario a su palanca (`_opener_side`, se busca solo) a menos de 96 px y a su altura, se abre y queda abierta. Todas las palancas del cap. 1 están del lado de llegada.
5. **Regreso entre salas:** `tools/revisar_regreso.py` (modelo de salto de 3 tiles, paredes, techos, repisas, islas y elevadores) revisa que cada sala se pueda cruzar en los dos sentidos. Fallaban A3, B1, B2, D3 y D5 (D2 era falso: elevadores). Se agregaron islas fijas (nodo `Regreso`): A3 ×3 (puente sobre la cueva), B1 ×2, B2 ×1, D3 ×3, D5 ×1. Ahora pasan las 24 salas.
6. **Globo de Erek:** tiempo total 0.5 s + 0.045 s por letra (1.5–4.5 s, ~20 letras/s); se va antes si Erek se aleja 96 px.
7. **Pistas de puzzle con E:** A3, B4, C3, C5, D3, D4 y E2 ya no se dicen solas: `HintSpot` (usable) pegado a la pieza del puzzle más cercana; Erek la dice al pulsar E. E1 y E4 (ambiente) siguen automáticas.
8. **Picos:** sin pasto encima, no los apaga la penumbra y una chispa de 1 px recorre las puntas cada 2.5–4 s.
9. **D4:** la Runa 2 (pino morado) estaba en una repisa a 125 px del suelo sin forma de subir; repisa y árbol bajados a y=580 (se usa desde el suelo).
10. **Música por zona:** `audio/Chapter 1 Zones/*.mp3` → `audio/music/zona_a … zona_e.mp3` (el código ya buscaba `zona_<letra>`). Tras vencer al Gólem vuelve la música de la zona (zona_e).
