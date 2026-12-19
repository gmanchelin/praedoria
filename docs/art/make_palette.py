"""Dessine la planche de la palette (palette.png) à partir de praedoria.gpl.

Usage, depuis la racine du projet : python docs/art/make_palette.py
Relancer après chaque modification de praedoria.gpl.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
SWATCH, GAP, MARGIN, TITLE_H, HEX_H = 48, 6, 16, 22, 16
COLUMNS = 11
BACKGROUND, TEXT = (37, 48, 42), (232, 228, 208)


def read_groups(path: Path) -> list[tuple[str, list[tuple[int, int, int]]]]:
    groups: list[tuple[str, list[tuple[int, int, int]]]] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("# Groupe :"):
            groups.append((line.removeprefix("# Groupe :").strip(), []))
        elif line.strip()[:1].isdigit():
            r, g, b = (int(v) for v in line.split()[:3])
            groups[-1][1].append((r, g, b))
    return groups


def system_font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    # La police intégrée à Pillow n'a pas les accents : on prend une police du système si possible.
    for name in ("segoeui.ttf", "DejaVuSans.ttf", "Arial.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default(size=size)


def main() -> None:
    groups = read_groups(HERE / "praedoria.gpl")
    rows = [(title, colors[i:i + COLUMNS]) for title, colors in groups for i in range(0, len(colors), COLUMNS)]
    row_h = TITLE_H + SWATCH + HEX_H + GAP
    width = 2 * MARGIN + COLUMNS * (SWATCH + GAP) - GAP
    image = Image.new("RGB", (width, 2 * MARGIN + len(rows) * row_h), BACKGROUND)
    draw = ImageDraw.Draw(image)
    title_font, hex_font = system_font(14), system_font(10)
    y, previous = MARGIN, None
    for title, colors in rows:
        if title != previous:
            draw.text((MARGIN, y), title, fill=TEXT, font=title_font)
            previous = title
        for i, color in enumerate(colors):
            x = MARGIN + i * (SWATCH + GAP)
            draw.rectangle((x, y + TITLE_H, x + SWATCH - 1, y + TITLE_H + SWATCH - 1), fill=color)
            draw.text((x, y + TITLE_H + SWATCH + 2), "#%02x%02x%02x" % color, fill=TEXT, font=hex_font)
        y += row_h
    image.save(HERE / "palette.png")


if __name__ == "__main__":
    main()
