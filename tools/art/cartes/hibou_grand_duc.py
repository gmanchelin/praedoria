"""Hibou Grand-Duc : un grand-duc aux longues aigrettes, le masque blanc taché de gris, les yeux
orange vif, le bec d'or, une écharpe rouge au cou et une cape rouge qui flotte, en armure d'acier, un
arc courbe à la main et un carquois sur le dos. Derrière lui, la lune et un défilé de rochers sombres.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de la carte
(docs/art/prompts_pixellab.md), puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 :
docs/art/sources/hibou_grand_duc_natif.png). La reprise (tools/art/reprise.py) ramène ses couleurs à
la palette et la recadre deux fois, à l'échelle de l'image native, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée : le hibou depuis la pointe des aigrettes, la lune,
  l'arc et la cape ; la carte zoomée rogne par le bas, les serres sortent du cadre ;
- la vignette 36×36, celle de la mini-carte : le regard. Le masque est plus large que 36 pixels, mais
  les aigrettes passeraient de toute façon sous les cases du coût et des PV : un cadrage serré sur les
  yeux orange, le bec et l'écharpe rouge se lit mieux sur la mini-carte que la tête entière tirée d'un
  échantillonnage plus grossier (essayé à 96 et 80 pixels : des yeux plus petits, plus ternes).
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("hibou_grand_duc_natif.png", content=(0, 0, 128, 128))

ILLUSTRATION: Box = (8, 2, 112, 96)     # les aigrettes, la lune, l'arc, la cape ; les serres sortent
VIGNETTE: Box = (46, 14, 36, 36)        # le front, les yeux, le bec et l'écharpe

# Le sujet, tracé à l'œil (les aigrettes, le carquois, la cape, l'arc, les serres) : le défilé a les
# gris et les bleus de l'armure, ni le détourage par le fond ni celui par le contour ne retrouvent le
# hibou.
OUTLINE = [(49, 3), (58, 12), (78, 12), (91, 3), (88, 22), (92, 26), (100, 28), (102, 38), (98, 48),
           (104, 56), (114, 62), (120, 74), (124, 96), (116, 98), (100, 92), (92, 110), (40, 110),
           (40, 98), (32, 88), (18, 94), (6, 102), (10, 92), (20, 82), (32, 78), (40, 62), (44, 44),
           (48, 30), (48, 18)]
SUBJECT = polygon(OUTLINE)

# Les reflets de lune sur la roche (146, 183, 196) tombent sur Brume 1, un gris vert : le défilé
# verdissait. Acier 6 garde leur bleu froid (écart 4,9 au lieu de 4,3).
RETINT = {"Brume 1": "Acier 6"}
# À 16 couleurs, le rouge vif de l'écharpe se fondrait dans un brun (Orange 1).
VIGNETTE_KEEP = ("Contour 1", "Rouge 3")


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
