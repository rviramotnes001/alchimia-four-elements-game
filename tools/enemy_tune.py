"""Ajusta enemigos al presupuesto/ritmo de EnemyZones. Uso: python3 tools/enemy_tune.py [--apply]"""
import re, sys
APPLY = '--apply' in sys.argv
SKIP = {'a1','a2','b1','b2','b3','d5','e2','e5','golem'}   # a mano / arenas / sin enemigos
BUDGET = {'a3':3,'b4':2,'c1':5,'c2':6,'c3':4,'c4':5,'c5':4,'d1':4,'d2':4,'d3':5,'d4':6,'e1':6,'e3':4,'e4':8}
TOUGH = {'Wolf','Satyr'}
VALUE = {'Wolf':5,'Satyr':5,'Wasp':4,'Gota':3,'Mandrake':3,'Rat':1}   # a quién se prefiere conservar
GAP, FROM_SPAWN = 12, 10
def rd(r): return open(f'rooms/{r}.tscn').read()
def enemy_blocks(t):
    out = []
    for m in re.finditer(r'\[node name="([A-Za-z]+)(\d+)"(?: type="[^"]*")? parent="Enemies"[^\n]*\n(?:(?!\[node)[^\n]*\n?)*', t):
        pos = re.search(r'position = Vector2\(([-\d.]+), ([-\d.]+)\)', m.group(0))
        out.append(dict(name=m.group(1)+m.group(2), kind=m.group(1), x=float(pos.group(1))/16 if pos else 0, text=m.group(0)))
    return out
def spawns(t):
    return [float(a)/16 for a in re.findall(r'\[node name="[^"]+"(?: type="[^"]*")? parent="Spawns"[^\n]*\nposition = Vector2\(([-\d.]+),', t)]
tot = 0
for r, bud in BUDGET.items():
    t = rd(r); es = enemy_blocks(t); sp = spawns(t)
    keep = list(es)
    def pts(l): return sum(2 if e['kind'] in TOUGH else 1 for e in l)
    def problems(e, l):
        n = sum(1 for o in l if o is not e and abs(o['x']-e['x']) < GAP)
        n += sum(1 for s in sp if abs(s-e['x']) < FROM_SPAWN)
        return n
    removed = []
    while keep and (pts(keep) > bud or any(problems(e, keep) for e in keep)):
        # quita el que más estorba; a igualdad, el menos valioso
        worst = max(keep, key=lambda e: (problems(e, keep) + (2 if pts(keep) > bud else 0) , -VALUE[e['kind']]))
        keep.remove(worst); removed.append(worst)
    print(f"{r}: {len(es)} -> {len(keep)}  presup {pts(es)}->{pts(keep)}/{bud}  quita: {[e['name'] for e in removed]}  deja: {[(e['name'], round(e['x'])) for e in keep]}")
    if APPLY and removed:
        for e in removed: t = t.replace(e['text'], '', 1)
        open(f'rooms/{r}.tscn', 'w').write(t)
