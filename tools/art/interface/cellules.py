"""Cellules colorées des cartes : coût, portée, attaque, défense, PV.

Code couleur (docs/ART.md, section 3) : orange = coût, cyan = portée, rouge = attaque, bleu = défense,
vert = PV. Les Batraciens ont des cellules rondes, les Oiseaux des cellules anguleuses (écus, octogones).
Le centre de chaque cellule reste uni : Godot y écrit le chiffre.
"""
from __future__ import annotations

from pixel import Canvas

# outline, ombre, corps, lumière, éclat
STAT_RAMPS: dict[str, tuple[str, str, str, str, str]] = {
    "cout": ("roux_1", "roux_3", "roux_4", "roux_5", "roux_6"),
    "portee": ("vase_1", "portee_1", "portee_2", "portee_3", "brume_2"),
    "attaque": ("rouge_1", "rouge_1", "rouge_2", "rouge_3", "roux_6"),
    "defense": ("marine_1", "marine_2", "marine_3", "marine_4", "eau_4"),
    "pv": ("vase_1", "pv_1", "pv_2", "pv_3", "roseau_4"),
    # case vide (l'Attaque et la Portée d'un artéfact) : une alvéole creusée, relief inversé
    "vide": ("contour_1", "peau_grise_2", "contour_2", "contour_1", "contour_1"),
}


def _shape_cell(rows: list[str], stat: str) -> Canvas:
    o, s, b, l, e = STAT_RAMPS[stat]
    w, h = len(rows[0]), len(rows)
    c = Canvas(w, h)
    c.sprite(0, 0, rows, {"O": o, "S": s, "B": b, "L": l, "E": e})
    return c


# Mini-carte : 10x10.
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

# Carte zoomée : badges 16x16 (rond pour les Batraciens, écu pour les Oiseaux).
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
# Coût sur la carte zoomée : 14x14 (perle ronde / gemme octogonale).
COST_ROUND = [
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
COST_OCTO = [
    "...OOOOOOOO...",
    "..OELLLLLLSO..",
    ".OELBBBBBBBSO.",
    "OELBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBBSO",
    "OLBBBBBBBBBSSO",
    ".OSBBBBBBBBSO.",
    "..OSSSSSSSSO..",
    "...OOOOOOOO...",
]


def mini_cell(stat: str, people: str) -> Canvas:
    return _shape_cell(MINI_ANGULAR if people == "oiseaux" else MINI_ROUND, stat)


def zoom_badge(stat: str, people: str) -> Canvas:
    return _shape_cell(ZOOM_SHIELD if people == "oiseaux" else ZOOM_ROUND, stat)


def mini_empty(people: str) -> Canvas:
    """Case de stat que la carte n'a pas : même forme que les cellules du peuple, creuse et sombre."""
    return mini_cell("vide", people)


def zoom_empty(people: str) -> Canvas:
    return zoom_badge("vide", people)


def zoom_cost(people: str) -> Canvas:
    return _shape_cell(COST_OCTO if people == "oiseaux" else COST_ROUND, "cout")
