# 8 colours from each block's side tile, for the chips that fly off when it breaks.
from PIL import Image
import json
im = Image.open('assets/Blocks/Atlas.png').convert('RGB')
out = []
for b in json.load(open('assets/Blocks/Blocks.json')):
    t = b['side']; x0, y0 = t % 10 * 100 + 10, t // 10 * 100 + 10
    px = [im.getpixel((x0 + i * 5 + 2, y0 + j * 5 + 2)) for j in range(16) for i in range(16)]
    px.sort(key=sum)
    out.append('%s="%s"' % (b['name'], ''.join('%02x%02x%02x' % px[k] for k in range(16, 256, 32))))
print(',\n'.join(out))
# are the 16x16 pixels crisp in the atlas itself?
n = bad = 0
for t in range(58):
    x0, y0 = t % 10 * 100 + 10, t // 10 * 100 + 10
    for j in range(16):
        for i in range(16):
            c = {im.getpixel((x0 + i*5 + a, y0 + j*5 + d)) for a in range(5) for d in range(5)}
            n += 1; bad += len(c) > 1
print('pixels', n, 'not crisp', bad)
