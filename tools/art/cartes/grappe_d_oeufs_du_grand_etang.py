"""Grappe d'Œufs du Grand-Étang : la ponte sacrée du royaume, une relique. Une vingtaine d'œufs ronds,
blanc menthe translucides, chacun avec son point noir, serrés dans une corde sacrée (shimenawa) de paille
dorée tressée qui en fait le tour deux fois ; sous l'eau, sur un fond vert qui fonce vers le bas, avec
quelques bulles vertes.

Artéfact biologique (Engager : invoquez un jeton Têtard). L'image vient de perchance.org, générée par
Gabriel avec un prompt court et très concret (le nombre d'œufs, leur forme, leur taille, un seul point par
œuf), et tout ce qu'il ne voulait pas dans l'« anti description » de Perchance (les deux textes sont dans
data/images/CREDITS.md). Elle remplace la grappe dessinée par le calcul (T33). La reprise
(tools/art/reprise.py) ramène ses couleurs à la palette et la recadre, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans une pixelisation à 112×112 (pixelise.py
  --largeur 112 --couleurs 48 : docs/art/sources/grappe_d_oeufs_du_grand_etang_natif.png). Ce n'est pas
  une réduction de notre pixel art mais un échantillonnage de l'image d'origine, comme les vignettes de
  T37 : la grappe remplit tout le carré de Perchance, et à 128 elle fait environ 120×105 pixels. La
  fenêtre de la carte zoomée (112×96 : son type, « Artéfact biologique », tient sur une ligne) en perdait
  alors le bas de la corde ou les œufs du sommet, et les deux côtés : la relique ne se lisait plus comme
  un objet entier. À 112, la grappe tient en entier : les œufs du sommet, les deux tours de corde, le bas
  de l'anneau ;
- la vignette 36×36, celle de la mini-carte, dans une pixelisation plus grossière de la même image
  (--largeur 52 --couleurs 32 : grappe_d_oeufs_du_grand_etang_vignette_natif.png). On y voit des œufs
  ronds au-dessus et au-dessous du premier tour de corde, et le second tour en bas : des œufs tenus par
  une corde. À 64 ou 72, les œufs sont plus gros mais la corde n'est plus qu'une bande ; à 44, la
  grappe entière tient, mais les œufs ne font plus que 5 pixels et se fondent. Les cases du coût et des
  PV couvrent des œufs du haut.

Les couleurs : les œufs blanc menthe n'avaient pas leur teinte dans la palette ; leurs trois tons clairs
tombaient sur un blanc bleuté (« Gris 10 »), un gris vert (« Brume 2 ») et le cyan de la Portée
(« Portée 3 »), et la grappe virait au bleu glacé. Ils ont rejoint la palette (« Œuf 1 » à « Œuf 3 »),
réservés à cette image (reprise.RESERVED : sinon des tons de 30 autres images y tombaient, qui
changeaient). Le reste se corrige ici, sans toucher la palette (`RETINT`).
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

EGGS = ("Œuf 1", "Œuf 2", "Œuf 3")      # les trois blancs menthe des œufs, réservés à cette image

SOURCE = Source("grappe_d_oeufs_du_grand_etang_natif.png", content=(0, 0, 112, 112), reserved=EGGS)
VIGNETTE_SOURCE = Source("grappe_d_oeufs_du_grand_etang_vignette_natif.png", content=(0, 0, 52, 52),
                         reserved=EGGS)

ILLUSTRATION: Box = (0, 10, 112, 96)    # la grappe entière : les œufs du sommet, les deux tours de corde
VIGNETTE: Box = (8, 12, 36, 36)         # (image à 52) des œufs au-dessus et au-dessous de la corde

# Des tons qui viraient. Le bleu nuit du fond tombait sur un gris presque noir (« Acier 1 ») dans
# l'illustration et sur un violet (« Violet 2 ») dans la vignette : il prend le bleu nuit de la palette
# (« Marine 1 »). Les ombres brunes de la corde tombaient sur des gris verts et un kaki (« Peau grise 3 »,
# « Sauge 3 », « Sauge 7 ») : elles prennent les bruns du bois et de la paille. L'ombre des œufs du bas
# tombait sur le cyan de la Portée (« Portée 2 ») : elle prend le vert d'eau du matin (« Matin 2 »).
RETINT = {"Acier 1": "Marine 1", "Violet 2": "Marine 1", "Peau grise 3": "Bois 3", "Sauge 3": "Bois 3",
          "Sauge 7": "Brun 6", "Portée 2": "Matin 2"}
KEEP = ("Marine 1",) + EGGS

# Le sujet (pour les silhouettes des aperçus) : le fond sombre a les couleurs des ombres de la grappe, les
# masques de reprise.py fuient ; le contour de la grappe est tracé à la main, dans l'image à 112.
OUTLINE = [(30, 20), (38, 13), (52, 11), (68, 12), (84, 16), (92, 24), (102, 27), (107, 36), (109, 52),
           (110, 70), (106, 86), (96, 98), (80, 104), (56, 106), (34, 104), (18, 98), (8, 88), (3, 72),
           (4, 52), (8, 36), (14, 28), (24, 24)]
SUBJECT = polygon(OUTLINE)
VIGNETTE_SUBJECT = polygon([(round(x * 52 / 112), round(y * 52 / 112)) for (x, y) in OUTLINE])


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=KEEP)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 16, keep=KEEP)
    return canvas
