#!/usr/bin/env python3
"""Genera las salas secretas S1 (Tras la cascada) y S4 (Tronco hueco) como rooms/s1.tscn y rooms/s4.tscn.
Uso: tools/secret_rooms.py [s1|s4 ...]   (sin argumentos: las dos). Sobrescribe: ya editadas a mano, no regenerar.
Terreno: Main Grass (fuente 0) con el mismo reparto de roles que tools/retile.py; fondo de cueva: Most Cave (fuente 3)."""
import base64, struct, sys

TILE = 16
COLS, ROWS = 40, 23
FLOOR = 17  # fila de la superficie del suelo


def pack(cells):
    out = bytearray(b"\x00\x00")
    for (x, y), (s, ax, ay) in sorted(cells.items(), key=lambda k: (k[0][0], k[0][1])):
        out += struct.pack("<hhHHHH", x, y, s, ax, ay, 0)
    return base64.b64encode(bytes(out)).decode()


def role_tile(solid, x, y):
    up, dn = (x, y - 1) not in solid, (x, y + 1) not in solid
    lf, rt = (x - 1, y) not in solid, (x + 1, y) not in solid
    k = (x * 7 + y * 13)
    if up and lf: return (0, 2)
    if up and rt: return (5, 2)
    if dn and lf: return (0, 7)
    if dn and rt: return (5, 7)
    if up: return (1 + k % 4, 2)
    if dn: return (1 + k % 4, 7)
    if lf: return (0, 3 + k % 4)
    if rt: return (5, 3 + k % 4)
    return (2 + k % 2, 3 + k % 3)


def terrain(raised, pool=None):
    """raised: lista de (x0, x1, fila_superficie) con tramos más altos que el suelo. pool: (x0, x1) excavado 2 filas."""
    solid = set()
    for x in range(COLS):
        for y in range(0, 3):          # techo
            solid.add((x, y))
        for y in range(FLOOR, ROWS):   # suelo
            solid.add((x, y))
    for y in range(ROWS):              # paredes
        for x in (0, 1, COLS - 2, COLS - 1):
            solid.add((x, y))
    for x0, x1, row in raised:
        for x in range(x0, x1 + 1):
            for y in range(row, FLOOR):
                solid.add((x, y))
    if pool:
        for x in range(pool[0], pool[1] + 1):
            for y in (FLOOR, FLOOR + 1):
                solid.discard((x, y))
    fg = {c: (0,) + role_tile(solid, *c) for c in solid}
    bg = {}
    for x in range(COLS):
        for y in range(ROWS):
            if (x, y) not in solid:
                bg[(x, y)] = (3, 5 + ((x + 1) % 4), 9 + ((y - 33) % 4))
    return fg, bg


def node(name, parent, ntype="Node2D", props=None, script=None):
    s = f'[node name="{name}" type="{ntype}" parent="{parent}"]\n' if parent else f'[node name="{name}" type="{ntype}"]\n'
    if script:
        s += f"script = ExtResource(\"{script}\")\n"
    for k, v in (props or {}).items():
        s += f"{k} = {v}\n"
    return s + "\n"


def v2(x, y):
    return f"Vector2({x}, {y})"


def build(room_id, title, darkness, raised, pool, spawn_x, door, chests, lamps, pool_node=None, door_target=("", "")):
    fg, bg = terrain(raised, pool)
    t = '[gd_scene format=3]\n\n'
    t += '[ext_resource type="Script" path="res://scripts/room.gd" id="room"]\n'
    t += '[ext_resource type="TileSet" path="res://tiles/forest_tileset.tres" id="ts"]\n'
    t += '[ext_resource type="Script" path="res://scripts/secret_door.gd" id="door"]\n'
    t += '[ext_resource type="Script" path="res://scripts/chest.gd" id="chest"]\n'
    t += '[ext_resource type="Script" path="res://scripts/lamp.gd" id="lamp"]\n'
    t += '[ext_resource type="Script" path="res://scripts/scenery.gd" id="scn"]\n\n'
    t += f'[node name="{room_id.upper()}" type="Node2D"]\nscript = ExtResource("room")\nroom_id = &"{room_id}"\nroom_title = "{title}"\n'
    t += f'cols = {COLS}\nrows = {ROWS}\ndarkness = {darkness}\ngrass_enabled = true\n\n'
    t += '[node name="BackgroundTile" type="TileMapLayer" parent="."]\nz_index = -3\n'
    t += f'tile_map_data = PackedByteArray("{pack(bg)}")\ntile_set = ExtResource("ts")\ncollision_enabled = false\n\n'
    t += '[node name="ForegroundTile" type="TileMapLayer" parent="."]\n'
    t += f'tile_map_data = PackedByteArray("{pack(fg)}")\ntile_set = ExtResource("ts")\n\n'
    t += '[node name="FrontgroundTile" type="TileMapLayer" parent="."]\nz_index = 3\ntile_set = ExtResource("ts")\ncollision_enabled = false\nnavigation_enabled = false\n\n'
    fy = FLOOR * TILE
    t += node("Spawns", ".")
    t += node("default", "Spawns", "Marker2D", {"position": v2(spawn_x, fy)})
    t += node("Exits", ".")
    t += node("Puzzle", ".")
    t += node("Salida", "Puzzle", "Area2D", {"position": v2(door, fy), "style": '"cave"', "prompt_text": '"Salir"', "target_room": f'&"{door_target[0]}"',
                                             "target_spawn": f'&"{door_target[1]}"'}, "door")
    for name, x, y, loot in chests:
        t += node(name, "Puzzle", "Node2D", {"position": v2(x, y), "loot": f'"{loot}"'}, "chest")
    t += node("Decor", ".")
    for i, (x, y) in enumerate(lamps):
        t += node(f"Farol{i + 1}", "Decor", "Node2D", {"position": v2(x, y)}, "lamp")
    if pool_node:
        t += node("Poza", ".", "Node2D", {"z_index": -4, "position": v2(*pool_node[0]), "width_tiles": pool_node[1]}, "scn")
    return t


ROOMS = {
    # S1: gruta tras la cascada de C3. Poza poco profunda en medio y un saliente a la derecha con el cofre.
    "s1": dict(title="ROOM_S1", darkness=0.38, raised=[(30, 37, 15)], pool=(13, 22), spawn_x=72, door=72,
               chests=[("CofreVida", 33 * TILE + 8, 15 * TILE, "maxpotion,coin:15")],
               lamps=[(6 * TILE + 8, FLOOR * TILE), (28 * TILE, FLOOR * TILE)],
               pool_node=((13 * TILE, (FLOOR + 2) * TILE), 10), door_target=("c3", "from_s1")),
    # S4: el interior del tronco. Dos cofres: monedas abajo, esencias arriba por unos escalones de corteza.
    "s4": dict(title="ROOM_S4", darkness=0.12, raised=[(22, 25, 16), (26, 29, 15), (30, 37, 14)], pool=None, spawn_x=72, door=72,
               chests=[("CofreMonedas", 14 * TILE + 8, FLOOR * TILE, "coin:40"),
                       ("CofreEsencias", 33 * TILE + 8, 14 * TILE, "essence:0:3,coin:20")],
               lamps=[(6 * TILE + 8, FLOOR * TILE), (20 * TILE, FLOOR * TILE)], door_target=("b3", "from_s4")),
}

if __name__ == "__main__":
    ids = sys.argv[1:] or list(ROOMS)
    for rid in ids:
        open(f"rooms/{rid}.tscn", "w").write(build(rid, **ROOMS[rid]))
        print("ok", rid)
