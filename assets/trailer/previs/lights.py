"""The strip to choose the light: D3, D9, D10 and D12 by day and by night. py -X utf8 assets/trailer/previs/lights.py <out.png>"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

STILLS = Path("D:/desa-studio-trabajo/tanda1/v2/previs/stills")
W, H, GAP = 640, 360, 14
sheet = Image.new("RGB", (4 * W + 5 * GAP, 2 * (H + 50) + GAP), "#191b1f")
pen, letters = ImageDraw.Draw(sheet), ImageFont.truetype("seguibl.ttf", 30)
for row, (light, mark) in enumerate((("De día", ""), ("De noche", "n"))):
    y = GAP + row * (H + 50)
    pen.text((GAP, y), light, font=letters, fill="#ffd23a" if row == 0 else "#a9b4ff")
    for column, (shot, pose) in enumerate((("D3", 0), ("D9", 0), ("D10", 0), ("D12", 1))):
        sheet.paste(Image.open(STILLS / f"{shot}{mark}-{pose}.png").convert("RGB").resize((W, H)), (GAP + column * (W + GAP), y + 44))
sheet.save(sys.argv[1])
