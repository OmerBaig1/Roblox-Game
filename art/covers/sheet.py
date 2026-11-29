"""Contact sheets for reviewing painted covers: python sheet.py COVERS_DIR OUT_PREFIX  (40 per sheet, titled)."""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

from briefs import B
from paint import slug

src, out = sys.argv[1], sys.argv[2]
names = [n for n in B if os.path.exists(os.path.join(src, slug(n) + ".png"))]
TW, TH, COLS = 192, 234, 8
font = ImageFont.truetype("arialbd.ttf", 14)
for page in range(0, len(names), 40):
    chunk = names[page:page + 40]
    rows = (len(chunk) + COLS - 1) // COLS
    sheet = Image.new("RGB", (COLS * TW, rows * (TH + 20)), (20, 20, 24))
    d = ImageDraw.Draw(sheet)
    for i, n in enumerate(chunk):
        x, y = (i % COLS) * TW, (i // COLS) * (TH + 20)
        sheet.paste(Image.open(os.path.join(src, slug(n) + ".png")).resize((TW - 4, TH - 4)), (x + 2, y + 2))
        d.text((x + 4, y + TH + 2), f"{page + i + 1} {n}"[:26], fill=(255, 255, 255), font=font)
    sheet.save(f"{out}_{page // 40 + 1}.jpg", quality=82)
print(len(names))
