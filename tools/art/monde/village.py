"""Le village du Peuple du Grand-Étang : une île du marais à la nuit tombante, quatre maisons de chaume
et de tuiles aux fenêtres allumées, un bassin sacré, un jardin de lotus, un ponton, un pont vers la Route.

Même langue que le décor du Marécage : eau sombre et calme, vert sourd, pierre grise, lumière du haut à
gauche ; les seules couleurs vives sont les lanternes, les noren et les érables.
"""
from __future__ import annotations

import math
import random

from terrain import (Canvas, Scene, TILE, band, bayer, border, ellipse, foliage, lambert, line, outline, polygon,
                     rect_mask)

# Chaque maison : son toit, son noren (sombre, vif), ce qu'elle a devant elle.
HOUSES = {
    "doyenne": ("tuile", ("rainette_2", "rainette_3")),
    "forge": ("tuile_sombre", ("laque_2", "laque_3")),
    "pecheurs": ("chaume", ("dendrobate_2", "dendrobate_3")),
    "soins": ("chaume", ("jade_2", "jade_3")),
}
HOUSE_W, HOUSE_H = 104, 98
FOOTPRINT_W, FOOTPRINT_H = 80, 48


def matter_of(c: str) -> str:
    if c in "~=":
        return "eau"
    if c in ":DSI":
        return "chemin"
    return "herbe"


def paint_ground(s: Scene) -> None:
    g, n, n2 = s.ground, s.noise, s.noise2
    s.spread(matter_of)
    dist = shore_distance(s, 12)
    for y in range(s.h):
        for x in range(s.w):
            m = s.at(x, y)
            if m == "eau":
                v = 1.0 - dist[y][x] / 12 + (n.fbm(x / 60, y / 30, 3) - 0.5) * 0.7
                g.put(x, y, dither(v, x, y, [(0.12, "contour_1"), (0.62, "vase_1"), (9, "vase_2")]))
            elif m == "chemin":
                v = n2.fbm(x / 7, y / 5, 2)
                g.put(x, y, "bois_2" if v < 0.27 else ("bois_4" if v > 0.78 else "bois_3"))
            else:
                v = n.fbm(x / 34, y / 24, 3)
                g.put(x, y, dither(v, x, y, [(0.4, "sauge_1"), (0.62, "sauge_2"), (9, "roseau_1")]))
    # la berge : une lèvre d'herbe claire, une tranche de terre, un filet d'eau sombre
    for y in range(s.h):
        for x in range(s.w):
            m = s.at(x, y)
            if m == "eau":
                up = [s.at(x, y - k) for k in (1, 2, 3, 4)]
                if up[0] != "eau":
                    g.put(x, y, "bois_3" if n.at(x / 2, 3) > 0.35 else "bois_2")
                elif up[1] != "eau":
                    g.put(x, y, "bois_2")
                elif up[2] != "eau":
                    g.put(x, y, "bois_1")
                elif up[3] != "eau" and x % 7 not in (0, 1):
                    g.put(x, y, "vase_3")
            elif s.at(x, y + 1) == "eau" or s.at(x - 1, y) == "eau":
                g.put(x, y, "roseau_2")
            elif s.at(x, y - 1) == "eau" or s.at(x + 1, y) == "eau":
                g.put(x, y, "roseau_1")
            elif m == "chemin" and s.at(x, y - 1) == "herbe":
                g.put(x, y, "bois_2")
            elif m == "herbe" and s.at(x, y + 1) == "chemin" and n.at(x / 1.5, y / 1.5) > 0.35:
                g.put(x, y, "roseau_1")


def dither(v: float, x: int, y: int, steps) -> str:
    """La couleur du palier de v, tramée étroitement à chaque frontière."""
    for i, (t, c) in enumerate(steps):
        if v < t - 0.03:
            return c
        if v < t + 0.03:
            return steps[i + 1][1] if (v - t + 0.03) / 0.06 > bayer(x, y) else c
    return steps[-1][1]


