"""Bubos, Grand-Duc Stratège : un hibou grand-duc aux aigrettes dressées, le masque facial strié de noir
et de blanc, un œil rouge et l'autre derrière un monocle, le bec d'or, en armure d'acier, une grande cape
rouge sur l'épaule ; il lève une pièce d'échecs dorée (le stratège). Derrière lui, des montagnes la
nuit, une forteresse au loin et la pleine lune.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
pixelisée en 128×128 par tools/art/pixelise.py (docs/art/sources/grand_duc_stratege_natif.png). La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, à son échelle, sans jamais
réduire notre pixel art :
- l'illustration 112×96, la carte zoomée : le hibou des aigrettes à la ceinture, la pièce d'échecs dans
  sa main levée à gauche, la lune à droite ;
- le portrait 64×64, détouré, pour l'écran d'avant-combat : les aigrettes, la tête, le col de la cape
  et l'épaulière, les doigts de la main levée au bord gauche. Le ciel de nuit a les bleus et les blancs
  du plumage : le fond traverserait le masque facial (subject_mask fuit). La silhouette est donc tracée
  à la main, sur l'image native, en un polygone qui suit le contour sombre des aigrettes et de la tête,
  puis le bord rouge de la cape ;
- la vignette 36×36, la mini-carte : la tête est trop large pour 36 pixels à l'échelle du 128×128
  (50 pixels d'une aigrette à l'autre). Elle est cadrée dans une autre pixelisation de la même image de
  Perchance, plus grossière (80×80 : docs/art/sources/grand_duc_stratege_vignette_natif.png, faite par
  pixelise.py --largeur 80 --couleurs 32). C'est un nouvel échantillonnage de l'image du générateur, pas
  une réduction de notre pixel art. Comparée aux pixelisations en 128, 96 et 64, c'est la plus lisible :
  la tête entière, les deux aigrettes qui font le hibou, les yeux et le bec. Le jeu peint le coût et les
  PV sur les 9 premiers pixels des deux coins du haut : ils cachent la pointe des aigrettes, les yeux
  sont dessous.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("grand_duc_stratege_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("grand_duc_stratege_vignette_natif.png", content=(0, 0, 80, 80))

ILLUSTRATION: Box = (8, 1, 112, 96)     # les aigrettes en haut, la pièce d'échecs à gauche, la lune à droite
PORTRAIT: Box = (31, 2, 64, 64)         # les aigrettes, la tête, le col, l'épaulière, les doigts à gauche
VIGNETTE: Box = (16, 5, 36, 36)         # dans le 80×80 : les aigrettes, les yeux, le bec, le col rouge

# La silhouette, sur son contour (pixels de l'image native ; un pixel est dedans si son centre l'est) :
# la main levée et le bras à gauche, l'aigrette gauche, le front strié, l'aigrette droite, le côté de la
# tête, puis le bord rouge de la cape sur l'épaule. Le bas sort du portrait.
BUST = [(24, 72), (24, 51), (36, 51), (36, 26), (37, 26), (37, 20), (35, 20), (35, 17), (32, 17), (32, 15),
        (31, 15), (31, 14), (30, 14), (30, 9), (29, 9), (29, 1), (31, 1), (31, 2), (32, 2), (32, 4), (33, 4),
        (36, 8), (38, 9), (41, 12), (42, 13), (44, 14), (70, 14), (72, 12), (75, 10), (77, 9), (79, 7),
        (81, 4), (82, 3), (84, 3), (84, 14), (82, 16), (81, 16), (81, 18), (79, 18), (79, 20), (77, 20),
        (77, 27), (78, 27), (78, 33), (77, 33), (77, 38), (82, 38), (87, 40), (88, 42), (88, 48), (92, 51), (95, 54), (97, 58), (100, 60), (100, 72)]
SUBJECT = polygon(BUST)


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def portrait() -> Canvas:
    canvas = SOURCE.crop(PORTRAIT, SUBJECT, cut_out=True)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
