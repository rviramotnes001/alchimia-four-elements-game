# Lista las piezas de puzzle de cada sala: python3 audit_puzzles.py rooms/*.tscn
import re,sys
for f in sys.argv[1:]:
    s=open(f).read()
    ext={}
    for m in re.finditer(r'\[ext_resource[^\]]*path="res://(?:scripts|scenes)/([^"]+)"[^\]]*id="([^"]+)"\]',s):
        ext[m.group(2)]=m.group(1).rsplit('.',1)[0]
    res=[]
    for m in re.finditer(r'\[node name="([^"]+)"([^\]]*)\]\n((?:[^\[\n][^\n]*\n)*)',s):
        name,hdr,body=m.groups()
        par=re.search(r'parent="([^"]*)"',hdr)
        if not par or not par.group(1).startswith('Puzzle'): continue
        src=re.search(r'instance=ExtResource\("([^"]+)"\)',hdr) or re.search(r'script = ExtResource\("([^"]+)"\)',body)
        kind=ext.get(src.group(1),'?') if src else 'node'
        if kind in ('lamp','checkpoint','node','fruit_tree','tree_art'): continue
        props=[l for l in body.split("\n") if re.match(r'(targets|arrow_only|levers|inverse_targets|order|auto_reset_time|latch_time|one_shot|travel|crumble|required|symbol|hide_hint|effects|count|reward_key|lock|speed)',l)]
        pos=re.search(r'position = Vector2\(([^)]*)\)',body)
        res.append(f"  {name} [{kind}] @{pos.group(1) if pos else ''} "+" | ".join(p.replace('Array[NodePath]','').replace('NodePath','') for p in props))
    if res: print("==",f.split('/')[-1]); print("\n".join(res))
