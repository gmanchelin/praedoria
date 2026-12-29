"""Pie-grièche Écorcheuse : une pie-grièche ramassée sous une capuche rouge, le masque sombre, le regard
froid et le bec crochu jaune, un foulard rouge sur la gorge blanche, des épaulières d'acier, les serres
dorées serrées sur une branche morte. Une lame courte dépasse en bas à gauche, une épée et une plume
noire dans son dos. Derrière, un ravin de rochers sombres sous un ciel pâle.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md
(docs/art/sources/pie_grieche_ecorcheuse_perchance.jfif), puis pixelisée par tools/art/pixelise.py. La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, sans jamais réduire notre
pixel art :
- l'illustration 112×96, celle de la carte zoomée, dans la version native 128×128 : la capuche entière,
  la poignée de l'épée et la plume du dos, le corps jusqu'aux serres sur la branche ;
- la vignette 36×36, celle de la mini-carte : la capuche, les yeux et le bec jaune. À 128×128, la
  capuche fait plus de 50 pixels de large : la vignette vient d'un second échantillonnage de l'image du
  générateur, plus grossier (96×96, pie_grieche_ecorcheuse_vignette_natif.png, `pixelise.py --largeur 96
  --couleurs 32`), et non d'une réduction de l'illustration. Les coins du coût et des PV (9×9 pixels en
  haut à gauche et à droite) ne couvrent que le haut de la capuche et le ciel.

Pour une nouvelle image (un nouveau prompt) : remplacer les deux fichiers sources, refaire la version
96×96 et revoir les trois cadrages ci-dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

# Pas de détourage : la carte est opaque, et l'image de Perchance n'a pas de contour sombre continu
# autour de l'oiseau (outlined_mask n'en retrouve que des morceaux).

SOURCE = Source("pie_grieche_ecorcheuse_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("pie_grieche_ecorcheuse_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (8, 6, 112, 96)     # le haut de la capuche, l'épée et la plume ; les serres en bas
VIGNETTE: Box = (29, 6, 36, 36)         # dans la version 96×96 : la capuche, les yeux, le bec, le foulard

# Le noir bleuté du plumage (« Acier 1 », plus de 3 000 pixels) : sans lui, limit_colors le fondait dans
# « Brun 1 », une couleur de 100 pixels, et l'oiseau noir devenait brun.
ILLUSTRATION_KEEP = ("Contour 1", "Acier 1")


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=ILLUSTRATION_KEEP)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
