#!/usr/bin/env python3
## Uso (desde la raíz del proyecto): python3 tools/revisar_regreso.py
## Revisor de regreso: desde cada entrada de sala (spawn left/right), ¿se puede llegar a la salida de ese lado?
## Modelo de salto de Erek: sube hasta UP tiles (salto real ~57 px = 3.5 tiles), alcance horizontal JX tiles.
import re,glob,sys,os
sys.path.insert(0,os.path.dirname(__file__)); from tile_cells import cells
UP=3; JX=6
def nodes(s):
    out=[]
    for m in re.finditer(r'\[node name="([^"]+)"([^\]]*)\]\n((?:[^\[\n][^\n]*\n|\n)*)',s):
        out.append((m.group(1),m.group(2),m.group(3)))
    return out
def vec(body,key='position'):
    m=re.search(key+r' = Vector2\(([-\d.e]+), ([-\d.e]+)\)',body); return (float(m.group(1)),float(m.group(2))) if m else None
def check(p):
    s=open(p).read(); fg=cells(p,'ForegroundTile')
    if not fg: return None
    plats=[]  # (x0,x1,y) superficie en px
    subs={m.group(1):(float(m.group(2)),float(m.group(3))) for m in re.finditer(r'\[sub_resource type="RectangleShape2D" id="([^"]+)"\]\nsize = Vector2\(([-\d.]+), ([-\d.]+)\)',s)}
    exits={}; spawns={}
    nl=nodes(s)
    for i,(name,attr,body) in enumerate(nl):
        par=re.search(r'parent="([^"]*)"',attr); par=par.group(1) if par else ''
        if par.startswith('BackLedges/') and 'CollisionShape2D' in attr:
            pos=vec(body); sid=re.search(r'SubResource\("([^"]+)"\)',body).group(1); w,h=subs[sid]
            plats.append((pos[0]-w/2,pos[0]+w/2,pos[1]-h/2))
        if 'moving_platform' in attr or ('instance=' in attr and re.search(r'width_tiles|travel',body)):
            pos=vec(body)
            if pos:
                wt=re.search(r'width_tiles = (\d+)',body); w=int(wt.group(1))*16 if wt else 48
                tr=vec(body,'travel') or (0,0)
                steps=int(max(abs(tr[0]),abs(tr[1]))//32)+1
                for i in range(steps+1):
                    k=i/steps
                    plats.append((pos[0]+tr[0]*k,pos[0]+tr[0]*k+w,pos[1]+tr[1]*k))
        if par=='Exits' and 'room_exit' not in attr:
            pass
        if par=='Spawns': spawns[name]=vec(body)
        if par=='Exits':
            sd=re.search(r'side = (\d)',body); side=int(sd.group(1)) if sd else 1
            exits[name]=(vec(body),side)
    # shelves de presa (dam_shelf) como plataformas de 48
    for m in re.finditer(r'\[ext_resource [^\]]*path="res://scenes/(dam_shelf|moving_platform)\.tscn" id="([^"]+)"\]',s):
        kind,eid=m.group(1),m.group(2)
        for name,attr,body in nl:
            if 'ExtResource("%s")'%eid in attr:
                pos=vec(body)
                if not pos: continue
                if kind=='dam_shelf': plats.append((pos[0]-24,pos[0]+24,pos[1]))
    # superficies: tile con aire 2 tiles arriba
    stand=set()
    for (x,y) in fg:
        if (x,y-1) not in fg and (x,y-2) not in fg: stand.add((x,y))
    for x0,x1,y in plats:
        ty=int(y//16)
        for x in range(int(x0//16),int((x1-1)//16)+1): stand.add((x,ty))
    xs=[x for x,y in fg]; minx,maxx=min(xs),max(xs)
    def free(c,r): return (c,r) not in fg
    def clear(x,y,a,b):
        h=min(y,b)
        # despegue: hueco sobre Erek hasta la altura del destino (2 tiles de cuerpo)
        # despegue en diagonal: basta con que encima de Erek haya un tile libre extra (no toda la columna)
        if b < y and not free(x, y-3): 
            if not free(x+(1 if a>x else -1), y-3): return False
        step=1 if a>x else -1
        for c in range(x+step, a, step):
            if not (free(c,h-1) and free(c,h-2)): return False
        # caída en la columna de destino
        for r in range(h-2, b):
            if not free(a,r): return False
        return True
    def reach(start):
        seen={start}; st=[start]
        while st:
            x,y=st.pop()
            for (a,b) in stand_list:
                if (a,b) in seen: continue
                dy=b-y; dx=abs(a-x)
                ok = (dy>=-UP and dx<=JX) or (dy>0 and dx<=JX+dy*2)
                if ok and not clear(x,y,a,b): ok=False
                if ok: seen.add((a,b)); st.append((a,b))
        return seen
    stand_list=sorted(stand)
    res=[]
    for spname,side_exit in (('left','ExitLeft'),('right','ExitRight')):
        if spname not in spawns or side_exit not in exits: continue
        sx,sy=spawns[spname]
        col=int(sx//16); row=None
        for y in range(int(sy//16)-1,int(sy//16)+30):
            if (col,y) in stand: row=y; break
        if row is None: res.append((spname,'sin suelo bajo el spawn')); continue
        R=reach((col,row))
        edge = maxx if spname=='left' else minx   # cruzar la sala hacia el otro lado
        # a la salida se llega caminando por el borde: alguna superficie alcanzable en las 2 columnas del borde
        other='ExitRight' if spname=='left' else 'ExitLeft'
        if other not in exits: continue
        near=[(x,y) for (x,y) in R if abs(x-edge)<=1]
        if not near:
            far=max(R,key=lambda c:c[0]) if spname=='left' else min(R,key=lambda c:c[0])
            res.append((spname,'entrando por %s no llega a %s; lo más lejos: col %d fila %d (borde col %d)'%(spname,other,far[0],far[1],edge))); continue
        ey=exits[side_exit][0][1]
        if not near: res.append((spname,'NO vuelve: desde el spawn (col %d, fila %d) no se llega al otro lado'%(col,row)))
    return res
for p in sorted(glob.glob('rooms/*.tscn')):
    r=check(p)
    if r is None: continue
    print(os.path.basename(p), 'OK' if not r else r)
