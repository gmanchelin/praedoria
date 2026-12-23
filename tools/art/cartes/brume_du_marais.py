"""Brume du Marais : une rivière turquoise serpente entre des berges couvertes de mousse et des roches
blanches ; de gros nuages de brume blanche, ronds comme dans les estampes, descendent des hauteurs sur
l'eau, l'un depuis la gauche, l'autre depuis le ciel vert pâle à droite, et la referment. En haut à
gauche, une falaise sombre aux arbres morts ; à droite, de hautes herbes.

Sort normal (engagez une créature adverse : elle ne se dégage pas au début du prochain tour de son
propriétaire) : la brume des Batraciens tombe et ne se lève plus. L'image vient de perchance.org, générée
par Gabriel le 22 décembre 2026 d'après le prompt de docs/art/prompts_pixellab.md ; elle remplace la
brume dessinée par le calcul en T33 (un rapace ligoté de rubans de brume). La reprise
(tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans une pixelisation à 112×112 (pixelise.py
  --largeur 112 --couleurs 48 : docs/art/sources/brume_du_marais_natif.png), comme la Grappe d'Œufs : ce
  n'est pas une réduction de notre pixel art mais un échantillonnage de l'image d'origine. Les deux bancs
  de brume touchent les bords du carré (celui de gauche part du bord gauche, celui de droite sort par le
  haut et le bord droit) : à 128, la fenêtre de la carte zoomée (112×96 : « Sort normal » tient sur une
  ligne) en coupait les deux côtés. À 112, toute la largeur tient ; on ne perd que le haut du ciel (10
  lignes) et le bas des roches du premier plan (6 lignes). Sur la carte zoomée d'un sort, rien ne couvre
  l'illustration ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 48 --couleurs 32 : brume_du_marais_vignette_natif.png) : presque toute la scène, la falaise
  sombre, la brume blanche des deux côtés, la rivière turquoise et ses roches. À 56 ou 64, on ne voyait
  plus qu'un morceau de nuage sur un morceau d'eau, et la rivière y perdait son bleu-vert ; la moyenne
  des cases (Image.BOX, comme la Grande Salamandre) adoucissait les formes mais, ramenée à la palette,
  mouchetait la brume de beige. La case du coût couvre la falaise.

Les couleurs : la rivière turquoise tombait sur un gris vert (« Matin 1 ») et l'eau devenait grise ; elle
prend le bleu-vert de la Portée (« Portée 1 »), aussi proche à l'œil et de la bonne teinte. Le ciel vert
pâle tombait par endroits sur un beige (« Matin 4 ») : il prend la brume claire (« Brume 2 ») (`RETINT`).
Aucune couleur ajoutée.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors, oklab

PEUPLE = "batraciens"

SOURCE = Source("brume_du_marais_natif.png", content=(0, 0, 112, 112))
VIGNETTE_SOURCE = Source("brume_du_marais_vignette_natif.png", content=(0, 0, 48, 48))

ILLUSTRATION: Box = (0, 10, 112, 96)    # toute la largeur : les deux bancs de brume, la rivière, les roches
VIGNETTE: Box = (6, 8, 36, 36)          # (image à 48) la falaise, la brume des deux côtés, la rivière

RETINT = {"Matin 1": "Portée 1", "Matin 4": "Brume 2"}

# Le sujet (pour les silhouettes des aperçus) : la brume, les pixels les plus clairs de l'image.
MIST_LIGHTNESS = 0.84                   # clarté OKLab des nuages (le ciel vert pâle est en dessous)


def mist(source: Source) -> frozenset[tuple[int, int]]:
    return frozenset((x, y) for y in range(source.h) for x in range(source.w)
                     if oklab(source.rgb[y][x])[0] >= MIST_LIGHTNESS)


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, mist(SOURCE))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, mist(VIGNETTE_SOURCE))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16)
    return canvas
