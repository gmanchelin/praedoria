"""La planche du héros (96×128), montée depuis les quatre images de 32×32 fournies par Gabriel :
docs/art/sources/heros_guerrier_<face|dos|droite|gauche>.png.

Ses images sont reprises telles quelles, dans leurs couleurs ; seuls les pas sont fabriqués. De face et de dos,
un pied se lève ; de profil, la jambe avance ou recule, et une copie assombrie fait l'autre jambe. Le reste du
corps monte d'un pixel.
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
SOURCES = ROOT / "docs" / "art" / "sources"
OUT = ROOT / "data" / "images" / "monde" / "personnages" / "heros_guerrier.png"
SIZE = 32
FEET = 26                      # de face et de dos : la première ligne des pieds
LEFT_FOOT, RIGHT_FOOT = (0, 13), (19, SIZE)
SHIN = 27                      # de profil : la première ligne qui bouge
# vue, descente en pixels : les pieds de chaque vue à peu près sur la même ligne
VIEWS = (("face", 1), ("dos", 1), ("droite", 0), ("gauche", 0))


def moved(img: Image.Image, dx: int, dy: int) -> Image.Image:
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img, (dx, dy))
    return out


def part(img: Image.Image, box: tuple[int, int, int, int]) -> Image.Image:
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img.crop(box), box[:2])
    return out


def front_step(img: Image.Image, step: int) -> Image.Image:
    lifted, planted = (LEFT_FOOT, RIGHT_FOOT) if step == 1 else (RIGHT_FOOT, LEFT_FOOT)
    out = part(img, (planted[0], FEET - 1, planted[1], SIZE))
    out.alpha_composite(moved(part(img, (lifted[0], FEET, lifted[1], SIZE)), 0, -2))
    body = part(img, (0, 0, SIZE, FEET))
    body.alpha_composite(part(img, (LEFT_FOOT[1], FEET, RIGHT_FOOT[0], SIZE)))
    out.alpha_composite(moved(body, 0, -1))
    return out


def side_step(img: Image.Image, stride: int) -> Image.Image:
    def leg(direction: int) -> Image.Image:
        out = part(img, (0, SHIN - 1, SIZE, SHIN))
        out.alpha_composite(moved(part(img, (0, SHIN, SIZE, SHIN + 1)), direction, 0))
        out.alpha_composite(moved(part(img, (0, SHIN + 1, SIZE, SIZE)), 2 * direction, 0))
        return out
    far = leg(-stride)
    far.putdata([(r * 6 // 10, g * 6 // 10, b * 6 // 10, a) for r, g, b, a in far.getdata()])
    far.alpha_composite(leg(stride))
    far.alpha_composite(moved(part(img, (0, 0, SIZE, SHIN)), 0, -1))
    return far


def build() -> None:
    sheet = Image.new("RGBA", (SIZE * 3, SIZE * 4), (0, 0, 0, 0))
    for row, (view, down) in enumerate(VIEWS):
        img = Image.open(SOURCES / f"heros_guerrier_{view}.png").convert("RGBA")
        for step in range(3):
            drawn = img
            if step:
                drawn = front_step(img, step) if view in ("face", "dos") else side_step(img, 1 if step == 1 else -1)
            sheet.paste(moved(drawn, 0, down), (step * SIZE, row * SIZE))
    sheet.save(OUT)
    print(f"héros : {sheet.width}×{sheet.height}")


if __name__ == "__main__":
    build()
