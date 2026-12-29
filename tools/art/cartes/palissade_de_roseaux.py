"""Palissade de Roseaux : un pan de palissade de bambous et de roseaux liés de cordes, vu de face ; au
milieu, un bouclier rouge uni en écu, un clou doré au centre. En haut, des flèches à plumes noires et
blanches sont restées plantées. Devant, des roches blanches dans l'herbe ; derrière, un ciel vert-gris
brumeux et des arbres sombres sur les côtés.

Artéfact technologique (Engager : l'une de vos créatures gagne +0/+2 jusqu'à la fin du tour adverse) :
le mur a tenu, les flèches des Oiseaux s'y sont fichées. L'image vient de perchance.org, générée par
Gabriel le 22 décembre 2026 d'après le prompt de docs/art/prompts_pixellab.md ; elle remplace la
palissade dessinée par le calcul en T33 (un rempart de gerbes en diagonale, rayé de griffures). La reprise
(tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans une pixelisation à 112×112 (pixelise.py
  --largeur 112 --couleurs 48 : docs/art/sources/palissade_de_roseaux_natif.png), comme la Grappe d'Œufs :
  un échantillonnage de l'image d'origine, pas une réduction de notre pixel art. À 128, la palissade
  faisait toute la largeur de la fenêtre, bord à bord ; à 112, elle tient entière avec les arbres des
  côtés, des pointes des flèches aux roches du bas. Le type, « Artéfact technologique », tient sur deux
  lignes : la carte zoomée (112×92) rogne 4 lignes d'herbe en bas ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 72 --couleurs 32 : palissade_de_roseaux_vignette_natif.png), un nouvel échantillonnage de
  l'image d'origine, pas une réduction : le bouclier rouge et son clou au milieu, les bambous et les
  cordes autour, le haut du mur et le ciel. À 64, le bouclier rapetissait. Les cases du coût et des PV ne
  couvrent que le ciel et le haut des bambous.

Les couleurs : le ciel vert-gris tombait sur des kakis (« Sauge 9 ») et ses tons moyens se fondaient dans
le beige ; il prend la brume claire et le vert tendre (« Brume 2 », « Vert tendre ») (`RETINT`), et `KEEP`
garde ses tons, le rouge du bouclier et le vert de l'herbe à 32 couleurs. Aucune couleur ajoutée.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("palissade_de_roseaux_natif.png", content=(0, 0, 112, 112))
VIGNETTE_SOURCE = Source("palissade_de_roseaux_vignette_natif.png", content=(0, 0, 72, 72))

ILLUSTRATION: Box = (0, 12, 112, 96)    # la palissade entière, des flèches aux roches
VIGNETTE: Box = (18, 18, 36, 36)        # (image à 72) le bouclier rouge et les bambous autour

RETINT = {"Sauge 9": "Brume 2", "Sauge 6": "Vert tendre"}
KEEP = ("Vert tendre", "Sauge 8", "Brume 2", "Rouge 3", "Matin 1", "Vase 4")
VIGNETTE_KEEP = ("Rouge 3", "Vert tendre")

# Le sujet (pour les silhouettes des aperçus) : la palissade et ses flèches, sur l'original 768×768.
OUTLINE = [(70, 245), (115, 160), (300, 150), (470, 165), (650, 145), (720, 245), (720, 600), (50, 600)]


def subject(width: int) -> frozenset[tuple[int, int]]:
    s = width / 768
    return frozenset(polygon([(x * s, y * s) for (x, y) in OUTLINE]))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, subject(112))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=KEEP)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, subject(72))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
