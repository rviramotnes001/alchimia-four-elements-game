#!/usr/bin/env python3
"""Sube la decoración (Sprite2D en Decor/Props_b/m/f) que quedó 3-4 px bajo la superficie del suelo.
Uso: decor_raise.py [--apply] sala...   (la decoración que ya está a ras, delta 0, no se toca)"""
import re,sys,os,shutil
sys.path.insert(0,'tools')
from tdiff import layers
def run(room,apply):
    p=f'rooms/{room}.tscn'; t=open(p).read()
    fg=(layers(t).get('ForegroundTile') or {})
    changes=[]
    def fix(m):
        blk=m.group(0)
        nm=re.match(r'\[node name="([^"]+)" type="Sprite2D" parent="(Decor|Props_[bmf])"',blk)
        if not nm: return blk
        pos=re.search(r'^position = Vector2\(([^,]+), ([^)]+)\)',blk,re.M)
        if not pos: return blk
        x,y=float(pos.group(1)),float(pos.group(2))
        col=int(x//16)
        ys=[cy for (cx,cy) in fg if cx==col and cy*16>=y-48]
        if not ys: return blk
        d=round(y-min(ys)*16)
        if d not in (3,4): return blk
        ny=y-d
        fmt=lambda v: ('%g'%v)
        changes.append((nm.group(1),d))
        return blk.replace(pos.group(0),f'position = Vector2({pos.group(1)}, {fmt(ny)})',1)
    new=re.sub(r'(?m)^\[node name="[^"]+" type="Sprite2D" parent="(?:Decor|Props_[bmf])"[^\[]*',fix,t)
    print(room,len(changes),'subidos')
    if apply and changes:
        os.makedirs('rooms/_bak_decor',exist_ok=True)
        open('rooms/_bak_decor/.gdignore','a').close()
        shutil.copy(p,f'rooms/_bak_decor/{room}.tscn')
        open(p,'w').write(new)
if __name__=='__main__':
    a=sys.argv[1:]; ap='--apply' in a
    for r in [x for x in a if x!='--apply']: run(r,ap)
