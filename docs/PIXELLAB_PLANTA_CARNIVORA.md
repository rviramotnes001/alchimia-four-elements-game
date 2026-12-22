# Planta carnívora (reemplaza a la mandrágora en el bosque) — Pixellab

## Comportamiento (lo que yo programo cuando haya arte)
- **Fija en el suelo**, sin perseguir. Es un obstáculo: ocupa su espacio y castiga al que pasa pegado.
- Reposo: tallo meciéndose, boca cerrada. Si Erek entra a ~70 px: se prepara (abre la boca) y muerde estirando el tallo ~40 px hacia él, luego se repliega y descansa (ventana para atacarla).
- Vida 4, se puede PISAR solo cuando está replegada; dispara su mordisco con aviso de 0.4 s (se puede esquivar).
- Se coloca en la sala como la mandrágora (mismo tamaño de colisión aprox.).
- El hongo de esporas queda reservado para las Cuevas (Capítulo 2).

## Hoja única (ahorra créditos): `art/Enemies/Forest/CarnivorousPlant/plant_sheet.png`
512×256 px, celdas de 64×64, 4 filas. Mirando a la DERECHA, pies/raíz en la fila de abajo de cada celda, centrada.
- Fila 1: idle, 6 cuadros (se mece).
- Fila 2: attack, 7 cuadros (prepara abriendo la boca → muerde estirándose → se repliega).
- Fila 3: hurt, 3 cuadros.
- Fila 4: die, 8 cuadros (se marchita y se desploma hasta quedar un brote seco).

> Pixel art sprite sheet, exactly 512x256 pixels, transparent background, grid of 64x64 cells, 4 rows. A single carnivorous plant enemy for a cozy forest metroidvania, side view facing right: a thick curved green stem rooted in the ground (bottom of the cell), two large leaves at the base, and a big bulb-shaped head with a wide mouth lined with small pale teeth, deep red-pink inside, a few spore speckles, small purple-blue tint on the leaves to match a moody forest at dusk. Crisp 1px dark outline, no anti-aliasing, 3-4 shades per color, top-left light, same character and size in every frame, roots always on the bottom row. Row 1: idle, 6 frames, stem swaying slightly with the mouth closed. Row 2: attack, 7 frames: mouth opens wide, head pulls back, then snaps forward stretching the stem about 20 pixels toward the right with a bite, then slowly recoils. Row 3: hurt, 3 frames, head recoils and flashes lighter. Row 4: die, 8 frames, the plant wilts, the head droops and falls, leaves turn brown, ending as a small dry sprout stump.

## Ataque largo (21 dic 2026)
Archivo esperado: `art/Enemies/Forest/CarnivorousPlant/plant_attack_long.png` — tira de 8 cuadros de 96x64 (768x64).
La base del tallo va SIEMPRE en el mismo punto (x≈22, abajo) en todos los cuadros; la planta mira a la DERECHA.
Usar el cuadro 0 del idle (plant_sheet.png) como imagen de referencia de estilo.

Prompt:
pixel art carnivorous plant enemy, side view facing right, same design as reference: round green bulb head with red lips and sharp teeth, curved green stem, dark leaves at the base. Attack animation, 8 frames: 1-2 head pulls back and crouches low (anticipation), 3 mouth opens wide, 4-5 stem stretches far to the right and the head lunges forward horizontally with jaws wide open, 6 jaws snap shut at full reach, 7-8 stem pulls back to the idle pose. Leaves and base stay planted in the same spot in every frame. Clean dark outline, limited palette matching the reference, transparent background, no shadow, no motion blur.
