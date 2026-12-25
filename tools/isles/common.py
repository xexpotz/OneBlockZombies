# Designs the ten islands as plain data (whole blocks, scaled blocks, coloured parts) -> assets/islands/<id>.json
# Cells: x,z across, y up. y=0 is the ground layer players walk on. The same data is meant for Blender and Studio.
import json, math, random, sys
B = 4
def h3(x, y, z, s):
    n = (x*374761393 + y*668265263 + z*2147483647 + s*1274126177) & 0xffffffff
    n = ((n ^ (n >> 13))*1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff)/65535
def noise(x, y, z, s=0):
    X, Y, Z = math.floor(x), math.floor(y), math.floor(z)
    f = lambda t: t*t*(3-2*t)
    u, v, w = f(x-X), f(y-Y), f(z-Z); t = 0
    for i in (0, 1):
        for j in (0, 1):
            for k in (0, 1):
                t += h3(X+i, Y+j, Z+k, s)*(u if i else 1-u)*(v if j else 1-v)*(w if k else 1-w)
    return t*2-1
SEE = {'Leaves', 'PurpleLeaves'}
EXPORT = {}  # export.py fills this: torches, chests and some crates become real game blocks
class Isle:
    def __init__(s, id, x, z, r, seed):
        s.id, s.x, s.z, s.r, s.seed = id, x, z, r, seed
        s.b, s.extra, s.parts, s.top, s.lights = {}, [], [], {}, []
        s.rng = random.Random(seed)
    def put(s, n, x, y, z): s.b[(int(x), int(y), int(z))] = n
    def box(s, n, x, y, z, w, h, d):
        for i in range(w):
            for j in range(h):
                for k in range(d): s.put(n(x+i, y+j, z+k) if callable(n) else n, x+i, y+j, z+k)
    def sl(s, n, x, y, z, sx, sy, sz, rot=(0, 0, 0)): s.extra.append([n, x, y, z, sx, sy, sz, *rot])
    def pt(s, x, y, z, sx, sy, sz, color, kind='s', rot=(0, 0, 0)): s.parts.append([x, y, z, sx, sy, sz, *rot, color, kind])
    def deco(s, sx, sy, sz, x, y, z, color, kind='s', rot=(0, 0, 0)):  # studs, same numbers as Server.Islands
        s.pt(x/B, (y+2)/B, z/B, sx/B, sy/B, sz/B, color, kind, rot)
    def light(s, x, y, z, color, power=1): s.lights.append([x, y, z, color, power])
    def g(s, x, z): return s.top.get((round(x), round(z)), 0)
    def on(s, x, z): return (round(x), round(z)) in s.top
    def land(s, r=None, cx=0, cz=0, y0=0, height=lambda x, z: 0, depth=8, pal=('GrassBlock', 'Dirt', 'Stone', 'Andesite', 'CobbledDeepslate'), ores=(), lobes=.2, sx=1, sz=1, soil=2):
        r = r or s.r; sd = s.seed + int(cx*7+cz*13)
        n = int(r*1.6*max(sx, sz))+2
        for i in range(-n, n+1):
            for k in range(-n, n+1):
                d = math.hypot(i/sx, k/sz); a = math.atan2(k, i)
                R = r*(1+lobes*noise(math.cos(a)*1.5+9, math.sin(a)*1.5+9, 0, sd)*1.5)+.35
                if d > R: continue
                q = d/R; x, z = int(cx+i), int(cz+k)
                h = int(round(height(x, z)))+y0
                dn = depth*(1-q**1.7)*(.75+.55*noise(x*.33, 3, z*.33, sd))+1.4+1.1*noise(x*.8, 7, z*.8, sd)
                if h3(x, 1, z, sd) > .93 and q < .75: dn += 2.5
                bot = y0-max(1, int(round(dn)))
                s.top[(x, z)] = h
                so = soil+(1 if noise(x*.5, 1, z*.5, sd) > .1 else 0)
                for y in range(bot, h+1):
                    t = h-y; f = (y0-y)/max(1, depth)
                    if t == 0: m = pal[0]
                    elif t <= so: m = pal[1]
                    else:
                        v = noise(x*.4, y*.55, z*.4, sd+5)
                        m = pal[4] if f+v*.25 > .62 else pal[3] if v > .16 else pal[2]
                        if ores and h3(x, y, z, sd+9) > .955: m = ores[int(h3(x, y, z, sd+3)*len(ores)*.999)]
                    s.put(m, x, y, z)
    def edge(s, x, z): return [(dx, dz) for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)) if (x+dx, z+dz) not in s.top]
    def vines(s, p=.35, leaf='Leaves', long=4):  # strands that narrow on the way down
        for (x, z), h in sorted(s.top.items()):
            for dx, dz in s.edge(x, z):
                if s.rng.random() < p*.8:
                    n = s.rng.randint(1, long); w = s.rng.uniform(.5, .85); o = s.rng.uniform(-.2, .2)
                    for i in range(n):
                        if (x, h-i, z) not in s.b: break
                        k = max(.22, w*(1-i/(n+.3))); s.sl(leaf, x+dx*.55+(0 if dx else o), h-i+(.06 if i == 0 else 0), z+dz*.55+(0 if dz else o), .12 if dx else k, 1, .12 if dz else k)
    def grass(s, p=.2, tuft='LeavesTuft', size=.5, keep=lambda x, z: True):
        for (x, z), h in sorted(s.top.items()):
            if (x, h+1, z) in s.b or s.b.get((x, h, z)) not in ('GrassBlock', 'Podzol', 'WarpedNylium', 'CrimsonNylium') or not keep(x, z): continue
            if s.rng.random() < p:
                k = size*s.rng.uniform(.7, 1.15)
                s.sl(tuft, x+s.rng.uniform(-.25, .25), h+.5+.66*k, z+s.rng.uniform(-.25, .25), k, k, k, (0, s.rng.uniform(0, 90), 0))
    def flowers(s, n, colors, keep=lambda x, z: True):
        c = [p for p in sorted(s.top) if s.b.get((p[0], s.top[p], p[1])) in ('GrassBlock', 'WarpedNylium', 'Podzol') and (p[0], s.top[p]+1, p[1]) not in s.b and keep(*p)]
        for _ in range(n):
            if not c: return
            x, z = s.rng.choice(c); h = s.top[(x, z)]; x += s.rng.uniform(-.35, .35); z += s.rng.uniform(-.35, .35); q = s.rng.uniform(.8, 1.2)
            col = s.rng.choice(colors)
            s.pt(x, h+.5+.14*q, z, .05, .28*q, .05, '3f8a34'); s.pt(x, h+.5+.31*q, z, .18, .07, .06, col); s.pt(x, h+.5+.31*q, z, .06, .07, .18, col); s.pt(x, h+.5+.32*q, z, .07, .1, .07, 'ffe08a')
    def blob(s, cx, cy, cz, rx, ry, rz, leaf='Leaves', flat=True):
        for x in range(int(cx-rx-1), int(cx+rx+2)):
            for y in range(int(cy-ry-1), int(cy+ry+2)):
                for z in range(int(cz-rz-1), int(cz+rz+2)):
                    q = ((x-cx)/rx)**2+((y-cy)/ry)**2+((z-cz)/rz)**2
                    if q < 1+.35*noise(x*.7, y*.7, z*.7, s.seed) and (x, y, z) not in s.b and not (flat and y < cy-ry*.55): s.put(leaf, x, y, z)
    def line(s, n, a, b):
        k = int(max(abs(b[i]-a[i]) for i in range(3)))+1
        for i in range(k+1): s.put(n, *(round(a[j]+(b[j]-a[j])*i/k) for j in range(3)))
    def tree(s, x, z, h, log='OakLog', leaf='Leaves', r=2.3):
        y = s.g(x, z)
        for i in range(1, h+1): s.put(log, x, y+i, z)
        s.blob(x, y+h, z, r, 1.6, r, leaf); s.blob(x, y+h+1.4, z, r*.62, 1.3, r*.62, leaf)
    def lantern(s, x, y, z, post=0, color='ffb347', power=1, wood='DarkOakLog'):  # y = the ground's top layer
        if post:
            s.sl(wood, x, y+.5+post/2, z, .2, post, .2); y += post; s.sl(wood, x, y+.55, z, .36, .1, .36)
            y += .3
        s.pt(x, y+.5, z, .3, .34, .3, color, 'n'); s.pt(x, y+.7, z, .38, .07, .38, '2a2622'); s.pt(x, y+.31, z, .38, .07, .38, '2a2622')
        for a in (-.16, .16):
            for b in (-.16, .16): s.pt(x+a, y+.5, z+b, .05, .36, .05, '2a2622')
        s.light(x, y+.7, z, color, power)
    def hang(s, x, y, z, n=1, color='ffb347', power=1):  # hangs from the underside of cell y
        s.pt(x, y-.5-n/2, z, .05, n, .05, '2a2622'); s.pt(x, y-.6-n, z, .32, .07, .32, '2a2622'); s.pt(x, y-.8-n, z, .26, .32, .26, color, 'n'); s.pt(x, y-.99-n, z, .32, .06, .32, '2a2622')
        s.light(x, y-.8-n, z, color, power)
    def torch(s, x, z):
        if EXPORT: s.marks.setdefault('torch', []).append([x, s.g(x, z)+1, z]); return
        y = s.g(x, z)+.5; s.pt(x, y+.3, z, .13, .6, .13, '7a5230'); s.pt(x, y+.66, z, .16, .16, .16, 'ffd257', 'n'); s.light(x, y+.9, z, 'ffb347', .8)
    def chest(s, x, z, yaw=0, y=None):
        if EXPORT: s.marks['chest'] = [x, (s.g(x, z) if y is None else y)+1, z, yaw]; return
        y = (s.g(x, z) if y is None else y)+.5; f = {0: (0, -1), 180: (0, 1), 90: (-1, 0), 270: (1, 0)}[yaw]
        s.pt(x, y+.27, z, .86, .54, .86, '8a4f26'); s.pt(x, y+.68, z, .9, .28, .9, 'a4632f'); s.pt(x, y+.54, z, .92, .05, .92, '3b2212')
        s.pt(x+f[0]*.46, y+.52, z+f[1]*.46, .16, .24, .16, 'd9dde2')
        for i in (-.4, .4):
            for k in (-.4, .4): s.pt(x+i, y+.41, z+k, .13, .84, .13, '5f3417')
        s.marks['chest'] = [x, y-.5, z, yaw]
    marks = None
    def fence(s, pts, n='SprucePlanks', y=None):
        for i, (x, z) in enumerate(pts):
            h = s.g(x, z) if y is None else y
            s.sl(n, x, h+1, z, .2, 1, .2)
            if i+1 < len(pts):
                X, Z = pts[i+1]; H = s.g(X, Z) if y is None else y
                if max(abs(X-x), abs(Z-z)) <= 1.01 and H == h:
                    for q in (.8, 1.22): s.sl(n, (x+X)/2, h+q, (z+Z)/2, .1 if X == x else 1, .14, .1 if Z == z else 1)
    def pond(s, cells, color='3f9fe0', y=0, bed='Sand'):
        for x, z in cells:
            if (x, z) in s.top: s.put(bed, x, y-1, z); s.b.pop((x, y, z), None); s.top[(x, z)] = y-1; s.pt(x, y-.12, z, 1, .74, 1, color, 'w')
    def fall(s, x, z, dx, dz, y=0, n=9, color='5cb6ef'):  # water spilling over the edge
        s.pt(x+dx*.56, y+.3-n/2, z+dz*.56, .12 if dx else .92, n, .12 if dz else .92, color, 'w')
        for i in range(3): s.pt(x+dx*.64, y-.4-i*n*.25, z+dz*.64+0, .06 if dx else .14+.1*(i % 2), n*.3, .06 if dz else .14+.1*(i % 2), 'e6f6ff', 'w')
    def chunk(s, x, y, z, r, pal=None, **k):  # small loose rocks, scenery only; layout.py lists the ones that would shorten a bridge
        s.nrock = getattr(s, 'nrock', 0)+1; s.rocks = getattr(s, 'rocks', {})
        try:
            if s.nrock in json.load(open('tools/isles/rocks_off.json')).get(s.id, []): return {}
        except OSError: pass
        t, b = dict(s.top), set(s.b); s.land(r, x, z, y, depth=r*1.7, lobes=.25, **({'pal': pal} if pal else {}), **k)
        new = {p: h for p, h in s.top.items() if p not in t}; s.top = t; s.rocks[s.nrock] = sorted({(a, c) for a, _, c in set(s.b)-b}); return new
    def bush(s, x, z, leaf='Leaves', big=False):
        y = s.g(x, z); s.put(leaf, x, y+1, z)
        if big: s.sl(leaf, x+.9, y+.85, z+.1, .7, .7, .7); s.sl(leaf, x+.1, y+1.8, z, .6, .6, .6)
    def path(s, pts, n='CoarseDirt', w=.8):
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            for i in range(25):
                X, Z = ax+(bx-ax)*i/24, az+(bz-az)*i/24
                for (x, z), h in s.top.items():
                    if abs(x-X) <= w and abs(z-Z) <= w and s.b.get((x, h, z)) in ('GrassBlock', 'Podzol', 'RedSand', 'CrimsonNylium', 'WarpedNylium'): s.put(n if h3(x, 0, z, 4) > .3 else 'Gravel', x, h, z)
    def out(s):
        N = ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)); bl, hidden = [], []
        for (x, y, z), n in sorted(s.b.items()):
            show = any(s.b.get((x+a, y+b, z+c)) is None or (s.b[(x+a, y+b, z+c)] in SEE and n not in SEE) for a, b, c in N)
            (bl if show else hidden).append([n, x, y, z])
        return dict(rocks={str(k): v for k, v in getattr(s, 'rocks', {}).items()}, id=s.id, turn=TURN.get(s.id, 0), x=s.x, z=s.z, r=s.r, blocks=bl, hidden=hidden, extra=s.extra, parts=s.parts, lights=s.lights, marks=s.marks, top=[[x, z, h] for (x, z), h in sorted(s.top.items())])
