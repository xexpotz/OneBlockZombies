# Same 58 tiles, same pixels, more room: 1024 x 1024, 64 px per tile (4 px per pixel), 32 px of repeated edge.
from PIL import Image
src = Image.open('assets/Blocks/Atlas.png').convert('RGB')
out = Image.new('RGB', (1024, 1024))
for t in range(60):
    x0, y0 = t % 10 * 100 + 10, t // 10 * 100 + 10
    tile = Image.new('RGB', (16, 16))
    for j in range(16):
        for i in range(16): tile.putpixel((i, j), src.getpixel((x0 + i*5 + 2, y0 + j*5 + 2)))
    big = Image.new('RGB', (32, 32))
    for j in range(32):
        for i in range(32): big.putpixel((i, j), tile.getpixel((min(max(i-8,0),15), min(max(j-8,0),15))))
    out.paste(big.resize((128, 128), 0), (t % 8 * 128, t // 8 * 128))
out.save('assets/export/AtlasWide.png')
