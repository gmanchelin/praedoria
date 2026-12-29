"""Icônes 8x8, compteurs d'objectif 12x12 et emblèmes 16x16.

Chaque icône a un contour sombre (jamais noir pur) pour se lire sur le décor comme sur les cadres,
4 ou 5 couleurs, une silhouette franche, la lumière en haut à gauche.
"""
from __future__ import annotations

from pixel import Canvas


def icon(rows: list[str], keys: dict[str, str]) -> Canvas:
    c = Canvas(len(rows[0]), len(rows))
    c.sprite(0, 0, rows, keys)
    return c


ICONS: dict[str, tuple[list[str], dict[str, str]]] = {
    # épée en diagonale, pointe en haut à droite
    "attaque": ([
        ".....ooo",
        "....oLSo",
        "...oLSo.",
        "o.oLSo..",
        "oGoSo...",
        ".oGo....",
        ".oBGo...",
        "oGooGo..",
    ], {"o": "contour_1", "L": "gris_10", "S": "gris_5", "G": "or_3", "B": "roux_3"}),
    # écu bleu à bordure d'acier
    "defense": ([
        "oooooooo",
        "oLLLLLLo",
        "oLHBBBSo",
        "oLBBBBSo",
        "oLBBBBSo",
        ".oLBBSo.",
        "..oLSo..",
        "...oo...",
    ], {"o": "contour_1", "L": "gris_7", "S": "gris_4", "B": "marine_3", "H": "marine_4"}),
    # cœur rouge, éclat en haut à gauche
    "pv": ([
        ".oo..oo.",
        "oHRooRRo",
        "oHRRRRRo",
        "oRRRRRSo",
        ".oRRRSo.",
        "..oRSo..",
        "...oo...",
        "........",
    ], {"o": "contour_1", "H": "rouge_3", "R": "rouge_2", "S": "rouge_1"}),
    # œil (T21, bible section 6) : un œil en amande, l'iris cyan de la portée, éclat en haut à gauche
    "portee": ([
        "........",
        "..oooo..",
        ".oWCCWo.",
        "oWCkkCWo",
        "oWCkHCWo",
        ".oWCCWo.",
        "..oooo..",
        "........",
    ], {"o": "contour_1", "W": "gris_10", "C": "portee_2", "k": "contour_1", "H": "brume_2"}),
    # ressource (T21) : un rond orange clair, le même orange et la même forme que la case du coût des cartes
    "ressource": ([
        "..oooo..",
        ".oELLLo.",
        "oELBBBSo",
        "oLBBBBSo",
        "oLBBBBSo",
        "oLBBBSSo",
        ".oSSSSo.",
        "..oooo..",
    ], {"o": "roux_2", "E": "gris_11", "L": "roux_7", "B": "roux_6", "S": "roux_5"}),
    # ressource dépensée : le même rond, creux et éteint
    "ressource_vide": ([
        "..oooo..",
        ".oDDDDo.",
        "oDccccLo",
        "oDccccLo",
        "oDccccLo",
        "oDccccLo",
        ".oLLLLo.",
        "..oooo..",
    ], {"o": "roux_1", "D": "contour_2", "c": "peau_grise_1", "L": "roux_3"}),
    # Vol : une aile déployée, ses rémiges en bas à gauche (la même qu'avant T21 : elle se lisait bien)
    "vol": ([
        "......oo",
        "....ooLo",
        "..ooLLLo",
        ".oLLLLSo",
        "oLLLSSo.",
        "oLSSoSo.",
        ".oSoSo..",
        "..o.o...",
    ], {"o": "contour_1", "L": "gris_10", "S": "gris_5"}),
    # poison (T21) : un crâne d'os dans un cercle vert
    "poison": ([
        "..oooo..",
        ".oGGGGo.",
        "oGwwwwGo",
        "oGkwwkGo",
        "oGwwwwGo",
        "oGGwwGGo",
        ".oGGGGo.",
        "..oooo..",
    ], {"o": "vase_1", "G": "pv_2", "w": "gris_10", "k": "contour_1"}),
    # hémorragie (T21) : une goutte de sang dans un cercle noir
    "hemorragie": ([
        "..oooo..",
        ".oDDHDo.",
        "oDDHRDDo",
        "oDHRRRDo",
        "oDRRRSDo",
        "oDDRSDDo",
        ".oDDDDo.",
        "..oooo..",
    ], {"o": "contour_1", "D": "contour_3", "H": "rouge_3", "R": "rouge_2", "S": "rouge_1"}),
    # engagé : sablier (la carte attend son prochain tour)
    "engage": ([
        "oooooooo",
        "oGGGGGSo",
        ".oLeeeo.",
        "..oLso..",
        "..oeso..",
        ".oLssso.",
        "oGGGGGSo",
        "oooooooo",
    ], {"o": "contour_1", "G": "or_3", "S": "or_3", "L": "gris_8", "e": "gris_2", "s": "or_5"}),
    # journal du combat (T20) : une feuille de parchemin écrite, trois lignes d'encre
    "journal": ([
        ".oooooo.",
        "oPPPPPSo",
        "oPwwwwSo",
        "oPPPPPSo",
        "oPwwwSSo",
        "oPPPPPSo",
        "oPwwSSSo",
        ".oooooo.",
    ], {"o": "contour_1", "P": "roux_7", "S": "roux_6", "w": "bois_2"}),
    # menu (T20) : une roue dentée d'acier ; à 8x8, un contour autour des dents les effacerait, seul le
    # moyeu est cerné
    "reglages": ([
        "..L..S..",
        ".LLLLSS.",
        "LLLooSSS",
        ".Lo..oS.",
        ".Lo..oS.",
        "LMSooSSS",
        ".MSSSSS.",
        "..S..S..",
    ], {"o": "contour_1", "L": "acier_6", "S": "acier_4", "M": "acier_5"}),
    # verrou (T29) : un cadenas, l'anse d'acier sur un corps de laiton percé de sa serrure ; à côté de la
    # carte zoomée, il dit qu'elle est verrouillée dans le panneau de droite
    "verrou": ([
        "..oooo..",
        ".oLLLSo.",
        ".oLooSo.",
        "oooooooo",
        "oGGGGGDo",
        "oGGkGGDo",
        "oGGGGDDo",
        ".oooooo.",
    ], {"o": "contour_1", "L": "acier_6", "S": "acier_4", "G": "or_5", "D": "or_3", "k": "contour_1"}),
}


