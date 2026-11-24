import re,sys,os,collections
sys.path.insert(0,'tools')
from tdiff import layers
def parse(room, ref=None):
    import subprocess
    t=open(f'rooms/{room}.tscn').read() if ref is None else subprocess.run(['git','show',f'{ref}:rooms/{room}.tscn'],capture_output=True,text=True).stdout
    L=layers(t); fg=L.get('ForegroundTile') or L.get('Ground') or {}
    sub={}
    for m in re.finditer(r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\natlas = ExtResource\("([^"]+)"\)\nregion = Rect2\(([^)]*)\)',t):
        sub[m.group(1)]=[float(v) for v in m.group(3).split(',')]
    ext={m.group(2):m.group(1) for m in re.finditer(r'\[ext_resource type="Texture2D"[^\n]*path="([^"]+)" id="([^"]+)"',t)}
    out=[]
    for b in re.split(r'(?m)^(?=\[node)',t):
        m=re.match(r'\[node name="([^"]+)" type="Sprite2D" parent="(Decor|Props_[bmf])"',b)
        if not m: continue
        pos=re.search(r'^position = Vector2\(([^,]+), ([^)]+)\)',b,re.M); 
        if not pos: continue
        x,y=float(pos.group(1)),float(pos.group(2))
        off=re.search(r'^offset = Vector2\(([^,]+), ([^)]+)\)',b,re.M)
        ox,oy=(float(off.group(1)),float(off.group(2))) if off else (0,0)
        sc=re.search(r'^scale = Vector2\(([^,]+), ([^)]+)\)',b,re.M); sy=float(sc.group(2)) if sc else 1.0
        tx=re.search(r'^texture = (SubResource|ExtResource)\("([^"]+)"\)',b,re.M)
        h=None
        if tx and tx.group(1)=='SubResource' and tx.group(2) in sub: h=sub[tx.group(2)][3]
        cen='centered = false' in b
        # ground top at column
        col=int(x//16); ys=[cy for (cx,cy),v in fg.items() if cx==col and cy*16>=y-48]
        gy=min(ys)*16 if ys else None
        out.append((m.group(1),m.group(2),x,y,oy,h,sy,cen,gy))
    return out
if __name__=='__main__':
    for r in sys.argv[1:]:
        d=collections.Counter()
        for n,par,x,y,oy,h,sy,cen,gy in parse(r):
            if gy is None: continue
            d[round(y-gy)]+=1
        print(r,sorted(d.items()))
