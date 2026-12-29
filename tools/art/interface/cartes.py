"""Cadres de cartes, dos de carte, emplacement (data/images/interface/).

Anatomie (T21, bible section 6 ; les rectangles exacts sont ceux de src/ui/screen_layout.gd) :
- Mini 40x56 : vignette (2,2,36,36) ; coût (1,1,10,10) en haut à gauche et PV (29,1,10,10) en haut à
  droite, posés par Godot sur les coins de la vignette ; bandeau du bas (2,40,36,14) en trois compartiments,
  Attaque (3,42), Défense (15,42), Portée (27,42), cases 10x10.
- Zoom 120x168 : coût (4,4,14,14) et PV (102,4,14,14) dans leurs sertissures, le nom entre les deux ;
  l'illustration (4,20,112,96) ; le type et la race (4,118,112,12) ; la plaque du bas (4,132,112,32), où
  Godot pose le cartouche Attaque et Défense à gauche, celui de la Portée à droite. Un type sur deux lignes
  (variante « _2lignes ») : illustration (4,20,112,92), type (4,114,112,24), plaque (4,140,112,24).
- Genres : « carte » (créature, artéfact ; le peuple neutre : les jetons, sans coût), « sort » (ni PV ni
  stats : l'emblème du peuple sur la plaque), « commandant » (ni coût, ni PV, ni stats : liseré d'or,
  le nom d'un bord à l'autre, couronnes et emblème sur la plaque).
Godot dessine le cadre, puis l'illustration, puis les cases, les icônes et le texte : le cadre ne contient
aucune case ni aucun chiffre, la fenêtre de l'illustration est remplie d'un ton sombre uni.

Matières : Batraciens = bois verdi, ligatures de roseau, coins de fer usé, liseré d'eau ;
Oiseaux (T25) = acier clair poli, rivets, liseré rouge, noir et blanc, l'or en touches ; neutre = pierre
et parchemin.
"""
from __future__ import annotations

import math
import random

