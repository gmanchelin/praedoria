"""Troubadour Batracien : un crapaud orange au sourire en coin, coiffé d'un large chapeau de paille, en
veste verte, un shamisen en travers de la poitrine qu'il gratte du bout des doigts, dans une pose de
danse. Derrière lui, le marais vert, des rochers clairs et des lanternes de papier allumées.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md.
L'original (docs/art/sources/troubadour_batracien_perchance.jfif, 768×768, du faux pixel art) a été
pixelisé par tools/art/pixelise.py en 128×128 (--couleurs 48 : troubadour_batracien_natif.png). La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, à son échelle, sans
jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée : les lanternes, le chapeau entier, le visage, le
  shamisen et les jambes ; les pieds sortent par le bas (la carte zoomée rogne par le bas de toute
  façon) ;
- la vignette 36×36, celle de la mini-carte : à 128 pixels, la tête (une quarantaine de pixels de
  large) ne tient pas dans la vignette, et un gros plan n'y montre qu'un morceau de visage. La vignette
  est donc prise dans une autre pixelisation de la même image du générateur, plus grossière (96 pixels
  de large : troubadour_batracien_vignette_natif.png, --couleurs 32) : un nouvel échantillonnage de
  l'original, pas une réduction de notre pixel art. On y cadre le bord du chapeau, les yeux, le sourire
  en coin et le col de la veste. Godot écrit le coût et les PV dans les 9 premiers pixels des deux
  coins du haut : seul le chapeau y passe, les yeux sont juste dessous.

Pas de masque du sujet : aucune image de la carte n'est détourée, et les contours de l'image
pixelisée, ouverts par endroits, ne le laissent pas calculer proprement (outlined_mask ne garde
qu'un morceau) ; la silhouette des aperçus montre donc toute l'image.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("troubadour_batracien_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("troubadour_batracien_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (8, 10, 112, 96)    # les lanternes, le chapeau, le crapaud jusqu'aux genoux
VIGNETTE: Box = (35, 12, 36, 36)        # le bord du chapeau, les yeux, le sourire, le col de la veste


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
