# Prompts de Pixellab — Mapa y minimapa (20 dic 2026)

El mapa ya funciona con dibujos hechos con código. Cada imagen de esta lista lo **reemplaza sola** al ponerla
en su carpeta con el nombre exacto (no hay que tocar código). Se puede ir una por una.

Reglas comunes (pegar al final de cada prompt):
> Pixel art UI element, crisp 1px dark outline, no anti-aliasing, 3–4 shades per color, transparent background,
> no text, no letters, no numbers.

Paleta para que combine con el HUD (medallón y barra de vida):
bronce `#b98a4a`, bronce oscuro `#4a2e18`, brillo dorado `#f0c878`, crema `#fff4dc`, fondo del mapa `#0c1119`.
Agrega esta línea a todos los prompts del marco:
> Colors: warm antique bronze (#b98a4a) with dark brown shadows (#4a2e18) and golden highlights (#f0c878),
> matching a fantasy alchemy adventure game HUD.

**Tamaño:** pedir exactamente el indicado. Nada se escala en el juego.

---------------------------------------------------------------------------------------------------------
## 1. Minimapa (HUD, arriba a la derecha)

### 1.1 Marco del minimapa — `art/UI/map/minimap_frame.png` · 112×68
> Ornate rectangular frame for a game minimap, 112x68 pixels. A 6 px thick border of antique bronze metal with
> small rivets in the four corners and a tiny alchemy symbol (circle with a triangle) centered on the top edge,
> slightly breaking the border. The inner window (100x56 pixels, starting at x=6, y=6) must be COMPLETELY
> TRANSPARENT (empty hole). Light comes from the top-left: top and left edges brighter, bottom and right darker.
> Elegant, not bulky. [reglas comunes + colores]

Comprobar: el hueco transparente de 100×56 empieza en (6, 6). Si queda corrido 1 px, avísame y lo ajusto.

---------------------------------------------------------------------------------------------------------
## 2. Mapa grande (tecla M)

El marco se arma con piezas (Pixellab no hace 640×360 de una vez).

### 2.1 Esquina — `art/UI/map/frame_corner.png` · 24×24
> Top-left corner piece of an ornate map frame, 24x24 pixels. Antique bronze metal bent at 90 degrees, 4 px thick
> bars along the top edge and the left edge, joined by a round corner medallion with a small blue gem (#6fe3ff)
> in the center and a curl of engraved filigree. Everything outside the bars and medallion is transparent; the
> inner area (bottom-right) is transparent. Light from the top-left. [reglas comunes + colores]

### 2.2 Borde horizontal — `art/UI/map/frame_edge_h.png` · 32×8 (se repite)
> Seamless horizontally tileable border strip for a map frame, 32x8 pixels. Antique bronze bar 4 px thick on
> the top half with a thin engraved line and one small rivet in the middle; the bottom rows are transparent.
> The left and right edges must tile perfectly. Light from the top. [reglas comunes + colores]

### 2.3 Borde vertical — `art/UI/map/frame_edge_v.png` · 8×32 (se repite)
> Seamless vertically tileable border strip for a map frame, 8x32 pixels. Antique bronze bar 4 px thick on the
> left half with a thin engraved line and one small rivet in the middle; the right columns are transparent.
> The top and bottom edges must tile perfectly. Light from the left. [reglas comunes + colores]

### 2.4 Cintillo del título — `art/UI/map/title_banner.png` · 160×32
> Decorative ribbon banner for a title, 160x32 pixels, front view. A dark navy cloth ribbon (#1a2333) with
> folded tails on both ends, trimmed with a thin antique bronze border, a small compass rose ornament at each
> end. The center (about 100x14 pixels) is plain and empty so the word "MAPA" can be written on top by the
> game. [reglas comunes + colores]

---------------------------------------------------------------------------------------------------------
## 3. Iconos del mapa — `art/UI/map/icons/` · 16×16 cada uno

Lienzo de 16×16, pero el dibujo ocupa solo el **centro de ~9×9 px** (el resto transparente): en el minimapa
deben verse pequeños. Contorno oscuro de 1 px para que se lean sobre el fondo azul oscuro del mapa.
Pedir como set con el mismo estilo (Pixellab: "same style as …").

| Archivo | Prompt (agregar al final las reglas comunes) |
|---|---|
| `erek.png` | > Tiny map marker of a young hero's head, golden-blond spiky hair, front view, inside a small round golden ring, 9x9 px drawing centered on a 16x16 canvas. |
| `save.png` | > Tiny glowing blue crystal relic (rest point), cyan (#6fe3ff) diamond shape with a white highlight, 9x9 px drawing centered on a 16x16 canvas. |
| `chest.png` | > Tiny closed treasure chest, warm gold and brown wood, front view, 9x7 px drawing centered on a 16x16 canvas. |
| `secret.png` | > Tiny four-pointed violet sparkle star (#c79bff) marking a hidden passage, 9x9 px drawing centered on a 16x16 canvas. |
| `gate.png` | > Tiny sealed stone door, grey stone arch with a small glowing blue element symbol in the middle, 9x9 px drawing centered on a 16x16 canvas. |
| `boss.png` | > Tiny menacing stone golem face mask, cracked grey rock with two glowing red eyes, 9x9 px drawing centered on a 16x16 canvas. |
| `water.png` | > Tiny blue water drop with a white highlight, slightly faded, 8x9 px drawing centered on a 16x16 canvas. |

Cofres abiertos, jefe vencido y puerta abierta: el juego los pone grises y semitransparentes (no hace falta otro
dibujo).

---------------------------------------------------------------------------------------------------------
## Orden recomendado
1. `minimap_frame.png` (es lo que más se ve, siempre en pantalla).
2. Iconos `erek`, `save`, `chest`, `boss`.
3. Piezas del marco grande y el cintillo.
4. Resto de iconos.

Cuando estén, avísame: reviso que encajen (hueco, repetición de bordes) y que se lean en el minimapa.

---------------------------------------------------------------------------------------------------------
## 4. HOJA DE ICONOS (reemplaza la tabla de la sección 3) — `art/UI/map/icons_sheet.png` · 64×32
Una sola imagen, rejilla de 4 columnas × 2 filas, cada casilla de 16×16. Yo la corto en `art/UI/map/icons/`.
Orden: fila 1 = erek, save, chest, boss · fila 2 = secret, gate, water, (libre).

> Pixel art icon sheet, exactly 64x32 pixels, transparent background, a grid of 8 cells of 16x16 pixels (4 columns,
> 2 rows). Each icon is a tiny game-map marker, about 9x9 pixels, centered in its own cell with empty space around
> it, crisp 1px dark outline (#1a1410), no anti-aliasing, 3-4 shades per color, same style and light direction
> (top-left) in all icons, no text. Row 1, left to right: (1) a young hero's head with spiky golden-blond hair inside
> a small round golden ring; (2) a glowing cyan crystal relic (#6fe3ff) with a white highlight; (3) a closed treasure
> chest in warm gold and brown wood, front view; (4) a menacing cracked grey stone golem face with two glowing red
> eyes. Row 2, left to right: (5) a four-pointed violet sparkle star (#c79bff); (6) a sealed grey stone door arch
> with a tiny glowing blue symbol; (7) a blue water drop (#4aa8ff) with a white highlight; (8) leave this cell empty.

Si salen movidos o desiguales, avísame: los alineo al cortar. Si uno sale mal, se repite solo ese icono.
