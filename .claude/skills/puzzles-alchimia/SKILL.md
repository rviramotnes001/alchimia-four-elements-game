---
name: puzzles-alchimia
description: Diseñar, construir, revisar o ajustar puzzles de Alchimia: The Four Elements (cualquier capítulo). Úsalo antes de crear un puzzle nuevo, rehacer uno o revisar los puzzles de un capítulo.
---

# Puzzles de Alchimia

Guía de diseño y de trabajo para los puzzles de este juego (Godot 4, plataformas 2D, 640x360). Junta los
principios del artículo "Designing Video Game Puzzles" (Game Developer) con lo aprendido en el Capítulo 1.
El creador habla español: todo lo que le digas, en español. Él decide; tú propones, construyes y compruebas.

## 1. Principios (qué hace bueno a un puzzle)

1. **Un puzzle es una idea, no una puerta.** "Golpea la palanca y se abre" no es un puzzle; es un respiro.
   Úsalo a propósito para descansar entre retos, nunca para rellenar.
2. **Se razona, no se adivina.** Los estados simples (encendido/apagado) llevan a probar al azar. Arréglalo:
   - mostrando la regla en el mundo (carteles de efecto en cada válvula, flechas entre pilares, puntos que
     dicen qué lámparas cambia cada válvula), o
   - dando una pista aparte que el jugador debe emparejar (mural con el orden de las runas en otra sala).
3. **Enseñar → combinar → sorprender.** Cada mecánica aparece primero sola y fácil (en un sitio seguro),
   luego combinada con otra, y al final con un giro. Mapa por sectores de un capítulo:
   primer sector enseña, los del medio combinan, el último usa todo (final antes del jefe).
4. **Piensa al revés.** Define primero la solución y después pon obstáculos que la escondan o que cierren los
   caminos obvios. Lista los pasos de la solución: los pasos triviales son donde añadir interés.
5. **Construye desde un límite.** "No llegas saltando" → la salida es otra herramienta (flecha, plataforma).
6. **Pensamiento no lineal.** Los mejores puzzles piden volver atrás o deshacer algo (bajar una plataforma
   que ya subiste, ir de una isla a otra para disparar). Reutiliza objetos en un papel nuevo (las islas del
   cofre son también el punto desde donde se dispara).
7. **Engañar sin hacer trampa.** Una solución falsa puede parecer más probable; un "señuelo" debe ser
   justo. Nada de información escondida que el jugador no pueda ver.
8. **Intelectual, no de reflejos.** Una vez sabes la solución, ejecutarla debe ser fácil: márgenes amplios en
   saltos y disparos (al menos 6–8 px de holgura), nada de pixel perfect. Las cuentas atrás premian pensar
   (p. ej. descubrir que desde el centro se alcanza todo), no correr perfecto.
9. **Feedback claro.** Acierto = sonido + brillo; fallo = temblor + sonido + volver al estado anterior SIN
   castigo (sin daño, devolviendo lo gastado). Un fallo debe decir por qué falló.
10. **Sin atascos.** Desde cualquier estado alcanzable debe poder llegarse a la solución. Compruébalo por
    script (sección 4). Busca atajos: un atajo rompe la curva de dificultad.
11. **El tema da sentido.** La presa la construyó el pueblo antiguo, las runas son del guardián, el altar del
    lago. Las pistas son frases de lore cortas (carteles con "Leer"), nunca la solución.
12. **Curva con respiros.** No una subida perfecta: alterna difícil/fácil, sobre todo tras una mecánica nueva.
13. **Recompensa opcional.** Una variante más difícil o un rincón escondido lleva a un cofre o a una pista.

## 2. Vocabulario del juego (Capítulo 1, antes de tener elementos)

Herramientas del jugador: espada, arco (flechas limitadas, 10), salto, dash (L / botón 5, un dash en el aire).
Números para calcular alcances (revisa `scripts/player.gd` por si cambiaron):
- Salto: apex ≈ 57 px (jump_velocity -320, gravity_up 900). Velocidad 130 px/s. Dash 330 px/s, 0.28 s.
- Flecha: sale en (15, -17) desde los pies y vuela RECTA; solo cae al acabarse su alcance. Toque rápido: al frente,
  230 px/s, 364 px. Mantener (carga completa 0.7 s): se apunta de 70° arriba a 40° abajo, 330 px/s, 560 px.
  Atraviesa los objetos de escenario (runas, palancas) y las plataformas de un solo sentido desde abajo y de lado;
  se clava en paredes, suelo y dianas (se recoge; en una diana vuelve sola a los 12 s).
- Como se puede apuntar, una diana alta ya no obliga a subir: para eso, tápala con roca sólida desde el suelo.
- Espada: caja (6..50, -38..-4) desde los pies; saltando llega ~95 px por encima de los pies.
- Objetivo alto "solo con flecha": su caja debe quedar por encima de lo que alcanza la espada saltando y
  dentro de la altura de flecha desde el punto de disparo pensado.

