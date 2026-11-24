#!/usr/bin/env python3
"""Retile ForegroundTile (Main Grass bloque 0-5 x 2-7) segun vecinos. Uso: retile.py [--apply] sala..."""
import re,base64,struct,sys,os,collections
ROLE_TILES={'TL':[(0,2)],'TR':[(5,2)],'BL':[(0,7)],'BR':[(5,7)],
 'top':[(1,2),(2,2),(3,2),(4,2)],'bottom':[(1,7),(2,7),(3,7),(4,7)],
 'left':[(0,3),(0,4),(0,5),(0,6)],'right':[(5,3),(5,4),(5,5),(5,6)],
 'int':[(c,r) for c in (2,3) for r in (3,4,5)]}
def role_of(ax,ay):
    if not(0<=ax<=5 and 2<=ay<=7): return None
    c='L' if ax==0 else 'R' if ax==5 else ''
    r='T' if ay==2 else 'B' if ay==7 else ''
    if r and c: return r+c
    if r: return 'top' if r=='T' else 'bottom'
    if c: return 'left' if c=='L' else 'right'
    return 'int'
def run(room,apply):
    p=f'rooms/{room}.tscn'; text=open(p).read()
    m=re.search(r'(\[node name="ForegroundTile" type="TileMapLayer" parent="\."[^\[]*?tile_map_data = PackedByteArray\(")([^"]*)("\))',text,re.S)
    if not m: return None
    raw=base64.b64decode(m.group(2)); hdr=raw[:2]; cells={}
    for i in range(2,len(raw),12):
        x,y,s,ax,ay,alt=struct.unpack('<hhHHHH',raw[i:i+12]); cells[(x,y)]=[s,ax,ay,alt]
    xs=[k[0] for k in cells]; ys=[k[1] for k in cells]
    x0,x1,y0,y1=min(xs),max(xs),min(ys),max(ys)
    def solid(x,y):
        pass
        v=cells.get((x,y)); return bool(v and v[0] in (0,1))
    # componentes pequenos de fuente 0 (reporte)
    seen=set(); small=[]
    for k,v in cells.items():
        if v[0]!=0 or k in seen: continue
        st=[k]; comp=[]; seen.add(k)
        while st:
            c=st.pop(); comp.append(c)
            for d in ((1,0),(-1,0),(0,1),(0,-1)):
                n=(c[0]+d[0],c[1]+d[1])
                if n in cells and cells[n][0]==0 and n not in seen: seen.add(n); st.append(n)
        if len(comp)<=2: small.append(comp)
    changed=[]
    for (x,y),v in list(cells.items()):
        if v[0]!=0: continue
        cur=role_of(v[1],v[2])
        if cur is None: continue
        N,E,S,W=solid(x,y-1),solid(x+1,y),solid(x,y+1),solid(x-1,y)
        if (not N and not S) or (not E and not W): continue
        if not N and not W: need='TL'
        elif not N and not E: need='TR'
        elif not S and not W: need='BL'
        elif not S and not E: need='BR'
        elif not N: need='top'
        elif not S: need='bottom'
        elif not W: need='left'
        elif not E: need='right'
        else: need='int'
        if cur!=need:
            opts=ROLE_TILES[need]; t=opts[(x*7+y*13)%len(opts)]
            changed.append(((x,y),(v[1],v[2]),t,cur,need)); v[1],v[2]=t
    print(room,'celdas',len(cells),'retile',len(changed),'chicos',[c for c in small])
    if apply and changed:
        out=hdr+b''.join(struct.pack('<hhHHHH',x,y,*v) for (x,y),v in cells.items())
        open(p,'w').write(text[:m.start(2)]+base64.b64encode(out).decode()+text[m.end(2):])
    return changed
if __name__=='__main__':
    a=sys.argv[1:]; ap='--apply' in a; rs=[x for x in a if x!='--apply']
    for r in rs: run(r,ap)
