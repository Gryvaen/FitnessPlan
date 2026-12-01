#!/usr/bin/env python3
"""Compose food and train README triptychs from tab screenshots.

Reads the six tab shots in design/readme/{zh,en}/ and writes:

    docs/readme/food-zh.png  docs/readme/food-en.png
    docs/readme/train-zh.png docs/readme/train-en.png

The frame matches docs/readme/product-zh.png: a 1200×800 warm paper
canvas, rounded phone frames, and a larger center phone drawn in front.
Screenshots are placed as-is. This script does not draw interface chrome
beyond the phone frame.

Requires Pillow.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SHOTS = ROOT / "design" / "readme"
OUT = ROOT / "docs" / "readme"

CANVAS = (1200, 800)
PAPER = (244, 240, 232, 255)
FRAME = (52, 49, 45, 255)
BEZEL = 7
# Outer widths measured from product-zh.png. Inner size keeps the
# 390×844 (device pixel ratio 2) screenshot aspect.
SIDE_OUTER_W = 253
CENTER_OUTER_W = 319
SIDE_RADIUS = 16
CENTER_RADIUS = 20

# Centers of the three phones on the 1200×800 product canvas.
SIDE_CY = 410
CENTER = (599, 396)
LEFT_CX = 266
RIGHT_CX = 934

SETS = {
    "food": ("food-recent.png", "food-categories.png", "food-history.png"),
    "train": ("train-plans.png", "train-library.png", "train-history.png"),
}


def _inner(outer_w: int, shot: Image.Image) -> tuple[int, int]:
    inner_w = outer_w - BEZEL * 2
    inner_h = round(shot.height * inner_w / shot.width)
    return inner_w, inner_h


def _rounded_mask(size: tuple[int, int], radius: int) -> Image.Image:
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size[0] - 1, size[1] - 1),
        radius=radius,
        fill=255,
    )
    return mask


def _place(
    canvas: Image.Image,
    shot: Image.Image,
    center: tuple[int, int],
    outer_w: int,
    radius: int,
) -> None:
    inner_w, inner_h = _inner(outer_w, shot)
    outer_h = inner_h + BEZEL * 2
    x = round(center[0] - outer_w / 2)
    y = round(center[1] - outer_h / 2)
    box = (x, y, x + outer_w, y + outer_h)

    shadow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (box[0] + 1, box[1] + 8, box[2] + 1, box[3] + 12),
        radius=radius,
        fill=(90, 74, 58, 88),
    )
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(12)))

    frame = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle(
        box,
        radius=radius,
        fill=FRAME,
    )
    screen = shot.convert("RGBA").resize(
        (inner_w, inner_h),
        Image.Resampling.LANCZOS,
    )
    screen.putalpha(_rounded_mask((inner_w, inner_h), max(radius - BEZEL, 4)))
    frame.paste(screen, (x + BEZEL, y + BEZEL), screen)
    canvas.alpha_composite(frame)


def compose(locale: str, kind: str) -> Path:
    left_name, center_name, right_name = SETS[kind]
    left = Image.open(SHOTS / locale / left_name)
    center = Image.open(SHOTS / locale / center_name)
    right = Image.open(SHOTS / locale / right_name)
    canvas = Image.new("RGBA", CANVAS, PAPER)
    _place(canvas, left, (LEFT_CX, SIDE_CY), SIDE_OUTER_W, SIDE_RADIUS)
    _place(canvas, right, (RIGHT_CX, SIDE_CY), SIDE_OUTER_W, SIDE_RADIUS)
    _place(canvas, center, CENTER, CENTER_OUTER_W, CENTER_RADIUS)
    path = OUT / f"{kind}-{locale}.png"
    canvas.save(path, "PNG")
    return path


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for locale in ("zh", "en"):
        for kind in ("food", "train"):
            path = compose(locale, kind)
            print(f"Wrote {path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
