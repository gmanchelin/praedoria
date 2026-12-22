"""Eprex, Seigneur des Serres : un aigle seigneur de guerre au plumage noir hérissé, le bec jaune crochu,
le regard dur, en armure d'acier aux épaulières écaillées, une cape rouge en lambeaux, une épée courte à
la ceinture, les serres d'or ouvertes. Derrière lui, un ciel gris de montagne où tournent des rapaces.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
pixelisée en 128×128 par tools/art/pixelise.py (docs/art/sources/seigneur_des_serres_natif.png). La
reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, à son échelle, sans jamais
réduire notre pixel art :
- l'illustration 112×96, la carte zoomée : l'aigle du cimier jusqu'aux genoux, les deux serres ouvertes,
  la cape à droite ; ses pieds sur le rocher sortent par le bas (la tête compte plus) ;
- le portrait 64×64, détouré, pour l'écran d'avant-combat : le cimier, la tête et le bec, le poitrail
  blanc, l'épaulière et le départ de la cape. Le ciel est clair et l'aigle sombre : le détourage part
  des bords et ne traverse que les gris clairs du ciel et des nuages (`SKY`, des zones sans oiseau ni
  plume). Les rapaces du ciel, sombres eux aussi, restent des morceaux à part : le portrait ne garde
  que le plus grand morceau du sujet dans son cadre ;
- la vignette 36×36, la mini-carte : le cimier, l'œil, le bec et le col rouge. La tête tient dans
  36 pixels à l'échelle du 128×128 : pas besoin d'une autre pixelisation. Le jeu peint le coût et les PV
  sur les 9 premiers pixels des deux coins du haut : l'œil et le bec sont dessous, au milieu.
"""
from __future__ import annotations

from px import Canvas, largest_component, rect
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

SOURCE = Source("seigneur_des_serres_natif.png", content=(0, 0, 128, 128))

ILLUSTRATION: Box = (8, 5, 112, 96)     # le cimier en haut, les serres à gauche et à droite, la cape
PORTRAIT: Box = (24, 4, 64, 64)         # le cimier, la tête, le poitrail, l'épaulière et le départ de la cape
VIGNETTE: Box = (30, 14, 36, 36)        # le cimier, l'œil, le bec et le col rouge
# À 16 couleurs, le bleu nuit du plumage virerait au brun (Brun 2) et l'or du bec au roux (Roux 6) : on
# les garde.
VIGNETTE_KEEP = ("Contour 1", "Étoffe 2", "Jaune 3")

# Du ciel pur, à l'œil : à droite de la tête, un nuage au-dessus, le ciel de gauche (aucun oiseau dedans).
SKY: list[Box] = [(68, 22, 10, 10), (70, 6, 10, 4), (0, 18, 14, 10)]

SUBJECT = SOURCE.subject_mask(SKY)
BUST = largest_component(SUBJECT & rect(*PORTRAIT))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def portrait() -> Canvas:
    canvas = SOURCE.crop(PORTRAIT, BUST, cut_out=True)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = SOURCE.crop(VIGNETTE, SUBJECT)
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
