# Prompts para Pixellab (pendientes al 14 dic 2026)

Reglas comunes:
- Fondo transparente, pixel art nítido, sin suavizado, contorno oscuro de 1 px, 3–4 tonos por color.
- Erek: generar a partir del personaje base ya aprobado (mismo de `art/Player/hd/idle`), mirando a la DERECHA,
  lienzo 64×64, Erek de ~52–56 px con los pies en la fila de abajo y centrado. En el juego va a escala 0.5.
- Objetos del mundo (losas, adornos, objetos): se usan a tamaño real (escala 1), del tamaño indicado.
- Nombres: `<anim>/<anim>_00.png, _01.png…`. Cuando estén, avisa y los conecto.

Descripción de Erek (pegar igual en todas sus animaciones):
> Young adventurer boy, spiky golden-blond hair, red tunic with a brown belt, dark teal hooded cape, brown
> trousers and boots, determined friendly face. Side view platformer character, facing right, crisp 1px dark
> outline, rich but natural colors, pixel art, transparent background.

---------------------------------------------------------------------------------------------------------
## 1. AHORA (lista de bugs)

### 1.1 Erek — `use` (usar palanca/válvula/runa/pilar) · 6 cuadros · 64×64 · `art/Player/hd/use/`
> [Descripción de Erek]. Generic "use / interact" action: he takes a small half-step forward, reaches out with his
> free hand at chest height and pushes or turns something in front of him, then returns to the idle pose. Sword
> stays sheathed on his back like in idle. Feet planted on the bottom row. 6 frames, not looping, last frame
> identical to the first idle frame.

### 1.2 Losa de mural — `art/Puzzle/mural_stone.png` · 64×48 · 1 imagen
> Ancient carved stone tablet standing on the ground, front view, side-scroller forest game prop. Blue-grey stone
> like natural cave rock, irregular chipped edges, a few cracks, green moss growing on the top edge and one corner,
> flat bottom resting on the ground (bottom row = ground). A smooth, slightly recessed flat face in the center
> (about 44×20 px, at mid height) left EMPTY for carved symbols. No metal, no rivets, no glow, no text.
> Pixel art, crisp 1px dark outline, 3–4 shades, transparent background.

---------------------------------------------------------------------------------------------------------
## 2. Erek — animaciones que faltan (bitácora)

### 2.1 `cast` (lanzar poder elemental, tecla K) · 7 cuadros · 64×64 (96×96 si el gesto no cabe)
> [Descripción de Erek]. Casting an elemental power: he plants his feet, pulls his free hand back to the chest,
> then thrusts the open palm forward at chest height and holds it a moment, then relaxes back to idle. No magic
> effect drawn (the game adds the element color and effect). Sword sheathed. 7 frames, not looping.

### 2.2 `crouch` (agacharse) · 3 cuadros · 64×64
> [Descripción de Erek]. Crouching down: knees bend, body lowers, cape settles on the ground behind him. Frames:
> start, mid, fully crouched (hold pose). Feet stay on the bottom row. Sword sheathed.

### 2.3 `swim_attack` (ataque nadando, para el Capítulo 2) · 8 cuadros · 128×128
> [Descripción de Erek]. Swimming horizontally underwater (same body angle as his swim animation) and doing a quick
> forward sword slash while swimming, cape and hair floating. Same character size as the 64 px animations,
> centered in the canvas. 8 frames, not looping.

---------------------------------------------------------------------------------------------------------
## 3. Fondo nuevo (bitácora punto 4) · capas de parallax, que se repitan en horizontal

Que la orilla izquierda y la derecha coincidan (tileable). Mismos tamaños que las actuales para no tocar la cámara.
Tono: bosque húmedo, azul-verdoso, más apagado y oscuro que el primer plano para que lo jugable destaque.

### 3.1 `art/Background/Forest/nuevo/BG01.png` · 400×168 (árboles lejanos)
> Distant forest silhouette layer for a side-scrolling pixel art game background. Rows of tall tree canopies and a
> few pines fading into mist at the bottom, muted blue-green and teal tones, low contrast, soft light from above,
> no ground, no characters. Seamlessly tileable horizontally. Pixel art, limited palette, transparent top area.

