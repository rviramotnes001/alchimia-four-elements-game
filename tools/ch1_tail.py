#!/usr/bin/env python3
"""Enriquece B4 y C1-E4: sustituye el terreno desde la primera columna que cambia (cola de la sala) por un tramo nuevo
(escalones de 2 filas, colinas y valles; sin pendientes), reubica lo que cuelga del suelo y añade enemigos.
Parte de las salas ya migradas (ForegroundTile/BackgroundTile/FrontgroundTile). Uso: ch1_tail.py [--apply] sala...
Respaldo: git (HEAD). NO usar con A1-A3, B1-B3."""
import re, sys, base64, struct, collections
BAK = 'tools/_bak_chapter1_rooms.gd.txt'
spec_text = open(BAK).read()

def parse_segs(txt):
    out = []
    for m in re.finditer(r'(F|U|Dn|R|D)\.call\((\d+)\)', txt):
        out.append((m.group(1), int(m.group(2))))
    return out

def room_info(rid):
    m = re.search(r'_room\(&"%s", "[^"]*", (\d+), (\d+), (\d+),\n\t\t\t\[([^\]]*)\]' % rid, spec_text)
    return int(m.group(1)), int(m.group(2)), int(m.group(3)), parse_segs(m.group(4))

def tops_of(base, segs, cols):
    # misma semántica que TerrainShapes.profile (x0 = -2); R/D no consumen columnas
    used = sum(n for t, n in segs if t in ('F', 'U', 'Dn'))
    segs = segs + [('F', max(cols + 6 - 2 - used, 1))]
    tops = {}; x = -2; cy = base
    for t, n in segs:
        if t == 'F':
            for i in range(n): tops[x + i] = cy
            x += n
        elif t == 'Dn':
            for i in range(n): tops[x + i] = cy + i
            x += n; cy += n
        elif t == 'U':
            for i in range(n): tops[x + i] = cy - 1 - i
            x += n; cy -= n
        elif t == 'R': cy -= n
        elif t == 'D': cy += n
    return tops

def expand(tail):
    out = []
    for t, n in tail:
        if t in ('U', 'Dn'):
            step = 'R' if t == 'U' else 'D'
            if n >= 4:
                a = n // 2
                out += [(step, 2), ('F', a), (step, 2), ('F', n - a)]
            else:
                out += [(step, 2), ('F', n)]
        else:
            out.append((t, n))
    return out

