"""Cri de Chasse : un grand cor de guerre en pierre grise, cerclé d'or et de cordes rouges, posé sur une
colonne de pierre à droite, le pavillon tourné vers le haut à gauche ; un gland rouge pend sous le
pavillon. Un tourbillon de son blanc en sort, en haut à gauche. Derrière, des montagnes bleues, des
nuages crème et un ciel bleu ; un muret de pierre au premier plan.

Sort rapide · Oiseau (l'une de vos créatures gagne +2/0 jusqu'à la fin du tour). L'image vient de
perchance.org, générée par Gabriel le 23 décembre 2026 d'après le prompt de docs/art/prompts_pixellab.md
(le fichier de Gabriel s'appelait cri_de_guerre.jfif) ; elle remplace le cri dessiné par le calcul en
T33 (la tête d'un rapace casqué qui crie). La reprise (tools/art/reprise.py) ramène ses couleurs à la
palette et la recadre, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 (pixelise.py --largeur 128
  --couleurs 48 : docs/art/sources/cri_de_chasse_natif.png) : le tourbillon à gauche, le cor et sa
  colonne à droite, du haut du tourbillon au pied de la colonne ; le muret du bas reste hors du cadre.
  « Sort rapide · Oiseau » tient sur une ligne ; sur la carte zoomée d'un sort, rien ne couvre
  l'illustration ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 80 --couleurs 32 : cri_de_chasse_vignette_natif.png), un nouvel échantillonnage de l'image
  d'origine, pas une réduction : le pavillon du cor, le haut du tube et ses bagues d'or, le gland rouge,
  sur le ciel. À 72, le pavillon rapetissait ; à 96, le tube sortait du cadre dès sa première bague. La
  case du coût ne couvre que le ciel.

Les couleurs : le ciel, d'un bleu doux qui pâlit vers l'horizon, tombait sur quatre teintes (le bleu vif
« Eau 3 », un gris acier, un vert de brume et le cyan de la Portée) et se zébrait de bandes. Il prend les
deux bleus de l'eau (« Eau 3 », « Eau 4 ») et, près des montagnes, le gris clair d'acier (« Acier 6 »).
Le gris violacé du cor et des montagnes tombait sur les violets (« Violet 2 », « Violet 3 ») : il prend
l'ardoise (« Étoffe 1 », « Gris 1 ») (`RETINT`). Les nuages crème deviennent blancs : la palette n'a pas
de crème aussi clair. À 32 et 16 couleurs, `KEEP` garde le ciel, le blanc du son et le rouge du gland ;
dans la vignette, le gris du cor fondait dans le brun des bagues : `VIGNETTE_KEEP` garde aussi ses gris.
Aucune couleur ajoutée.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("cri_de_chasse_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("cri_de_chasse_vignette_natif.png", content=(0, 0, 80, 80))

ILLUSTRATION: Box = (8, 6, 112, 96)     # le tourbillon, le cor et sa colonne
VIGNETTE: Box = (26, 4, 36, 36)         # (image à 80) le pavillon, le haut du tube, le gland rouge

RETINT = {"Acier 5": "Eau 4", "Brume 1": "Eau 4", "Portée 3": "Acier 6", "Violet 2": "Étoffe 1",
          "Violet 3": "Gris 1"}
KEEP = ("Eau 3", "Eau 4", "Gris 11", "Rouge vif")
VIGNETTE_KEEP = KEEP + ("Gris 1", "Gris 2", "Étoffe 1", "Laque 4", "Roux 6")

# Le sujet (pour les silhouettes des aperçus) : le cor et sa colonne, tracés sur l'original 768×768.
HORN = [(335, 170), (400, 120), (465, 140), (470, 230), (640, 280), (675, 320), (650, 380), (560, 370),
        (450, 320), (380, 300), (340, 280)]
COLUMN = [(520, 370), (640, 370), (670, 430), (660, 520), (705, 560), (710, 600), (445, 600), (450, 560),
          (480, 520), (480, 430)]


def subject(width: int) -> frozenset[tuple[int, int]]:
    s = width / 768
    return frozenset(polygon([(x * s, y * s) for (x, y) in HORN]) | polygon([(x * s, y * s) for (x, y) in COLUMN]))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, subject(128))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=KEEP)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, subject(80))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
