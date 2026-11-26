"""Coloca pinchos (Hazard) y antorchas (decorativas) en suelo plano de varias salas. Idempotente."""
import re, base64, struct
def rd(r): return open(f'rooms/{r}.tscn').read()
def wr(r, t): open(f'rooms/{r}.tscn', 'w').write(t)
def tops(t):
    m = re.search(r'name="ForegroundTile".*?tile_map_data = PackedByteArray\("([^"]*)"\)', t, re.S)
    raw = base64.b64decode(m.group(1)); d = {}
    for i in range(2, len(raw), 12):
        x, y, *_ = struct.unpack('<hhHHHH', raw[i:i+12])
        d[x] = min(d.get(x, 999), y)
    return d
def add_ext(t, path, typ, eid):
    if path in t: return t, re.search(r'path="%s" id="([^"]+)"' % re.escape(path), t).group(1)
    end = t.index('\n', t.rindex('[ext_resource')) + 1
    return t[:end] + '[ext_resource type="%s" path="%s" id="%s"]\n' % (typ, path, eid) + t[end:], eid
PLAN = {'b4': ('haz', 2), 'c1': ('haz', 2), 'c2': ('haz', 1), 'd3': ('haz', 2), 'e3': ('haz', 2),
        'c4': ('torch', 1), 'd1': ('torch', 1), 'e1': ('torch', 1), 'e4': ('torch', 1)}
for r, (kind, n) in PLAN.items():
    t = rd(r)
    if f'name="{"Pinchos" if kind=="haz" else "Antorcha"}1"' in t: continue
    cols = int(re.search(r'^cols = (\d+)', t, re.M).group(1))
    tp = tops(t)
    used = [(float(a), float(b)) for a, b in re.findall(r'position = Vector2\(([-\d.]+), ([-\d.]+)\)', t)]
    cands = []
    for c in range(int(cols*0.25), int(cols*0.85)):
        if all(c+k in tp and tp[c+k] == tp[c] for k in range(0, 2)):
            x = (c + 1.5) * 16; y = tp[c] * 16
            if all(abs(x-ux) > 40 or abs(y-uy) > 40 for ux, uy in used): cands.append((x, y))
    picks = []
    for x, y in cands:
        if all(abs(x-px) > cols*16*0.2 for px, _ in picks): picks.append((x, y))
        if len(picks) >= n: break
    if not picks: print(r, 'sin sitio'); continue
    path, typ = ('res://scenes/hazard.tscn', 'hz') if kind == 'haz' else ('res://scenes/elemental_torch.tscn', 'tc')
    t, eid = add_ext(t, path, 'PackedScene', typ)
    if '[node name="Puzzle"' not in t: t = t.rstrip('\n') + '\n\n[node name="Puzzle" type="Node2D" parent="."]\n'
    for i, (x, y) in enumerate(picks, 1):
        nm = ('Pinchos' if kind == 'haz' else 'Antorcha') + str(i)
        t = t.rstrip('\n') + f'\n\n[node name="{nm}" parent="Puzzle" instance=ExtResource("{eid}")]\nposition = Vector2({x:g}, {y:g})\n'
    wr(r, t); print(r, kind, picks)
