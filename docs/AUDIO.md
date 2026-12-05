# Audio de Alchimia: lista de sonidos y música

El sistema ya está listo (`scripts/audio_manager.gd`, autoload `AudioManager`). Solo falta conseguir los archivos.
Hay tres canales con volumen propio en Opciones → Audio: **General**, **Música** y **Efectos**.

## Cómo se agrega un sonido
1. Guarda el archivo con el nombre exacto de la tabla (por ejemplo `jump.ogg`).
2. Efectos van en `audio/sfx/`, música en `audio/music/`. Formatos: `.ogg` (recomendado), `.wav` o `.mp3`.
3. Si el archivo no existe, el juego simplemente no suena (no da error). Se puede ir agregando de a poco.
4. Para tocarlo desde el código:
   - `AudioManager.play_sfx(&"jump")`  (opcional: `volume_db`, `pitch_jitter = 0.05` para variar el tono)
   - `AudioManager.play_music(&"bosque")` / `AudioManager.stop_music(1.0)`
   Yo me encargo de conectar cada sonido a su evento cuando los tengas.

Recomendaciones: efectos cortos en `.wav` u `.ogg`, mono, normalizados. Música en `.ogg` con loop limpio (que el final empalme con el inicio).

---

## 1. Música (la puedes hacer con Suno)

| Archivo (`audio/music/`) | Dónde suena | Ambiente sugerido para el prompt |
|---|---|---|
| `main_theme.ogg` | Menú principal | Fantasía épica y cálida, pero acogedora; melodía memorable, flauta y cuerdas, arpa, 90-100 bpm |
| `intro.ogg` | Cutscene de introducción | Narrativa, tranquila, aire de cuento: reino en armonía, piano suave y cuerdas |
| `bosque.ogg` | Salas del Capítulo 1 (exploración) | Bosque encantado, tranquilo y curioso: guitarra acústica, flauta, percusión suave; loop |
| `bosque_noche.ogg` | Salas oscuras (`darkness` alto) | Misterioso pero cálido: pads, celesta, arpa, poca percusión |
| `cascada.ogg` | Salas de agua / poza / secretas S1 | Agua y calma: arpa, piano con eco, ambiente líquido |
| `raices.ogg` | Zona D (raíces del Gran Árbol) | Más tenso y orgánico: percusión de madera, cuerdas graves |
| `secreto.ogg` | Salas secretas (S1–S4) | Sorpresa y descubrimiento: celesta y campanitas, corta (30-60 s) |
| `combate.ogg` | Opcional: salas con muchos enemigos | Ritmo medio, urgente pero no agresivo |
| `jefe_golem.ogg` | Arena del Gólem de agua | Épica y pesada: tambores, coros, cuerdas, 120+ bpm, con crescendo |
| `victoria.ogg` | Al vencer al Gólem / completar capítulo | Fanfarria corta (10-20 s), alegre y emotiva, sin loop |
| `final_capitulo.ogg` | Créditos / fin del Capítulo 1 | Melodía del menú en versión tranquila, sentimental |
| `game_over.ogg` | Al morir | Corta y suave (5-10 s), triste pero no deprimente, sin loop |

Consejos para Suno: pide "instrumental, seamless loop" para las pistas en bucle, y genera varias versiones de `main_theme` para elegir; de ese tema se puede derivar `final_capitulo` y `victoria` pidiendo "variation of the main theme". Conserva el mismo tempo y tonalidad entre pistas para que los cortes se sientan coherentes.

Mínimo para empezar: `main_theme`, `bosque` y `jefe_golem`.

---

## 2. Efectos de sonido (`audio/sfx/`)

Los nombres entre paréntesis son variantes opcionales (`_1`, `_2`) para que no suene siempre igual.

### Jugador
| Archivo | Cuándo suena |
|---|---|
| `step_grass` (varias) | Pasos sobre pasto |
| `step_stone` | Pasos sobre piedra/tierra |
| `jump` | Saltar |
| `land` / `land_hard` | Aterrizar (suave y de caída larga) |
| `slide` | Derrapar |
| `sword_swing` (1-3) | Golpe de espada al aire |
| `sword_hit` | Espada que da a un enemigo |
| `bow_draw` | Tensar el arco |
| `arrow_shoot` | Disparar la flecha |
| `arrow_hit` | Flecha que pega a algo |
| `arrow_stick` | Flecha que se clava en pared |
| `player_hurt` (1-2) | Recibir daño |
| `player_die` | Morir |
| `heal` | Curarse / poción |
| `potion_drink` | Beber poción |
| `weapon_swap` | Cambiar espada/arco |
| `low_health` | Latido o pitido cuando queda poca vida (en bucle) |

### Poderes y elementos
| Archivo | Cuándo suena |
|---|---|
| `element_switch` | Cambiar de elemento |
| `wheel_open` / `wheel_close` | Abrir y cerrar la rueda de elementos |
| `element_unlock` | Desbloquear un elemento nuevo |
| `water_jet` | Ataque o chorro de agua |
| `water_arrow` | Flecha de agua |
| `irrigation` | Regar un punto (la planta crece) |
| `vine_grow` | Crece la enredadera/plataforma |
| `torch_extinguish` | Apagar una antorcha con agua |
| `torch_light` | Encender una antorcha |
| `energy_empty` | Intentar usar poder sin energía |
| `energy_ready` | Energía recuperada |

