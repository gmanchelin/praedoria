"""Grenouille Sentinelle : une jeune grenouille de guet à la peau vert tendre, en armure de fantassin de
laque rouge passée, coiffée d'un jingasa rouge et noir, sa lance (yari) sur l'épaule, les yeux grands
ouverts. Derrière elle, le marais sous la brume, des branches moussues et une tour de guet en bois.

L'image vient de PixelLab (T36), générée sur le prompt de Gabriel (docs/art/prompts_pixellab.md), qui
l'a choisie parmi quatre variantes (docs/art/sources/grenouille_sentinelle_pixellab_variantes.png, en
bas à gauche). La reprise (tools/art/reprise.py) retire son cadre, ramène ses couleurs à la palette et
la recadre deux fois, à son échelle d'origine (124×124 utiles), sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée : la pointe de la lance, la tour et la grenouille
  entière ;
- la vignette 36×36, celle de la mini-carte : le jingasa et le visage. Godot écrit le coût et les PV
  dans les 9 premiers pixels des deux coins du haut : la pointe du jingasa passe entre les deux cases,
  les yeux et la bouche sont dessous.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

FRAME = (17, 19, 28)                    # le cadre sombre de PixelLab, qui mord d'un pixel à droite
SOURCE = Source("grenouille_sentinelle_pixellab.png", content=(2, 2, 124, 124), frame=FRAME)

ILLUSTRATION: Box = (8, 6, 112, 96)     # la pointe de la lance, le toit de la tour, la grenouille jusqu'aux pieds
VIGNETTE: Box = (50, 25, 36, 36)        # la pointe du jingasa, les yeux, la gorge et le haut de l'armure
# À 16 couleurs, la gorge claire se fondrait dans le ciel et le pan sombre du jingasa dans un vert sombre.
VIGNETTE_KEEP = ("Contour 1", "Sauge 9", "Bois 2")

# Le fond du marais a les verts de la grenouille : le sujet (la grenouille et sa lance) est ce que son
# contour sombre enferme, dans cette zone.
SUBJECT = SOURCE.outlined_mask((18, 16, 70, 86))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = SOURCE.crop(VIGNETTE, SUBJECT)
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
