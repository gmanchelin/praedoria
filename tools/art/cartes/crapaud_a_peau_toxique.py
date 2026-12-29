"""Crapaud à Peau Toxique : un gros crapaud trapu à la peau vert sombre semée de pustules orange et de
tatouages violets (le violet reste : décidé), aux yeux orange mi-clos, les bras croisés sur un ventre
jaune ceint d'une corde, un parchemin blanc coincé sous le bras. Derrière lui, le marais vert, des
gouttes d'eau en l'air et des rochers clairs.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md.
L'original (docs/art/sources/crapaud_a_peau_toxique_perchance.jfif, 768×768, du faux pixel art) a été
pixelisé par tools/art/pixelise.py en 128×128 (--couleurs 48 : crapaud_a_peau_toxique_natif.png). La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, à son échelle, sans
jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée : le crapaud du haut du crâne au bas du ventre, centré ;
  ses pieds sortent par le bas (la carte zoomée rogne par le bas de toute façon) ;
- la vignette 36×36, celle de la mini-carte : à 128 pixels, la tête fait une soixantaine de pixels de
  large. La vignette est donc prise dans une autre pixelisation de la même image du générateur, plus
  grossière (72 pixels de large : crapaud_a_peau_toxique_vignette_natif.png, --couleurs 32) : un nouvel
  échantillonnage de l'original, pas une réduction de notre pixel art. La tête y tient en largeur,
  mais les yeux touchent le haut de l'image : Godot écrit le coût et les PV dans les 9 premiers pixels
  des deux coins du haut, juste sur eux. La vignette descend donc la tête de `TOP_PAD` pixels et
  prolonge vers le haut le fond de la première ligne (du vert sombre uni), pour poser les yeux sous
  les deux cases.

Pas de masque du sujet : aucune image de la carte n'est détourée, et les contours de l'image
pixelisée, ouverts par endroits, ne le laissent pas calculer proprement (outlined_mask ne garde
qu'un morceau) ; la silhouette des aperçus montre donc toute l'image.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("crapaud_a_peau_toxique_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("crapaud_a_peau_toxique_vignette_natif.png", content=(0, 0, 72, 72))

ILLUSTRATION: Box = (8, 2, 112, 96)     # du crâne au bas du ventre, les rochers des deux côtés
VIGNETTE_SIZE = 36
TOP_PAD = 5                             # lignes de fond ajoutées au-dessus, pour sortir les yeux des coins
# la tête entière, la gorge et le haut des bras croisés ; posée TOP_PAD lignes plus bas dans la vignette
VIGNETTE: Box = (17, 0, VIGNETTE_SIZE, VIGNETTE_SIZE - TOP_PAD)


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    head = VIGNETTE_SOURCE.crop(VIGNETTE)
    canvas = Canvas(VIGNETTE_SIZE, VIGNETTE_SIZE)
    for y in range(VIGNETTE_SIZE):
        row = max(0, y - TOP_PAD)                 # au-dessus de l'image : sa première ligne, prolongée
        for x in range(VIGNETTE_SIZE):
            canvas.put(x, y, head.get(x, row))
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
