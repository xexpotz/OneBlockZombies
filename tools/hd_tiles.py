# Original 32 x 32 block textures, drawn by code. Same tile numbers as the supplied atlas, so the block
# models keep their shape and mapping. Writes assets/export/AtlasHD.png and a preview.
import json
import numpy as np
from PIL import Image

N = 32
Y, X = np.mgrid[0:N, 0:N]


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def rnd(seed):
    return np.random.default_rng(seed)


def noise(seed, gx, gy):
    """Smooth noise that repeats at the tile edge, gx by gy cells."""
    g = rnd(seed).random((gy, gx))
    fx, fy = (X + .5) * gx / N, (Y + .5) * gy / N
    x0, y0 = np.floor(fx).astype(int), np.floor(fy).astype(int)
    tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a, b = g[y0 % gy, x0 % gx], g[y0 % gy, (x0 + 1) % gx]
    c, d = g[(y0 + 1) % gy, x0 % gx], g[(y0 + 1) % gy, (x0 + 1) % gx]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def grain(seed):
    return rnd(seed).random((N, N))


def rank(v):
    r = np.empty(N * N)
    r[np.argsort(v, axis=None, kind='stable')] = np.arange(N * N) / (N * N)
    return r.reshape(N, N)


def pal(v, colors, stops=None):
    """Give every pixel one flat colour. stops = share of the tile below each next colour."""
    r = rank(v)
    n = len(colors)
    stops = stops or [(i + 1) / n for i in range(n - 1)]
    return np.array([rgb(c) for c in colors])[np.searchsorted(stops, r, side='right')]


def mul(img, k):
    return img * (k[..., None] if isinstance(k, np.ndarray) else k)


def put(img, mask, color):
    img[mask] = rgb(color) if isinstance(color, str) else color
    return img


