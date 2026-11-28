"""Generates iOS, Android (legacy + Adaptive + OLED splash), Web/PWA, and Play Store icons
from the borderless Golden Crescent & Emerald Tasbeeh master artwork."""

from __future__ import annotations

import math
import shutil
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "assets" / "branding" / "app_icon_master.png"


def _smoothstep(edge0: float, edge1: float, x: float) -> float:
    if x <= edge0:
        return 0.0
    if x >= edge1:
        return 1.0
    t = (x - edge0) / (edge1 - edge0)
    return t * t * (3.0 - 2.0 * t)


def load_master(path: Path) -> Image.Image:
    if not path.exists():
        raise FileNotFoundError(f"Master icon missing: {path}")
    im = Image.open(path)
    if im.size != (1024, 1024):
        raise ValueError(f"Expected 1024x1024 master icon, got {im.size}")
    return im.convert("RGB")


def sample_edge_color(im: Image.Image) -> tuple[int, int, int]:
    """Samples the 24x24 outer corners and darkens slightly for seamless bleed blending."""
    w, h = im.size
    patch = 24
    corners = (
        (0, 0),
        (w - patch, 0),
        (0, h - patch),
        (w - patch, h - patch),
    )
    rs: list[int] = []
    gs: list[int] = []
    bs: list[int] = []
    px = im.load()
    for cx, cy in corners:
        for dy in range(patch):
            for dx in range(patch):
                r, g, b = px[cx + dx, cy + dy]
                rs.append(r)
                gs.append(g)
                bs.append(b)
    n = len(rs)
    avg = (sum(rs) // n, sum(gs) // n, sum(bs) // n)
    return (
        max(0, int(avg[0] * 0.85)),
        max(0, int(avg[1] * 0.85)),
        max(0, int(avg[2] * 0.85)),
    )


def make_emerald_bleed(
    size: int,
    center_rgb: tuple[int, int, int],
    edge_rgb: tuple[int, int, int],
) -> Image.Image:
    """Creates a smooth deep emerald radial backdrop."""
    bg = Image.new("RGB", (size, size), edge_rgb)
    px = bg.load()
    cx = size * 0.5
    cy = size * 0.5
    max_r = size * 0.7071
    for y in range(size):
        dy = y - cy
        for x in range(size):
            dx = x - cx
            d = min(1.0, math.hypot(dx, dy) / max_r)
            t = 1.0 - (1.0 - d) * (1.0 - d)
            r = int(center_rgb[0] + (edge_rgb[0] - center_rgb[0]) * t)
            g = int(center_rgb[1] + (edge_rgb[1] - center_rgb[1]) * t)
            b = int(center_rgb[2] + (edge_rgb[2] - center_rgb[2]) * t)
            px[x, y] = (r, g, b)
    return bg


def make_padded_bleed_icon(
    master: Image.Image,
    size: int = 1024,
    inner_scale: float = 0.80,
) -> Image.Image:
    """Centers the master artwork with a soft edge fade onto a matching emerald bleed backdrop."""
    edge_rgb = sample_edge_color(master)
    center_rgb = (
        min(255, edge_rgb[0] + 2),
        min(255, edge_rgb[1] + 10),
        min(255, edge_rgb[2] + 4),
    )
    backdrop = make_emerald_bleed(size, center_rgb, edge_rgb).convert("RGBA")

    tile_sz = int(round(size * inner_scale))
    tile = master.resize((tile_sz, tile_sz), Image.Resampling.LANCZOS).convert("RGBA")

    mask = Image.new("L", (tile_sz, tile_sz), 255)
    mpx = mask.load()
    half = (tile_sz - 1) * 0.5
    # Fade only the outer ~6% superellipse margin so crescent/tassels remain crisp while square edge vanishes.
    for y in range(tile_sz):
        ny = abs((y - half) / half)
        for x in range(tile_sz):
            nx = abs((x - half) / half)
            d = (nx ** 6 + ny ** 6) ** (1.0 / 6.0)
            if d > 0.90:
                alpha = 1.0 - _smoothstep(0.90, 1.00, d)
                mpx[x, y] = int(round(255.0 * alpha))

    mask = mask.filter(ImageFilter.GaussianBlur(radius=max(1.0, tile_sz * 0.012)))
    tile.putalpha(mask)

    offset = (size - tile_sz) // 2
    backdrop.alpha_composite(tile, (offset, offset))
    return backdrop.convert("RGB")


def make_adaptive_foreground(
    master: Image.Image,
    size: int = 432,
    inner_scale: float = 0.63,
) -> Image.Image:
    """Places the scaled master onto a transparent RGBA canvas with radial edge fade for Android Adaptive Icons."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    tile_sz = int(round(size * inner_scale))
    tile = master.resize((tile_sz, tile_sz), Image.Resampling.LANCZOS).convert("RGBA")

    mask = Image.new("L", (tile_sz, tile_sz), 0)
    mpx = mask.load()
    half = (tile_sz - 1) * 0.5
    for y in range(tile_sz):
        dy = (y - half) / half
        for x in range(tile_sz):
            dx = (x - half) / half
            r = math.hypot(dx, dy)
            alpha = 1.0 - _smoothstep(0.86, 1.00, r)
            mpx[x, y] = int(round(255.0 * alpha))

    tile.putalpha(mask)
    offset = (size - tile_sz) // 2
    canvas.alpha_composite(tile, (offset, offset))
    return canvas


def make_splash_medallion(master: Image.Image, size: int = 384) -> Image.Image:
    """Creates an RGBA circular medallion with smooth cubic feathering for OLED black splash screens."""
    scaled = master.resize((size, size), Image.Resampling.LANCZOS).convert("RGBA")
    mask = Image.new("L", (size, size), 0)
    mpx = mask.load()
    c = (size - 1) * 0.5
    r_inner = 0.42 * size
    r_outer = 0.49 * size
    for y in range(size):
        dy = y - c
        for x in range(size):
            dx = x - c
            dist = math.hypot(dx, dy)
            alpha = 1.0 - _smoothstep(r_inner, r_outer, dist)
            mpx[x, y] = int(round(255.0 * alpha))

    scaled.putalpha(mask)
    return scaled


def main() -> None:
    master = load_master(SRC)
    edge_rgb = sample_edge_color(master)
    print(f"Sampled adaptive bleed color: rgb{edge_rgb} (#{edge_rgb[0]:02X}{edge_rgb[1]:02X}{edge_rgb[2]:02X})")

    maskable_1024 = make_padded_bleed_icon(master, size=1024, inner_scale=0.80)
    adaptive_432 = make_adaptive_foreground(master, size=432, inner_scale=0.63)
    splash_384 = make_splash_medallion(master, size=384)

    # 1. iOS AppIcon.appiconset — strictly RGB PNG (zero alpha channel)
    ios_dir = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    ios_targets = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for name, sz in ios_targets.items():
        out_path = ios_dir / name
        out_path.parent.mkdir(parents=True, exist_ok=True)
        img = master if sz == 1024 else master.resize((sz, sz), Image.Resampling.LANCZOS)
        img.convert("RGB").save(out_path, "PNG", optimize=True)
        print("WROTE:", out_path, sz, "RGB")

    # 2. Android legacy mipmap-* launcher icons (RGB)
    res_dir = ROOT / "android" / "app" / "src" / "main" / "res"
    android_legacy = {
        "mipmap-mdpi/ic_launcher.png": 48,
        "mipmap-hdpi/ic_launcher.png": 72,
        "mipmap-xhdpi/ic_launcher.png": 96,
        "mipmap-xxhdpi/ic_launcher.png": 144,
        "mipmap-xxxhdpi/ic_launcher.png": 192,
    }
    for rel, sz in android_legacy.items():
        out_path = res_dir / rel
        out_path.parent.mkdir(parents=True, exist_ok=True)
        master.resize((sz, sz), Image.Resampling.LANCZOS).convert("RGB").save(
            out_path, "PNG", optimize=True
        )
        print("WROTE:", out_path, sz, "RGB")

    # 3. Android Adaptive Icon foreground layers (RGBA 108dp canvas)
    android_adaptive = {
        "drawable-mdpi/ic_launcher_foreground.png": 108,
        "drawable-hdpi/ic_launcher_foreground.png": 162,
        "drawable-xhdpi/ic_launcher_foreground.png": 216,
        "drawable-xxhdpi/ic_launcher_foreground.png": 324,
        "drawable-xxxhdpi/ic_launcher_foreground.png": 432,
    }
    for rel, sz in android_adaptive.items():
        out_path = res_dir / rel
        out_path.parent.mkdir(parents=True, exist_ok=True)
        img = adaptive_432 if sz == 432 else adaptive_432.resize((sz, sz), Image.Resampling.LANCZOS)
        img.save(out_path, "PNG", optimize=True)
        print("WROTE:", out_path, sz, "RGBA")

    # 4. Android & iOS OLED splash medallions (RGBA)
    launch_path = res_dir / "mipmap-xxxhdpi" / "launch_image.png"
    launch_path.parent.mkdir(parents=True, exist_ok=True)
    splash_384.save(launch_path, "PNG", optimize=True)
    print("WROTE:", launch_path, splash_384.size, "RGBA")

    ios_launch_dir = (
        ROOT / "ios" / "Runner" / "Assets.xcassets" / "LaunchImage.imageset"
    )
    for fname, sz in (
        ("LaunchImage.png", 128),
        ("LaunchImage@2x.png", 256),
        ("LaunchImage@3x.png", 384),
    ):
        out_path = ios_launch_dir / fname
        out_path.parent.mkdir(parents=True, exist_ok=True)
        img = splash_384 if sz == 384 else splash_384.resize((sz, sz), Image.Resampling.LANCZOS)
        img.save(out_path, "PNG", optimize=True)
        print("WROTE:", out_path, sz, "RGBA")

    # 5. Web / PWA icons (RGB)
    web_dir = ROOT / "web"
    web_targets = {
        web_dir / "icons" / "Icon-192.png": (master, 192),
        web_dir / "icons" / "Icon-512.png": (master, 512),
        web_dir / "icons" / "Icon-maskable-192.png": (maskable_1024, 192),
        web_dir / "icons" / "Icon-maskable-512.png": (maskable_1024, 512),
        web_dir / "favicon.png": (master, 64),
    }
    for out_path, (src_img, sz) in web_targets.items():
        out_path.parent.mkdir(parents=True, exist_ok=True)
        src_img.resize((sz, sz), Image.Resampling.LANCZOS).convert("RGB").save(
            out_path, "PNG", optimize=True
        )
        print("WROTE:", out_path, sz, "RGB")

    # Sync Web icons into existing build/web so live preview reflects immediately
    build_web_dir = ROOT / "build" / "web"
    if build_web_dir.exists():
        (build_web_dir / "icons").mkdir(parents=True, exist_ok=True)
        shutil.copy2(web_dir / "favicon.png", build_web_dir / "favicon.png")
        for icon_file in (web_dir / "icons").glob("*.png"):
            shutil.copy2(icon_file, build_web_dir / "icons" / icon_file.name)
        print("SYNCED build/web icons and favicon")

    # 6. Play Store 512x512 RGB export
    play_store_path = ROOT / "assets" / "branding" / "play_store_icon_512.png"
    master.resize((512, 512), Image.Resampling.LANCZOS).convert("RGB").save(
        play_store_path, "PNG", optimize=True
    )
    print("WROTE:", play_store_path, 512, "RGB")


if __name__ == "__main__":
    main()
