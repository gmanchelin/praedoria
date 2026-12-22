"""Hoplite Crapaud-Buffle : un énorme crapaud buffle à la peau brune pleine de pustules, en armure lourde
de laque noire aux laçages rouges, le menton barré d'un trait rouge, deux yeux rouges plissés qui
narguent l'ennemi ; une lourde massue (kanabo) sur l'épaule. Derrière lui, le marais sous la brume, un
portique de bois, des rochers blancs.

L'image vient de perchance.org (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 : docs/art/sources/
crapaud_buffle_natif.png). Elle remplace l'Hoplite dessiné par le calcul (l'ancienne direction). La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre à son échelle, sans jamais
la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 : la tête, la massue et
  la masse de l'armure jusqu'aux cuisses (le crapaud fait 110 pixels de haut, ses pieds sortent) ;
- la vignette 36×36, celle de la mini-carte, dans une autre pixelisation de la même image du générateur,
  plus grossière (--largeur 80 --couleurs 32 : crapaud_buffle_vignette_natif.png). Ce n'est pas une
  réduction de notre pixel art mais un nouvel échantillonnage de l'image d'origine : à 128, la tête fait
  60 pixels de large et la vignette n'y montrait qu'un œil. À 80 (96 coupait encore les joues), la tête
  entière tient, les deux yeux et le menton rouge ; ses yeux sont tout en haut de sa tête : la vignette
  part du haut de l'image, le front passe sous les cases du coût et des PV, les yeux juste dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("crapaud_buffle_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("crapaud_buffle_vignette_natif.png", content=(0, 0, 80, 80))

ILLUSTRATION: Box = (6, 4, 112, 96)     # la tête, la massue sur l'épaule, l'armure jusqu'aux cuisses
VIGNETTE: Box = (17, 0, 36, 36)         # (image à 80) la tête entière, les yeux rouges, le menton barré de rouge

# Le sujet (pour les silhouettes des aperçus) : ce que le contour sombre du crapaud enferme.
SUBJECT = SOURCE.outlined_mask((4, 4, 120, 122))
VIGNETTE_SUBJECT = VIGNETTE_SOURCE.outlined_mask((2, 0, 76, 78))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
