"""Aperçus pour juger une image : agrandissements, silhouette, planche contact, maquette dans la carte.

Ces aperçus ne vont jamais dans le dépôt : build.py les écrit dans le dossier donné par --apercu.
"""
from __future__ import annotations

from pathlib import Path
from typing import Sequence

from PIL import Image, ImageDraw, ImageFont

from px import ROOT, PAL, Canvas

BACKDROP = (37, 48, 42)          # fond des aperçus, proche du décor du match
TEXT = (232, 228, 208)


def rgb(name: str) -> tuple[int, int, int]:
    return PAL[name]


def upscale(img: Image.Image, k: int) -> Image.Image:
    """Agrandissement au plus proche voisin (le seul qui respecte le pixel art)."""
    return img.resize((img.width * k, img.height * k), Image.NEAREST)


def flatten(img: Image.Image, color: tuple[int, int, int] = BACKDROP, checker: bool = False) -> Image.Image:
    """Pose une image à fond transparent sur un fond uni ou un damier (pour la voir)."""
    base = Image.new("RGBA", img.size, color + (255,))
    if checker:
        draw = ImageDraw.Draw(base)
        for y in range(0, img.height, 4):
            for x in range(0, img.width, 4):
                if (x // 4 + y // 4) % 2:
                    draw.rectangle((x, y, x + 3, y + 3), fill=(color[0] + 14, color[1] + 14, color[2] + 14, 255))
    base.alpha_composite(img.convert("RGBA"))
    return base


def silhouette(canvas: Canvas) -> Image.Image:
    """Le sujet rempli d'une seule couleur sombre sur fond clair (test de la bible, section 4)."""
    mask = canvas.subject or canvas.opaque()
    img = Image.new("RGB", (canvas.w, canvas.h), rgb("Brume 2"))
    dark = rgb("Contour 3")
    for (x, y) in mask:
        if canvas.inside(x, y):
            img.putpixel((x, y), dark)
    return img


def font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    for name in ("segoeui.ttf", "DejaVuSans.ttf", "Arial.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def contact_sheet(items: Sequence[tuple[str, Image.Image]], k: int = 4, columns: int = 4,
                  pad: int = 12) -> Image.Image:
    """Planche : chaque image agrandie ×k avec sa légende."""
    f = font(14)
    cells = [(label, upscale(flatten(img), k)) for label, img in items]
    cw = max(im.width for _, im in cells) + pad
    ch = max(im.height for _, im in cells) + pad + 20
    rows = (len(cells) + columns - 1) // columns
    sheet = Image.new("RGB", (pad + columns * cw, pad + rows * ch), BACKDROP)
    draw = ImageDraw.Draw(sheet)
    for i, (label, im) in enumerate(cells):
        x, y = pad + (i % columns) * cw, pad + (i // columns) * ch
        draw.text((x, y), label, fill=TEXT, font=f)
        sheet.paste(im, (x, y + 20))
    return sheet


# ---------------------------------------------------------------------------- maquettes dans les cadres

FRAMES = {
    # peuple : (bois du cadre, contour, liseré, bandeaux)
    "batraciens": ("Bois 3", "Bois 1", "Sauge 4", "Bois 2"),
    "oiseaux": ("Acier 3", "Acier 1", "Roux 4", "Acier 2"),
    "neutre": ("Gris 4", "Gris 1", "Gris 5", "Gris 2"),
}
BADGES = ("Rouge 2", "Marine 3", "PV 2", "Portée 2")


def _frame(draw: ImageDraw.ImageDraw, w: int, h: int, people: str) -> None:
    wood, edge, trim, bands = (rgb(c) for c in FRAMES[people])
    draw.rectangle((0, 0, w - 1, h - 1), fill=wood, outline=edge)
    draw.rectangle((1, 1, w - 2, h - 2), outline=trim)


def zoom_card(illustration: Image.Image, people: str) -> Image.Image:
    """Carte zoomée 120×168 de remplacement, selon l'anatomie de T21 : l'illustration à (4, 20, 112, 96),
    le coût en haut à gauche, les PV en haut à droite, Attaque et Défense en bas à gauche, Portée en bas à
    droite."""
    card = Image.new("RGBA", (120, 168), (0, 0, 0, 0))
    draw = ImageDraw.Draw(card)
    _frame(draw, 120, 168, people)
    bands = rgb(FRAMES[people][3])
    draw.ellipse((4, 4, 17, 17), fill=rgb("Roux 6"), outline=rgb("Contour 1"))   # coût
    draw.rectangle((102, 4, 115, 17), fill=rgb(BADGES[2]), outline=rgb("Contour 2"))  # PV
    draw.rectangle((20, 4, 99, 17), fill=bands)                                   # nom
    draw.rectangle((4, 20, 115, 115), fill=rgb("Contour 2"))                      # fenêtre de l'illustration
    draw.rectangle((4, 118, 115, 129), fill=bands)                                # type et race
    draw.rectangle((4, 132, 115, 163), fill=bands)                                # plaque du bas
    draw.rectangle((6, 138, 64, 157), fill=rgb("Contour 2"))                      # cartouche double
    draw.rectangle((83, 138, 113, 157), fill=rgb("Contour 2"))                    # cartouche simple
    for badge, x in ((BADGES[0], 18), (BADGES[1], 46), (BADGES[3], 95)):
        draw.rectangle((x, 140, x + 15, 155), fill=rgb(badge), outline=rgb("Contour 2"))
    # faux texte : des traits clairs là où Godot écrira
    draw.rectangle((26, 9, 80, 11), fill=rgb("Sauge 9"))
    draw.rectangle((10, 122, 60, 124), fill=rgb("Sauge 9"))
    card.alpha_composite(illustration.convert("RGBA"), (4, 20))
    return card


def mini_card(vignette: Image.Image, people: str, cells: bool = True) -> Image.Image:
    """Mini-carte 40×56 de remplacement, la vignette à (2, 2, 36, 36). Avec `cells`, les cases du coût et
    des PV (T21) sont dessinées par-dessus : c'est ce qui risque de cacher les coins de la vignette."""
    card = Image.new("RGBA", (40, 56), (0, 0, 0, 0))
    draw = ImageDraw.Draw(card)
    _frame(draw, 40, 56, people)
    draw.rectangle((2, 2, 37, 37), fill=rgb("Contour 2"))
    card.alpha_composite(vignette.convert("RGBA"), (2, 2))
    draw = ImageDraw.Draw(card)
    if cells:
        draw.ellipse((1, 1, 10, 10), fill=rgb("Roux 6"), outline=rgb("Contour 1"))
        draw.rectangle((29, 1, 38, 10), fill=rgb(BADGES[2]), outline=rgb("Contour 2"))
    draw.rectangle((2, 40, 37, 53), fill=rgb(FRAMES[people][3]))
    for i, badge in enumerate((BADGES[0], BADGES[1], BADGES[3])):
        x = 3 + 12 * i
        draw.rectangle((x, 42, x + 9, 51), fill=rgb(badge), outline=rgb("Contour 2"))
    return card


def portrait_window(portrait: Image.Image, people: str) -> Image.Image:
    """Fenêtre 112×96 d'un commandant : le fond de portrait du peuple (celui du jeu, s'il existe) et le
    portrait centré, posé en bas."""
    real = ROOT / "data" / "images" / "interface" / f"fond_portrait_{people}.png"
    if real.exists():
        back = Image.open(real).convert("RGBA")
    else:
        back = Image.new("RGBA", (112, 96), rgb("Étoffe 2" if people == "batraciens" else "Acier 2") + (255,))
        draw = ImageDraw.Draw(back)
        for y in range(62, 96, 2):
            draw.line((0, y, 111, y), fill=rgb("Étoffe 1" if people == "batraciens" else "Acier 1"))
    back.alpha_composite(portrait.convert("RGBA"), ((112 - portrait.width) // 2, 96 - portrait.height))
    return back


def mockup(illustration: Image.Image, vignette: Image.Image, shape: Image.Image, people: str,
           k: int = 3) -> Image.Image:
    """Carte zoomée et mini-cartes ×k (avec et sans les cases du coin), la silhouette de la vignette,
    puis les deux cartes à la taille réelle (comme à l'écran en 640×360)."""
    zoom = zoom_card(illustration, people)
    mini = mini_card(vignette, people)
    mini_clean = mini_card(vignette, people, cells=False)
    pad = 16
    w = pad * 5 + zoom.width * k + mini.width * k * 2 + zoom.width + mini.width
    h = pad * 2 + zoom.height * k
    sheet = Image.new("RGBA", (w, h), BACKDROP + (255,))
    x = pad
    sheet.alpha_composite(upscale(zoom, k), (x, pad))
    x += zoom.width * k + pad
    sheet.alpha_composite(upscale(mini, k), (x, pad))
    sheet.alpha_composite(upscale(mini_clean, k), (x, pad + mini.height * k + pad))
    x += mini.width * k + pad
    sheet.alpha_composite(upscale(shape.convert("RGBA"), k), (x, pad))
    x += mini.width * k + pad
    sheet.alpha_composite(zoom, (x, pad))
    sheet.alpha_composite(mini, (x, pad + zoom.height + pad))
    return sheet


def save(img: Image.Image, folder: Path, name: str) -> Path:
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / name
    img.save(path)
    return path


# ---------------------------------------------------------------------------- comparaison avec l'image d'avant

def comparison(main: Image.Image, vignette: Image.Image, shape: Image.Image, checker: bool,
               before: Image.Image | None, k: int = 4) -> Image.Image:
    """Planche de contrôle : l'image livrée jusqu'ici (avant) et la nouvelle, toutes deux ×k, puis la
    vignette ×k et la silhouette. À regarder avant de garder une image."""
    mine = upscale(flatten(main, checker=checker), k)
    old = upscale(flatten(before, checker=checker), k) if before is not None else None
    vig = upscale(vignette, k)
    sil = upscale(shape, k)
    pad, f = 12, font(14)
    panels = ([("avant", old)] if old is not None else []) + [("image", mine)]
    w = pad + sum(im.width + pad for _, im in panels) + max(vig.width, sil.width) + pad
    h = pad + 20 + max(mine.height, vig.height + 20 + sil.height) + pad
    sheet = Image.new("RGB", (w, h), BACKDROP)
    draw = ImageDraw.Draw(sheet)
    x = pad
    for label, im in panels:
        draw.text((x, pad), label, fill=TEXT, font=f)
        sheet.paste(im, (x, pad + 20))
        x += im.width + pad
    draw.text((x, pad), "vignette, silhouette", fill=TEXT, font=f)
    sheet.paste(vig, (x, pad + 20))
    sheet.paste(sil, (x, pad + 40 + vig.height))
    return sheet
