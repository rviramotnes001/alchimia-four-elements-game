# Pixellab: cofres y llaves del Capítulo 1

Tema del capítulo 1: bosque con ruinas, musgo, raíces, piedra gris y esmeralda, agua. Paleta cálida de madera y bronce para que se lean sobre el fondo verde.
Pedir SIEMPRE al tamaño final. Fondo transparente. Luz desde arriba a la izquierda. Contorno oscuro de 1 px, sin anti-aliasing.

## 1) Hoja de cofres (160×32): `art/Decorations/Chest_ch1.png`
5 cuadros de 32×32 en fila, igual que el actual (`Chest.png`). El cofre queda centrado y apoyado en la base del cuadro.
Orden: 1 cerrado · 2 la tapa empieza a subir · 3 entreabierto · 4 casi abierto · 5 abierto del todo (interior oscuro).

> Pixel art sprite sheet, exactly 160x32 pixels, transparent background, 5 frames of 32x32 in one row. A small treasure chest of an overgrown forest ruin: dark weathered wood planks with patches of green moss on the lid and corners, aged grey iron bands, a small plain iron latch in the middle of the lid front (no ring, no ornament), tiny vines hanging on one side, a few small green leaves. Frame 1 closed; frame 2 lid starts lifting; frame 3 lid half open showing a dark inside; frame 4 lid almost fully open; frame 5 lid fully open, dark empty inside. Same chest in every frame, same position and size, front view, 3-4 shades per color, 1px dark outline, no anti-aliasing, top-left light.

## 2) Frente del cofre (30×16): `art/Decorations/Chest Component/front_chest_ch1.png`
Es la parte de abajo/frente que tapa el botín que sale. Debe coincidir EXACTO con el cuerpo del cofre de la hoja anterior.

> Pixel art, exactly 30x16 pixels, transparent background. The lower front part of the same mossy wooden forest-ruin chest (planks, moss at the bottom corners, grey iron band along the bottom edge), front view, flat top edge, 1px dark outline, no anti-aliasing.

## 2b) Placas de cerradura (64×16): `art/Decorations/locks_ch1.png`
Una placa por llave, con la MISMA figura que el arco de su llave. Se pone encima del cofre y sigue a la tapa. Orden: Raíz · Cascada · Cripta · Santuario.

> Pixel art sprite sheet, exactly 64x16 pixels, transparent background, 4 small metal lock plates for a treasure chest, each about 12x12 pixels centered in its own 16x16 cell, front view, a small keyhole in each, 1px dark outline, no anti-aliasing, 3-4 shades per color, top-left light. Plate 1 "Root": dark brown twisted root knot with an emerald gem. Plate 2 "Waterfall": pale silver-blue plate shaped like a water drop with a cyan gem. Plate 3 "Crypt": gold plate shaped like a small skull with a violet gem. Plate 4 "Sanctuary": gold plate shaped like a sun with a warm yellow gem. Same style and size in all four, matching the shapes of the key bows.

## 3) Hoja de llaves (128×16): `art/Collectibles/Keys/keys_ch1.png`
4 llaves, una por cuadro de 32×16, centradas, apuntando a la derecha (como las actuales). Generarla después de las placas (usarlas de referencia: mismo arco que su cerradura). Se tiñen del color de su llave, así que dibújalas con su color propio.
Orden: 1 Raíz · 2 Cascada · 3 Cripta · 4 Santuario.

> Pixel art sprite sheet, exactly 128x16 pixels, transparent background, 4 ornate fantasy keys, each about 26x11 pixels centered in its own 32x16 cell, all pointing right (bow on the right, teeth on the left), 1px dark outline, no anti-aliasing, 3-4 shades per color, top-left light. Key 1 "Root": twisted dark-brown root-shaped shaft with a small green leaf and an emerald gem in the bow. Key 2 "Waterfall": pale silver-blue key with a water-drop shaped bow and a cyan gem. Key 3 "Crypt": heavy gold key with a small skull-shaped bow and a violet gem. Key 4 "Sanctuary": golden key with a sun-shaped bow and a warm yellow gem. Same style and size in all four.

## Cuando las tengas
Avísame y las conecto: el cofre usará `Chest_ch1.png` (y más adelante un `style` por capítulo, p. ej. `Chest_ch2.png`), y cada llave de `KeyDB` tomará su cuadro de la hoja (y se verá también en el inventario y en el cartel de "Obtuviste").

## Versión en UNA sola hoja (la recomendada, ahorra créditos): `art/Decorations/chapter1_chests_keys.png` (160×64)
- Fila 1 (y 0-31): cofre, 5 cuadros de 32×32.
- Fila 2 (y 32-47): llaves Raíz/Cascada/Cripta/Santuario en celdas de 32×16 (x 0-127) + frente del cofre 30×16 (x 128-157).
- Fila 3 (y 48-63): placas de cerradura en celdas de 16×16 (x 0-63).
Se corta con un script a las piezas de arriba; si Pixellab desacomoda, se reacomoda al cortar. El prompt completo se dio en el chat del 20-dic.
