"""Derive every Biclou icon and splash asset from the single source artwork.

The source (assets/brand/source/biclou_icon_source.png) is a rounded tile with
a map-callout tail on a transparent canvas. Launchers want other shapes: iOS a
full-bleed opaque square that the system masks itself, Android an adaptive
icon whose content sits in the 66 dp safe circle of a 108 dp layer. The tile
background is therefore extended outwards, row by row, from colours sampled a
few pixels inside the tile edge, so that any crop around the artwork stays
seamless and the tile's own rounded outline disappears.

Outputs:
  assets/brand/logo.png                    in-app logo (tile shape, transparent)
  fastlane/.../images/icon.png             Google Play listing icon (512, RGBA)
  android/app/src/main/res/...             adaptive + legacy launcher, splash
  ios/Runner/Assets.xcassets/...           AppIcon (default + tinted, the 1024
                                           one is also the App Store icon),
                                           LaunchImage

Usage, from the repository root:
    python3 -I tool/brand/make_icons.py && bash tool/brand/compress.sh
Requires Pillow, numpy and opencv-python.
"""

import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/brand/source/biclou_icon_source.png"
# Google Play wants a 32-bit PNG with alpha: compress.sh leaves it alone.
PLAY_ICON = ROOT / "fastlane/metadata/android/fr-FR/images/icon.png"
RES =ROOT / "android/app/src/main/res"
XCASSETS = ROOT / "ios/Runner/Assets.xcassets"

# Geometry of the source artwork, in source pixels. The tile spans
# x 252-994, y 266-1000; its callout tail reaches y 1075.
CENTER = (623.0, 668.0)  # visual centre: tile body plus the pin tip
IOS_SIDE = 820.0  # square shown by iOS before its own mask
ADAPTIVE_SIDE = 1195.0  # 108 dp layer; key content within a 365 px radius = 33 dp
HILL_TOP_Y = 860  # light glyphs below this line belong to the pin dot
PIN_BOX = (540, 860, 720, 1050)  # x0, y0, x1, y1 of the dark map pin
PAD = 300  # extension margin around the source canvas

DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
SPLASH_BG = "#0E0F12"
ADAPTIVE_BG = "#05A69D"


def extend_background(rgba: np.ndarray) -> np.ndarray:
    """Opaque RGB canvas, PAD px larger on each side, tile edges extended."""
    h, w, _ = rgba.shape
    canvas = np.zeros((h + 2 * PAD, w + 2 * PAD, 4))
    canvas[PAD : PAD + h, PAD : PAD + w] = rgba
    H, W, _ = canvas.shape
    known = (canvas[..., 3] >= 250).astype(np.uint8)
    known = cv2.erode(known, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7)))
    rgb = canvas[..., :3]

    rows = np.where(known.any(axis=1))[0]
    lefts = np.zeros(H, dtype=int)
    rights = np.zeros(H, dtype=int)
    lcol = np.zeros((H, 3))
    rcol = np.zeros((H, 3))
    for y in rows:
        xs = np.where(known[y])[0]
        lefts[y], rights[y] = xs.min(), xs.max()
        lcol[y] = np.median(rgb[y, xs.min() : xs.min() + 8], axis=0)
        rcol[y] = np.median(rgb[y, xs.max() - 7 : xs.max() + 1], axis=0)
    # Smooth the sampled edge colours along y: removes the per-row noise of
    # the artwork and keeps the silhouette and hill steps crisp.
    top, bottom = rows.min(), rows.max()
    for col in (lcol, rcol):
        seg = col[top : bottom + 1].reshape(-1, 1, 3).astype(np.float32)
        col[top : bottom + 1] = cv2.GaussianBlur(seg, (1, 9), 0, sigmaY=1.5).reshape(-1, 3)

    fill = np.zeros((H, W, 3))
    for y in rows:
        fill[y, : lefts[y]] = lcol[y]
        fill[y, rights[y] + 1 :] = rcol[y]
        fill[y, lefts[y] : rights[y] + 1] = rgb[y, lefts[y] : rights[y] + 1]
    fill[:top] = fill[top]
    fill[bottom + 1 :] = fill[bottom]

    # Untrusted pixels inside a row span (rim concavities): inpaint them.
    holes = np.zeros((H, W), dtype=np.uint8)
    for y in rows:
        span = slice(lefts[y], rights[y] + 1)
        holes[y, span] = known[y, span] == 0
    if holes.any():
        fill8 = np.clip(fill, 0, 255).astype(np.uint8)
        fill = cv2.inpaint(fill8, holes, 5, cv2.INPAINT_TELEA).astype(np.float64)

    # Feathered blend between the trusted artwork and the extension.
    weight = cv2.GaussianBlur(known.astype(np.float32), (0, 0), 1.0)[..., None]
    return rgb * weight + fill * (1 - weight)


