# Pixellab: paquete de flechas y flecha del arco

Reemplaza a `art/Collectibles/Quiver.png` (carcaj hecho a código, se reduce a 0.75 y por eso no combina) y a
`art/Player/Weapons/arrows/normal.png` (96 px reducida a 0.22, borrosa). Las dos en una hoja para que sean la misma flecha.

Hoja: `art/Collectibles/arrows_sheet.png`, **64×32**, 2 celdas de 32×32, fondo transparente, a tamaño final.
- Celda 1: paquete de flechas atadas, ~20×26 px, centrado y apoyado abajo.
- Celda 2: una flecha sola, ~22×7 px, horizontal, punta a la derecha, centrada.

> Pixel art sprite sheet, exactly 64x32 pixels, transparent background, 2 cells of 32x32 in one row. Cozy fantasy forest style. Cell 1: a small bundle of five wooden arrows tied together with a brown leather strap and a small bronze buckle, standing slightly tilted, steel arrowheads pointing up, blue-grey feathers at the bottom, about 20x26 pixels, centered, resting near the bottom of the cell. Cell 2: one single arrow of the same design, perfectly horizontal, pointing right, about 22x7 pixels, centered: steel arrowhead, reddish-brown wooden shaft, blue-grey feathers. Same colors in both cells, 3-4 shades per color, 1px dark outline, no anti-aliasing, no glow, no shadow, no text, top-left light.

Al tenerla: cortar la hoja, usar el paquete a escala 1 en `Pickup` (hoy 0.75) y la flecha a escala 1 en `Arrow`
(hoy `SPRITE_SCALE` 0.22, `TIP` y el recorte de la punta dependen de ese tamaño). Las flechas de elemento siguen con su arte por ahora.

# Flechas de elemento (22 dic)
La hoja de arriba ya está conectada. Faltan las 4 de elemento: hoja `art/Player/Weapons/arrows/elements_sheet.png`, **128×64**,
4 columnas (cuadros de vuelo en bucle) × 4 filas (Agua, Tierra, Fuego, Aire), celdas de 32×16, fondo transparente.
Imagen de referencia: `art/Player/Weapons/arrows/_ref_elementos.png` (la flecha normal ya puesta en las 16 celdas, x 8–29, y 4–10).
La flecha no se mueve dentro de la celda: solo cambia el efecto. La punta siempre en el mismo píxel (el juego la usa para clavarla).

> Pixel art sprite sheet, exactly 128x64 pixels, transparent background, 4 columns x 4 rows, cells of 32x16. Use the reference image: it already has the same arrow in every cell. Keep that arrow's exact size, position, silhouette and 1px dark navy outline in all 16 cells, pointing right; only recolor it and add a small elemental effect. Each row is one element, each column is one frame of a 4-frame looping flight animation: the arrow stays perfectly still, only the effect moves. The effect stays inside the cell, mostly behind the feathers and along the shaft, and never covers or extends past the arrowhead tip. Row 1 WATER: arrowhead of clear blue water with a white highlight, turquoise feathers like small wave crests, a thin ribbon of water around the shaft, 2-3 droplets trailing behind; colors #3ed6c8, #2f6fd8, white. Row 2 EARTH: chipped grey stone arrowhead with a little moss, brown wooden shaft with a thin green vine, leaf-shaped feathers, 2-3 tiny leaves and pebbles trailing behind; mossy green, brown, grey. Row 3 FIRE: glowing ember arrowhead, dark charred shaft with orange cracks, flame-shaped feathers, short flames and 2-3 sparks trailing behind; colors #e0382b, orange, #f5c63a. Row 4 AIR: pale crystal arrowhead, light wooden shaft, white feathers with curled tips, one thin swirl of wind around the shaft and short wind lines trailing behind; colors #2a9d9d, pale cyan, #f2f7f7. 3-4 shades per color, solid pixels only, no anti-aliasing, no soft glow, no shadow, no text, top-left light.
