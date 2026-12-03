"""Une los cuadros de una carpeta (art/Decorations/Waterfalls/N o Waterfalls2/N) en una tira horizontal para WaterfallAnim.
Uso: python3 tools/make_waterfall_sheet.py art/Decorations/Waterfalls/1 art/Decorations/waterfall_tile_blue.png"""
import os
import re
import sys
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
key = lambda x: int(re.findall(r"\d+", x)[-1])
files = sorted([f for f in os.listdir(src) if f.endswith(".png")], key=key)
ims = [Image.open(os.path.join(src, f)).convert("RGBA") for f in files]
w, h = ims[0].size
sheet = Image.new("RGBA", (w * len(ims), h), (0, 0, 0, 0))
for i, im in enumerate(ims):
    sheet.paste(im, (i * w, 0))
sheet.save(out)
print(out, sheet.size, len(ims), "cuadros de", w, "x", h)
