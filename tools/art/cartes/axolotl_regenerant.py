"""Axolotl Régénérant : un axolotl rose et doux, assis en tailleur sur un rocher du marais, les branchies
rouges en plumeaux auréolées d'un halo turquoise (sa régénération), un grand sourire et deux petits yeux
ronds. Derrière lui, deux torii vermillon dans la brume verte, des rochers moussus, des lotus roses.

L'image vient de perchance.org (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 : docs/art/sources/
axolotl_regenerant_natif.png). La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la
recadre à son échelle, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 : l'axolotl entier, des
  branchies aux jambes croisées, et le torii de droite qui dit le sanctuaire ;
- la vignette 36×36, celle de la mini-carte, dans une autre pixelisation de la même image du générateur,
  plus grossière (--largeur 96 --couleurs 32 : axolotl_regenerant_vignette_natif.png). Ce n'est pas une
  réduction de notre pixel art mais un nouvel échantillonnage de l'image d'origine : à 128, la tête et
  ses branchies font 70 pixels de large, la vignette n'y montrait que deux yeux sur du rose. À 96, le
  visage entier et les branchies tiennent ; les branchies du haut passent sous les cases du coût et des
  PV (les 9 premiers pixels des deux coins du haut), les yeux et le sourire sont dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("axolotl_regenerant_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("axolotl_regenerant_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (8, 22, 112, 96)    # le torii de droite, les branchies, l'axolotl jusqu'aux jambes croisées
VIGNETTE: Box = (33, 36, 36, 36)        # (image à 96) les branchies, les yeux, le sourire, le haut du corps

# À 16 couleurs, le rouge sombre des branchies se fondrait dans un bordeaux trop sombre.
VIGNETTE_KEEP = ("Contour 1", "Rouge 2")

# Le sujet (pour les silhouettes des aperçus) : ce que le contour sombre de l'axolotl enferme.
SUBJECT = SOURCE.outlined_mask((28, 40, 84, 80))
VIGNETTE_SUBJECT = VIGNETTE_SOURCE.outlined_mask((20, 30, 64, 60))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
