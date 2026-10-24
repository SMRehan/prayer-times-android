"""Builds the app icon from the Faisal Mosque illustration.

Source: design/icon/source/shah-faisal-masjid-3337226_1280.png, "Shah Faisal Masjid" by kreatikar on
Pixabay, used under the Pixabay Content License (https://pixabay.com/vectors/shah-faisal-masjid-islamabad-3337226/).
Cut out of its dark teal ground, fitted inside the launcher's circular safe zone, and written as:

  - adaptive icon foreground (colour) and monochrome layer (themed icons), 432 px, for the phone and the watch
  - legacy launcher PNGs, a 512 px store icon and a preview sheet in design/icon/

Run: python3 tool/gen_icon.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT.parent / "design" / "icon" / "source" / "shah-faisal-masjid-3337226_1280.png"
SRC_BG = (8, 44, 48)  # the illustration's own ground, #082C30, only used to cut the mosque out
BG = (33, 59, 52)  # the icon ground: the app's brand green, #213B34
BG_HEX = "#213B34"
SAFE = 0.97  # share of the circular safe zone the art may reach


def cut_out() -> Image.Image:
    """The mosque on a transparent ground: alpha grows with distance from the teal, so edges stay soft."""
    im = Image.open(SRC).convert("RGB")
    px = im.load()
    w, h = im.size
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            d = max(abs(r - SRC_BG[0]), abs(g - SRC_BG[1]), abs(b - SRC_BG[2]))
            a = min(255, d * 255 // 48)
            if 0 < a < 255:
                # Edge pixels are a blend with the teal; take the teal back out so no fringe shows on green.
                f = a / 255
                r, g, b = (max(0, min(255, round((c - k * (1 - f)) / f))) for c, k in zip((r, g, b), SRC_BG))
            op[x, y] = (r, g, b, a)
    # The platform runs a little past the minarets; trim those stubs so the art can sit larger in the circle.
    x0, y0, x1, y1 = out.getbbox()
    return out.crop((x0 + 56, y0, x1 - 56, y1))


def fit(art: Image.Image, canvas: int, safe_radius_px: float) -> Image.Image:
    """Centres [art] on a transparent canvas, scaled so its farthest opaque pixel meets the safe circle."""
    # The farthest pixel from the art's own centre decides the scale.
    mask = art.split()[3].point(lambda v: 255 if v > 24 else 0)
    small = mask.resize((art.width // 4, art.height // 4))
    sp = small.load()
    pts = [(x * 4, y * 4) for y in range(small.height) for x in range(small.width) if sp[x, y]]

    def farthest(cx: float, cy: float) -> float:
        return max(((x - cx) ** 2 + (y - cy) ** 2) ** 0.5 for x, y in pts)

    # Centre the art where its farthest point is nearest: the tall minarets and the wide platform
    # pull in opposite directions, so the centre is not the middle of the picture.
    cx = art.width / 2
    best = min(((farthest(cx, art.height / 2 + dy), art.height / 2 + dy) for dy in range(-120, 121, 10)))
    far, cy = best
    scale = safe_radius_px * SAFE / far
    resized = art.resize((round(art.width * scale), round(art.height * scale)), Image.LANCZOS)
    sheet = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    sheet.alpha_composite(resized, (round(canvas / 2 - cx * scale), round(canvas / 2 - cy * scale)))
    return sheet


def with_ground(layer: Image.Image, size: int, shape: str) -> Image.Image:
    """The foreground over the ground colour, masked as 'square', 'round' or 'rounded' (legacy icons)."""
    big = layer.resize((size * 4, size * 4), Image.LANCZOS)
    base = Image.new("RGBA", big.size, BG + (255,))
    base.alpha_composite(big)
    mask = Image.new("L", big.size, 0)
    m = ImageDraw.Draw(mask)
    if shape == "round":
        m.ellipse((0, 0, big.width - 1, big.height - 1), fill=255)
    elif shape == "rounded":
        m.rounded_rectangle((0, 0, big.width - 1, big.height - 1), radius=big.width * 0.22, fill=255)
    else:
        m.rectangle((0, 0, big.width, big.height), fill=255)
    base.putalpha(mask)
    return base.resize((size, size), Image.LANCZOS)


def main() -> None:
    art = cut_out()
    # Adaptive icons draw on 108 dp; the visible circle is 72 dp and the safe zone 66 dp. 432 px = 108 dp at 4x.
    fg = fit(art, 432, 70 / 2 * 4)  # the visible circle is 72 dp; keep a 1 dp margin
    mono = Image.new("RGBA", fg.size, (255, 255, 255, 0))
    mono.putalpha(fg.split()[3].point(lambda v: min(255, v * 2)))
    mono_white = Image.new("RGBA", fg.size, (255, 255, 255, 255))
    mono_white.putalpha(mono.split()[3])

    res_app = ROOT / "android" / "app" / "src" / "main" / "res"
    res_wear = ROOT / "android" / "wear" / "src" / "main" / "res"
    for res in (res_app, res_wear):
        d = res / "drawable-nodpi"
        d.mkdir(parents=True, exist_ok=True)
        fg.save(d / "ic_launcher_foreground.png", optimize=True)
        mono_white.save(d / "ic_launcher_monochrome.png", optimize=True)
        (res / "drawable" / "ic_launcher_foreground.xml").unlink(missing_ok=True)
        colors = res / "values" / "colors.xml"
        text = colors.read_text()
        for name in ("ic_launcher_background", "splash_background"):
            if f'name="{name}"' in text:
                import re
                text = re.sub(rf'(<color name="{name}">)#[0-9A-Fa-f]{{6}}(</color>)', rf"\g<1>{BG_HEX}\g<2>", text)
        text = text.replace("The Faisal Mosque illustration's own ground (tool/gen_icon.py).", "Classic theme brand, oklch(33% 0.035 175) (design/tokens/themes.json).")
        colors.write_text(text)
        adaptive = res / "mipmap-anydpi-v26" / "ic_launcher.xml"
        a = adaptive.read_text()
        a = a.replace('<monochrome android:drawable="@drawable/ic_launcher_foreground"/>', '<monochrome android:drawable="@drawable/ic_launcher_monochrome"/>')
        adaptive.write_text(a)

    for dens, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        # Legacy icons fill more of the square than the adaptive safe zone.
        layer = fit(art, 432, 432 * 0.5 * 0.80)
        with_ground(layer, px, "rounded").save(res_app / f"mipmap-{dens}" / "ic_launcher.png", optimize=True)

    out = ROOT.parent / "design" / "icon"
    out.mkdir(parents=True, exist_ok=True)
    store = fit(art, 512, 512 * 0.5 * 0.84)
    with_ground(store, 512, "square").save(out / "icon-512.png", optimize=True)
    # The icon exactly as the phone's launcher shows it (Pixel: circle mask over the middle 72 of 108 dp),
    # for other surfaces that must match it (the Raycast extension).
    visible = fg.crop((round(432 * 18 / 108), round(432 * 18 / 108), round(432 * 90 / 108), round(432 * 90 / 108)))
    with_ground(visible, 512, "round").save(out / "icon-launcher-512.png", optimize=True)
    sheet = Image.new("RGBA", (1100, 400), "#E9EEEC")
    for i, shape in enumerate(("square", "round", "rounded")):
        # the adaptive foreground as the launcher shows it: through the mask over the ground
        tile = with_ground(fg, 320, shape)
        sheet.paste(tile, (30 + i * 360, 40), tile)
    sheet.save(out / "icon-preview.png")
    print("wrote", out)


if __name__ == "__main__":
    main()
