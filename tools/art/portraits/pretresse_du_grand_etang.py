"""Litoria, Prêtresse du Grand-Étang : une grenouille prêtresse à la peau vert tendre, la gorge jaune, de
grands yeux noirs aux reflets d'or, un collier de perles de bois, une robe blanche aux motifs d'eau bleus
nouée d'une ceinture rouge, debout sur une pierre plate, son bâton de perles à la main. Derrière elle, un
jardin d'eau sous la brume : des lanternes, un temple de bois, des nénuphars en fleur.

L'image vient de Perchance (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md (il
la garde telle quelle : il l'aime ainsi), pixelisée en 128×128 par tools/art/pixelise.py
(docs/art/sources/pretresse_du_grand_etang_natif.png). La reprise (tools/art/reprise.py) ramène ses
couleurs à la palette et la recadre, à son échelle, sans jamais réduire notre pixel art :
- l'illustration 112×96, la carte zoomée : la prêtresse entière, de la tête aux pieds sur sa pierre,
  avec le haut de son bâton et les lanternes à gauche, le temple à droite ;
- le portrait 64×64, détouré, pour l'écran d'avant-combat : la tête, le collier et le haut de la robe.
  Les contours de Perchance sont doux et le fond a les verts de la grenouille : ni le fond ni le contour
  ne la séparent d'eux-mêmes (subject_mask et outlined_mask fuient). La silhouette est donc tracée à
  la main, sur l'image native, en un polygone qui suit son contour sombre ;
- la vignette 36×36, la mini-carte : la tête est trop large pour 36 pixels à l'échelle du 128×128
  (52 pixels d'une joue à l'autre). Elle est cadrée dans une autre pixelisation de la même image de
  Perchance, plus grossière (80×80 : docs/art/sources/pretresse_du_grand_etang_vignette_natif.png, faite
  par pixelise.py --largeur 80 --couleurs 32). C'est un nouvel échantillonnage de l'image du générateur,
  pas une réduction de notre pixel art. Comparée aux pixelisations en 128, 96 et 64, c'est la plus
  lisible : la tête entière, les yeux grands, le collier et le rouge de la robe. Le jeu peint le coût et
  les PV sur les 9 premiers pixels des deux coins du haut : les yeux sont juste dessous.
"""
from __future__ import annotations

from px import Canvas, polygon
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("pretresse_du_grand_etang_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("pretresse_du_grand_etang_vignette_natif.png", content=(0, 0, 80, 80))

ILLUSTRATION: Box = (8, 12, 112, 96)    # le haut du bâton et les lanternes, la tête, les pieds sur la pierre
PORTRAIT: Box = (32, 22, 64, 64)        # la tête, le collier et le haut de la robe, les manches aux bords
VIGNETTE: Box = (23, 10, 36, 36)        # dans le 80×80 : le haut de la tête, les yeux, la gorge, le collier

# La silhouette du buste, sur son contour sombre (pixels de l'image native ; un pixel est dedans si son
# centre l'est). Les manches et la robe sortent du portrait par les bords et le bas.
BUST = [(30, 92), (30, 57), (32, 55), (35, 53), (37, 51), (38, 48), (38, 42), (40, 40), (40, 31), (41, 28),
        (43, 25), (44, 24), (51, 24), (53, 25), (55, 26), (56, 27), (64, 27), (66, 26), (69, 25), (71, 24),
        (79, 24), (82, 26), (84, 28), (84, 40), (86, 40), (86, 44), (88, 44), (88, 51), (91, 53), (95, 56),
        (100, 59), (100, 92)]
SUBJECT = polygon(BUST)

# L'ombre de la gorge, un jaune kaki (167, 157, 89), est la seule couleur de l'image native à tomber sur
# « Sauge 6 », un gris-vert (écart 5,0) : la gorge jaune de Litoria avait un bas gris. Dans l'illustration
# et le portrait, elle prend « Roseau 4 », un kaki jaune (écart 6,0), de la famille de la gorge.
RETINT = {"Sauge 6": "Roseau 4"}
# Les couleurs de la peau, que limit_colors fondait l'une dans l'autre : le jaune de la gorge
# (« Jaune 4 ») dans le reflet vert pâle des paupières (« Jade 6 »), ou l'inverse dans le portrait, et le
# vert moyen de la peau (« Vert tendre ») dans un gris-vert.
SKIN_KEEP = ("Contour 1", "Jaune 4", "Jade 6", "Vert tendre", "Roseau 4")
# L'illustration garde aussi le vert des feuillages et le bleu-vert de l'eau : sinon, la place prise par
# la peau fondait l'un dans l'autre.
ILLUSTRATION_KEEP = SKIN_KEEP + ("Vase 5", "Portée 1")
# La vignette (16 couleurs) n'a pas la place de l'ombre kaki : le visage vert s'y fondait. Elle garde le
# jaune de la gorge, le ciel pâle, le vert gris du fond (qui virait sinon au vert vif) et le bleu du
# tatouage du front.
VIGNETTE_KEEP = ("Contour 1", "Jaune 4", "Jade 6", "Matin 1", "Portée 2")


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=ILLUSTRATION_KEEP)
    return canvas


def portrait() -> Canvas:
    canvas = SOURCE.crop(PORTRAIT, SUBJECT, cut_out=True)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=SKIN_KEEP)
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE)
    limit_colors(canvas, 16, keep=VIGNETTE_KEEP)
    return canvas
