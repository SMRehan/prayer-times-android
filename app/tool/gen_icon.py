"""Draws the app icon: Faisal Mosque (Islamabad), a tent-shaped hall with four pencil minarets.

Writes the adaptive-icon foreground (Android and Wear vector), legacy mipmap PNGs,
a 512px store icon and a preview sheet. Run: python3 tool/gen_icon.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
BG = "#213B34"      # classic brand
HALL = "#F3F8F6"    # tent panels
MINARET = "#B9CFC7"  # a step back, for depth
GROUND = "#F3F8F6"

# Local drawing space: origin at the centre, 1 unit = 0.74 of an adaptive-icon dp,
# so the mark sits inside the launcher's circular safe zone.
SCALE, CX, CY = 0.74, 54.0, 54.0


def minaret(x: float, tip: float) -> list[tuple[float, float]]:
    return [(x - 1.6, 30), (x - 1.6, -10), (x, tip), (x + 1.6, -10), (x + 1.6, 30)]


SHAPES: list[tuple[str, list[tuple[float, float]]]] = [
    (MINARET, minaret(-30.5, -29)), (MINARET, minaret(30.5, -29)),
    (HALL, minaret(-35.5, -33)), (HALL, minaret(35.5, -33)),
    # The hall: two roof panels leaving a slim triangle of sky between them.
    (HALL, [(-1.4, -28), (-27, 30), (-6.5, 30)]),
    (HALL, [(1.4, -28), (27, 30), (6.5, 30)]),
    # The entrance, a step back in tone.
    (MINARET, [(0, -6), (-4.4, 30), (4.4, 30)]),
    (GROUND, [(-37, 30.8), (37, 30.8), (37, 33.6), (-37, 33.6)]),
]


def tx(p: tuple[float, float]) -> tuple[float, float]:
    return (CX + p[0] * SCALE, CY + p[1] * SCALE)


def vector_xml() -> str:
    out = ['<?xml version="1.0" encoding="utf-8"?>',
           "<!-- Faisal Mosque mark (tool/gen_icon.py), inside the adaptive icon's safe zone. -->",
           '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
           '    android:width="108dp"', '    android:height="108dp"',
           '    android:viewportWidth="108"', '    android:viewportHeight="108">']
    for color, pts in SHAPES:
        d = "M" + "L".join(f"{x:.2f},{y:.2f}" for x, y in map(tx, pts)) + "z"
        out.append(f'    <path android:fillColor="{color}" android:pathData="{d}"/>')
    out.append("</vector>")
    return "\n".join(out) + "\n"


def render(size: int, shape: str) -> Image.Image:
    """shape: 'square' (full bleed), 'round' (circle), 'rounded' (legacy rounded square)."""
    big = size * 4
    img = Image.new("RGBA", (big, big), BG)
    d = ImageDraw.Draw(img)
    k = big / 108
    for color, pts in SHAPES:
        d.polygon([(x * k, y * k) for x, y in map(tx, pts)], fill=color)
    mask = Image.new("L", (big, big), 0)
    m = ImageDraw.Draw(mask)
    if shape == "round":
        m.ellipse((0, 0, big - 1, big - 1), fill=255)
    elif shape == "rounded":
        m.rounded_rectangle((0, 0, big - 1, big - 1), radius=big * 0.22, fill=255)
    else:
        m.rectangle((0, 0, big, big), fill=255)
    img.putalpha(mask)
    return img.resize((size, size), Image.LANCZOS)


def main() -> None:
    xml = vector_xml()
    for mod in ("app", "android/wear"):
        res = ROOT / "android" / mod.replace("android/", "") / "src/main/res"
        (res / "drawable" / "ic_launcher_foreground.xml").write_text(xml)
    res = ROOT / "android/app/src/main/res"
    for dens, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        render(px, "rounded").save(res / f"mipmap-{dens}" / "ic_launcher.png")
    out = ROOT.parent / "design" / "icon"
    out.mkdir(parents=True, exist_ok=True)
    render(512, "square").save(out / "icon-512.png")
    sheet = Image.new("RGBA", (1100, 400), "#E9EEEC")
    for i, (shape, px) in enumerate([("square", 320), ("round", 320), ("rounded", 320)]):
        sheet.paste(render(px, shape), (30 + i * 360, 40), render(px, shape))
    sheet.save(out / "icon-preview.png")
    print("wrote", out)


if __name__ == "__main__":
    main()
