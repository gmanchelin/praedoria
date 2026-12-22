"""Aigle Royal : un pygargue à tête blanche, couronné d'or, le bec d'or, en armure d'acier bordée d'or,
un col et un tabard rouges, une cape rouge, les grandes ailes noires déployées et une lance à la main,
debout sur un rocher. Derrière lui, un ciel crème et des montagnes grises.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de la carte
(docs/art/prompts_pixellab.md), puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 :
docs/art/sources/aigle_royal_natif.png). L'aigle regarde vers la droite, alors que les Oiseaux
regardent vers la gauche : on ne retourne jamais une image entière (la lumière changerait de côté).
La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre deux fois, à
l'échelle de l'image native, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée : les deux ailes entières, la couronne, la pointe de
  la lance ; la carte zoomée rogne par le bas, les serres sortent du cadre ;
- la vignette 36×36, celle de la mini-carte : la tête, assez petite pour tenir à 128 pixels. La
  couronne passe presque entière entre les cases du coût et des PV (sa pointe gauche touche celle du
  coût), l'œil, le bec et le col rouge dessous.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("aigle_royal_natif.png", content=(0, 0, 128, 128))

ILLUSTRATION: Box = (8, 4, 112, 96)     # les ailes, la couronne, la pointe de la lance ; les serres sortent
VIGNETTE: Box = (52, 7, 36, 36)         # la couronne, l'œil, le bec et le col rouge

# Le sujet, tracé à l'œil (les deux ailes, la couronne, la lance, la cape, les serres) : les montagnes
# ont les gris de l'armure et les ailes noires touchent le rocher, ni le détourage par le fond ni celui
# par le contour ne retrouvent l'aigle.
OUTLINE = [(11, 5), (28, 16), (44, 28), (56, 26), (58, 12), (66, 10), (76, 10), (80, 24), (82, 32),
           (90, 28), (104, 14), (110, 2), (114, 6), (122, 10), (120, 30), (112, 52), (100, 64), (94, 72),
           (92, 90), (94, 110), (46, 112), (20, 108), (22, 96), (34, 74), (40, 58), (26, 52), (8, 44),
           (6, 28), (6, 14)]
SUBJECT = polygon(OUTLINE)

# Le ciel crème (250, 239, 199) tombe sur Gris 11, le blanc de la tête (écart 5,6) : la tête blanche
# disparaissait dans le ciel. Matin 4, un beige gris (écart 6,8), la détache.
RETINT = {"Gris 11": "Matin 4"}

# À 16 couleurs, les gris froids de la tête blanche se fondaient dans un vert (Sauge 6) et le bleu nuit
# du contour dans un brun (Bois 2) : la tête verdissait ; son blanc (Gris 10) se fondait dans le ciel.
# Les garder.
VIGNETTE_KEEP = ("Contour 1", "Matin 4", "Gris 10", "Gris 6", "Marine 1", "Acier 2", "Roux 6", "Rouge 3")


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = SOURCE.crop(VIGNETTE, SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
