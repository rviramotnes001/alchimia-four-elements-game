#!/usr/bin/env python3
"""A3 'Ladera con cueva': terrazas arriba + cueva abajo (grieta, chimenea de repisas, cofre de esencia).
v2 (112x48): tramo de combate, caverna con piedras flotantes y retorno por repisas, terrazas hasta el mirador.
Uso: python3 tools/a3_build.py [--apply]  (parte de rooms/_bak_a3/a3.tscn y escribe rooms/a3.tscn)."""
import re, base64, struct, sys
COLS, ROWS = 112, 48
SRC = 'rooms/_bak_a3/a3.tscn'
text = open(SRC).read()

def layer(name, t):
    m = re.search(r'(\[node name="%s" type="TileMapLayer" parent="\."[^\[]*?tile_map_data = PackedByteArray\(")([^"]*)("\))' % name, t, re.S)
    return m
def decode(b64):
    raw = base64.b64decode(b64); hdr = raw[:2]; cells = {}
    for i in range(2, len(raw), 12):
        x, y, s, ax, ay, alt = struct.unpack('<hhHHHH', raw[i:i+12]); cells[(x, y)] = (s, ax, ay, alt)
    return hdr, cells
def encode(hdr, cells):
    return base64.b64encode(hdr + b''.join(struct.pack('<hhHHHH', x, y, *v) for (x, y), v in sorted(cells.items()))).decode()

mf = layer('ForegroundTile', text)
hdr, oldfg = decode(mf.group(2))
def old_top(x):
    ys = [y for (cx, y) in oldfg if cx == x]
    return min(ys) if ys else 25

# ---------------- terreno nuevo (v2: 112x48) ----------------
FLOOR = 42  # suelo de la cueva / caverna
def surf(x):
    if x <= 11: return 33
    if x <= 13: return None   # grieta
    if x <= 23: return 31
    if x <= 33: return 29
    if x <= 43: return 27
    if x <= 68: return None   # caverna abierta
    if x <= 83: return 27
    if x <= 91: return 25
    if x <= 99: return 23
    return 21
solid = set()
for x in range(COLS):
    st = surf(x)
    if st is not None:
        for y in range(st, ROWS): solid.add((x, y))
    else:
        for y in range(FLOOR, ROWS): solid.add((x, y))
# cueva bajo el tramo 1: aire x12..43, y37..41
for x in range(12, 44):
    for y in range(37, FLOOR): solid.discard((x, y))
# grieta x12-13 desde la meseta hasta la cueva: ya queda abierta (surf None) pero hay que abrir hasta y37
for x in (12, 13):
    for y in range(0, 37): solid.discard((x, y))
# la grieta debe tener paredes: x12-13 arriba no son suelo, x<=11 y x>=14 si
# piedras flotantes 2x2 sobre la caverna
STONES = [(46, 27), (51, 26), (56, 27), (61, 26), (65, 26)]
LEDGES = []
for (x0, y0) in STONES:
    for dx in (0, 1):
        for dy in (0, 1): solid.add((x0 + dx, y0 + dy))
# repisas de retorno (pared izquierda de la terraza x69): 7 bloques 2x2 escalonados cada 2 filas
for i, y in enumerate(range(40, 27, -2)):
    x0 = 67 if i % 2 == 0 else 65
    LEDGES.append((x0, y))
    for dx in (0, 1):
        for dy in (0, 1): solid.add((x0 + dx, y + dy))

# ---------------- tiles por vecinos ----------------
S = lambda c: c in solid
def role(x, y):
    N, E, Sx, W = S((x, y-1)), S((x+1, y)), S((x, y+1)), S((x-1, y))
    if not N and not W: return 'TL'
    if not N and not E: return 'TR'
    if not Sx and not W: return 'BL'
    if not Sx and not E: return 'BR'
    if not N: return 'top'
    if not Sx: return 'bottom'
    if not W: return 'left'
    if not E: return 'right'
    return 'int'
