from common import *
def stall(s):  # the working trader stall, unchanged
    for x, z in ((-5, -4), (5, -4), (-5, 4), (5, 4)): s.deco(1, 10, 1, x, 5, z, 'b98a55')
    for i in range(7):
        c = 'd3323a' if i % 2 == 0 else 'f4efe6'
        s.deco(1.9, .6, 11, -5.7+i*1.9, 10.4, 0, c); s.deco(1.9, 1.3, .4, -5.7+i*1.9, 9.8, -5.4, c); s.deco(1.9, .6, 6, -5.7+i*1.9, 11, 0, c)
    s.deco(10, 3, 2, 0, 1.5, -3.4, '9a6233'); s.deco(10.6, .4, 2.6, 0, 3.2, -3.4, 'c0894c'); s.deco(1.4, .9, 1.1, -3, 3.8, -3.4, 'd08a3c'); s.deco(.9, 1.4, .6, 3, 4.1, -3.4, '7dffab', 'n')
    for a in ((2, 2.4, 1.2, 0, 3.6, 0, '4d5b3a'), (1.8, 2.4, 1, 0, 1.2, 0, '2f3138'), (1.7, 1.6, 1.7, 0, 5.6, 0, 'd9a77c'), (1.75, .6, .3, 0, 5.2, -.8, '2f3138'), (2.4, .4, 2.4, 0, 6.5, 0, '6a4322'), (1.6, .8, 1.6, 0, 7, 0, '6a4322'), (.8, 2.2, .8, -1.4, 3.6, -.3, '4d5b3a'), (.8, 2.2, .8, 1.4, 3.6, -.3, '4d5b3a')): s.deco(*a)
def trader():  # a little sky market
    s = isle('trader', -16, 4, 5.4, 34)
    s.land(height=lambda x, z: 1 if z > 2.6 else 0, depth=8, ores=ORE)
    for (x, z), h in list(s.top.items()):
        if h == 0 and max(abs(x), abs(z)) <= 2: s.put('PolishedAndesite' if (x+z) % 2 else 'Cobblestone', x, 0, z)
    stall(s)
    # covered wagon parked behind
    y = 1; cx = 2.2; s.sl('SprucePlanks', cx, y+1.1, 4, 3.4, .25, 1.7)
    for k in (3.2, 4.8): s.sl('OakPlanks', cx, y+1.45, k, 3.4, .5, .1)
    for i, (dz, dy, a) in enumerate(((-.82, 2.05, 0), (-.55, 2.75, 45), (0, 3.02, 90), (.55, 2.75, 135), (.82, 2.05, 180))): s.pt(cx, y+dy, 4+dz, 3.2, .95, .1, 'f0e6cc' if i % 2 == 0 else 'e2d5b4', 's', (a if a not in (45, 135) else (45 if a == 45 else -45), 0, 0))
    for x in (cx-1.2, cx+1.2):
        for z in (3, 5):
            for a in (0, 45, 90, 135): s.sl('DarkOakPlanks', x, y+.95, z, .12, 1, .1, (0, 0, a))
            for a in range(8): s.sl('DarkOakPlanks', x+math.cos(a*math.pi/4)*.46, y+.95+math.sin(a*math.pi/4)*.46, z, .42, .12, .16, (0, 0, a*45+90))
    crate(s, 2, 1, 1); crate(s, 3, 1, 1); crate(s, 3, 1, 0); crate(s, 3, 1.95, 1); s.sl('OakPlanks', -3, .95, 0, .8, .9, .8); s.sl('OakPlanks', -3, .95, 1, .8, .9, .8)
    for y in (.75, 1.15):
        for z in (0, 1): s.pt(-3, y, z, .84, .07, .84, '3a3d41')
    for i in range(7): s.pt(-3+s.rng.uniform(-.25, .25), 1.44, s.rng.uniform(-.25, .25), .2, .2, .2, s.rng.choice(['d3323a', 'e25b3a', '7cc043']))
    P = ((-3, -3), (3, -3), (4, 2), (-4, 2)); 
    for x, z in P: s.lantern(x, s.g(x, z), z, 4-s.g(x, z))
    for (ax, az), (bx, bz) in zip(P, P[1:]+P[:1]):  # bunting on a cord between the posts, above the stall roof
        q = [(ax+(bx-ax)*i/8, 4.5-1.6*(i/8)*(1-i/8), az+(bz-az)*i/8) for i in range(9)]; yaw = math.degrees(math.atan2(-(bz-az), bx-ax))
        for i, (a, b) in enumerate(zip(q, q[1:])):
            h = math.hypot(b[0]-a[0], b[2]-a[2]); m = [(a[k]+b[k])/2 for k in range(3)]
            s.pt(*m, math.hypot(h, b[1]-a[1])+.02, .05, .05, '3a2616', 's', (0, yaw, math.degrees(math.atan2(b[1]-a[1], h))))
            s.pt(m[0], m[1]-.19, m[2], .3, .34, .04, ['d3323a', 'ffc83d', '2f8f8a', 'f4efe6'][i % 4], 's', (0, yaw, 0))
    s.tree(-3, 4, 5, 'BirchLog'); s.tree(*((0, 5) if s.on(0, 5) else (-1, 4)), 5, 'BirchLog', r=1.9)
    s.path([(0, -6), (0, -2)]); s.bush(-4, -1); s.bush(4, -1)
    s.vines(.42); s.grass(.2, size=.3); s.flowers(18, ['ffd54a', 'ffffff', 'ff8fb5']); s.chunk(-7, -3, -4, 1.4); return s
if __name__ == '__main__': save(trader())
