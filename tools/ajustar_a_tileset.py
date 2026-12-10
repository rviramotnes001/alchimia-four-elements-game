# Ajusta piezas generadas (Pixellab) para que combinen con el tileset del bosque:
# cada color se cambia por el más parecido de la paleta del tileset (con un poco menos de brillo),
# así desaparecen el contorno negro (se funde con la tierra oscura) y los colores demasiado vivos.
# Uso: python3 tools/ajustar_a_tileset.py <entrada.png> <salida.png> [brillo]
import sys
from PIL import Image

PAL_SRC = ["art/Tiles/Forest/Main Grass.png", "art/Tiles/Forest/Small Grass.png", "art/Tiles/Forest/Most Cave.png"]


def palette():
    cols = {}
    for f in PAL_SRC:
        im = Image.open(f).convert("RGBA")
        for n, c in im.getcolors(1 << 20):
            if c[3] > 200:
                cols[c[:3]] = cols.get(c[:3], 0) + n
    # Solo colores con presencia real (quita pixeles sueltos del antialias del tileset).
    return [c for c, n in cols.items() if n >= 6]


def dist(a, b):
    # Distancia "perceptual" sencilla (el verde pesa más).
    dr, dg, db = a[0] - b[0], a[1] - b[1], a[2] - b[2]
    return 2 * dr * dr + 4 * dg * dg + 3 * db * db


def main():
    src, dst = sys.argv[1], sys.argv[2]
    k = float(sys.argv[3]) if len(sys.argv) > 3 else 0.88
    pal = palette()
    im = Image.open(src).convert("RGBA")
    px = im.load()
    cache = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            key = (int(r * k), int(g * k), int(b * k))
            if key not in cache:
                cache[key] = min(pal, key=lambda c: dist(c, key))
            px[x, y] = cache[key] + (255,)
    im.save(dst)


main()
