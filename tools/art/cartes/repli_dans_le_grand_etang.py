"""Repli dans le Grand-Étang : un étang vert vu d'en haut, semé de nénuphars ; au milieu, une gerbe
d'eau blanche jaillit d'une couronne de ronds dans l'eau, là où une créature vient de plonger. Des roches
blanches et des buissons en haut à gauche et à droite, des herbes et des roseaux sombres sur les bords du
bas.

Sort rapide (changez de ligne l'une de vos créatures ; elle gagne +0/+2 jusqu'à la fin du tour) :
l'esquive, il ne reste que l'éclaboussure du plongeon. L'image vient de perchance.org, générée par
Gabriel le 22 décembre 2026 d'après le prompt de docs/art/prompts_pixellab.md ; elle remplace l'étang
dessiné par le calcul en T33 (une serre qui arrive trop tard sur deux palmes). Elle est pixelisée par
tools/art/pixelise.py (--largeur 128 --couleurs 48 : docs/art/sources/repli_dans_le_grand_etang_natif.png).
La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre à son échelle, sans
jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 : centrée sur la gerbe
  (à 128, elle fait une quarantaine de pixels de large, ses ronds plus de 70), avec les nénuphars autour,
  le coin de roches blanches en haut à gauche et les herbes du bas. Contrairement à la Brume, le sujet est
  au milieu et loin des bords : on garde l'échelle de 128, la gerbe y est plus grande et plus nette qu'à
  112. Le type, « Sort rapide · Batracien », tient sur deux lignes : la carte zoomée (112×92) rogne 4
  lignes de nénuphars en bas, la gerbe reste entière ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 56 --couleurs 32 : repli_dans_le_grand_etang_vignette_natif.png), un nouvel échantillonnage
  de l'image d'origine, pas une réduction : la gerbe blanche au milieu, son anneau de ronds vert clair, des
  nénuphars autour. À 128 la gerbe seule remplissait la vignette ; à 48, l'anneau virait au gris ; à 64,
  ses bords sortaient du cadre. La case du coût couvre la berge en haut à gauche.

Les couleurs : le vert sombre de l'eau tombait sur un gris olive (« Sauge 3 ») ; l'anneau vert clair autour
de la gerbe, sur un vert d'eau bleuté (« Matin 2 »), et l'eau semblait bleue autour de la gerbe ; ses tons
moyens, sur un gris (« Sauge 4 »). Ils prennent les verts de l'étang (« Vase 4 », « Vert tendre »,
« Matin 2 ») (`RETINT`). Aucune couleur ajoutée.
"""
from __future__ import annotations

from px import Canvas, ellipse
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("repli_dans_le_grand_etang_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("repli_dans_le_grand_etang_vignette_natif.png", content=(0, 0, 56, 56))

ILLUSTRATION: Box = (8, 12, 112, 96)    # la gerbe au centre, ses ronds, les nénuphars, les roches en haut
VIGNETTE: Box = (11, 8, 36, 36)         # (image à 56) la gerbe, son anneau de ronds, des nénuphars

RETINT = {"Sauge 3": "Vase 4", "Matin 2": "Vert tendre", "Sauge 4": "Matin 2"}

# Le sujet (pour les silhouettes des aperçus) : la gerbe et son anneau de ronds, dans l'image à 128.
SPLASH = [(66, 56, 18, 13), (66, 66, 38, 14)]       # cx, cy, rx, ry : la couronne, puis l'anneau


def splash(scale: float) -> frozenset[tuple[int, int]]:
    out: set[tuple[int, int]] = set()
    for (cx, cy, rx, ry) in SPLASH:
        out |= ellipse(cx * scale, cy * scale, rx * scale, ry * scale)
    return frozenset(out)


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, splash(1.0))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, splash(56 / 128))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16)
    return canvas
