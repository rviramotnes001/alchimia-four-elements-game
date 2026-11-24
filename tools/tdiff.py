import re,base64,struct
def layers(text):
    out={}
    for b in re.split(r'(?m)^(?=\[node)',text):
        m=re.match(r'\[node name="([^"]+)" type="TileMapLayer" parent="\."',b)
        if not m: continue
        d={}
        t=re.search(r'^tile_map_data = PackedByteArray\("([^"]*)"\)',b,re.M)
        if t:
            raw=base64.b64decode(t.group(1))
            for i in range(2,len(raw),12):
                x,y,src,ax,ay,alt=struct.unpack('<hhHHHH',raw[i:i+12]); d[(x,y)]=(src,ax,ay)
        out[m.group(1)]=d
    return out
