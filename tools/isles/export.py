# Turns the approved designs into install data in final world studs: assets/islands/install/<id>.json
import sys, json, math, importlib, os
from collections import deque
sys.path.insert(0, 'tools/isles')
import common
from common import TURN, SEE
common.EXPORT.update(trader=1, skydock=3, all=0)
BUDGET = dict(oak=(7, 87), trader=(3, 45), farm=(3, 43), dead=(15, 0), skydock=(3, 45), vending=(3, 44), castle=(6, 82))
LOGS = dict(oak=[(-1, 3, 3), (0, 3, 3), (-1, 4, 3), (0, 4, 3), (-1, 5, 3), (0, 5, 3), (0, 3, 4)])  # above the roots, front of the trunk
KEEP = dict(dead={(x, y, 3) for x in (-3, -2) for y in range(1, 9)})  # the face stays
PLATES = [(4, -4), (5, -4), (-5, -4), (-6, -3), (2, -6), (-3, -6)]
N6 = ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))
def mul(A, C): return [[sum(A[i][k]*C[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
def rot(x, y, z):
    (a, b, c), (d, e, f) = [[g(math.radians(q)) for q in (x, y, z)] for g in (math.cos, math.sin)]
    return mul(mul([[1, 0, 0], [0, a, -d], [0, d, a]], [[b, 0, e], [0, 1, 0], [-e, 0, b]]), [[c, -f, 0], [f, c, 0], [0, 0, 1]])
def quat(M):
    w = [1+M[0][0]+M[1][1]+M[2][2], 1+M[0][0]-M[1][1]-M[2][2], 1-M[0][0]+M[1][1]-M[2][2], 1-M[0][0]-M[1][1]+M[2][2]]; i = max(range(4), key=lambda k: w[k]); s = 2*math.sqrt(w[i])
    a, b, c = M[2][1]-M[1][2], M[0][2]-M[2][0], M[1][0]-M[0][1]; d, e, f = M[0][1]+M[1][0], M[0][2]+M[2][0], M[1][2]+M[2][1]
    q = {0: (a, b, c, s*s), 1: (s*s, d, e, a), 2: (d, s*s, f, b), 3: (e, f, s*s, c)}[i]; q = [v/s for v in q]
    n = math.sqrt(sum(v*v for v in q)); q = [q[0]/n, q[1]/n, q[2]/n, q[3]/n]
    return [round(v, 5)+0 for v in q]
R = lambda v, n=3: (lambda r: int(r) if r == int(r) else r)(round(v, n))
def boxes(cells):
    best = None
    for order in ((0, 2, 1), (2, 0, 1), (1, 0, 2), (1, 2, 0)):
        left, out = set(cells), []
        for c in sorted(cells, key=lambda c: [c[i] for i in reversed(order)]):
            if c not in left: continue
            n = [1, 1, 1]
            for ax in order:
                while True:
                    face = [tuple(c[i]+(n[ax] if i == ax else o[i]) for i in range(3)) for o in ((a, b, d) for a in range(n[0]) for b in range(n[1]) for d in range(n[2])) if o[ax] == 0]
                    if all(f in left for f in face): n[ax] += 1
                    else: break
            left -= {(c[0]+a, c[1]+b, c[2]+d) for a in range(n[0]) for b in range(n[1]) for d in range(n[2])}
            out.append(([c[i]+(n[i]-1)/2 for i in range(3)], n))
        if best is None or len(out) < len(best): best = out
    return best
class Prop:
    def __init__(s, p, z, r): s.p, s.z = p, [v/2 for v in z]; s.M = rot(*r); s.e = [sum(abs(s.M[i][k])*s.z[k] for k in range(3)) for i in range(3)]
    def has(s, q): d = [q[i]-s.p[i] for i in range(3)]; return all(abs(sum(s.M[i][k]*d[i] for i in range(3))) <= s.z[k] for k in range(3))
    def cells(s): return [(x, y, z) for x in range(round(s.p[0]-s.e[0]), round(s.p[0]+s.e[0])+1) for y in range(round(s.p[1]-s.e[1]), round(s.p[1]+s.e[1])+1) for z in range(round(s.p[2]-s.e[2]), round(s.p[2]+s.e[2])+1)]
WALK = [(a/7-3/7, b, c/7-3/7) for a in range(7) for b in (-.25, -.1, .05, .2, .35, .45) for c in range(7)]
CORE = [(a, b, c) for a in (-.4, -.2, 0, .2, .4) for b in (-.4, -.2, 0, .2, .4) for c in (-.4, -.2, 0, .2, .4)]
def export(id):
    s = getattr(importlib.import_module(id), id)(); o = s.out(); turn = TURN.get(id, 0); B = s.b; X0, Z0 = json.load(open('tools/isles/positions.json'))[id]; notes = []
    yaw = rot(0, turn, 0); c, n = round(yaw[0][0]), round(yaw[0][2])
    W = lambda x, y, z: [R((X0+x*c+z*n)*4), R(100+y*4), R((Z0-x*n+z*c)*4)]
    small = lambda q: max(q[3:6]) <= .45 or max(q[3], q[5]) < .1
    def props():  # everything that isn't a whole block, for overlap tests
        P = [Prop(e[1:4], e[4:7], e[7:10]) for e in s.extra if 'Tuft' not in e[0] and min(e[4:7]) > .125 and 'Leaves' not in e[0]]
        return P+[Prop(p[:3], p[3:6], p[6:9]) for p in s.parts if p[10] != 'w' and not small(p)]
    P = props(); near = {}
    for p in P:
        for q in p.cells(): near.setdefault(q, []).append(p)
    clash = lambda q: any(p.has([q[i]+d[i] for i in range(3)]) for p in near.get(q, ()) for d in CORE)
    taken, blocks = set(), []
    def spot(x, y, z, what, stack=False):
        ok = lambda q: q not in B and q not in taken and ((q[0], q[1]-1, q[2]) in B or (q[0], q[1]-1, q[2]) in taken) and not clash(q)
        if ok((x, y, z)): r = (x, y, z)
        else:
            r = min(((a, h+1, b) for (a, b), h in s.top.items() if ok((a, h+1, b)) and B.get((a, h, b)) not in (None, 'Leaves') and not s.edge(a, b)), key=lambda q: math.dist(q, (x, y, z))); notes.append(f'{what} {(x, y, z)}->{r}')
        taken.add(r); return r
    ch = s.marks.get('chest')
    if ch: ch = [*spot(*ch[:3], 'chest'), ch[3]]
    for q in s.marks.get('crate', []): blocks.append(['crate', '', *spot(*q, 'crate'), 0])
    if id == 'wreck':
        for x, z in PLATES: blocks.append(['plate', '', *spot(x, s.g(x, z)+1, z, 'plate'), 0])
    for q in s.marks.get('torch', []): blocks.append(['torch', '', *spot(*q, 'torch'), 0])
    tidy = lambda p, z: tuple(round(v) for v in p) in taken and max(z) < 1  # flowers and sprays standing in a taken cell
    s.extra = [e for e in s.extra if not ('Tuft' in e[0] and tidy(e[1:4], (0,)))]
    s.parts = [p for p in s.parts if not (small(p) and tidy(p[:3], p[3:6]))]
    # breakable wood and leaves, today's amounts
    vis = {tuple(q[1:]): q[0] for q in o['blocks']}; hid = {tuple(q[1:]): q[0] for q in o['hidden']}
    nl, nf = BUDGET.get(id, (0, 0)); trunk = [q for q, m in vis.items() if (m.endswith('Log') or m.endswith('Stem')) and q[1] > s.g(q[0], q[2]) and q not in KEEP.get(id, ())]
    trunk = LOGS.get(id) or sorted(trunk, key=lambda q: (q[1]-s.g(q[0], q[2]), q[2], q[0])); leaf = sorted((q for q, m in vis.items() if m in SEE), key=lambda q: (q[1], q[2], q[0]))
    if len(leaf) < nf: leaf += sorted((q for q, m in hid.items() if m in SEE), key=lambda q: (q[1], q[2], q[0]))[:nf-len(leaf)]
    for q in leaf[:nf]:
        if q in hid: vis[q] = hid.pop(q)
    broke = {}
    for q in trunk[:nl]: broke[q] = 'log'
    for q in leaf[:nf]: broke[q] = 'purpleleaf' if vis[q] == 'PurpleLeaves' else 'leaves'
    assert all(q in vis for q in broke), id
    for q in broke:
        for d in N6:
            k = tuple(q[i]+d[i] for i in range(3))
            if k in hid: vis[k] = hid.pop(k)
    # cells
    fixed = {q for q in B if q[1] >= 0 and q not in broke}; low = {q for q in B if q[1] < 0}
    prop = {q for q, L in near.items() if q[1] >= 1 and q not in B and q not in taken and sum(any(p.has([q[i]+d[i] for i in range(3)]) for p in L) for d in WALK) >= .12*len(WALK)}
    if id == 'castle': prop -= {(x, y, -3) for x in (-1, 0, 1) for y in range(1, 5)}
    full = fixed | low | set(broke) | prop | {q for q in taken}; torch = {tuple(b[2:5]) for b in blocks if b[0] == 'torch'}; full -= torch
    stand = {(x, y, z) for (x, y0, z) in full for y in (y0+1,) if (x, y, z) not in full and (x, y+1, z) not in full}
    def flood(start, shut=()):
        seen = set(start) & stand; Q = deque(seen)
        while Q:
            x, y, z = Q.popleft()
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                for h in (0, 1, -1):
                    q = (x+a, y+h, z+b)
                    if q in stand and q not in seen and q not in shut: seen.add(q); Q.append(q)
        return seen
    rim = [(x, h+1, z) for (x, z), h in s.top.items() if s.edge(x, z)]; far = lambda q: math.hypot(X0+q[0]*c+q[2]*n, Z0-q[0]*n+q[2]*c); rim.sort(key=far)
    front = [q for q in rim if far(q) < far(rim[0])+2.5]; gate = {(x, y, -3) for x in (-1, 0, 1) for y in range(1, 5)} if id == 'castle' else set()
    F = flood(front, gate); by = lambda F, x, y, z: any((x+a, y+h, z+b) in F for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) for h in (0, 1, -1)); T = {}
    if id == 'castle':
        T['gate'] = (0, 1, -4) in F; I = flood([(0, 1, -3)]); T['chest from gate'] = by(I, *ch[:3]); T['chest shut off before gate'] = not by(F, *ch[:3]); T['boss room'] = all((x, y, z) not in full for x in (-1, 0, 1) for y in (1, 2, 3) for z in (1, 2, 3))
    elif ch: T['chest'] = by(F, *ch[:3])
    if id == 'trader': T['counter'] = any((x, 1, -2) in F for x in (-1, 0, 1))
    if id == 'vending': T['machine'] = any((x, 1, z) in F for x in (-1, 0, 1) for z in (-1, -2))
    if id == 'skydock': T['drum'] = any((x, 1, z) in F for x in (-1, 0, 1) for z in (-2, -3))
    inner = [(x, z) for x, z in s.top]; ok = sum(any((x, y, z) in stand for y in (h+1, h+2)) or (x, h+1, z) in torch for (x, z), h in s.top.items())/len(inner); T['standable %d%%' % (ok*100)] = ok >= .6
    reach = sum(any((x, y, z) in F for y in (h+1, h+2)) for (x, z), h in s.top.items())/len(inner)
    if id == 'farm':
        L = [((x*c-z*n), (x*n+z*c)) for x in range(-3, 4) for z in range(-1, 4)]; k = sum((x, s.g(x, z)+1, z) in stand for x, z in L); T[f'spawn cells {k}/{len(L)}'] = k > .6*len(L)
    # write
    skin = {}
    for q, m in sorted(vis.items()):
        if q not in broke: skin.setdefault(m, []).extend(W(*q))
    def place(p, z, r, free):  # free = turning the box by quarter turns changes nothing you can see
        M = mul(yaw, rot(*r)); z = [v*4 for v in z]; flat = all(abs(v) < 1e-6 or abs(abs(v)-1) < 1e-6 for q in M for v in q)
        if flat and (free or not any(r)): return [*W(*p), *(R(sum(abs(M[i][k])*z[k] for k in range(3))) for i in range(3))], []
        return [*W(*p), *map(R, z)], quat(M)
    sc, pa = [], []
    for e in s.extra: a, q = place(e[1:4], e[4:7], e[7:10], False); sc.append([e[0], *a, *q])
    for p in s.parts: a, q = place(p[:3], p[3:6], p[6:9], p[10][0] != 'c'); pa.append([*a, p[9], p[10], *q])
    solid = []
    for mode, S in ((1, fixed), (0, low), (2, prop)):
        for m, z in boxes(S): solid.append([*W(*m), *((z[0]*4, z[1]*4, z[2]*4) if c else (z[2]*4, z[1]*4, z[0]*4)), mode])
    lights = sorted(s.lights, key=lambda l: -l[4])[:8]
    rad = [math.hypot(x, z) for x, z in s.top if s.edge(x, z)]; d = dict(id=id, x=X0, z=Z0, r=round(sum(rad)/len(rad)), skin=skin, scaled=sc, parts=pa, solid=solid,
        blocks=[[b[0], b[1], *W(*b[2:5]), (b[5]+turn) % 360] for b in blocks]+[[i, vis[q], *W(*q), 0] for q, i in broke.items()],
        lights=[[*W(*l[:3]), l[3], R(12+9*l[4]), R(.7+.6*l[4])] for l in lights], use={})
    if ch: d['chest'] = [*W(*ch[:3]), (ch[3]+turn) % 360]
    find = lambda f: next(i for i, p in enumerate(s.parts) if f(p))
    if id == 'trader': d['use']['trader'] = find(lambda p: p[9] == '9a6233')
    if id == 'vending': d['use']['vending'] = find(lambda p: p[9] == 'c4212f' and p[4] > 3)
    if id == 'skydock': d['use']['armory'] = find(lambda p: p[9] == '3d5a5c' and p[10] == 'c')
    if id == 'castle': d['gate'] = dict(box=[*W(0, 2.5, -3), 12, 16, 4], parts=[i for i, p in enumerate(s.parts) if abs(p[0]) <= 1.6 and -3.25 < p[2] < -2.9 and p[1] < 5 and p[9] in ('15101f', 'f5c542', 'c9ced6')])
    os.makedirs('assets/islands/install', exist_ok=True); json.dump(d, open(f'assets/islands/install/{id}.json', 'w'), separators=(',', ':'))
    k = {}
    for b in d['blocks']: k[b[0]] = k.get(b[0], 0)+1
    M = [sum(q[6] == m for q in solid) for m in (1, 0, 2)]
    print(f"{id:9} skin {sum(map(len, skin.values()))//3:4} scaled {len(sc):3} parts {len(pa):3} solid {M} blocks {k} lights {len(d['lights'])} r {d['r']} reach {reach:.0%} kb {os.path.getsize(f'assets/islands/install/{id}.json')//1024}", d['use'] or '', len(d.get('gate', {}).get('parts', [])) or '')
    print('          ', ' | '.join(('ok ' if v else 'FAIL ')+k for k, v in T.items()), '| moved:' if notes else '', '; '.join(notes))
if __name__ == '__main__':
    for i in sys.argv[1:] or 'oak farm trader mushroom vending dead ruin castle skydock wreck'.split(): export(i)