from icones import emblem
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
    # T25 : acier clair, liseré rouge, noir et blanc (bible, sections 1 et 6) ; plus aucun brun-roux.
    "oiseaux": {
        "outline": "contour_1",
        "w0": "acier_3", "w1": "acier_4", "w2": "acier_5", "w3": "acier_6", "w4": "acier_7", "w5": "gris_10",
        "edge_light": "rouge_2", "edge_dark": "rouge_1",
        "liseret": "rouge_2", "liseret_dark": "rouge_1", "liseret_sort": "or_3", "liseret_sort_dark": "or_2",
        "name": "acier_7", "name_light": "gris_10", "name_shade": "acier_6", "name_edge": "acier_4",
        "type": "acier_1", "type_light": "acier_2", "type_edge": "contour_1",
        "iron": ("acier_1", "acier_2", "acier_4", "acier_6", "acier_7"),
        # les touches de couleur : rouge des tissus, blanc et noir du plumage
        "red": "rouge_2", "red_light": "rouge_3", "crown_outline": "contour_1",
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
# T25 : la tête blanche cernée de noir, le bec d'or.
EAGLE_GOLD = {"o": "contour_1", "L": "gris_10", "R": "acier_5", "G": "or_5", "W": "or_5", "k": "contour_1"}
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


# --------------------------------------------------------------------------- anatomie (T21)
# Les rectangles de la bible (section 6), recopiés de src/ui/screen_layout.gd. Le cadre n'a aucune case :
# Godot pose par-dessus le coût, les PV, les cartouches et leurs pastilles, seulement pour les stats que la
# carte a.
KINDS = ("carte", "sort", "commandant")
MINI_WINDOW = (2, 2, 36, 36)
# Les trois compartiments du bandeau de la mini-carte (Attaque, Défense, Portée), à x = 3, 15, 27.
MINI_BAND_SEPARATORS = (13, 25)
ZOOM_W, ZOOM_H = 120, 168
ART_TOP = 20
ART_HEIGHTS = {1: 96, 2: 92}
TYPE_LINE = 12
INNER_BOTTOM = 164
# Le bandeau du nom selon le genre : entre le coût et les PV ; un jeton n'a pas de coût, un sort pas de
# PV, un commandant ni l'un ni l'autre.
NAME_BANDS = {
    "carte": (20, 4, 80, 14),
    "jeton": (4, 4, 96, 14),
    "sort": (20, 4, 96, 14),
    "commandant": (4, 4, 112, 14),
}
COST_RING = (3, 3)
HP_RING = (101, 3)
# Les cartouches du bas (ScreenLayout.BIG_CARTOUCHE_*) : le double à gauche, le simple à droite ; entre
# les deux, l'ornement du bas du cadre (x 66 à 79) ne touche ni l'un ni l'autre.
CARTOUCHE_LEFT = 6
CARTOUCHE_RIGHT_END = 114
CARTOUCHE_GAP = (65, 82)
GOLD_TRIM = {"liseret": "or_3", "liseret_dark": "or_2"}


def zoom_rows(lines: int) -> dict[str, tuple[int, int]]:
    """Les bandes verticales de la carte zoomée, selon le nombre de lignes du type : (haut, hauteur)."""
    art_h = ART_HEIGHTS[lines]
    type_y = ART_TOP + art_h + 2
    type_h = TYPE_LINE * lines
    plaque_y = type_y + type_h + 2
    return {"art": (ART_TOP, art_h), "type": (type_y, type_h), "plaque": (plaque_y, INNER_BOTTOM - plaque_y)}


def _trim(m: dict, kind: str) -> tuple[str, str]:
    """Le liseré du cadre : celui du peuple ; d'eau ou d'or pour un sort ; d'or pour un commandant."""
    if kind == "sort":
        return m["liseret_sort"], m["liseret_sort_dark"]
    if kind == "commandant":
        return GOLD_TRIM["liseret"], GOLD_TRIM["liseret_dark"]
    return m["liseret"], m["liseret_dark"]


# --------------------------------------------------------------------------- mini-carte 40x56
def mini_frame(people: str, kind: str = "carte") -> Canvas:
    m = MATERIALS[people]
    c = Canvas(40, 56, m["w2"])
    lis, lis_dark = _trim(m, kind)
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
    # contour et liseré (le repère au premier coup d'œil)
    c.frame(0, 0, 40, 56, m["outline"])
    plain = kind == "carte"
    edge_l = m["edge_light"] if plain else lis
    edge_d = m["edge_dark"] if plain else lis_dark
    c.vline(1, 1, 54, edge_l)
    c.hline(1, 38, 1, edge_l)
    c.vline(38, 2, 54, edge_d)
    c.hline(2, 38, 54, edge_d)
    # fenêtre et filet sous la fenêtre
    c.rect(*MINI_WINDOW, WINDOW_FILL)
    c.hline(2, 37, 38, lis)
    if people == "oiseaux":
        c.hline(2, 37, 52, lis_dark if plain else m["w1"])
    for (x, y) in [(0, 0), (39, 0), (0, 55), (39, 55)]:
        c.put(x, y, None)
    if people == "oiseaux":
        for (x, y) in [(1, 54), (38, 54)]:
            c.put(x, y, m["outline"])
        rivet(c, 2, 52, m["iron"])
        rivet(c, 36, 52, m["iron"])
    else:
        for (x, y) in [(1, 1), (38, 1), (1, 54), (38, 54)]:
            c.put(x, y, m["outline"])
    if kind == "sort":
        mini_spell_plaque(c, people, m)
    elif kind == "commandant":
        mini_commander_plaque(c, people, m)
    else:
        # les trois compartiments du bandeau : Attaque, Défense, Portée
        for gx in MINI_BAND_SEPARATORS:
            if people == "batraciens":
                reed_wrap_v(c, gx, 39, 54)
            elif people == "oiseaux":
                rivet(c, gx, 46, m["iron"])
            else:
                c.vline(gx, 41, 52, "peau_grise_4")
                c.vline(gx + 1, 41, 52, "sauge_9")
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
        # l'écu rouge à l'aigle blanc
        c.rect(13, 41, 14, 11, m["red"])
        c.frame(13, 41, 14, 11, m["outline"])
        c.hline(14, 25, 42, m["red_light"])
        c.sprite(15, 42, EAGLE_SMALL, EAGLE_GOLD)


# Couronne d'or des commandants (13x9), lumière en haut à gauche.
CROWN = [
    "o.....o.....o",
    "oo...oLo...oo",
    "oLo.oLGLo.oLo",
    "oLGoLGGGSoGSo",
    "oLGGGGGGGGGSo",
    "oGrGGGbGGGrSo",
    "oGGGGGGGGGGSo",
    "oSSSSSSSSSSSo",
    "ooooooooooooo",
]
CROWN_KEYS = {"o": "roux_1", "L": "or_6", "G": "or_5", "S": "or_3", "r": "rouge_2", "b": "eau_3"}


def crown_keys(m: dict) -> dict:
    """La couronne d'un peuple : cernée de roux sombre, ou de la couleur de « crown_outline » (les Oiseaux,
    en noir : T25)."""
    return CROWN_KEYS | {"o": m.get("crown_outline", CROWN_KEYS["o"])}


def mini_commander_plaque(c: Canvas, people: str, m: dict) -> None:
    """Commandants : ni coût ni stats ; une couronne d'or sur la plaque du peuple."""
    c.sprite(13, 42, CROWN, crown_keys(m))


# --------------------------------------------------------------------------- carte zoomée 120x168
def zoom_frame(people: str, kind: str = "carte", lines: int = 1) -> Canvas:
    """Le cadre zoomé d'un genre de carte (carte : créature, artéfact ou, pour le peuple neutre, jeton ;
    sort ; commandant), pour un type écrit sur une ligne ou deux (la fenêtre de l'illustration et la plaque
    du bas rétrécissent alors : ART_HEIGHTS, zoom_rows)."""
    m = MATERIALS[people]
    W, H = ZOOM_W, ZOOM_H
    c = Canvas(W, H, m["w2"])
    lis, lis_dark = _trim(m, kind)
    rows = zoom_rows(lines)
    art_y, art_h = rows["art"]
    type_y, type_h = rows["type"]
    plaque_y, plaque_h = rows["plaque"]
    band_kind = "jeton" if (kind == "carte" and people == "neutre") else kind
    nx, ny, nw, nh = NAME_BANDS[band_kind]
    if people == "batraciens":
        frame_wood(c, m, (art_y + art_h, type_y + type_h, ny + nh))
    elif people == "oiseaux":
        frame_steel(c, m, (ny + nh, art_y + art_h, type_y + type_h))
    else:
        c.rect(1, 1, W - 2, H - 2, m["w2"])
        for j in range(1, H - 1):
            for i in range(1, W - 1):
                if (i * 7 + j * 13) % 61 == 0:
                    c.put(i, j, m["w1"])
    # contour et liseré
    c.frame(0, 0, W, H, m["outline"])
    plain = kind == "carte"
    edge_l = m["edge_light"] if plain else lis
    edge_d = m["edge_dark"] if plain else lis_dark
    c.vline(1, 1, H - 2, edge_l)
    c.hline(1, W - 2, 1, edge_l)
    c.vline(W - 2, 2, H - 2, edge_d)
    c.hline(2, W - 2, H - 2, edge_d)
    # pourtour des éléments encastrés
    surround(c, 4, art_y, 112, art_h, lis_dark, lis)
    surround(c, nx, ny, nw, nh, m["w0"], m["w3"])
    surround(c, 4, type_y, 112, type_h, m["w0"], m["w3"])
    surround(c, 4, plaque_y, 112, plaque_h, m["w0"], m["w3"])
    name_band(c, nx, ny, nw, nh, m, people, gold=kind == "commandant")
    c.rect(4, art_y, 112, art_h, WINDOW_FILL)
    type_band(c, 4, type_y, 112, type_h, m, people)
    plaque(c, m, people, kind, plaque_y, plaque_h)
    if kind in ("carte", "sort") and people != "neutre":
        cost_setting(c, people, m, COST_RING)
    if kind == "carte":
        cost_setting(c, people, m, HP_RING)
    corners(c, people, m)
    ornaments(c, people, m, kind)
    return c


def frame_wood(c: Canvas, m: dict, seams: tuple[int, ...]) -> None:
    """Bois verdi : arête claire à gauche et en haut, fil du bois dans le sens des montants."""
    W, H = c.w, c.h
    c.rect(1, 1, W - 2, H - 2, m["w2"])
    r = random.Random(4)
    for _ in range(18):
        x = r.choice((2, W - 3))
        y = r.randint(10, H - 14)
        for k in range(r.randint(5, 14)):
            c.put(x, y + k, m["w1"])
    seam_rows = [2, H - 3] + [s for s in seams] + [s + 1 for s in seams]
    for _ in range(8):
        y = r.choice(seam_rows)
        x = r.randint(24, W - 30)
        for k in range(r.randint(5, 14)):
            c.put(x + k, y, m["w1"])


def frame_steel(c: Canvas, m: dict, seams: tuple[int, ...]) -> None:
    """Acier poli : un listel clair en haut et à gauche, sombre en bas et à droite."""
    W, H = c.w, c.h
    c.rect(1, 1, W - 2, H - 2, m["w2"])
    c.vline(2, 2, H - 3, m["w4"])
    c.hline(2, W - 3, 2, m["w5"])
    c.vline(W - 3, 3, H - 3, m["w1"])
    c.hline(3, W - 3, H - 3, m["w1"])
    for gy in seams:
        c.hline(3, W - 4, gy, m["w3"])


def name_band(c: Canvas, x: int, y: int, w: int, h: int, m: dict, people: str, gold: bool = False) -> None:
    """Le bandeau du nom : clair et uni ; ses décors (liens de roseau, rivets, clous d'or) restent dans ses
    4 px du bord, hors de la zone du texte (ScreenLayout.big_name_text)."""
    c.rect(x, y, w, h, m["name"])
    c.hline(x, x + w - 1, y, m["name_light"])
    c.hline(x, x + w - 1, y + h - 1, m["name_shade"])
    c.vline(x, y, y + h - 1, m["name_light"])
    c.vline(x + w - 1, y, y + h - 1, m["name_shade"])
    if gold:
        c.hline(x, x + w - 1, y, "or_5")
        c.hline(x, x + w - 1, y + h - 1, "or_2")
        c.vline(x, y, y + h - 1, "or_5")
        c.vline(x + w - 1, y, y + h - 1, "or_2")
        for gx in (x + 2, x + w - 3):
            c.sprite(gx - 1, y + 5, [".a.", "abc", ".c."], {"a": "or_6", "b": "or_3", "c": "or_2"})
    elif people == "batraciens":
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


def plaque(c: Canvas, m: dict, people: str, kind: str, y: int, h: int) -> None:
    """La plaque du bas : unie pour une carte (Godot y pose les cartouches) ; l'emblème du peuple pour un
    sort ; l'emblème et deux couronnes pour un commandant."""
    if people == "batraciens":
        top = h // 2
        wood_plank(c, 4, y, 112, top, m, seed=13, nails=False)
        wood_plank(c, 4, y + top, 112, h - top, m, seed=17, nails=False)
    elif people == "oiseaux":
        steel_plate(c, 4, y, 112, h, m)
        # deux rivets dans l'écart entre les cartouches, hors de leur chemin
        rivet(c, 72, y + 2, m["iron"])
        rivet(c, 72, y + h - 4, m["iron"])
    else:
        c.rect(4, y, 112, h, "sauge_7")
        c.hline(4, 115, y, "sauge_9")
        c.vline(4, y, y + h - 1, "sauge_9")
        c.hline(4, 115, y + h - 1, "peau_grise_4")
        c.vline(115, y + 1, y + h - 1, "sauge_5")
    if kind == "sort":
        zoom_spell_plaque(c, people, m, y, h)
    elif kind == "commandant":
        zoom_commander_plaque(c, people, m, y, h)


def zoom_spell_plaque(c: Canvas, people: str, m: dict, y0: int, h: int) -> None:
    """Sorts : à la place des stats, l'emblème du peuple sur une plaque."""
    cx = 60
    cy = y0 + h // 2
    if people == "batraciens":
        # ondes de magie de l'étang autour d'un nénuphar en fleur
        scale = h / 32
        for (rx, ry, col) in [(40, 12, "vase_3"), (30, 9, "gris_3"), (20, 6, "eau_2")]:
            ry = max(3, round(ry * scale))
            for x in range(cx - rx, cx + rx + 1):
                t = 1 - ((x - cx) / rx) ** 2
                if t < 0:
                    continue
                for sgn in (-1, 1):
                    yy = round(cy - 2 + sgn * ry * math.sqrt(t))
                    if y0 + 1 <= yy <= y0 + h - 2:
                        c.put(x, yy, col)
        c.sprite(cx - 7, cy - 3, LILY_PAD, LILY_PAD_KEYS)
        c.sprite(cx - 4, cy - 9, LILY_BIG, LILY_BIG_KEYS)
        for (x, dy) in ((cx - 22, -8), (cx + 20, 6), (cx + 26, -7), (cx - 28, 5)):
            yy = cy + dy
            if y0 + 1 <= yy and yy + 2 <= y0 + h - 2:
                c.sprite(x, yy, [".a.", "abc", ".c."], {"a": "eau_4", "b": "eau_5", "c": "eau_3"})
    else:
        shield = [
            "oooooooooooooooooooo",
            "oaabbbbbbbbbbbbbbbco",
            "obsssssssssssssssddo",
        ] + ["obsssssssssssssssddo"] * (9 if h >= 30 else 6) + [
            ".obsssssssssssssddo.",
            "..obsssssssssssddo..",
            "...obsssssssssddo...",
            ".....oobsssddoo.....",
            ".......oooooo.......",
        ]
        top = cy - len(shield) // 2
        c.sprite(cx - 10, top, shield, {"o": m["outline"], "a": m["w5"], "b": m["w4"], "c": m["w3"],
                                        "d": m["w1"], "s": m["red"]})
        if h >= 30:
            c.sprite(cx - 8, top + 2, EAGLE, EAGLE_GOLD)
        else:
            c.sprite(cx - 5, top + 3, EAGLE_SMALL, EAGLE_GOLD)
        for gx in (22, 90):
            c.sprite(gx, cy - 3, [
                "....oo",
                "..ooao",
                ".oabbo",
                "oabbo.",
                "obbo..",
                ".oo...",
            ], {"o": m["outline"], "a": m["red_light"], "b": m["red"]})


def zoom_commander_plaque(c: Canvas, people: str, m: dict, y0: int, h: int) -> None:
    """Commandants : ni coût ni stats ; l'emblème du peuple entre deux couronnes d'or."""
    cy = y0 + h // 2
    c.paste(emblem(people), 52, cy - 8)
    for cx in (24, 83):
        c.sprite(cx, cy - 4, CROWN, crown_keys(m))


def cost_setting(c: Canvas, people: str, m: dict, at: tuple[int, int]) -> None:
    """Sertissure ronde d'une case du rang du haut (le coût, les PV) : Godot pose la case dedans."""
    o, d, s, l, g = m["iron"]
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
    c.sprite(at[0], at[1], ring, {"o": o, "g": g, "l": l, "d": d})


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


# Les coins de protection du bas : assez petits pour ne pas toucher les cartouches (dont le coin le plus
# proche est à 6 px de chaque bord dans la variante à deux lignes).
CORNER_SIZE = 10


def corners(c: Canvas, people: str, m: dict) -> None:
    W, H = c.w, c.h
    o, d, s, l, g = m["iron"]
    if people == "batraciens":
        keys = {"o": "contour_1", "g": "gris_5", "l": "gris_4", "s": "gris_2", "d": "gris_1", "a": "gris_8"}
        for corner in ("br", "bl"):
            corner_protector(c, CORNER_SIZE, corner, keys)
        for (x, y) in ((0, 0), (W - 1, 0)):
            c.put(x, y, None)
    elif people == "oiseaux":
        keys = {"o": "acier_1", "g": "acier_7", "l": "acier_6", "s": "acier_4", "d": "acier_2", "a": "acier_7"}
        for corner in ("br", "bl"):
            corner_protector(c, CORNER_SIZE + 1, corner, keys, enamel=m["red"])
        for (x, y) in ((0, 0), (W - 1, 0)):
            c.put(x, y, None)
        # rivets le long des montants
        for y in (44, 68, 92):
            rivet(c, 1, y, m["iron"])
            rivet(c, W - 3, y, m["iron"])
    else:
        for (x, y) in [(0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)]:
            c.put(x, y, None)
        for (x, y) in [(1, 1), (W - 2, 1), (1, H - 2), (W - 2, H - 2)]:
            c.put(x, y, m["outline"])


def ornaments(c: Canvas, people: str, m: dict, kind: str) -> None:
    """Les ornements du bord : ligatures des montants ; au bas, un nénuphar (Batraciens) ou une plume
    d'acier (Oiseaux), dans l'écart entre les deux cartouches (CARTOUCHE_GAP)."""
    W, H = c.w, c.h
    gap_center = (CARTOUCHE_GAP[0] + CARTOUCHE_GAP[1] + 1) // 2
    if people == "batraciens":
        # ligatures de roseau sur les montants
        for y0 in (54, 90):
            cord_band(c, 0, y0, 4, 6)
            cord_band(c, W - 4, y0, 4, 6)
            c.put(0, y0, "contour_1")
            c.put(W - 1, y0 + 5, "contour_1")
        # nénuphar en fleur posé sur le bord du bas (les sorts ont déjà le leur sur la plaque)
        if kind == "carte":
            c.sprite(gap_center - 7, H - 7, LILY_PAD, LILY_PAD_KEYS)
            c.sprite(gap_center - 4, H - 11, LILY_BIG, LILY_BIG_KEYS)
    elif people == "oiseaux":
        # plume d'acier et de rouge au bas du cadre
        c.sprite(gap_center - 9, H - 6, [
            "ooooooooooooooooo.",
            "oaabbbbbbbbbbbbcco",
            ".obrrrrrssssssscdo",
            "..oorrrrsssssddoo.",
            "....ooooooooooo...",
        ], {"o": m["outline"], "a": m["w5"], "b": m["w4"], "c": m["w3"], "d": m["w1"],
            "r": m["red_light"], "s": m["red"]})


# --------------------------------------------------------------------------- dos de carte 40x56
# Un seul dos pour les deux peuples (bible, section 6) : le continent de Praedoria, une rose des vents d'or
# dans un médaillon, sur un champ d'encre violette, entre deux filets d'or. Le dessin est symétrique de haut
# en bas : la main de l'IA, en haut de l'écran, ne montre que le bas des dos (un demi-médaillon qui se lève).
ROSE = [
    "......o......",
    "......o......",
    ".....oGo.....",
    "..o..oGo..o..",
    "...oooGooo...",
    "...oLoGoSo...",
    "oooooLGSooooo",
    "oGGGGGWSSSSSo",
    "oooooLSSooooo",
    "...oLoSoSo...",
    "...oooSooo...",
    "..o..oSo..o..",
    ".....oSo.....",
    "......o......",
    "......o......",
]
ROSE_KEYS = {"o": "roux_1", "G": "or_6", "L": "or_5", "S": "or_3", "W": "gris_11"}


def card_back() -> Canvas:
    c = Canvas(40, 56, "violet_2")
    cx, cy = 20, 28
    # champ d'encre : de grandes ondes concentriques autour du médaillon
    for y in range(3, 53):
        for x in range(3, 37):
            d = ((x + 0.5 - cx) ** 2 + ((y + 0.5 - cy) / 1.25) ** 2) ** 0.5
            ring = int(d) % 5
            if ring == 0 and d > 11:
                c.put(x, y, "violet_3")
            elif ring == 3 and d > 11:
                c.put(x, y, "violet_1")
    # le médaillon : un disque d'encre cerclé d'or
    for y in range(cy - 11, cy + 11):
        for x in range(cx - 11, cx + 11):
            d = ((x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2) ** 0.5
            if d <= 8.6:
                c.put(x, y, "violet_3" if d > 6.6 else "violet_4" if (x + y) < cx + cy - 4 else "violet_3")
            elif d <= 9.6:
                c.put(x, y, "or_3" if (x - cx) + (y - cy) > 0 else "or_5")
            elif d <= 10.6:
                c.put(x, y, "roux_1")
    c.sprite(cx - 6, cy - 7, ROSE, ROSE_KEYS)
    # le cadre : contour, filets d'or, coins arrondis
    c.frame(0, 0, 40, 56, "contour_1")
    c.frame(1, 1, 38, 54, "violet_1")
    c.frame(2, 2, 36, 52, "or_2")
    c.hline(3, 36, 2, "or_5")
    c.vline(2, 3, 52, "or_3")
    c.frame(4, 4, 32, 48, "or_2")
    # fleurons d'or au milieu du haut et du bas (symétriques)
    for (fy, rows) in ((5, ["oGo", ".o."]), (49, [".o.", "oSo"])):
        c.sprite(cx - 2, fy, rows, {"o": "or_2", "G": "or_5", "S": "or_3"})
    # coins : un losange d'or
    for (x, y) in ((6, 6), (32, 6), (6, 48), (32, 48)):
        c.sprite(x - 1, y - 1, [".a.", "abc", ".c."], {"a": "or_6", "b": "or_3", "c": "or_2"})
    for (x, y) in [(0, 0), (39, 0), (0, 55), (39, 55)]:
        c.put(x, y, None)
    for (x, y) in [(1, 1), (38, 1), (1, 54), (38, 54)]:
        c.put(x, y, "contour_1")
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
