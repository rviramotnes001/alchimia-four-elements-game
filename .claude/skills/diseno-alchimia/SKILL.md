---
name: diseno-alchimia
description: Revisar o diseñar cualquier parte de Alchimia (salas, enemigos, jefes, sistemas, arte, HUD, sonido) con los 13 principios de gameplay. Úsalo al empezar un capítulo, una sala, un enemigo o al revisar el juego.
---

# Diseño general de Alchimia

Lista de control basada en "The 13 Basic Principles of Gameplay Design" (Game Developer), aplicada a este
juego. Para puzzles usa además el skill `puzzles-alchimia`. Todo lo que hables con el creador, en español.

## Los 13 principios, aplicados a Alchimia

**Dirección**
1. **Punto focal.** El jugador nunca adivina a dónde mirar. En cada pantalla lo jugable (Erek, enemigos,
   palancas, salida) debe destacar sobre el fondo: fondo más oscuro/azulado, primer plano con contraste,
   nada de árboles de color o adornos tapando piezas. Menos cielo vacío, la acción no pegada abajo.
2. **Anticipación.** Todo ataque y evento avisa antes: carga del jabalí, gesto del sátiro, ola del Gólem,
   compuerta que tiembla antes de cerrarse. Cada enemigo nuevo necesita su "telegrafía" (pose + sonido).
3. **Anunciar el cambio.** Si algo cambia fuera de pantalla, se muestra: al abrir una puerta lejana
   (diana de D1, ojos de E5), paneo breve de cámara (`camera_zone`/"Vistazo") o sonido + temblor. Lo raro
   se anuncia más fuerte que lo frecuente.
4. **Comportamiento creíble.** Todo reacciona como se espera: enemigos que caen de plataformas, ratas que
   no viajan en elevadores, esencias rechazadas que vuelven, enemigos débiles que huyen con poca vida.
5. **Eventos superpuestos.** Una sala no es "una cosa a la vez": ambiente (hojas, luciérnagas, agua),
   enemigo + puzzle, varias capas de parallax. Sin saturar.
6. **Física.** Gravedad, peso y rebote creíbles por defecto (postes en plataformas, retroceso al golpear);
   romperla solo a propósito (magia elemental).
7. **Sonido.** Cada pieza importante con su sonido; que se entienda sin mirar (válvula ≠ palanca ≠ runa).
   Volumen por distancia. No poner sonido a todo.

**Progresión**
8. **Ritmo.** Alterna tenso/tranquilo, abierto/cerrado, combate/puzzle/exploración. Respiros tras cada
   mecánica nueva; sala de descanso antes del jefe.

**Entorno**
9. **Espacio.** La sala se diseña según cuántos enemigos y qué acciones caben: arenas con espacio para
   esquivar y dashear, nada de enemigos dentro de puzzles que se mueven, cámara que muestre lo necesario.

**Método**
10. **Lineal vs. por componentes.** Al empezar un capítulo: tabla de sectores, mecánicas y salas (por
    componentes). Al pulir: arreglos puntuales (lineal). No mezclar ambas a la vez.

**Base**
11. **El jugador.** Toda idea se valida con cómo reacciona el jugador real: el creador prueba y decide.
    Si no funciona en la prueba, se cambia o se quita.
12. **Comunicación.** Lenguaje visual fijo (diana = flecha, carteles de efecto, lámpara = correcto) y
    explicar al creador cada propuesta con capturas antes de construir.
13. **Atractivo.** Cada momento necesita algo que enganche: temblor de cámara en impactos, hit-stop,
    destellos, recompensas. "Correr por un camino" es aburrido; "correr mientras algo te persigue" no.

## Diseño de salas: niveles y regreso (acordado con el creador, 12 dic 2026)
- Erek NO tiene poderes en el Capítulo 1: solo saltar, dash, espada y arco. Todo el camino principal del
  Capítulo 1 se resuelve con eso. Al vencer al Gólem recupera el Agua (chorro de agua + respiración acuática);
  el movimiento extra (doble salto) llega con el Aire, al final del juego.
- Cada sala plana se rediseña con dos caminos (bajo = el de siempre con su puzzle; alto = más difícil, con
  premio), techos/masas colgantes y muros que impiden saltarse rejas por arriba.
- Salto de Erek: sube 3 tiles SOLO pegado a la pared (escalón sin hueco). Con hueco de 1-2 tiles, máximo
  2 tiles de subida. Probar cada salto con input_sequence antes de entregar.
