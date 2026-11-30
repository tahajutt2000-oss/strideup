"""Generates StrideUp icons and the Play Store feature graphic with Pillow.

Usage: python3 make_assets.py <output_root>
Creates:
  assets/icon.png            1024x1024 launcher icon (full bleed)
  assets/icon_fg.png         1024x1024 adaptive-icon foreground (transparent)
  store_assets/play_icon_512.png
  store_assets/feature_graphic_1024x500.png
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

BG = (13, 14, 18)
SURFACE = (31, 34, 43)
LIME = (200, 255, 62)
TEAL = (56, 225, 198)
WHITE = (255, 255, 255)
MUTED = (141, 147, 163)

SS = 4  # supersampling factor


def font(size, bold=True):
    names = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
        "DejaVuSans-Bold.ttf",
    ]
    if not bold:
        names = [
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
            "DejaVuSans.ttf",
        ]
    for n in names:
        try:
            return ImageFont.truetype(n, size)
        except Exception:
            continue
    return ImageFont.load_default()


def mark(draw, cx, cy, r, stroke):
    """Progress ring + double chevron (the 'stride up' mark)."""
    stroke = int(stroke)
    box = [cx - r, cy - r, cx + r, cy + r]
    draw.ellipse(box, outline=SURFACE, width=stroke)
    draw.arc(box, start=-90, end=200, fill=LIME, width=stroke)
    # round caps
    for ang in (-90, 200):
        a = math.radians(ang)
        rr = r - stroke / 2
        px, py = cx + rr * math.cos(a) - stroke / 2, cy + rr * math.sin(a) - stroke / 2
        px2 = px + stroke
        py2 = py + stroke
        draw.ellipse([px, py, px2, py2], fill=LIME)
    # double chevron pointing up
    w = r * 0.48
    h = r * 0.30
    t = stroke * 0.62
    for dy, col in ((r * 0.12, LIME), (-r * 0.30, TEAL)):
        pts = [(cx - w, cy + dy + h), (cx, cy + dy), (cx + w, cy + dy + h)]
        draw.line(pts, fill=col, width=int(t), joint="curve")
        for p in (pts[0], pts[2]):
            draw.ellipse([p[0] - t / 2, p[1] - t / 2, p[0] + t / 2, p[1] + t / 2], fill=col)


def icon_full(size):
    s = size * SS
    img = Image.new("RGB", (s, s), BG)
    d = ImageDraw.Draw(img)
    mark(d, s / 2, s / 2, s * 0.30, s * 0.07)
    return img.resize((size, size), Image.LANCZOS)


def icon_fg(size):
    s = size * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # adaptive icons keep content inside the central 66%
    mark(d, s / 2, s / 2, s * 0.24, s * 0.055)
    return img.resize((size, size), Image.LANCZOS)


def feature(w=1024, h=500):
    s = SS
    img = Image.new("RGB", (w * s, h * s), BG)
    d = ImageDraw.Draw(img)
    # soft glow blobs
    glow = Image.new("RGB", img.size, BG)
    gd = ImageDraw.Draw(glow)
    gd.ellipse([-200 * s, 150 * s, 450 * s, 700 * s], fill=(28, 40, 20))
    gd.ellipse([700 * s, -250 * s, 1250 * s, 250 * s], fill=(14, 38, 38))
    img = Image.blend(img, glow, 0.9)
    d = ImageDraw.Draw(img)
    mark(d, 235 * s, 250 * s, 135 * s, 30 * s)
    d.text((430 * s, 150 * s), "StrideUp", font=font(96 * s), fill=WHITE)
    d.text((434 * s, 270 * s), "Run. Train. Level up.", font=font(40 * s, False), fill=LIME)
    d.text((434 * s, 335 * s), "GPS tracking  ·  Plans  ·  Workouts",
           font=font(26 * s, False), fill=MUTED)
    return img.resize((w, h), Image.LANCZOS)


def main(root):
    os.makedirs(os.path.join(root, "assets"), exist_ok=True)
    os.makedirs(os.path.join(root, "store_assets"), exist_ok=True)
    icon_full(1024).save(os.path.join(root, "assets", "icon.png"))
    icon_fg(1024).save(os.path.join(root, "assets", "icon_fg.png"))
    icon_full(512).save(os.path.join(root, "store_assets", "play_icon_512.png"))
    feature().save(os.path.join(root, "store_assets", "feature_graphic_1024x500.png"))
    print("assets written to", root)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ".")
