"""Buse Chasseresse : une buse trapue au plumage brun chaud, la tête ronde, l'œil sombre sous un sourcil
crème, le bec jaune, la large bande crème de la poitrine, un plastron d'acier barré d'une écharpe rouge,
une courte lance de chasse sur l'épaule et un filet roulé dans le dos. Posée bien d'aplomb sur une vieille
souche, à l'orée d'une forêt de pins au pied des montagnes, des feuilles d'automne au sol.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md
(docs/art/sources/buse_chasseresse_perchance.jfif), puis pixelisée par tools/art/pixelise.py. La reprise
(tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, sans jamais réduire notre pixel
art :
- l'illustration 112×96, celle de la carte zoomée, dans la version native 128×128 : la pointe de la
  lance, la buse entière et le dessus de la souche ;
- la vignette 36×36, celle de la mini-carte : la tête de profil, l'œil, le bec et la bande crème. À
  128×128, la tête fait près de 40 pixels et le bec sort du cadre : la vignette vient d'un second
  échantillonnage de l'image du générateur, plus grossier (80×80, buse_chasseresse_vignette_natif.png,
  `pixelise.py --largeur 80 --couleurs 32`), et non d'une réduction de l'illustration. L'œil est sous
  les coins du coût et des PV (les 9 premiers pixels du haut).
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "oiseaux"

# Pas de détourage : la carte est opaque, et l'image de Perchance n'a pas de contour sombre continu
# autour de l'oiseau (outlined_mask n'en retrouve que des morceaux).

SOURCE = Source("buse_chasseresse_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("buse_chasseresse_vignette_natif.png", content=(0, 0, 80, 80))

ILLUSTRATION: Box = (4, 2, 112, 96)     # la pointe de la lance, la tête, la queue, les serres sur la souche
VIGNETTE: Box = (30, 0, 36, 36)         # dans la version 80×80 : la tête, l'œil, le bec, la bande crème


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=("Contour 1",))
    return canvas
