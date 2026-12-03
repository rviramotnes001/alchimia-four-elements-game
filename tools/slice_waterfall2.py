"""Corta art/Decorations/new-waterfall 2.jpg (8 cuadros con arco de roca sobre fondo magenta) y genera
art/Decorations/waterfall_rock_anim.png: tira de cuadros de 39 px de ancho (arco + chorro de 32 px), fondo transparente.
Los cuadros 1 y 8 salen sin hilos ni espuma, así que se usan solo del 2 al 7."""
import numpy as np
from PIL import Image

SRC = "art/Decorations/new-waterfall 2.jpg"
OUT = "art/Decorations/waterfall_rock_anim.png"
PX = 8            # píxeles del JPG por píxel de arte
FW = 39           # ancho de arte por cuadro (arco de roca)
USE = [1, 2, 3, 4, 5, 6]

im = Image.open(SRC).convert("RGB")
a = np.array(im).astype(int)
mag = (a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 110)
fg = ~mag
H = a.shape[0]
rows = H // PX
cols = fg.sum(0) > 20
segs, s = [], None
for x, v in enumerate(cols):
    if v and s is None:
        s = x
    if (not v) and s is not None:
        if x - s > 50:
            segs.append((s, x))
        s = None
if s is not None:
    segs.append((s, len(cols)))
assert len(segs) == 8, segs

parts = []
rock_masks = []
ROCK = [(37, 31, 43), (56, 49, 55), (66, 58, 54), (78, 67, 56)]
for i in USE:
    x0, x1 = segs[i]
    r = np.where(fg[20:120, x0:x1].sum(0) > 40)[0]
    rx0 = x0 + r.min()
    box = (rx0, 0, rx0 + FW * PX, rows * PX)
    reg = a[box[1]:box[3], box[0]:box[2]].astype(float)
    m = fg[box[1]:box[3], box[0]:box[2]].astype(float)
    # promedio por bloque SOLO con píxeles que no son magenta (así el borde no se tiñe de morado)
    wsum = m.reshape(rows, PX, FW, PX).sum((1, 3))
    csum = (reg * m[..., None]).reshape(rows, PX, FW, PX, 3).sum((1, 3))
    avg = csum / np.maximum(wsum, 1)[..., None]
    avg8 = avg.clip(0, 255).astype("uint8")
    crop = Image.fromarray(avg8)
    alpha = Image.fromarray(((wsum > PX * PX * 0.5) * 255).astype("uint8"))
    # Roca: el JPG la tiñe de morado (el magenta se corre al color vecino). Se detecta (verde bajo, arriba) y se
    # repinta con los 4 tonos de roca del arte original (Cascadas.png) según su luminosidad.
    lum = avg8.astype(float) @ np.array([0.3, 0.59, 0.11])
    rock = (avg8[..., 1] < 110) & (wsum > PX * PX * 0.5) & (np.arange(rows)[:, None] < 40)
    rock_masks.append((rock, lum))
    parts.append((crop, alpha))

sheet = Image.new("RGB", (FW * len(parts), rows))
for k, (c, _) in enumerate(parts):
    sheet.paste(c, (k * FW, 0))
q = sheet.quantize(colors=12, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
res = Image.new("RGBA", (FW * len(parts), rows), (0, 0, 0, 0))
for k, (_, al) in enumerate(parts):
    f = q.crop((k * FW, 0, (k + 1) * FW, rows)).convert("RGBA")
    f.putalpha(al)
    rock, lum = rock_masks[k]
    arr = np.array(f)
    if rock.any():
        qs = np.percentile(lum[rock], [30, 60, 85])
        idx = np.digitize(lum, qs)
        for t in range(4):
            arr[rock & (idx == t), :3] = ROCK[t]
    res.paste(Image.fromarray(arr), (k * FW, 0))
res.save(OUT)
print("guardado", OUT, res.size)
bg = Image.new("RGBA", res.size, (40, 30, 50, 255))
bg.alpha_composite(res)
bg.resize((res.width * 3, res.height * 3), Image.NEAREST).save("/tmp/wf2_preview.png")
