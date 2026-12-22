"""Soldat Salamandre Ancestrale : une salamandre géante du Japon, la tête large et plate marbrée d'or,
un petit œil sage aux reflets rouges, en vieille armure de samouraï noire et or envahie de mousse, un
katana tiré tenu bas. Derrière elle, une pagode dans la brume verte et un grand arbre moussu.

L'image vient de perchance.org (T37), générée par Gabriel sur le prompt de docs/art/prompts_pixellab.md,
puis pixelisée par tools/art/pixelise.py (--largeur 128 --couleurs 48 : docs/art/sources/
grande_salamandre_ancestrale_natif.png). L'image est très sombre et peu contrastée : la salamandre noire
devant le sous-bois sombre. La reprise (tools/art/reprise.py) ramène ses couleurs à la palette et la
recadre à son échelle, sans jamais la réduire :
- l'illustration 112×96, celle de la carte zoomée, dans l'image native 128×128 : la tête marbrée d'or
  devant le ciel clair, l'armure et la lame du katana, qui barre l'image en diagonale ; la pagode à
  gauche dit l'ancien temps ;
- la vignette 36×36, celle de la mini-carte, dans un autre échantillonnage de la même image du
  générateur, à 96×96 (grande_salamandre_ancestrale_vignette_natif.png). Ce n'est pas une réduction de
  notre pixel art mais un nouvel échantillonnage de l'image d'origine. Il est fait autrement que les
  autres : pixelise.py lit chaque case en son centre, et dans cette image sombre, aux traits fins plus
  petits que la case, le centre tombe presque toujours sur un trait noir ; à 128 comme à 96, la tête
  n'était plus qu'un bruit de pixels sombres où seuls l'œil et quelques taches d'or se voyaient. Chaque
  case est donc la moyenne de ses pixels (la tête grise se détache alors du sous-bois noir), en 32
  couleurs :
      Image.open("docs/art/sources/grande_salamandre_ancestrale_perchance.jfif").convert("RGB")
           .resize((96, 96), Image.BOX).quantize(32).convert("RGB")
  Le cadrage prend la tête, l'œil au milieu, le museau qui se découpe sur le ciel clair à gauche (c'est
  ce contraste qui fait lire la tête) et le haut de l'armure ; les cases du coût et des PV couvrent le
  feuillage au-dessus d'elle. La moyenne perd le marbré d'or du crâne (des points d'or reposés à la
  main faisaient des confettis) ; l'œil reçoit à la main son reflet blanc (`EYE_GLINT`), comme dans
  l'original.
"""
from __future__ import annotations

from px import Canvas
from reprise import Box, Source, limit_colors

PEUPLE = "batraciens"

SOURCE = Source("grande_salamandre_ancestrale_natif.png", content=(0, 0, 128, 128))
VIGNETTE_SOURCE = Source("grande_salamandre_ancestrale_vignette_natif.png", content=(0, 0, 96, 96))

ILLUSTRATION: Box = (8, 12, 112, 96)    # la tête devant le ciel, l'armure, la lame du katana, la pagode
VIGNETTE: Box = (34, 6, 36, 36)         # (image à 96) la tête, l'œil, le museau sur le ciel clair
EYE_GLINT = (17, 11)                    # le reflet blanc de l'œil, dans la vignette
GLINT = "Gris 11"

# Le ciel de brume vert menthe, entre la pagode et la tête, n'a pas sa couleur dans la palette : ses deux
# tons clairs tombaient sur un cyan (« Portée 3 », écart 4,9 et 5,9) et un jaune-vert (« Jade 6 », écart
# 6,2), deux taches criardes dans une image sourde. Ils prennent le vert pâle de la brume (« Brume 2 »).
RETINT = {"Portée 3": "Brume 2", "Jade 6": "Brume 2"}

# Le sujet (pour les silhouettes des aperçus) : ce que le contour sombre de la salamandre enferme.
SUBJECT = SOURCE.outlined_mask((44, 12, 72, 104))
VIGNETTE_SUBJECT = VIGNETTE_SOURCE.outlined_mask((32, 6, 60, 80))


def illustration() -> Canvas:
    canvas = SOURCE.crop(ILLUSTRATION, SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    limit_colors(canvas, 32, keep=("Contour 1",))
    return canvas


def vignette() -> Canvas:
    canvas = VIGNETTE_SOURCE.crop(VIGNETTE, VIGNETTE_SUBJECT)
    canvas.recolor(canvas.opaque(), lambda c: RETINT.get(c, c))
    canvas.put(*EYE_GLINT, GLINT)
    limit_colors(canvas, 16, keep=("Contour 1", GLINT))
    return canvas
