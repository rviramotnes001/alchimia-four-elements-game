import re,base64,struct,sys
def cells(path,layer="ForegroundTile"):
    s=open(path).read()
    i=s.find('[node name="%s"'%layer); m=re.search(r'tile_map_data = PackedByteArray\("([^"]*)"\)',s[i:])
    if not m or m.start()>2000: return set()
    b=base64.b64decode(m.group(1)); out=set()
    for k in range(2,len(b)-11,12):
        x,y=struct.unpack('<hh',b[k:k+4]); out.add((x,y))
    return out
if __name__=="__main__":
    c=cells(sys.argv[1])
    for col in map(int,sys.argv[2:]):
        ys=sorted(y for x,y in c if x==col); print(col, ys[:12])
