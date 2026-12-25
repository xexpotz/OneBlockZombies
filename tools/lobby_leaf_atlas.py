# Grey copy of the see-through leaf tiles (58 full, 60 spray), so the lobby trees can be tinted any colour.
import numpy as np
from PIL import Image
a = np.array(Image.open('assets/export/AtlasHD.png')).astype(float)
out = np.zeros_like(a)
for t in (58, 60):
    s = np.s_[t // 8 * 128:t // 8 * 128 + 128, t % 8 * 128:t % 8 * 128 + 128]
    q = a[s]
    lum = q[..., :3] @ [.3, .59, .11]
    lo, hi = lum.min(), lum.max()
    g = 90 + (lum - lo) / (hi - lo) * 165          # dark leaves 90, bright 255
    out[s] = np.dstack([g, g, g, q[..., 3]])
    print(t, (q[..., 3] == 0).mean())
Image.fromarray(out.round().astype(np.uint8)).save('assets/export/LeafGreyCut.png')
