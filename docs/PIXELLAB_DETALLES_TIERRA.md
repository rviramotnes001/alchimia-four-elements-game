# Detalles de la tierra (Pixellab) — lista de generación

Objetivo: dar vida a los bordes del terreno (como los juegos de referencia): pasto que cuelga, rocas grandes y
raíces. El interior de la tierra se queda oscuro liso. Estas piezas se colocan solas en todas las salas.

## Estilo (igual que el tileset del bosque: `art/Tiles/Forest/Main Grass.png`)
- Escala del mundo: **1 pixel del dibujo = 1 pixel del juego** (NO al doble, como Erek). Pixel grueso, sin
  antialiasing, contorno oscuro de 1 px donde haga falta, fondo transparente.
- Paleta del tileset (usar estos colores o muy cercanos):
  - Interior de la tierra: `#211b26`, `#27202b`
  - Piedra del borde: `#383236`, `#423c37`, `#4c463a`, `#554e3a`, `#645e42`
  - Pasto: `#133935`, `#1e554f`, `#28704b`, `#308747`, `#41ac4b`, `#50cb5a`
- Luz desde arriba. Que se vean bien encima del interior oscuro `#211b26`.
- Referencia visual: `art/Tiles/Forest/Main Grass.png` y `art/Tiles/Forest/Most Cave.png`.

## Fase 1 (las que más cambian el look)
| Archivo | Tamaño | Variantes | Descripción |
|---|---|---|---|
| `hanging_grass_00..02.png` | 32 x 16 | 3 | Pasto y musgo que cuelga por debajo de una orilla de tierra: arriba recto (se pega al borde), abajo mechones irregulares de distinto largo. Verdes de la paleta, algunas hojitas más claras. |
| `big_rock_00..02.png` | 32 x 24 | 3 | Roca grande y redondeada medio enterrada en la tierra (asoma desde la pared). Tonos de la piedra del borde, un poco de musgo verde arriba en 1 de las 3. |
| `roots_00..02.png` | 16 x 32 | 3 | Raíces de árbol saliendo de una pared de tierra y colgando hacia abajo, finas y retorcidas, café oscuro con luces café claro. |

## Fase 2 (después, si gustan)
| Archivo | Tamaño | Variantes | Descripción |
|---|---|---|---|
| `wood_post_00..01.png` | 16 x 48 | 2 | Poste de madera clavado en el borde de un acantilado, con cuerda enrollada; uno con la cuerda colgando. |
| `flower_bush_00..01.png` | 32 x 24 | 2 | Arbusto pequeño con flores o bayas rojas, para poner encima del pasto. |

## Dónde guardar
`art/Decorations/earth/<archivo>.png` (carpeta nueva). No borrar ni reemplazar nada. No hacer commits ni
cambiar de rama. Cuando estén, avisar: se conectan para que se coloquen solas (pasto colgante bajo cada
saliente, rocas y raíces en las paredes) y luego se pueden mover o quitar a mano.