### 3.1b Fila cercana con claros · HECHO como `art/Background/Forest/nuevo/BGForestNear.png` · 400×168
Para poner el río ENTRE las dos filas de árboles (más profundidad). Misma paleta que BG01 nuevo, un poco más oscura.
> Near forest layer for a side-scrolling pixel art background, the same style and palette as the distant forest
> layer but slightly darker and more detailed. Clumps of tree canopies on top with visible tree trunks below, and
> several wide open gaps between the trunk groups in the lower half (fully TRANSPARENT there, so water behind can be
> seen through them). No ground strip at the bottom. Seamlessly tileable horizontally, transparent background.

### 3.2 `art/Background/Forest/nuevo/BGClouds.png` · 400×73 (nubes)
> Soft layered pixel art clouds band for a forest game background, pale grey-blue with light top edges, gentle
> rounded shapes, low contrast. Seamlessly tileable horizontally, transparent background.

### 3.3 `art/Background/Forest/nuevo/BGWater.png` · 400×109 (lago/río lejano)
> Distant lake layer for a side-scrolling forest pixel art background: calm blue-teal water with thin horizontal
> light reflections and a faint far shoreline with small trees at the top. Muted, low contrast, seamlessly
> tileable horizontally.

---------------------------------------------------------------------------------------------------------
## 4. Agua nueva (bitácora punto 4)

### 4.1 Superficie de poza · `art/Decorations/water_new/surface_00..03.png` · 16×16 · 4 cuadros (loop)
> Top surface tile of clear forest pond water, side view, 16x16, seamlessly tileable left-right. Light teal surface
> line with small moving highlights and a slightly transparent blue-teal body below. 4-frame looping ripple
> animation. Pixel art, crisp, matches a blue-grey stone and moss tileset.

### 4.2 Cuerpo de agua · `art/Decorations/water_new/body.png` · 16×16
> Underwater fill tile, deep transparent blue-teal with a few darker specks, seamlessly tileable in all
> directions, pixel art.

### 4.3 Cascada · `art/Decorations/water_new/fall_00..03.png` · 32×32 · 4 cuadros (loop)
> Waterfall segment for a pixel art forest game, front view, 32x32, seamlessly tileable top-bottom. White-blue
> falling water streaks with foam highlights, 4-frame looping downward animation.

### 4.4 Espuma al pie de la cascada · `art/Decorations/water_new/splash_00..03.png` · 48×16 · 4 cuadros
> Foam and splash where a waterfall hits a pond, side view, white and pale teal bubbles and spray, 4-frame loop.

(Con esto rehago el dibujo de pozas y cascadas por código; los tamaños de las hojas actuales no hay que copiarlos.)

---------------------------------------------------------------------------------------------------------
## 5. Arena del Gólem (bitácora punto 6) · adornos a escala 1

### 5.1 Pilar roto con runa de agua · `art/Decorations/golem/pillar_broken.png` · 32×80
> Broken ancient stone pillar with a carved water-drop rune glowing faintly turquoise, cracked top, moss and
> trickles of water running down, side-scroller prop, blue-grey stone with copper bands. Transparent background.

### 5.2 Charcos y piedras del suelo · `art/Decorations/golem/floor_props.png` · hoja de 4 piezas de 32×16
> Four small ground props for a flooded stone arena: a shallow puddle, a cluster of wet pebbles, a cracked floor
> slab with water in the cracks, a small pile of rubble with moss. Side view, flat bottoms, transparent background.

### 5.3 Fondo de la arena · `art/Decorations/golem/arena_back.png` · 320×160
> Back wall of a ruined underground water sanctuary behind a boss arena: large arched stone wall, carved water
> runes, thin waterfalls from cracks, roots hanging, dark and muted so the fight in front stands out.

---------------------------------------------------------------------------------------------------------
## 6. Objetos viejos más simples que el arte nuevo (bitácora punto 9) · mismos tamaños

### 6.1 Poción de vida · `art/Collectibles/new/potion.png` · 21×28
> Small round glass health potion with red liquid, cork stopper, leather string around the neck, tiny white
> highlight. Pixel art item icon, crisp outline, transparent background.

### 6.2 Poción de vida máxima · `art/Collectibles/new/max_potion.png` · 21×30
> Ornate heart-shaped glass vessel with glowing pink-red liquid and a small golden cap, more precious than a normal
> potion. Pixel art item icon, transparent background.

