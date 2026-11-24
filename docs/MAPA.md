# Mapa de salas y conexiones

Actualizado 2026-11-21. Cada flecha es un `RoomExit`; el nombre entre paréntesis es el spawn de destino.

```
 Sector A - Camino de entrada
 ┌──────────────┐        ┌──────────────┐        ┌───────────────────┐
 │ A1  80x24    │ ─────► │ A2  80x24    │ ─────► │ A3  64x40         │
 │ (inicio)     │ ◄───── │ combate      │ ◄───── │ Subida al Claro   │
 └──────────────┘        └──────────────┘        └───────────────────┘
        A1.right → A2 (left)   A2.right → A3 (left)    A3.right → B1 (left)
        A2.left  → A1 (right)  A3.left  → A2 (right)
```

| Sala | Tamaño (tiles) | Entradas (spawn) | Salidas |
|---|---|---|---|
| a1 | 80x24 | default (inicio), right (desde A2) | right → a2 |
| a2 | 80x24 | left (desde A1), right (desde A3) | left → a1, right → a3 |
| a3 | 64x40 | left (desde A2), right (desde B1) | left → a2, right → b1 |
| b1 | 80x24 | left (desde A3), default | left → a3 (la derecha queda con muro hasta que exista B2) |

Enemigos (2026-11-21): A1 = 2 ratas; A2 = mandrágora (altar) + 2 ratas; A3 = 2 ratas + mandrágora. Los vencidos no reaparecen durante la partida (aún no se guarda en disco).

Salas rediseñadas el 2026-11-21: A1 sendero bajo sauces; A2 altar del bosque; A3 ladera de 6 terrazas con mirador. A1 está editada a mano (no regenerar).

Sector B (Claro Cristalino, salas 4-7): B1 hecha (22 nov), cuelga de la cima de A3; faltan B2 a B4/B7.
B1: meseta con checkpoint `claro`, palanca (golpe de espada o flecha) + compuerta alta. Sin Agua: el elemento se obtiene al derrotar al Gólem. Lista completa del capítulo en `docs/CAPITULO1_SALAS.md`. Arte provisional (piedra elemental vacía + orbe de agua, polígonos para el interruptor y la compuerta).
Pendiente además: después C, D y E (ver GDD sección 5).

Checkpoints: A2 `altar` (440,275, reliquia azul) y A3 `mirador` (920,213).


## Capítulo 1 completo (borrador generado el 22 nov 2026)
Cadena lineal con salidas izquierda/derecha (los secretos futuros usarán salidas arriba/abajo):

```
A1 → A2 → A3 → B1 → B2 → B3 → B4 → C1 → C2 → C3 → C4 → C5 → D1 → D2 → D3 → D4 → D5 → E1 → E2 → E3 → E4 → E5 → (arena del Gólem, pendiente)
```
Cada flecha es de ida y vuelta (verificado por script: todos los destinos y spawns existen y son recíprocos). Detalle de cada sala en `docs/CAPITULO1_SALAS.md`. Se generan desde `tools/chapter1_rooms.gd` con `SectorABuilder.build_only(tree, &"id")` o `build_chapter1(tree)` (¡sobrescribe las salas! una vez que el creador las edite a mano, no regenerar).
