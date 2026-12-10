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

## Estado del Capítulo 1 (revisión 10 dic 2026)
- Arte: Erek (32 px, simple) no combina con enemigos Pixellab (64–128 px) y los enemigos usan escalas
  mezcladas (0.5–1.0) → densidad de pixel inconsistente. Unificar escala; considerar Erek nuevo.
- Interior del suelo = bloque oscuro plano (hasta 40 % de pantalla). Usar textura "Cave back", degradado,
  raíces y piedras; subir cámara.
- Arena del Gólem sin identidad (igual que el bosque): necesita ruinas, agua, luz propia.
- Lo jugable se mezcla con el fondo (principio 1). Objetos viejos (pociones, carcaj, frutas) más simples
  que el arte nuevo. HUD: casilla de objeto vacía huérfana; avisos encima de la fila de esencias.
- Puertas que se abren lejos sin anuncio (principio 3): D1, E5.

## Cómo usarlo
1. Antes de diseñar algo, repasa los 13 puntos y anota qué pide cada uno para esa pieza.
2. Al revisar, haz capturas en el juego (`project_run` con `autosave=false`) y juzga cada principio.
3. Entrega al creador: lo que está bien, problemas ordenados por impacto, qué puedes hacer tú y qué
   necesita arte de Pixellab (con medidas), y espera su decisión.
4. Actualiza la sección "Estado" con lo que se resuelva o descubra.
