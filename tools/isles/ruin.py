from common import *
def ivy(s, x, z, dx, dz, top, n, w=.8):  # climbs a wall face, narrower at the bottom
    for i in range(n): k = max(.3, w*(1-.6*i/n)+s.rng.uniform(-.1, .1)); s.sl('Leaves', x+dx*.55, top-i, z+dz*.55, .12 if dx else k, 1, .12 if dz else k)
def ruin():
    s = isle('ruin', -17, 25, 7.6, 71); pal = ('GrassBlock', 'CoarseDirt', 'CobbledDeepslate', 'Deepslate', 'CobbledDeepslate')
    s.land(height=lambda x, z: 0, depth=10, pal=pal, ores=('DeepslateIronOre', 'DeepslateGoldOre'))
    W = lambda x, y, z: 'Andesite' if h3(x, y, z, 6) > .82 else 'Cobblestone'
    Q = 'PolishedAndesite'
    def wall(x, y, z, n=None):
        s.put(n or W(x, y, z), x, y, z)
        if y == 1 and not s.on(x, z): s.put('Cobblestone', x, 0, z); s.put('CobbledDeepslate', x, -1, z)
    for x in range(-3, 4):
        for z in range(0, 7):
            if s.on(x, z): s.put(Q if h3(x, 0, z, 8) > .15 else 'CoarseDirt', x, 0, z)
    for x in range(-3, 4):  # front gable: arched door, small rose window, right shoulder fallen in
        for y in range(1, {1: 9, 2: 7, 3: 5}.get(x, 10-abs(x))):
            if (abs(x) <= 1 and y <= 3) or (x == 0 and y == 4) or (x, y) in ((0, 6), (0, 7)): continue
            wall(x, y, 0, Q if abs(x) == 3 or (abs(x) == 2 and y <= 3) or (abs(x) == 1 and y == 4) or (x == 0 and y == 5) else None)
        for y in range(1, 10-abs(x)):  # back gable with the big window
            if math.hypot(x, y-5) < 1.3: continue
            wall(x, y, 6, Q if abs(x) == 3 else None)
    s.pt(0, 6.5, 0, .96, 1.96, .12, '6bd0ff', 'g')
    for a, b, c in ((0, 5, '6bd0ff'), (1, 5, 'ff6f8a'), (-1, 5, 'ffd257'), (0, 6, '8dff8a'), (0, 4, 'b98cff')): s.pt(a, b, 6, .96, .96, .12, c, 'g')
    R = {1: 5, 2: 5, 3: 5, 4: 4, 5: 5}  # right wall is lower where it broke
    for z in range(1, 6):
        for x in (-3, 3):
            for y in range(1, (6 if x < 0 else R[z]+1)):
                if z in (2, 4) and 2 <= y <= 4: continue
                wall(x, y, z, Q if y == 5 else None)
            if z == 2 or x < 0: s.pt(x, 3, z, .1, 2.96, .96, 'ffd257' if z == 2 else 'ff6f8a', 'g'); s.pt(x, 3, z, .14, 2.96, .08, '2a2622'); s.pt(x, 3.4, z, .14, .08, .96, '2a2622')
    for z in (1.5, 3.5, 5):  # what is left of the roof
        s.sl('DarkOakLog', -1.6, 7, z, 4.7, .34, .34, (0, 0, 45))
        if z > 2: s.sl('DarkOakLog', 1.6, 7, z, 4.7, .34, .34, (0, 0, -45))
    s.sl('DarkOakLog', 0, 8.55, 3.2, .36, .36, 5.6)
    for x in (-3.3, -2.4, -1.5): s.sl('DarkOakPlanks', x, 9-abs(x), 4.2, 1.1, .5, 2.6)
    # bell tower with its steeple
    for y in range(1, 11):
        for x in range(-6, -3):
            for z in range(-1, 2):
                if (x, z) == (-5, 0) or (y in (8, 9) and not (abs(x+5) == 1 and abs(z) == 1)): continue
                wall(x, y, z, Q if abs(x+5) == 1 and abs(z) == 1 or y in (7, 10) else None)
    s.pt(-5, 4.5, -1.5, .5, 1.5, .1, '1a1d22'); s.pt(-3.5, 6, -1, .1, .01, .01, '1a1d22')
    s.sl(Q, -5, 10.65, 0, 3.6, .3, 3.6)
    for j, w in enumerate((3.2, 2.7, 2.2, 1.7, 1.2, .7)): s.sl('DarkOakPlanks', -5, 11.25+j*.88, 0, w, .9, w)
    s.sl('Calcite', -5, 16.6, 0, .16, 1.5, .16); s.sl('Calcite', -5, 16.8, 0, .8, .16, .16)
    s.pt(-5, 9.2, 0, .1, .8, .1, '2a2622'); s.pt(-5, 8.6, 0, .75, .75, .75, 'c99a34'); s.pt(-5, 8.2, 0, 1, .16, 1, 'e0b64a')
    # inside
    s.box('PolishedDeepslate', -1, 0, 4, 3, 1, 1); s.chest(0, 4)
    for z in (1.6, 2.7):
        for x in (-1.7, 1.7): s.sl('SprucePlanks', x, .85, z, 1.3, .14, .5); s.sl('SprucePlanks', x, 1.15, z-.25, 1.3, .5, .1); s.sl('SprucePlanks', x, .65, z, 1.1, .3, .3)
    # graves in two rows either side of the path
    i = 0
    for z in (-3, -5):
        for x in (-5, -3, 3, 5):
            if not (s.on(x, z) and s.on(x, z-1)) or (x == 3 and z == -3 and False): continue
            t = s.rng.uniform(-5, 5); s.sl('PolishedDeepslate' if i % 2 else Q, x, 1, z+.35, .7, 1.1, .2, (t, 0, t*.5)); s.sl(Q, x, .58, z+.33, .9, .18, .4)
            s.sl('CoarseDirt', x, .55, z-.35, .8, .18, 1); s.pt(x, 1.12, z+.22, .1, .42, .06, '2f3236', 's', (t, 0, 0)); s.pt(x, 1.2, z+.22, .3, .1, .06, '2f3236', 's', (t, 0, 0))
            if i % 3 == 0: s.pt(x+.3, .75, z, .12, .22, .12, 'fff0c0'); s.pt(x+.3, .92, z, .08, .12, .08, 'ffb347', 'n'); s.light(x+.3, 1.2, z, 'ffb347', .5)
            i += 1
    # iron fence: one panel per open cell side, so it turns every corner with the edge
    for (x, z), h in sorted(s.top.items()):
        if z > -2 or abs(x) <= 1 or (abs(x) == 2 and z == min(b for a, b in s.top if a == x)): continue
        for dx, dz in s.edge(x, z):
            X, Z = x+dx*.42, z+dz*.42
            for q in (-.42, 0, .42): n = 1.35 if q else 1.1; s.pt(X+(0 if dx else q), .5+n/2, Z+(0 if dz else q), .08, n, .08, '1d2024')
            for y in (.8, 1.45): s.pt(X, y, Z, .06 if dx else 1, .07, .06 if dz else 1, '1d2024')
    for x in (-2, 2):
        z = min(b for a, b in s.top if a == x)
        s.sl('Cobblestone', x, 1.6, z, .8, 2.2, .8); s.sl(Q, x, 2.78, z, 1, .2, 1); s.lantern(x, 2.55, z, 0)
    s.path([(0, -8), (0, -1)]); s.torch(-2, -1); s.torch(2, -1)
    if s.on(-5, 4): s.tree(-5, 4, 4, r=1.9)
    s.bush(5, 1) if s.on(5, 1) else 0
    ivy(s, -4, 0, 1, 0, 9, 3, .6); ivy(s, -6, -1, 0, -1, 7, 6); ivy(s, -4, -1, 0, -1, 10, 4, .6); ivy(s, 3, 3, 1, 0, 5, 4); ivy(s, 3, 5, 1, 0, 5, 5, .9); ivy(s, -3, 0, 0, -1, 6, 4, .7); ivy(s, 3, 0, 0, -1, 4, 3, .7)
    s.vines(.36); s.grass(.16, size=.3); s.flowers(8, ['ffffff', 'b98cff']); s.chunk(9, -3, 3, 1.4, pal); s.chunk(-10, -2, -3, 1.6, pal); return s
if __name__ == '__main__': save(ruin())
