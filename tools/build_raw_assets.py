"""Raw in-game art pass (codeG01 t9u): reuse the original codeG02 'BONE WYRM' raw-paint sprites,
bosses, blood FX and key art, and re-grade the parallax / foreground layers darker and heavier
(crushed shadows, hard contrast, desaturated mids, blood-red kept) so bullets, items and enemies read.

usage: python3 tools/build_raw_assets.py /path/to/codeG02
Cutscenes, items, bullets and HUD icons are NOT touched (see build_ui_assets.py).
"""
import shutil, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

SRC = Path(sys.argv[1] if len(sys.argv) > 1 else "/workspace/codeG02") / "game"
DST = Path(__file__).resolve().parent.parent / "game"

COPY = ["sprites/player_fly8.webp", "sprites/helper_fly8.webp", "sprites/enemy_wasp8.webp",
        "sprites/enemy_skullbat8.webp", "sprites/enemy_eye8.webp", "sprites/enemy_leech8.webp",
        "fx/blood8.webp", "ui/splash.png"] + [f"bosses/boss{i:02d}.webp" for i in range(1, 11)]

# layer -> (brightness, contrast gamma, saturation, blur radius)
BG = {
    "bg_far": (1.0, 1.1, 0.85, 0.0), "far_flesh": (1.0, 1.1, 0.85, 0.0),
    "far_frost": (0.68, 1.25, 0.75, 0.0), "far_inferno": (1.0, 1.1, 0.9, 0.0),
    "bg2_mid": (0.78, 1.2, 0.7, 0.0), "bg3_near": (0.72, 1.2, 0.7, 0.0),
    "fg1_spires": (0.55, 1.35, 0.6, 0.0), "fg2_tendrils": (0.45, 1.4, 0.55, 0.0),
}


def grade(img: Image.Image, bright: float, gamma: float, sat: float) -> Image.Image:
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    rgb, al = a[..., :3], a[..., 3:]
    lum = (rgb * [0.299, 0.587, 0.114]).sum(-1, keepdims=True)
    red = np.clip((rgb[..., :1] - rgb[..., 1:2] * 1.2 - 0.05) * 3.0, 0, 1)   # keep blood-red saturated
    s = sat + (1.0 - sat) * red
    rgb = lum + (rgb - lum) * s
    rgb = np.power(np.clip(rgb, 0, 1), gamma)                               # crush shadows
    rgb = rgb * bright
    # hard ink shadows: anything already dark goes near-black
    k = np.clip((lum - 0.04) / 0.12, 0, 1)
    rgb = rgb * (0.55 + 0.45 * k)
    out = np.concatenate([np.clip(rgb, 0, 1), al], -1)
    return Image.fromarray((out * 255).astype(np.uint8), "RGBA")


RIM = {"sprites/player_fly8.webp": (235, 215, 185), "sprites/helper_fly8.webp": (150, 190, 255)}


def rim(img: Image.Image, col, width=2, alpha=0.75) -> Image.Image:
    """Thin light rim behind the sprite so the dark raw-paint rider reads on dark backgrounds."""
    img = img.convert("RGBA")
    a = img.getchannel("A").point(lambda v: 255 if v > 90 else 0)
    grown = a.filter(ImageFilter.MaxFilter(width * 2 + 1)).filter(ImageFilter.GaussianBlur(0.8))
    halo = Image.new("RGBA", img.size, col + (0,))
    halo.putalpha(grown.point(lambda v: int(v * alpha)))
    halo.alpha_composite(img)
    return halo


def main():
    for rel in COPY:
        if rel in RIM:
            rim(Image.open(SRC / rel), RIM[rel]).save(DST / rel, quality=90)
        else:
            shutil.copy(SRC / rel, DST / rel)
    # title key art: same raw painting, a touch darker on the left for the menu
    ka = Image.open(SRC / "ui/keyart.webp").convert("RGB")
    a = np.asarray(ka).astype(np.float32)
    x = np.linspace(0, 1, a.shape[1])[None, :, None]
    a *= 0.55 + 0.45 * np.clip((x - 0.05) / 0.5, 0, 1)
    Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(DST / "ui/keyart.webp", quality=86)
    for name, (b, g, s, _) in BG.items():
        im = grade(Image.open(SRC / f"bg/{name}.webp"), b, g, s)
        if im.getextrema()[3][0] == 255:
            im = im.convert("RGB")
        im.save(DST / f"bg/{name}.webp", quality=84)
    print("ok")


if __name__ == "__main__":
    main()