def isle(id, x, z, r, seed):  # centres come from tools/isles/layout.py, which matches the live game's spacing
    try: x, z = json.load(open('tools/isles/positions.json'))[id]
    except (OSError, KeyError): pass
    s = Isle(id, x, z, r, seed); s.marks = {}; return s
ORE = ('CoalOre', 'IronOre', 'CopperOre', 'CoalOre', 'GoldOre')


def crate(s, x, y, z):
    if EXPORT and len(s.marks.setdefault('crate', [])) < EXPORT.get(s.id, 0): s.marks['crate'].append([x, round(y), z]); return
    s.sl('SprucePlanks', x, y, z, .92, .92, .92)
    for i in (-.44, .44):
        for k in (-.44, .44): s.sl('OakPlanks', x+i, y, z+k, .14, .98, .14)
        for j in (-.44, .44): s.sl('OakPlanks', x, y+j, z+i, .98, .14, .14); s.sl('OakPlanks', x+i, y+j, z, .14, .14, .98)
TURN = dict(farm=180, skydock=180, dead=180, wreck=180, trader=270, vending=90)  # quarter turns so every front faces home
def spin(x, z, a):  # same as CFrame.Angles(0, a, 0)
    c, n = round(math.cos(math.radians(a))), round(math.sin(math.radians(a))); return x*c+z*n, -x*n+z*c
def save(s):
    o = s.out(); json.dump(o, open(f'assets/islands/{s.id}.json', 'w')); n = len(o['blocks'])+len(o['extra'])+len(o['parts'])
    s.w = {(s.x+a, s.z+b) for a, b in (spin(x, z, TURN.get(s.id, 0)) for x, z in s.top)}; home = min(math.hypot(*p) for p in s.w)
    print(f"{s.id:9} blocks {len(o['blocks'])} scaled {len(o['extra'])} parts {len(o['parts'])} = {n}  walk cells {len(s.top)}  nearest to home {home:.1f}")
