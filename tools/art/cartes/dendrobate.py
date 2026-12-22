"""Archer Dendrobate : une grenouille dendrobate à la peau bleu cobalt, en archer de kyudo (kimono blanc,
hakama noir), campée jambes fléchies, une flèche empennée de vert poison encochée sur son grand arc. Les
yeux orange regardent de biais. Derrière elle, le marais dans la brume, des rochers blancs.

L'image vient de perchance.org (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 : docs/art/sources/
dendrobate_natif.png). La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre
à son échelle, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 : la tête, l'arc et la
  flèche d'un bout à l'autre (la pointe verte dit le poison) ; la grenouille fait 116 pixels de haut,
  ses pieds sortent par le bas ;
- la vignette 36×36, celle de la mini-carte, dans une autre pixelisation de la même image du générateur,
  plus grossière (--largeur 96 --couleurs 32 : dendrobate_vignette_natif.png). Ce n'est pas une
  réduction de notre pixel art mais un nouvel échantillonnage de l'image d'origine : à 128, la tête fait
  42 pixels de large et la vignette coupait un œil. À 96, la tête entière tient, avec le col blanc du
  kimono ; le haut du crâne passe entre les cases du coût et des PV, les yeux sont dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("dendrobate_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("dendrobate_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (10, 2, 112, 96)    # la tête, l'arc, la flèche de l'empennage à la pointe, jusqu'aux genoux
VIGNETTE: Box = (20, 0, 36, 36)         # (image à 96) la tête entière, les yeux orange, le col du kimono

# À 16 couleurs, le bleu moyen de la peau (son ombre) se fondrait dans un bleu marine éteint.
VIGNETTE_KEEP = ("Contour 1", "Dendrobate 2")

# Le sujet (pour les silhouettes des aperçus) : ce que le contour sombre de la grenouille enferme.
SUBJECT = SOURCE.outlined_mask((10, 2, 116, 122))
VIGNETTE_SUBJECT = VIGNETTE_SOURCE.outlined_mask((8, 0, 88, 96))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
