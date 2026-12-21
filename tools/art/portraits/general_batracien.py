"""Torita, Shogun Kaeru : un crapaud samouraï à la peau orange, en armure rouge bordée d'or, le kabuto
aux cornes dorées, un roseau au coin de la bouche, les deux mains sur la poignée de son katana. Derrière
lui, un matin de brume au marais, des saules et un temple de bois vermoulu.

L'image vient de PixelLab (T27), générée sur le prompt de Gabriel, qui l'a choisie parmi quatre
variantes (docs/art/sources/torita_pixellab_variantes.png, en haut à droite). La reprise
(tools/art/reprise.py) retire son cadre, ramène ses couleurs à la palette et la recadre trois fois, à
son échelle d'origine (122×122 utiles), sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée ;
- le portrait 64×64, détouré, pour l'écran d'avant-combat ;
- la vignette 36×36, celle de la mini-carte (sur la mini-carte d'un commandant, ni coût ni PV dans les
  coins : toute la vignette se voit).
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

FRAME = (49, 44, 49)                    # le cadre sombre de PixelLab, plus épais en haut à droite
SOURCE = Source("torita_pixellab.png", content=(2, 4, 122, 122), frame=FRAME)

ILLUSTRATION: Box = (10, 8, 112, 96)    # le kabuto entier et le sabre jusqu'à sa pointe ; les pieds sortent
PORTRAIT: Box = (26, 12, 64, 64)        # le kabuto, le visage, le roseau et le haut de la cuirasse
VIGNETTE: Box = (43, 24, 36, 36)        # le cimier, le bord du kabuto, les yeux et la bouche

# Du fond pur, à l'œil : la bande de gauche (saules, temple), le ciel, les arbres de droite, le sol.
BACKGROUND: list[Box] = [(0, 0, 24, 104), (0, 0, 122, 12), (108, 0, 14, 40), (0, 119, 122, 3)]

# Le roseau : ses verts sont ceux de la brume derrière lui. Ligne : (premier x, dernier x).
REED_RUNS = {53: (40, 43), 54: (38, 40), 55: (36, 40), 56: (33, 38), 57: (32, 36), 58: (30, 35),
             59: (29, 34), 60: (28, 33), 61: (28, 32), 62: (29, 29)}
REED = frozenset((x, y) for y, (x0, x1) in REED_RUNS.items() for x in range(x0, x1 + 1))

SUBJECT = SOURCE.subject_mask(BACKGROUND, keep=REED)


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def portrait() -> Canvas:
    canvas = SOURCE.crop(PORTRAIT, SUBJECT, cut_out=True)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = SOURCE.crop(VIGNETTE, SUBJECT)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
