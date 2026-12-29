"""Salamandre Gardien (salamandre_gardienne) : une salamandre tachetée noire et jaune, en armure de
samouraï de laque rouge et noire lacée d'or, l'œil rouge et sévère, la queue dressée derrière elle, un
sabre rouge pointé vers le sol. Derrière elle, le chemin d'un sanctuaire sous la brume, des lanternes
de pierre et des rochers.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md.
L'original (docs/art/sources/salamandre_gardienne_perchance.jfif, 768×768, du faux pixel art) a été
pixelisé par tools/art/pixelise.py en 128×128 (--couleurs 48 : salamandre_gardienne_natif.png). La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, à son échelle, sans
jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée : la salamandre entière, de la tête aux pieds, la
  queue et la pointe du sabre, deux lanternes de pierre derrière la tête ;
- la vignette 36×36, celle de la mini-carte : à 128 pixels, la tête fait près de 50 pixels de large.
  La vignette est donc prise dans une autre pixelisation de la même image du générateur, plus
  grossière (80 pixels de large : salamandre_gardienne_vignette_natif.png, --couleurs 32) : un nouvel
  échantillonnage de l'original, pas une réduction de notre pixel art. On y cadre la tête tachetée,
  les deux yeux, sous les cases du coût et des PV (Godot les écrit dans les 9 premiers pixels des
  deux coins du haut), et le haut de l'armure.

Pas de masque du sujet : aucune image de la carte n'est détourée, et les contours de l'image
pixelisée, ouverts par endroits, ne le laissent pas calculer proprement (outlined_mask ne garde
qu'un morceau) ; la silhouette des aperçus montre donc toute l'image.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("salamandre_gardienne_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("salamandre_gardienne_vignette_natif.png", content=(0, 0, 80, 80))

ILLUSTRATION: Box = (8, 24, 112, 96)    # la tête, l'armure, la queue, le sabre et les pieds
VIGNETTE: Box = (22, 15, 36, 36)        # la tête tachetée, les yeux et le haut de l'armure


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
