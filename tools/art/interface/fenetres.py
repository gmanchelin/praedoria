"""Cadres extensibles (9-slice) : fenêtre, boutons, bandeau de phase, panneau de texte.

Coins jamais étirés ; bords et centre étirés : ils sont unis ou périodiques à 1 px dans le sens de
l'étirement (des rayures parallèles au bord), pour s'étirer sans défaut.
- fenetre_cadre.png 24x24, coins 8 : bois verdi et fer du Grand-Étang, intérieur sombre (texte clair).
- bouton_<état>.png 16x16, coins 4 : normal, survol, appuye, desactive.
- bandeau_phase.png 32x12, marges 8 à gauche et à droite, 3 en haut et en bas.
- panneau_texte.png 12x12, marges 4 : zone de texte encastrée dans une fenêtre.
"""
from __future__ import annotations

from pixel import Canvas

INTERIOR = "contour_3"


def stripes_9slice(size: int, corner: int, top: list[str], left: list[str], right: list[str],
                   bottom: list[str], centre: str) -> Canvas:
    """Bords en rayures : top[i] = couleur de la ligne i depuis le haut (i < corner), etc."""
    c = Canvas(size, size, centre)
    for i in range(corner):
        c.hline(0, size - 1, i, top[i])
        c.hline(0, size - 1, size - 1 - i, bottom[i])
    for i in range(corner):
        for y in range(corner, size - corner):
            c.put(i, y, left[i])
            c.put(size - 1 - i, y, right[i])
    return c


def window_frame() -> Canvas:
    # rayures du bord : contour, bois (clair -> sombre), filet de fer, liseré d'eau, ombre intérieure
    top = ["contour_1", "sauge_4", "sauge_3", "sauge_3", "sauge_2", "contour_1", "gris_3", "contour_2"]
    left = ["contour_1", "sauge_4", "sauge_3", "sauge_3", "sauge_2", "contour_1", "gris_3", "contour_2"]
    right = ["contour_1", "sauge_1", "sauge_2", "sauge_3", "sauge_3", "contour_1", "vase_3", INTERIOR]
    bottom = ["contour_1", "sauge_1", "sauge_2", "sauge_3", "sauge_3", "contour_1", "vase_3", INTERIOR]
    c = stripes_9slice(24, 8, top, left, right, bottom, INTERIOR)
    # coins : plaques de fer rivetées
    plate = [
        ".ooooooo",
        "ogglllso",
        "oglllsdo",
        "olllsddo",
        "ollsabdo",
        "olsdbcdo",
        "osdddddo",
        "oooooooo",
    ]
    keys = {"o": "contour_1", "g": "gris_5", "l": "gris_4", "s": "gris_2", "d": "gris_1",
            "a": "gris_8", "b": "gris_4", "c": "gris_1"}
    c.sprite(0, 0, plate, keys)
    c.sprite(16, 0, [r[::-1] for r in plate], {**keys, "g": "gris_4", "l": "gris_2", "s": "gris_2"})
    c.sprite(0, 16, plate[::-1], {**keys, "g": "gris_4", "l": "gris_4", "s": "gris_2"})
    c.sprite(16, 16, [r[::-1] for r in plate[::-1]], {**keys, "g": "gris_2", "l": "gris_2", "s": "gris_1"})
    # raccord des plaques avec les rayures du bois (le contour de la plaque laisse passer le liseré)
    for i in (6, 7):
        c.put(7, i, top[i] if i == 6 else "contour_2")
        c.put(i, 7, left[i] if i == 6 else "contour_2")
        c.put(16, i, top[i] if i == 6 else "contour_2")
        c.put(23 - i, 7, right[i])
        c.put(7, 23 - i, bottom[i])
        c.put(i, 16, left[i] if i == 6 else "contour_2")
        c.put(16, 23 - i, bottom[i])
        c.put(23 - i, 16, right[i])
    for (x, y) in [(0, 0), (23, 0), (0, 23), (23, 23)]:
        c.put(x, y, None)
    return c


