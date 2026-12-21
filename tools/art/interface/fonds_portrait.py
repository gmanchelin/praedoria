"""Fonds des portraits de commandant, 112x96 (fenêtre d'illustration de la carte zoomée).

Le portrait 64x64 (fond transparent) se pose dessus, centré en largeur et calé en bas : il occupe
x 24..87, y 32..95. Le fond reste calme : une bannière du peuple dont l'emblème se voit au-dessus de
la tête, un mur sombre, des bords plus sombres (vignette).
"""
from __future__ import annotations

import math

from pixel import Canvas, ValueNoise, bayer

W, H = 112, 96


def _vignette(x: int, y: int) -> float:
    dx = (x + 0.5 - W / 2) / (W * 0.62)
    dy = (y + 0.5 - H * 0.42) / (H * 0.7)
    return math.sqrt(dx * dx + dy * dy)


def _stepped(ramp: list[str], v: float, x: int, y: int, dither: float = 0.18) -> str:
    """v de 0 (sombre) à 1 (clair), tramage léger seulement à la frontière entre deux tons."""
    idx = v * (len(ramp) - 1)
    base = int(math.floor(idx))
    frac = idx - base
    if frac > 1 - dither + bayer(x, y) * dither * 2 - dither:
        base += 1
    return ramp[max(0, min(len(ramp) - 1, base))]


def backdrop(people: str) -> Canvas:
    c = Canvas(W, H)
    n = ValueNoise(5 if people == "batraciens" else 9)
    if people == "batraciens":
        wall = ["contour_1", "vase_1", "vase_2", "sauge_1", "sauge_2"]
        for y in range(H):
            for x in range(W):
                plank = x // 14
                seam = x % 14 == 0
                v = 0.85 - _vignette(x, y) * 0.75 + (n.at(plank * 3.1, y / 30) - 0.5) * 0.15
                col = _stepped(wall, max(0.0, v), x, y)
                if seam:
                    col = "contour_1" if v < 0.5 else "vase_1"
                c.put(x, y, col)
        for x in (12, 99):
            sconce(c, x, 30, people)
        banner(c, people)
    else:
        wall = ["contour_1", "acier_1", "acier_2", "acier_3", "acier_4"]
        for y in range(H):
            for x in range(W):
                row = y // 10
                off = 9 if row % 2 else 0
                joint = y % 10 == 0 or (x + off) % 18 == 0
                v = 0.82 - _vignette(x, y) * 0.75 + (n.at((x + off) // 18 * 2.3, row * 1.7) - 0.5) * 0.18
                col = _stepped(wall, max(0.0, v), x, y)
                if joint:
                    col = "contour_1" if v < 0.55 else "acier_1"
                c.put(x, y, col)
        for x in (12, 99):
            sconce(c, x, 30, people)
        banner(c, people)
    return c


def sconce(c: Canvas, x: int, y: int, people: str) -> None:
    """Applique murale : lanterne d'eau bleutée (Grand-Étang) ou torche (Oiseaux), avec son halo."""
    if people == "batraciens":
        lift = {"contour_1": "vase_1", "vase_1": "vase_2", "vase_2": "vase_3", "sauge_1": "sauge_2",
                "sauge_2": "sauge_3", "vase_3": "gris_3"}
    else:
        lift = {"contour_1": "acier_1", "acier_1": "acier_2", "acier_2": "acier_3", "acier_3": "acier_4",
                "acier_4": "acier_5"}
    for yy in range(y - 18, y + 19):
        for xx in range(x - 16, x + 17):
            d = ((xx - x) ** 2 + ((yy - y) * 1.2) ** 2) ** 0.5
            cur = c.get(xx, yy)
            if cur is None or cur not in lift:
                continue
            if d < 8 or (d < 15 and bayer(xx, yy) < (15 - d) / 9):
                c.put(xx, yy, lift[cur])
    if people == "batraciens":
        c.sprite(x - 3, y - 7, [
            "..oo...",
            ".o..o..",
            "ooooooo",
            "oaebbdo",
            "oebbbdo",
            "oebbcdo",
            "obbccdo",
            "ooooooo",
            "..odo..",
            "...o...",
        ], {"o": "contour_1", "a": "eau_5", "b": "eau_4", "c": "eau_3", "d": "gris_2", "e": "gris_4"})
    else:
        c.sprite(x - 3, y - 7, [
            "..a.a..",
            ".abab..",
            ".bcbca.",
            "abcdcb.",
            ".bcdc..",
            "ooooooo",
            ".olllo.",
            "..oso..",
            "..oso..",
            "...o...",
        ], {"a": "rouge_3", "b": "or_3", "c": "or_5", "d": "or_6", "o": "acier_1", "l": "acier_5",
            "s": "acier_3"})


def banner(c: Canvas, people: str) -> None:
    x0, x1 = 36, 75
    if people == "batraciens":
        cloth = ("vase_2", "vase_3", "gris_3", "portee_1")
        rod = ("peau_grise_1", "peau_grise_3", "sauge_5")
    else:
        # T25 : l'étoffe rouge des Oiseaux, l'ombre tirant vers le bordeaux (plus de roux)
        cloth = ("bordeaux_1", "rouge_1", "rouge_2", "rouge_3")
        rod = ("acier_2", "acier_4", "acier_6")
    # tringle
    for x in range(x0 - 6, x1 + 7):
        c.put(x, 3, rod[2] if x < (x0 + x1) // 2 else rod[1])
        c.put(x, 4, rod[0])
    for ex in (x0 - 7, x1 + 7):
        c.sprite(ex - 1, 2, ["ab", "bc", "bc", "ab"][:3], {"a": rod[2], "b": rod[1], "c": rod[0]})
    # étoffe : plis verticaux, plus sombre vers les bords
    for y in range(5, 80):
        for x in range(x0, x1 + 1):
            fold = math.sin((x - x0) / 3.2)
            t = abs(x - (x0 + x1) / 2) / ((x1 - x0) / 2)
            v = 0.55 + fold * 0.25 - t * 0.35 - max(0, y - 40) * 0.006
            col = cloth[max(0, min(3, int(v * 4)))]
            if x in (x0, x1):
                col = "contour_1"
            c.put(x, y, col)
    # galon en haut
    c.hline(x0, x1, 5, cloth[3])
    c.hline(x0, x1, 6, "or_3" if people == "oiseaux" else "sauge_5")
    c.hline(x0, x1, 7, cloth[0])
    # emblème
    cx = (x0 + x1) // 2
    if people == "batraciens":
        c.sprite(cx - 7, 11, [
            "......aa......",
            "....aabbaa....",
            "..a.abccba.a..",
            ".aba.abba.aba.",
            ".abbaabbaabba.",
            "..abbcddcbba..",
            "...aacddcaa...",
            ".ffffaaaaffff.",
            "fggggggggggggf",
            "fghhhhgggggg.f",
            ".fghhggggg.gf.",
            "..fffffffffff.",
        ], {"a": "brume_1", "b": "gris_11", "c": "brume_2", "d": "or_5", "f": "vase_1", "g": "vase_4",
            "h": "vase_5"})
    else:
        c.sprite(cx - 8, 10, [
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
        ], {"o": "contour_1", "L": "gris_10", "R": "acier_5", "G": "or_5", "W": "or_5", "k": "contour_1"})