def monochrome_layer(rgba: np.ndarray) -> np.ndarray:
    """White glyph (B-bike, speed lines, map pin) on transparency, padded."""
    red = rgba[..., 0]
    alpha = np.clip((red - 135) / 70, 0, 1)  # white and pale glyphs; cyan windows and hill stay out
    alpha[HILL_TOP_Y:] = 0  # the pin dot is handled with the pin
    x0, y0, x1, y1 = PIN_BOX
    pin = np.clip((100 - red[y0:y1, x0:x1]) / 85, 0, 1)  # dark pin on green; its dot stays a hole
    alpha[y0:y1, x0:x1] = np.maximum(alpha[y0:y1, x0:x1], pin)
    alpha *= rgba[..., 3] / 255
    out = np.zeros((rgba.shape[0] + 2 * PAD, rgba.shape[1] + 2 * PAD, 4))
    out[PAD:-PAD, PAD:-PAD, :3] = 255
    out[PAD:-PAD, PAD:-PAD, 3] = alpha * 255
    return out


def crop(img: np.ndarray, side: float, size: int) -> Image.Image:
    cx, cy = CENTER[0] + PAD, CENTER[1] + PAD
    half = side / 2
    box = tuple(int(round(v)) for v in (cx - half, cy - half, cx + half, cy + half))
    mode = "RGBA" if img.shape[2] == 4 else "RGB"
    pil = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), mode)
    return pil.crop(box).resize((size, size), Image.LANCZOS)


def logo(rgba: np.ndarray, size: int, margin: float = 0.03) -> Image.Image:
    """The tile as drawn, callout tail included, on transparency."""
    ys, xs = np.where(rgba[..., 3] > 8)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    side = max(x1 - x0, y1 - y0) * (1 + 2 * margin)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    box = tuple(int(round(v)) for v in (cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2))
    img = Image.fromarray(rgba.astype(np.uint8), "RGBA").crop(box)
    return img.resize((size, size), Image.LANCZOS)


