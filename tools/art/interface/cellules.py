"""Cases colorées des cartes (T21, anatomie de la bible, section 6) : coût, PV, attaque, défense, portée,
et les cartouches du bas de la carte zoomée.

Code couleur (docs/ART.md, section 3) : orange clair = coût (le même que la ressource), vert = PV,
rouge = attaque, bleu = défense, cyan = portée. Le coût est un rond orange clair pour tous les peuples (la
même forme que l'icône de la ressource) ; les PV de la carte zoomée, un cœur vert. Les autres cases suivent
le peuple : rondes pour les Batraciens (et les jetons), anguleuses pour les Oiseaux (écus, octogones).
Le centre de chaque case reste uni : Godot y écrit le chiffre, cerné d'un pixel sombre.

Godot pose ces cases par-dessus le cadre (le cadre n'en contient aucune) : seulement celles des stats que
la carte a. Un artéfact n'a donc ni case d'attaque ni case de portée.
"""
from __future__ import annotations

from pixel import Canvas

# contour, ombre, corps, lumière, éclat
STAT_RAMPS: dict[str, tuple[str, str, str, str, str]] = {
    "cout": ("roux_2", "roux_5", "roux_6", "roux_7", "gris_11"),
    "pv": ("vase_1", "pv_1", "pv_2", "pv_3", "roseau_4"),
    "attaque": ("rouge_1", "rouge_1", "rouge_2", "rouge_3", "roux_6"),
    "defense": ("marine_1", "marine_2", "marine_3", "marine_4", "eau_4"),
    "portee": ("vase_1", "portee_1", "portee_2", "portee_3", "brume_2"),
}
# Les stats du bandeau de la mini-carte et des cartouches de la carte zoomée.
BAND_STATS = ("attaque", "defense", "portee")


def _shape_cell(rows: list[str], stat: str) -> Canvas:
    o, s, b, l, e = STAT_RAMPS[stat]
    w, h = len(rows[0]), len(rows)
    c = Canvas(w, h)
    c.sprite(0, 0, rows, {"O": o, "S": s, "B": b, "L": l, "E": e})
    return c


# Mini-carte : 10x10.
MINI_DISC = [
    "...OOOO...",
    ".OOELLLOO.",
    ".OELBBBSO.",
    "OELBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBSSO",
    ".OSBBBSSO.",
    ".OOSSSSOO.",
    "...OOOO...",
]
MINI_ROUND = [
    "..OOOOOO..",
    ".OELLLLLO.",
    "OELBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBSSO",
    ".OSSSSSSO.",
    "..OOOOOO..",
]
MINI_ANGULAR = [
    ".OOOOOOOO.",
    "OELLLLLLSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OLBBBBBBSO",
    "OSSSSSSSSO",
    ".OOOOOOOO.",
]

# Carte zoomée : badges 16x16 (rond pour les Batraciens et les jetons, écu pour les Oiseaux).
ZOOM_ROUND = [
    ".....OOOOOO.....",
    "...OOELLLLLOO...",
    "..OELLLLLLLLSO..",
    ".OELLBBBBBBBSSO.",
    ".OLLBBBBBBBBBSO.",
    "OLLBBBBBBBBBBSSO",
    "OLLBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBSSO",
    ".OLBBBBBBBBBBSO.",
    ".OSBBBBBBBBBSSO.",
    "..OSSBBBBBSSSO..",
    "...OOSSSSSSOO...",
    ".....OOOOOO.....",
]
ZOOM_SHIELD = [
    "OOOOOOOOOOOOOOOO",
    "OELLLLLLLLLLLLSO",
    "OLLBBBBBBBBBBSSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBBSO",
    "OLBBBBBBBBBBBSSO",
    ".OLBBBBBBBBBBSO.",
    ".OLBBBBBBBBBBSO.",
    "..OLBBBBBBBBSO..",
    "...OSBBBBBBSO...",
    "....OOSSSSOO....",
    "......OOOO......",
]
# Coût sur la carte zoomée : 14x14, un rond (le même pour tous les peuples, comme la ressource).
ZOOM_DISC = [
    "....OOOOOO....",
    "..OOELLLLLOO..",
    ".OELLLLLLLLSO.",
    ".OLLBBBBBBBSO.",
    "OLLBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBSSO",
    ".OLBBBBBBBBSO.",
    ".OSSBBBBBBSSO.",
    "..OOSSSSSSOO..",
    "....OOOOOO....",
]
# PV sur la carte zoomée : 14x14, un cœur vert. Le chiffre s'écrit dans sa partie large (lignes 2 à 10).
ZOOM_HEART = [
    "..OOO....OOO..",
    ".OELLO..OLLSO.",
    "OELLLLOOLLLBSO",
    "OLLLBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBSSO",
    ".OBBBBBBBBBSO.",
    ".OSBBBBBBBSSO.",
    "..OSBBBBBSSO..",
    "...OSBBBSSO...",
    "....OSBSSO....",
    ".....OSSO.....",
    "......OO......",
]


