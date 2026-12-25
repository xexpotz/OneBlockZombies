from common import *
def oak():  # one ancient tree over a survivor's camp
    s = isle('oak', 1, 14, 5.6, 11)
    s.land(height=lambda x, z: 1 if math.hypot(x+.5, z-4) < 3.7 else 0, depth=9, ores=ORE)
    tx, tz = -1, 3; y = 1
    s.box('OakLog', tx, y, tz, 2, 10, 2)
    for a, far, up, w in ((20, 2.3, 2.3, .85), (75, 2, 1.9, .75), (125, 2.4, 2.5, .8), (180, 2.4, 2.2, .85), (232, 2.2, 1.8, .7), (285, 2, 2.4, .8), (330, 2.2, 1.7, .65)):  # leaning roots
        q = math.radians(a); X, Z = -.5+math.cos(q)*(far+.7)/2, 3.5-math.sin(q)*(far+.7)/2
        s.sl('OakLog', X, 1.3+up/2, Z, w, math.hypot(far-.7, up)+.7, w, (0, a, math.degrees(math.atan2(far-.7, up))))
        s.sl('OakLog', -.5+math.cos(q)*(far+.7), 1.55, 3.5-math.sin(q)*(far+.7), w*.6, 1.6, w*.6, (0, a, 74))
    def limb(a, b):  # like line(), but every block shares a face with the last one
        k = int(max(abs(b[i]-a[i]) for i in range(3)))+1; c = list(a); s.put('OakLog', *c)
        for i in range(1, k+1):
            n = [round(a[j]+(b[j]-a[j])*i/k) for j in range(3)]
            for j in (1, 0, 2):
                if c[j] != n[j]: c[j] = n[j]; s.put('OakLog', *c)
    limb((1, 6, 3), (4, 11, 1)); limb((-2, 5, 4), (-5, 10, 5)); limb((-1, 7, 2), (-3, 12, 0)); limb((0, 7, 5), (2, 12, 7))
    for c in ((4, 11.6, 1, 3.1, 2, 2.9), (-5, 10.8, 5, 2.8, 1.9, 2.7), (-3, 12.8, 0, 3, 2, 2.9), (2, 12.6, 7, 2.8, 1.9, 2.7), (0, 14, 3.5, 3.7, 2.4, 3.6), (-.5, 11.8, 3.5, 4.2, 1.6, 4)): s.blob(*c)
    for x, z in ((4, 0), (-4, 6), (-4, -1), (2, 7)):
        ys = [Y for (X, Y, Z), n in s.b.items() if X == x and Z == z and Y > 6 and n == 'Leaves']
        if ys: s.hang(x, min(ys), z, 1.6)
    s.pond([(3, -1), (4, -1), (5, -1), (3, 0), (4, 0), (5, 0), (6, -1), (6, 0), (4, 1), (7, -1), (7, 0)])
    ex = max(x for (x, z) in s.top if z == 0); s.fall(ex, 0, 1, 0)
    if any(z == -1 and x == ex for x, z in s.top): s.fall(ex, -1, 1, 0, n=7)
    for i in range(8):
        a = i/8*math.tau; s.sl('Cobblestone', -1+math.cos(a)*.52, .6, -2+math.sin(a)*.52, .26, .24, .26, (0, i*45, 0))
    s.sl('OakLog', -1, .62, -2, .6, .14, .14, (0, 30, 0)); s.sl('OakLog', -1, .68, -2, .6, .14, .14, (0, 120, 0)); s.pt(-1, .86, -2, .22, .36, .22, 'ff9a3c', 'n'); s.pt(-1, 1.06, -2, .12, .3, .12, 'ffd257', 'n'); s.light(-1, 1.4, -2, 'ff9d3c', 2)
    s.sl('OakLog', -1, .7, -3.3, .4, 1.5, .4, (0, 0, 90)); s.sl('OakLog', .5, .7, -2, .4, 1.3, .4, (90, 0, 0))
    for i in range(2):  # tent
        q = 1 if i else -1
        s.pt(-4+q*.5, 1.22, -1, .08, 1.75, 2, 'c9b48a' if i else 'b89f73', 's', (0, 0, q*36))
    s.sl('OakLog', -4, 1.25, -1.95, .1, 1.5, .1); s.sl('OakLog', -4, 1.25, -.05, .1, 1.5, .1); s.pt(-4, .56, -1, .7, .12, 1.6, '8a3f34'); s.pt(-4, .66, -.4, .55, .12, .35, 'efe6d0')
    s.chest(2, -3); s.torch(1, -4); s.torch(-3, -3)
    s.sl('PolishedAndesite', -5, .5+s.g(-5, 1), 1, .6, .5, .6)
    s.path([(0, -5), (0, -3)]); s.vines(.42); s.grass(.2, size=.3); s.flowers(26, ['ffd54a', 'f25f5c', 'ffffff', 'b98cff'])
    s.chunk(8, -4, 5, 1.5); s.chunk(-8, -2, -3, 1.2); return s
if __name__ == '__main__': save(oak())