- Lugares "para después" (1-2 por zona): marcados con el SÍMBOLO DEL AGUA grabado y apagado (no brillan
  porque aún no se usan). Usan los poderes del Agua: planta seca que crece al regarla (para subir), fuego
  que se apaga, túnel bajo el agua. El premio es un cofre con una pieza de un puzzle que aún no se puede
  resolver (motivo para regresar en el Capítulo 2).
- Flujo: Claude dibuja el plano (vista lateral) y construye la primera versión con tools/room_carver.gd;
  el creador acomoda a mano.
- APROBADO por el creador (12 dic 2026), usarlo como base para el Capítulo 2: las salas con DOS CAMINOS hechas
  con más tiles (D3, B1, D5, E2, E5) fueron lo que más le gustó. Al diseñar las salas del Capítulo 2, repetir
  esa receta y subirla de nivel con los poderes del Agua:
  - camino bajo (principal, con su puzzle) + camino alto en escalones pegados a la pared, con cofre de premio;
  - techos y masas de roca colgantes que dan forma a la sala, y muros/dinteles que impiden saltarse las rejas;
  - repisas "teaser" que se ven desde abajo antes de poder alcanzarlas;
  - en el Capítulo 2 el tercer camino lo abre el Agua (planta que crece, fuego que se apaga, túnel bajo el agua)
    y debe llevar a los lugares marcados en el Capítulo 1 con el símbolo del agua.
  Herramientas ya hechas: tools/room_carver.gd (add_blocks) y tools/room_build.gd (build con cofres, semillas y
  enemigos). Ver los commits 027c821 (D3) y 9b0eeda (B1/D5/E2/E5) como ejemplo.

## Estado del Capítulo 1 (revisión 11 dic 2026)
Resuelto:
- Erek HD (escala 0.5, mismo detalle que los enemigos). Cámara más baja, mira al caer, "peek" arriba/abajo.
- Identidad por zona (SectorLook: luz, cielo, bruma, clima, tinte del terreno) + ruinas alquímicas (A) y piezas
  propias por zona (B–E, pilares del Gólem en E5). Regla: lo que brilla se usa; la decoración no brilla.
- Lo jugable destaca: "Decor" detrás de Erek/enemigos, contorno de 1 px en enemigos, se compensan en la penumbra.
- Puertas lejanas se anuncian con la cámara (Erek queda quieto mientras). Murales de pista sobre pedestal.
- Enemigos de tierra que caen al agua o se pierden vuelven a su sitio; lobo/sátiro se voltean al golpe.
Pendiente:
- Sonido: sin aviso sonoro en las cargas de enemigos (lobo, sátiro, mandrágora); válvula suena igual que
  palanca; pasos (step_grass/step_stone/step_water existen) sin usar; música "combate" sin usar; sin volumen
  por distancia.
- Comportamiento: enemigos débiles no huyen; ratas/avispas sin reacción especial.
- Arena del Gólem (sala `golem`): decoración propia puesta el 16 dic (nodo `Santuario`, sin pasto ni árboles dentro). Tierra con color (`earth_shade`): apagada,
  no convenció. Ataque nadando: para más adelante (necesita animación swim_attack).
- Objetos viejos (pociones, carcaj, frutas) más simples que el arte nuevo; repetición de letrero/farol.

## Revisión 21 dic 2026
Resuelto: reparto de enemigos por presupuesto (E4 ya tiene combate, menos plantas y ratas, ranas en C/D), cofres 41→36
(nichos de reserva no cuentan), menú de pausa con marco, HUD con placas, contorno en Erek, avisos sonoros de planta y rana,
islas chicas de A3 con terreno propio (Island Grass). Pendiente: A2 y B1 pasan su presupuesto (salas hechas a mano);
enemigos débiles que huyen; idioma por defecto (el juego arrancó en inglés); revisar inventario.

## Cómo usarlo
1. Antes de diseñar algo, repasa los 13 puntos y anota qué pide cada uno para esa pieza.
2. Al revisar, haz capturas en el juego (`project_run` con `autosave=false`) y juzga cada principio.
3. Entrega al creador: lo que está bien, problemas ordenados por impacto, qué puedes hacer tú y qué
   necesita arte de Pixellab (con medidas), y espera su decisión.
4. Actualiza la sección "Estado" con lo que se resuelva o descubra.
