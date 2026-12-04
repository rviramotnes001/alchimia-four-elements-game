"""Genera art/Decorations/pool_tile_blue.png: agua de poza animada (8 cuadros de 32x64) en la MISMA paleta azul que
art/Decorations/Waterfalls/1 (la cascada). Se tiñe con el mismo shader que la cascada (WaterColor) para que hagan juego.
Es repetible en horizontal (las ondas tienen periodo 32 px)."""
import math
import random
from PIL import Image

W, H, F = 32, 64, 8
TONES = [(15, 45, 100), (22, 62, 130), (30, 80, 160), (40, 100, 180), (50, 120, 200)]
FOAM = (180, 220, 255)
FOAM2 = (120, 180, 240)
SPARK = (220, 240, 255)

sheet = Image.new("RGBA", (W * F, H), (0, 0, 0, 0))
for f in range(F):
    ph = 2 * math.pi * f / F
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    px = img.load()
    for y in range(H):
        for x in range(W):
            a = 2 * math.pi * x / W
            wave = math.sin(y * 0.55 + 2.0 * math.sin(2 * a + ph) + 0.8 * math.sin(a - ph))
            idx = 3 if wave > 0.35 else (2 if wave > -0.25 else 1)
            if wave > 0.85:
                idx = 4
            idx -= (1 if y > 26 else 0) + (1 if y > 46 else 0)
            col = TONES[max(0, min(4, idx))]
            s = math.sin(2 * a + ph)
            if y < 2:
                col = FOAM
            elif y == 2:
                col = FOAM2 if s > 0.2 else col
            elif y == 3 and s > 0.7:
                col = FOAM2
            px[x, y] = col + (255,)
    rng = random.Random(100 + f // 2)
    for _ in range(5):
        px[rng.randrange(W), rng.randrange(6, H - 4)] = SPARK + (255,)
    sheet.paste(img, (f * W, 0))
sheet.save("art/Decorations/pool_tile_blue.png")
print("ok", sheet.size)
