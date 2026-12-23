"""Éclosion : un gros œuf blanc tacheté de gris flotte, un peu de biais, au milieu d'une eau vert sapin
qui fonce vers les bords. Sa coquille est percée d'un trou déchiré ; par le trou, la tête d'un petit
têtard vert olive regarde, deux grands yeux ambrés et brillants, une marque turquoise sur le front, un
sourire. Quelques bulles montent à droite, un mince anneau d'eau translucide entoure l'œuf.

Sort normal (coût 1 : invoquez un jeton Têtard 0/0 (1 PV), puis piochez une carte). L'image vient de
perchance.org, générée par Gabriel le 23 décembre 2026 d'après le prompt de l'Éclosion de
docs/art/prompts_pixellab.md ; elle remplace l'éclosion dessinée par le calcul en T33 (une ponte sous
l'eau, deux têtards qui filent vers la lumière). La reprise (tools/art/reprise.py) ramène ses couleurs à
la palette et la recadre, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans une pixelisation à 128×128 (pixelise.py
  --largeur 128 --couleurs 48 : docs/art/sources/eclosion_natif.png), comme la Grappe d'Œufs : ce n'est
  pas une réduction de notre pixel art mais un échantillonnage de l'image d'origine. L'œuf entier (85
  lignes de haut) et ses bulles tiennent dans la fenêtre (« Sort normal » tient sur une ligne) ; seul le
  haut de la plus haute bulle perd une ligne. Sur la carte zoomée d'un sort, rien ne couvre
  l'illustration ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 56 --couleurs 32 : eclosion_vignette_natif.png) : l'œuf presque entier, la tête du têtard
  et ses deux yeux au centre, assez grands pour se lire (une douzaine de pixels de large). À 64, la
  tête grandissait mais la fenêtre coupait les deux flancs de l'œuf, qui devenait une tache blanche ; à
  48 ou 52, la tête rapetissait et l'eau virait au gris. La case du coût mord à peine le bord de la
  coquille, en haut à gauche ; la tête reste dégagée.

Les couleurs : l'eau de l'image est d'un vert tirant sur le bleu (teinte OKLab 165 à 180°). À 128, son
milieu tombait sur le vert franc des PV (« PV 1 », 148°) et sa nappe sombre sur le bleu des tatouages
(« Tatouage 1 ») : deux bandes de teintes différentes, là où l'image n'en a qu'une qui fonce. Elles
prennent les vases (« Vase 4 », « Vase 3 », 161° et 170°), la famille où tombe déjà le haut de l'eau
(« Vase 5 ») et toute l'eau de la vignette : une seule teinte, de la plus claire à la plus sombre. Le
blanc ivoire de la coquille tombait sur un blanc bleuté (« Gris 10 ») : il prend le blanc chaud
(« Gris 11 ») (`RETINT`). Les tons « Œuf » de la Grappe, vert d'eau, n'étaient pas plus fidèles : ils
restent réservés. Dans la vignette, la réduction à 16 couleurs fondait l'eau verte dans les gris de la
coquille et l'ambre des yeux dans le jaune : `VIGNETTE_KEEP` garde l'eau, la coquille, la tête et l'ambre.
Aucune couleur ajoutée.
"""
from __future__ import annotations

from px import Canvas, ellipse
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("eclosion_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("eclosion_vignette_natif.png", content=(0, 0, 56, 56))

ILLUSTRATION: Box = (10, 13, 112, 96)   # l'œuf entier, son anneau d'eau et ses bulles
VIGNETTE: Box = (10, 10, 36, 36)        # (image à 56) l'œuf presque entier, la tête du têtard au centre

RETINT = {"PV 1": "Vase 4", "Tatouage 1": "Vase 3", "Gris 10": "Gris 11"}
VIGNETTE_KEEP = ("Vase 5", "Vase 4", "Vase 3", "Jade 1", "Gris 11", "Sauge 8", "Acier 5", "Roseau 3", "Or 4",
                 "Contour 1")

# Le sujet (pour les silhouettes des aperçus) : l'œuf, dans l'image à 128.
EGG = (66.0, 66.0, 39.0, 43.0)          # centre et demi-axes


def egg(scale: float) -> frozenset[tuple[int, int]]:
    cx, cy, rx, ry = EGG
    return frozenset(ellipse(cx * scale, cy * scale, rx * scale, ry * scale))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, egg(1.0))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, egg(56 / 128))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
