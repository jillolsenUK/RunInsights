"""Rasterise the TTFs into Connect IQ bitmap fonts, one set per screen size.

Usage: python3 tools/make_fonts.py   (needs Pillow)
Glyph cells are trimmed to cap height so TEXT_JUSTIFY_VCENTER centres exactly.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TTF = os.path.join(ROOT, "tools", "fonts")
SIZES = [218, 240, 260, 280, 360, 390, 416, 454, 466]
NUM = "0123456789:.-"
TXT = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789:.- "
# id: (typeface, cap height as a fraction of the screen, characters)
FONTS = {
    "Huge": ("SairaExtraCondensed-Bold.ttf", 0.222, NUM),
    "Big": ("SairaExtraCondensed-Bold.ttf", 0.165, NUM),
    "Large": ("SairaExtraCondensed-Bold.ttf", 0.108, NUM),
    "Medium": ("SairaExtraCondensed-Bold.ttf", 0.088, NUM),
    "Clock": ("Rajdhani-Bold.ttf", 0.055, NUM),
    "Label": ("Rajdhani-Bold.ttf", 0.040, TXT),
}


def cap(font):
    box = font.getbbox("H", anchor="ls")
    return box[3] - box[1]


def fit(path, target):
    size = 4
    while cap(ImageFont.truetype(path, size + 1)) <= target:
        size += 1
    return ImageFont.truetype(path, size)


def build(out, name, ttf, target, chars):
    font = fit(os.path.join(TTF, ttf), target)
    pad = 2  # room for round glyphs that overshoot the cap height / baseline
    height = cap(font) + 2 * pad
    glyphs, x = [], 0
    for c in chars:
        l, _, r, _ = font.getbbox(c, anchor="ls")
        glyphs.append((c, x, max(r - l, 1), l, round(font.getlength(c))))
        x += max(r - l, 1) + 2
    img = Image.new("L", (x, height), 0)
    draw = ImageDraw.Draw(img)
    for c, gx, _, left, _ in glyphs:
        draw.text((gx - left, height - pad), c, font=font, fill=255, anchor="ls")
    img.save(os.path.join(out, name + ".png"))
    with open(os.path.join(out, name + ".fnt"), "w") as f:
        f.write(f'info face="{name}" size={height} bold=0 italic=0 charset="" unicode=1 '
                'stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=2,2 outline=0\n')
        f.write(f"common lineHeight={height} base={height - pad} scaleW={x} scaleH={height} pages=1 packed=0\n")
        f.write(f'page id=0 file="{name}.png"\nchars count={len(glyphs)}\n')
        for c, gx, w, left, adv in glyphs:
            f.write(f"char id={ord(c)} x={gx} y=0 width={w} height={height} "
                    f"xoffset={left} yoffset=0 xadvance={adv} page=0 chnl=15\n")


for s in SIZES:
    out = os.path.join(ROOT, f"resources-round-{s}x{s}", "fonts")
    os.makedirs(out, exist_ok=True)
    for name, (ttf, frac, chars) in FONTS.items():
        build(out, name, ttf, round(s * frac), chars)
    with open(os.path.join(out, "fonts.xml"), "w") as f:
        f.write("<fonts>\n" + "".join(
            f'    <font id="{n}" filename="{n}.fnt" antialias="true"/>\n' for n in FONTS) + "</fonts>\n")

icon = Image.new("RGBA", (320, 320), (0, 0, 0, 0))
d = ImageDraw.Draw(icon)
d.ellipse((4, 4, 316, 316), fill="black")
for i, c in enumerate(["#e0302a", "#f08a10", "#2fbf5b", "#1e90ff", "#8a4fd0"]):
    d.arc((22, 22, 298, 298), 150 + i * 48, 150 + i * 48 + 42, fill=c, width=30)
f = ImageFont.truetype(os.path.join(TTF, "SairaExtraCondensed-Bold.ttf"), 150)
d.text((160, 165), "5K", font=f, fill="white", anchor="mm")
for folder, px in (("resources", 40), ("resources-fenix847mm", 65)):
    icon.resize((px, px), Image.LANCZOS).save(os.path.join(ROOT, folder, "drawables", "launcher_icon.png"))
