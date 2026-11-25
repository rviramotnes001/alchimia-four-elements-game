#!/usr/bin/env python3
"""Crea rooms/golem.tscn (arena del Gólem) a partir de e5.tscn y conecta E5 -> arena. Idempotente."""
import re, sys
sys.path.insert(0, 'tools')
import importlib.util
spec = importlib.util.spec_from_file_location('ch1_tail', 'tools/ch1_tail.py'); ct = importlib.util.module_from_spec(spec); spec.loader.exec_module(ct)

t = open('rooms/e5.tscn').read()
# --- E5: salida derecha hacia la arena
if 'ExitRight' not in t:
    blk = '''[node name="ExitRight" type="Area2D" parent="Exits"]
position = Vector2(1424, 288)
collision_layer = 0
collision_mask = 2
script = ExtResource("3_do2ss")
side = 1
target_room = &"golem"
target_spawn = &"left"

[node name="Shape" type="CollisionShape2D" parent="Exits/ExitRight"]
shape = SubResource("RectangleShape2D_pqtsn")

'''
    t = t.replace('[node name="Puzzle" type="Node2D" parent="."', blk + '[node name="Puzzle" type="Node2D" parent="."', 1)
    open('rooms/e5.tscn', 'w').write(t); print('e5 conectada')

g = t
COLS, ROWS, TOP, BOT = 64, 36, 26, 46
# raíz
g = g.replace('room_id = &"e5"', 'room_id = &"golem"').replace('room_title = "ROOM_E5"', 'room_title = "ROOM_GOLEM"')
g = re.sub(r'^cols = \d+', 'cols = %d' % COLS, g, flags=re.M); g = re.sub(r'^rows = \d+', 'rows = %d' % ROWS, g, flags=re.M)
g = g.replace('[node name="E5"', '[node name="Golem"', 1)
# terreno: suelo plano + muro derecho
m = ct.layer_re('ForegroundTile').search(g)
hdr, _ = ct.decode(m.group(2))
solid = set(); cells = []
for x in range(-2, COLS + 2):
    for y in range(TOP, BOT + 1): solid.add((x, y))
for x in (COLS, COLS + 1):
    for y in range(6, TOP): solid.add((x, y))
fg = {}
ct.roles_assign(solid, sorted(solid), fg)
g = g.replace(m.group(0), m.group(1) + ct.encode(hdr, fg) + m.group(3))
# spawns
fy = TOP * 16 + 5
g = re.sub(r'(name="default" type="Marker2D"[^\n]*\n)position = Vector2\([^)]*\)', r'\1position = Vector2(72, %d)' % fy, g)
g = re.sub(r'(name="left" type="Marker2D"[^\n]*\n)position = Vector2\([^)]*\)', r'\1position = Vector2(56, %d)' % fy, g)
g = re.sub(r'(name="right" type="Marker2D"[^\n]*\n)position = Vector2\([^)]*\)', r'\1position = Vector2(%d, %d)' % (COLS * 16 - 40, fy), g)
# salida izquierda -> E5 (lado derecho); quitar la derecha
g = g.replace('target_room = &"e4"', 'target_room = &"e5"')
g = re.sub(r'\[node name="ExitRight".*?(?=\[node name="Puzzle")', '', g, flags=re.S)
# puzzle/decor: se vacían y se arma lo de la arena
a = g.index('[node name="Puzzle"'); b = g.index('[node name="Decor"')
g = g[:a] + '''[node name="Puzzle" type="Node2D" parent="."]

[node name="Checkpoint" type="Node2D" parent="Puzzle" instance=ExtResource("4_6cm8k")]
position = Vector2(120, %d)
script = ExtResource("5_45a38")
checkpoint_id = &"arena_golem"

''' % (TOP * 16) + g[b:]
# quitar decoración fuera de la sala (x > ancho)
def drop_far(text, parent):
    def rep(m):
        p = re.search(r'position = Vector2\(([-\d.]+),', m.group(0))
        return '' if p and float(p.group(1)) > COLS * 16 - 24 else m.group(0)
    return re.sub(r'\[node name="[^"]*" [^\n]*parent="%s"[^\n]*\n(?:(?!\[node)[^\n]*\n?)*' % parent, rep, text)
g = drop_far(g, 'Decor'); g = drop_far(g, 'Props_b')
# jefe
g = re.sub(r'\n\[node name="Enemies".*?(?=\n\[node name="(?!Wolf|Satyr|Rat))', '', g, flags=re.S) if '[node name="Enemies"' in g else g
g = g.replace('[ext_resource type="Script" path="res://scripts/room.gd"', '[ext_resource type="PackedScene" path="res://scenes/enemy_golem.tscn" id="golem_s"]\n[ext_resource type="Script" path="res://scripts/room.gd"', 1)
g = g.rstrip('\n') + '\n\n[node name="Enemies" type="Node2D" parent="."]\n\n[node name="Golem1" parent="Enemies" instance=ExtResource("golem_s")]\nposition = Vector2(%d, %d)\n' % (COLS * 16 - 260, TOP * 16 - 2)
open('rooms/golem.tscn', 'w').write(g); print('golem.tscn escrita', len(g))

# registro
w = open('scripts/world.gd').read()
if '&"golem"' not in w:
    w = w.replace('\t&"e5": "res://rooms/e5.tscn",\n', '\t&"e5": "res://rooms/e5.tscn",\n\t&"golem": "res://rooms/golem.tscn",\n', 1); open('scripts/world.gd', 'w').write(w)
z = open('scripts/enemy_zones.gd').read()
if '&"golem"' not in z:
    z = z.replace('\t&"e5": {"sector": "E", "budget": 0},\n', '\t&"e5": {"sector": "E", "budget": 0},\n\t&"golem": {"sector": "E", "budget": 99},\n', 1)
    z = z.replace('"Gota", "Wasp", "Mandrake"]}', '"Gota", "Wasp", "Mandrake", "Golem"]}', 1); open('scripts/enemy_zones.gd', 'w').write(z)
c = open('translations/texts.csv').read()
if 'ROOM_GOLEM' not in c: open('translations/texts.csv', 'w').write(c.rstrip('\n') + '\nROOM_GOLEM,Golem Arena,Arena del Gólem\n')
