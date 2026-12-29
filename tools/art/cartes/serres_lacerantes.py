"""Serres Lacérantes : trois grandes griffures parallèles, blanches au cœur et bordées de rouge, déchirent
en diagonale un ciel de nuit ; des éclats rouges en jaillissent. Quelques plumes blanches flottent. En
bas, des silhouettes d'arbres sur une crête et des montagnes que la lueur rouge éclaire.

Sort normal (infligez 2 dégâts à une créature). L'image vient de perchance.org, générée par Gabriel le
23 décembre 2026 d'après le prompt de docs/art/prompts_pixellab.md ; elle remplace les serres dessinées
par le calcul en T33 (une serre gainée d'acier devant trois griffures). La reprise
(tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 (pixelise.py --largeur 128
  --couleurs 48 : docs/art/sources/serres_lacerantes_natif.png) : les trois griffures en entier, de leur
  pointe en haut à droite à leur pointe en bas à gauche (97 lignes : une ligne de bout se perd), les
  plumes, le haut de la crête. « Sort normal » tient sur une ligne ; sur la carte zoomée d'un sort, rien
  ne couvre l'illustration ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 56 --couleurs 32 : serres_lacerantes_vignette_natif.png), un nouvel échantillonnage de
  l'image d'origine, pas une réduction : le milieu des trois griffures. À 64, la griffure du milieu
  remplissait le cadre et les deux autres en sortaient ; à 48, elles s'amincissaient. La case du coût ne
  couvre que le ciel.

Les couleurs : la nuit et le blanc des griffures tombent à moins de 3 de la palette, leur rouge à moins
de 6, sans changer de teinte ; rien à retoucher. Dans la vignette, à 16 couleurs, le blanc et le rouge
vif des griffures restent (`keep`). Aucune couleur ajoutée.
"""
from __future__ import annotations

import math

from px import Canvas
from reprise import Box, Source, limit_colors, oklab

PEUPLE = "oiseaux"

SOURCE = Source("serres_lacerantes_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("serres_lacerantes_vignette_natif.png", content=(0, 0, 56, 56))

ILLUSTRATION: Box = (8, 7, 112, 96)     # les trois griffures, les plumes, le haut de la crête
VIGNETTE: Box = (8, 6, 36, 36)          # (image à 56) le milieu des trois griffures

# Le sujet (pour les silhouettes des aperçus) : les griffures et les plumes, blanches ou d'un rouge vif sur
# la nuit sombre.
LIGHT, CHROMA = 0.62, 0.13              # clarté et saturation OKLab au-dessus desquelles un pixel en est


def slashes(source: Source) -> frozenset[tuple[int, int]]:
    def bright(rgb: tuple[int, int, int]) -> bool:
        lightness, a, b = oklab(rgb)
        return lightness >= LIGHT or math.hypot(a, b) >= CHROMA
    return frozenset((x, y) for y in range(source.h) for x in range(source.w) if bright(source.rgb[y][x]))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, slashes(SOURCE))
    limit_colors(canvas, 32)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, slashes(VIGNETTE_SOURCE))
    limit_colors(canvas, 16, keep=("Gris 10", "Rouge vif"))
    return canvas
