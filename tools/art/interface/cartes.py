"""Cadres de cartes, dos de cartes, emplacement (data/images/interface/).

Contrat de mise en page : data/images/gabarits/make_gabarits.py (mini_card, big_card).
- Mini 40x56 : illustration (2,2,36,36) ; coût (1,1,10,10) ; portée (29,1,10,10) ; Att (3,42), Déf (15,42),
  PV (27,42), cellules 10x10.
- Zoom 120x168 : coût (4,4,14,14) ; nom (20,4,96,14) ; illustration (4,20,112,96) ; type (4,118,112,12) ;
  stats (4,132,112,32), badges 16x16 en x = 10 + 28 i, y = 140 (Att, Déf, PV, Portée).
Godot dessine le cadre, puis l'illustration, puis les icônes et le texte : la fenêtre de l'illustration
est remplie d'un ton sombre uni, les cellules gardent un centre uni pour les chiffres.

Matières : Batraciens = bois verdi, ligatures de roseau, coins de fer usé, liseré d'eau ;
Oiseaux = acier poli, rivets, liseré roux, or ; neutre = pierre et parchemin.
"""
from __future__ import annotations

import math
import random

from cellules import mini_cell, zoom_badge, zoom_cost
from pixel import Canvas

WINDOW_FILL = "contour_2"

MATERIALS = {
    "batraciens": {
        "outline": "contour_1",
        # bois verdi : ombre -> lumière
        "w0": "sauge_1", "w1": "sauge_2", "w2": "sauge_3", "w3": "sauge_4", "w4": "sauge_6",
        "edge_light": "sauge_6", "edge_dark": "sauge_2",
        "liseret": "gris_3", "liseret_dark": "vase_3", "liseret_sort": "eau_3", "liseret_sort_dark": "eau_2",
        "name": "sauge_8", "name_light": "sauge_9", "name_shade": "sauge_6", "name_edge": "sauge_2",
        "type": "vase_2", "type_light": "vase_3", "type_edge": "sauge_1",
        "iron": ("contour_1", "gris_1", "gris_2", "gris_4", "gris_5"),
    },
    "oiseaux": {
        "outline": "acier_1",
        "w0": "acier_2", "w1": "acier_3", "w2": "acier_4", "w3": "acier_5", "w4": "acier_6", "w5": "acier_7",
        "edge_light": "roux_4", "edge_dark": "roux_3",
        "liseret": "roux_4", "liseret_dark": "roux_3", "liseret_sort": "or_3", "liseret_sort_dark": "or_2",
        "name": "acier_6", "name_light": "acier_7", "name_shade": "acier_5", "name_edge": "acier_3",
        "type": "roux_2", "type_light": "roux_3", "type_edge": "roux_1",
        "iron": ("acier_1", "acier_2", "acier_4", "acier_6", "acier_7"),
    },
    "neutre": {
        "outline": "contour_1",
        "w0": "peau_grise_2", "w1": "peau_grise_3", "w2": "peau_grise_4", "w3": "peau_grise_5",
        "w4": "peau_grise_6",
        "edge_light": "peau_grise_6", "edge_dark": "peau_grise_3",
        "liseret": "peau_grise_5", "liseret_dark": "peau_grise_3", "liseret_sort": "peau_grise_5",
        "liseret_sort_dark": "peau_grise_3",
        "name": "sauge_9", "name_light": "sauge_9", "name_shade": "sauge_7", "name_edge": "peau_grise_3",
        "type": "peau_grise_2", "type_light": "peau_grise_3", "type_edge": "peau_grise_1",
        "iron": ("contour_1", "peau_grise_2", "peau_grise_3", "peau_grise_5", "peau_grise_6"),
    },
}


