"""Têtard : un tout petit têtard tout rond, presque rien qu'une tête vert olive, deux grands yeux noirs
brillants, un sourire pâle, une fine ligne de tatouage turquoise sur le crâne et le bout de sa queue
turquoise recourbé au-dessus de lui. Il flotte dans l'eau verte du marais, entre les nénuphars.

L'image vient de perchance.org (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 : docs/art/sources/
tetard_natif.png). C'est le jeton du Marécage (data/tokens.csv), sans peuple : son cadre est neutre. La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre à son échelle, sans jamais
la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 : le têtard entier, du
  bout recourbé de la queue au sourire, et l'eau autour de lui ;
- la vignette 36×36, celle de la mini-carte, dans une autre pixelisation de la même image du générateur,
  plus grossière (--largeur 64 --couleurs 32 : tetard_vignette_natif.png). Ce n'est pas une réduction de
  notre pixel art mais un nouvel échantillonnage de l'image d'origine : à 128, la tête fait 74 pixels de
  large et la vignette n'y montrait que deux taches noires sur du vert. À 64, le têtard tout rond tient,
  le tatouage en haut, les yeux et le sourire au milieu ; les cases du coût et des PV couvrent l'eau et le
  bout de la queue.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "neutre"

SOURCE = Source("tetard_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("tetard_vignette_natif.png", content=(0, 0, 64, 64))

ILLUSTRATION: Box = (8, 8, 112, 96)     # le bout de la queue, le têtard entier, l'eau et les nénuphars
VIGNETTE: Box = (10, 12, 36, 36)        # (image à 64) le tatouage, les deux yeux et leurs reflets, le sourire

# Le sujet (pour les silhouettes des aperçus) : ce que le contour sombre du têtard enferme.
SUBJECT = SOURCE.outlined_mask((20, 12, 88, 88))
VIGNETTE_SUBJECT = VIGNETTE_SOURCE.outlined_mask((8, 4, 48, 48))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