def on_canvas(img: Image.Image, canvas: int) -> Image.Image:
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    out.paste(img, ((canvas - img.width) // 2, (canvas - img.height) // 2), img)
    return out


def save(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, optimize=True)
    print(f"{path.relative_to(ROOT)}  {img.width}x{img.height}")


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)
    print(path.relative_to(ROOT))


ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by tool/brand/make_icons.py -->
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
"""

COLORS_XML = f"""<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by tool/brand/make_icons.py -->
<resources>
    <color name="ic_launcher_background">{ADAPTIVE_BG}</color>
    <color name="splash_background">{SPLASH_BG}</color>
</resources>
"""

LAUNCH_XML = """<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by tool/brand/make_icons.py: launch screen before Android 12 -->
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/splash_background" />
    <item>
        <bitmap android:gravity="center" android:src="@drawable/splash_logo" />
    </item>
</layer-list>
"""

STYLES_XML = """<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by tool/brand/make_icons.py. Biclou is dark only. -->
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@color/splash_background</item>
    </style>
</resources>
"""

STYLES_V31_XML = """<?xml version="1.0" encoding="utf-8"?>
<!-- Generated by tool/brand/make_icons.py: Android 12+ system splash -->
<resources>
    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowSplashScreenBackground">@color/splash_background</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/splash_icon</item>
    </style>
    <style name="NormalTheme" parent="@android:style/Theme.Black.NoTitleBar">
        <item name="android:windowBackground">@color/splash_background</item>
    </style>
</resources>
"""


def android(full: np.ndarray, mono: np.ndarray, rgba: np.ndarray) -> None:
    for name, scale in DENSITIES.items():
        layer = int(108 * scale)
        save(crop(full, ADAPTIVE_SIDE, layer), RES / f"mipmap-{name}/ic_launcher_foreground.png")
        save(crop(mono, ADAPTIVE_SIDE, layer), RES / f"mipmap-{name}/ic_launcher_monochrome.png")
        save(logo(rgba, int(48 * scale), margin=0.02), RES / f"mipmap-{name}/ic_launcher.png")
        save(logo(rgba, int(120 * scale)), RES / f"drawable-{name}/splash_logo.png")
        icon = on_canvas(logo(rgba, int(160 * scale)), int(288 * scale))
        save(icon, RES / f"drawable-{name}/splash_icon.png")
    write(RES / "mipmap-anydpi-v26/ic_launcher.xml", ADAPTIVE_XML)
    write(RES / "values/colors.xml", COLORS_XML)
    write(RES / "drawable/launch_background.xml", LAUNCH_XML)
    write(RES / "drawable-v21/launch_background.xml", LAUNCH_XML)
    write(RES / "values/styles.xml", STYLES_XML)
    write(RES / "values-night/styles.xml", STYLES_XML)
    write(RES / "values-v31/styles.xml", STYLES_V31_XML)
    write(RES / "values-night-v31/styles.xml", STYLES_V31_XML)


def ios(full: np.ndarray, mono: np.ndarray, rgba: np.ndarray) -> None:
    icon_dir = XCASSETS / "AppIcon.appiconset"
    for old in icon_dir.glob("*.png"):
        old.unlink()
    save(crop(full, IOS_SIDE, 1024), icon_dir / "Icon-1024.png")
    tinted = Image.new("RGB", (1024, 1024), (0, 0, 0))
    glyph = crop(mono, IOS_SIDE, 1024)
    tinted.paste(glyph, (0, 0), glyph)
    save(tinted.convert("L"), icon_dir / "Icon-1024-tinted.png")
    base = {"idiom": "universal", "platform": "ios", "size": "1024x1024"}
    contents = {
        "images": [
            {"filename": "Icon-1024.png", **base},
            {
                "appearances": [{"appearance": "luminosity", "value": "tinted"}],
                "filename": "Icon-1024-tinted.png",
                **base,
            },
        ],
        "info": {"author": "xcode", "version": 1},
    }
    write(icon_dir / "Contents.json", json.dumps(contents, indent=2) + "\n")
    launch_dir = XCASSETS / "LaunchImage.imageset"
    for suffix, scale in (("", 1), ("@2x", 2), ("@3x", 3)):
        save(logo(rgba, 120 * scale), launch_dir / f"LaunchImage{suffix}.png")


def main() -> None:
    rgba = np.array(Image.open(SOURCE).convert("RGBA")).astype(np.float64)
    full = extend_background(rgba)
    mono = monochrome_layer(rgba)
    brand = ROOT / "assets/brand"
    save(logo(rgba, 512), brand / "logo.png")
    save(crop(full, IOS_SIDE, 512).convert("RGBA"), PLAY_ICON)
    android(full, mono, rgba)
    ios(full, mono, rgba)


if __name__ == "__main__":
    main()
