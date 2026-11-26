#!/usr/bin/env python3
"""Corta hojas de sprites generadas (fondo magenta, a veces con rejilla morada) en cuadros PNG con alfa.
Cada hoja se describe con un layout: lista de filas [(nombre, cuadros)], se escala con UN factor por hoja
(promedio de área con alfa premultiplicado) y se alinea abajo al centro en un lienzo común por animación o por hoja."""
import numpy as np
from PIL import Image
import os, sys

def load(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    d = np.sqrt((255 - r) ** 2 + g ** 2 + (255 - b) ** 2)
    alpha = np.clip((d - 70) / 60, 0, 1)
    mx = np.maximum(r, b)
    line = (np.abs(r - b) < 50) & (g < 0.5 * mx) & (mx < 200) & (mx > 40)   # rejilla morada oscura
    alpha[line] = 0
    return a, alpha

def spans(mask1d, min_gap, min_len=3):
    out, start, gap, last = [], None, 0, 0
    for i, v in enumerate(mask1d):
        if v:
            if start is None: start = i
            gap = 0; last = i
        elif start is not None:
            gap += 1
            if gap > min_gap: out.append((start, last)); start = None
    if start is not None: out.append((start, last))
    return [s for s in out if s[1] - s[0] >= min_len]

def crop_box(alpha, x0, x1, y0, y1):
    sub = alpha[y0:y1 + 1, x0:x1 + 1] > 0.5
    ys = np.where(sub.any(axis=1))[0]; xs = np.where(sub.any(axis=0))[0]
    return x0 + xs[0], x0 + xs[-1], y0 + ys[0], y0 + ys[-1]

def scale_rgba(rgb, alpha, f):
    h, w = alpha.shape; nw, nh = max(1, round(w * f)), max(1, round(h * f))
    pre = rgb * alpha[..., None]
    ch = [np.asarray(Image.fromarray(pre[..., i].astype(np.float32)).resize((nw, nh), Image.BOX)) for i in range(3)]
    al = np.asarray(Image.fromarray(alpha.astype(np.float32)).resize((nw, nh), Image.BOX))
    out = np.zeros((nh, nw, 4), np.float32); m = al > 0.45
    for i in range(3): out[..., i] = np.where(m, ch[i] / np.maximum(al, 1e-3), 0)
    out[..., 3] = np.where(m, 255, 0)
    return np.clip(out, 0, 255).astype(np.uint8)

def rows_of(alpha, min_gap):
    return spans(alpha.max(axis=1) > 0.5, min_gap)

def extract(path, layout, row_gap=30, col_gap=30, cells=None):
    """layout: [(nombre, n)]. Devuelve {nombre: [(rgb, alpha) recortados]}. cells=(cols, rows) divide en rejilla fija."""
    a, alpha = load(path)
    H, W = alpha.shape
    res = {}
    if cells:
        cw, ch = W / cells[0], H / cells[1]
        k = 0
        for name, n in layout:
            frames = []
            for i in range(n):
                cx, cy = k % cells[0], k // cells[0]; k += 1
                x0, x1, y0, y1 = int(cx * cw) + 6, int((cx + 1) * cw) - 6, int(cy * ch) + 6, int((cy + 1) * ch) - 6
                if (alpha[y0:y1, x0:x1] > 0.5).sum() < 200: frames.append(None); continue
                bx0, bx1, by0, by1 = crop_box(alpha, x0, x1, y0, y1)
                frames.append((a[by0:by1 + 1, bx0:bx1 + 1], alpha[by0:by1 + 1, bx0:bx1 + 1]))
            res[name] = frames
        return res
    rs = rows_of(alpha, row_gap)
    assert len(rs) == len(layout), (path, 'filas', len(rs), rs)
    for (name, n), (y0, y1) in zip(layout, rs):
        band = alpha[y0:y1 + 1]
        cs = spans(band.max(axis=0) > 0.5, col_gap)
        assert len(cs) == n, (path, name, 'cuadros', len(cs), cs)
        frames = []
        for (x0, x1) in cs:
            bx0, bx1, by0, by1 = crop_box(alpha, x0, x1, y0, y1)
            frames.append((a[by0:by1 + 1, bx0:bx1 + 1], alpha[by0:by1 + 1, bx0:bx1 + 1]))
        res[name] = frames
    return res

def pivot_x(img, base_frac=0.25):
    al = img[..., 3] > 0; h = al.shape[0]
    lo = al[int(h * (1 - base_frac)):]
    cols = np.where(lo.any(axis=0))[0]
    return (cols[0] + cols[-1]) / 2.0

def pack(frames, factor, canvas=None, base_frac=0.25):
    """Escala y alinea abajo al centro. canvas=(W,H) fijo o None (= el más pequeño que quepa)."""
    ims = [Image.fromarray(scale_rgba(f[0], f[1], factor), 'RGBA') for f in frames if f is not None]
    arrs = [np.asarray(i) for i in ims]
    pv = [pivot_x(a_, base_frac) for a_ in arrs]
    if canvas is None:
        left = max(pv); right = max(i.width - p for i, p in zip(ims, pv))
        canvas = (int(round(left + right)) + 1, max(i.height for i in ims))
    W, H = canvas; out = []
    for im, p in zip(ims, pv):
        c = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        ox = int(round(W / 2.0 - p)); oy = H - im.height
        c.paste(im, (ox, oy), im); out.append(c)
    return out

def save(frames, folder, names):
    os.makedirs(folder, exist_ok=True)
    for im, n in zip(frames, names):
        im.save(os.path.join(folder, n)); print(n, im.size)
