# Bridge lengths and neighbour gaps: python tools/isles/gaps.py old.json new.json
import json, sys, math, numpy as np
sys.path.insert(0, 'tools/isles')
from common import spin, TURN
A, B = (json.load(open(p)) for p in sys.argv[1:3]); off = json.load(open('tools/isles/rocks_off.json')); S = {}
for k in A:
    d = json.load(open(f'assets/islands/{k}.json')); loose = {tuple(q) for r in d['rocks'].values() for q in r}
    c = {(x, z) for n, x, y, z in d['blocks'] if y == 0 and (x, z) not in loose} | {(x, z) for x, z, h in d['top']}
    S[k] = np.array([spin(x, z, TURN.get(k, 0)) for x, z in c])
h = lambda P, k: np.abs(S[k]+P[k]).sum(1).min()
g = lambda P, a, b: math.sqrt((((S[a]+P[a])[:, None]-(S[b]+P[b])[None])**2).sum(2).min())
for k in A: print(f'{k:9} from home {h(A,k)} -> {h(B,k)}   {A[k]} -> {B[k]}')
K = list(A)
for i, a in enumerate(K):
    for b in K[i+1:]:
        if g(A, a, b) < 9: print(f'{a}-{b}: {g(A,a,b):.1f} -> {g(B,a,b):.1f}')