def make_icon(name: str) -> Canvas:
    rows, keys = ICONS[name]
    return icon(rows, keys)


# --------------------------------------------------------------------------- compteurs 12x12
PAIX = [
    "............",
    ".....aa.....",
    "....abba....",
    "..a.abba.a..",
    ".abaabbaaba.",
    ".abbacdabba.",
    "..abccddba..",
    ".ffaacddaaff",
    "fgggaaaagggf",
    "fggggggggggf",
    ".ffgggggggf.",
    "...ffffff...",
]
# Conquête : une double griffure, deux entailles courbes en diagonale, effilées aux deux bouts. La
# première serre (T18a) ressemblait à un ver de terre (Gabriel) ; une serre à trois griffes, essayée
# aussi, se lisait mal à 12×12 (trois petits crochets).
CONQUETE = [
    ".........o..",
    "........oao.",
    "....o..oabo.",
    "...oaooabco.",
    "..oaboobco..",
    "..obcoabco..",
    ".oabcobco...",
    ".obcoabco...",
    ".obcobco....",
    ".ocoobco....",
    "..o.oco.....",
    ".....o......",
]


def counter(kind: str, lit: bool) -> Canvas:
    if kind == "paix":
        if lit:
            keys = {"a": "gris_10", "b": "gris_11", "c": "or_5", "d": "or_3",
                    "f": "vase_2", "g": "vase_4"}
            keys["a"] = "brume_1"
        else:
            keys = {"a": "peau_grise_2", "b": "peau_grise_3", "c": "peau_grise_2", "d": "peau_grise_1",
                    "f": "vase_1", "g": "vase_2"}
        rows = PAIX
        c = icon(rows, keys)
        # contour sombre autour des pétales
        outline = "vase_1" if lit else "contour_2"
        for (x, y) in list(_outer_of(c)):
            c.put(x, y, outline)
        return c
    keys = ({"o": "roux_1", "a": "or_6", "b": "or_3", "c": "roux_4"} if lit else
            {"o": "contour_2", "a": "roux_3", "b": "roux_2", "c": "roux_1"})
    return icon(CONQUETE, keys)


def _outer_of(c: Canvas) -> set[tuple[int, int]]:
    out = set()
    for y in range(c.h):
        for x in range(c.w):
            if c.get(x, y) is None:
                if any(c.get(x + dx, y + dy) not in (None,) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    out.add((x, y))
    return out


# --------------------------------------------------------------------------- emblèmes 16x16
EMBLEM_FROG = [
    "................",
    "......aaaa......",
    ".....abbbba.....",
    "..aa.abccba.aa..",
    ".abba.abba.abba.",
    ".abccaabbaaccba.",
    "..abccabbaccba..",
    "...abcddddcba...",
    ".ffffaddddaffff.",
    "fgggggaaaagggggf",
    "fghhhhgggggggggf",
    "fghhhhhggggg.ggf",
    ".fgghhhgggg.ggf.",
    "..ffgggggggggf..",
    "....ffffffff....",
    "................",
]


EAGLE_HEAD = [
    "......oooooo....",
    "....ooLLLLLLo...",
    "...oLLLLLLLLLo..",
    "..oLLLLLLooLLLo.",
    "..oLLLLLoWWoLLo.",
    ".oGGoLLLoWkoLLo.",
    "oGGGGoLLLooLLLo.",
    "oGGGGGoLLLLLLLo.",
    ".ooGGGGoLLLLLRo.",
    "...ooGGoLLLLRRo.",
    ".....oGoLLLRRo..",
    "......ooLLRRRo..",
    "........oRRRo...",
    ".........ooo....",
]


def emblem(people: str) -> Canvas:
    if people == "batraciens":
        c = icon(EMBLEM_FROG, {"a": "brume_1", "b": "gris_11", "c": "brume_2", "d": "or_5",
                               "f": "vase_1", "g": "vase_4", "h": "vase_5"})
        return c
    rows = [
        "................",
        "......oooooo....",
        "....ooLLLLLLo...",
        "...oLLLLLLLLLo..",
        "..oLLLLLLooLLLo.",
        "..oLLLLLoWWoLLo.",
        ".oGGoLLLoWkoLLo.",
        "oGGGGoLLLooLLLo.",
        "oGGGGGoLLLLLLLo.",
        ".ooGGGGoLLLLLRo.",
        "...ooGGoLLLLRRo.",
        ".....oGoLLLRRo..",
        "......ooLLRRRo..",
        "........oRRRo...",
        ".........ooo....",
        "................",
    ]
    # T25 : la tête blanche de l'aigle des Oiseaux, cernée de noir, au bec d'or (plus de roux).
    return icon(rows, {"o": "contour_1", "L": "gris_10", "R": "acier_5", "G": "or_3", "W": "or_6",
                       "k": "contour_1"})
