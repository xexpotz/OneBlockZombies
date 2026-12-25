from common import *
def mul(A, C): return [[sum(A[i][k]*C[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
def app(A, v): return [sum(A[i][k]*v[k] for k in range(3)) for i in range(3)]
def turn(rx, ry, rz):
    (a, b, c), (d, e, f) = [[math.cos(math.radians(q)) for q in (rx, ry, rz)], [math.sin(math.radians(q)) for q in (rx, ry, rz)]]
    return mul(mul([[1, 0, 0], [0, a, -d], [0, d, a]], [[b, 0, e], [0, 1, 0], [-e, 0, b]]), [[c, -f, 0], [f, c, 0], [0, 0, 1]])
def angles(M): return [math.degrees(q) for q in (math.atan2(-M[1][2], M[2][2]), math.asin(max(-1, min(1, M[0][2]))), math.atan2(-M[0][1], M[0][0]))]
def unit(v): n = math.hypot(*v) or 1; return [q/n for q in v]
def cross(a, b): return [a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0]]
class Frame:  # build in a tilted space: o = origin, R = its rotation
    def __init__(s, isle, o, r): s.i, s.o, s.R = isle, o, turn(*r)
    def add(s, what, p, size, M=((1, 0, 0), (0, 1, 0), (0, 0, 1))):
        q = [a+b for a, b in zip(app(s.R, p), s.o)]; r = angles(mul(s.R, M))
        if what[0].isupper(): s.i.sl(what, *q, *size, tuple(r))
        else: s.i.pt(*q, *size, what, 's', tuple(r))
    def panel(s, what, a0, a1, b0, b1, thick, grow=.04):  # a flat board filling the space between two edges
        X = [(a1[i]-a0[i]+b1[i]-b0[i])/2 for i in range(3)]; Y = [(b0[i]-a0[i]+b1[i]-a1[i])/2 for i in range(3)]; ux = unit(X); k = sum(p*q for p, q in zip(Y, ux)); Y = [p-k*q for p, q in zip(Y, ux)]; uy = unit(Y); uz = cross(ux, uy)
        s.add(what, [(a0[i]+a1[i]+b0[i]+b1[i])/4 for i in range(3)], (math.hypot(*X)+grow, math.hypot(*Y)+grow, thick), [[ux[i], uy[i], uz[i]] for i in range(3)])
    def rod(s, what, a, b, w): 
        up = [0, 0, 1] if abs(b[2]-a[2]) < .9*math.dist(a, b) else [0, 1, 0]; ux = unit([b[i]-a[i] for i in range(3)]); uz = unit(cross(ux, up)) ; uy = cross(uz, ux)
        s.add(what, [(a[i]+b[i])/2 for i in range(3)], (math.dist(a, b)+w*.5, w, w), [[ux[i], uy[i], uz[i]] for i in range(3)])
def section(x, w, lift, sheer, q):  # outline of the hull at one station, keel to rail
    return [[x, lift+(1-lift/3)*y+(sheer*y/2.9), q*w*k] for k, y in ((.12, 0), (.62, .4), (.9, 1.1), (1, 1.9), (1.04, 2.9))]
WOODS = ('DarkOakPlanks', 'SprucePlanks', 'DarkOakPlanks', 'SprucePlanks')
def hull(f, st):
    for (x0, w0, l0, h0), (x1, w1, l1, h1) in zip(st, st[1:]):
        for q in (-1, 1):
            A, C = section(x0, w0, l0, h0, q), section(x1, w1, l1, h1, q)
            for j in range(4): f.panel(WOODS[j], A[j], C[j], A[j+1], C[j+1], .18)
            f.rod('OakPlanks', A[3], C[3], .24); f.rod('OakPlanks', A[4], C[4], .28)
        f.add('OakPlanks', ((x0+x1)/2, 1.95+(h0+h1)*.33, 0), (x1-x0+.02, .16, (w0+w1)*.97))
        f.rod('DarkOakLog', [x0, l0-.08, 0], [x1, l1-.08, 0], .34)
def ribs(f, w, xs):
    for x, top in xs:
        for q in (-1, 1):
            c = section(x, w, 0, 0, q)[:top]
            for a, b in zip(c, c[1:]): f.rod('DarkOakLog', a, b, .24)
def wreck():
    s = isle('wreck', 32, -16, 7.8, 107); pal = ('RedSand', 'RedSand', 'Granite', 'AcaciaPlanks', 'Granite')
    pal = ('RedSand', 'CoarseDirt', 'Granite', 'PolishedGranite', 'Tuff')
    band = lambda x, y, z: ('RedSand', 'Granite', 'PolishedGranite', 'Granite', 'Sand', 'Granite', 'RedSand', 'PolishedGranite')[y % 8]
    s.land(height=lambda x, z: 1 if z > 4 or x < -5.5 else 0, depth=11, pal=pal, ores=('CopperOre', 'GoldOre'))
    for cx, cz, r, h in ((-5, 4, 2, 9), (-3, 6, 1.4, 6), (6, 4, 1.7, 7), (5, 6, 1.2, 4), (-7, 1, 1.1, 4)):  # striped mesa spires
        for x in range(-9, 10):
            for z in range(-9, 10):
                d = math.hypot(x-cx, z-cz)
                if s.on(x, z):
                    for y in range(s.g(x, z)+1, h+1):
                        if d <= r*(1.15 if y > h-2 else 1-.25*(y/h))+.3*noise(x, y*.5, z, 3): s.put(band(x, y, z), x, y, z)
    # the airship, snapped in two. Front half: nose up on the sand
    f = Frame(s, (1.5, 0, -1.7), (0, 4, 15))
    hull(f, [(0, 2.15, 0, 0), (1.2, 2.15, 0, 0), (2.4, 1.95, .1, .1), (3.5, 1.45, .45, .3), (4.5, .75, 1.1, .55), (5.2, .1, 1.9, .8)])
    ribs(f, 2.1, ((-.45, 5), (-1, 4)))
    f.rod('DarkOakLog', [4.6, 3.3, 0], [7.4, 4.5, 0], .24); f.rod('DarkOakLog', [5.25, 1.6, 0], [5.4, 4, 0], .3); f.add('f5c542', (5.62, 3.3, 0), (.4, .5, .36))
    f.add('OakPlanks', (2.2, 2.35, 0), (1.1, .5, 1.1)); f.add('2f3138', (2.2, 2.63, 0), (.9, .08, .9))
    # back half: rolled over a little, with the cabin, mast and rudder
    g = Frame(s, (-1.5, .1, -1.6), (-9, 186, 5))
    hull(g, [(0, 2.15, 0, 0), (1.2, 2.2, 0, 0), (2.4, 2.15, .05, .1), (3.6, 1.95, .3, .3), (4.6, 1.7, .7, .5)])
    ribs(g, 2.1, ((-.5, 4), (-1.05, 3)))
    g.add('SprucePlanks', (4.62, 2.05, 0), (.2, 2.6, 3)); g.add('DarkOakPlanks', (5.1, 1.5, 0), (.9, 2.2, .16))
    g.add('AcaciaPlanks', (3.6, 3.15, 0), (1.9, 2, 2.9)); g.add('DarkOakPlanks', (3.6, 4.25, 0), (2.4, .24, 3.5)); g.add('DarkOakPlanks', (3.6, 4.45, 0), (1.8, .22, 2.4))
    for z in (-1, 1):
        for x in (3.1, 4.05): g.add('ffd98a', (x, 3.35, z*1.46), (.5, .55, .06))
    g.add('OakPlanks', (2.62, 2.85, 0), (.08, 1.6, .8))
    g.rod('DarkOakLog', [1.1, 1.9, 0], [1.1, 8.6, 0], .38); g.rod('DarkOakLog', [-.9, 7.7, .1], [3.1, 7.7, .1], .22); g.add('OakPlanks', (1.1, 8.1, 0), (.9, .2, .9))
    for i, n in enumerate((2.9, 3.4, 1.5, 2.6, 3.3, 1.9, 1.1)): g.add('efe3c2' if i % 2 else 'e0d0a4', (-.72+i*.6, 7.6-n/2, .28), (.6, n, .07))  # torn sail
    g.rod('c9a56a', [1.1, 8.4, 0], [4.4, 4.5, 0], .07); g.rod('c9a56a', [1.1, 8.4, 0], [.1, 2.9, 2.1], .07); g.add('c4212f', (1.6, 8.75, 0), (.9, .5, .06))
    # the balloon came down behind it: bent ribs and what is left of the canvas
    e = Frame(s, (0, .3, 3.1), (0, 0, 0)); R = [(-2.6, 1.3, 2.1), (-1.1, 2.3, 4.3), (.6, 2.7, 5.4), (2.3, 2.4, 4.6), (3.9, 1.4, 2.4)]; arc = []
    for x, w, h in R: arc.append([[x, max(0, math.sin(k/7*math.pi))*h, -math.cos(k/7*math.pi)*w] for k in range(8)])
    for c in arc:
        for a, b in zip(c, c[1:]): e.rod('8a4f2c', a, b, .2)
    gone = {(0, 1), (1, 0), (1, 3), (2, 1), (2, 0), (3, 2), (3, 5), (0, 5)}
    for i in range(4):
        for k in range(7):
            if (i, k) not in gone: e.panel(('2f8f8a', 'efe3c2')[(i+k//7) % 2], arc[i][k], arc[i+1][k], arc[i][k+1], arc[i+1][k+1], .08)
    for x, z, y, a in ((-5, -4, 0, 20), (4, -4, 0, -30), (0, -5, 0, 50)): s.sl('PolishedAndesite', x, .6, z, 1.1, .16, .9, (8, a, 6))
    crate(s, 1, 1, -5); crate(s, 3, 1, -5)
    for x, z, h in ((6, -5, 2), (-7, -2, 2), (7, 0, 3)):  # cactus
        if s.on(x, z):
            g = s.g(x, z)+.5; s.pt(x, g+h/2, z, .56, h, .56, '4c8a35'); s.pt(x+.55, g+h*.55, z, .6, .28, .28, '4c8a35'); s.pt(x+.75, g+h*.55+.4, z, .28, .8, .28, '57993d'); s.pt(x, g+h+.08, z, .22, .16, .22, 'ff8fb5')
            for q in (-.17, .17): s.pt(x+q, g+h/2, z, .06, h*.96, .6, '3a6d28')
    s.chest(-2, -5) if s.on(-2, -5) else s.chest(-1, -4); s.torch(0, -5); s.torch(-4, 1)
    for x, z in ((0, -3), (-1, -7), (5, -5)):
        if s.on(x, z): s.sl('SprucePlanks', x, .56, z, 1.6, .1, .3, (0, s.rng.uniform(0, 180), 0))
    for (x, z), h in sorted(s.top.items()):  # sand pouring off the edge
        for dx, dz in s.edge(x, z):
            if s.rng.random() < .1: n = s.rng.uniform(3, 6); s.sl('RedSand', x+dx*.55, h+.4-n/2, z+dz*.55, .12 if dx else .6, n, .12 if dz else .6)
    s.chunk(10, -2, 4, 1.5, pal); s.chunk(-10, -3, -3, 1.6, pal); return s
if __name__ == '__main__': save(wreck())
