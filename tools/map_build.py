#!/usr/bin/env python3
"""Genera los datos del mapa (Capítulo 1) desde las salas: python3 tools/map_build.py

Lee rooms/*.tscn (tamaño, terreno de ForegroundTile*, salidas, checkpoints, cofres, puertas secretas,
jefe, puerta de la cueva, nichos del Agua) y escribe:
  art/UI/map/rooms/<id>_fill.png  interior de la sala (aire), 1 px = SCALE tiles
  art/UI/map/rooms/<id>_line.png  contorno (borde entre aire y roca)
  scripts/map_layout.gd           capítulos, posiciones de salas e iconos (MapLayout.CHAPTERS / ROOMS / LINKS)
Los capítulos y sus salas se declaran en tools/map_chapters.json. Las salas se colocan solas siguiendo sus salidas
(izquierda/derecha/arriba/abajo); las secretas se detectan por sus SecretDoor.
Correrlo otra vez tras cambiar el terreno o las salidas de una sala. No toca las salas.
Para mover una sala a mano en el mapa: OFFSETS (en px del mapa).
"""
import base64, json, os, re, struct
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SCALE = 2  # tiles por pixel del mapa
TILE = 16
CONFIG = os.path.join(ROOT, "tools/map_chapters.json")  # capítulos y sus salas
OFFSETS = {}  # p. ej. {"c2": (0, -4)}
OUT_IMG = os.path.join(ROOT, "art/UI/map/rooms")
OUT_GD = os.path.join(ROOT, "scripts/map_layout.gd")

V2 = re.compile(r"Vector2\(([-\d.e]+),\s*([-\d.e]+)\)")


def parse(path):
    ext, nodes = {}, []
    cur = None
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("[ext_resource"):
            i = re.search(r' id="([^"]+)"', line).group(1)
            ext[i] = re.search(r'path="([^"]+)"', line).group(1)
        elif line.startswith("[node "):
            g = lambda k: (re.search(" " + k + r'="([^"]*)"', line) or [None, None])[1]
            inst = re.search(r'instance=ExtResource\("([^"]+)"\)', line)
            cur = {"name": g("name"), "type": g("type"), "parent": g("parent"),
                   "inst": inst.group(1) if inst else None, "props": {}}
            nodes.append(cur)
        elif line.startswith("["):
            cur = None
        elif cur is not None and " = " in line:
            k, v = line.split(" = ", 1)
            cur["props"][k.strip()] = v.strip()
    for n in nodes:
        n["path"] = "." if n["parent"] is None else (n["name"] if n["parent"] == "." else n["parent"] + "/" + n["name"])
        if n["inst"]:
            n["scene"] = ext.get(n["inst"], "")
        s = re.search(r'ExtResource\("([^"]+)"\)', n["props"].get("script", ""))
        n["script"] = ext.get(s.group(1), "") if s else ""
    by_path = {n["path"]: n for n in nodes}

    def gpos(n):
        x = y = 0.0
        p = n["path"]
        while p and p != ".":
            m = by_path.get(p)
            if m is None:
                break
            v = V2.search(m["props"].get("position", ""))
            if v:
                x += float(v.group(1)); y += float(v.group(2))
            p = m["parent"] if m["parent"] not in (None, ".") else None
        return x, y
    for n in nodes:
        n["gpos"] = gpos(n)
    return nodes


def strval(v):
    m = re.search(r'"([^"]*)"', v or "")
    return m.group(1) if m else ""


