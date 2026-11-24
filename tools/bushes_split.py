#!/usr/bin/env python3
"""Bushes.png trae 2 arbustos (chico arriba, grande abajo). Cada sprite Bushes_N muestra solo uno:
N impar -> grande, N par -> chico. Uso: bushes_split.py [--apply] sala..."""
import re,sys,os,shutil
FULL='Rect2(0, 1, 57, 61)'
BIG=('Rect2(0, 35, 57, 27)','Vector2(-28.5, -27)')
SMALL=('Rect2(1, 1, 32, 29)','Vector2(-16, -29)')
def run(room,apply):
    p=f'rooms/{room}.tscn'; t=open(p).read()
    exts=set(re.findall(r'\[ext_resource type="Texture2D"[^\n]*Bushes\.png" id="([^"]+)"',t))
    if not exts: return
    subs={}
    for m in re.finditer(r'\[sub_resource type="AtlasTexture" id="([^"]+)"\]\natlas = ExtResource\("([^"]+)"\)\nregion = (Rect2\([^)]*\))\n',t):
        if m.group(2) in exts: subs[m.group(1)]=m.group(3)
    nodes=list(re.finditer(r'(?m)^\[node name="Bushes_(\d+)" type="Sprite2D"[^\[]*',t))
    uses={}
    for n in nodes:
        m=re.search(r'texture = SubResource\("([^"]+)"\)',n.group(0))
        if m: uses[m.group(1)]=uses.get(m.group(1),0)+1
    out=t; done=0; extra=''
    for n in reversed(nodes):
        blk=n.group(0); num=int(n.group(1))
        m=re.search(r'texture = SubResource\("([^"]+)"\)',blk)
        if not m or subs.get(m.group(1))!=FULL: continue
        reg,off=BIG if num%2==1 else SMALL
        sid=m.group(1)
        if uses[sid]>1:
            new=f'{sid}_b{num}'
            extra+=f'[sub_resource type="AtlasTexture" id="{new}"]\natlas = ExtResource("{[e for e in exts][0]}")\nregion = {reg}\n\n'
            nb=blk.replace(f'SubResource("{sid}")',f'SubResource("{new}")')
        else:
            out=out.replace(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{[k for k in exts if k][0]}")\nregion = {FULL}',
                            f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("{[k for k in exts if k][0]}")\nregion = {reg}',1) if False else out
            nb=blk
        nb=re.sub(r'offset = Vector2\([^)]*\)',f'offset = {off}',nb) if 'offset = ' in nb else nb.replace('centered = false','centered = false\noffset = '+off,1)
        out=out[:n.start()]+nb+out[n.end():]
        subs[sid]=subs[sid]
        done+=1
    # regiones de los sub_resources de uso único
    for n in nodes:
        m=re.search(r'texture = SubResource\("([^"]+)"\)',n.group(0)); 
        if not m or m.group(1) not in subs or subs[m.group(1)]!=FULL or uses[m.group(1)]>1: continue
        reg=(BIG if int(n.group(1))%2==1 else SMALL)[0]
        out=re.sub(r'(\[sub_resource type="AtlasTexture" id="%s"\]\natlas = ExtResource\("[^"]+"\)\nregion = )Rect2\([^)]*\)'%re.escape(m.group(1)),r'\g<1>'+reg,out,1)
    if extra:
        i=out.index('[node ')
        out=out[:i]+extra+out[i:]
    print(room,done)
    if apply and done:
        os.makedirs('rooms/_bak_bushes',exist_ok=True); open('rooms/_bak_bushes/.gdignore','a').close()
        shutil.copy(p,f'rooms/_bak_bushes/{room}.tscn'); open(p,'w').write(out)
if __name__=='__main__':
    a=sys.argv[1:]; ap='--apply' in a
    for r in [x for x in a if x!='--apply']: run(r,ap)
