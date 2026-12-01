"""Dragon Warrior II : Betrayal (codeG01) asset pipeline: art/raw (AI generated, green screen) -> game/ (Godot).
- chroma key + despill, crop, resize
- 8-frame sprite sheets (player & helper from generated sheets, enemies procedural)
- 8-frame blood explosion (procedural)
- seamless 2560x720 parallax layers
Run: pip install pillow numpy && python3 tools/build_assets.py
"""
import math, random
import numpy as np
from PIL import Image, ImageFilter, ImageDraw

RAW, OUT = "art/raw/", "game/"
random.seed(7)

def key_green(img, soft=40.0):
    im = np.asarray(img.convert("RGB")).astype(np.float32)
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    excess = g - np.maximum(r, b)
    border = np.concatenate([excess[0], excess[-1], excess[:, 0], excess[:, -1]])
    ref = np.median(border)
    lo, hi = ref * 0.35, ref * 0.35 + soft
    alpha = np.clip((hi - excess) / (hi - lo), 0, 1)
    g2 = np.minimum(g, np.maximum(r, b))
    out = Image.fromarray(np.dstack([r, g2, b, alpha * 255]).astype(np.uint8), "RGBA")
    a = out.getchannel("A").filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.6))
    out.putalpha(a)
    return out

def bbox(img, thr=24):
    return img.getchannel("A").point(lambda v: 255 if v > thr else 0).getbbox()

def crop_alpha(img, pad=6):
    x0, y0, x1, y1 = bbox(img)
    return img.crop((max(0, x0 - pad), max(0, y0 - pad), min(img.width, x1 + pad), min(img.height, y1 + pad)))

def fit(img, max_w, max_h):
    s = min(max_w / img.width, max_h / img.height, 1.0)
    return img.resize((max(1, int(img.width * s)), max(1, int(img.height * s))), Image.LANCZOS)

def save(img, path, q=85):
    img.save(OUT + path, "WEBP", quality=q, method=6)
    print("wrote", path, img.size)

def seamless(img):
    w, h = img.size
    out = Image.new(img.mode, (w * 2, h))
    out.paste(img, (0, 0)); out.paste(img.transpose(Image.FLIP_LEFT_RIGHT), (w, 0))
    return out

# ---------------------------------------------------------------- sheets
def sheet_from_grid(path, cols, rows, frame_w, frame_h, order_by_wing=True):
    """Slice a generated grid sheet, key it, align frames on the body
    (lower part of the alpha), order them into a smooth wing cycle,
    return one horizontal 8-frame strip."""
    src = key_green(Image.open(path))
    cw, ch = src.width // cols, src.height // rows
    cells = []
    for r in range(rows):
        for c in range(cols):
            cell = src.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))
            bb = bbox(cell)
            if not bb: continue
            # body anchor = bbox of the lower 45% of the figure (legs/torso, no wings)
            x0, y0, x1, y1 = bb
            low = cell.crop((0, int(y0 + (y1 - y0) * 0.55), cw, y1))
            lb = bbox(low) or (x0, 0, x1, 1)
            anchor = ((lb[0] + lb[2]) / 2, y0 + (y1 - y0) * 0.55 + lb[3])
            cells.append((y0, cell, anchor))
    # wing cycle: highest wing -> lowest -> back up
    s = sorted(cells, key=lambda t: t[0])
    if order_by_wing and len(s) == 8:
        s = [s[i] for i in (0, 2, 4, 6, 7, 5, 3, 1)]
    # common canvas big enough for every aligned frame
    canvas_w, canvas_h = int(cw * 1.1), int(ch * 1.1)
    frames = []
    for _, cell, (ax, ay) in s:
        f = Image.new("RGBA", (canvas_w, canvas_h))
        f.alpha_composite(cell, (int(canvas_w * 0.5 - ax), int(canvas_h * 0.85 - ay)))
        frames.append(f)
    # crop all frames to the union bbox so they stay aligned
    ub = [min(bbox(f)[0] for f in frames), min(bbox(f)[1] for f in frames),
          max(bbox(f)[2] for f in frames), max(bbox(f)[3] for f in frames)]
    frames = [fit(f.crop(ub), frame_w, frame_h) for f in frames]
    fw, fh = frames[0].size
    strip = Image.new("RGBA", (fw * 8, fh))
    for i, f in enumerate(frames[:8]):
        strip.alpha_composite(f, (i * fw, 0))
    return strip

