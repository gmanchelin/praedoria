"""Crécerelle Éclaireuse : une petite crécerelle en vol, les ailes grandes ouvertes, la tête gris bleuté
sous un casque d'acier, les yeux rouges qui scrutent la vallée, la poitrine rousse tachetée, les serres
dorées en avant, un long ruban rouge qui flotte derrière elle. Autour, un ciel d'aube rose et doré, des
nuages ; tout en bas, les crêtes.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md
(docs/art/sources/crecerelle_eclaireuse_perchance.jfif), puis pixelisée par tools/art/pixelise.py. La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, sans jamais réduire notre
pixel art :
- l'illustration 112×96, celle de la carte zoomée, dans la version native 128×128 : les deux ailes
  entières, de la pointe gauche à la pointe droite, le ruban et les serres ;
- la vignette 36×36, celle de la mini-carte : le casque, les yeux et le bec. À 128×128, la tête fait
  plus de 36 pixels et le visage, haché de reflets, ne se lit plus : la vignette vient d'un second
  échantillonnage de l'image du générateur, plus grossier (96×96, crecerelle_eclaireuse_vignette_natif.png,
  `pixelise.py --largeur 96 --couleurs 32`), et non d'une réduction de l'illustration. Godot écrit le
  coût et les PV dans les 9 premiers pixels des deux coins du haut : les yeux sont dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

# Pas de détourage : la carte est opaque, et l'image de Perchance n'a pas de contour sombre continu
# autour de l'oiseau (outlined_mask n'en retrouve que des morceaux).

SOURCE = Source("crecerelle_eclaireuse_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("crecerelle_eclaireuse_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (10, 8, 112, 96)    # la pointe de l'aile haute, les deux ailes, les serres en bas
VIGNETTE: Box = (13, 26, 36, 36)        # dans la version 96×96 : le casque, les yeux, le bec, le jabot roux


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
