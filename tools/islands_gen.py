# Builds all ten islands (tools/isles/*.py) and checks the gaps between them.
import sys, math; sys.path.insert(0, 'tools/isles')
from common import save
import importlib
A = [getattr(importlib.import_module(k), k)() for k in 'oak farm trader mushroom vending dead ruin castle skydock wreck'.split()]
for s in A: save(s)
for i, a in enumerate(A):
    for b in A[i+1:]:
        d = min(math.dist(p, q) for p in a.w for q in b.w)
        if d < 6: print('gap', a.id, b.id, round(d, 1))