BUTTON_STATES = {
    # contour, éclat, corps, ombre, épaisseur
    "normal": ("contour_1", "sauge_6", "sauge_3", "sauge_2", "sauge_1"),
    "survol": ("roux_1", "or_5", "sauge_4", "sauge_3", "or_1"),
    "appuye": ("contour_1", "sauge_1", "sauge_2", "sauge_2", "sauge_2"),
    "desactive": ("contour_2", "peau_grise_3", "peau_grise_2", "peau_grise_1", "peau_grise_1"),
}


def button(state: str) -> Canvas:
    o, hi, body, sh, depth = BUTTON_STATES[state]
    c = Canvas(16, 16, body)
    c.frame(0, 0, 16, 16, o)
    if state == "appuye":
        # enfoncé : ombre en haut, pas d'épaisseur en bas
        c.hline(1, 14, 1, "contour_2")
        c.vline(1, 1, 14, "contour_2")
        c.hline(2, 13, 2, depth)
        c.hline(1, 14, 14, "sauge_3")
        c.vline(14, 2, 14, "sauge_2")
    else:
        c.hline(1, 14, 1, hi)
        c.vline(1, 1, 13, hi)
        c.hline(1, 14, 13, sh)
        c.vline(14, 2, 13, sh)
        c.hline(1, 14, 14, depth)
    if state == "survol":
        c.hline(2, 13, 2, "or_3")
        c.vline(2, 2, 12, "or_3")
    # clous aux quatre coins (fer ; dorés au survol)
    stud = {"normal": ("gris_5", "gris_2"), "survol": ("or_6", "or_1"), "appuye": ("gris_4", "gris_1"),
            "desactive": ("peau_grise_3", "peau_grise_1")}[state]
    dy = 1 if state == "appuye" else 0
    for (x, y) in [(2, 2), (12, 2), (2, 11), (12, 11)]:
        c.put(x + (1 if x > 8 else 0), y + dy, stud[0])
        c.put(x + (1 if x > 8 else 0), y + dy + 1, stud[1])
    # coins arrondis
    for (x, y) in [(0, 0), (15, 0), (0, 15), (15, 15)]:
        c.put(x, y, None)
    for (x, y) in [(1, 1), (14, 1), (1, 14), (14, 14)]:
        c.put(x, y, o)
    return c


def phase_band() -> Canvas:
    """Bandeau de phase 32x12 : banderole sombre aux extrémités en queue d'aronde, pour un texte clair."""
    c = Canvas(32, 12)
    rows = ["contour_1", "sauge_4", "sauge_2", "vase_1", "vase_1", "vase_1", "vase_1", "vase_1",
            "vase_1", "vase_2", "sauge_1", "contour_1"]
    for y, col in enumerate(rows):
        c.hline(0, 31, y, col)
    caps = [
        "oooooooo",
        ".olllllS",
        "..odSSSS",
        "...odddd",
        "...odddd",
        "..odddddd",
        "..odddddd",
        "...odddd",
        "...odddd",
        "..odvvvv",
        ".odsssss",
        "oooooooo",
    ]
    keys = {"o": "contour_1", "l": "sauge_4", "S": "sauge_2", "d": "vase_1", "v": "vase_2", "s": "sauge_1"}
    for y, row in enumerate(caps):
        for x, ch in enumerate(row[:8]):
            if ch == ".":
                c.put(x, y, None)
                c.put(31 - x, y, None)
            elif ch in keys:
                c.put(x, y, keys[ch])
                c.put(31 - x, y, keys[ch] if ch not in ("l",) else "sauge_3")
    # clous dorés aux extrémités
    for x in (5, 26):
        c.sprite(x, 5, ["ab", "bc"], {"a": "or_5", "b": "or_3", "c": "or_1"})
    return c


def text_panel() -> Canvas:
    """Panneau encastré 12x12 (marges 4) : ombre en haut et à gauche, lèvre claire en bas et à droite."""
    c = Canvas(12, 12, "contour_2")
    c.hline(0, 11, 0, "contour_1")
    c.vline(0, 0, 11, "contour_1")
    c.hline(1, 11, 11, "sauge_2")
    c.vline(11, 1, 11, "sauge_2")
    c.hline(1, 10, 1, "contour_1")
    c.vline(1, 1, 10, "contour_1")
    c.hline(2, 10, 10, "contour_3")
    c.vline(10, 2, 10, "contour_3")
    c.put(0, 0, None)
    c.put(11, 11, "sauge_1")
    return c
