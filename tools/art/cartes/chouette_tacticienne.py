"""Chouette Tacticienne : une chouette au masque facial blanc barré d'un V noir, les yeux ronds d'ambre,
le bec d'or, une écharpe bleue nouée au cou et flottant sur l'épaule, en armure de plaques d'acier
sombre, une épée au fourreau devant elle et ses serres d'or posées sur la roche. À sa droite (à gauche
de l'image), une carte roulée de parchemin, l'outil de la tacticienne ; derrière elle, des montagnes
sous un ciel couvert.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de la carte
(docs/art/prompts_pixellab.md), puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 :
docs/art/sources/chouette_tacticienne_natif.png). L'écharpe est bleue, alors que la bible veut des
tissus rouges chez les Oiseaux : Gabriel l'a gardée, elle distingue la Chouette des autres rapaces.
La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre deux fois, sans jamais
réduire notre pixel art :
- l'illustration 112×96, celle de la carte zoomée, à l'échelle de l'image native : la chouette depuis
  la pointe des aigrettes jusqu'aux serres, et la carte roulée à gauche ;
- la vignette 36×36, celle de la mini-carte : le masque facial. À 128 pixels il fait 51 pixels de
  large : un cadrage de 36 coupait les yeux contre les bords. La vignette vient donc d'un second
  échantillonnage de l'image de Perchance, plus grossier (pixelise.py --largeur 96 --couleurs 32 :
  docs/art/sources/chouette_tacticienne_vignette_natif.png), où le masque tient en 38 pixels. Ce n'est
  pas une réduction de notre pixel art, mais une nouvelle lecture de l'image du générateur, à une autre
  taille de case. Les aigrettes passent sous les cases du coût et des PV ; les yeux sont dessous, au
  milieu, l'écharpe bleue en bas.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("chouette_tacticienne_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("chouette_tacticienne_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (8, 10, 112, 96)    # la carte roulée, les aigrettes, l'écharpe et les serres
VIGNETTE: Box = (31, 16, 36, 36)        # le haut du V noir, les yeux, le bec et l'écharpe (image à 96)

# Le sujet, tracé à l'œil sur l'image à 128 (les aigrettes, la tête, l'écharpe, la cape, les serres et la
# carte roulée) : les montagnes ont les gris de l'armure et le contour de la chouette, ni le détourage par
# le fond ni celui par le contour ne la retrouvent.
OUTLINE = [(35, 11), (46, 21), (82, 21), (93, 11), (95, 24), (95, 44), (99, 54), (100, 70), (102, 88),
           (100, 104), (88, 108), (35, 108), (34, 100), (24, 100), (16, 86), (13, 66), (8, 46), (12, 44),
           (20, 50), (26, 60), (33, 56), (36, 48), (34, 40), (34, 26)]
SUBJECT = polygon(OUTLINE)
VIGNETTE_SCALE = 96 / 128               # les deux images découpent la même image de Perchance
VIGNETTE_SUBJECT = polygon([(x * VIGNETTE_SCALE, y * VIGNETTE_SCALE) for x, y in OUTLINE])

# Le gris ardoise des montagnes (86, 98, 119) tombe sur Laque 4, un gris violet, et le bleu nuit
# (36, 40, 63) sur Laque 2 : les montagnes viraient au mauve. Acier 4 et Étoffe 1 gardent leur teinte
# (écart 5,3 et 2,8 au lieu de 3,7 et 2,8).
RETINT = {"Laque 4": "Acier 4", "Laque 2": "Étoffe 1"}
# À 16 couleurs, le noir bleuté des pupilles et du V (Violet 1) se fondait dans Étoffe 1, plus clair.
VIGNETTE_KEEP = ("Contour 1", "Violet 1")


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
