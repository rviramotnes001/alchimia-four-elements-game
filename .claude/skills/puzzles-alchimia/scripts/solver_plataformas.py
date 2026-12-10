# Solver de la presa de C5: sitios (x0, x1, y) relativos al foso, 3 plataformas A/B/C con nivel 0..3,
# 5 valvulas (WH = sitio de cada una). Busca efectos con solucion larga y sin estados de atasco.
# adj(): hueco horizontal <= 40 px y subida <= 48 px. Ajusta FIX/PL/WH/STEP a la sala real.
import itertools, collections, random
STEP=48
FIX={'U':(-260,-128,-64),'G':(-128,-96,-32),'S':(96,128,-32),'F':(-96,96,0),'K':(-72,-24,-190),'HL':(-136,-88,-128),'HR':(76,124,-128)}
PL={'A':(-88,-40),'B':(-24,24),'C':(40,88)}
WH=['G','S','F','HL','HR']
def spots(lv):
    d=dict(FIX)
    for i,n in enumerate('ABC'): d[n]=(PL[n][0],PL[n][1],-STEP*lv[i])
    return d
def adj(a,b):
    gap=max(a[0]-b[1], b[0]-a[1],0)
    return gap<=40 and (a[2]-b[2])<=48
def graph(eff):
    start=((0,0,0),'F')
    nodes={}; edges=collections.defaultdict(list)  # (st)->[(st2,cost)]
    q=[start]; seen={start}
    while q:
        st=q.pop(); lv,sp=st; d=spots(lv)
        for t in d:
            if t!=sp and adj(d[sp],d[t]):
                ns=(lv,t); edges[st].append((ns,0))
                if ns not in seen: seen.add(ns); q.append(ns)
        for e,w in zip(eff,WH):
            if w==sp:
                nl=tuple(min(3,max(0,lv[i]+e[i])) for i in range(3))
                if nl!=lv:
                    ns=(nl,sp); edges[st].append((ns,1))
                    if ns not in seen: seen.add(ns); q.append(ns)
    return start,seen,edges
def analyze(eff):
    start,seen,edges=graph(eff)
    # coste minimo a K desde start (0-1 BFS)
    dist={start:0}; dq=collections.deque([start])
    while dq:
        st=dq.popleft()
        for ns,c in edges[st]:
            nd=dist[st]+c
            if ns not in dist or dist[ns]>nd:
                dist[ns]=nd
                (dq.append if c else dq.appendleft)(ns)
    ks=[d for (lv,sp),d in dist.items() if sp=='K']
    if not ks: return None
    # sin bloqueos: desde todo estado alcanzable se llega a K
    rev=collections.defaultdict(list)
    for a in edges:
        for b,c in edges[a]: rev[b].append(a)
    good={s for s in seen if s[1]=='K'}; q=list(good)
    while q:
        s=q.pop()
        for p in rev[s]:
            if p not in good: good.add(p); q.append(p)
    dead=len(seen-good)
    # presiones necesarias en valvulas de repisa alta
    return min(ks),dead,len(seen)
vecs=[v for v in itertools.product((-1,0,1),repeat=3) if any(v)]
random.seed(7)
best=[]
for it in range(30000):
    eff=tuple(random.choice(vecs) for _ in range(5))
    r=analyze(eff)
    if r and r[1]==0:
        best.append((r[0],r[2],eff))
best.sort(key=lambda x:(-x[0],-x[1]))
print(len(best))
for b in best[:12]: print(b)