def procedural_loop(img, frame_max, n=8, squash=0.07, rot=4.0):
    """8-frame idle/fly loop from a single sprite: squash & stretch + sway."""
    base = fit(crop_alpha(img), frame_max, frame_max)
    W, H = int(base.width * 1.2), int(base.height * 1.2)
    strip = Image.new("RGBA", (W * n, H))
    for i in range(n):
        t = i / n * math.tau
        sx, sy = 1 + squash * math.sin(t), 1 - squash * math.sin(t)
        f = base.resize((int(base.width * sx), int(base.height * sy)), Image.LANCZOS)
        f = f.rotate(rot * math.sin(t + 1.0), resample=Image.BICUBIC, expand=True)
        strip.alpha_composite(f, (i * W + (W - f.width) // 2, (H - f.height) // 2))
    return strip

def blood_explosion(size=256, n=8):
    """Procedural blood burst: core splat, flying droplets, spray streaks."""
    strip = Image.new("RGBA", (size * n, size))
    c = size / 2
    drops = [(random.uniform(0, math.tau), random.uniform(0.35, 1.0), random.uniform(3, 11)) for _ in range(46)]
    blobs = [(random.uniform(0, math.tau), random.uniform(0.05, 0.3), random.uniform(14, 30)) for _ in range(12)]
    for i in range(n):
        t = (i + 1) / n
        f = Image.new("RGBA", (size, size))
        d = ImageDraw.Draw(f)
        fade = int(255 * (1 - max(0, t - 0.55) / 0.45))
        dark = (90, 0, 8, fade); mid = (170, 8, 20, fade); hot = (235, 40, 40, int(fade * (1 - t)))
        # core splat grows then thins
        for ang, rr, rad in blobs:
            rr2 = rr * size * 0.45 * (0.3 + t)
            x, y = c + math.cos(ang) * rr2, c + math.sin(ang) * rr2
            rad2 = rad * (1.4 - t * 0.7)
            d.ellipse((x - rad2, y - rad2, x + rad2, y + rad2), fill=dark)
        cr = size * 0.16 * (1.2 - t * 0.6)
        d.ellipse((c - cr, c - cr, c + cr, c + cr), fill=mid)
        d.ellipse((c - cr * .5, c - cr * .5, c + cr * .5, c + cr * .5), fill=hot)
        # droplets fly out with a little gravity, leaving streaks
        for ang, sp, rad in drops:
            dist = sp * size * 0.46 * min(1, t * 1.3)
            x = c + math.cos(ang) * dist
            y = c + math.sin(ang) * dist + (t ** 2) * 30 * sp
            rad2 = rad * (1 - t * 0.5)
            px = c + math.cos(ang) * dist * 0.75; py = c + math.sin(ang) * dist * 0.75
            d.line((px, py, x, y), fill=mid, width=max(1, int(rad2 * 0.6)))
            d.ellipse((x - rad2, y - rad2, x + rad2, y + rad2), fill=mid if sp > .6 else dark)
        f = f.filter(ImageFilter.GaussianBlur(0.8))
        strip.alpha_composite(f, (i * size, 0))
    return strip

def tint(img, k, t=(1, 1, 1)):
    a = np.asarray(img.convert("RGBA")).astype(np.float32)
    a[..., :3] *= np.array(t, np.float32) * k
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")

def fade_x(img, f=90):
    a = np.asarray(img.getchannel("A")).astype(np.float32)
    ramp = np.ones(img.width, np.float32)
    ramp[:f] = np.linspace(0, 1, f); ramp[-f:] = np.linspace(1, 0, f)
    img.putalpha(Image.fromarray((a * ramp[None, :]).astype(np.uint8)))
    return img

def spaced_strip(img, cuts, positions, width=2560):
    strip = Image.new("RGBA", (width, img.height), (0, 0, 0, 0))
    for (x0, x1), px in zip(cuts, positions):
        strip.alpha_composite(fade_x(img.crop((x0, 0, x1, img.height))), (px, 0))
    return strip

def mute(img, k=0.72, sat=0.75):
    """Lower contrast/saturation for far layers so sprites & bullets read."""
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    g = a.mean(axis=2, keepdims=True)
    a = (g + (a - g) * sat) * k
    m = a.mean(); a = m + (a - m) * 0.8
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")

def breathe(strip, n=8, amp=6, sq=0.035):
    """Add a flight bob + wing-beat squash to an 8-frame strip whose
    generated frames are too similar."""
    fw, fh = strip.width // n, strip.height
    H = fh + amp * 2
    out = Image.new("RGBA", (strip.width, H))
    for i in range(n):
        t = i / n * math.tau
        f = strip.crop((i * fw, 0, (i + 1) * fw, fh))
        sy = 1 + sq * math.sin(t); sx = 1 - sq * 0.5 * math.sin(t)
        f = f.resize((int(fw * sx), int(fh * sy)), Image.LANCZOS)
        out.alpha_composite(f, (i * fw + (fw - f.width) // 2, int(amp + amp * math.sin(t + 1.2) + (fh - f.height) / 2)))
    return out

if __name__ == "__main__":
    # --- title / key art
    ka = Image.open(RAW + "keyart2.jpg").convert("RGB")
    save(ka, "ui/keyart.webp", 85)
    ka.resize((960, 540), Image.LANCZOS).save(OUT + "ui/splash.png", optimize=True)
    # --- player & helper 8-frame flight cycles (generated sheets)
    save(breathe(sheet_from_grid(RAW + "player_sheet.jpg", 4, 2, 300, 200), amp=5), "sprites/player_fly8.webp", 88)
    hs = breathe(sheet_from_grid(RAW + "helper_sheet.jpg", 4, 2, 150, 110), amp=4, sq=0.06)
    save(hs, "sprites/helper_fly8.webp", 88)
    ic = crop_alpha(hs.crop((0, 0, hs.width // 8, hs.height)))
    icon = Image.new("RGBA", (256, 256), (12, 10, 30, 255)); ic = fit(ic, 230, 230)
    icon.alpha_composite(ic, ((256 - ic.width) // 2, (256 - ic.height) // 2)); icon.save("icon.png")
    # --- minions: 8-frame procedural loops
    e1 = key_green(Image.open(RAW + "enemies.jpg")); e2 = key_green(Image.open(RAW + "enemies2.jpg"))
    save(procedural_loop(e1.crop((0, 0, 560, 720)).transpose(Image.FLIP_LEFT_RIGHT), 150), "sprites/enemy_wasp8.webp")
    save(procedural_loop(e1.crop((720, 0, 1280, 720)), 170, squash=0.05, rot=2), "sprites/enemy_eye8.webp")
    save(procedural_loop(e2.crop((0, 0, 690, 720)), 140, squash=0.09, rot=6), "sprites/enemy_skullbat8.webp")
    save(procedural_loop(e2.crop((690, 0, 1280, 720)), 170, squash=0.06, rot=3), "sprites/enemy_leech8.webp")
    # --- blood explosion 8 frames
    save(blood_explosion(), "fx/blood8.webp", 90)
    # --- bosses
    for i in range(1, 11):
        b = crop_alpha(key_green(Image.open(RAW + f"boss{i:02d}.jpg")))
        save(fit(b, 560, 560), f"bosses/boss{i:02d}.webp", 86)
    # --- cutscenes
    for i in range(1, 9):
        save(Image.open(RAW + f"cut{i:02d}.jpg").convert("RGB"), f"cutscenes/cut{i:02d}.webp", 82)
    # --- parallax: far layers (opaque, muted) + keyed mid/near/fg layers
    for n in ["bg_far", "far_frost", "far_inferno", "far_flesh"]:
        save(seamless(mute(Image.open(RAW + n + ".jpg"))), f"bg/{n}.webp", 78)
    save(seamless(tint(key_green(Image.open(RAW + "bg_mid.jpg")), 0.62, (0.95, 0.9, 1.1))), "bg/bg2_mid.webp", 80)
    save(seamless(tint(key_green(Image.open(RAW + "bg_near.jpg")), 0.75)), "bg/bg3_near.webp", 80)
    save(spaced_strip(key_green(Image.open(RAW + "fg1.jpg")), [(0, 220), (960, 1280)], [150, 1250]), "bg/fg1_spires.webp", 80)
    save(spaced_strip(key_green(Image.open(RAW + "fg2.jpg")), [(0, 480), (800, 1280)], [600, 1900]), "bg/fg2_tendrils.webp", 80)
