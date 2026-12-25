from common import *
def castle():
    s = isle('castle', 3, 35, 10, 83); pal = ('CrimsonNylium', 'Deepslate', 'Bedrock', 'Deepslate', 'Bedrock')
    s.land(depth=15, pal=pal, ores=('DeepslateGoldOre', 'NetherGoldOre'), lobes=.14)
    W = lambda x, y, z: 'CryptBricks' if h3(x, y, z, 5) > .1 else 'CobbledDeepslate'
    T = 'PolishedDeepslate'
    s.box(T, -5, 0, -3, 11, 1, 9)
    for x in range(-4, 5):
        for z in range(-3, 5): s.put('CrimsonPlanks' if x == 0 else 'PolishedDeepslate' if (x+z) % 2 else 'Deepslate', x, 0, z)
    for x in range(-5, 6):
        for z in range(-3, 6):
            if abs(x) == 5 or z in (-3, 5):
                for y in range(1, 8):
                    if z == -3 and abs(x) <= 1 and y <= 4: continue
                    if z == -3 and y == 5 and x == 0: continue
                    if z in (0, 3) and abs(x) == 5 and 3 <= y <= 5: continue
                    s.put(W(x, y, z), x, y, z)
                s.put(T, x, 8, z)
                if (x+z) % 2 == 0: s.put(W(x, 9, z), x, 9, z)
    for z in (0, 3):  # glowing windows
        for x in (-5, 5): s.pt(x, 4, z, .14, 3, 1, 'c85cff', 'g'); s.sl(T, x, 4, z, .2, .1, 1); s.light(x*1.25, 4, z, 'c06bff', 1.2)
    s.box(T, -4, 7, -2, 9, 1, 7)  # roof, lit from below in game
    # front buttresses and arch
    for x in (-2, 2): s.box(T, x, 1, -4, 1, 5, 1); s.sl(T, x, 6.2, -4, .7, .5, .7); s.lantern(x, 6, -4, 0, 'ff7ad9', 1.4)
    s.sl(T, 0, 5.3, -3.6, 3.2, .5, .5)
    # corner towers with tall spires
    for tx, tz, h in ((-6, -4, 11), (6, -4, 11), (-6, 6, 14), (6, 6, 9)):
        for y in range(-1, h+1):
            for i in (-1, 0, 1):
                for k in (-1, 0, 1):
                    if y > 0 and i == 0 and k == 0: continue
                    if y in (h-3, h-2) and (i == 0) != (k == 0): continue
                    s.put(T if y == h-4 else W(tx+i, y, tz+k), tx+i, y, tz+k)
        for a, b in ((1, 0), (0, 1)):
            for q in (-1, 1): s.pt(tx+a*q*.9, h-2.5, tz+b*q*.9, .12 if a else 1, 2, .12 if b else 1, 'c85cff', 'g')
        s.light(tx, h-2.5, tz-2, 'c06bff', 1.4)
        for i in range(-2, 3):
            for k in range(-2, 3):
                if max(abs(i), abs(k)) == 2 and (abs(i)+abs(k)) % 2 == 0: s.sl(T, tx+i*.9, h+1, tz+k*.9, .8, 1, .8)
        s.sl(T, tx, h+.7, tz, 4.2, .4, 4.2)
        for j, w in enumerate((3, 2.5, 2, 1.5, 1.05, .65, .35)): s.sl('CrimsonPlanks', tx, h+1.4+j*.95, tz, w, .96, w)
        s.pt(tx, h+8.4, tz, .1, 1.6, .1, 'f5c542'); s.pt(tx+.45, h+8.8, tz, .8, .5, .06, 'a03bd0')
    # keep at the back
    s.box(W, -2, 8, 2, 5, 4, 4); s.box(T, -2, 12, 2, 5, 1, 4)
    for x in (-1, 1): s.pt(x, 10, 1.5, .6, 1.6, .12, 'c85cff', 'n')
    for i in range(3): s.sl('CrimsonPlanks', 0, 13+i*.9, 3.5, 5.4-i*1.7, .92, 4.6-i*1.5)
    s.pt(0, 16.2, 3.5, .7, .9, .7, 'ff7ad9', 'n', (0, 45, 0)); s.light(0, 16.5, 2, 'ff7ad9', 2)
    # banners and the working gate
    for x in (-3.5, 3.5): s.pt(x, 4.6, -3.56, .95, 2.8, .06, '7a2fa8'); s.pt(x, 4.8, -3.6, .4, .4, .06, 'f5c542', 's', (0, 0, 45)); s.pt(x, 6.05, -3.58, 1.15, .1, .12, 'f5c542')
    for i in range(6): s.deco(.6, 16, .6, -5+i*2, 8, -12, '15101f')
    for h in (3, 8, 13): s.deco(12, .7, .7, 0, h, -12, '15101f')
    s.deco(2, 1.8, .9, 0, 6.4, -12.7, 'f5c542'); s.deco(1.2, 1.2, .5, 0, 7.8, -12.7, 'c9ced6')
    s.sl('CrimsonPlanks', 0, 1, 4, 3, 1, 1); s.sl('CrimsonPlanks', 0, 2.5, 4.3, 1, 2, .4); s.chest(3, 3)
    # road, statues, trees, crystals
    ez = min(z for x, z in s.top if x == 0)
    for z in range(ez, -3):
        for x in (-1, 0, 1):
            if s.on(x, z): s.put('PolishedDeepslate' if x else 'Deepslate', x, 0, z)
    for z in (-6, -8):
        for x in (-2, 2):
            if s.on(x, z): s.lantern(x, 0, z, 2, 'ff7ad9', 1.2)
    P = 'PurpleLeaves'
    for x, z, h, r in ((-8, 1, 5, 1.8), (8, 1, 4, 1.8), (-6, -8, 4, 1.7), (6, -8, 3, 1.7), (0, 8, 5, 2.7)):  # clear of the towers
        if s.on(x, z): s.tree(x, z, h, 'CrimsonStem', P, r)
    for x in (-3, 3): s.hang(x, 7, 0, .8, 'ff7ad9', 1.2)
    def crystal(x, y, z, q, dn=False):  # one tall shard and shorter ones leaning out, each narrowing to a point
        d = -1 if dn else 1
        for i in range(5):
            w = i*math.tau/4+.5; lean = 0 if i == 0 else 24; h = q*(2 if i == 0 else s.rng.uniform(.8, 1.25)); o = 0 if i == 0 else .26*q
            A, Bz = lean*math.sin(w)*d, -lean*math.cos(w)*d; ra, rb = math.radians(A), math.radians(Bz)
            ax = (-math.sin(rb), math.cos(rb)*math.cos(ra), math.cos(rb)*math.sin(ra)); c = ('8a2be0', 'b02ad0', '6a22d8')[i % 3]; at = 0
            for f, k in ((.6, .3), (.25, .2), (.15, .1)):
                m = (at+f/2)*h; at += f; s.pt(x+math.cos(w)*o+ax[0]*m*d, y+ax[1]*m*d, z+math.sin(w)*o+ax[2]*m*d, k*q, f*h*1.02, k*q, c, 'g', (A, 0, Bz))
        s.light(x, y+d*1.2, z-.8, 'c06bff', 1.2)
    for x, z in ((-9, -3), (9, -2), (4, -8), (-4, -7), (9, 5)):
        if s.on(x, z): crystal(x, .4, z, .9)
    low = {}
    for (x, y, z) in s.b:
        if y < 0: low[(x, z)] = min(low.get((x, z), 0), y)
    for x, z in ((-3, -5), (4, -4), (0, -2), (-6, 1), (6, 1), (2, 4)):
        if (x, z) in low: crystal(x, low[(x, z)]-.3, z, 1.6, True)
    s.torch(2, -5); s.torch(-2, -5); s.vines(.34, P, 6); s.grass(.14, 'PurpleLeavesTuft', .28)
    for x, y, z, r in ((13, 2, -5, 1.7), (-13, 4, -2, 1.9), (12, -4, 7, 1.6)): s.chunk(x, y, z, r, pal)
    return s
if __name__ == '__main__': save(castle())
