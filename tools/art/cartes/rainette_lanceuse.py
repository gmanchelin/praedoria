"""Magicienne Rainette (rainette_lanceuse) : une rainette vert vif aux grands yeux rouges, en robe de
mage bleu nuit à capuche rabattue, ceinte d'une boucle d'or, un bâton de bois couronné d'une fleur de
cristal bleu dans la main gauche. Derrière elle, le marais sombre, des rochers et des nénuphars.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md.
L'original (docs/art/sources/rainette_lanceuse_perchance.jfif, 768×768, du faux pixel art) a été
pixelisé par tools/art/pixelise.py en 128×128 (--couleurs 48 : rainette_lanceuse_natif.png). La reprise
(tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, à son échelle, sans jamais la
réduire :
- l'illustration 112×96, celle de la carte zoomée : la fleur de cristal, la tête, la robe et le haut
  des pieds ; le bout du bâton sort par le bas ;
- la vignette 36×36, celle de la mini-carte : la tête et la gorge, les yeux rouges sous les cases du
  coût et des PV (Godot les écrit dans les 9 premiers pixels des deux coins du haut).

Pas de masque du sujet : aucune image de la carte n'est détourée, et les contours de l'image
pixelisée, ouverts par endroits, ne le laissent pas calculer proprement (outlined_mask ne garde
qu'un morceau) ; la silhouette des aperçus montre donc toute l'image.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("rainette_lanceuse_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("rainette_lanceuse_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (8, 4, 112, 96)     # la fleur de cristal, la rainette de la tête aux pieds
VIGNETTE: Box = (24, 3, 36, 36)         # la tête entière, la gorge et le col de la robe


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
