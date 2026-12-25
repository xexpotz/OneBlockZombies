from common import *
def drum(s):  # the working gun drum, unchanged
    s.deco(9, .6, 5, 0, .3, -4, '5d6b70')
    for x in (-4, 4): s.deco(.9, 9, 1.4, x, 4.8, -4, '8a4f2c')
    s.deco(9.4, .9, 1.8, 0, 9.6, -4, '8a4f2c')
    cyl = lambda d, l, x, y, c, k='s': s.deco(l, d, d, x, 5+y, -4, c, 'c'+('n' if k == 'n' else ''), (0, 90, 0))
    cyl(7, 2, 0, 0, '3d5a5c')
    # as in the game, chambers and hub sit in the wheel
    for i in range(8): a = i/8*math.tau; s.deco(2.2, 1.7, 1.7, math.cos(a)*2.4, 5+math.sin(a)*2.4, -4, '14161a', 'c', (0, 90, 0))
    cyl(1.6, 2.5, 0, 0, 'ffc145', 'n'); s.deco(.8, 1.4, .8, 0, 9.4, -5.2, 'ffc145', 'n'); s.light(0, 2, -2, 'ffc97a', 1)
def skydock():
    s = isle('skydock', -6, -30, 6.8, 96)
    s.land(height=lambda x, z: 1 if z > 2 and x < 1 else 0, depth=9, pal=('GrassBlock', 'Dirt', 'Andesite', 'Stone', 'CobbledDeepslate'), ores=ORE)
    for x in range(-2, 9):
        for z in range(-3, 2):
            if s.on(x, z): s.put('SprucePlanks' if (z % 2) else 'DarkOakPlanks', x, 0, z)
    drum(s)
    ex = max(x for x, z in s.top if z == 0)
    for i in range(ex+1, 14):
        for z in (-1, 0, 1): s.put('SprucePlanks' if (i+z) % 3 else 'OakPlanks', i, 0, z)
    for i in range(ex, 14, 2):
        for z in (-1.45, 1.45): s.sl('DarkOakLog', i, .6, z, .3, 2.4, .3)
        s.sl('DarkOakLog', i, -1.3, -1.1, .22, 2.6, .22, (-32, 0, 0)); s.sl('DarkOakLog', i, -1.3, 1.1, .22, 2.6, .22, (32, 0, 0))
    for z in (-1.45, 1.45): s.sl('OakPlanks', (ex+13)/2, 1.45, z, 13-ex, .12, .1)
    for i in (13,):
        for z in (-1.45, 1.45): s.lantern(i, 1.3, z, 0)
    # lighthouse
    lx, lz = -4, 4; b = 1
    for y in range(1, 13):
        w = 1.9 if y < 5 else 1.5
        for i in (-1, 0, 1):
            for k in (-1, 0, 1):
                if i == 0 and k == 0: continue
                s.put('Calcite' if (y-1)//2 % 2 == 0 else 'AcaciaPlanks', lx+i, b+y, lz+k)
    s.b.pop((lx, b+1, lz-1), None); s.b.pop((lx, b+2, lz-1), None); s.sl('DarkOakPlanks', lx, b+1.5, lz-1.3, .9, 2, .14)
    s.sl('PolishedDeepslate', lx, b+12.7, lz, 4.4, .4, 4.4)
    for i in (-2, 0, 2):
        for k in (-2, 0, 2):
            if i or k: s.pt(lx+i, b+13.3, lz+k, .1, 1, .1, '2a2622')
    for q in (-2, 2): s.pt(lx+q, b+13.8, lz, .08, .08, 4.1, '2a2622'); s.pt(lx, b+13.8, lz+q, 4.1, .08, .08, '2a2622')
    s.pt(lx, b+14.1, lz, 1.3, 2.2, 1.3, 'ffd257', 'n'); s.light(lx, b+14, lz-2, 'ffc97a', 3)
    for i in (-.9, .9):
        for k in (-.9, .9): s.sl('PolishedDeepslate', lx+i, b+14.1, lz+k, .18, 2.4, .18)
    for j, w in enumerate((2.8, 2, 1.2, .5)): s.sl('AcaciaPlanks', lx, b+15.5+j*.55, lz, w, .56, w)
    # small balloon tied to the pier
    cx, cy, cz = 11, 8.6, 5
    H = [i-3.5 for i in range(8)]; full = {(i, y, k) for i in H for y in H for k in H if math.sqrt(i*i+(y*.96)**2+k*k) < 4.05}
    for i, y, k in sorted(full):
        if all(q in full for q in ((i+1, y, k), (i-1, y, k), (i, y+1, k), (i, y-1, k), (i, y, k+1), (i, y, k-1))): continue
        s.pt(cx+i, cy+y, cz+k, 1, 1, 1, 'c4212f' if int((math.atan2(k, i)/math.tau+1)*8) % 2 else 'f0e6cc')
    s.sl('SprucePlanks', cx, cy-4.15, cz, 2, .3, 2)
    s.sl('OakPlanks', cx, 1.6, cz, 1.9, .16, 1.9)
    for i, k in ((-.9, 0), (.9, 0), (0, -.9), (0, .9)): s.sl('SprucePlanks', cx+i, 2.05, cz+k, .14 if i else 1.9, .8, .14 if k else 1.9)
    for i in (-.85, .85):
        for k in (-.85, .85): s.pt(cx+i, 3.4, cz+k, .06, 2.4, .06, '6a4322')
    s.pt(cx, 3.7, cz, .4, .5, .4, 'ff9a3c', 'n'); s.pt(cx, 1.72, 2.76, .09, .09, 2.75, 'c9a56a', 's', (-9, 0, 0))
    for p in ((3, 1, 3), (4, 1, 3), (3, 1.95, 3), (4, 1, 2)): crate(s, *p)
    s.tree(-5, -3, 4); s.tree(1, 5, 3, r=2); s.torch(3, -2); s.torch(-3, 0); s.path([(-1, -7), (-1, -3)]); s.path([(-4, 1), (-2, 0)])
    s.vines(.42); s.grass(.18, size=.28); s.flowers(16, ['ffd54a', 'ffffff', '7fd0ff']); s.chunk(-9, -3, -2, 1.5); return s
if __name__ == '__main__': save(skydock())
