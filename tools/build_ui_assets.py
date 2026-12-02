"""Dragon Warrior II : Betrayal — ink cutscenes, item/power icons, bullet sprites.
Run after tools/build_assets.py:  python3 tools/build_ui_assets.py
"""
import math, colorsys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import importlib.util, sys
spec = importlib.util.spec_from_file_location("ba", "tools/build_assets.py")
ba = importlib.util.module_from_spec(spec); spec.loader.exec_module(ba)
RAW, OUT = "art/raw/", "game/"

def ink_palette(img):
    """Force strict black / white / blood-red: desaturate everything that is not red,
    crush blacks, push whites; keep reds as one saturated blood hue."""
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    mx, mn = a.max(-1), a.min(-1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-5), 0)
    redness = np.clip((r - np.maximum(g, b)) * 3.0, 0, 1) * np.clip(sat * 1.6, 0, 1)
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    # high-contrast S-curve: crush shadows, blow highlights
    l2 = np.clip((lum - 0.12) / 0.70, 0, 1)
    l2 = l2 * l2 * (3 - 2 * l2)
    gray = np.dstack([l2, l2, l2])
    rv = np.clip(mx * 1.15, 0, 1)
    red = np.dstack([0.15 + 0.75 * rv, 0.02 * rv, 0.04 * rv])
    w = redness[..., None]
    out = gray * (1 - w) + red * w
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8), "RGB")

def grid_cells(path, cols, rows, size):
    src = ba.key_green(Image.open(path))
    cw, ch = src.width // cols, src.height // rows
    out = []
    for r in range(rows):
        for c in range(cols):
            cell = ba.crop_alpha(src.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)), pad=2)
            cell = ba.fit(cell, size, size)
            sq = Image.new("RGBA", (size, size))
            sq.alpha_composite(cell, ((size - cell.width) // 2, (size - cell.height) // 2))
            out.append(sq)
    return out

def glow_sprite(w, h, draw_fn, blur=4):
    """Draw shapes at 3x, add a soft outer glow, return RGBA sprite (facing right)."""
    S = 3
    base = Image.new("RGBA", (w * S, h * S))
    draw_fn(ImageDraw.Draw(base), S)
    glow = base.filter(ImageFilter.GaussianBlur(blur * S))
    ga = np.asarray(glow).astype(np.float32); ga[..., 3] *= 0.9
    out = Image.fromarray(ga.astype(np.uint8), "RGBA")
    out.alpha_composite(base)
    return out.resize((w, h), Image.LANCZOS)

def bullets():
    ink = (12, 8, 10, 255)
    def basic(d, S):   # iron bolt: dark shaft, white-hot tip, red edge
        d.polygon([(4*S, 9*S), (34*S, 5*S), (46*S, 9*S), (34*S, 13*S)], fill=(150, 10, 18, 255))
        d.polygon([(10*S, 9*S), (34*S, 6.5*S), (43*S, 9*S), (34*S, 11.5*S)], fill=(245, 238, 225, 255))
    def bone(d, S):    # jagged bone splinter
        d.polygon([(2*S, 8*S), (14*S, 4*S), (24*S, 6*S), (36*S, 8*S), (24*S, 10.5*S), (14*S, 12*S)], fill=ink)
        d.polygon([(5*S, 8*S), (15*S, 5.5*S), (24*S, 7*S), (33*S, 8*S), (24*S, 9.5*S), (15*S, 10.5*S)], fill=(238, 228, 200, 255))
    def frost(d, S):   # crystal lance
        d.polygon([(2*S, 9*S), (40*S, 4*S), (58*S, 9*S), (40*S, 14*S)], fill=(40, 120, 200, 255))
        d.polygon([(12*S, 9*S), (42*S, 6.5*S), (55*S, 9*S), (42*S, 11.5*S)], fill=(230, 248, 255, 255))
    def flame(d, S):   # flame puff
        d.ellipse((2*S, 2*S, 30*S, 30*S), fill=(200, 40, 10, 255))
        d.ellipse((7*S, 7*S, 25*S, 25*S), fill=(255, 150, 40, 255))
        d.ellipse((11*S, 11*S, 21*S, 21*S), fill=(255, 240, 190, 255))
    def wisp(d, S):    # soul wisp: skull-ish orb with tail
        d.polygon([(2*S, 12*S), (16*S, 6*S), (16*S, 18*S)], fill=(40, 170, 140, 200))
        d.ellipse((10*S, 2*S, 30*S, 22*S), fill=(60, 230, 190, 255))
        d.ellipse((15*S, 7*S, 27*S, 17*S), fill=(235, 255, 248, 255))
        d.ellipse((18*S, 9*S, 21*S, 12*S), fill=ink); d.ellipse((23*S, 9*S, 26*S, 12*S), fill=ink)
    def helper(d, S):  # helper dragon spit: small blue fire dart
        d.polygon([(2*S, 7*S), (18*S, 2*S), (28*S, 7*S), (18*S, 12*S)], fill=(40, 90, 230, 255))
        d.polygon([(8*S, 7*S), (19*S, 4.5*S), (25*S, 7*S), (19*S, 9.5*S)], fill=(220, 235, 255, 255))
    def orb(d, S):     # enemy shot: white core, grey ring (modulated by colour in-game), black outline
        d.ellipse((1*S, 1*S, 31*S, 31*S), fill=(20, 10, 12, 255))
        d.ellipse((4*S, 4*S, 28*S, 28*S), fill=(200, 200, 200, 255))
        d.ellipse((10*S, 10*S, 22*S, 22*S), fill=(255, 255, 255, 255))
    specs = {"b_basic": (48, 18, basic, 3), "b_bone": (38, 16, bone, 2), "b_frost": (60, 18, frost, 4),
             "b_flame": (32, 32, flame, 5), "b_wisp": (32, 24, wisp, 4), "b_helper": (30, 14, helper, 3),
             "b_orb": (32, 32, orb, 1)}
    for name, (w, h, fn, bl) in specs.items():
        im = glow_sprite(w, h, fn, bl)
        im.save(OUT + f"fx/{name}.png")
        print("wrote fx/%s.png" % name, im.size)

if __name__ == "__main__":
    for i in range(1, 9):
        im = Image.open(RAW + f"cut{i:02d}.jpg").convert("RGB").resize((1280, 720), Image.LANCZOS)
        ink_palette(im).save(OUT + f"cutscenes/cut{i:02d}.webp", "WEBP", quality=84, method=6)
        print("wrote cutscenes/cut%02d.webp" % i)
    names = ["bone", "frost", "flame", "wisp", "thunder", "helper"]
    for n, im in zip(names, grid_cells(RAW + "items_sheet.jpg", 3, 2, 96)):
        im.save(OUT + f"items/item_{n}.png"); print("wrote items/item_%s.png" % n)
    for n, im in zip(["aegis", "rift", "roar", "rage"], grid_cells(RAW + "powers_sheet.jpg", 4, 1, 72)):
        im.save(OUT + f"ui/icons/pw_{n}.png"); print("wrote ui/icons/pw_%s.png" % n)
    bullets()
