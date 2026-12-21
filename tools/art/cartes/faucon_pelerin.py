"""Chevalier Faucon Pèlerin : un faucon pèlerin au plumage noir et gris ardoise, les joues blanches, l'œil
orangé, le bec jaune, sous un heaume d'acier au grand plumet rouge, une armure d'acier sur le poitrail et
une écharpe rouge qui claque au vent. Il tient une longue lance, les ailes levées, les serres jaunes
posées sur un piton rocheux. Derrière, des pics enneigés sous un ciel d'orage.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md
(docs/art/sources/faucon_pelerin_perchance.jfif), puis pixelisée par tools/art/pixelise.py. Elle remplace
le faucon dessiné par le calcul (T14). La reprise (tools/art/reprise.py) ramène ses couleurs à la palette
et la recadre, sans jamais réduire notre pixel art :
- l'illustration 112×96, celle de la carte zoomée, dans la version native 128×128 : le plumet entier, la
  lance, l'aile droite jusqu'à sa pointe, le faucon jusqu'aux serres ;
- la vignette 36×36, celle de la mini-carte : le plumet, le heaume, le masque blanc, l'œil et le bec. À
  128×128, le visage seul remplit la vignette, sans le plumet : elle vient d'un second échantillonnage de
  l'image du générateur, plus grossier (96×96, faucon_pelerin_vignette_natif.png, `pixelise.py --largeur
  96 --couleurs 32`), et non d'une réduction de l'illustration. Le plumet passe sous les coins du coût et
  des PV (les 9 premiers pixels du haut), l'œil et le bec dessous.

Pour une nouvelle image (un nouveau prompt) : remplacer les deux fichiers sources, refaire la version
96×96 et revoir les trois cadrages ci-dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

# Pas de détourage : la carte est opaque, et l'image de Perchance n'a pas de contour sombre continu
# autour de l'oiseau (outlined_mask n'en retrouve que des morceaux).

SOURCE = Source("faucon_pelerin_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("faucon_pelerin_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (8, 4, 112, 96)     # le plumet en haut, la lance à gauche, l'aile à droite, les serres
VIGNETTE: Box = (12, 11, 36, 36)        # dans la version 96×96 : le plumet, le heaume, l'œil, le bec


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
