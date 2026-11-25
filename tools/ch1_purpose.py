#!/usr/bin/env python3
"""Propósitos de sala: cadena de llaves con regreso, carteles de pista (TutorialHint), salas fill/descanso con menos enemigos,
cofre del guardián en D5. No toca A1, A2, B1, B2, B3. Idempotente. Uso: ch1_purpose.py"""
import re, base64, struct

def rd(r): return open(f'rooms/{r}.tscn').read()
def wr(r, t): open(f'rooms/{r}.tscn', 'w').write(t)

def node_block(t, name):
    m = re.search(r'\[node name="%s"[^\n]*\n(?:(?!\[node)[^\n]*\n?)*' % re.escape(name), t)
    return m

def set_prop(t, name, prop, val):
    m = node_block(t, name)
    if not m: print('  !! sin nodo', name); return t
    b = m.group(0)
    if re.search(r'^%s = ' % prop, b, re.M): nb = re.sub(r'^%s = .*$' % prop, '%s = %s' % (prop, val), b, flags=re.M)
    else: nb = b.rstrip('\n') + '\n%s = %s\n\n' % (prop, val)
    return t.replace(b, nb, 1)

def remove_enemies(t, kinds):
    for k in kinds:
        t = re.sub(r'\[node name="%s\d*"[^\n]*parent="Enemies"[^\n]*\n(?:(?!\[node)[^\n]*\n?)*' % k, '', t)
    return t

def ext(t, typ, path, eid):
    if path in t: return t, re.search(r'path="%s" id="([^"]+)"' % re.escape(path), t).group(1)
    end = t.index('\n', t.rindex('[ext_resource')) + 1
    return t[:end] + '[ext_resource type="%s" path="%s" id="%s"]\n' % (typ, path, eid) + t[end:], eid

def pos_of(t, name):
    m = node_block(t, name)
    p = re.search(r'position = Vector2\(([-\d.]+), ([-\d.]+)\)', m.group(0))
    return float(p.group(1)), float(p.group(2))

def add_hint(r, anchor, key, size=(160, 110), dx=0, dy=-24):
    t = rd(r)
    if f'text_key = "{key}"' in t: return
    x, y = pos_of(t, anchor)
    t, hid = ext(t, 'Script', 'res://scripts/tutorial_hint.gd', 'hint_s')
    if '[node name="Hints"' not in t:
        t = t.rstrip('\n') + '\n\n[node name="Hints" type="Node2D" parent="."]\n'
    t = t.rstrip('\n') + '\n\n[node name="Pista_%s" type="Area2D" parent="Hints"]\nposition = Vector2(%g, %g)\nscript = ExtResource("%s")\ntext_key = "%s"\nsize = Vector2(%d, %d)\n' % (key, x + dx, y + dy, hid, key, size[0], size[1])
    wr(r, t); print(r, 'pista', key)

def ground_top(r, col):
    t = rd(r)
    m = re.search(r'name="ForegroundTile".*?tile_map_data = PackedByteArray\("([^"]*)"\)', t, re.S)
    raw = base64.b64decode(m.group(1)); best = 999
    for i in range(2, len(raw), 12):
        x, y, *_ = struct.unpack('<hhHHHH', raw[i:i+12])
        if x == col: best = min(best, y)
    return best

# --- KeyDB: llave del Santuario
k = open('scripts/key_db.gd').read()
if '"santuario"' not in k:
    k = k.replace('\t"silver": {"name": "Llave de plata"', '\t"santuario": {"name": "Llave del Santuario", "tier": "silver", "color": Color(1.0, 0.85, 0.5), "hint": "Las rocas del santuario guardan su llave"},\n\t"silver": {"name": "Llave de plata"', 1)
    open('scripts/key_db.gd', 'w').write(k)

# --- cadena de llaves
t = rd('b4')
for n in ('Roca1', 'Roca2', 'Roca3'): t = set_prop(t, n, 'reward_key', '"santuario"')
wr('b4', t)
t = rd('a3'); t = set_prop(t, 'ArcaCueva', 'key', '"santuario"'); wr('a3', t)
t = rd('c1'); t = set_prop(t, 'ArcaPlata', 'loot', '"potion,essence:0:2"'); wr('c1', t)
t = rd('c3'); t = set_prop(t, 'ArcaAlta', 'key', '"cascada"'); t = set_prop(t, 'ArcaAlta', 'loot', '"heart:2,essence:0:3"'); wr('c3', t)
t = rd('e1')
t = re.sub(r'(\[node name="ArcaPlata".*?\n)key = "cascada"\n', r'\1', t, flags=re.S, count=1)
t = set_prop(t, 'ArcaPlata', 'loot', '"key:cascada,potion,arrows:6"'); wr('e1', t)
# D3 ya pide "cripta"; D5 la entrega
t = rd('d5')
if 'ArcaGuardian' not in t:
    cols = int(re.search(r'^cols = (\d+)', t, re.M).group(1)); col = cols - 12
    top = ground_top('d5', col)
    t, cid = ext(t, 'Script', 'res://scripts/chest.gd', 'chest_s')
    if '[node name="Puzzle"' not in t: t = t.rstrip('\n') + '\n\n[node name="Puzzle" type="Node2D" parent="."]\n'
    t = t.rstrip('\n') + '\n\n[node name="ArcaGuardian" type="Node2D" parent="Puzzle"]\nposition = Vector2(%d, %d)\nscript = ExtResource("%s")\nloot = "key:cripta,essence:0:3,heart:2"\n' % (col * 16 + 8, top * 16, cid)
    wr('d5', t); print('d5 cofre guardián en col', col, 'top', top)

# --- fill / descanso: menos enemigos
for r, kinds in (('b4', ['Mandrake']), ('c3', ['Wolf', 'Gota']), ('e1', ['Satyr', 'Wolf', 'Wasp']), ('e4', ['Wolf', 'Satyr', 'Wasp', 'Rat', 'Gota', 'Mandrake'])):
    t = rd(r); t = remove_enemies(t, kinds); wr(r, t)

# --- carteles
add_hint('b4', 'Roca2', 'HINT_B4', (420, 120))
add_hint('a3', 'ArcaCueva', 'HINT_A3')
add_hint('c3', 'ArcaAlta', 'HINT_C3')
add_hint('d3', 'ArcaOro', 'HINT_D3')
add_hint('e1', 'ArcaPlata', 'HINT_E1')
add_hint('e4', 'ArcaFinal', 'HINT_E4')

# --- textos
rows = {
 'HINT_B4': ('"Three elements, three empty homes. What is missing, the path keeps."', '"Tres elementos, tres hogares vacíos. Lo que falta, el camino lo guarda."'),
 'HINT_A3': ('"A sanctuary lock. Its key waits among the stones."', '"Un cerrojo de santuario. Su llave espera entre las rocas."'),
 'HINT_C3': ('"The waterfall guards this chest. The lake will give the key."', '"La cascada guarda este cofre. El lago dará la llave."'),
 'HINT_D3': ('"The guardian of the roots keeps this key."', '"El guardián de las raíces custodia esta llave."'),
 'HINT_E1': ('"The lake remembers what the forest forgot."', '"El lago recuerda lo que el bosque olvidó."'),
 'HINT_E4': ('"Rest, traveler. Beyond, the stone giant waits."', '"Descansa, viajero. Más allá espera el gigante de piedra."'),
}
c = open('translations/texts.csv').read()
for k, (en, es) in rows.items():
    if k + ',' not in c: c = c.rstrip('\n') + '\n%s,%s,%s\n' % (k, en, es)
open('translations/texts.csv', 'w').write(c)
print('ok')
