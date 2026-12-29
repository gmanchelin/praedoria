"""Le Crapaud Oracle : un vieux crapaud à la peau gris-vert, les yeux blancs, sous une capuche de bure
bleu nuit, assis en tailleur sur une pierre plate au milieu de l'eau ; il tient dans ses mains un orbe
de verre qui luit, bleu clair et violet. Derrière lui, une grotte sombre envahie de mousse et des
lucioles.

Gabriel lui a remis la capuche : le générateur ne savait pas dessiner le crâne de kappa. L'Oracle n'est
pas un commandant : c'est le personnage de l'écran d'avant-combat. Il n'a donc pas d'illustration de
carte, seulement un portrait et une vignette.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
pixelisée en 128×128 par tools/art/pixelise.py (docs/art/sources/crapaud_oracle_natif.png). La reprise
(tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, à son échelle, sans jamais réduire
notre pixel art :
- le portrait 64×64, détouré : la capuche entière, le visage, l'orbe au milieu (son identité) et les
  mains qui le tiennent ; les genoux sortent par le bas. À gauche et en haut, le fond est un aplat presque
  noir que la capuche n'a pas : le détourage part des bords et ne traverse que les couleurs du ciel de la
  grotte (`DARK`). À droite, la mousse de la grotte a les verts de sa peau et le bleu sombre de l'ombre de
  sa capuche : le bord droit est tracé à la main (`RIGHT_EDGE`), sur le bleu de la capuche, et l'ombre
  de la capuche à droite du visage, du noir du fond, est protégée (`HOOD_SHADOW`). Les lucioles,
  des points isolés, tombent avec le plus grand morceau d'un seul tenant ;
- la vignette 36×36 : à l'échelle du 128×128, la capuche bleue et l'orbe ne tiennent pas avec le visage
  dans 36 pixels, et à 16 couleurs le bleu de la capuche y vire au gris. Elle est cadrée dans une autre
  pixelisation de la même image de Perchance, plus grossière (80×80 :
  docs/art/sources/crapaud_oracle_vignette_natif.png, faite par pixelise.py --largeur 80 --couleurs 32).
  C'est un nouvel échantillonnage de l'image du générateur, pas une réduction de notre pixel art.
  Comparée aux pixelisations en 128 et 96, c'est la plus lisible : la capuche, les yeux blancs et l'orbe
  qui luit. Comme sur une mini-carte, les yeux restent sous les 9 premiers pixels des coins du haut.
"""
from __future__ import annotations

from px import Canvas, largest_component, polygon, rect
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("crapaud_oracle_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("crapaud_oracle_vignette_natif.png", content=(0, 0, 80, 80))

PORTRAIT: Box = (28, 22, 64, 64)        # la capuche, le visage, l'orbe et les mains
VIGNETTE: Box = (22, 12, 36, 36)        # dans le 80×80 : la capuche, les yeux, la bouche, l'orbe

# Les deux bleus de la capuche : le plus proche de la palette serait un gris (Gris 2, écart 4,9) et un
# violet (Violet 3, écart 3,1), et la capuche virerait au gris mauve. On leur donne les bleus Marine, à
# peine plus loin (5,7 et 3,8) : la capuche reste bleu nuit, comme sur sa vignette.
HOOD_BLUES = {(58, 86, 131): "Marine 4", (35, 53, 84): "Marine 2"}
SOURCE.names.update(HOOD_BLUES)

# Le fond presque noir de la grotte, en haut à gauche (avec ses lucioles).
DARK: list[Box] = [(0, 0, 20, 20)]

# Le bord droit de la capuche, sur son bleu (pixels de l'image native ; un pixel est dedans si son centre
# l'est) ; à gauche et en haut, le polygone passe loin de la capuche : le fond noir y suffit.
RIGHT_EDGE = [(20, 92), (20, 18), (66, 18), (66, 26), (72, 28), (72, 46), (80, 46), (80, 57), (85, 57),
              (85, 64), (88, 64), (88, 70), (91, 70), (91, 72), (96, 72), (96, 92)]

# L'ombre de la capuche, à droite du visage, a le noir du fond : on l'empêche de partir avec lui.
HOOD_SHADOW = [(60, 24), (66, 26), (72, 28), (72, 46), (60, 46)]

SUBJECT = largest_component(SOURCE.subject_mask(DARK, keep=frozenset(polygon(HOOD_SHADOW)))
                            & polygon(RIGHT_EDGE) & rect(*PORTRAIT))


def portrait() -> Canvas:
    canvas = SOURCE.crop(PORTRAIT, SUBJECT, cut_out=True)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
