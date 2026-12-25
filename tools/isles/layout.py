# Finds a centre for every new island so bridge lengths and gaps match the live map. Writes positions.json.
import json, math, random, sys, os
import numpy as np
sys.path.insert(0, 'tools/isles')
from common import spin, TURN
now = {k: np.array(v) for k, v in json.load(open('assets/islands/now/cells.json')).items()}; ids = list(now)
new = {}
for k in ids:
    d = json.load(open(f'assets/islands/{k}.json')); loose = {tuple(q) for r in d['rocks'].values() for q in r}; c = {(x, z) for n, x, y, z in d['blocks'] if y == 0 and (x, z) not in loose} | {(x, z) for x, z, h in d['top']}
    new[k] = np.array([spin(x, z, TURN.get(k, 0)) for x, z in c])
def rim(a):
    s = set(map(tuple, a)); return np.array([p for p in a if any((p[0]+i, p[1]+j) not in s for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))])
now = {k: rim(v) for k, v in now.items()}; new = {k: rim(v) for k, v in new.items()}
home = lambda a: (np.hypot(*a.T).min(), np.abs(a).sum(1).min())
gap = lambda a, b: math.sqrt(((a[:, None]-b[None])**2).sum(2).min())
H = {k: home(v) for k, v in now.items()}; G = {(a, b): gap(now[a], now[b]) for i, a in enumerate(ids) for b in ids[i+1:]}
mid = {k: (v.min(0)+v.max(0))/2 for k, v in now.items()}; ang = {k: math.atan2(v[1], v[0]) for k, v in mid.items()}
def own(k, p):
    e, m = home(new[k]+p); d = abs((math.atan2(p[1], p[0])-ang[k]+math.pi) % math.tau-math.pi); return 6*(e-H[k][0])**2+2*(m-H[k][1])**2+60*d*d
def pair(a, b, P):
    want = min(G[a, b], 14); g = gap(new[a]+P[a], new[b]+P[b]) if np.hypot(*(np.array(P[a])-P[b])) < 48 else 99; return (40 if want < 10 else 5)*max(0, want-g)**2
rnd = random.Random(3); P = {k: np.round(mid[k]*1.12).astype(int) for k in ids}
O = {k: own(k, P[k]) for k in ids}; Q = {q: pair(*q, P) for q in G}; best = (1e9, None)
for t in range(40000):
    T = 30*(1-t/40000)**2+.05; k = rnd.choice(ids); old = P[k]; P[k] = old+np.array([rnd.randint(-2, 2), rnd.randint(-2, 2)])
    o = own(k, P[k]); q = {x: pair(*x, P) for x in G if k in x}; d = o-O[k]+sum(q[x]-Q[x] for x in q)
    if d < 0 or rnd.random() < math.exp(-d/T): O[k] = o; Q.update(q)
    else: P[k] = old
    c = sum(O.values())+sum(Q.values())
    if c < best[0]-1e-6: best = (c, {k: [int(v) for v in P[k]] for k in ids})
P = best[1]; json.dump(P, open('tools/isles/positions.json', 'w')); print('cost', round(best[0], 1))
print('island     bridge blocks now -> new   straight line now -> new   centre')
for k in ids: e, m = home(new[k]+P[k]); print(f'{k:9} {H[k][1]:4} -> {m:<4} {H[k][0]:14.1f} -> {e:.1f}   {P[k]}')
print('gaps under 14 now -> new'); 
for (a, b), g in G.items():
    n = gap(new[a]+P[a], new[b]+P[b])
    if min(g, n) < 14: print(f'  {a}-{b}: {g:.1f} -> {n:.1f}')

# rocks stay only where they are 7+ blocks from every other island and rock, and not on the way home
off, kept = {}, []
for k in ids:
    for n, c in json.load(open(f'assets/islands/{k}.json'))['rocks'].items():
        a = np.array([spin(x, z, TURN.get(k, 0)) for x, z in c])+P[k]
        if home(a)[0] < H[k][0]+4 or any(gap(a, new[o]+P[o]) < 7 for o in ids if o != k) or any(o != k and gap(a, b) < 7 for o, b in kept): off.setdefault(k, []).append(int(n))
        else: kept.append((k, a))
json.dump(off, open('tools/isles/rocks_off.json', 'w')); print('rocks kept', len(kept), 'removed', off)