### Agua
| Archivo | Cuándo suena |
|---|---|
| `splash_in` / `splash_out` | Entrar y salir del agua |
| `swim` | Nadar (en bucle suave o por brazada) |
| `underwater_bubbles` | Burbujas bajo el agua |
| `underwater_loop` | Ambiente apagado cuando la cabeza está sumergida |
| `drown_tick` | Daño por falta de aire |
| `breath_gasp` | Salir a respirar |
| `waterfall_loop` | Cascada (en bucle, con volumen según distancia) |
| `river_loop` | Río de fondo |

### Mundo, puertas y objetos
| Archivo | Cuándo suena |
|---|---|
| `coin_pickup` | Recoger moneda |
| `essence_pickup` | Recoger esencia |
| `item_pickup` | Recoger objeto o llave |
| `key_use` | Abrir con llave |
| `chest_open` | Abrir cofre |
| `chest_reward` | Recompensa del cofre (brillo corto) |
| `door_open` / `door_close` | Puertas y rejas |
| `gate_open` | Compuerta de agua |
| `lever_pull` | Palanca |
| `switch_on` | Interruptor activado |
| `plate_down` / `plate_up` | Placa de presión |
| `rune_hit` | Golpear una runa |
| `rune_correct` / `rune_wrong` | Secuencia de runas bien / mal |
| `lock_open` | Cerradura de secuencia abierta |
| `rock_place` | Meter esencia en la piedra elemental |
| `rock_full` | Piedra elemental llena |
| `platform_move` | Plataforma móvil (suave) |
| `platform_crumble` | Plataforma que se desmorona |
| `elevator` | Elevador |
| `checkpoint` | Activar checkpoint |
| `save` | Guardar partida |
| `secret_found` | Descubrir una sala secreta |
| `secret_door` | Entrar por la puerta secreta |
| `hint_pop` | Aparece un cartel de pista |
| `spikes` | Pinchos (si se activan) |
| `room_transition` | Pasar de sala (opcional) |

### Enemigos
| Archivo | Cuándo suena |
|---|---|
| `enemy_hurt` (1-3) | Cualquier enemigo recibe daño |
| `enemy_die` | Enemigo muere |
| `bat_flap` / `bat_screech` | Murciélago |
| `boar_charge` / `boar_hit` | Jabalí |
| `slime_squish` | Slime |
| `mandrake_scream` / `mandrake_pop` | Mandrágora brota y grita |
| `satyr_attack` / `satyr_hurt` | Sátiro |
| `rat_squeak` | Rata |
| `wolf_growl` / `wolf_bite` | Lobo |
| `drop_shot` / `drop_splat` | Gota enemiga dispara / se rompe |
| `projectile_hit` | Proyectil enemigo que pega |

### Jefe: Gólem de agua y guardián de D5
| Archivo | Cuándo suena |
|---|---|
| `golem_roar` | Ruge al aparecer y al cambiar de fase |
| `golem_step` | Pasos pesados |
| `golem_slash` | Tajo |
| `golem_shockwave` | Onda de choque en el suelo |
| `golem_rock_warn` | Aviso rojo de roca |
| `golem_rock_fall` / `golem_rock_break` | Roca que cae y se rompe |
| `golem_hurt` / `golem_phase` | Daño y cambio de fase |
| `golem_die` | Muerte del jefe |
| `guardian_hurt` / `guardian_die` | Guardián del sátiro |
| `boss_door_close` | Se cierra la arena |

### Interfaz y menús
| Archivo | Cuándo suena |
|---|---|
| `ui_move` | Moverse entre botones |
| `ui_select` | Confirmar |
| `ui_back` | Volver |
| `ui_pause` / `ui_unpause` | Abrir y cerrar pausa |
| `ui_inventory` | Abrir inventario |
| `ui_equip` | Equipar objeto |
| `ui_error` | Acción no permitida |
| `text_blip` | Letra a letra en cutscenes (opcional) |
| `toast` | Aviso en pantalla |
| `chapter_done` | "Capítulo completado" |

### Ambiente (en bucle, canal de efectos)
| Archivo | Cuándo suena |
|---|---|
| `amb_forest_day` | Pájaros, brisa y hojas |
| `amb_forest_night` | Grillos, búho, viento |
| `amb_cave` | Goteo y eco (secretas) |
| `amb_wind` | Viento fuerte en zonas altas |

---

## 3. Prioridad sugerida (empezar por lo que más se nota)

1. **Música:** `main_theme`, `bosque`, `jefe_golem`.
2. **Jugador:** `jump`, `land`, `sword_swing`, `sword_hit`, `player_hurt`, `step_grass`, `arrow_shoot`.
3. **Mundo:** `coin_pickup`, `essence_pickup`, `chest_open`, `door_open`, `lever_pull`, `checkpoint`.
4. **Agua:** `splash_in`, `splash_out`, `swim`, `underwater_bubbles`, `waterfall_loop`, `water_jet`.
5. **Menús:** `ui_move`, `ui_select`, `ui_back`.
6. **Enemigos y jefe:** `enemy_hurt`, `enemy_die`, `golem_roar`, `golem_shockwave`.
7. El resto.

## 4. Dónde conseguir efectos
Se pueden generar o descargar: **ElevenLabs Sound Effects** (por texto), **Freesound.org** (revisa la licencia: CC0 o CC-BY), **Kenney.nl** (paquetes gratis), **sfxr/jsfxr/Bfxr** (estilo retro, para pixel art), o grabarlos tú mismo. Guarda siempre de dónde salió cada uno para los créditos.