fg = {}
for (x, y) in solid:
    r = role(x, y); h = (x * 7 + y * 13)
    if r == 'TL': t = (0, 2)
    elif r == 'TR': t = (5, 2)
    elif r == 'BL': t = (0, 7)
    elif r == 'BR': t = (5, 7)
    elif r == 'top': t = (1 + h % 4, 2)
    elif r == 'bottom': t = (1 + h % 4, 7)
    elif r == 'left': t = (0, 3 + h % 4)
    elif r == 'right': t = (5, 3 + h % 4)
    else:
        below_top = not S((x, y-1)) is False and role(x, y-1) in ('top', 'TL', 'TR')
        if S((x-1, y)) and role(x-1, y) == 'left': t = (1, 4 + h % 2)
        elif S((x+1, y)) and role(x+1, y) == 'right': t = (4, 4 + h % 2)
        elif below_top: t = (2 + h % 2, 3)
        else: t = (2 + h % 2, 4 + (h // 2) % 2)
    fg[(x, y)] = (0, t[0], t[1], 0)
# ---------------- fondo de la cueva ----------------
bg = {}
def addbg(x, y): bg[(x, y)] = (0, 2 + (x + y) % 2, 4 + (x * 3 + y) % 2, 0)
for x in range(12, 44):
    for y in range(37, FLOOR): addbg(x, y)
for x in (12, 13):
    for y in range(33, 37): addbg(x, y)
for x in range(44, 69):
    for y in range(29, FLOOR):
        if (x, y) not in solid: addbg(x, y)

out = text
out = out.replace('modulate = Color(0.7, 0.78, 0.82, 1)\nz_index = -3', 'modulate = Color(1.7, 1.8, 2.1, 1)\nz_index = -3', 1)  # fondo de cueva más claro
out = out.replace(mf.group(0), mf.group(1) + encode(hdr, fg) + mf.group(3))
mb = layer('BackgroundTile', out)
bh, _ = decode(mb.group(2))
out = out.replace(mb.group(0), mb.group(1) + encode(bh, bg) + mb.group(3))

# ---------------- spawns, enemigos, props, cofre ----------------
def setpos(name, parent, vec):
    global out
    pat = r'(\[node name="%s" [^\n]*parent="%s"[^\n]*\n(?:[^\[]*?\n)?)position = Vector2\([^)]*\)' % (name, re.escape(parent))
    out, n = re.subn(pat, lambda m: m.group(1) + 'position = Vector2(%s, %s)' % vec, out, count=1)
    assert n == 1, name
def clone(src, new, parent_attr, vec):
    global out
    m = re.search(r'\[node name="%s" [^\n]*parent="%s"[^\n]*\n(?:[^\[]*\n)*' % (src, re.escape(parent_attr)), out)
    blk = re.sub(r' unique_id=\d+', '', m.group(0)).replace(src, new, 1)
    blk = re.sub(r'position = Vector2\([^)]*\)', 'position = Vector2(%s, %s)' % vec, blk)
    out = out.replace(m.group(0), m.group(0).rstrip('\n') + '\n\n' + blk.rstrip('\n') + '\n\n')
setpos('default', 'Spawns', (72, 33*16+5)); setpos('left', 'Spawns', (56, 33*16+5)); setpos('right', 'Spawns', (108*16+8, 21*16+5))
setpos('Checkpoint', '.', (1700, 21*16))
setpos('Rat1', 'Enemies', (18*16+8, 31*16-2)); setpos('Rat2', 'Enemies', (28*16, 29*16-2))
setpos('Mandrake1', 'Enemies', (22*16, FLOOR*16-2))
clone('Rat1', 'Rat3', 'Enemies', (39*16, 27*16-2)); clone('Rat1', 'Rat4', 'Enemies', (58*16, FLOOR*16-2))
clone('Rat1', 'Rat5', 'Enemies', (88*16, 25*16-2)); clone('Rat1', 'Rat6', 'Enemies', (96*16, 23*16-2))
clone('Mandrake1', 'Mandrake2', 'Enemies', (32*16, FLOOR*16-2))
POS = {'round_l_3': (232, 496), 'pine_l_4': (472, 464), 'round_l_5': (700, 432),
 'sign_no_text_0': (60, 528), 'willow_l_1': (130, 528), 'Tronco_6': (360, 496), 'round_l_7': (1180, 432),
 'pine_l_10': (1400, 400), 'round_l_12': (1560, 368), 'SmallElementRock_13': (1640, 336), 'BiggerLight_15': (1760, 336),
 'BlueFlowers_2': (300, 496), 'SmallRock_8': (520, 464), 'PinkTallFlower_9': (1250, 432), 'SmallPlant_11': (1360, 400)}
for n, v in POS.items(): setpos(n, n and re.search(r'\[node name="%s" [^\n]*parent="([^"]*)"' % n, out).group(1), v)
for src, nn, v in [('SmallPlant_11', 'SmallPlant_c1', (240, FLOOR*16)), ('SmallPlant_11', 'SmallPlant_c2', (340, FLOOR*16)),
                    ('SmallRock_8', 'SmallRock_c1', (440, FLOOR*16)), ('SmallPlant_11', 'SmallPlant_c3', (560, FLOOR*16)),
                    ('SmallRock_8', 'SmallRock_c2', (190, FLOOR*16)), ('SmallPlant_11', 'SmallPlant_c4', (800, FLOOR*16)),
                    ('SmallRock_8', 'SmallRock_c3', (900, FLOOR*16)), ('SmallPlant_11', 'SmallPlant_c5', (1000, FLOOR*16))]:
    clone(src, nn, 'Props_f', v)
out = re.sub(r'^cols = \d+', 'cols = %d' % COLS, out, flags=re.M); out = re.sub(r'^rows = \d+', 'rows = %d' % ROWS, out, flags=re.M)
out = out.replace('[ext_resource type="PackedScene" path="res://scenes/checkpoint.tscn"', '[ext_resource type="Script" path="res://scripts/chest.gd" id="30_chest"]\n[ext_resource type="PackedScene" path="res://scenes/checkpoint.tscn"', 1)
out = out.rstrip('\n') + '\n\n[node name="Puzzle" type="Node2D" parent="."]\n\n[node name="ArcaCueva" type="Node2D" parent="Puzzle"]\nposition = Vector2(%d, %d)\nscript = ExtResource("30_chest")\nloot = "essence:0:3,heart:2"\n' % (40*16+8, FLOOR*16)
if '--apply' in sys.argv:
    open('rooms/a3.tscn', 'w').write(out); print('escrito rooms/a3.tscn')
else:
    print('solid', len(solid), 'fg', len(fg), 'bg', len(bg), '(dry run)')
