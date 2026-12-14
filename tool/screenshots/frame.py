"""Captioned store images from the raw captures, from the repository root:

    python3 -I tool/screenshots/frame.py android   # build/screenshots/ -> Google Play
    python3 -I tool/screenshots/frame.py ios       # build/screenshots/ios/ -> App Store

Each image is the app's screen on the dark background of the app, under a
short caption that says what the screen gives. Sizes and formats are the
ones the stores ask for:

- Google Play: 1080 x 1920 JPEG, no alpha, ratio within 2:1
  (support.google.com/googleplay/android-developer/answer/9866151), into
  fastlane/metadata/android/fr-FR/images/phoneScreenshots/<n>.jpg;
- App Store: 1206 x 2622 and 1320 x 2868 PNG, no alpha
  (developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications),
  into fastlane/screenshots/ios/fr-FR/, where `fastlane deliver` sorts
  them by name and by size.

The raw captures come from tool/screenshots/capture.sh (Android) and
tool/screenshots/capture_ios.sh (iOS).
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
FONT = ROOT / "assets/fonts/BricolageGrotesque-800.ttf"

# Palette of lib/ui/theme/tokens.dart (dark scheme).
BACKGROUND = (14, 15, 18)
TEXT = (243, 239, 234)
BRICK = (232, 100, 58)
OUTLINE = (52, 56, 67)

NNBSP = " "  # narrow no-break space, before "?" in French

# Display order: the first two carry the promise (map, planned trip).
SHOTS = [
    ("carte", "Vélos et places en direct"),
    ("itineraire", "Une place libre à l'arrivée"),
    ("station", "Chaque vélo noté, batterie comprise"),
    ("liberer", "Glissez, le vélo est libéré"),
    ("trajet", f"Station pleine{NNBSP}? Biclou en trouve une autre"),
    ("fin-trajet", "Durée, coût et points du trajet"),
    ("ami", "Un vélo pour un ami aussi"),
    ("carte-clair", "Clair ou sombre, à votre goût"),
]


def wrap(draw, text, font, width):
    """[text] on one line if it fits [width], else on the two lines of most
    even width (captions are short enough for two)."""
    if draw.textlength(text, font=font) <= width:
        return [text]
    words = text.split(" ")
    splits = [(" ".join(words[:i]), " ".join(words[i:])) for i in range(1, len(words))]
    return list(min(splits, key=lambda s: max(draw.textlength(p, font=font) for p in s)))


def glow(size):
    """The background with a soft brick light above the caption."""
    w, h = size
    base = Image.new("RGB", size, BACKGROUND)
    light = Image.new("L", size, 0)
    ImageDraw.Draw(light).ellipse((-w * 0.25, -h * 0.22, w * 1.25, h * 0.26), fill=70)
    light = light.filter(ImageFilter.GaussianBlur(w * 0.12))
    return Image.composite(Image.new("RGB", size, BRICK), base, light)


def frame(raw, caption, size):
    w, h = size
    canvas = glow(size)
    draw = ImageDraw.Draw(canvas)

    # Room for two caption lines on every image, so that the screens of a
    # set line up; one line sits in the middle of that room.
    font = ImageFont.truetype(str(FONT), round(w * 0.068))
    lines = wrap(draw, caption, font, w * 0.86)
    line_h = round(font.size * 1.14)
    top = round(h * 0.05) + (2 - len(lines)) * line_h // 2
    for i, line in enumerate(lines):
        draw.text((w / 2, top + i * line_h), line, font=font, fill=TEXT, anchor="mt")
    caption_bottom = round(h * 0.05) + 2 * line_h

    # The screen, as large as the space under the caption allows.
    shot_top = caption_bottom + round(h * 0.035)
    avail_h = h - shot_top - round(h * 0.03)
    scale = min(avail_h / raw.height, w * 0.86 / raw.width)
    sw, sh = round(raw.width * scale), round(raw.height * scale)
    x = (w - sw) // 2
    radius = round(sw * 0.07)

    shadow = Image.new("L", size, 0)
    ImageDraw.Draw(shadow).rounded_rectangle((x, shot_top + 12, x + sw, shot_top + sh + 12), radius, fill=150)
    shadow = shadow.filter(ImageFilter.GaussianBlur(28))
    canvas = Image.composite(Image.new("RGB", size, (0, 0, 0)), canvas, shadow)

    screen = raw.convert("RGB").resize((sw, sh), Image.LANCZOS)
    mask = Image.new("L", (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, sw - 1, sh - 1), radius, fill=255)
    canvas.paste(screen, (x, shot_top), mask)
    ImageDraw.Draw(canvas).rounded_rectangle(
        (x - 1, shot_top - 1, x + sw, shot_top + sh), radius + 1, outline=OUTLINE, width=3
    )
    return canvas


def main(platform):
    if platform == "android":
        raw_dir = ROOT / "build/screenshots"
        out = ROOT / "fastlane/metadata/android/fr-FR/images/phoneScreenshots"
        targets = [((1080, 1920), "jpg")]
    elif platform == "ios":
        raw_dir = ROOT / "build/screenshots/ios"
        out = ROOT / "fastlane/screenshots/ios/fr-FR"
        targets = [((1206, 2622), "png"), ((1320, 2868), "png")]
    else:
        sys.exit("usage: frame.py android|ios")

    out.mkdir(parents=True, exist_ok=True)
    for old in list(out.glob("*.jpg")) + list(out.glob("*.png")):
        old.unlink()
    for n, (name, caption) in enumerate(SHOTS, start=1):
        raw = Image.open(raw_dir / f"{name}.png")
        for size, ext in targets:
            image = frame(raw, caption, size)
            if platform == "android":
                image.save(out / f"{n}.jpg", quality=90, optimize=True)
            else:
                image.save(out / f"{n:02d}_{name}_{size[0]}x{size[1]}.{ext}", optimize=True)
    print(f"{platform}: {len(SHOTS)} images in {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "")
