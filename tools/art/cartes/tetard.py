"""Têtard : un gros têtard tout rond, vert olive, qui n'est presque qu'une tête, deux grands yeux ambrés
aux reflets blancs, un trait de tatouage turquoise sur le crâne et un sourire ; sa queue translucide,
vert menthe, ondule au-dessus de lui, en haut à gauche. Il nage sous l'eau bleu-vert, entre des bulles,
dans la lumière qui tombe de la surface.

L'image vient de perchance.org, générée par Gabriel le 23 décembre 2026 sur le prompt de
docs/art/prompts_pixellab.md ; elle remplace le Têtard de T37 (l'ancien original est dans l'historique de
git). Elle est pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 : docs/art/sources/
tetard_natif.png). C'est le jeton du Marécage (data/tokens.csv), sans peuple : son cadre est neutre. La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre à son échelle, sans jamais
la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 : le têtard entier, du
  bout de la queue (en haut à gauche) aux nageoires du bas, les deux yeux, et l'eau autour de lui. À
  128, il fait 104 pixels de large et 92 de haut : il tient, à 7 pixels du bord gauche et 6 du haut ;
- la vignette 36×36, celle de la mini-carte, dans une autre pixelisation de la même image du générateur,
  plus grossière (--largeur 44 --couleurs 32 : tetard_vignette_natif.png). Ce n'est pas une réduction de
  notre pixel art mais un nouvel échantillonnage de l'image d'origine. À 44, le têtard entier tient dans
  la vignette, la queue comprise : c'est la queue au-dessus du corps rond qui le fait lire comme un
  têtard, et non comme une tête de grenouille. À 46 ou 48, l'œil droit sort du cadre ; à 56 ou 64, on
  ne voit plus que le visage (les deux yeux et le tatouage), sans la queue. La case des PV couvre l'eau
  au-dessus de l'œil droit (le jeton n'a pas de coût).

Les couleurs : l'eau profonde, bleu-vert, tombait sur les gris bleutés des étoffes (« Étoffe 2 »,
« Étoffe 3 ») et l'image virait au gris ardoise ; elle prend le vert d'eau sombre (« Jade 1 ») et le
bleu-vert des tatouages (« Tatouage 1 ») (`RETINT`). La queue translucide et les reflets de la surface,
blanc menthe, tombaient sur un jaune-vert (« Jade 6 ») et un blanc pur : ils prennent les blancs menthe des
œufs de la Grappe (« Œuf 2 », « Œuf 3 »), réservés à la Grappe et à ce têtard qui en sort
(reprise.RESERVED, `reserved=EGGS`). Dans la vignette, à 16 couleurs, l'eau, le corps, le tatouage et le
reflet du crâne (`KEEP`) se fondaient sinon l'un dans l'autre : l'eau virait au vert du corps, le crâne à
l'or de l'œil.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "neutre"

EGGS = ("Œuf 1", "Œuf 2", "Œuf 3")      # les blancs menthe des œufs de la Grappe : la queue translucide

SOURCE = Source("tetard_natif.png", content=(0, 0, 128, 128), reserved=EGGS)
VIGNETTE_SOURCE = Source("tetard_vignette_natif.png", content=(0, 0, 44, 44), reserved=EGGS)

ILLUSTRATION: Box = (7, 6, 112, 96)     # le têtard entier, du bout de la queue aux nageoires, et l'eau
VIGNETTE: Box = (3, 2, 36, 36)          # (image à 44) le têtard entier : la queue, le crâne, les deux yeux

# L'eau profonde virait au gris ardoise des étoffes : elle reprend son bleu-vert.
RETINT = {"Étoffe 2": "Jade 1", "Étoffe 3": "Tatouage 1"}
# À 16 couleurs (la vignette) : l'eau (« Portée 1 », « Jade 1 », « Tatouage 1 »), le corps (« Vase 4 »,
# « Vase 5 », « Roseau 4 », le contour « Acier 1 »), le tatouage (« Tatouage 3 »), le tour de l'œil
# (« Brun 4 »).
KEEP = ("Portée 1", "Jade 1", "Tatouage 1", "Vase 4", "Vase 5", "Roseau 4", "Acier 1", "Tatouage 3",
        "Brun 4")

# Le sujet (pour les silhouettes des aperçus) : l'eau sombre a la valeur du contour du têtard, les masques
# de reprise.py fuient ; le contour est tracé à la main, dans l'image à 128 : la queue, puis le corps.
OUTLINE = [(14, 17), (22, 11), (32, 9), (43, 9), (49, 12), (44, 16), (33, 16), (27, 21), (26, 28), (32, 35),
           (42, 36), (50, 32), (62, 29), (76, 30), (90, 33), (100, 38), (108, 46), (113, 56), (115, 66),
           (113, 76), (106, 86), (96, 94), (82, 99), (66, 100), (50, 97), (38, 94), (28, 97), (22, 92),
           (24, 86), (20, 76), (21, 64), (24, 54), (20, 50), (14, 42), (11, 32), (11, 24)]
SUBJECT = polygon(OUTLINE)
VIGNETTE_SUBJECT = polygon([(x * 44 / 128, y * 44 / 128) for (x, y) in OUTLINE])


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=KEEP)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16, keep=KEEP)
    return canvas