# --------------------------------------------------------------------------- matières
def wood_plank(c: Canvas, x0: int, y0: int, w: int, h: int, m: dict, seed: int, protect=None,
               nails: bool = True) -> None:
    """Planche horizontale de bois verdi : fil long et ondulé, un nœud, clous de fer aux extrémités."""
    r = random.Random(seed)
    c.rect(x0, y0, w, h, m["w2"])
    for _ in range(max(1, (w * h) // 90)):
        yy = y0 + 2 + r.randint(0, max(0, h - 5))
        xs = x0 + r.randint(-8, w - 4)
        length = r.randint(8, 22)
        ph = r.random() * 6
        for i in range(length):
            xx = xs + i
            yv = yy + (1 if math.sin(i / 4.5 + ph) > 0.75 else 0)
            if x0 + 1 <= xx < x0 + w - 1 and y0 + 1 < yv < y0 + h - 1 and not (protect and protect(xx, yv)):
                c.put(xx, yv, m["w1"])
    # nœud
    for _ in range(1 if w > 30 else 0):
        kx = x0 + r.randint(8, w - 12)
        ky = y0 + h // 2
        if not (protect and any(protect(kx + i, ky + j) for i in range(4) for j in (-1, 0, 1))):
            c.sprite(kx, ky - 1, [".ab.", "abba", ".ab."], {"a": m["w1"], "b": m["w0"]})
    c.hline(x0, x0 + w - 1, y0, m["w3"])
    c.hline(x0, x0 + w - 1, y0 + h - 1, m["w0"])
    c.vline(x0, y0, y0 + h - 1, m["w3"])
    c.vline(x0 + w - 1, y0 + 1, y0 + h - 1, m["w1"])
    c.put(x0, y0, m["w4"])
    c.put(x0 + 1, y0, m["w4"])
    if nails:
        for nx in (x0 + 2, x0 + w - 4):
            rivet(c, nx, y0 + h // 2 - 1, m["iron"])


def steel_plate(c: Canvas, x0: int, y0: int, w: int, h: int, m: dict) -> None:
    """Plaque d'acier poli : dégradé horizontal en bandes, arête claire en haut, sombre en bas."""
    rows = []
    for j in range(h):
        t = j / max(1, h - 1)
        if t < 0.08:
            col = m["w4"]
        elif t < 0.3:
            col = m["w3"]
        elif t < 0.62:
            col = m["w2"]
        elif t < 0.7:
            col = m["w3"]        # bande de reflet
        elif t < 0.92:
            col = m["w2"]
        else:
            col = m["w1"]
        rows.append(col)
    for j, col in enumerate(rows):
        c.hline(x0, x0 + w - 1, y0 + j, col)
    c.hline(x0, x0 + w - 1, y0, m["w5"] if "w5" in m else m["w4"])
    c.vline(x0, y0, y0 + h - 1, m["w4"])
    c.hline(x0, x0 + w - 1, y0 + h - 1, m["w0"])
    c.vline(x0 + w - 1, y0 + 1, y0 + h - 1, m["w1"])


def rivet(c: Canvas, x: int, y: int, iron: tuple) -> None:
    """Rivet 2x2 : éclat en haut à gauche, ombre en bas à droite."""
    _, d, s, l, g = iron
    c.sprite(x, y, ["ab", "bc"], {"a": g, "b": l, "c": d})


def reed_wrap_v(c: Canvas, x: int, y0: int, y1: int, width: int = 2) -> None:
    """Ligature de roseau verticale (cordon enroulé) de x à x+width-1, entre y0 et y1."""
    for yy in range(y0, y1 + 1):
        k = (yy - y0) % 3
        for i in range(width):
            if k == 2:
                col = "roseau_1"
            else:
                col = "roseau_4" if (i == 0 and k == 0) else ("roseau_3" if i < width - 1 or k == 0 else "roseau_2")
            c.put(x + i, yy, col)


def reed_wrap_h(c: Canvas, x0: int, x1: int, y: int, height: int = 2) -> None:
    for xx in range(x0, x1 + 1):
        k = (xx - x0) % 3
        for j in range(height):
            if k == 2:
                col = "roseau_1"
            else:
                col = "roseau_4" if (j == 0 and k == 0) else ("roseau_3" if j < height - 1 or k == 0 else "roseau_2")
            c.put(xx, y + j, col)


def surround(c: Canvas, x: int, y: int, w: int, h: int, dark: str, light: str) -> None:
    """Pourtour d'un élément encastré : ombre en haut et à gauche, lumière en bas et à droite."""
    c.hline(x - 1, x + w, y - 1, dark)
    c.vline(x - 1, y - 1, y + h, dark)
    c.hline(x, x + w, y + h, light)
    c.vline(x + w, y, y + h, light)


# --------------------------------------------------------------------------- petits motifs
LILY_PAD = [
    "....aaaaaa....",
    "..aabbbbbbaa..",
    ".abbccccccbba.",
    "abbccccddccbba",
    "abbbccccccbbba",
    ".aabbbbbbbbaa.",
    "...aaaaaaaa...",
]
LILY_PAD_KEYS = {"a": "vase_1", "b": "vase_4", "c": "vase_5", "d": "roseau_3"}
LILY_FLOWER = ["..a..", ".bab.", "bacab", ".bbb."]
LILY_FLOWER_KEYS = {"a": "gris_11", "b": "brume_2", "c": "or_5"}
LILY_BIG = [
    "...a....",
    "..aba...",
    ".abcba..",
    "abcdcba.",
    "bbcdcbb.",
    ".bbbbb..",
]
LILY_BIG_KEYS = {"a": "gris_11", "b": "brume_2", "c": "gris_10", "d": "or_5"}

# tête d'aigle de profil, tournée vers la gauche (emblème des Oiseaux)
EAGLE = [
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
EAGLE_GOLD = {"o": "roux_1", "L": "acier_7", "R": "acier_5", "G": "or_5", "W": "or_5", "k": "contour_1"}
EAGLE_SMALL = [
    "...oooo..",
    "..oLLLLo.",
    ".oLLLoWo.",
    "oGoLLLoLo",
    "oGGoLLLLo",
    ".ooGoLLRo",
    "...ooLRo.",
    ".....oo..",
]


def flip_rows(rows: list[str], fx: bool = False, fy: bool = False) -> list[str]:
    out = [r[::-1] if fx else r for r in rows]
    return out[::-1] if fy else out


def cord_band(c: Canvas, x: int, y: int, w: int, h: int) -> None:
    """Ligature de roseau en travers d'un montant : tours de cordon horizontaux, côté gauche éclairé."""
    c.hline(x, x + w - 1, y - 1, "contour_1")
    c.hline(x, x + w - 1, y + h, "contour_1")
    for j in range(h):
        k = j % 3
        for i in range(w):
            if k == 2:
                col = "roseau_1"
            elif k == 0:
                col = "roseau_4" if i == 0 else ("roseau_3" if i < w - 1 else "roseau_2")
            else:
                col = "roseau_3" if i == 0 else ("roseau_2" if i < w - 1 else "roseau_1")
            c.put(x + i, y + j, col)


# --------------------------------------------------------------------------- mini-carte 40x56
def mini_frame(people: str, spell: bool = False) -> Canvas:
    m = MATERIALS[people]
    c = Canvas(40, 56, m["w2"])
    lis = m["liseret_sort"] if spell else m["liseret"]
    lis_dark = m["liseret_sort_dark"] if spell else m["liseret_dark"]
    # plaque du bas : la matière du peuple
    if people == "batraciens":
        wood_plank(c, 1, 39, 38, 16, m, seed=5, nails=False)
    elif people == "oiseaux":
        steel_plate(c, 1, 39, 38, 16, m)
    else:
        c.rect(1, 39, 38, 16, "sauge_7")
        c.hline(1, 38, 39, "sauge_9")
        c.hline(1, 38, 54, "peau_grise_4")
        for (xx, yy) in [(5, 53), (6, 53), (30, 41), (31, 41), (19, 53)]:
            c.put(xx, yy, "sauge_5")
    # contour et liseré de couleur du peuple (le repère au premier coup d'œil)
    c.frame(0, 0, 40, 56, m["outline"])
    edge_l = lis if spell else m["edge_light"]
    edge_d = lis_dark if spell else m["edge_dark"]
    c.vline(1, 1, 54, edge_l)
    c.hline(1, 38, 1, edge_l)
    c.vline(38, 2, 54, edge_d)
    c.hline(2, 38, 54, edge_d)
    # fenêtre et filet sous la fenêtre
    c.rect(2, 2, 36, 36, WINDOW_FILL)
    c.hline(2, 37, 38, lis)
    if people == "oiseaux":
        c.hline(2, 37, 52, lis_dark if not spell else m["w1"])
    # coins
    if people == "oiseaux":
        for (x, y) in [(0, 0), (39, 0), (0, 55), (39, 55)]:
            c.put(x, y, None)
        for (x, y) in [(1, 54), (38, 54)]:
            c.put(x, y, m["outline"])
        rivet(c, 2, 52, m["iron"])
        rivet(c, 36, 52, m["iron"])
    else:
        for (x, y) in [(0, 0), (39, 0), (0, 55), (39, 55)]:
            c.put(x, y, None)
        for (x, y) in [(1, 1), (38, 1), (1, 54), (38, 54)]:
            c.put(x, y, m["outline"])
    if spell:
        mini_spell_plaque(c, people, m)
    else:
        if people == "batraciens":
            reed_wrap_v(c, 13, 39, 54)
            reed_wrap_v(c, 25, 39, 54)
        elif people == "oiseaux":
            rivet(c, 13, 46, m["iron"])
            rivet(c, 25, 46, m["iron"])
        for stat, x in (("attaque", 3), ("defense", 15), ("pv", 27)):
            c.paste(mini_cell(stat, people), x, 42)
    # coût et portée : posés sur le cadre (Godot les redessine par-dessus l'illustration)
    c.paste(mini_cell("cout", people), 1, 1)
    if not spell:
        c.paste(mini_cell("portee", people), 29, 1)
    return c


def mini_spell_plaque(c: Canvas, people: str, m: dict) -> None:
    """Sorts : pas de stats ; l'emblème du peuple au centre de la plaque."""
    if people == "batraciens":
        for x in range(3, 37):
            if (x // 2) % 3 != 2:
                c.put(x, 50 + (1 if (x % 8) < 4 else 0), "eau_2")
        c.sprite(13, 44, LILY_PAD, LILY_PAD_KEYS)
        c.sprite(16, 40, LILY_BIG, LILY_BIG_KEYS)
    else:
        c.rect(13, 41, 14, 11, "roux_3")
        c.frame(13, 41, 14, 11, "roux_1")
        c.hline(14, 25, 42, "roux_4")
        c.sprite(15, 42, EAGLE_SMALL, EAGLE_GOLD)


# --------------------------------------------------------------------------- carte zoomée 120x168
def zoom_frame(people: str, spell: bool = False) -> Canvas:
    m = MATERIALS[people]
    W, H = 120, 168
    c = Canvas(W, H, m["w2"])
    lis = m["liseret_sort"] if spell else m["liseret"]
    lis_dark = m["liseret_sort_dark"] if spell else m["liseret_dark"]
    if people == "batraciens":
        frame_wood(c, m)
    elif people == "oiseaux":
        frame_steel(c, m)
    else:
        c.rect(1, 1, W - 2, H - 2, m["w2"])
        for j in range(1, H - 1):
            for i in range(1, W - 1):
                if (i * 7 + j * 13) % 61 == 0:
                    c.put(i, j, m["w1"])
    # contour et liseré de couleur du peuple
    c.frame(0, 0, W, H, m["outline"])
    edge_l = lis if spell else m["edge_light"]
    edge_d = lis_dark if spell else m["edge_dark"]
    c.vline(1, 1, H - 2, edge_l)
    c.hline(1, W - 2, 1, edge_l)
    c.vline(W - 2, 2, H - 2, edge_d)
    c.hline(2, W - 2, H - 2, edge_d)
    # pourtour des éléments encastrés (filet d'eau / roux autour de l'illustration)
    surround(c, 4, 20, 112, 96, lis_dark, lis)
    surround(c, 20, 4, 96, 14, m["w0"], m["w3"])
    surround(c, 4, 118, 112, 12, m["w0"], m["w3"])
    surround(c, 4, 132, 112, 32, m["w0"], m["w3"])
    name_band(c, 20, 4, 96, 14, m, people)
    c.rect(4, 20, 112, 96, WINDOW_FILL)
    type_band(c, 4, 118, 112, 12, m, people)
    stats_plaque(c, m, people, spell)
    cost_setting(c, people, m)
    c.paste(zoom_cost(people), 4, 4)
    corners(c, people, m)
    ornaments(c, people, m, spell)
    return c


def frame_wood(c: Canvas, m: dict) -> None:
    """Bois verdi : arête claire à gauche et en haut, fil du bois dans le sens des montants."""
    W, H = c.w, c.h
    c.rect(1, 1, W - 2, H - 2, m["w2"])
    r = random.Random(4)
    for _ in range(18):
        x = r.choice((2, W - 3))
        y = r.randint(10, H - 14)
        for k in range(r.randint(5, 14)):
            c.put(x, y + k, m["w1"])
    for _ in range(8):
        y = r.choice((2, H - 3, 18, 19, 116, 117, 130, 131))
        x = r.randint(24, W - 30)
        for k in range(r.randint(5, 14)):
            c.put(x + k, y, m["w1"])


def frame_steel(c: Canvas, m: dict) -> None:
    """Acier poli : un listel clair en haut et à gauche, sombre en bas et à droite."""
    W, H = c.w, c.h
    c.rect(1, 1, W - 2, H - 2, m["w2"])
    c.vline(2, 2, H - 3, m["w4"])
    c.hline(2, W - 3, 2, m["w5"])
    c.vline(W - 3, 3, H - 3, m["w1"])
    c.hline(3, W - 3, H - 3, m["w1"])
    for (gy0, gy1) in ((18, 19), (116, 117), (130, 131)):
        c.hline(3, W - 4, gy0, m["w3"])


def name_band(c: Canvas, x: int, y: int, w: int, h: int, m: dict, people: str) -> None:
    c.rect(x, y, w, h, m["name"])
    c.hline(x, x + w - 1, y, m["name_light"])
    c.hline(x, x + w - 1, y + h - 1, m["name_shade"])
    c.vline(x, y, y + h - 1, m["name_light"])
    c.vline(x + w - 1, y, y + h - 1, m["name_shade"])
    if people == "batraciens":
        reed_wrap_v(c, x + 1, y, y + h - 1, 2)
        reed_wrap_v(c, x + w - 3, y, y + h - 1, 2)
    elif people == "oiseaux":
        c.hline(x + 1, x + w - 2, y + 1, m["name_light"])
        rivet(c, x + 2, y + 6, m["iron"])
        rivet(c, x + w - 4, y + 6, m["iron"])


def type_band(c: Canvas, x: int, y: int, w: int, h: int, m: dict, people: str) -> None:
    c.rect(x, y, w, h, m["type"])
    c.hline(x, x + w - 1, y, m["type_light"])
    c.hline(x, x + w - 1, y + h - 1, m["type_edge"])


def stats_plaque(c: Canvas, m: dict, people: str, spell: bool) -> None:
    def icon_zone(x, y):
        return 132 <= y < 140 and any(10 + 28 * i <= x < 26 + 28 * i for i in range(4))

    if people == "batraciens":
        wood_plank(c, 4, 132, 112, 16, m, seed=13, protect=None if spell else icon_zone)
        wood_plank(c, 4, 148, 112, 16, m, seed=17)
    elif people == "oiseaux":
        steel_plate(c, 4, 132, 112, 32, m)
        for (rx, ry) in ((6, 134), (112, 134), (6, 160), (112, 160)):
            rivet(c, rx, ry, m["iron"])
    else:
        c.rect(4, 132, 112, 32, "sauge_7")
        c.hline(4, 115, 132, "sauge_9")
        c.vline(4, 132, 163, "sauge_9")
        c.hline(4, 115, 163, "peau_grise_4")
        c.vline(115, 133, 163, "sauge_5")
    if spell:
        zoom_spell_plaque(c, people, m)
        return
    for i, stat in enumerate(("attaque", "defense", "pv", "portee")):
        c.paste(zoom_badge(stat, people), 10 + 28 * i, 140)
    for gx in (30, 58, 86):
        if people == "batraciens":
            reed_wrap_v(c, gx, 132, 163, 2)
        elif people == "oiseaux":
            rivet(c, gx, 147, m["iron"])


def zoom_spell_plaque(c: Canvas, people: str, m: dict) -> None:
    """Sorts : à la place des stats, l'emblème du peuple sur une plaque."""
    cx = 60
    if people == "batraciens":
        # ondes de magie de l'étang autour d'un nénuphar en fleur
        for (rx, ry, col) in [(40, 12, "vase_3"), (30, 9, "gris_3"), (20, 6, "eau_2")]:
            for x in range(cx - rx, cx + rx + 1):
                t = 1 - ((x - cx) / rx) ** 2
                if t < 0:
                    continue
                for sgn in (-1, 1):
                    y = round(150 + sgn * ry * math.sqrt(t))
                    if 133 <= y <= 162 and not (148 <= y <= 148):
                        c.put(x, y, col)
        c.sprite(cx - 7, 147, LILY_PAD, LILY_PAD_KEYS)
        c.sprite(cx - 4, 141, LILY_BIG, LILY_BIG_KEYS)
        for (x, y) in ((cx - 22, 140), (cx + 20, 158), (cx + 26, 141), (cx - 28, 157)):
            c.sprite(x, y, [".a.", "abc", ".c."], {"a": "eau_4", "b": "eau_5", "c": "eau_3"})
    else:
        shield = [
            "oooooooooooooooooooo",
            "oaabbbbbbbbbbbbbbbco",
            "obsssssssssssssssddo",
        ] + ["obsssssssssssssssddo"] * 9 + [
            ".obsssssssssssssddo.",
            "..obsssssssssssddo..",
            "...obsssssssssddo...",
            ".....oobsssddoo.....",
            ".......oooooo.......",
        ]
        c.sprite(cx - 10, 136, shield, {"o": m["outline"], "a": m["w5"], "b": m["w4"], "c": m["w3"],
                                        "d": m["w1"], "s": "roux_3"})
        c.sprite(cx - 8, 138, EAGLE, EAGLE_GOLD)
        for gx in (22, 90):
            c.sprite(gx, 141, [
                "....oo",
                "..ooao",
                ".oabbo",
                "oabbo.",
                "obbo..",
                ".oo...",
            ], {"o": "roux_1", "a": "roux_5", "b": "roux_4"})


def cost_setting(c: Canvas, people: str, m: dict) -> None:
    """Sertissure de la gemme du coût, dans le coin haut gauche."""
    o, d, s, l, g = m["iron"]
    if people == "oiseaux":
        ring = [
            "...oooooooooo...",
            "..oggllllllldo..",
            ".ogl........ldo.",
            "ogl..........ldo",
        ] + ["ol............do"] * 8 + [
            "od............do",
            ".od..........do.",
            "..oddddddddddo..",
            "...oooooooooo...",
        ]
    else:
        ring = [
            ".....oooooo.....",
            "...oogllllloo...",
            "..ogl......ldo..",
            ".ogl........ldo.",
            ".ol..........do.",
            "ogl..........ldo",
            "ol............do",
            "ol............do",
            "ol............do",
            "ol............do",
            "old..........ddo",
            ".od..........do.",
            ".odd........ddo.",
            "..odd......ddo..",
            "...oodddddddo...",
            ".....oooooo.....",
        ]
    c.sprite(3, 3, ring, {"o": o, "g": g, "l": l, "d": d})


def corner_protector(c: Canvas, size: int, corner: str, keys: dict, enamel: str | None = None) -> None:
    """Coin de protection triangulaire (comme sur une reliure), avec un rivet.
    corner : "tr", "br" ou "bl". keys : o contour, g éclat, l clair, s moyen, d sombre."""
    W, H = c.w, c.h
    for j in range(size):
        for i in range(size):
            # (i, j) dans le repère du coin haut droit : i compté depuis le bord droit, j depuis le haut
            if i + j > size - 1:
                continue
            on_diag = i + j == size - 1
            if on_diag or i == 0 or j == 0:
                col = keys["o"]
            elif j == 1 or i == 1:
                col = keys["g"] if (j == 1 and corner == "tr") or (i == 1 and corner == "bl") else keys["l"]
            elif i + j == size - 2:
                col = keys["d"]
            else:
                col = keys["s"]
            if enamel and 2 <= i and 2 <= j and i + j in (size - 4, size - 5):
                col = enamel
            if corner == "tr":
                x, y = W - 1 - i, j
            elif corner == "br":
                x, y = W - 1 - i, H - 1 - j
            else:
                x, y = i, H - 1 - j
            c.put(x, y, col)
    # rivet au centre du triangle
    k = size // 3 - 1
    if corner == "tr":
        rx, ry = W - 2 - k - 1, k + 1
    elif corner == "br":
        rx, ry = W - 2 - k - 1, H - 3 - k
    else:
        rx, ry = k + 1, H - 3 - k
    c.sprite(rx, ry, ["ab", "bc"], {"a": keys["a"], "b": keys["l"], "c": keys["d"]})
    # coin arrondi
    c.put(W - 1 if corner != "bl" else 0, 0 if corner == "tr" else H - 1, None)


def corners(c: Canvas, people: str, m: dict) -> None:
    W, H = c.w, c.h
    o, d, s, l, g = m["iron"]
    if people == "batraciens":
        keys = {"o": "contour_1", "g": "gris_5", "l": "gris_4", "s": "gris_2", "d": "gris_1", "a": "gris_8"}
        for corner in ("tr", "br", "bl"):
            corner_protector(c, 13, corner, keys)
        c.put(0, 0, None)
    elif people == "oiseaux":
        keys = {"o": "acier_1", "g": "acier_7", "l": "acier_6", "s": "acier_4", "d": "acier_2", "a": "acier_7"}
        for corner in ("tr", "br", "bl"):
            corner_protector(c, 14, corner, keys, enamel="roux_4")
        c.put(0, 0, None)
        # rivets le long des montants
        for y in (44, 68, 92):
            rivet(c, 1, y, m["iron"])
            rivet(c, W - 3, y, m["iron"])
    else:
        for (x, y) in [(0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)]:
            c.put(x, y, None)
        for (x, y) in [(1, 1), (W - 2, 1), (1, H - 2), (W - 2, H - 2)]:
            c.put(x, y, m["outline"])


def ornaments(c: Canvas, people: str, m: dict, spell: bool) -> None:
    W, H = c.w, c.h
    if people == "batraciens":
        # ligatures de roseau sur les montants
        for y0 in (54, 90):
            cord_band(c, 0, y0, 4, 6)
            cord_band(c, W - 4, y0, 4, 6)
            c.put(0, y0, "contour_1")
            c.put(W - 1, y0 + 5, "contour_1")
        # nénuphar en fleur posé sur le bord du bas (les sorts ont déjà le leur sur la plaque)
        if not spell:
            c.sprite(W // 2 - 7, H - 7, LILY_PAD, LILY_PAD_KEYS)
            c.sprite(W // 2 - 4, H - 11, LILY_BIG, LILY_BIG_KEYS)
    elif people == "oiseaux":
        # plume d'acier et de roux au milieu du bas
        c.sprite(W // 2 - 9, H - 6, [
            "ooooooooooooooooo.",
            "oaabbbbbbbbbbbbcco",
            ".obrrrrrssssssscdo",
            "..oorrrrsssssddoo.",
            "....ooooooooooo...",
        ], {"o": m["outline"], "a": m["w5"], "b": m["w4"], "c": m["w3"], "d": m["w1"],
            "r": "roux_5", "s": "roux_4"})


# --------------------------------------------------------------------------- dos de carte 40x56
def card_back(people: str) -> Canvas:
    m = MATERIALS[people]
    c = Canvas(40, 56, m["w2"])
    if people == "batraciens":
        # champ d'eau profonde, ondes concentriques, nénuphar en fleur
        c.rect(3, 3, 34, 50, "eau_1")
        cx, cy = 20, 33
        for y in range(3, 53):
            for x in range(3, 37):
                d = (((x + 0.5 - cx) / 1.0) ** 2 + ((y + 0.5 - cy) / 1.3) ** 2) ** 0.5
                ring = int(d) % 6
                if ring == 0:
                    c.put(x, y, "eau_2")
                elif ring == 1 and d < 14:
                    c.put(x, y, "marine_2")
        c.sprite(cx - 7, cy, LILY_PAD, LILY_PAD_KEYS)
        c.sprite(cx - 4, cy - 4, LILY_BIG, LILY_BIG_KEYS)
        c.frame(0, 0, 40, 56, m["outline"])
        c.vline(1, 1, 54, m["w3"])
        c.hline(1, 38, 1, m["w4"])
        c.vline(38, 2, 54, m["w1"])
        c.hline(2, 38, 54, m["w0"])
        c.frame(2, 2, 36, 52, m["w2"])
        c.hline(3, 36, 3, "vase_3")
        c.vline(3, 3, 52, "vase_3")
        c.hline(3, 36, 52, "gris_3")
        c.vline(36, 3, 52, "gris_3")
        for y0 in (12, 41):
            cord_band(c, 0, y0, 4, 3)
            cord_band(c, 36, y0, 4, 3)
        for (x, y) in [(0, 0), (39, 0), (0, 55), (39, 55)]:
            c.put(x, y, None)
        for (x, y) in [(1, 1), (38, 1), (1, 54), (38, 54)]:
            c.put(x, y, m["outline"])
    else:
        # champ roux à chevrons ; écu à tête d'aigle dans la moitié basse (visible dans la main de l'IA)
        c.rect(3, 3, 34, 50, "roux_3")
        for y in range(3, 53):
            for x in range(3, 37):
                v = int(y + abs(x - 19.5) * 0.9) % 10
                if v in (0, 1, 2):
                    c.put(x, y, "roux_2")
                elif v == 3:
                    c.put(x, y, "roux_4")
        c.frame(0, 0, 40, 56, m["outline"])
        c.hline(1, 38, 1, m["w5"])
        c.vline(1, 1, 54, m["w4"])
        c.vline(38, 2, 54, m["w1"])
        c.hline(2, 38, 54, m["w0"])
        c.frame(2, 2, 36, 52, m["w3"])
        c.hline(2, 37, 53, m["w1"])
        c.vline(37, 3, 53, m["w1"])
        c.hline(3, 36, 3, "roux_4")
        for (x, y) in [(0, 0), (39, 0), (0, 55), (39, 55)]:
            c.put(x, y, None)
        shield = [
            "oooooooooooooooooooo",
            "oaabbbbbbbbbbbbbbbco",
            "obsssssssssssssssddo",
        ] + ["obsssssssssssssssddo"] * 9 + [
            ".obsssssssssssssddo.",
            "..obsssssssssssddo..",
            "...obsssssssssddo...",
            ".....oobsssddoo.....",
            ".......oooooo.......",
        ]
        c.sprite(10, 32, shield, {"o": m["outline"], "a": m["w5"], "b": m["w4"], "c": m["w3"],
                                  "d": m["w1"], "s": "roux_2"})
        c.sprite(12, 34, EAGLE, EAGLE_GOLD)
        for (x, y) in [(4, 5), (34, 5), (4, 49), (34, 49)]:
            rivet(c, x, y, m["iron"])
    return c


# --------------------------------------------------------------------------- emplacement 44x60
def slot() -> Canvas:
    """Emplacement vide : alvéole taillée dans la dalle, en gris neutres (Godot la teinte)."""
    c = Canvas(44, 60, "peau_grise_2")
    c.frame(0, 0, 44, 60, "peau_grise_1")
    c.hline(1, 42, 0, "peau_grise_3")
    c.vline(0, 1, 58, "peau_grise_3")
    c.hline(1, 43, 59, "contour_3")
    c.vline(43, 1, 59, "contour_3")
    c.hline(1, 42, 1, "contour_3")
    c.vline(1, 1, 58, "contour_3")
    c.hline(2, 41, 2, "peau_grise_1")
    c.vline(2, 2, 57, "peau_grise_1")
    c.hline(2, 42, 58, "peau_grise_3")
    c.vline(42, 2, 58, "peau_grise_3")
    c.hline(3, 41, 57, "peau_grise_2")
    c.vline(41, 3, 57, "peau_grise_2")
    c.rect(3, 3, 38, 54, "peau_grise_1")
    c.hline(3, 40, 3, "contour_3")
    c.vline(3, 3, 56, "contour_3")
    for (x, y, col) in [(10, 0, "peau_grise_2"), (11, 0, "peau_grise_2"), (0, 22, "peau_grise_2"),
                        (0, 23, "peau_grise_2"), (30, 59, "peau_grise_1"), (43, 40, "peau_grise_1")]:
        c.put(x, y, col)
    for (x, y) in [(0, 0), (43, 0), (0, 59), (43, 59)]:
        c.put(x, y, None)
    return c


def slot_highlight() -> Canvas:
    """Surbrillance d'emplacement (calque) : liseré clair, intérieur transparent.
    Clair et neutre pour que Godot le teinte (modulate) : jaune = jouable, cyan = sélectionné."""
    c = Canvas(44, 60)
    c.frame(0, 0, 44, 60, "gris_7")
    c.frame(1, 1, 42, 58, "gris_10")
    for (x, y) in [(0, 0), (39, 0), (0, 55), (39, 55)]:
        c.rect(x, y, 5, 5, None)
    for (x0, y0, sx, sy) in [(0, 0, 1, 1), (43, 0, -1, 1), (0, 59, 1, -1), (43, 59, -1, -1)]:
        for k in range(6):
            c.put(x0 + sx * k, y0 + sy * 1, "gris_11")
            c.put(x0 + sx * 1, y0 + sy * k, "gris_11")
            c.put(x0 + sx * k, y0 + sy * 2, "gris_7")
            c.put(x0 + sx * 2, y0 + sy * k, "gris_7")
        c.put(x0, y0, None)
    return c
