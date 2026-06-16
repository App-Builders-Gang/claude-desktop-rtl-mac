#!/usr/bin/env python3
"""Compose icon master: Claude's squircle (kept fully visible) + a full-width
semi-transparent "RTL" caption bar flush with the bottom of the card.

The bar spans the full card width and its bottom edge follows the card's
rounded bottom corners (it is masked by the card silhouette), so it reads as
an integral bottom ribbon rather than a pasted sticker.

Usage: compose_icon.py BASE_PNG OUT_PNG LABEL FONT_PATH
Env (optional):
  BAR_HEIGHT   bar height in px on the 1024 master (default 210)
  BAR_ALPHA    bar background opacity 0-255 (default 140)
  BAR_RGB      bar background color "r,g,b" (default 20,18,16 — near-black)
  TEXT_RGB     label color "r,g,b" (default 255,255,255)
"""
import os
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFont

base_png, out_png, label, font_path = sys.argv[1:5]

BAR_H = int(os.environ.get("BAR_HEIGHT", "210"))
BAR_A = int(os.environ.get("BAR_ALPHA", "140"))
BAR_RGB = tuple(int(v) for v in os.environ.get("BAR_RGB", "20,18,16").split(","))
TEXT_RGB = tuple(int(v) for v in os.environ.get("TEXT_RGB", "255,255,255").split(","))

S = 1024
base = Image.open(base_png).convert("RGBA").resize((S, S), Image.LANCZOS)

# Card silhouette = the opaque region (rounded square). Used both to locate the
# card and to mask the bar so its bottom corners follow the card rounding.
mask = base.split()[3]
bbox = mask.getbbox()                      # (left, top, right, bottom)
left, _, right, bottom = bbox
bar_top = bottom - BAR_H

# 1) Full-width band rectangle across the card, then intersect with the card
#    silhouette so the sides clip to the card and the bottom corners round.
band = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(band).rectangle([left, bar_top, right, bottom],
                               fill=(*BAR_RGB, BAR_A))
band.putalpha(ImageChops.multiply(band.split()[3], mask))

# 2) A faint 1px top edge on the bar for separation from the artwork.
edge = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(edge).rectangle([left, bar_top, right, bar_top + 3],
                               fill=(255, 255, 255, 38))
edge.putalpha(ImageChops.multiply(edge.split()[3], mask))

# 3) Label, centered in the bar. Shrink to fit the card width if needed.
maxw = (right - left) - 80
font = None
for size in (132, 124, 116, 108, 100):
    try:
        f = ImageFont.truetype(font_path, size)
    except OSError:
        f = ImageFont.load_default()
    bb = f.getbbox(label)
    if (bb[2] - bb[0]) <= maxw:
        font = f
        break
font = font or f

text_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
td = ImageDraw.Draw(text_layer)
bb = font.getbbox(label)
tw, th = bb[2] - bb[0], bb[3] - bb[1]
cx = (left + right) / 2
cy = (bar_top + bottom) / 2
td.text((cx - tw / 2 - bb[0], cy - th / 2 - bb[1]), label,
        font=font, fill=(*TEXT_RGB, 255))

# 4) Stack: base → bar → top edge → label.
out = Image.alpha_composite(base, band)
out = Image.alpha_composite(out, edge)
out = Image.alpha_composite(out, text_layer)
out.save(out_png)
