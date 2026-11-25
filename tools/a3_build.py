#!/usr/bin/env python3
"""A3 'Ladera con cueva': terrazas arriba + cueva abajo (grieta, chimenea de repisas, cofre de esencia).
Uso: python3 tools/a3_build.py [--apply]  (parte de rooms/_bak_a3/a3.tscn y escribe rooms/a3.tscn)."""
import re, base64, struct, sys
COLS, ROWS = 64, 40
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

# ---------------- terreno nuevo ----------------
def surf(x):
    if x <= 9: return 25
    if x <= 18: return 23
    if x <= 25: return 21
    if x <= 32: return 19
    if x <= 39: return 17
    if x <= 47: return 15
    return 13
solid = set()
for x in range(COLS):
    for y in range(surf(x), ROWS): solid.add((x, y))
# grieta (x10-11) desde la superficie hasta la cueva
for x in (10, 11):
    for y in range(0, 34): solid.discard((x, y))
# cueva: aire x10..43, y29..33 (suelo en 34)
for x in range(10, 44):
    for y in range(29, 34): solid.discard((x, y))
# chimenea x34..38 desde la superficie (y17) hasta la cueva
for x in range(34, 39):
    for y in range(surf(x), 34): solid.discard((x, y))
# repisas 2x2 alternadas dentro de la chimenea (techo de cada una cada 2 filas)
LEDGES = []
for i, y in enumerate(range(32, 17, -2)):
    x0 = 34 if i % 2 == 0 else 37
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
for x in range(10, 44):
    for y in range(29, 34): bg[(x, y)] = (0, 2 + (x + y) % 2, 4 + (x * 3 + y) % 2, 0)
for x in range(34, 39):
    for y in range(18, 29):
        if (x, y) not in solid: bg[(x, y)] = (0, 2 + (x + y) % 2, 4 + (x * 3 + y) % 2, 0)
for x in (10, 11):
    for y in range(26, 29): bg[(x, y)] = (0, 2 + (x + y) % 2, 4 + (x * 3 + y) % 2, 0)

out = text
out = out.replace(mf.group(0), mf.group(1) + encode(hdr, fg) + mf.group(3))
mb = layer('BackgroundTile', out)
bh, _ = decode(mb.group(2))
out = out.replace(mb.group(0), mb.group(1) + encode(bh, bg) + mb.group(3))

# ---------------- spawns, enemigos, cofre, props ----------------
def setpos(name, parent, vec):
    global out
    pat = r'(\[node name="%s" [^\n]*parent="%s"[^\n]*\n(?:[^\[]*?\n)?)position = Vector2\([^)]*\)' % (name, re.escape(parent))
    out, n = re.subn(pat, lambda m: m.group(1) + 'position = Vector2(%s, %s)' % vec, out, count=1)
    assert n == 1, name
setpos('default', 'Spawns', (72, 25*16+5)); setpos('left', 'Spawns', (56, 25*16+5))
setpos('Rat1', 'Enemies', (248, 23*16-2)); setpos('Rat2', 'Enemies', (488, 19*16-2))
setpos('Mandrake1', 'Enemies', (360, 34*16-2))
m2 = re.search(r'\[node name="Mandrake1" parent="Enemies"[^\n]*\n(?:[^\[]*\n)*', out)
blk = re.sub(r' unique_id=\d+', '', m2.group(0)).replace('Mandrake1', 'Mandrake2')
blk = re.sub(r'position = Vector2\([^)]*\)', 'position = Vector2(%d, %d)' % (27*16+8, 34*16-2), blk)
out = out.replace(m2.group(0), m2.group(0).rstrip('\n') + '\n\n' + blk.rstrip('\n') + '\n\n')
# props: conservan su x y se mueven con el desnivel del terreno
def shift_props(m):
    body = m.group(0)
    def f(mm):
        x = float(mm.group(1)); y = float(mm.group(2)); col = int(x // 16)
        nx = x
        if 10 <= col <= 11: nx = x + 64  # fuera de la grieta
        dy = (surf(int(nx // 16)) - old_top(col)) * 16
        return 'position = Vector2(%s, %s)' % (('%g' % nx), ('%g' % (y + dy)))
    return re.sub(r'position = Vector2\(([-\d.]+), ([-\d.]+)\)', f, body)
for grp in ('Props_b', 'Props_m', 'Props_f'):
    m = re.search(r'\[node name="%s" type="Node2D"[^\n]*\n(?:(?!\[node name="(?:Props_|Background|Checkpoint)")[^\n]*\n)*' % grp, out)
    out = out.replace(m.group(0), shift_props(m))
# cofre de la cueva
out = out.replace('[ext_resource type="PackedScene" path="res://scenes/checkpoint.tscn"', '[ext_resource type="Script" path="res://scripts/chest.gd" id="30_chest"]\n[ext_resource type="PackedScene" path="res://scenes/checkpoint.tscn"', 1)
out = out.rstrip('\n') + '\n\n[node name="Puzzle" type="Node2D" parent="."]\n\n[node name="ArcaCueva" type="Node2D" parent="Puzzle"]\nposition = Vector2(%d, %d)\nscript = ExtResource("30_chest")\nloot = "essence:0:3,heart:2"\n' % (41*16+8, 34*16)
if '--apply' in sys.argv:
    open('rooms/a3.tscn', 'w').write(out); print('escrito rooms/a3.tscn')
else:
    print('solid', len(solid), 'fg', len(fg), 'bg', len(bg), '(dry run)')
