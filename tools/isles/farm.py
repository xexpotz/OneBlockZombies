from common import *
def farm():
    s = isle('farm', -13, -10, 6.8, 23)
    s.land(height=lambda x, z: 1 if x < -1 and z > 1 else 0, depth=9, ores=ORE)
    # windmill
    mx, mz = -3, 4; g = 1
    for y in range(1, 10):
        w = 2 if y < 6 else 1
        for i in range(-w, w+1):
            for k in range(-w, w+1):
                if abs(i) == w and abs(k) == w and w == 2: continue
                if max(abs(i), abs(k)) < w: continue
                s.put('Cobblestone' if y <= 2 else 'DarkOakPlanks' if y == 5 else 'BirchPlanks', mx+i, g+y, mz+k)
    s.box('DarkOakPlanks', mx-1, g+10, mz-1, 3, 1, 3); s.put('DarkOakPlanks', mx, g+11, mz)
    for i, k in ((-1.6, 0), (1.6, 0), (0, -1.6), (0, 1.6)): s.sl('DarkOakPlanks', mx+i, g+9.8, mz+k, .3 if i else 3.4, .4, .3 if k else 3.4)
    s.b.pop((mx, g+1, mz-2), None); s.b.pop((mx, g+2, mz-2), None); s.sl('SprucePlanks', mx, g+1.5, mz-1.9, .9, 2, .12); s.pt(mx+.28, g+1.4, mz-2, .1, .1, .1, 'ffc145')
    for y in (4,): s.b.pop((mx, g+y, mz-2), None); s.pt(mx, g+y, mz-1.8, .9, .9, .1, 'ffd98a', 'n')
    hy = g+8; hz = mz-1.95; s.sl('DarkOakLog', mx, hy, hz, .5, .5, .9)
    for i in range(4):
        a = 20+i*90; c, d = math.cos(math.radians(a+90)), math.sin(math.radians(a+90))
        s.sl('DarkOakPlanks', mx+c*2.2, hy+d*2.2, hz-.3, .16, 4.4, .14, (0, 0, a))
        pc, pd = math.cos(math.radians(a)), math.sin(math.radians(a))
        s.pt(mx+c*2.7+pc*.42, hy+d*2.7+pd*.42, hz-.27, .72, 3.2, .05, 'f3ead4', 's', (0, 0, a))
        for q in (1.3, 2.2, 3.1, 4.1): s.sl('DarkOakPlanks', mx+c*q+pc*.4, hy+d*q+pd*.4, hz-.33, .8, .08, .08, (0, 0, a))
    # wheat, with a water channel down the middle
    for x in range(0, 6):
        for z in range(-4, 1):
            if (x, z) not in s.top: continue
            if z == -2: continue
            s.put('CoarseDirt', x, 0, z)
            for i in range(2):
                for k in range(2):
                    q = s.rng.uniform(.5, .75); X, Z = x-.25+i*.5+s.rng.uniform(-.07, .07), z-.25+k*.5+s.rng.uniform(-.07, .07)
                    s.pt(X, .5+q/2, Z, .11, q, .11, s.rng.choice(['d6a93f', 'e0b64a', 'c99a34'])); s.pt(X, .5+q, Z, .2, .24, .2, s.rng.choice(['f2cf6b', 'e8bf52']))
    s.pond([(x, -2) for x in range(0, 9)])
    ex = max(x for x, z in s.top if z == -2); s.fall(ex, -2, 1, 0, n=8)
    # barn
    s.box('AcaciaPlanks', 1, 1, 2, 4, 3, 4); 
    for j in range(5):  # solid stepped roof
        w = 5-j
        for x in range(5):
            for q in ((1,) if w == 1 else (-1, 1)): s.sl('DarkOakPlanks', .5+x, 3.75+j*.5, 3.5+q*(w/2-.5)*(w > 1), 1, .5, 1)
        if w > 1:
            for x in (1.02, 3.98): s.sl('AcaciaPlanks', x, 3.75+j*.5, 3.5, 1, .5, max(.3, w-1.9))
    for x, w in ((1.95, 1.05), (3.05, 1.05)): s.sl('SprucePlanks', x, 1.7, 1.46, w, 2.3, .1); s.sl('BirchPlanks', x, 1.7, 1.38, 1.3, .14, .08, (0, 0, 55 if x < 2.5 else -55))
    s.pt(2.5, 3.5, 1.46, .7, .6, .1, 'ffd98a', 'n'); s.pt(2.5, 3.5, 1.42, .08, .6, .08, 'f3ead4')
    for x in (.5, 4.5): s.sl('BirchPlanks', x, 2.2, 1.5, .16, 3.5, .16)
    for x, z, y in ((5, 2, 1), (5, 3, 1), (5, 2, 2)):
        if s.on(x, z): s.pt(x, y, z, .95, .95, .95, 'd9b04a'); s.pt(x, y, z, .97, .1, .97, '9c3b2e'); s.pt(x, y, z, .1, .97, .97, '9c3b2e')
    # scarecrow
    s.sl('SpruceLog', 1.5, 1.5, -3.5, .14, 2.4, .14); s.sl('SpruceLog', 1.5, 2, -3.5, .12, 1.5, .12, (0, 0, 90))
    for a in ((1.8, 2, .9, 6, 5.4, -14, '4f7f7c'), (1.2, .7, .8, 4.4, 6, -14, '4f7f7c'), (1.2, .7, .8, 7.6, 6, -14, '4f7f7c'), (1.3, 1.3, 1.3, 6, 7.1, -14, 'd9b56a'), (.25, .25, .1, 5.7, 7.3, -14.7, '2a1c10'), (.25, .25, .1, 6.3, 7.3, -14.7, '2a1c10'), (2.4, .25, 2.4, 6, 7.8, -14, '8a6a3a'), (1.2, .8, 1.2, 6, 8.2, -14, '8a6a3a')): s.deco(*a)
    s.fence([(-1, z) for z in range(-5, 1) if s.on(-1, z)]); s.fence([(x, -5) for x in range(-1, 6) if s.on(x, -5)])
    s.tree(0, 6, 5, r=2.9) if s.on(0, 6) else s.tree(0, 5, 5, r=2.9); s.path([(-3, -5), (-3, 0), (-3, 2)]); s.path([(-3, 0), (2, 1)])
    s.chest(-5, -3, 0); s.torch(-2, -3); s.torch(0, 1); s.lantern(-1, s.g(-1, 1), 1, 1.6)
    for x, z in ((-6, 2), (-6, -1)):
        if s.on(x, z): s.bush(x, z)
    s.vines(.42); s.grass(.2, size=.3); s.flowers(22, ['ffd54a', 'ffffff', 'f25f5c']); s.chunk(-9, -3, 4, 1.4); s.chunk(9, -4, -5, 1.3); return s
if __name__ == '__main__': save(farm())
