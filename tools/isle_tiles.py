# The HD atlas plus two new tiles in its last free cells: 62 mushroom cap, 63 crypt bricks.
import re, sys
import numpy as np
from PIL import Image
src = open('tools/hd_tiles.py').read()
exec(src[:src.index('\nT = {')])
def tile(img):
    big = np.pad(np.dstack([img, np.full((N, N), 255.)]).round().clip(0, 255).astype(np.uint8), ((16, 16), (16, 16), (0, 0)), 'edge'); return big.repeat(2, 0).repeat(2, 1)
cap = pal(noise(620, 5, 5)+.5*noise(621, 11, 11)+.25*grain(622), ['8e1717', 'a81f1c', 'c22a22', 'd63a2c', 'e65440'], [.1, .34, .7, .9])
for cx, cy, r in ((8, 9, 4.3), (24, 6, 2.6), (22, 22, 5), (6, 26, 2.7)):
    d = np.hypot(X-cx, Y-cy); put(cap, d < r+1, '7d1414'); put(cap, d < r, 'e9dcc0'); put(cap, np.hypot(X-cx+.8, Y-cy+.8) < r-1.4, 'fff6e2')
C5 = ['2b2140', '382b55', '45356a', '54427f', '665396']
br = pal(noise(630, 6, 10)+.5*grain(631), C5, [.12, .36, .7, .9])
for row in range(4):
    y0 = row*8; off = 0 if row % 2 else 8
    for c in range(-1, 3):
        x0 = c*16+off; m = (X >= x0) & (X < x0+16) & (Y >= y0) & (Y < y0+8)
        if not m.any(): continue
        br[m] = br[m]*(1+rnd(row*7+c+9).uniform(-.12, .12))
        put(br, m & ((Y == y0) | (X == x0)), '7a66ab'); put(br, m & ((Y == y0+7) | (X == x0+15)), '161022'); put(br, m & ((Y == y0+6) & (X > x0) & (X < x0+15)), '2b2140')
a = np.array(Image.open('assets/export/AtlasHD.png').convert('RGBA'))
for t, im in ((62, cap), (63, br)): a[t//8*128:t//8*128+128, t % 8*128:t % 8*128+128] = tile(im)
Image.fromarray(a).save('assets/islands/AtlasIsles.png')
