"""Les marqueurs de statut de la carte zoomée (T21, bible section 6) : 16x16, plus grands que les icônes
8x8 de la mini-carte, pour ressortir d'un coup d'œil sur la carte du panneau de droite.

- Poison : un crâne d'os dans un cercle vert ; des bulles de poison vertes remontent du bas du cercle,
  traversent le crâne (on les voit dans son nez) et ressortent par ses yeux. Vertes comme son icône et
  ses bulles de particules (T28 : elles étaient violettes) : vert acide sur le vert sombre du cercle, vert
  profond dans le blanc de l'os, pour ressortir sur l'un comme sur l'autre.
- Hémorragie : une goutte de sang dans un cercle noir ; le sang goutte sous sa pointe arrondie.
- Vol : une aile blanche sur un rond bleu ciel. Engagée : un sablier d'or sur un rond d'acier.

Chaque marqueur animé est une planche d'images 16x16 posées côte à côte (4 images, bible section 8 :
« 2 à 4 images ») ; un marqueur fixe n'en a qu'une. L'image 0 est celle du repos : c'est elle que montre
la carte quand rien ne bouge (échelle de temps nulle), et elle dit le statut à elle seule. Godot choisit
l'image (src/ui/big_card_view.gd, AnimationSettings.STATUS_*) et la pose à un pixel entier, sans la
tourner ni l'agrandir.
"""
from __future__ import annotations

from pixel import Canvas

SIZE = 16

DISC = [
    ".....oooooo.....",
    "...oo......oo...",
    "..o..........o..",
    ".o............o.",
    ".o............o.",
    "o..............o",
    "o..............o",
    "o..............o",
    "o..............o",
    "o..............o",
    "o..............o",
    ".o............o.",
    ".o............o.",
    "..o..........o..",
    "...oo......oo...",
    ".....oooooo.....",
]


