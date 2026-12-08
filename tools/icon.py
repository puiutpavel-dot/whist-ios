#!/usr/bin/env python3
"""Desenează iconița aplicației (1024 × 1024, fără transparență): un zid de cărămizi numerotate pe gazon
și o minge care urcă spre el. Rulare: python3 tools/icon.py"""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

S = 1024
SS = 2  # desenăm la dublu și micșorăm, pentru margini netede
W = S * SS


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def font(size):
    for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
                 "/System/Library/Fonts/Supplemental/Arial Bold.ttf"):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


img = Image.new("RGB", (W, W))
d = ImageDraw.Draw(img)
top, bottom = (30, 150, 96), (6, 28, 38)
for y in range(W):
    d.line([(0, y), (W, y)], fill=lerp(top, bottom, (y / W) ** 0.9))
# dungi de gazon, discrete
for i in range(0, 8, 2):
    band = Image.new("RGBA", (W, W // 8), (255, 255, 255, 12))
    img.paste(band, (0, i * W // 8), band)

# zidul: trei rânduri de cărămizi, cu câteva locuri deja sparte
colors = [(34, 184, 158), (61, 140, 235), (143, 102, 237), (237, 84, 115)]
rows = [[9, 14, 0, 12], [6, 0, 11, 8], [0, 4, 7, 0]]
cell, gap = 190 * SS, 22 * SS
left = (W - (4 * cell + 3 * gap)) // 2
y0 = 92 * SS
f = font(88 * SS)
for r, row in enumerate(rows):
    for c, hp in enumerate(row):
        if hp == 0:
            continue
        x, y = left + c * (cell + gap), y0 + r * (cell + gap)
        col = colors[min(3, hp * 4 // 15)]
        shadow = Image.new("RGBA", (cell + 60, cell + 60), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).rounded_rectangle([30, 40, cell + 30, cell + 40], radius=44 * SS, fill=(0, 0, 0, 90))
        shadow = shadow.filter(ImageFilter.GaussianBlur(16))
        img.paste(shadow, (x - 30, y - 30), shadow)
        d.rounded_rectangle([x, y, x + cell, y + cell], radius=44 * SS, fill=col)
        d.rounded_rectangle([x, y, x + cell, y + cell // 2], radius=44 * SS, fill=lerp(col, (255, 255, 255), 0.10))
        d.rounded_rectangle([x, y + cell // 4, x + cell, y + cell], radius=44 * SS, fill=col)
        text = str(hp)
        box = d.textbbox((0, 0), text, font=f)
        d.text((x + (cell - (box[2] - box[0])) / 2 - box[0], y + (cell - (box[3] - box[1])) / 2 - box[1]), text, font=f, fill="white")

# drumul mingii: puncte din ce în ce mai mari, spre locul gol din rândul de jos
ball = (330 * SS, 870 * SS)
target = (left + 3 * (cell + gap) + cell // 2, y0 + 2 * (cell + gap) + cell // 2)
for i in range(1, 6):
    t = i / 6
    px, py = ball[0] + (target[0] - ball[0]) * t, ball[1] + (target[1] - ball[1]) * t
    rr = (10 + 3 * i) * SS
    d.ellipse([px - rr, py - rr, px + rr, py + rr], fill=(255, 255, 255))
# mingea
R = 96 * SS
glow = Image.new("RGBA", (R * 4, R * 4), (0, 0, 0, 0))
ImageDraw.Draw(glow).ellipse([R, R + 20, R * 3, R * 3 + 20], fill=(0, 0, 0, 120))
glow = glow.filter(ImageFilter.GaussianBlur(26))
img.paste(glow, (ball[0] - R * 2, ball[1] - R * 2), glow)
d.ellipse([ball[0] - R, ball[1] - R, ball[0] + R, ball[1] + R], fill="white")
k = int(R * 0.42)
d.regular_polygon((ball[0], ball[1], k), 5, rotation=0, fill=(22, 26, 30))
for a in range(5):
    import math
    ang = math.radians(90 + a * 72)
    x1, y1 = ball[0] + math.cos(ang) * k, ball[1] - math.sin(ang) * k
    x2, y2 = ball[0] + math.cos(ang) * R * 0.93, ball[1] - math.sin(ang) * R * 0.93
    d.line([x1, y1, x2, y2], fill=(22, 26, 30), width=7 * SS)

out = img.resize((S, S), Image.LANCZOS)
dest = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Sources", "Assets.xcassets", "AppIcon.appiconset", "icon.png")
out.save(dest, "PNG")
print("iconiță:", os.path.normpath(dest), out.size, out.mode)