def mini_cost() -> Canvas:
    """Le coût de la mini-carte : un rond orange clair, le même pour tous les peuples."""
    return _shape_cell(MINI_DISC, "cout")


def zoom_cost() -> Canvas:
    return _shape_cell(ZOOM_DISC, "cout")


def zoom_hp() -> Canvas:
    """Les PV de la carte zoomée : un cœur vert, le même pour tous les peuples."""
    return _shape_cell(ZOOM_HEART, "pv")


def mini_cell(stat: str, people: str) -> Canvas:
    """Une case 10x10 de la mini-carte : PV (en haut à droite), attaque, défense ou portée (le bandeau)."""
    return _shape_cell(MINI_ANGULAR if people == "oiseaux" else MINI_ROUND, stat)


def zoom_badge(stat: str, people: str) -> Canvas:
    """Une pastille 16x16 d'un cartouche de la carte zoomée : attaque, défense ou portée."""
    return _shape_cell(ZOOM_SHIELD if people == "oiseaux" else ZOOM_ROUND, stat)


# --------------------------------------------------------------------------- cartouches de la carte zoomée
# Un cartouche : un panneau creusé dans la plaque du bas, où Godot pose, pour chaque stat, son icône 8x8 puis
# sa pastille 16x16 et son chiffre. Le double (59x20) tient l'Attaque et la Défense, le simple (31x20) la
# Portée (ou la seule Défense d'un artéfact). Les emplacements, dans le repère du cartouche : icône à (3, 6),
# pastille à (12, 2), le second tous les 28 px (ScreenLayout.BIG_SLOT_*).
CARTOUCHE_DOUBLE = (59, 20)
CARTOUCHE_SINGLE = (31, 20)

CARTOUCHE_MATERIALS = {
    # contour, bord clair (bas, droite), bord sombre (haut, gauche), fond, filet du fond, éclat des coins
    "batraciens": ("contour_1", "sauge_4", "sauge_1", "vase_1", "vase_2", "roseau_3"),
    "oiseaux": ("contour_1", "acier_6", "acier_2", "contour_2", "acier_1", "rouge_3"),
    "neutre": ("contour_1", "peau_grise_5", "peau_grise_1", "contour_2", "contour_3", "peau_grise_6"),
}


def zoom_cartouche(people: str, double: bool) -> Canvas:
    w, h = CARTOUCHE_DOUBLE if double else CARTOUCHE_SINGLE
    o, light, dark, fill, line, accent = CARTOUCHE_MATERIALS[people]
    c = Canvas(w, h, fill)
    # creusé : ombre en haut et à gauche, lumière en bas et à droite
    c.frame(0, 0, w, h, o)
    c.hline(1, w - 2, 1, dark)
    c.vline(1, 1, h - 2, dark)
    c.hline(2, w - 2, h - 2, light)
    c.vline(w - 2, 2, h - 2, light)
    c.hline(2, w - 3, 2, line)
    # coins arrondis
    for (x, y) in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        c.put(x, y, None)
    # petits clous aux coins (Batraciens : nœuds de roseau ; Oiseaux : rivets rouges, T25 ; jetons : pierre)
    for (x, y) in ((2, h - 3), (w - 3, 2)):
        c.put(x, y, accent)
    if double:
        # un filet entre les deux stats
        sep = 29
        c.vline(sep, 3, h - 4, dark)
        c.vline(sep + 1, 3, h - 4, light if people != "oiseaux" else line)
    return c
