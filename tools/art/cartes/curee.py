"""Curée : un anneau tourbillonnant de plumes noires et blanches, enlacé de rubans rouges qui s'en
échappent, flotte au milieu d'un ciel de crépuscule orangé, jaune au centre ; des débris noirs et des
gouttes rouges volent autour. En bas, des montagnes sombres.

Sort normal · Oiseau (jusqu'à la fin du tour, quand l'attaque de l'une de vos créatures inflige des
dégâts, elle en inflige 1 de plus). L'image vient de perchance.org, générée par Gabriel le 23 décembre
2026 d'après le prompt de docs/art/prompts_pixellab.md ; elle remplace la curée dessinée par le calcul
en T33 (une nuée de rapaces en spirale au-dessus d'une gorge). La reprise (tools/art/reprise.py) ramène
ses couleurs à la palette et la recadre, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans une pixelisation à 112×112 (pixelise.py
  --largeur 112 --couleurs 48 : docs/art/sources/curee_natif.png), comme la Grappe d'Œufs : un
  échantillonnage de l'image d'origine, pas une réduction de notre pixel art. L'anneau et ses rubans
  font presque toute la largeur du carré : à 128, la fenêtre en coupait les deux bouts de ruban. À 112,
  tout l'anneau tient, avec les crêtes des montagnes en bas ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 48 --couleurs 32 : curee_vignette_natif.png) : l'anneau presque entier, ses plumes
  blanches, ses rubans rouges et le ciel jaune au centre. À 44, l'anneau rapetissait sans rien gagner ;
  à 56, ses bords sortaient du cadre et il ne se lisait plus comme un anneau. La case du coût couvre le
  bord de l'anneau en haut à gauche.

Les couleurs : celles du sujet et du ciel tombaient près de la palette (écart de 1 à 5) ; mais à 32 et
16 couleurs, la réduction fondait les tons du ciel orangé dans les bruns et éteignait le crépuscule :
`KEEP` garde ses tons (« Roux 7 », « Dorure 2 », « Dorure 3 », « Laque rouge 3 », « Laque rouge 4 »), le
noir et le blanc des plumes et le rouge des rubans. Aucune couleur ajoutée.
"""
from __future__ import annotations

from px import Canvas, ellipse
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("curee_natif.png", content=(0, 0, 112, 112))
VIGNETTE_SOURCE = Source("curee_vignette_natif.png", content=(0, 0, 48, 48))

ILLUSTRATION: Box = (0, 4, 112, 96)     # tout l'anneau et ses rubans, les crêtes en bas
VIGNETTE: Box = (7, 4, 36, 36)          # (image à 48) l'anneau presque entier

KEEP = ("Roux 7", "Dorure 2", "Dorure 3", "Laque rouge 3", "Laque rouge 4", "Violet 2", "Gris 11",
        "Rouge vif", "Rainette 2")
VIGNETTE_KEEP = ("Roux 7", "Dorure 2", "Dorure 3", "Violet 2", "Gris 11", "Rouge vif")

# Le sujet (pour les silhouettes des aperçus) : l'anneau, sur l'original 768×768.
OUTER = (395, 345, 305, 280)            # centre et demi-axes du bord extérieur
INNER = (395, 350, 105, 95)             # et du ciel au centre


def subject(width: int) -> frozenset[tuple[int, int]]:
    s = width / 768
    (cx, cy, rx, ry), (ix, iy, irx, iry) = OUTER, INNER
    return frozenset(ellipse(cx * s, cy * s, rx * s, ry * s) - ellipse(ix * s, iy * s, irx * s, iry * s))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, subject(112))
    limit_colors(canvas, 32, keep=KEEP)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, subject(48))
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
