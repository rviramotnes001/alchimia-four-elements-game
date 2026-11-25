#!/usr/bin/env python3
"""Recorta las hojas generadas (fondo magenta) de art/Puzzle: palanca (3 estados) y placa (2 estados).
Quita el fondo, escala con promedio de área (sin sangrado de magenta) y alinea la base abajo al centro."""
import numpy as np
from PIL import Image

def load_alpha(path):
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # distancia al magenta (255,0,255): cuanto más lejos, más opaco
    d = np.sqrt((255 - r) ** 2 + g ** 2 + (255 - b) ** 2)
    alpha = np.clip((d - 60) / 60, 0, 1)
    return a, alpha

def split_columns(alpha, min_gap=25):
    cols = alpha.max(axis=0) > 0.5
    spans, start, gap = [], None, 0
    for x, v in enumerate(cols):
        if v:
            if start is None: start = x
            gap = 0; last = x
        elif start is not None:
            gap += 1
            if gap > min_gap: spans.append((start, last)); start = None
    if start is not None: spans.append((start, last))
    return spans

def crop(a, alpha, x0, x1):
    sub = alpha[:, x0:x1 + 1]
    rows = np.where(sub.max(axis=1) > 0.5)[0]
    y0, y1 = rows[0], rows[-1]
    return a[y0:y1 + 1, x0:x1 + 1], sub[y0:y1 + 1]

def scale(rgb, alpha, f):
    h, w = alpha.shape; nw, nh = max(1, round(w * f)), max(1, round(h * f))
    pre = rgb * alpha[..., None]
    chans = [np.asarray(Image.fromarray(pre[..., i]).resize((nw, nh), Image.BOX)) for i in range(3)]
    al = np.asarray(Image.fromarray(alpha).resize((nw, nh), Image.BOX))
    out = np.zeros((nh, nw, 4), np.float32)
    m = al > 0.5
    for i in range(3): out[..., i] = np.where(m, chans[i] / np.maximum(al, 1e-3), 0)
    out[..., 3] = np.where(m, 255, 0)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), 'RGBA')

def build(path, names, factor, prefix, base_rows=0.4):
    a, alpha = load_alpha(path)
    spans = split_columns(alpha)
    assert len(spans) == len(names), (path, spans)
    imgs = []; centers = []
    for (x0, x1) in spans:
        rgb, al = crop(a, alpha, x0, x1)
        im = scale(rgb, al, factor)
        arr = np.asarray(im)[..., 3] > 0
        h = arr.shape[0]; lo = arr[int(h * (1 - base_rows)):]
        cols = np.where(lo.any(axis=0))[0]
        centers.append((cols[0] + cols[-1]) / 2.0); imgs.append(im)
    left = max(centers); right = max(im.width - c for im, c in zip(imgs, centers)); H = max(im.height for im in imgs)
    W = int(round(left + right)) + 1
    for n, im, c in zip(names, imgs, centers):
        canvas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        canvas.paste(im, (int(round(left - c)), H - im.height), im)
        canvas.save(f'art/Puzzle/{prefix}{n}.png'); print(prefix + n, canvas.size)

build('art/Puzzle/Palanca.jpg', ['off', 'mid', 'on'], 0.067, 'lever_')
build('art/Puzzle/Placa de presión.jpg', ['up', 'down'], 0.0508, 'plate_', base_rows=0.5)
