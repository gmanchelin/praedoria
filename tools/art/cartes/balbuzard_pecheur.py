"""Balbuzard Pêcheur : un grand balbuzard guerrier debout, la tête blanche barrée d'un bandeau sombre, la
huppe noire hérissée, l'œil orangé et le bec doré, un foulard rouge au cou, une armure d'acier gris clair
sur la poitrine et un pagne rouge, les serres dorées. Il tient un long harpon pointé vers le bas, debout
sur un rocher au-dessus d'une eau sombre, au pied de falaises moussues.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md
(docs/art/sources/balbuzard_pecheur_perchance.jfif), puis pixelisée par tools/art/pixelise.py. La reprise
(tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, sans jamais réduire notre pixel
art :
- l'illustration 112×96, celle de la carte zoomée, dans la version native 128×128 : la huppe entière, le
  harpon, le balbuzard jusqu'aux chevilles (debout, il fait plus de 96 pixels de haut : la carte zoomée
  garde le haut, les pieds passent sous le bord) ;
- la vignette 36×36, celle de la mini-carte : la huppe, le bandeau, les yeux, le bec et le foulard
  rouge. À 128×128, la tête fait plus de 36 pixels et le visage, haché, se lit mal : la vignette vient
  d'un second échantillonnage de l'image du générateur, plus grossier (96×96,
  balbuzard_pecheur_vignette_natif.png, `pixelise.py --largeur 96 --couleurs 32`), et non d'une réduction
  de l'illustration. La huppe passe entre les coins du coût et des PV, les yeux sont dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

# Pas de détourage : la carte est opaque, et l'image de Perchance n'a pas de contour sombre continu
# autour de l'oiseau (outlined_mask n'en retrouve que des morceaux).

SOURCE = Source("balbuzard_pecheur_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("balbuzard_pecheur_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (4, 4, 112, 96)     # la huppe en haut, le harpon à gauche, l'aile à droite
VIGNETTE: Box = (24, 6, 36, 36)         # dans la version 96×96 : la huppe, les yeux, le bec, le foulard


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