def shore_distance(s: Scene, far: int) -> list[list[int]]:
    d = [[0 if s.at(x, y) != "eau" else far for x in range(s.w)] for y in range(s.h)]
    for ys, xs, k in ((range(s.h), range(s.w), -1), (range(s.h - 1, -1, -1), range(s.w - 1, -1, -1), 1)):
        for y in ys:
            for x in xs:
                for (xx, yy) in ((x + k, y), (x, y + k)):
                    if 0 <= xx < s.w and 0 <= yy < s.h:
                        d[y][x] = min(d[y][x], d[yy][xx] + 1)
    return d


def paint_details(s: Scene) -> None:
    """Brins d'herbe, fleurs, cailloux du chemin, reflets, nénuphars et roseaux."""
    r = random.Random(7)
    g = s.ground
    for _ in range(1500):
        x, y = r.randrange(s.w), r.randrange(4, s.h)
        if s.at(x, y) == "herbe" and s.at(x, y - 3) == "herbe":
            if s.noise.fbm(x / 34, y / 24, 3) < 0.36:
                continue
            c = "roseau_2" if r.random() < 0.35 else "roseau_1"
            for dx, h in ((0, 3), (1, 2), (-1, 1)):
                for k in range(h):
                    g.put(x + dx, y - k, c if k else "sauge_1")
        elif s.at(x, y) == "chemin" and r.random() < 0.35:
            g.put(x, y, "bois_5")
            g.put(x + 1, y, "bois_4")
            g.put(x, y + 1, "bois_2")
    for _ in range(26):
        x, y = r.randrange(s.w), r.randrange(s.h)
        flower = r.choice([("gris_10", "or_5"), ("magie_2", "or_5"), ("laque_rouge_3", "or_5")])
        for _ in range(4):
            fx, fy = x + r.randint(-7, 7), y + r.randint(-5, 5)
            if s.at(fx, fy) == "herbe" and s.at(fx, fy + 2) == "herbe":
                g.put(fx, fy, flower[1])
                for dx, dy in ((1, 0), (-1, 0), (0, -1), (0, 1)):
                    g.put(fx + dx, fy + dy, flower[0] if dy <= 0 else "roseau_1")
    for _ in range(210):
        x, y, length = r.randrange(s.w), r.randrange(s.h), r.randint(3, 10)
        if all(s.at(x + k, y + j) == "eau" for k in range(-4, length + 4) for j in (-5, 0, 3)):
            for k in range(length):
                g.put(x + k, y, "vase_3" if 0 < k < length - 1 else "vase_2")
            if length > 6:
                g.put(x + length // 2, y, "gris_3")
    pads = [(r.randrange(s.w), r.randrange(s.h)) for _ in range(330)]
    for (x, y) in pads:
        pond = 30 * TILE < x < 40 * TILE and 17 * TILE < y < 23 * TILE
        near = any(s.at(x + dx, y + dy) != "eau" for dx, dy in ((26, 0), (-26, 0), (0, 22), (0, -22)))
        if near or pond:
            lily_pad(s, x, y, r.choice((4, 5, 6, 7)), r, r.random() < (0.55 if pond else 0.13))
    lotus = random.Random(5)
    for _ in range(60):
        x, y = lotus.randint(31 * TILE, 40 * TILE), lotus.randint(18 * TILE, 22 * TILE)
        lily_pad(s, x, y, lotus.choice((5, 6, 7)), lotus, lotus.random() < 0.5)
    for _ in range(1100):
        x, y = r.randrange(s.w), r.randrange(24, s.h)
        if s.at(x, y) == "eau" and near_plain_shore(s, x, y):
            reeds(s, x, y, r)


def near_plain_shore(s: Scene, x: int, y: int) -> bool:
    if any(s.tile(x // TILE + dx, y // TILE + dy) in "=" for dx in (-2, -1, 0, 1, 2) for dy in (-1, 0, 1, 2)):
        return False
    if any(s.at(x + dx, y - k) == "chemin" for dx in (-6, 0, 6) for k in (4, 12, 20)):
        return False
    # les roseaux montent : jamais devant la berge du haut d'une case où l'on marche au sud
    return any(s.at(x + dx, y + dy) == "herbe" for dx, dy in ((7, 0), (-7, 0), (0, 8), (0, -9)))


def lily_pad(s: Scene, cx: int, cy: int, rx: int, r: random.Random, flower: bool) -> None:
    ry = rx * 0.62
    m = ellipse(cx, cy, rx, ry)
    if any(s.ground.get(x, y) not in ("contour_1", "vase_1", "vase_2", "vase_3", "gris_3") or s.at(x, y) != "eau"
           or s.tile(x // TILE, y // TILE) == "=" for (x, y) in m):
        return
    a = r.uniform(0, math.tau)
    m -= polygon([(cx, cy), (cx + math.cos(a - .35) * rx * 1.5, cy + math.sin(a - .35) * ry * 1.5),
                  (cx + math.cos(a + .35) * rx * 1.5, cy + math.sin(a + .35) * ry * 1.5)])
    ramp = r.choice([["vase_3", "vase_4", "vase_5"], ["vase_3", "vase_3", "vase_4"], ["roseau_1", "roseau_2", "roseau_3"]])
    for (x, y) in m:
        s.ground.put(x + 1, y + 1, "contour_1") if (x + 1, y + 1) not in m else None
    for (x, y) in m:
        s.ground.put(x, y, band(lambert(x, y, cx, cy, rx, ry, 1.4), ramp, [0.66, 0.9]))
    for (x, y) in border(m):
        if (x, y + 1) not in m:
            s.ground.put(x, y, "vase_2")
    if flower:
        petals = r.choice([("gris_10", "gris_7"), ("axolotl_2", "axolotl_1"), ("magie_2", "magie_1")])
        s.ground.sprite(cx - 3, cy - 4, ["..a.a..", ".aabaa.", "abacaba", ".bbbbb.", "..ddd.."],
                        {"a": petals[0], "b": petals[1], "c": "or_5", "d": "vase_1"})


def reeds(s: Scene, x: int, y: int, r: random.Random) -> None:
    for _ in range(r.randint(3, 6)):
        bx, h, lean = x + r.randint(-4, 4), r.randint(7, 17), r.uniform(-0.18, 0.18)
        for k in range(h):
            t = k / h
            s.ground.put(round(bx + lean * k * (0.5 + t)), y - k,
                         "vase_2" if t < .2 else ("roseau_1" if t < .55 else ("roseau_2" if t < .85 else "roseau_3")))
        if h > 13 and r.random() < 0.6:
            tx = round(bx + lean * h * 0.8 * 1.3)
            for k in range(5):
                s.ground.put(tx, y - h + 4 - k + 2, "roux_3")
                s.ground.put(tx + 1, y - h + 4 - k + 2, "roux_2")


def paint_planks(s: Scene) -> None:
    """Le pont (planches en travers) et le ponton : du bois usé sur des pieux, avec leur ombre sur l'eau."""
    cells = {(x, y) for x, y, _ in s.cells("=")}
    for (cx, cy) in cells:
        for y in range(cy * TILE, (cy + 1) * TILE):
            for x in range(cx * TILE, (cx + 1) * TILE):
                k = x if cy in (14,) else y
                seam = k % 5
                c = "bois_1" if seam == 4 else ("bois_4" if seam == 0 else "bois_3")
                if s.noise2.at(x / 3, y / 3 + k // 5 * 9) > 0.8 and seam != 4:
                    c = "bois_2"
                s.ground.put(x, y, c)
    for (cx, cy) in cells:
        x0, y0 = cx * TILE, cy * TILE
        if (cx, cy + 1) not in cells and cy + 1 < s.lines:
            for x in range(x0, x0 + TILE):
                s.ground.put(x, y0 + 15, "bois_2")
                s.ground.put(x, y0 + 16, "bois_1")
                for k in (17, 18, 19):
                    s.ground.put(x, y0 + k, "contour_1")
            for x in (x0 + 2, x0 + 12):
                s.ground.rect(x, y0 + 16, 2, 5, "bois_2")
        for side, x in ((-1, x0), (1, x0 + TILE - 2)):
            if (cx + side, cy) not in cells and s.tile(cx + side, cy) == "~":
                s.ground.rect(x, y0, 2, TILE, "bois_4")
                s.ground.vline(x + (1 if side < 0 else 0), y0, y0 + TILE - 1, "bois_2")
                s.ground.rect(x, y0 + 4, 2, 3, "rainette_3")
                s.ground.rect(x, y0 + 7, 2, 2, "rainette_1")


def house(kind: str) -> Canvas:
    """Une maison de face, vue de trois quarts : un grand toit débordant, un mur de bois et de papier, la
    porte au milieu sous son noren. L'emprise au sol : 80×48, centrée en bas de l'image."""
    roof, noren = HOUSES[kind]
    c = Canvas(HOUSE_W, HOUSE_H)
    left, right, wall_top, bottom = 14, 90, 58, HOUSE_H - 2
    # le mur : un soubassement de pierre, des planches, des poteaux
    for y in range(wall_top, bottom + 1):
        for x in range(left, right):
            if y > bottom - 4:
                col = "peau_grise_4" if y == bottom - 3 else ("peau_grise_2" if (x + (y % 2) * 5) % 11 == 0 else "peau_grise_3")
            else:
                col = "bois_2" if x % 6 else "bois_1"
                if y < wall_top + 13:
                    col = "bois_1" if y < wall_top + 10 else col
            c.put(x, y, col)
    for x in (left, left + 24, right - 27, right - 3):
        c.rect(x, wall_top, 3, bottom - wall_top - 3, "bois_3")
        c.vline(x, wall_top, bottom - 4, "bois_4")
        c.vline(x + 2, wall_top, bottom - 4, "bois_1")
    # les fenêtres de papier, éclairées de l'intérieur
    for x0 in (left + 6, right - 21):
        for y in range(70, 86):
            for x in range(x0, x0 + 15):
                d = math.hypot((x - x0 - 7) / 9, (y - 79) / 10)
                c.put(x, y, "or_6" if d < 0.5 else ("or_5" if d < 0.85 else "roux_6"))
        for x in (x0 + 4, x0 + 10):
            c.vline(x, 70, 85, "roux_3")
        c.hline(x0, x0 + 14, 77, "roux_3")
        c.frame(x0 - 1, 69, 17, 18, "bois_1")
        c.hline(x0 - 1, x0 + 15, 87, "bois_4")
    # la porte (la case du milieu : 16 pixels) et son noren
    x0 = HOUSE_W // 2 - 8
    c.rect(x0 - 2, 68, 20, bottom - 67, "bois_1")
    for y in range(70, bottom + 1):
        for x in range(x0, x0 + 16):
            c.put(x, y, "roux_2" if y < 84 else ("roux_4" if y < 91 else "roux_5"))
    c.rect(x0, bottom - 1, 16, 2, "bois_5")
    for x in range(x0, x0 + 16):
        if x - x0 in (5, 10):
            continue
        for y in range(70, 81 + (x - x0) % 2):
            c.put(x, y, noren[1] if (x - x0) % 5 < 3 else noren[0])
    c.sprite(x0 + 5, 73, [".a..a.", "aaaaaa", ".aaaa."], {"a": "gris_10"})
    c.hline(x0 - 2, x0 + 17, 69, "bois_4")
    draw_roof(c, roof, wall_top)
    outline(c)
    # deux lanternes de papier sous l'avant-toit
    for x in (x0 - 9, x0 + 20):
        c.sprite(x, 66, ["..k..", ".aab.", "aabbc", "abbbc", "aabbc", ".bbc.", "..k.."],
                 {"k": "contour_2", "a": "or_6", "b": "roux_5", "c": "rainette_3"})
    front_props(c, kind, left, right, bottom)
    return c


def draw_roof(c: Canvas, roof: str, wall_top: int) -> None:
    eave = wall_top + 7
    ridge_l, ridge_r, top = 30, HOUSE_W - 31, 6
    for y in range(top, eave + 1):
        t = (y - top) / (eave - top)
        spread = t ** 1.35                     # la pente s'adoucit vers le bas : un toit relevé
        x0, x1 = round(ridge_l - (ridge_l - 2) * spread), round(ridge_r + (HOUSE_W - 3 - ridge_r) * spread)
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0)
            light = 0.62 - u * 0.4 + (0.12 if t < 0.25 else 0)
            if roof == "chaume":
                strand = ((x * 7 + (y // 9) * 13 + int((u - 0.5) * 9 * t)) * 31 % 17) / 17
                row = (y - top) % 10
                v = light + (strand - 0.5) * 0.42 - (0.32 if row == 9 else 0) + (0.12 if row == 0 else 0)
                c.put(x, y, band(v, ["bois_2", "roux_2", "bois_3", "dorure_1", "bois_5"], [0.08, 0.2, 0.5, 0.78]))
            else:
                ramp = (["etoffe_1", "etoffe_2", "etoffe_3", "etoffe_4"] if roof == "tuile"
                        else ["laque_1", "laque_2", "laque_3", "laque_4"])
                rib = int(HOUSE_W / 2 + (x - HOUSE_W / 2) / (0.62 + 0.38 * spread)) % 6
                row = (y - top) % 6
                v = light + (0.22 if rib in (0, 1) else (-0.2 if rib == 5 else 0)) - (0.3 if row == 5 else 0)
                c.put(x, y, band(v, ramp, [0.2, 0.46, 0.74]))
    # l'avant-toit : son épaisseur, puis l'ombre qu'il jette sur le mur
    for x in range(2, HOUSE_W - 2):
        lift = 2 if x < 7 or x > HOUSE_W - 8 else 0
        thick = 4 if roof == "chaume" else 2
        for k in range(thick):
            c.put(x, eave + 1 + k - lift, ("bois_4" if (x * 5) % 7 else "bois_3") if roof == "chaume" and k < 2 else
                  ("bois_2" if roof == "chaume" else ("etoffe_4" if k == 0 and x % 6 < 4 else "contour_3")))
    # le faîte et ses bois croisés
    c.rect(ridge_l - 4, top - 2, ridge_r - ridge_l + 9, 4, "bois_2")
    c.hline(ridge_l - 4, ridge_r + 4, top - 2, "bois_4")
    c.hline(ridge_l - 4, ridge_r + 4, top + 1, "bois_1")
    for x in range(ridge_l + 3, ridge_r, 10):
        c.rect(x, top - 3, 3, 6, "bois_3")
        c.vline(x, top - 3, top + 2, "bois_5")
    if roof == "tuile":
        for x, k in ((ridge_l - 5, -1), (ridge_r + 5, 1)):
            for (px, py) in line(x, top, x + k * 3, top - 4):
                c.put(px, py, "or_3")
                c.put(px, py + 1, "or_2")


def front_props(c: Canvas, kind: str, left: int, right: int, bottom: int) -> None:
    if kind == "forge":                       # une enseigne : un marteau d'acier
        c.rect(left + 2, 88, 9, 8, "bois_1")
        c.sprite(left + 3, 86, ["aaaaaaa", "abbbbbc", ".bbbbc.", "..kk...", "..kk...", ".kkkk.."],
                 {"a": "acier_6", "b": "acier_4", "c": "acier_2", "k": "acier_2"})
    elif kind == "pecheurs":                  # des poissons qui sèchent
        for i, x in enumerate(range(left + 5, left + 22, 6)):
            c.sprite(x, 88, [".k.", "aab", "aab", "aab", ".b.", "a.b"],
                     {"k": "bois_4", "a": "gris_7" if i % 2 else "gris_5", "b": "gris_4"})
    elif kind == "soins":                     # des herbes suspendues
        for i, x in enumerate(range(left + 5, left + 22, 6)):
            c.sprite(x, 88, [".k.", "aba", "aab", "bab", ".b."],
                     {"k": "bois_4", "a": "jade_4" if i % 2 else "roseau_3", "b": "jade_3"})
    elif kind == "doyenne":                   # deux lions de pierre… en forme de grenouille
        for x in (left + 11, right - 20):
            c.sprite(x, 86, [".aa..aa..", "abkaabka.", "aabbbbbc.", "abbbbbbc.", ".abbbbc..", "aabbbbcc.", "abcbbcbc.", "aaabbbccc"],
                     {"a": "peau_grise_6", "b": "peau_grise_5", "c": "peau_grise_3", "k": "contour_3"})


def tree(seed: int, red: bool) -> Canvas:
    r = random.Random(seed)
    c = Canvas(52, 60)
    for y in range(34, 58):
        half = 3 + max(0, y - 52)
        for x in range(26 - half, 26 + half):
            c.put(x, y, "bois_4" if x < 25 - half // 2 else ("bois_2" if x > 26 else "bois_3"))
    ramp = (["roux_1", "rainette_2", "rainette_3", "rainette_4", "rainette_5"] if red
            else ["vase_1", "vase_2", "vase_3", "vase_4", "vase_5"])
    blobs = [(26, 26, 18, 14), (14, 28, 11, 9), (38, 29, 11, 9), (20, 16, 12, 10), (33, 17, 12, 10), (26, 33, 14, 9)]
    foliage(c, [(x + r.randint(-2, 2), y + r.randint(-1, 1), rx, ry) for x, y, rx, ry in blobs], ramp, seed)
    outline(c, "contour_2" if not red else "roux_1")
    return c


def bamboo(seed: int) -> Canvas:
    r = random.Random(seed)
    c = Canvas(28, 52)
    for i in range(6):
        x, h = 5 + i * 3 + r.randint(-1, 1), r.randint(30, 45)
        base = 48 - (i % 3)
        for k in range(h):
            joint = k % 8 == 0
            c.put(x, base - k, "roseau_4" if joint else ("jade_4" if i % 2 else "roseau_3"))
            c.put(x + 1, base - k, "roseau_1" if joint else "roseau_2")
        for _ in range(5):
            ly, d = base - r.randint(h // 2, h), r.choice((-1, 1))
            for k in range(5):
                c.put(x + d * k, ly + k // 2, "vase_4" if k < 3 else "vase_5")
    outline(c)
    return c


SMALL = {
    # lanterne de pierre (tōrō)
    "L": (["......kk......", ".....kaak.....", "...kkaabbkk...", ".kaaaabbbbcck.", "kaabbbbbbbbcck", ".kkkkkkkkkkkk.",
           "..kaowwwwobk..", "..kaowyywobk..", "..kbowyywock..", "..kbowwwwock..", ".kkkkkkkkkkkk.", ".kaabbbbbbcck.",
           "..kkkkkkkkkk..", "....kabbck....", "....kabbck....", "....kabbck....", "....kabbck....", "...kaabbcck...",
           "..kaabbbbcck..", "..kkkkkkkkkk.."],
          {"k": "contour_2", "a": "peau_grise_5", "b": "peau_grise_4", "c": "peau_grise_2", "o": "roux_4", "w": "or_5", "y": "or_6"}),
    # jarres
    "J": (["....kkkkk.....", "...kabbbck....", "....kkkkk.....", "...kabbbck....", "..kaabbbcck...", ".kaabbbbbcck..",
           ".kabbbbbbcck..", ".kdddddddddk..", ".kabbbbbbcckkk", ".kabbbbbbckabk", "..kabbbbckabbc", "...kkkkkkkabbc", "..........kkk."],
          {"k": "contour_2", "a": "brun_5", "b": "brun_4", "c": "brun_2", "d": "tatouage_1"}),
    # panneau de bois
    "P": (["kkkkkkkkkkkkkk", "kaaaaaaaaaaabk", "kabkkbkkkbkbbk", "kabbbbbbbbbbbk", "kabkkkbkkbkbbk", "kbbbbbbbbbbbck",
           "kkkkkkkkkkkkkk", ".....kabk.....", ".....kabk.....", ".....kabk.....", "....kkkkkk...."],
          {"k": "bois_1", "a": "bois_5", "b": "bois_4", "c": "bois_3"}),
}


def small(char: str) -> Canvas:
    rows, keys = SMALL[char]
    c = Canvas(max(map(len, rows)), len(rows))
    c.sprite(0, 0, rows, keys)
    return c


def banner() -> Canvas:
    """L'oriflamme du Grand-Étang : celle du décor du Marécage, plus petite."""
    c = Canvas(24, 52)
    c.vline(4, 2, 50, "peau_grise_4")
    c.vline(5, 2, 50, "peau_grise_2")
    c.sprite(3, 0, [".a.", "aba", ".a."], {"a": "or_3", "b": "or_5"})
    c.hline(3, 21, 5, "peau_grise_4")
    for j in range(30):
        for i in range(14):
            if j > 23 and abs(i - 6.5) < (j - 23) * 1.1:
                continue
            fold = math.sin((i + j / 7) / 2.2)
            c.put(7 + i, 7 + j, "sauge_8" if j < 2 else ("portee_2" if fold > 0.5 else ("portee_1" if fold > -0.4 else "vase_3")))
    c.sprite(10, 16, ["...a....", ".aabaa..", "abacaba.", ".bbbbb.."], {"a": "gris_10", "b": "sauge_8", "c": "or_5"})
    outline(c)
    return c


def torii(s: Scene, x0: int, x1: int, base: int) -> None:
    """Le portique du pont : ses deux poteaux barrent leur case, sa poutre passe au-dessus des têtes."""
    w, h = x1 - x0 + 28, 60
    c = Canvas(w, h)
    for x in (11, w - 17):
        for y in range(8, h - 1):
            for k, col in enumerate(("rainette_4", "rainette_3", "rainette_3", "rainette_2", "rainette_1")):
                c.put(x + k, y, col if y < h - 7 else ("laque_3" if k < 2 else "laque_1"))
    for x in range(w):
        lift = round(((x - w / 2) / (w / 2)) ** 2 * 4)
        for k, col in enumerate(("laque_3", "laque_2", "rainette_4", "rainette_3", "rainette_2")):
            c.put(x, 5 + k - lift, col)
    for y, col in ((18, "rainette_4"), (19, "rainette_3"), (20, "rainette_2")):
        c.hline(6, w - 7, y, col)
    c.rect(w // 2 - 4, 9, 8, 11, "bois_1")
    c.rect(w // 2 - 3, 10, 6, 9, "or_3")
    c.sprite(w // 2 - 2, 12, [".aa.", "abba", ".aa."], {"a": "or_1", "b": "or_6"})
    # la corde sacrée et ses papiers
    for x in range(16, w - 17):
        sag = round(math.sin((x - 16) / (w - 33) * math.pi) * 3)
        c.put(x, 22 + sag, "bois_5")
        c.put(x, 23 + sag, "bois_3")
        if x % 9 == 4:
            c.sprite(x, 24 + sag, ["aa", ".a", "aa"], {"a": "gris_10"})
    outline(c, "roux_1")
    s.stamp(c, x0 - 14 + 6, base - h, base - TILE)


def basin(s: Scene) -> None:
    """Le bassin sacré (3×2 cases), au milieu de la place : la lueur bleue de l'étang et un grand lotus."""
    x0, y0 = 23 * TILE, 12 * TILE
    cx, cy = x0 + 24, y0 + 15
    for (x, y) in ellipse(cx + 2, cy + 8, 28, 14):
        s.shade([(x, y)])
    stone, rim, water = ellipse(cx, cy, 24, 14), ellipse(cx, cy - 1, 22, 12), ellipse(cx, cy, 19, 9.5)
    g = s.ground
    for (x, y) in stone:
        for k in range(6):
            g.put(x, y + k, "peau_grise_2" if (x // 6 + k // 3) % 4 else "peau_grise_1")
    for (x, y) in stone:
        g.put(x, y, "peau_grise_4" if x + y < cx + cy else "peau_grise_3")
    for (x, y) in border(stone):
        g.put(x, y, "peau_grise_6" if y < cy and x < cx + 8 else "peau_grise_2")
    for i in range(12):
        a = i * math.tau / 12
        g.put(round(cx + math.cos(a) * 21.5), round(cy + math.sin(a) * 11.7), "portee_3")
    for (x, y) in water:
        d = math.hypot((x - cx) / 19, (y - cy) / 9.5)
        col = "eau_4" if d < 0.3 else ("eau_3" if d < 0.6 else "eau_2")
        if 0.22 < d < 0.38 or 0.52 < d < 0.68:
            col = {"eau_4": "eau_3", "eau_3": "eau_2", "eau_2": "eau_3"}[col] if bayer(x, y) > 0.5 else col
        g.put(x, y, col)
    for (x, y) in border(water):
        g.put(x, y, "contour_3" if y < cy else "eau_1")
    c = Canvas(17, 13)
    c.sprite(0, 0, ["........a........", "......abba.......", "...a..abba..a....", "..aba.abba.aba...", "..abbaabbaabba...",
                    "a..abbabbabba..a.", "aba.abbccbba.aba.", ".abbaabccbaabba..", "..abbbbbbbbbba...", "...ddbbbbbbdd....",
                    ".eedddddddddee...", "..eeeeeeeeeee...."],
             {"a": "gris_11", "b": "axolotl_2", "c": "or_6", "d": "axolotl_1", "e": "vase_4"})
    for j in range(c.h):
        for i in range(c.w):
            if c.px[j][i]:
                g.put(cx - 8 + i, cy - 9 + j, c.px[j][i])


def build() -> None:
    s = Scene("village")
    paint_ground(s)
    paint_details(s)
    paint_planks(s)
    basin(s)
    for x, y, _ in s.cells("L"):
        s.glow(x * TILE + 8, y * TILE + 10, 34)
    items = []
    for b in s.data["batiments"]:
        x, y = b["case"]
        items.append((y + 3, "maison", x, b["type"]))
    items += [(y + 1, c, x, None) for x, y, c in s.cells("LTBEJPF")]
    for (bottom, kind, x, extra) in sorted(items, key=lambda i: (i[0], i[2])):
        base, left = bottom * TILE, x * TILE
        if kind == "maison":
            s.shade(rect_mask(left + 6, base - 6, FOOTPRINT_W + 6, 10))
            for wx in (left + 14, left + 66):
                s.glow(wx, base + 8, 18)
            s.glow(left + 40, base + 8, 20)
            s.stamp(house(extra), left - 12, base - HOUSE_H, base - FOOTPRINT_H)
        elif kind in "TE":
            s.shade(ellipse(left + 11, base - 1, 20, 7))
            s.stamp(tree(x * 31 + bottom, kind == "E"), left - 18, base - 59, base - TILE)
        elif kind == "B":
            s.shade(ellipse(left + 11, base - 1, 12, 4))
            s.stamp(bamboo(x), left - 6, base - 51, base - TILE)
        elif kind == "F":
            s.stamp(banner(), left + 3, base - 52, base - TILE)
        else:
            sprite = small(kind)
            s.shade(ellipse(left + 10, base - 2, 8, 3))
            s.stamp(sprite, left + (TILE - sprite.w) // 2, base - sprite.h - 1, base - TILE)
    posts = s.cells("I")
    torii(s, posts[0][0] * TILE, posts[1][0] * TILE + 6, (posts[0][1] + 1) * TILE)
    s.save()


if __name__ == "__main__":
    build()
