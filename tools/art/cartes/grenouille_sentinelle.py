"""Grenouille Sentinelle : une jeune grenouille de guet à la peau vert tendre, en armure de laque rouge,
coiffée d'un grand jingasa rouge, sa lance (yari) dressée à sa droite, les yeux noirs grands ouverts.
Derrière elle, le marais vert sous la brume, des rochers clairs et une pagode de bois.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md, qui
l'a préférée à celle de PixelLab (T36 : docs/art/sources/grenouille_sentinelle_pixellab.png et ses
variantes, gardées pour l'histoire). L'original (docs/art/sources/grenouille_sentinelle_perchance.jfif,
768×768, du faux pixel art) a été pixelisé par tools/art/pixelise.py en 128×128 (--couleurs 48 :
grenouille_sentinelle_natif.png). La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et
la recadre, à son échelle, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée : la pointe de la lance, le jingasa entier, le visage
  au tiers haut, l'armure jusqu'aux genoux ; les pieds sortent par le bas (la carte zoomée rogne par le
  bas de toute façon) ;
- la vignette 36×36, celle de la mini-carte : à 128 pixels, les yeux occupent 42 pixels de large, plus
  que la vignette. Elle est donc prise dans une autre pixelisation de la même image du générateur, plus
  grossière (96 pixels de large : grenouille_sentinelle_vignette_natif.png, --couleurs 32) : un nouvel
  échantillonnage de l'original, pas une réduction de notre pixel art. On y cadre le bord du jingasa,
  les deux yeux, la gorge claire et le haut de l'armure ; Godot écrit le coût et les PV dans les 9
  premiers pixels des deux coins du haut, où ne passe que le chapeau : les yeux sont dessous.

Pas de masque du sujet : aucune image de la carte n'est détourée, et les contours de l'image
pixelisée, ouverts par endroits, ne le laissent pas calculer proprement (outlined_mask ne garde
qu'un morceau) ; la silhouette des aperçus montre donc toute l'image.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("grenouille_sentinelle_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("grenouille_sentinelle_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (8, 2, 112, 96)     # la pointe de la lance, le jingasa, la grenouille jusqu'aux genoux
VIGNETTE: Box = (29, 22, 36, 36)        # le bord du jingasa, les yeux, la gorge et le haut de l'armure

# Le vert moyen de la peau (« Vert tendre », 67 pixels des joues) : sans lui, limit_colors le fondait
# dans un gris d'un seul pixel (« Peau grise 6 ») et les joues de la grenouille viraient au gris.
VIGNETTE_KEEP = ("Contour 1", "Vert tendre")


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
