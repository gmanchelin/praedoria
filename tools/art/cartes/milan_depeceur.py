"""Saigneur Milan : un milan au plumage noir hérissé en crête, les yeux rouges plissés de colère, le
bec d'or, une écharpe rouge sang au cou et une cape rouge déchirée, en armure de lames d'acier, une
lame courbe dans chaque serre. Derrière lui, deux pics enneigés devant un grand soleil rouge, dans un
ciel de sang.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de la carte
(docs/art/prompts_pixellab.md), puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 :
docs/art/sources/milan_depeceur_natif.png). Le soleil rouge n'est pas dans le prompt : Gabriel l'a
gardé, il dit le saigneur. La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la
recadre deux fois, à l'échelle de l'image native, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée : le milan depuis la pointe de sa crête, les deux
  lames et le soleil ; la carte zoomée rogne par le bas, les pattes sortent du cadre ;
- la vignette 36×36, celle de la mini-carte : la tête, assez étroite pour tenir à 128 pixels. La
  crête et le soleil passent sous les cases du coût et des PV ; les yeux rouges, le bec d'or et
  l'écharpe sont dessous.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("milan_depeceur_natif.png", content=(0, 0, 128, 128))

ILLUSTRATION: Box = (8, 3, 112, 96)     # la crête entière, le soleil, le haut des lames ; les pattes sortent
VIGNETTE: Box = (46, 22, 36, 36)        # le bas de la crête, les yeux, le bec et l'écharpe

# Le noir bleuté de la crête (« Étoffe 1 », 131 pixels) et l'or du bec (« Jaune 3 ») : sans eux,
# limit_colors fondait la crête dans le bordeaux de l'écharpe (« Rainette 1 »), puis le bec dans un roux.
VIGNETTE_KEEP = ("Contour 1", "Étoffe 1", "Jaune 3")

# Le sujet, tracé à l'œil (la crête, la cape, les deux lames, les serres) : les pics ont les gris de
# l'armure et le plumage noir touche le contour, ni le détourage par le fond ni celui par le contour ne
# retrouvent le milan.
OUTLINE = [(64, 2), (70, 8), (76, 18), (80, 32), (86, 42), (94, 56), (104, 70), (114, 84), (116, 94),
           (118, 118), (100, 120), (84, 118), (70, 112), (56, 112), (42, 118), (26, 118), (14, 112),
           (16, 96), (18, 88), (28, 76), (36, 58), (40, 44), (46, 34), (48, 20), (56, 8)]
SUBJECT = polygon(OUTLINE)


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = SOURCE.crop(VIGNETTE, SUBJECT)
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
