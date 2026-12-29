"""Guérisseuse de la Couveuse : une grenouille prêtresse à la peau jaune pâle, au doux sourire, en robe
blanche aux vagues turquoise, un chapelet de grosses perles de bois au cou ; une main levée pour bénir,
l'autre sur un bâton de bois couronné d'un bol de cristaux turquoise. À ses pieds, sur les nénuphars,
des œufs lumineux de la Couveuse.

L'image vient de perchance.org (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 : docs/art/sources/
pretresse_de_la_couveuse_natif.png). La reprise (tools/art/reprise.py) ramène ses couleurs à la palette
et la recadre à son échelle, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 : le haut du bâton et
  son bol de cristaux, la tête, la main qui bénit et la robe jusqu'aux genoux (la prêtresse fait 112
  pixels de haut : ses pieds et les œufs sortent par le bas) ;
- la vignette 36×36, celle de la mini-carte, dans une autre pixelisation de la même image du générateur,
  plus grossière (--largeur 96 --couleurs 32 : pretresse_de_la_couveuse_vignette_natif.png). Ce n'est
  pas une réduction de notre pixel art mais un nouvel échantillonnage de l'image d'origine : à 128, la
  tête fait 46 pixels de large et ne tient pas. À 96, toute la tête tient, avec le chapelet et le col de
  la robe ; le haut du crâne passe entre les cases du coût et des PV, les yeux sont dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("pretresse_de_la_couveuse_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("pretresse_de_la_couveuse_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (6, 2, 112, 96)     # le bol de cristaux, la tête, la main levée, la robe jusqu'aux genoux
VIGNETTE: Box = (30, 2, 36, 36)         # (image à 96) la tête entière, le sourire, le chapelet et le col

# Le sujet (pour les silhouettes des aperçus) : ce que le contour sombre de la prêtresse enferme.
SUBJECT = SOURCE.outlined_mask((10, 0, 104, 124))
VIGNETTE_SUBJECT = VIGNETTE_SOURCE.outlined_mask((8, 0, 80, 92))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
