from common import *
def cellpath(P):  # one step along one axis at a time, so every piece touches the next by a full face
    out = [tuple(P[0])]
    for a, b in zip(P, P[1:]):
        p, n = list(a), [abs(b[i]-a[i]) for i in range(3)]; done = [0, 0, 0]
        while p != list(b):
            i = min((i for i in range(3) if done[i] < n[i]), key=lambda i: (done[i]+.5)/n[i]); p[i] += 1 if b[i] > a[i] else -1; done[i] += 1; out.append(tuple(p))
    return out
def limb(s, L, *P):
    for c in cellpath(P): s.put(L, *c)
def twig(s, L, w, *P):  # thinner wood, joined end to end, narrowing to a claw
    C = cellpath(P)
    for i, (a, b) in enumerate(zip(C, C[1:])):
        t = w*(1-.55*i/len(C)); s.sl(L, *[(p+q)/2 for p, q in zip(a, b)], *[1+t if p != q else t for p, q in zip(a, b)])
def dead():
    s = isle('dead', 10, -18, 6.8, 68)
    pal = ('Podzol', 'CoarseDirt', 'Tuff', 'Deepslate', 'CobbledDeepslate')
    s.land(height=lambda x, z: 1 if math.hypot(x+2, z-3) < 3 or (x > 4 and z > 1) else 0, depth=11, pal=pal, ores=('DeepslateIronOre', 'CoalOre'))
    L = 'DarkOakLog'
    s.box(L, -3, 1, 3, 2, 8, 2)
    for P in (((-3, 2, 3), (-5, 1, 2), (-6, 0, 1)), ((-2, 2, 3), (0, 1, 2), (0, 0, 1)), ((-2, 2, 4), (0, 1, 5), (1, 1, 6)), ((-3, 2, 4), (-4, 1, 6)), ((-3, 3, 3), (-4, 1, 2)), ((-2, 3, 4), (-1, 1, 4))): limb(s, L, *P)
    limb(s, L, (-2, 8, 3), (0, 9, 3), (1, 11, 1), (4, 11, 1), (5, 13, 0)); limb(s, L, (-3, 7, 4), (-5, 8, 4), (-6, 10, 5), (-8, 10, 4), (-8, 12, 3))
    limb(s, L, (-3, 9, 3), (-3, 11, 2), (-5, 12, 1), (-4, 14, 0)); limb(s, L, (-2, 9, 4), (-1, 11, 5), (-1, 12, 7), (1, 13, 7))
    T = lambda *P: twig(s, L, .5, *P)
    T((5, 13, 0), (7, 13, 0), (7, 11, -1)); T((5, 13, 0), (5, 15, 0), (6, 16, 1)); T((3, 11, 1), (3, 13, 2), (2, 14, 2)); T((4, 11, 1), (4, 10, -1), (5, 9, -2))
    T((-8, 12, 3), (-8, 14, 3), (-7, 15, 2)); T((-8, 11, 3), (-10, 12, 3), (-10, 11, 2)); T((-6, 10, 5), (-6, 12, 6), (-7, 13, 7))
    T((-4, 14, 0), (-4, 16, 0), (-3, 17, -1)); T((-4, 14, 0), (-6, 15, -1), (-6, 14, -2)); T((-4, 13, 1), (-2, 14, 0), (-2, 16, 0))
    T((1, 13, 7), (3, 14, 7), (3, 16, 6)); T((1, 13, 7), (1, 15, 8)); T((-1, 11, 5), (1, 11, 6))
    s.hang(7, 11.25, -1, 2, '8dff6a', 1.5); s.hang(-8, 10, 4, 2.4, '8dff6a', 1.5); s.hang(3, 11, 1, 1.8, '8dff6a', 1.5); s.hang(-6, 14.25, -2, 1.6, '8dff6a', 1.2)
    for x in (-3, -2):  # a face in the trunk
        q = 1 if x == -2 else -1; s.pt(x, 5.3, 2.47, .5, .42, .1, '120c06'); s.pt(x, 5.3, 2.44, .28, .24, .1, 'c6ff4a', 'n'); s.pt(x, 5.68, 2.45, .62, .14, .12, '120c06', 's', (0, 0, q*22))
    for i in range(5): s.pt(-3.1+i*.3, 4.05+(.12 if i in (0, 4) else 0)-(i % 2)*.1, 2.46, .3, .42, .1, '120c06')
    s.light(-2.5, 4.5, 1.4, 'b6ff5a', 1.4)
    # swamp
    pool = [(x, z) for x in range(1, 8) for z in range(-6, 2) if s.on(x, z) and math.hypot((x-3.7)/3.3, (z+2)/2.7) < 1]
    s.pond(pool, '5d8a2e', bed='CoarseDirt')
    E = [(x, z) for x, z in pool if (x+1, z) not in s.top]
    for x, z in E[:2]: s.fall(x, z, 1, 0, n=7+z % 2, color='6f9a35')
    for x, z in ((2, -2), (3, -1), (4, -3), (5, -1)):
        if (x, z) in pool: s.pt(x+.2, .275, z, .55, .05, .55, '3f6a2a'); s.pt(x-.2, .275, z+.3, .3, .05, .3, '4c7a30')
    for x, z in ((3, -3), (4, -2), (2, -1)): s.pt(x-.25, .3, z-.2, .2, .12, .2, 'b6ff5a', 'n')
    for x, z in ((1, -3), (2, -4), (2, 0), (5, -4)):  # reeds
        if s.on(x, z):
            for a, b in ((-.2, .1), (.1, -.2), (.25, .2)): n = s.rng.uniform(1.1, 1.7); y = s.g(x, z)+.5; s.pt(x+a, y+n/2, z+b, .07, n, .07, '6d7a35'); s.pt(x+a, y+n-.12, z+b, .15, .34, .15, '5a3a1e')
    # skeleton: spine on top, curved ribs hanging from it, skull facing the path
    cz, r = -3.6, 1.15; cy = .5+.62*r
    s.sl('Calcite', -3.5, cy+r, cz, 4.3, .3, .3)
    for i in range(5):
        k = r*(.86, 1, 1.05, 1, .86)[i]; x = -5.1+i*.78; s.sl('Calcite', x, cy+r+.2, cz, .2, .3, .16)
        for q in (-1, 1):
            for j in range(4): a = 16+j*32; A = math.radians(a); s.sl('Calcite', x, cy+(r-k)+k*math.cos(A), cz+q*k*math.sin(A), .2, .2, k*.64, (q*a, 0, 0))
    s.sl('Calcite', -.95, cy+r-.15, cz, 1.05, .9, 1); s.sl('Calcite', -.75, cy+r-.75, cz, .8, .24, .74)
    for q in (-.26, .26): s.pt(-.41, cy+r-.1, cz+q, .06, .28, .28, '17120c')
    for q in (-.27, -.09, .09, .27): s.pt(-.34, cy+r-.63, cz+q, .08, .16, .1, 'f4f1e4')
    for x, z, h in ((5, 3, 4), (6, -2, 4), (2, 5, 3)):  # broken stumps, one standing in the water
        if s.on(x, z):
            y = s.g(x, z); [s.put('SpruceLog', x, y+i, z) for i in range(1, h+1)]
            twig(s, 'SpruceLog', .34, (x, y+h-1, z), (x+1, y+h-1, z), (x+1, y+h+1, z)); twig(s, 'SpruceLog', .3, (x, y+h, z), (x, y+h+1, z), (x-1, y+h+1, z), (x-1, y+h+2, z))
    for x, z in ((4, 4), (-6, -1)):
        if s.on(x, z): s.put('Tuff', x, s.g(x, z)+1, z)
    s.chest(-1, 0); s.torch(1, -5); s.torch(-3, -1)
    for _ in range(16):
        x, z = s.rng.choice(sorted(s.top)); y = s.top[(x, z)]
        if (x, y+1, z) in s.b or s.b.get((x, y, z)) != 'Podzol' or (z < -2 and x < 0): continue
        X, Z = x+s.rng.uniform(-.3, .3), z+s.rng.uniform(-.3, .3); s.pt(X, y+.62, Z, .08, .24, .08, 'cbbfa6'); s.pt(X, y+.78, Z, .28, .1, .28, s.rng.choice(['8a5a3a', 'b8894a']))
    for (x, z), h in sorted(s.top.items()):  # hanging roots
        for dx, dz in s.edge(x, z):
            if s.rng.random() < .3 and h >= 0: n = s.rng.uniform(1.5, 4.5); s.sl('SpruceLog', x+dx*.56, h+.3-n/2, z+dz*.56, .16, n, .16)
    s.path([(0, -7), (0, -1)], 'CoarseDirt', .4); s.chunk(9, -2, 4, 1.4, pal); s.chunk(-9, -4, -3, 1.6, pal); return s
if __name__ == '__main__': save(dead())