NEW = {
'b4': "F.call(14), U.call(3), F.call(14), U.call(3), F.call(30), Dn.call(3), F.call(8), Dn.call(3), F.call(4), Dn.call(2), F.call(10)",
'c1': "F.call(14), Dn.call(5), F.call(36), U.call(5), F.call(10), U.call(2), F.call(10), Dn.call(4), F.call(14), U.call(4), F.call(8), R.call(2), F.call(10)",
'c2': "F.call(12), Dn.call(8), F.call(36), R.call(8), F.call(14), F.call(10), U.call(4), F.call(10), Dn.call(4), F.call(14), R.call(2), F.call(10)",
'c3': "F.call(12), U.call(4), F.call(12), R.call(6), F.call(10), Dn.call(6), F.call(14), U.call(4), F.call(10), R.call(2), F.call(14), Dn.call(4), F.call(10)",
'c4': "F.call(14), U.call(4), F.call(12), U.call(4), F.call(16), Dn.call(4), F.call(20), U.call(4), F.call(12), Dn.call(4), F.call(10), U.call(2), F.call(12)",
'c5': "F.call(14), U.call(3), F.call(22), U.call(3), F.call(22), U.call(3), F.call(16), F.call(18), Dn.call(4), F.call(10), U.call(4), F.call(10)",
'd1': "F.call(14), U.call(3), F.call(14), U.call(3), F.call(14), U.call(3), F.call(14), Dn.call(3), F.call(24), Dn.call(4), F.call(10)",
'd2': "F.call(18), R.call(8), F.call(12), R.call(8), F.call(10), Dn.call(6), F.call(12), U.call(4), F.call(8), R.call(2), F.call(10)",
'd3': "F.call(56), U.call(4), F.call(10), Dn.call(4), F.call(34)",
'd4': "F.call(14), U.call(3), F.call(14), U.call(3), F.call(30), Dn.call(3), F.call(10), F.call(14), U.call(4), F.call(10), Dn.call(4), F.call(10)",
'd5': "F.call(20), Dn.call(3), F.call(36), U.call(3), F.call(10)",
'e1': "F.call(14), Dn.call(4), F.call(12), Dn.call(4), F.call(12), Dn.call(4), F.call(14), Dn.call(3), F.call(12), F.call(14), U.call(4), F.call(14)",
'e2': "F.call(14), U.call(3), F.call(30), Dn.call(3), F.call(10), U.call(4), F.call(8), Dn.call(4), F.call(20)",
'e3': "F.call(12), Dn.call(8), F.call(48), U.call(8), F.call(12), F.call(10), Dn.call(4), F.call(14), U.call(4), F.call(8)",
'e4': "F.call(14), U.call(3), F.call(20), Dn.call(3), F.call(20), U.call(3), F.call(8), U.call(4), F.call(6), Dn.call(4), F.call(8), F.call(20)",
}
# enemigos nuevos por sala: (tipo, x)
ADD = {
'b4': [('Rat', 22), ('Mandrake', 70)],
'c1': [('Rat', 60), ('Rat', 88), ('Rat', 20)],
'c2': [('Wolf', 100), ('Rat', 114)],
'c3': [('Wolf', 64), ('Rat', 90)],
'c4': [('Rat', 80), ('Wolf', 96), ('Rat', 110)],
'c5': [('Rat', 106)],
'd1': [('Mandrake', 98)],
'd2': [('Mandrake', 48), ('Mandrake', 64), ('Gota', 72)],
'd3': [('Satyr', 98)],
'd4': [('Mandrake', 80), ('Gota', 96), ('Satyr', 112)],
'd5': [('Mandrake', 26), ('Satyr', 40), ('Mandrake', 52), ('Satyr', 64)],
'e1': [('Satyr', 98), ('Gota', 76)],
'e2': [],
'e3': [('Gota', 80), ('Satyr', 110)],
'e4': [('Satyr', 24), ('Wolf', 74), ('Wolf', 40)],
}
# enemigos que ya había y no hay que duplicar: se conservan. Solo se añade lo de ADD que no exista cerca.

def layer_re(name):
    return re.compile(r'(\[node name="%s" type="TileMapLayer" parent="\."[^\[]*?tile_map_data = PackedByteArray\(")([^"]*)("\))' % name, re.S)
def decode(b64):
    raw = base64.b64decode(b64); hdr = raw[:2]; cells = {}
    for i in range(2, len(raw), 12):
        x, y, s, ax, ay, alt = struct.unpack('<hhHHHH', raw[i:i+12]); cells[(x, y)] = (s, ax, ay, alt)
    return hdr, cells
def encode(hdr, cells):
    return base64.b64encode(hdr + b''.join(struct.pack('<hhHHHH', x, y, *v) for (x, y), v in sorted(cells.items()))).decode()