### 6.3 Carcaj · `art/Collectibles/new/quiver.png` · 26×32
> Leather quiver with copper fittings holding a few arrows with white feathers. Pixel art item icon.

### 6.4 Manzana y plátano · `art/Collectibles/new/apple.png` 20×25, `banana.png` 23×24
> Shiny red apple with a small leaf / ripe yellow banana. Pixel art food icons, same style as the potions.

---------------------------------------------------------------------------------------------------------
## 7. Letrero y farol repetidos (bitácora punto 9) · variantes para no repetir

### 7.1 Letreros · `art/Decorations/signs/sign_a..c.png` · 30×42
> Three variants of a small wooden forest signpost: (a) straight post with a plank, (b) leaning post with a
> cracked plank and moss, (c) post with two planks pointing different ways. No text on them. Transparent background.

### 7.2 Faroles · `art/Decorations/lanterns/lantern_a..c.png` · 24×42 (como `Horn Light.png`)
> Three variants of an old stone-and-copper forest lantern on a short post: (a) square cage, (b) round cage with
> vines, (c) broken one with a dim flame. Warm light inside, no glow drawn outside the object.

---------------------------------------------------------------------------------------------------------
## 8. Orilla del lago (HECHO 14 dic) · `art/Background/Forest/nuevo/BGShore.png` · 400×64
> Thin lakeshore strip for a side-scrolling pixel art game background, seen from the side at a distance. Along the
> water's edge: clusters of reeds and cattails, a few rounded mossy rocks, small dark bushes, and one or two tiny
> islands with a small tree. Uneven silhouette on top, flat bottom edge sitting on the water line. Same muted teal /
> blue-green palette as a misty distant pine forest, slightly darker than it, low contrast, soft light from above.
> Large empty transparent gaps between the clusters (do NOT fill the whole width). No water drawn, no characters.
> Crisp pixels, no anti-aliasing, seamlessly tileable horizontally, transparent background.

---------------------------------------------------------------------------------------------------------
## 9. Erek levanta un objeto importante · `item_get` · 6 cuadros · 64×64 · `art/Player/hd/item_get/`
Genérica para TODO objeto importante (llaves, piezas de puzzle, vasijas): las manos van vacías, el juego dibuja
el objeto encima de ellas (a unos 28 px sobre los pies en el dibujo de 64). El último cuadro se queda fijo.
> [Descripción de Erek]. "Item get" celebration pose: he quickly crouches a little as if picking something up, then
> stands up straight and raises BOTH hands high above his head, palms up and close together as if presenting a
> small treasure to the sky. Hands are EMPTY (the object is drawn by the game). Proud, happy expression, eyes looking
> up at his hands, cape flowing slightly. Sword stays sheathed on his back. Feet planted on the bottom row, centered.
> 6 frames, not looping; the last frame is the held pose (hands up) and must look good held for several seconds.


----------------------------------------------------------------------------------------------------------
## 8. Puerta del Gólem = entrada a las Cuevas (16 dic) · escala 1
Usar `art/Decorations/golem/arena_back.png` como referencia de estilo, para que la piedra combine.

### 8.1 Muro con la entrada a la cueva · `art/Decorations/golem/cave_gate.png` · 320×160
> Ruined ancient stone sanctuary wall with a large open archway in the exact center leading into a cave. The
> opening is 96 px wide and 112 px tall and touches the bottom edge. Inside the opening: deep darkness with a soft
> warm terracotta-orange and magenta glow far away, rough cave rock, hanging roots and a few stone steps going
> down. Natural brown rock breaks through the masonry around the arch. Blue-grey carved stone, moss and thin
> waterfalls on the sides, broken jagged top edge. Dark and muted so characters in front stand out. Side view,
> pixel art, transparent background above the broken wall, flat bottom.

### 8.2 Losa que sella la puerta · `art/Decorations/golem/cave_seal.png` · 96×112
> Massive arched stone slab door that exactly fills an archway, rounded top, flat bottom. Blue-grey carved stone
> with copper bands and one large water-drop rune in the center glowing faintly turquoise, cracks and moss. Side
> view, pixel art, crisp outline, transparent background.
