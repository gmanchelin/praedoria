"""Autel des Serres Lacérantes : au sommet, une statue de pierre grise, un oiseau dressé, aux cornes d'or
recourbées autour d'une pointe d'or, agrippe de ses serres dorées un autel de pierre drapé d'un grand
tissu rouge ; trois plumes, noire, blanche et blanche, reposent sur le tissu. Deux braseros d'or
flambent de part et d'autre, sur les piliers de l'autel. Derrière, des montagnes sombres sous un ciel
bleu nuit.

Artéfact religieux (Engager : l'une de vos créatures gagne +1/0 jusqu'à la fin du tour). L'image vient
de perchance.org, générée par Gabriel le 23 décembre 2026 d'après le prompt de docs/art/prompts_pixellab.md ;
elle remplace l'autel dessiné par le calcul en T33 (trois serres d'acier dressées sur un autel rouge).
L'original porte une petite marque en bas à droite, comme une signature : ni l'illustration ni la
vignette ne la gardent. La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre,
sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans une pixelisation à 112×112 (pixelise.py
  --largeur 112 --couleurs 48 : docs/art/sources/autel_des_serres_lacerantes_natif.png), comme la Grappe
  d'Œufs : un échantillonnage de l'image d'origine, pas une réduction de notre pixel art. L'autel remplit
  le carré de haut en bas : à 128, la fenêtre devait choisir entre la pointe des cornes et les plumes du
  tissu. À 112, tout tient, des cornes (5 lignes sous le haut) aux plumes ; la fenêtre laisse en dehors
  le bas de la terrasse et la marque (« Artéfact religieux » tient sur une ligne) ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 64 --couleurs 32 : autel_des_serres_lacerantes_vignette_natif.png) : la statue et ses cornes
  d'or au milieu, le haut du tissu rouge en bas, une flamme de chaque côté. À 72, la statue grandissait
  mais le tissu et les braseros sortaient du cadre ; à 56, le ciel virait au gris. Les cases du coût et
  des PV ne couvrent que le ciel.

Les couleurs : les montagnes sombres, bleu ardoise, tombaient sur les violets (« Violet 2 », « Violet 3 »)
et viraient au mauve ; elles prennent l'ardoise des étoffes et des gris (« Étoffe 1 », « Gris 1 »)
(`RETINT`). Aucune couleur ajoutée.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("autel_des_serres_lacerantes_natif.png", content=(0, 0, 112, 112))
VIGNETTE_SOURCE = Source("autel_des_serres_lacerantes_vignette_natif.png", content=(0, 0, 64, 64))

ILLUSTRATION: Box = (0, 5, 112, 96)     # des cornes aux plumes, les deux braseros, sans la marque
VIGNETTE: Box = (14, 1, 36, 36)         # (image à 64) la statue et ses cornes, le haut du tissu, les flammes

RETINT = {"Violet 2": "Étoffe 1", "Violet 3": "Gris 1"}

# Le sujet (pour les silhouettes des aperçus) : la statue et l'autel, tracés sur l'original 768×768.
OUTLINE = [(385, 25), (450, 80), (445, 160), (420, 210), (430, 290), (470, 380), (500, 395), (640, 400),
           (640, 600), (700, 640), (720, 720), (50, 720), (70, 640), (130, 600), (130, 400), (270, 395),
           (300, 380), (340, 290), (350, 210), (320, 160), (318, 80)]


def subject(width: int) -> frozenset[tuple[int, int]]:
    scale = width / 768
    return frozenset(polygon([(x * scale, y * scale) for (x, y) in OUTLINE]))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, subject(112))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, subject(64))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16)
    return canvas