def room_info(rid):
    nodes = parse(os.path.join(ROOT, "rooms", rid + ".tscn"))
    root = nodes[0]["props"]
    cols = int(root.get("cols", 80)); rows = int(root.get("rows", 24))
    solid = set()
    for n in nodes:
        if n["type"] == "TileMapLayer" and n["name"].startswith("ForegroundTile"):
            m = re.search(r'PackedByteArray\("([^"]*)"\)', n["props"].get("tile_map_data", ""))
            if not m:
                continue
            b = base64.b64decode(m.group(1))
            ox, oy = int(n["gpos"][0] // TILE), int(n["gpos"][1] // TILE)
            for k in range(2, len(b) - 11, 12):
                x, y = struct.unpack("<hh", b[k:k + 4])
                solid.add((x + ox, y + oy))
    exits, marks = [], []
    for n in nodes:
        x, y = n["gpos"]
        sc, scene = n["script"], n.get("scene", "")
        if sc.endswith("room_exit.gd"):
            exits.append({"side": int(n["props"].get("side", 1)), "y": y, "x": x,
                          "to": strval(n["props"].get("target_room"))})
        elif scene.endswith("checkpoint.tscn"):
            marks.append(("save", x, y, ""))
        elif sc.endswith("chest.gd"):
            # Nichos de reserva del Agua (aún sin premio definitivo): salen en el mapa pero no cuentan en el progreso.
            later = n["name"].startswith("ArcaNicho") and strval(n["props"].get("loot")) == "coin:30"
            marks.append(("chest_later" if later else "chest", x, y, "chest:%s:%s" % (rid, n["name"])))
        elif sc.endswith("secret_door.gd"):
            marks.append(("secret", x, y, strval(n["props"].get("target_room"))))
        elif sc.endswith("cave_gate.gd"):
            marks.append(("gate", x, y, "cave_gate_open"))
        elif scene.endswith("enemy_golem.tscn"):
            marks.append(("boss", x, y, "golem_defeated"))
        elif sc.endswith("water_seed.gd"):
            marks.append(("water", x, y, ""))
    return {"id": rid, "cols": cols, "rows": rows, "solid": solid, "exits": exits, "marks": marks}


def silhouette(r):
    w, h = (r["cols"] + SCALE - 1) // SCALE, (r["rows"] + SCALE - 1) // SCALE
    air = [[True] * w for _ in range(h)]
    for j in range(h):
        for i in range(w):
            c = sum((i * SCALE + a, j * SCALE + b) in r["solid"] for a in range(SCALE) for b in range(SCALE))
            air[j][i] = c * 2 < SCALE * SCALE
    gaps = set()  # bordes abiertos donde hay salida
    for e in r["exits"]:
        jy = int(e["y"] // TILE // SCALE)
        side_i = 0 if e["side"] == 0 else w - 1
        for d in range(-4, 2):
            gaps.add((side_i, jy + d))
    fill = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    line = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    W = (255, 255, 255, 255)
    for j in range(h):
        for i in range(w):
            if air[j][i]:
                ring = i in (0, w - 1) or j in (0, h - 1)
                if ring and (i, j) not in gaps:
                    line.putpixel((i, j), W)
                else:
                    fill.putpixel((i, j), W)
            else:
                near = any(0 <= i + a < w and 0 <= j + b < h and air[j + b][i + a]
                           for a in (-1, 0, 1) for b in (-1, 0, 1))
                if near:
                    line.putpixel((i, j), W)
    return fill, line, w, h


def place(chapter_rooms, rooms):
    """Coloca las salas de un capítulo (en tiles) siguiendo sus salidas, desde la primera. Devuelve {id: (x, y)}."""
    first = chapter_rooms[0]
    pos = {first: (0, 0)}
    queue = [first]
    while queue:
        a = queue.pop(0)
        ax, ay = pos[a]
        for ea in rooms[a]["exits"]:
            b = ea["to"]
            if b not in chapter_rooms or b in pos or b not in rooms:
                continue
            eb = next((e for e in rooms[b]["exits"] if e["to"] == a), None)
            side = ea["side"]
            if side in (0, 1):  # izquierda / derecha: se alinean en altura
                dy = round((ea["y"] - (eb["y"] if eb else ea["y"])) / TILE / SCALE) * SCALE
                bx = ax + rooms[a]["cols"] if side == 1 else ax - rooms[b]["cols"]
                pos[b] = (bx, ay + dy)
            else:  # arriba / abajo: se alinean en horizontal
                dx = round((ea["x"] - (eb["x"] if eb else ea["x"])) / TILE / SCALE) * SCALE
                by = ay + rooms[a]["rows"] if side == 3 else ay - rooms[b]["rows"]
                pos[b] = (ax + dx, by)
            queue.append(b)
    # Salas del capítulo que ninguna salida alcanza: se colocan a la derecha, para que el juego no falle.
    far = max(p[0] + rooms[r]["cols"] for r, p in pos.items())
    for r in chapter_rooms:
        if r not in pos:
            print("AVISO: la sala %s no se conecta con las demás del capítulo; la pongo aparte." % r)
            pos[r] = (far + 8, 0)
            far += rooms[r]["cols"] + 8
    return pos


def world_rooms():
    """Ids registrados en World.ROOMS (para avisar de salas que no están en el mapa)."""
    src = open(os.path.join(ROOT, "scripts/world.gd"), encoding="utf-8").read()
    block = re.search(r"const ROOMS := \{(.*?)\n\}", src, re.S)
    return re.findall(r'&"(\w+)":', block.group(1)) if block else []


def main():
    os.makedirs(OUT_IMG, exist_ok=True)
    cfg = json.load(open(CONFIG, encoding="utf-8"))["chapters"]
    rooms = {}

    def load(rid):
        if rid not in rooms:
            rooms[rid] = room_info(rid)
        return rooms[rid]

    chapters = []  # [{"cfg", "main", "secrets", "pos", "links"}]
    for c in cfg:
        main_ids = [r for r in c["rooms"] if os.path.exists(os.path.join(ROOT, "rooms", r + ".tscn"))]
        for r in c["rooms"]:
            if r not in main_ids:
                print("AVISO: rooms/%s.tscn no existe; la salto." % r)
        for r in main_ids:
            load(r)
        secrets = []
        for r in main_ids:
            for m in rooms[r]["marks"]:
                if m[0] == "secret" and m[3] not in main_ids and m[3] not in secrets \
                        and os.path.exists(os.path.join(ROOT, "rooms", m[3] + ".tscn")):
                    secrets.append(m[3])
                    load(m[3])
        pos = place(main_ids, rooms)
        rects = {rid: (pos[rid][0], pos[rid][1], rooms[rid]["cols"], rooms[rid]["rows"]) for rid in main_ids}
        links = []
        for sid in secrets:
            parent = next(rid for rid in main_ids for m in rooms[rid]["marks"] if m[0] == "secret" and m[3] == sid)
            door = next(m for m in rooms[parent]["marks"] if m[0] == "secret" and m[3] == sid)
            px, py = pos[parent]
            dx, dy = px + door[1] / TILE, py + door[2] / TILE
            s = rooms[sid]
            sx = int(round((dx - s["cols"] / 2) / SCALE)) * SCALE
            pr = rects[parent]
            cands = [pr[1] + pr[3] + 8, pr[1] - s["rows"] - 8]
            if door[2] / TILE < pr[3] / 2:
                cands.reverse()
            sy = cands[0]
            for cy in cands:
                if not any(sx < r[0] + r[2] and sx + s["cols"] > r[0] and cy < r[1] + r[3] and cy + s["rows"] > r[1]
                           for r in rects.values()):
                    sy = cy
                    break
            sy = int(round(sy / SCALE)) * SCALE
            pos[sid] = (sx, sy)
            rects[sid] = (sx, sy, s["cols"], s["rows"])
            links.append((parent, sid, (dx, dy)))
        chapters.append({"cfg": c, "main": main_ids, "secrets": secrets, "pos": pos, "links": links})

    covered = {r for ch in chapters for r in ch["main"] + ch["secrets"]}
    for rid in world_rooms():
        if rid not in covered:
            print("AVISO: la sala '%s' está en World.ROOMS pero no en tools/map_chapters.json: no saldrá en el mapa." % rid)

    out = ["class_name MapLayout", "extends RefCounted",
           "## GENERADO por tools/map_build.py: no editar a mano (correr el script otra vez).",
           "## Se declara en tools/map_chapters.json. Posiciones en px del mapa (1 px = %d tiles), cada capítulo con su origen." % SCALE,
           "## Iconos: save, chest, secret, gate, boss, water. Una sala que no esté aquí simplemente no sale en el mapa.",
           "", "const SCALE := %d" % SCALE, "", "const CHAPTERS := {"]
    for ch in chapters:
        c = ch["cfg"]
        boss = c.get("boss")
        out.append('\t%d: {"title": "%s", "progress": "%s", "path": [%s], "boss_room": &"%s", "boss_flag": "%s"},' % (
            c["id"], c["title"], c.get("progress", "MAP_PROGRESS"), ", ".join('&"%s"' % r for r in ch["main"]),
            boss["room"] if boss else "", boss["flag"] if boss else ""))
    out.append("}")
    out.append("const ROOMS := {")
    total_w = total_h = 0
    for ch in chapters:
        c, pos = ch["cfg"], ch["pos"]
        minx = min(p[0] for p in pos.values())
        miny = min(p[1] for p in pos.values())
        ch["min"] = (minx, miny)
        for rid in ch["main"] + ch["secrets"]:
            r = rooms[rid]
            fill, line, w, h = silhouette(r)
            fill.save(os.path.join(OUT_IMG, rid + "_fill.png"))
            line.save(os.path.join(OUT_IMG, rid + "_line.png"))
            ox, oy = OFFSETS.get(rid, (0, 0))
            mx, my = (pos[rid][0] - minx) // SCALE + ox, (pos[rid][1] - miny) // SCALE + oy
            marks = []
            for kind, x, y, data in r["marks"]:
                marks.append('{"kind": &"%s", "pos": Vector2i(%d, %d), "data": "%s"}' % (
                    kind, mx + int(x / TILE / SCALE), my + int(y / TILE / SCALE), data))
            doors = []
            for e in r["exits"]:
                doors.append("Vector2i(%d, %d)" % (mx + (0 if e["side"] == 0 else w - 1), my + int(e["y"] / TILE / SCALE)))
            zone = "golem" if rid == "golem" else rid[0]
            secret = rid in ch["secrets"]
            out.append('\t&"%s": {"chapter": %d, "pos": Vector2i(%d, %d), "size": Vector2i(%d, %d), "zone": "%s", "secret": %s,' % (
                rid, c["id"], mx, my, w, h, zone, "true" if secret else "false"))
            out.append('\t\t"title": "ROOM_%s", "doors": [%s],' % (rid.upper(), ", ".join(doors)))
            out.append('\t\t"marks": [%s]},' % ", ".join(marks))
    out.append("}")
    out.append("## Pasadizos a salas secretas: [sala, secreta, puerta (px), entrada de la secreta (px)].")
    out.append("const LINKS := [")
    for ch in chapters:
        minx, miny = ch["min"]
        for parent, sid, (dx, dy) in ch["links"]:
            sx, sy = (ch["pos"][sid][0] - minx) // SCALE, (ch["pos"][sid][1] - miny) // SCALE
            sw = (rooms[sid]["cols"] + 1) // SCALE
            sh = (rooms[sid]["rows"] + 1) // SCALE
            ty = sy if sy > (dy - miny) / SCALE else sy + sh - 1
            out.append('\t[&"%s", &"%s", Vector2i(%d, %d), Vector2i(%d, %d)],' % (
                parent, sid, int((dx - minx) / SCALE), int((dy - miny) / SCALE), sx + sw // 2, ty))
    out.append("]")
    open(OUT_GD, "w", encoding="utf-8").write("\n".join(out) + "\n")
    for ch in chapters:
        pos = ch["pos"]
        bx = max(p[0] + rooms[k]["cols"] for k, p in pos.items()) - ch["min"][0]
        by = max(p[1] + rooms[k]["rows"] for k, p in pos.items()) - ch["min"][1]
        print("capítulo %d: %d salas (+%d secretas), %dx%d px" % (ch["cfg"]["id"], len(ch["main"]), len(ch["secrets"]), bx // SCALE, by // SCALE))


if __name__ == "__main__":
    main()
