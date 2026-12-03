"""Corta art/Decorations/new-waterfall.jpg (8 cuadros sobre fondo magenta) y genera art/Decorations/waterfall_anim.png:
una tira de 8 cuadros de 32 px de ancho, fondo transparente, colores limpios (sin ruido de JPG)."""
import numpy as np
from PIL import Image

SRC = "art/Decorations/new-waterfall.jpg"
OUT = "art/Decorations/waterfall_anim.png"
W_ART = 32

im = Image.open(SRC).convert("RGB")
a = np.array(im).astype(int)
mag = (a[..., 0] > 170) & (a[..., 2] > 170) & (a[..., 1] < 110)
fg = ~mag
H = a.shape[0]
# segmentos de columnas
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

frames = []
for (x0, x1) in segs:
    # núcleo del chorro: columnas que son agua en casi todo el alto (descarta salpicaduras sueltas a los lados)
    core = np.where(fg[:, x0:x1].sum(0) > 0.55 * (H - 90))[0]
    cx0, cx1 = x0 + core.min(), x0 + core.max() + 1
    frames.append((cx0, cx1))
widths = [b - a_ for a_, b in frames]
print("anchos núcleo:", widths)
px = float(np.mean(widths)) / W_ART  # píxeles de la imagen por píxel de arte
print("tamaño de pixel:", px)

top = 86
rows_art = int(round((H - top) / px))
out_frames = []
for (cx0, cx1) in frames:
    box = (cx0, top, cx1, top + int(round(rows_art * px)))
    crop = im.crop(box)
    alpha = Image.fromarray(((~mag[box[1]:box[3], box[0]:box[2]]) * 255).astype("uint8"))
    small = crop.resize((W_ART, rows_art), Image.BOX)
    sa = alpha.resize((W_ART, rows_art), Image.BOX).point(lambda v: 255 if v > 127 else 0)
    out_frames.append((small, sa))

# paleta común: cuantiza todos los cuadros juntos
sheet = Image.new("RGB", (W_ART * 8, rows_art))
for i, (sm, _) in enumerate(out_frames):
    sheet.paste(sm, (i * W_ART, 0))
q = sheet.quantize(colors=9, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
res = Image.new("RGBA", (W_ART * 8, rows_art), (0, 0, 0, 0))
for i, (_, sa) in enumerate(out_frames):
    f = q.crop((i * W_ART, 0, (i + 1) * W_ART, rows_art)).convert("RGBA")
    f.putalpha(sa)
    res.paste(f, (i * W_ART, 0))
res.save(OUT)
print("guardado", OUT, res.size)