def roles_assign(solid, cells_to_set, fg):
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
    for (x, y) in cells_to_set:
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
            if S((x-1, y)) and role(x-1, y) == 'left': t = (1, 4 + h % 2)
            elif S((x+1, y)) and role(x+1, y) == 'right': t = (4, 4 + h % 2)
            elif S((x, y-1)) and role(x, y-1) in ('top', 'TL', 'TR'): t = (2 + h % 2, 3)
            else: t = (2 + h % 2, 4 + (h // 2) % 2)
        fg[(x, y)] = (0, t[0], t[1], 0)

import glob
def find_template(kind):
    for f in sorted(glob.glob('rooms/*.tscn')):
        t = open(f).read()
        mt = re.search(r'\[node name="%s\d*" type="[^"]*" parent="Enemies"[^\n]*instance=ExtResource\("([^"]+)"\)\]\n(?:[^\[]*\n)*' % kind, t)
        if not mt: continue
        sp = re.search(r'\[ext_resource type="PackedScene"[^\n]*path="([^"]+)" id="%s"\]' % re.escape(mt.group(1)), t)
        sc = re.search(r'script = ExtResource\("([^"]+)"\)', mt.group(0))
        scp = None
        if sc:
            q = re.search(r'\[ext_resource type="Script"[^\n]*path="([^"]+)" id="%s"\]' % re.escape(sc.group(1)), t)
            scp = q.group(1) if q else None
        return mt.group(0), sp.group(1), scp
    return None

def run(rid, apply):
    p = f'rooms/{rid}.tscn'; text = open(p).read()
    cols, rows, base, old_segs = room_info(rid)
    new_segs = parse_segs(NEW[rid])
    k = 0
    while k < min(len(old_segs), len(new_segs)) and old_segs[k] == new_segs[k]: k += 1
    new_full = new_segs[:k] + expand(new_segs[k:])
    old_t = tops_of(base, old_segs, cols); new_t = tops_of(base, new_full, cols)
    xs = sorted(old_t)
    X0 = next((x for x in xs if old_t[x] != new_t.get(x, old_t[x])), None)
    if X0 is None: print(rid, 'sin cambios de terreno'); X0 = cols + 4
    mf = layer_re('ForegroundTile').search(text)
    hdr, fg = decode(mf.group(2))
    bottom = max(y for (_, y) in fg)
    for key in [c for c in fg if c[0] >= X0]: del fg[key]
    solid = set(fg)
    new_cells = []
    for x in range(X0, max(c[0] for c in list(fg) + [(cols + 4, 0)]) + 1):
        if x not in new_t: continue
        for y in range(new_t[x], bottom + 1):
            solid.add((x, y)); new_cells.append((x, y))
    boundary = [c for c in fg if X0 - 2 <= c[0] < X0 and fg[c][0] == 0 and fg[c][1] <= 5 and 2 <= fg[c][2] <= 7]
    roles_assign(solid, new_cells + boundary, fg)
    out = text.replace(mf.group(0), mf.group(1) + encode(hdr, fg) + mf.group(3))
    for name in ('BackgroundTile', 'FrontgroundTile'):
        m = layer_re(name).search(out)
        if m:
            h2, c2 = decode(m.group(2))
            for key in [c for c in c2 if c[0] >= X0]: del c2[key]
            out = out.replace(m.group(0), m.group(1) + encode(h2, c2) + m.group(3))
    # --- reubicar nodos que cuelgan del suelo (x >= X0)
    def dy_at(x):
        col = int(x // 16)
        return (new_t.get(col, old_t.get(col, 0)) - old_t.get(col, new_t.get(col, 0))) * 16
    lines = out.split('\n'); res = []; cur_parent = None; cur_name = None; shifted = 0
    skip_parents = ('Spawns', 'Exits', 'Background')
    for ln in lines:
        mm = re.match(r'\[node name="([^"]+)"[^\]]*?(?:parent="([^"]*)")?', ln)
        if ln.startswith('[node'):
            cur_name = re.match(r'\[node name="([^"]+)"', ln).group(1)
            pm = re.search(r'parent="([^"]*)"', ln); cur_parent = pm.group(1) if pm else None
        pm = re.match(r'position = Vector2\(([-\d.]+), ([-\d.]+)\)', ln)
        if pm and cur_parent is not None and cur_parent.split('/')[0] not in skip_parents and cur_name not in ('default', 'left', 'right') \
                and not (cur_parent.startswith('Background') or 'Layer' in cur_parent):
            x = float(pm.group(1)); y = float(pm.group(2))
            if x >= X0 * 16:
                d = dy_at(x)
                if d:
                    ln = 'position = Vector2(%s, %s)' % (pm.group(1), ('%g' % (y + d))); shifted += 1
        cm = re.match(r'closed_y = ([-\d.]+)', ln)
        if cm and cur_name:
            # puerta: se reubica con su posición (mismo dy)
            pos = re.search(r'\[node name="%s"[^\n]*\n(?:[^\[]*?\n)?position = Vector2\(([-\d.]+),' % re.escape(cur_name), text)
            if pos and float(pos.group(1)) >= X0 * 16:
                ln = 'closed_y = %g' % (float(cm.group(1)) + dy_at(float(pos.group(1))))
        res.append(ln)
    out = '\n'.join(res)
    # spawn derecho
    def set_spawn(name, col):
        nonlocal out
        pat = r'(\[node name="%s" type="Marker2D" parent="Spawns"[^\n]*\n)position = Vector2\(([-\d.]+), ([-\d.]+)\)' % name
        m = re.search(pat, out)
        if m and col >= X0:
            out = out.replace(m.group(0), m.group(1) + 'position = Vector2(%s, %g)' % (m.group(2), float(m.group(3)) + dy_at(float(m.group(2)))))
    set_spawn('right', cols - 4)
    # --- enemigos nuevos
    added = []
    if 'parent="Enemies"' not in out and ADD.get(rid):
        out = out.rstrip('\n') + '\n\n[node name="Enemies" type="Node2D" parent="."]\n\n'
    for kind, x in ADD.get(rid, []):
        tmpl = find_template(kind)
        if tmpl is None: print(rid, 'sin plantilla para', kind); continue
        blk, scene_path, script_path = tmpl
        def ensure(path, typ):
            nonlocal out
            m_ = re.search(r'\[ext_resource type="%s"[^\n]*path="%s" id="([^"]+)"\]' % (typ, re.escape(path)), out)
            if m_: return m_.group(1)
            nid = 'x%d_%s' % (abs(hash(path)) % 100000, typ[:2])
            hdr_end = out.index('\n', out.index('[ext_resource')) + 1
            out = out[:hdr_end] + '[ext_resource type="%s" path="%s" id="%s"]\n' % (typ, path, nid) + out[hdr_end:]
            return nid
        eid = ensure(scene_path, 'PackedScene')
        sid = ensure(script_path, 'Script') if script_path else None
        n = 1
        while re.search(r'\[node name="%s%d"' % (kind, n), out): n += 1
        nb = re.sub(r' unique_id=\d+', '', blk)
        nb = re.sub(r'\[node name="%s\d*"' % kind, '[node name="%s%d"' % (kind, n), nb, count=1)
        nb = re.sub(r'instance=ExtResource\("[^"]+"\)', 'instance=ExtResource("%s")' % eid, nb, count=1)
        if sid: nb = re.sub(r'script = ExtResource\("[^"]+"\)', 'script = ExtResource("%s")' % sid, nb, count=1)
        off = -48 if kind == 'Wasp' else -2
        nb = re.sub(r'position = Vector2\([-\d.]+, [-\d.]+\)', 'position = Vector2(%d, %g)' % (x * 16 + 8, new_t.get(x, base) * 16 + off), nb, count=1)
        # inserta al final del nodo Enemies
        mE = list(re.finditer(r'\[node name="[^"]*" [^\n]*parent="Enemies"[^\n]*\n(?:[^\[]*\n)*', out))
        if mE:
            last = mE[-1]
            out = out.replace(last.group(0), last.group(0).rstrip('\n') + '\n\n' + nb.rstrip('\n') + '\n\n', 1)
        else:
            mm = re.search(r'\[node name="Enemies"[^\n]*\n', out)
            out = out[:mm.end()] + '\n' + nb.rstrip('\n') + '\n' + out[mm.end():]
        added.append('%s%d@%d' % (kind, n, x))
    print(rid, 'X0=%s' % X0, 'nuevas celdas', len(new_cells), 'nodos movidos', shifted, 'enemigos', added)
    if apply: open(p, 'w').write(out)

if __name__ == '__main__':
    ap = '--apply' in sys.argv
    for r in [a for a in sys.argv[1:] if not a.startswith('--')]: run(r, ap)
