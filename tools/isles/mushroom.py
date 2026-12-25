from common import *
def shroom(s, x, z, h, r, cap='MushCap', lean=0):
    y0 = s.g(x, z); fat = 2 if r >= 3.4 else 1
    for i in range(1, h+1): s.box('Calcite', x+round(lean*(i/h)**2), y0+i, z, fat, 1, fat)
    cx, cz = x+lean+(fat-1)/2, z+(fat-1)/2; t = y0+h+1; H = max(2, round(r*.62))
    for j in range(H+1):
        R = r*math.sqrt(max(0, 1-(j/(H+.45))**2)); L = {(X, Z) for X in range(int(cx)-7, int(cx)+9) for Z in range(int(cz)-7, int(cz)+9) if math.hypot(X-cx, Z-cz) <= R+(.2 if fat == 1 else 0)}
        while True:  # smooth rim: no cell may stick out on its own
            bad = {(X, Z) for X, Z in L if sum(((X+a, Z+b) in L) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 2}
            if not bad: break
            L -= bad
        for X, Z in L:
            rim = any((X+a, Z+b) not in L for a in (-1, 0, 1) for b in (-1, 0, 1))
            if j or rim: s.put(cap, X, t+j-1, Z)
    glow = 'ffd98a' if cap == 'MushCap' else '8fffe6'
    for i in range(int(r*2)):  # glowing gills under the dome
        a = i/int(r*2)*math.tau; n = .5+.4*(i % 2); s.pt(cx+math.cos(a)*(r-1.3)*.7, t-.5+.0-n/2+(1 if r > 1.7 else 0), cz+math.sin(a)*(r-1.3)*.7, .14, n, .14, glow, 'n')
    s.light(cx, t-1.2, cz, glow, 1.4)
def mushroom():
    s = isle('mushroom', 20, 16, 7.6, 47)
    s.land(height=lambda x, z: 2 if x > 2 and z > 2.6 else 1 if (x > 1 and z > 1) or x < -4.4 else 0, depth=10, pal=('WarpedNylium', 'Dirt', 'Stone', 'Tuff', 'Deepslate'), ores=('CopperOre', 'NetherGoldOre', 'CoalOre'))
    shroom(s, 3, 3, 8, 4.4); shroom(s, -4, 4, 6, 3, 'WarpedNylium', -1); shroom(s, -6, -1, 3, 2.3); 
    for x, z, h, k in ((5, -3, 1.7, 1), (6.05, -2.2, 1, .62)):  # a small pair by the bridge
        y = s.g(5, -3)+.5; s.sl('Calcite', x, y+h/2, z, .5*k, h, .5*k); s.sl('MushCap', x, y+h+.3*k, z, 2.1*k, .6*k, 2.1*k); s.sl('MushCap', x, y+h+.8*k, z, 1.4*k, .42*k, 1.4*k)
    shroom(s, -1, 6, 3, 2.2)
    c = [(x, z) for x in range(-3, 2) for z in range(-1, 3) if math.hypot((x+.8)/2.3, (z-.6)/1.9) < 1.05]
    s.pond(c, '39c9c4')
    for x, z in ((-1, 0), (0, 1), (-2, 1)): s.pt(x+.2, -.73, z, .5, .05, .5, '3f9a4a')
    s.pond([(1, z) for z in range(-8, 1) if s.on(1, z)], '39c9c4'); ez = min(z for x, z in s.top if x == 1); s.fall(1, ez, 0, -1, n=9, color='59dcd6')
    z = -4
    for i in range(5): s.sl('SprucePlanks', -1+i, .62+(.16 if 0 < i < 4 else 0), z, .92, .2, 1.4)
    for q in (-.65, .65):
        for i in (-1, 1, 3): s.sl('DarkOakLog', i, 1, z+q, .14, .9, .14)
        s.sl('SprucePlanks', 1, 1.4, z+q, 4.2, .1, .1)
    s.chest(-1, -6, 0) if s.on(-1, -6) else s.chest(-1, -5, 0); s.torch(3, -2); s.torch(-3, -2)
    for _ in range(26):
        x, z = s.rng.choice(sorted(s.top)); y = s.top[(x, z)]
        if s.b.get((x, y, z)) != 'WarpedNylium' or (x, y+1, z) in s.b or (abs(x+1) < 2 and z < -4) or (z == -4 and -2 < x < 4): continue
        y += .5; X, Z = x+s.rng.uniform(-.3, .3), z+s.rng.uniform(-.3, .3); q = s.rng.uniform(.7, 1.5); col, k = s.rng.choice([('d3322c', 's'), ('6bffe0', 'n'), ('ff9b4a', 's')])
        s.pt(X, y+.14*q, Z, .09*q, .28*q, .09*q, 'efe6d0'); s.pt(X, y+.32*q, Z, .32*q, .12*q, .32*q, col, k); s.pt(X, y+.41*q, Z, .2*q, .08*q, .2*q, col, k)
    for (x, z), h in sorted(s.top.items()):  # teal strands with glowing tips instead of green vines
        for dx, dz in s.edge(x, z):
            if s.rng.random() < .3 and (x, z) != (1, ez):
                n = s.rng.uniform(1.2, 3.6); o = s.rng.uniform(-.3, .3); X, Z = x+dx*.55+(0 if dx else o), z+dz*.55+(0 if dz else o)
                s.pt(X, h+.35-n/2, Z, .1, n, .1, '1d8a80'); s.pt(X, h+.3-n, Z, .17, .2, .17, '6bffe0', 'n')
    for x, y, z, r in ((10, -3, -3, 1.6), (-10, -1, 0, 1.4)): s.chunk(x, y, z, r, ('WarpedNylium', 'Dirt', 'Stone', 'Tuff', 'Deepslate'))
    return s
if __name__ == '__main__': save(mushroom())