def cells(seed, n, squash=1.0):
    """Repeating pebbles: which pebble, distance to its middle, distance to its rim, offset."""
    g = rnd(seed)
    side = int(np.ceil(np.sqrt(n)))
    pts = np.array([((i % side + .5 + g.uniform(-.34, .34)) * N / side, (i // side + .5 + g.uniform(-.34, .34)) * N / side)
                    for i in range(side * side)])
    best = []
    for px, py in pts:
        dx = (X + .5 - px + N / 2) % N - N / 2
        dy = ((Y + .5 - py + N / 2) % N - N / 2) * squash
        best.append((np.hypot(dx, dy), dx, dy))
    d = np.array([b[0] for b in best])
    o = np.argsort(d, axis=0)
    first = o[0]
    d1, d2 = np.take_along_axis(d, o[:1], 0)[0], np.take_along_axis(d, o[1:2], 0)[0]
    dx = np.take_along_axis(np.array([b[1] for b in best]), o[:1], 0)[0]
    dy = np.take_along_axis(np.array([b[2] for b in best]), o[:1], 0)[0]
    return first, d1, d2 - d1, dx, dy


# ---------------------------------------------------------------- stone family
def stone(seed, colors, gx=5, gy=14, fine=.45):
    return pal(noise(seed, gx, gy) + .5 * noise(seed + 1, 8, 16) + fine * grain(seed + 2), colors, [.10, .30, .66, .88])


def speckle(seed, colors, stops=None, a=.55):
    return pal(noise(seed, 11, 11) + a * grain(seed + 1), colors, stops)


def cobble(seed, colors, gap, n=16, rim=1.5, squash=1.15):
    who, d1, edge, dx, dy = cells(seed, n, squash)
    tone = rnd(seed + 5).uniform(-.12, .12, 64)[who]
    light = -(dx + dy * 1.3) / 9
    v = np.clip(.5 + light * .62 + tone + (grain(seed + 6) - .5) * .2, 0, .999)
    img = np.array([rgb(c) for c in colors])[(v * len(colors)).astype(int)]
    put(img, edge < rim, gap[1])
    put(img, edge < rim * .5, gap[0])
    return img


def polished(base, hi, lo):
    img = base.copy()
    put(img, (Y == 0) | (X == 0), hi)
    put(img, (Y == N - 1) | (X == N - 1), lo)
    inner_hi = ((Y == 1) & (X > 0) & (X < N - 1)) | ((X == 1) & (Y > 0) & (Y < N - 1))
    inner_lo = ((Y == N - 2) & (X > 0) & (X < N - 1)) | ((X == N - 2) & (Y > 0) & (Y < N - 1))
    img[inner_hi] = img[inner_hi] * .5 + rgb(hi) * .5
    img[inner_lo] = img[inner_lo] * .5 + rgb(lo) * .5
    return img


def layered(seed, colors):
    """Slate: long flat cracks lying on each other."""
    v = noise(seed, 3, 16) + .5 * noise(seed + 1, 7, 32) + .22 * grain(seed + 2)
    return pal(v, colors, [.12, .34, .68, .90])


def ore(base, seed, dark, main, light, glint, n=6):
    img = base.copy()
    g = rnd(seed)
    spots = [(6, 6), (20, 4), (27, 14), (12, 16), (4, 25), (20, 26)][:n]
    mask = np.zeros((N, N), bool)
    shade = np.zeros((N, N))
    for cx, cy in spots:
        cx, cy = cx + g.integers(-1, 2), cy + g.integers(-1, 2)
        for _ in range(3):  # three small lumps grow into one nugget
            ox, oy = cx + g.integers(-2, 3), cy + g.integers(-2, 3)
            w, h = g.integers(2, 4), g.integers(1, 3)
            m = (np.abs(X - ox) + .0 <= w) & (np.abs(Y - oy) <= h) & (np.abs(X - ox) + np.abs(Y - oy) <= w + h - 1)
            mask |= m
            shade[m] = -((X - cx) + (Y - cy) * 1.2)[m]
    ring = np.zeros((N, N), bool)
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ring |= np.roll(mask, (dy, dx), (0, 1))
    low = ring & ~mask
    img[low] = img[low] * .62
    s = shade + grain(seed + 3) * 2.4
    put(img, mask, main)
    put(img, mask & (s < -1.6), dark)
    put(img, mask & (s > 2.2), light)
    put(img, mask & (s > 4.4), glint)
    return img


# ---------------------------------------------------------------- soil and tops
def dirt(seed, colors, pebble):
    img = pal(noise(seed, 9, 9) + .8 * grain(seed + 1), colors, [.10, .34, .70, .91])
    g = rnd(seed + 2)
    for _ in range(9):
        x, y = g.integers(0, N), g.integers(0, N)
        img[y, x] = img[y, (x + 1) % N] = rgb(pebble[1])
        img[(y + 1) % N, x] = img[(y + 1) % N, (x + 1) % N] = rgb(pebble[0])
    return img


def turf(seed, colors):
    """Short blades: little upright strokes, light at the tip."""
    v = noise(seed, 10, 10) * .9 + grain(seed + 1) * .6
    img = pal(v, colors, [.10, .36, .72, .92])
    g = rnd(seed + 2)
    for _ in range(46):
        x, y = g.integers(0, N), g.integers(0, N)
        img[y, x] = rgb(colors[4])
        img[(y + 1) % N, x] = rgb(colors[3])
        img[(y + 2) % N, x] = rgb(colors[1])
    return img


def side(soil, top, seed, low, high, dark):
    """The top hangs over the soil in uneven tufts, with a shadow under it."""
    img = soil.copy()
    g = rnd(seed)
    depth = np.repeat(g.integers(low, high + 1, N // 2), 2)
    depth = np.clip(depth + g.integers(-1, 2, N), low, high + 1)
    m = Y < depth[None, :]
    img[m] = top[m]
    img[(Y >= depth[None, :] - 2) & m] *= .8
    under = (Y >= depth[None, :]) & (Y < depth[None, :] + 2)
    img[under] = img[under] * .5 + rgb(dark) * .5 * .6
    return img


def nylium(seed, colors):
    v = noise(seed, 6, 6) + .5 * noise(seed + 1, 13, 13) + .5 * grain(seed + 2)
    return pal(v, colors, [.12, .36, .70, .90])


def netherrack(seed):
    v = noise(seed, 6, 9) + .6 * noise(seed + 1, 12, 16) + .35 * grain(seed + 2)
    return pal(v, ['3f1418', '5a1e22', '742b2e', '8a3a3b', 'a44d4b'], [.12, .38, .72, .92])


# ---------------------------------------------------------------- wood
def planks(seed, colors, seam):
    """Four boards. colors: dark to light."""
    g = rnd(seed)
    img = np.zeros((N, N, 3))
    c = np.array([rgb(k) for k in colors])
    streak = noise(seed + 1, 3, 32) + .55 * noise(seed + 2, 7, 32) + .12 * grain(seed + 3)
    for b in range(4):
        rows = (Y // 8) == b
        joint = [9, 25, 3, 18][b]
        for half in range(2):
            m = rows & ((((X - joint) % N) < 17) == bool(half))
            v = streak[m]
            r = np.argsort(np.argsort(v)) / v.size
            tone = g.uniform(-.09, .09)
            img[m] = c[np.clip(np.searchsorted([.14, .42, .76, .93], r + tone, side='right'), 0, 4)]
        put(img, rows & (Y % 8 == 0), c[4])
        img[rows & (Y % 8 == 6)] *= .9
        put(img, rows & (Y % 8 == 7), seam)
        put(img, rows & (X == joint) & (Y % 8 != 7), seam)
        put(img, rows & (X == (joint + 1) % N) & (Y % 8 != 7), c[4])
        for off in (3, 14):  # nails at the joint
            pass
        if b in (0, 2):  # a knot
            kx, ky = (joint + 9 + g.integers(0, 4)) % N, b * 8 + 3
            put(img, (np.abs(X - kx) <= 2) & (np.abs(Y - ky) <= 1), c[1])
            put(img, (np.abs(X - kx) <= 1) & (Y == ky), c[0] * .85)
    return img


def bark(seed, colors, grooves=8):
    v = noise(seed, 16, 3) + .5 * noise(seed + 1, 32, 6) + .16 * grain(seed + 2)
    img = pal(v, colors, [.16, .38, .70, .90])
    g = rnd(seed + 3)
    for i in range(grooves):  # deep cracks that wander down the trunk
        x, y, n = int(i * N / grooves + g.integers(0, 3)), g.integers(0, N), g.integers(12, 25)
        for k in range(n):
            if k % 7 == 6:
                x += g.integers(-1, 2)
            img[(y + k) % N, x % N] = rgb(colors[0]) * .8
            img[(y + k) % N, (x + 1) % N] = rgb(colors[3])
    return img


def birch_bark(seed):
    img = pal(noise(seed, 5, 14) + .5 * grain(seed + 1), ['c3c1b8', 'd6d4cb', 'e4e3dc', 'efeee9', 'f8f7f3'], [.10, .32, .70, .90])
    g = rnd(seed + 2)
    for x, y, w, h in [(3, 3, 9, 2), (19, 6, 6, 1), (24, 12, 9, 2), (8, 15, 6, 2), (16, 20, 8, 2), (1, 22, 5, 1), (26, 27, 7, 2), (10, 28, 6, 1)]:
        for i in range(w):
            for j in range(h):
                if j == h - 1 and h > 1 and (i == 0 or i == w - 1):
                    continue
                img[(y + j) % N, (x + i) % N] = rgb('2b2a28' if g.random() < .8 else '4a4742')
        img[(y + h) % N, (np.arange(1, w - 1) + x) % N] = rgb('a9a69c')
    return img


def rings(seed, bark_img, colors, line):
    """Cut end of a log: bark round the outside, yearly rings inside."""
    img = bark_img * .92
    cx = cy = (N - 1) / 2
    ax, ay = np.abs(X - cx), np.abs(Y - cy)
    d = np.maximum(ax, ay) * .72 + np.hypot(ax, ay) * .28 + (noise(seed, 6, 6) - .5) * 1.3
    inside = np.maximum(ax, ay) < 13
    corner = (ax > 11.6) & (ay > 11.6)
    inside &= ~corner
    c = np.array([rgb(k) for k in colors])
    k = np.clip((noise(seed + 1, 9, 9) * .6 + grain(seed + 2) * .5), 0, 1)
    wood = c[np.searchsorted([.28, .58, .86], k, side='right') + 0]
    img[inside] = wood[inside]
    ring = inside & ((d % 3.1) < 1.05)
    put(img, ring, line)
    put(img, inside & (d < 1.6), line)
    rim = (np.maximum(ax, ay) < 13) & (np.maximum(ax, ay) >= 12)
    put(img, rim & inside, colors[-1])
    return img


# ---------------------------------------------------------------- leaves, with real gaps
def leaves(seed, colors, back):
    """Small leaves laid over each other from dark to light. Alpha 0 = a hole."""
    g = rnd(seed)
    img, alpha = np.zeros((N, N, 3)) + rgb(back), np.zeros((N, N))
    shapes = [  # one leaf: offsets with a shade step
        [(0, 0, 1), (1, 0, 0), (0, 1, 0), (1, 1, -1), (2, 1, -1), (1, 2, -1)],
        [(1, 0, 1), (0, 1, 0), (1, 1, 1), (2, 1, 0), (1, 2, -1)],
        [(0, 0, 1), (1, 0, 1), (2, 0, 0), (1, 1, 0), (2, 1, -1), (3, 1, -1)],
        [(1, 0, 1), (1, 1, 0), (0, 1, 1), (0, 2, 0), (1, 2, -1), (0, 3, -1)],
    ]
    for layer, count in ((0, 150), (1, 95), (2, 70), (3, 34)):
        for _ in range(count):
            x, y, s = g.integers(0, N), g.integers(0, N), shapes[g.integers(0, 4)]
            flip = g.random() < .5
            for dx, dy, k in s:
                px, py = (x + (3 - dx if flip else dx)) % N, (y + dy) % N
                img[py, px] = rgb(colors[int(np.clip(layer + 1 + k, 0, len(colors) - 1))])
                alpha[py, px] = 255
    return np.dstack([img, alpha])


def tuft(seed, colors, back):
    """The same leaves, thinning out to nothing at the rim, for the sprays that stick out."""
    t = leaves(seed, colors, back)
    d = np.hypot(X - 15.5, Y - 15.5) + (noise(seed + 9, 8, 8) - .5) * 9
    t[..., 3][d > 14.5] = 0
    t[..., 3][(d > 12) & (grain(seed + 8) < .3)] = 0
    return t


# ---------------------------------------------------------------- the 58 tiles
G = ['626466', '707274', '7f8183', '8d8f91', '9b9d9f']
DS = ['2b2c31', '393a40', '484a51', '575961', '686a73']
AN = ['6b6e6d', '7b7e7d', '898c8b', '989b9a', 'aaadab']
GR = ['6f4438', '875546', '9c6756', 'b07c69', 'c79a87']
DI = ['8d8d90', 'adadaf', 'c6c6c8', 'dcdcdd', 'f0f0f0']
DIRT = ['5a3c26', '6e4b30', '835b3b', '976c48', 'ab7f58']
GRASS = ['3c7026', '4c8630', '5d9c3a', '70b246', '88c958']
POD = ['472c12', '5c3a18', '734b20', '8b5e2a', 'a67638']
CN = ['6d0f14', '86161a', 'a01f21', 'bb2c2a', 'd64238']
WN = ['0f5a54', '14706a', '1b867d', '269d90', '3dbba6']
WOOD = {
    'oak': (['8f6f3f', 'a5834d', 'b8955b', 'c6a56a', 'd3b57c'], '6a4f2a'),
    'spruce': (['4f3720', '62462a', '735434', '83623e', '94724b'], '35240f'),
    'birch': (['b09a63', 'c2ad74', 'd2be85', 'ddcb95', 'e8d9a8'], '8c7746'),
    'jungle': (['85573e', '9b694c', 'ae7b5b', 'bf8d6c', 'cfa081'], '5f3a27'),
    'acacia': (['8f431f', 'a45228', 'b76133', 'c67141', 'd58454'], '662c10'),
    'dark': (['2c1a0c', '392312', '472d18', '553820', '65452a'], '1a0e05'),
    'crimson': (['4c2036', '5e2a45', '713555', '834265', '975378'], '321223'),
    'warped': (['1b4f50', '236364', '2d7776', '398a87', '4b9f99'], '0f3537'),
}
BARK = {
    'oak': ['3f2f1b', '524027', '665134', '7a6342', '8e7651'],
    'spruce': ['20140a', '2d1d10', '3b2817', '4a3420', '5a412a'],
    'jungle': ['3c3012', '4d3f1a', '5f4f24', '71602f', '85733c'],
    'acacia': ['4b4844', '5c5954', '6d6a64', '7e7b74', '908d85'],
    'dark': ['1d150b', '291e11', '362818', '443320', '53402a'],
    'crimson': ['3b0d17', '521320', '6a1b29', '842634', 'a3343f'],
}
stone_t = stone(10, G)
deep = layered(70, DS)
granite = speckle(20, GR, [.12, .36, .68, .89])
diorite = speckle(30, DI, [.12, .32, .58, .82])
andesite = stone(50, AN, 7, 9, .6)
dirt_t = dirt(130, DIRT, ('6d6259', '94887c'))
grass_t = turf(120, GRASS)
pod_t = nylium(150, POD)
g = rnd(151)
for _ in range(26):  # needles and bits of leaf on the podzol
    x, y = g.integers(0, N), g.integers(0, N)
    pod_t[y, x] = pod_t[y, (x + 1) % N] = rgb(['c08a40', '3a240e'][g.integers(0, 2)])
rack = netherrack(490)
cn_t, wn_t = nylium(160, CN), nylium(170, WN)
bk = {k: bark(510 + i * 10, v) for i, (k, v) in enumerate(BARK.items())}
bk['birch'] = birch_bark(530)
end = lambda k, s: rings(s, bk[k], WOOD[k][0][1:], WOOD[k][0][0])

T = {
    0: stone_t, 1: granite,
    2: polished(speckle(21, GR[1:4], [.25, .8], .3), 'cfa391', '6a3f33'),
    3: diorite, 4: polished(speckle(31, ['bcbcbf', 'cacacc', 'd6d6d8'], [.25, .8], .3), 'f6f6f6', '8c8c90'),
    5: andesite, 6: polished(stone(51, AN[1:4] + AN[3:4] + AN[3:4], 6, 8, .3), 'b8bbb9', '606362'),
    7: speckle(72, DS, [.12, .36, .70, .90]),
    8: cobble(80, DS, ('1c1d21', '27282d')),
    9: polished(layered(90, [DS[1], DS[1], DS[2], DS[2], DS[3]]), '71737d', '222327'),
    10: pal(noise(100, 4, 5) + .5 * noise(101, 9, 12) + .25 * grain(102), ['c4c5bf', 'd3d4ce', 'dfe0da', 'e9eae5', 'f4f4f0'], [.10, .32, .66, .88]),
    11: pal(noise(110, 7, 9) + .6 * grain(111), ['4b4e47', '5c6058', '6c7068', '7d8178', '90948a'], [.12, .36, .70, .90]),
    12: grass_t, 13: dirt_t, 14: dirt(140, ['4a3220', '604228', '775536', '8f6a47', 'a9835d'], ('5b534c', 'a39a8f')),
    15: pod_t, 16: cn_t, 17: wn_t,
    18: cobble(180, ['686a6b', '7a7c7d', '8b8d8e', '9c9e9f', 'b0b2b2'], ('3f4142', '515354')),
    27: pal(noise(270, 8, 8) + .35 * grain(271), ['17181a', '313235', '55575a', '7c7e81', 'a3a5a7'], [.24, .50, .74, .91]),
    28: pal(noise(280, 6, 12) * .6 + grain(281) * .7, ['cbb983', 'd7c793', 'e0d2a1', 'e8dcaf', 'f1e8c4'], [.08, .30, .72, .92]),
    29: pal(noise(290, 6, 12) * .6 + grain(291) * .7, ['a34f16', 'b35a1c', 'c06524', 'cb722f', 'd9853f'], [.08, .30, .72, .92]),
    30: cobble(300, ['68625f', '7b7572', '8d8884', '9f9a96', 'b5b0ab'], ('4b4644', '5b5653'), 49, .9, 1),
    43: end('dark', 436), 44: end('crimson', 446), 45: deep,
    46: side(dirt_t, grass_t, 460, 7, 12, '3a2616'),
    47: side(dirt_t, pod_t, 470, 6, 10, '3a2616'),
    48: side(rack, cn_t, 480, 7, 13, '2a0a0c'), 49: rack,
    50: side(rack, wn_t, 500, 7, 13, '2a0a0c'),
    51: bk['oak'], 52: bk['spruce'], 53: bk['birch'], 54: bk['jungle'], 55: bk['acacia'], 56: bk['dark'], 57: bk['crimson'],
    38: end('oak', 386), 39: end('spruce', 396), 40: end('birch', 406), 41: end('jungle', 416), 42: end('acacia', 426),
}
for i, k in enumerate(('oak', 'spruce', 'birch', 'jungle', 'acacia', 'dark', 'crimson', 'warped')):
    T[19 + i] = planks(190 + i * 7, *WOOD[k])
GOLD = ('b5761c', 'f0b429', 'ffd95a', 'fff6c2')
IRON = ('a8765a', 'd29d7c', 'e8bfa2', 'fbe6d6')
T[31], T[32] = ore(stone_t, 311, *GOLD), ore(deep, 312, *GOLD)
T[33], T[34] = ore(stone_t, 331, *IRON), ore(deep, 332, *IRON)
copper = ore(stone_t, 351, 'a4502f', 'd9774a', 'f09c6c', 'ffc9a2')
green = noise(352, 5, 5) > .58
hot = np.abs(copper - stone_t).sum(2) > 0
swap = hot & green & (copper[..., 0] > copper[..., 2] + 40)
copper[swap] = pal(grain(353), ['2f7d68', '45a184', '63c2a0'])[swap]
T[35] = copper
T[36] = ore(stone_t, 361, '17181a', '25272a', '3a3d41', '5c6066')
T[37] = ore(rack, 371, *GOLD)
OAKLEAF = ['1f4714', '2b5e1b', '3a7725', '4c9130', '62ab3e', '80c656']
VIOLET = ['33154f', '471f6b', '5f2d8a', '7a3fab', '9757c9', 'b87ae2']
T[58], T[59] = leaves(580, OAKLEAF, '16340e'), leaves(590, VIOLET, '260f3c')
T[60], T[61] = tuft(600, OAKLEAF, '16340e'), tuft(610, VIOLET, '260f3c')

atlas = np.zeros((1024, 1024, 4), np.uint8)
view = Image.new('RGBA', (10 * 136, 7 * 136), (255, 0, 255, 255))
for t, img in T.items():
    if img.shape[2] == 3:
        img = np.dstack([img, np.full((N, N), 255.)])
    img = np.clip(np.round(img), 0, 255).astype(np.uint8)
    mode = 'constant' if t in (60, 61) else 'wrap' if t in (58, 59) else 'edge'
    if mode == 'constant':
        big = np.pad(img, ((16, 16), (16, 16), (0, 0)), 'edge')
        far = np.pad(np.zeros((N, N), bool), 16, constant_values=True)
        big[far, 3] = 0
    else:
        big = np.pad(img, ((16, 16), (16, 16), (0, 0)), mode)
    big = big.repeat(2, 0).repeat(2, 1)
    atlas[t // 8 * 128:t // 8 * 128 + 128, t % 8 * 128:t % 8 * 128 + 128] = big
    v = Image.fromarray(img).resize((128, 128), 0)
    view.paste(v, (t % 10 * 136, t // 10 * 136), v)
Image.fromarray(atlas).save('assets/export/AtlasHD.png')
view.convert('RGB').save('assets/export/AtlasHD_preview.png')
assert set(range(62)) == set(T), set(range(62)) - set(T)

# eight side colours per block for chips, and the average for the colour under the texture
out = []
for b in json.load(open('assets/Blocks/Blocks.json')):
    p = sorted((tuple(int(round(min(255, max(0, c)))) for c in q) for q in T[b['side']][..., :3].reshape(-1, 3)), key=sum)
    out.append('%s="%s",' % (b['name'], ''.join('%02x%02x%02x' % p[k] for k in range(64, 1024, 128))))
open('assets/export/colors.txt', 'w').write('\n'.join(out) + '\n')
print(len(T), 'tiles,', len(out), 'blocks')

# a grey, hole-free leaf tile for the lobby's trees: each part's own colour tints it
lf = leaves(620, ['5c5c5c', '787878', '969696', 'b4b4b4', 'd2d2d2', 'f0f0f0'], '3a3a3a')[..., :3]
Image.fromarray(np.clip(lf, 0, 255).astype(np.uint8)).resize((512, 512), 0).save('assets/export/LeafGrey.png')