def disc(outline: str, rim_light: str, body: str, rim_dark: str) -> Canvas:
    """Un rond 16x16 : contour, lumière du bord en haut à gauche, corps, ombre du bord en bas à droite."""
    c = Canvas(SIZE, SIZE)
    inside: set[tuple[int, int]] = set()
    for y, row in enumerate(DISC):
        xs = [x for x, ch in enumerate(row) if ch == "o"]
        for x in xs:
            c.put(x, y, outline)
        if len(xs) >= 2:
            for x in range(xs[0] + 1, xs[-1]):
                if row[x] == ".":
                    inside.add((x, y))
    for (x, y) in inside:
        c.put(x, y, body)
    # le bord intérieur : clair en haut à gauche, sombre en bas à droite
    for (x, y) in inside:
        edge = any((x + dx, y + dy) not in inside for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if edge:
            c.put(x, y, rim_light if (x + y) < 15 else rim_dark)
    return c


# --------------------------------------------------------------------------- poison
SKULL = [
    "..wwwwww..",
    ".wwwwwwwws",
    "wwwwwwwwws",
    "wwkkwwkkws",
    "wwkkwwkkws",
    "wwwwwwwwss",
    ".wwwnnwws.",
    "..wwwwws..",
    "..wtwtws..",
]
SKULL_X, SKULL_Y = 3, 2
# les yeux et le nez dans le repère du crâne
EYES = ((2, 3), (3, 3), (2, 4), (3, 4), (6, 3), (7, 3), (6, 4), (7, 4))
NOSE = ((4, 6), (5, 6))
POISON_KEYS = {"w": "gris_10", "s": "gris_7", "k": "contour_1", "n": "contour_1", "t": "gris_5"}
# Une bulle : b son corps, a son reflet (en haut à gauche), c son ombre (en bas à droite). Sur le cercle
# vert sombre (pv_2), un vert acide qui s'en détache ; dans l'os blanc, un vert profond.
DISC_BUBBLE = {"b": "jade_5", "a": "jade_6", "c": "pv_3"}
BONE_BUBBLE = {"b": "pv_2", "a": "pv_3", "c": "pv_1"}


def _poison_base() -> Canvas:
    c = disc("vase_1", "pv_3", "pv_2", "pv_1")
    c.sprite(SKULL_X, SKULL_Y, SKULL, POISON_KEYS)
    return c


def _bubble(c: Canvas, x: int, y: int, big: bool, keys: dict[str, str]) -> None:
    """Une bulle verte : 3x3 ronde (reflet en haut à gauche, ombre en bas à droite), ou 2x2."""
    if big:
        c.sprite(x, y, [".b.", "bab", ".bc"], keys)
    else:
        c.sprite(x, y, ["ab", "bc"], keys)


def _green_nose(c: Canvas) -> None:
    """Le nez s'emplit de vert : la bulle passe dedans."""
    c.put(SKULL_X + NOSE[0][0], SKULL_Y + NOSE[0][1], BONE_BUBBLE["a"])
    c.put(SKULL_X + NOSE[1][0], SKULL_Y + NOSE[1][1], BONE_BUBBLE["b"])


def poison_frames() -> list[Canvas]:
    frames = []
    # 0 : le repos. Une bulle monte du bas du cercle, sous la mâchoire.
    c = _poison_base()
    _bubble(c, 7, 12, True, DISC_BUBBLE)
    frames.append(c)
    # 1 : la bulle traverse le crâne (son nez s'emplit de vert) ; une autre naît au fond du cercle.
    c = _poison_base()
    _green_nose(c)
    _bubble(c, 9, 12, False, DISC_BUBBLE)
    frames.append(c)
    # 2 : elle ressort par les yeux (les orbites vertes) ; la seconde passe dans le nez.
    c = _poison_base()
    for (x, y) in EYES:
        c.put(SKULL_X + x, SKULL_Y + y, BONE_BUBBLE["b"])
    for (x, y) in ((2, 3), (6, 3)):
        c.put(SKULL_X + x, SKULL_Y + y, BONE_BUBBLE["a"])
    for (x, y) in ((3, 4), (7, 4)):
        c.put(SKULL_X + x, SKULL_Y + y, BONE_BUBBLE["c"])
    _green_nose(c)
    frames.append(c)
    # 3 : sorties des yeux, deux bulles montent devant le front, vers le haut du cercle.
    c = _poison_base()
    _bubble(c, SKULL_X + 1, SKULL_Y + 0, True, BONE_BUBBLE)
    _bubble(c, SKULL_X + 6, SKULL_Y + 0, False, BONE_BUBBLE)
    frames.append(c)
    return frames


# --------------------------------------------------------------------------- hémorragie
DROP = [
    "...hh...",
    "..hhRo..",
    "..hRRo..",
    ".hRRRRo.",
    ".WRRRRo.",
    "hWRRRRSo",
    "hRRRRRSo",
    ".RRRRSo.",
    "..RSSo..",
]
DROP_X, DROP_Y = 4, 2
DROP_KEYS = {"h": "rouge_3", "R": "rouge_2", "S": "rouge_1", "o": "rouge_1", "W": "gris_10"}


def _blood_base() -> Canvas:
    c = disc("contour_1", "gris_1", "contour_2", "contour_3")
    c.sprite(DROP_X, DROP_Y, DROP, DROP_KEYS)
    return c


def hemorrhage_frames() -> list[Canvas]:
    frames = []
    tip_x = DROP_X + 3
    tip_y = DROP_Y + len(DROP)
    # 0 : le repos, la goutte.
    frames.append(_blood_base())
    # 1 : une perle de sang gonfle sous la goutte.
    c = _blood_base()
    c.put(tip_x, tip_y, "rouge_2")
    c.put(tip_x + 1, tip_y, "rouge_1")
    frames.append(c)
    # 2 : la perle se détache et tombe.
    c = _blood_base()
    c.put(tip_x, tip_y + 1, "rouge_3")
    c.put(tip_x + 1, tip_y + 1, "rouge_2")
    c.put(tip_x, tip_y + 2, "rouge_2")
    c.put(tip_x + 1, tip_y + 2, "rouge_1")
    frames.append(c)
    # 3 : elle s'écrase au bas du cercle.
    c = _blood_base()
    for x in range(tip_x - 1, tip_x + 3):
        c.put(x, 14, "rouge_1" if x in (tip_x - 1, tip_x + 2) else "rouge_2")
    frames.append(c)
    return frames


# --------------------------------------------------------------------------- vol, engagée
WING = [
    "..........ww",
    "........wwww",
    "......wwwwws",
    "....wwwwwws.",
    "...wwwwwss..",
    "..wwws.ws...",
    ".wws.ws.s...",
    "ws..ws.s....",
    "s..s........",
]


def flying() -> Canvas:
    c = disc("eau_1", "eau_4", "eau_3", "eau_2")
    c.sprite(2, 3, WING, {"w": "gris_10", "s": "gris_7"})
    return c


HOURGLASS = [
    "GGGGGGGG",
    ".oLeeeo.",
    ".oLeeeo.",
    "..oLso..",
    "...os...",
    "..oese..",
    ".oLssso.",
    ".osssso.",
    "GGGGGGGS",
]


def tapped() -> Canvas:
    c = disc("acier_1", "acier_5", "acier_3", "acier_2")
    c.sprite(4, 3, HOURGLASS, {"G": "or_3", "S": "or_2", "o": "contour_1", "L": "gris_8", "e": "acier_2",
                               "s": "or_5"})
    return c


# --------------------------------------------------------------------------- planches
MARKERS: dict[str, list] = {}


def sheet(frames: list[Canvas]) -> Canvas:
    out = Canvas(SIZE * len(frames), SIZE)
    for i, frame in enumerate(frames):
        out.paste(frame, i * SIZE, 0)
    return out


def all_sheets() -> dict[str, Canvas]:
    """Nom du fichier (sans .png) -> planche."""
    return {
        "poison": sheet(poison_frames()),
        "hemorragie": sheet(hemorrhage_frames()),
        "vol": sheet([flying()]),
        "engage": sheet([tapped()]),
    }