Piezas (escenas en `scenes/`, scripts en `scripts/`). Desde el 14 dic palancas, válvulas, runas, árboles de color
y pilares se usan con **E** (grupo `usable`, `use()`): Erek tiene que poder pararse a ≤26 px en horizontal y con la
pieza a ≤64 px sobre sus pies. La espada y las flechas ya NO las activan (solo las dianas, con flecha). Al diseñar
alcances, usa esa regla en vez de "golpe saltando":
| Pieza | Script / escena | Uso |
|---|---|---|
| Palanca | `water_switch.tscn` | se usa con **E** de pie junto a ella; `one_shot`, `targets`, `inverse_targets`, `auto_reset_time` (cuenta atrás con aviso), `arrow_only` (= **diana**, símbolo rojo/blanco, solo flechas, la espada rebota) |
| Grupo de palancas | `lever_group.gd` | abre cuando TODAS están activas a la vez (dianas con tiempo) |
| Compuerta | `gate.tscn` | `height_tiles`, `open_height`, `closed_y`; recuerda su estado |
| Placa de presión | `pressure_plate.tscn` | `latch_time` |
| Runas / árboles de color | `rune.tscn`, `color_tree.gd` + `sequence_lock.tscn` | `order`; `hide_hint = true` si el orden está en un mural de otra sala (`rune_mural.gd`) |
| Válvula | `valve.tscn` | señal `pulled`; `effects` para la presa |
| Plataformas elevadoras | `platform_puzzle.gd` + `lift_platform.tscn` + `dam_shelf.tscn` | cada válvula hija mueve varias plataformas (`effects`), con carteles de colores automáticos |
| Lámparas (lights out) | `lamp_puzzle.gd` | 5 válvulas en círculo |
| Pilares giratorios | `pillar_puzzle.gd` | símbolos contra un mural |
| Piedra de ofrendas | `offering_stone.gd` + `number_mural.gd` | cantidad exacta de esencias; la cifra está en murales de otras salas |
| Roca elemental | `element_rock.gd` | depositar esencias |
| Cartel de lore | `lore_plaque.gd` | `text` = clave de `translations/texts.csv` |
| Pista de zona | `tutorial_hint.gd` (`text_key`) | texto automático al entrar |
| Plataforma móvil / que cae | `moving_platform.tscn` (`travel`, `crumble`) | |
| Pinchos | `hazard.tscn` | |
Ayuda: `PuzzleSpace.clear_decor(self, radio)` oculta (sin borrar) adornos pequeños que tapen el puzzle.

Lenguaje visual fijo (no lo cambies sin hablarlo): diana roja = solo flechas; carteles oscuros con borde
de cobre = "qué hace esta pieza"; lámpara encendida = esa parte ya está bien; ▲/▼ de color = sube/baja.

## 3. Proceso para un capítulo nuevo

1. Lee `docs/CAPITULO*_SALAS.md` y audita lo que hay: `python3 scripts/audit_puzzles.py rooms/*.tscn`
   (copia en `.claude/skills/puzzles-alchimia/scripts/`). Señala relleno, copias, piezas ilegibles, atajos.
2. Propón al creador una tabla por sector (tema → qué aprende el jugador → puzzle por sala), con lo que
   quitarías y qué pones en su lugar. Espera su visto bueno antes de construir. Pregunta por pistas de lore.
3. Si hace falta arte, dile exactamente qué piezas generar en Pixellab (tamaño en px, estilo piedra + cobre +
   turquesa) — él lo genera con su Claude Code; tú nunca usas ni pides el token de Pixellab.
4. Construye sector por sector, en una rama (no en `main`). Todo el puzzle como nodos en la escena para que
   el creador pueda moverlo en el editor; nada de piezas creadas solo por código si van en el mundo.
5. Comprueba (sección 4) y enséñale capturas. Merge a `main` solo cuando él diga.

## 4. Cómo comprobar (obligatorio antes de enseñar)

- **Solución y atascos por script:** modela estados (niveles, encendidos, posición del jugador en "sitios"
  alcanzables) y haz BFS: solución mínima, número de pasos y que desde todo estado alcanzable se llegue a
  la meta. Ejemplo: `scripts/solver_plataformas.py` (presa de C5). Incluye TODOS los suelos y repisas
  cercanos: en C5 un suelo alto olvidado permitía saltarse el puzzle.
- **En el juego** (godot-ai): `project_run(mode="custom", scene=..., autosave=false)` — con autosave el
  editor puede guardar la sala abierta con datos rotos (enemigos con propiedades corruptas). Revisa
  `git diff` de la sala antes de commitear: no debe haber `Object(` ni cambios en enemigos que no tocaste.
- Prueba flechas creando `scenes/arrow.tscn` en la altura exacta del disparo (de pie y en el punto más alto
  del salto) y comprueba qué se activa y qué no. Comprueba que la espada NO resuelve lo que es de flecha.
- Comprueba cuentas atrás (que se apagan) y que al volver a la sala lo resuelto sigue resuelto.
- Mira que los enemigos no estén donde se mueven plataformas (una rata en el foso salió volando).
- Captura de pantalla de cada puzzle; revisa que ningún árbol o adorno lo tape.

## 5. Reglas del proyecto

- No borres arte ni scripts viejos; quitar nodos de una sala se pregunta antes.
- Commits solo con rutas concretas (nunca `git add -A`), sin `art/*/_pixellab/` ni salas que el creador
  tenga modificadas por su cuenta (pregunta si hay cambios suyos sin guardar en esa sala).
- Textos nuevos en `translations/texts.csv` (inglés y español).
