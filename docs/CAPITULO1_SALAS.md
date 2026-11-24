# Capítulo 1: Bosque Cristalino — lista de salas (propuesta, 22 nov 2026)

Regla central (decidida el 22 nov): **el jugador NO tiene Agua hasta derrotar al Gólem**. Antes del jefe todo se resuelve con espada, arco y entorno. Después del jefe recibe el elemento Agua (Respiración acuática + Riego) y vuelve a abrir secretos. El Capítulo 2 (cuevas) queda fuera de este documento.

Total: **22 salas principales + arena del Gólem + 4 salas secretas**. Las salas se generan con `SectorABuilder` y el creador las limpia/decora a mano; este documento se ajusta con lo que él pida.

## Mecánicas disponibles antes del jefe
| Mecánica | Estado |
|---|---|
| Palanca (golpe de espada o flecha) + compuerta de piedra | hecha (B1) |
| Plataformas móviles con tiles del bosque | hecha |
| Checkpoints, islas de un solo sentido, pendientes | hechas |
| Placa de presión | por hacer |
| Llave + cerradura | por hacer |
| Caja empujable | por hacer |
| Plataforma que cae | por hacer |
| Piedra elemental (se llena con piezas y esencias) | por hacer |
| Antorchas (prender/apagar) | existe como elemento; se reservan para después del jefe |

## Salas
| # | Sala | Sector | Puzzle / reto | Enemigos | Se colecta |
|---|---|---|---|---|---|
| 1 | A1 Sendero | A | Tutorial de movimiento | Rata x2 | Monedas |
| 2 | A2 Altar del bosque | A | Tutorial de combate | Mandrágora, ratas | Monedas |
| 3 | A3 Ladera | A | Subida por terrazas | Ratas, mandrágora | Esencia |
| 4 | B1 Claro de la palanca | B | Palanca abre la compuerta | Ratas | Esencia, monedas |
| 5 | B2 Cruce del Claro | B | Hub con 3 caminos (C, D, E cerrados al inicio) | Pocos | Monedas |
| 6 | B3 Pozo de raíces | B | Vertical con plataformas móviles | Avispa | Esencia |
| 7 | B4 Santuario de las piedras | B | Muestra 3 piedras elementales vacías (meta del capítulo) | Ninguno | Lore |
| 8 | C1 Orilla | C | Combate, primer lobo | Lobo, rata | Monedas |
| 9 | C2 Puente roto | C | Palanca baja el puente + plataformas móviles | Avispa | Esencia |
| 10 | C3 Tras la cascada | C | Hay una entrada bloqueada (se abre con Agua al volver) | Gota | Monedas |
| 11 | C4 Cueva del río | C | Placas de presión | Lobo | Esencia |
| 12 | C5 La presa | C | Puzzle largo con palancas en orden | Lobo, avispa | **Pieza de puzzle 1** |
| 13 | D1 Entrada a las raíces | D | Combate en terrazas | Sátiro | Monedas |
| 14 | D2 Túnel de raíces | D | Vertical, plataformas que caen | Mandrágoras | Esencia |
| 15 | D3 Jardín de mandrágoras | D | Combate + palanca en el centro | Mandrágoras x4 | Monedas |
| 16 | D4 Sala de la llave | D | Llave y cerradura | Sátiro | Llave |
| 17 | D5 Guardián de las raíces | D | **Mini-jefe** | Sátiro anciano | **Pieza de puzzle 2** |
| 18 | E1 Sendero al lago | E | Descenso, enemigos mixtos | Lobo, avispa | Esencia |
| 19 | E2 Piedras elementales | E | Se llenan con piezas y esencias, abre el paso | Ninguno | — |
| 20 | E3 Plataformas del lago | E | Plataformas móviles largas | Avispas | Monedas |
| 21 | E4 Corredor del Gólem | E | Reto de combate, checkpoint y descanso | Mixtos | Pociones |
| 22 | E5 Antesala | E | Cutscene de entrada | — | — |
| — | **Arena del Gólem** | E | Jefe, 3 fases | Gólem de Agua | **Elemento Agua** |

## Salas secretas (se abren después del jefe)
| Sala | Se abre con | Premio |
|---|---|---|
| S1 Tras la cascada (junto a C3) | Respiración acuática | Mejora de vida |
| S2 Jardín de enredaderas (junto a D2) | Riego | Esencias |
| S3 Cueva sumergida (junto a E3) | Respiración acuática | Coleccionable |
| S4 Tronco hueco (junto a B3) | Riego | Esencias y monedas |

## Cómo seguimos
Se generan por sectores (B, luego C, D, E). Después de cada sector el creador revisa y decide qué rehacer a mano antes de pasar al siguiente.


## Estado (22 nov, 21:50) — borrador generado
- Generadas B2–E5 (18 salas) con terreno, enemigos dentro del presupuesto de `EnemyZones`, palancas, compuertas, plataformas móviles, checkpoints y árboles. Faltan: arena del Gólem y las 4 secretas.
- Cadena **lineal** (la sala "hub" B2 no tiene tres caminos todavía; B4 es una sala de paso). Las bifurcaciones llegarán con las salas secretas.
- Cambios respecto a la tabla de arriba, por no existir aún la mecánica: no hay placas de presión, llaves, cajas ni plataformas que caen. Se sustituyeron por **palancas en serie** y **elevadores/plataformas móviles** (C4, D4, D2, E4). D4 es provisional (la llave llegará después).
- No hay **piezas de puzzle** (C5, D5) ni **esencias** colocadas en ninguna sala: aún no existen sus escenas. D5 es una arena provisional con dos sátiros; el mini-jefe se hace aparte. E2 tiene las 3 piedras vacías de decoración y una compuerta con palanca provisional.
- Las puertas de E2 y las compuertas no recuerdan su estado al salir de la sala (pendiente conocido).
- Tamaños: B2 80x24, B3 64x36, B4 64x24, C1/C2/C4 80x28, C3 72x28, C5 90x28, D1/D4/D5 80x28, D2 64x36, D3 90x28, E1/E4 80x28, E2 70x28, E3 90x28, E5 64x24.
- Verificado por script: las 22 salas cargan, el jugador aparece sobre el suelo en todas, y todas las salidas son recíprocas. Probé en juego B1→B2 y vi C2 en pantalla. No recorrí cada sala jugando, así que algunas rutas pueden necesitar ajuste de saltos.

## Actualización 22 nov, noche
- **B2** ahora es una sala grande (144x54) con cuatro puzzles encadenados; es la plantilla de lo que se hará con las demás. Las otras (B3–E5) siguen como borrador pequeño y se rehacen con este estilo.
- Mecánicas nuevas disponibles: palanca que alterna / invierte / con tiempo, placa de presión (con retardo), runas en secuencia. Falta la caja empujable.
