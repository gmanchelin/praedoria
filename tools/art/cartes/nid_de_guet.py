"""Nid de Guet : au sommet d'un piton de rochers gris, un grand nid de branches tressées, cerclé d'une
corde blanche ; une longue-vue dorée, à la bague d'acier, y est posée et vise le ciel à droite. Au mât
planté dans le nid claque un fanion rouge ; une plume noir et blanc pend au mât, une autre au bord du nid.
Un ciel bleu clair à nuages blancs, des montagnes enneigées au loin.

Artéfact technologique (Engager : l'une de vos créatures gagne +1 de portée jusqu'à la fin du tour).
L'image vient de perchance.org, générée par Gabriel le 23 décembre 2026 d'après le prompt de
docs/art/prompts_pixellab.md ; elle remplace le nid dessiné par le calcul en T33 (un nid cerclé d'acier
sur une aiguille de roche). La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la
recadre, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 (pixelise.py --largeur 128
  --couleurs 48 : docs/art/sources/nid_de_guet_natif.png) : le fanion, le nid et sa longue-vue en haut, le
  piton qui descend jusqu'en bas. Le type, « Artéfact technologique », tient sur deux lignes : la carte
  zoomée (112×92) rogne 4 lignes de rocher en bas ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 80 --couleurs 32 : nid_de_guet_vignette_natif.png), un nouvel échantillonnage de l'image
  d'origine, pas une réduction : le nid entier, la longue-vue dorée et le fanion rouge. Le nid est fait
  de brindilles plus fines qu'une case : à 64 ou 72, chaque case tombait sur une brindille ou sur un
  trou et le nid n'était plus qu'un bruit sombre ; la moyenne des cases (Image.BOX, comme la Grande
  Salamandre) en gardait la forme mais ternissait le fanion et l'or de la longue-vue ; à 88 ou 96, le nid
  sortait du cadre. La case des PV ne couvre que la pointe du fanion, celle du coût le ciel.

Les couleurs : la brume bleu pâle de l'horizon tombait sur un gris mauve (« Gris 8 ») ; elle prend le blanc
d'acier (« Acier 7 »), de la même teinte, la palette n'ayant pas de bleu ciel aussi pâle. Les rochers,
d'un gris chaud, tombaient sur des kakis (« Sauge 9 », « Peau grise 5 » et « 6 ») ; ils prennent les
gris (« Matin 3 », « Gris 5 », « Gris 6 ») (`RETINT`). Dans la vignette, à 16 couleurs, `VIGNETTE_KEEP`
garde le rouge du fanion, l'or de la longue-vue et le bleu du ciel. Aucune couleur ajoutée.
"""
from __future__ import annotations

from px import Canvas, ellipse, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("nid_de_guet_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("nid_de_guet_vignette_natif.png", content=(0, 0, 80, 80))

ILLUSTRATION: Box = (8, 0, 112, 96)     # le fanion, le nid, la longue-vue, le haut du piton
VIGNETTE: Box = (24, 5, 36, 36)         # (image à 80) le nid entier, la longue-vue et le fanion

RETINT = {"Gris 8": "Acier 7", "Sauge 9": "Matin 3", "Peau grise 6": "Gris 6", "Peau grise 5": "Gris 5"}
VIGNETTE_KEEP = ("Rouge vif", "Roux 6", "Eau 4")

# Le sujet (pour les silhouettes des aperçus) : le nid, le fanion et la longue-vue, sur l'original 768×768.
NEST = (370, 290, 175, 70)              # centre et demi-axes
FLAG = [(340, 50), (500, 75), (470, 130), (340, 135)]
SCOPE = [(400, 240), (560, 150), (580, 190), (450, 260)]


def subject(width: int) -> frozenset[tuple[int, int]]:
    s = width / 768
    cx, cy, rx, ry = NEST
    mask = ellipse(cx * s, cy * s, rx * s, ry * s)
    for outline in (FLAG, SCOPE):
        mask |= polygon([(x * s, y * s) for (x, y) in outline])
    return frozenset(mask)


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, subject(128))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, subject(80))
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
