"""Le village du Peuple du Grand-Étang : une île du marais à la nuit tombante, quatre maisons de chaume
et de tuiles aux fenêtres allumées, un bassin sacré, un jardin de lotus, un ponton, un pont vers la Route.

Même langue que le décor du Marécage : eau sombre et calme, vert sourd, pierre grise, lumière du haut à
gauche ; les seules couleurs vives sont les lanternes, les noren et les érables.
"""
from __future__ import annotations

import math
import random

from terrain import (Canvas, DARKER, Fine, LIGHTER, Scene, TILE, band, bayer, big, border, ellipse, foliage, lambert, line,
                     outline, polygon, rect_mask, thinned)

# Chaque maison : son toit, son noren (sombre, vif), ce qu'elle a devant elle.
HOUSES = {
    "doyenne": ("tuile", ("rainette_2", "rainette_3")),
    "forge": ("tuile_sombre", ("laque_2", "laque_3")),
    "pecheurs": ("chaume", ("dendrobate_2", "dendrobate_3")),
    "soins": ("chaume", ("jade_2", "jade_3")),
}
HOUSE_W, HOUSE_H = 208, 196
FOOTPRINT_W, FOOTPRINT_H = 160, 96


def matter_of(c: str) -> str:
    if c in "~=":
        return "eau"
    if c in ":DSI":
        return "chemin"
    return "herbe"


def paint_ground(s: Scene) -> None:
    g, n, n2 = s.ground, s.noise, s.noise2
    s.spread(matter_of)
    dist = shore_distance(s, 24)
    for y in range(s.h):
        for x in range(s.w):
            m = s.at(x, y)
            if m == "eau":
                v = 1.0 - dist[y][x] / 24 + (n.fbm(x / 120, y / 60, 3) - 0.5) * 0.7
                g.put(x, y, dither(v, x, y, [(0.12, "contour_1"), (0.62, "vase_1"), (9, "vase_2")]))
            elif m == "chemin":
                v = n2.fbm(x / 13, y / 9, 3)
                g.put(x, y, "bois_2" if v < 0.24 else ("bois_4" if v > 0.78 else "bois_3"))
            else:
                v = n.fbm(x / 68, y / 48, 3)
                g.put(x, y, speckle(dither(v, x, y, [(0.4, "sauge_1"), (0.62, "sauge_2"), (9, "roseau_1")]), n2.at(x / 2.4, y / 1.8)))
    # la berge : une lèvre d'herbe claire, une tranche de terre, un filet d'eau sombre
    for y in range(s.h):
        for x in range(s.w):
            m = s.at(x, y)
            if m == "eau":
                deep = next((k for k in range(1, 9) if s.at(x, y - k) != "eau"), 9)
                if deep <= 2:
                    g.put(x, y, "bois_3" if n.at(x / 3, 3 + deep) > 0.35 else "bois_2")
                elif deep <= 4:
                    g.put(x, y, "bois_1" if n.at(x / 2.5, y / 2) > 0.72 else "bois_2")
                elif deep <= 6:
                    g.put(x, y, "bois_1")
                elif deep == 8 and x % 15 not in (0, 1, 2, 9):
                    g.put(x, y, "vase_3")
            elif s.at(x, y + 1) == "eau" or s.at(x - 1, y) == "eau":
                g.put(x, y, "roseau_3" if n.at(x / 3, y / 3) > 0.6 else "roseau_2")
            elif s.at(x, y + 3) == "eau" or s.at(x - 2, y) == "eau" or s.at(x, y - 1) == "eau" or s.at(x + 1, y) == "eau":
                g.put(x, y, "roseau_2" if m == "herbe" and n.at(x / 2, y / 2) > 0.55 else "roseau_1")
            elif m == "chemin" and (s.at(x, y - 1) == "herbe" or s.at(x, y - 2) == "herbe"):
                g.put(x, y, "bois_2")
            elif m == "herbe" and "chemin" in (s.at(x, y + 1), s.at(x, y + 2)) and n.at(x / 2, y / 3) > 0.35:
                g.put(x, y, "roseau_1")


def speckle(color: str, v: float) -> str:
    """Le grain d'une matière : ici et là, un ton de plus ou de moins."""
    if v > 0.86:
        return LIGHTER.get(color, color)
    return DARKER.get(color, color) if v < 0.1 and color != "sauge_1" else color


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
    for _ in range(3600):
        x, y = r.randrange(s.w), r.randrange(8, s.h)
        if s.at(x, y) == "herbe" and s.at(x, y - 6) == "herbe":
            if s.noise.fbm(x / 68, y / 48, 3) < 0.36:
                continue
            c = "roseau_2" if r.random() < 0.35 else "roseau_1"
            for dx, h, lean in ((0, r.randint(4, 7), 0), (2, r.randint(3, 5), 1), (-2, r.randint(2, 4), -1)):
                for k in range(h):
                    g.put(x + dx + lean * (k // 3), y - k, c if k else "sauge_1")
        elif s.at(x, y) == "chemin" and r.random() < 0.4:
            w = r.randint(2, 4)
            if all(s.at(x + i, y + j) == "chemin" for i in (-1, w) for j in (-1, 3)):
                g.rect(x, y, w, 2, "bois_4")
                g.hline(x, x + w - 2, y, "bois_5")
                g.hline(x, x + w, y + 2, "bois_2")
    for _ in range(30):
        x, y = r.randrange(s.w), r.randrange(s.h)
        flower = r.choice([("gris_10", "or_5"), ("magie_2", "or_5"), ("laque_rouge_3", "or_5")])
        for _ in range(5):
            fx, fy = x + r.randint(-15, 15), y + r.randint(-11, 11)
            if s.at(fx, fy) == "herbe" and s.at(fx, fy + 7) == "herbe":
                g.vline(fx + 1, fy + 3, fy + 6, "roseau_1")
                g.put(fx + 2, fy + 5, "roseau_2")
                g.sprite(fx - 1, fy - 1, [".aa.", "abba", "abba", ".aa."], {"a": flower[0], "b": flower[1]})
    for _ in range(230):
        x, y, length = r.randrange(s.w), r.randrange(s.h), r.randint(6, 20)
        if all(s.at(x + k, y + j) == "eau" for k in range(-8, length + 8, 2) for j in (-10, 0, 6)):
            g.hline(x, x + length, y, "vase_2")
            g.hline(x + 2, x + length - 2, y, "vase_3")
            if length > 12:
                g.hline(x + length // 2, x + length // 2 + 2, y, "gris_3")
                g.hline(x + 5, x + length - 6, y + 3, "vase_2")
    pads = [(r.randrange(s.w), r.randrange(s.h)) for _ in range(330)]
    for (x, y) in pads:
        pond = 30 * TILE < x < 40 * TILE and 17 * TILE < y < 23 * TILE
        near = any(s.at(x + dx, y + dy) != "eau" for dx, dy in ((52, 0), (-52, 0), (0, 44), (0, -44)))
        if near or pond:
            lily_pad(s, x, y, r.randint(8, 14), r, r.random() < (0.55 if pond else 0.13))
    lotus = random.Random(5)
    for _ in range(60):
        x, y = lotus.randint(31 * TILE, 40 * TILE), lotus.randint(18 * TILE, 22 * TILE)
        lily_pad(s, x, y, lotus.randint(10, 14), lotus, lotus.random() < 0.5)
    for _ in range(1100):
        x, y = r.randrange(s.w), r.randrange(48, s.h)
        if s.at(x, y) == "eau" and near_plain_shore(s, x, y):
            reeds(s, x, y, r)


def near_plain_shore(s: Scene, x: int, y: int) -> bool:
    if any(s.tile(x // TILE + dx, y // TILE + dy) in "=" for dx in (-2, -1, 0, 1, 2) for dy in (-1, 0, 1, 2)):
        return False
    if any(s.at(x + dx, y - k) == "chemin" for dx in (-12, 0, 12) for k in (8, 24, 40)):
        return False
    # les roseaux montent : jamais devant la berge du haut d'une case où l'on marche au sud
    return any(s.at(x + dx, y + dy) == "herbe" for dx, dy in ((14, 0), (-14, 0), (0, 16), (0, -18)))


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
        for k in (1, 2):
            if (x + k, y + k) not in m:
                s.ground.put(x + k, y + k, "contour_1")
    for (x, y) in m:
        s.ground.put(x, y, band(lambert(x, y, cx, cy, rx, ry, 1.4), ramp, [0.66, 0.9]))
    for k in range(7):                          # les nervures
        b = a + math.tau * (k + 1) / 8
        for (x, y) in line(cx, cy, cx + math.cos(b) * rx * 0.75, cy + math.sin(b) * ry * 0.75):
            if (x, y) in m and (x + y) % 3:
                s.ground.put(x, y, ramp[0] if k % 2 else ramp[1])
    for (x, y) in border(m):
        if (x, y + 1) not in m:
            s.ground.put(x, y, "vase_2")
    if flower:
        petals = r.choice([("gris_10", "gris_7"), ("axolotl_2", "axolotl_1"), ("magie_2", "magie_1")])
        Fine(s.ground).sprite(cx // 2 - 3, cy // 2 - 4, ["..a.a..", ".aabaa.", "abacaba", ".bbbbb.", "..ddd.."],
                        {"a": petals[0], "b": petals[1], "c": "or_5", "d": "vase_1"})


def reeds(s: Scene, x: int, y: int, r: random.Random) -> None:
    for _ in range(r.randint(5, 9)):
        bx, h, lean = x + r.randint(-9, 9), r.randint(14, 34), r.uniform(-0.18, 0.18)
        for k in range(h):
            t = k / h
            px = round(bx + lean * k * (0.5 + t))
            s.ground.put(px, y - k, "vase_2" if t < .2 else ("roseau_1" if t < .55 else ("roseau_2" if t < .85 else "roseau_3")))
            if t < 0.6:
                s.ground.put(px + 1, y - k, "vase_2" if t < .3 else "sauge_1")
        if h > 26 and r.random() < 0.6:
            tx = round(bx + lean * h * 1.3)
            s.ground.rect(tx, y - h + 1, 3, 9, "roux_2")
            s.ground.vline(tx, y - h + 2, y - h + 8, "roux_4")
            s.ground.vline(tx + 1, y - h, y - h + 9, "roux_3")


def paint_planks(s: Scene) -> None:
    """Le pont (planches en travers) et le ponton : du bois usé sur des pieux, avec leur ombre sur l'eau."""
    cells = {(x, y) for x, y, _ in s.cells("=")}
    g = s.ground
    for (cx, cy) in cells:
        for y in range(cy * TILE, (cy + 1) * TILE):
            for x in range(cx * TILE, (cx + 1) * TILE):
                k, along = (x, y) if cy in (14,) else (y, x)
                seam, plank = k % 11, k // 11
                c = "bois_1" if seam == 10 else ("bois_4" if seam == 0 else "bois_3")
                fibre = s.noise2.at(along / 9 + plank * 7.7, k / 1.3)
                if 0 < seam < 10 and fibre > 0.72:
                    c = "bois_2"
                elif 0 < seam < 9 and fibre < 0.14:
                    c = "bois_4"
                if seam == 5 and along % TILE in (5, 26):   # un clou à chaque bout
                    c = "contour_3"
                g.put(x, y, c)
    for (cx, cy) in cells:
        x0, y0 = cx * TILE, cy * TILE
        if (cx, cy + 1) not in cells and cy + 1 < s.lines:
            g.rect(x0, y0 + 30, TILE, 2, "bois_2")
            g.rect(x0, y0 + 32, TILE, 2, "bois_1")
            g.rect(x0, y0 + 34, TILE, 6, "contour_1")
            for x in (x0 + 4, x0 + 24):
                g.rect(x, y0 + 32, 4, 11, "bois_2")
                g.vline(x, y0 + 32, y0 + 42, "bois_3")
                g.hline(x - 2, x + 5, y0 + 43, "vase_3")
        for side, x in ((-1, x0), (1, x0 + TILE - 4)):
            if (cx + side, cy) not in cells and s.tile(cx + side, cy) == "~":
                g.rect(x, y0, 4, TILE, "bois_4")
                g.vline(x + (3 if side < 0 else 0), y0, y0 + TILE - 1, "bois_2")
                g.vline(x + (0 if side < 0 else 1), y0, y0 + TILE - 1, "bois_5")
                g.rect(x, y0 + 8, 4, 7, "rainette_3")
                g.hline(x, x + 3, y0 + 8, "rainette_4")
                g.rect(x, y0 + 15, 4, 3, "rainette_1")


def house(kind: str) -> Canvas:
    """Une maison de face, vue de trois quarts : un grand toit débordant, un mur de bois et de papier, la
    porte au milieu sous son noren. L'emprise au sol : 160×96, centrée en bas de l'image."""
    roof, noren = HOUSES[kind]
    c = Canvas(HOUSE_W, HOUSE_H)
    left, right, wall_top, bottom = 28, 180, 116, HOUSE_H - 3
    # le mur : un soubassement de pierre, des planches, des poteaux
    for y in range(wall_top, bottom + 1):
        for x in range(left, right):
            if y > bottom - 9:
                course = (bottom - y) // 5
                joint = (x + course * 9) % 19 == 0 or (bottom - y) % 5 == 4 and course == 0
                col = "peau_grise_5" if y == bottom - 8 else ("peau_grise_1" if joint else ("peau_grise_4" if (x + course * 9) % 19 < 4 else "peau_grise_3"))
            else:
                plank = x // 11
                col = "bois_1" if x % 11 == 10 else ("bois_3" if x % 11 == 0 else "bois_2")
                if x % 11 in (3, 4, 7) and (y * 3 + plank * 17) % 23 < 8:
                    col = "bois_1" if x % 11 == 7 else "bois_3"
                if y < wall_top + 24:
                    col = "bois_1" if y < wall_top + 21 or (x + y) % 2 else col
            c.put(x, y, col)
    for x in (left, left + 48, right - 54, right - 6):
        c.rect(x, wall_top, 6, bottom - wall_top - 7, "bois_3")
        c.rect(x, wall_top, 2, bottom - wall_top - 7, "bois_4")
        c.vline(x + 5, wall_top, bottom - 9, "bois_1")
        for y in range(wall_top + 26, bottom - 12, 9):
            c.vline(x + 3, y, y + 4, "bois_2")
    # les fenêtres de papier, éclairées de l'intérieur
    for x0 in (left + 12, right - 42):
        for y in range(140, 172):
            for x in range(x0, x0 + 30):
                d = math.hypot((x - x0 - 14.5) / 18, (y - 158) / 20) + bayer(x, y) * 0.12
                c.put(x, y, "or_6" if d < 0.55 else ("or_5" if d < 0.92 else "roux_6"))
        for x in (x0 + 9, x0 + 20):
            c.vline(x, 140, 171, "roux_3")
        for y in (150, 161):
            c.hline(x0, x0 + 29, y, "roux_3")
        for k in (1, 2):
            c.frame(x0 - k, 140 - k, 30 + 2 * k, 32 + 2 * k, "bois_1" if k == 1 else "bois_3")
        c.rect(x0 - 4, 174, 38, 3, "bois_4")
        c.hline(x0 - 4, x0 + 33, 174, "bois_5")
        c.hline(x0 - 3, x0 + 32, 177, "bois_1")
    # la porte (la case du milieu : 32 pixels) et son noren
    x0 = HOUSE_W // 2 - 16
    c.rect(x0 - 4, 136, 40, bottom - 135, "bois_1")
    c.vline(x0 - 3, 138, bottom, "bois_3")
    c.vline(x0 + 34, 138, bottom, "bois_3")
    for y in range(140, bottom + 1):
        for x in range(x0, x0 + 32):
            v = (y - 140) / 54 + (bayer(x, y) - 0.5) * 0.12
            c.put(x, y, "roux_2" if v < 0.5 else ("roux_4" if v < 0.76 else "roux_5"))
    c.rect(x0, bottom - 3, 32, 4, "bois_4")
    c.hline(x0, x0 + 31, bottom - 3, "bois_5")
    for x in range(x0, x0 + 32):
        k = x - x0
        if k in (10, 21):
            continue
        for y in range(140, 162 + round(math.sin(k * 0.9))):
            fold = k % 11 in (3, 7) and y > 146
            c.put(x, y, noren[0] if fold or k % 11 == 9 or y > 160 else noren[1])
    Fine(c).sprite(x0 // 2 + 5, 73, [".a..a.", "aaaaaa", ".aaaa."], {"a": "gris_10"})
    c.rect(x0 - 4, 137, 40, 3, "bois_4")
    c.hline(x0 - 4, x0 + 35, 137, "bois_5")
    draw_roof(c, roof, wall_top)
    outline(c)
    # deux lanternes de papier sous l'avant-toit
    for x in (x0 - 19, x0 + 40):
        c.vline(x + 5, 131, 134, "contour_2")
        lantern = ellipse(x + 5.5, 142, 5.5, 7)
        for (px, py) in lantern:
            v = math.hypot(px - x - 4, (py - 141) * 0.8)
            c.put(px, py, "or_6" if v < 2.4 else ("or_5" if v < 3.6 else ("roux_5" if px < x + 9 else "rainette_3")))
        for (px, py) in border(lantern):
            c.put(px, py, "rainette_3")
        for y in (138, 142, 146):
            for px in range(x + 1, x + 10, 2):
                c.put(px, y, "roux_5")
        c.rect(x + 3, 134, 5, 2, "contour_2")
        c.rect(x + 3, 148, 5, 2, "contour_2")
        c.vline(x + 5, 150, 153, "rainette_3")
    front_props(Fine(c), kind, left // 2, right // 2)
    return c


def draw_roof(c: Canvas, roof: str, wall_top: int) -> None:
    eave = wall_top + 14
    ridge_l, ridge_r, top = 60, HOUSE_W - 61, 13
    straw = random.Random(4)
    tone = [straw.random() for _ in range(977)]
    for y in range(top, eave + 1):
        t = (y - top) / (eave - top)
        spread = t ** 1.35                     # la pente s'adoucit vers le bas : un toit relevé
        x0, x1 = round(ridge_l - (ridge_l - 4) * spread), round(ridge_r + (HOUSE_W - 5 - ridge_r) * spread)
        for x in range(x0, x1 + 1):
            u = (x - x0) / max(1, x1 - x0)
            light = 0.62 - u * 0.4 + (0.12 if t < 0.25 else 0)
            fan = HOUSE_W / 2 + (x - HOUSE_W / 2) / (0.62 + 0.38 * spread)     # les lignes s'écartent vers le bas
            if roof == "chaume":
                jag = int(tone[int(fan) % 977] * 5)
                layer, row = divmod(y - top + jag, 19)
                strand = tone[(int(fan * 1.3) * 7 + layer * 131) % 977]
                v = light + (strand - 0.5) * 0.42 - (0.34 if row > 16 else 0) + (0.12 if row < 3 else 0)
                c.put(x, y, band(v, ["bois_2", "roux_2", "bois_3", "dorure_1", "bois_5"], [0.08, 0.2, 0.5, 0.78]))
            else:
                ramp = (["etoffe_1", "etoffe_2", "etoffe_3", "etoffe_4"] if roof == "tuile"
                        else ["laque_1", "laque_2", "laque_3", "laque_4"])
                rib = int(fan) % 10
                sag = 1 if rib in (0, 1, 8, 9) else 0      # le bas arrondi de chaque tuile
                row = (y - top + sag) % 11
                v = light + 0.26 * math.cos((rib - 2) / 10 * math.tau) - (0.34 if row == 10 else 0) + (0.14 if row == 0 else 0)
                c.put(x, y, band(v, ramp, [0.2, 0.46, 0.74]))
    # l'avant-toit : son épaisseur
    for x in range(4, HOUSE_W - 4):
        lift = 4 if x < 10 or x > HOUSE_W - 11 else (2 if x < 18 or x > HOUSE_W - 19 else 0)
        for k in range(8 if roof == "chaume" else 5):
            if roof == "chaume":
                col = "bois_1" if k == 7 else ("bois_2" if k > 4 or (x * 5) % 7 == 0 else ("bois_5" if k == 0 else "bois_4"))
            else:
                col = "contour_3" if k > 2 or x % 10 > 7 else ("etoffe_5" if k == 0 else "etoffe_4")
            c.put(x, eave + 1 + k - lift, col)
    # le faîte et ses bois croisés
    c.rect(ridge_l - 8, top - 4, ridge_r - ridge_l + 17, 8, "bois_2")
    c.rect(ridge_l - 8, top - 4, ridge_r - ridge_l + 17, 2, "bois_4")
    c.hline(ridge_l - 8, ridge_r + 8, top - 4, "bois_5")
    c.rect(ridge_l - 8, top + 2, ridge_r - ridge_l + 17, 2, "bois_1")
    for x in range(ridge_l + 5, ridge_r - 3, 20):
        c.rect(x, top - 6, 6, 12, "bois_3")
        c.rect(x, top - 6, 2, 12, "bois_5")
        c.vline(x + 5, top - 6, top + 5, "bois_1")
        c.hline(x, x + 5, top, "bois_1")
    if roof == "tuile":
        for x, k in ((ridge_l - 9, -1), (ridge_r + 9, 1)):
            for (px, py) in line(x, top, x + k * 6, top - 8):
                c.vline(px, py, py + 1, "or_5")
                c.vline(px, py + 2, py + 3, "or_2")


def front_props(c: Fine, kind: str, left: int, right: int) -> None:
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
    c = Canvas(104, 120)
    for y in range(68, 117):
        half = 6 + max(0, y - 104) * 0.8 + (1 if y % 7 < 3 else 0)
        for x in range(round(52 - half), round(52 + half)):
            bark = (x * 5 + y // 6 * 3) % 7
            c.put(x, y, "bois_1" if bark == 0 else ("bois_4" if x < 50 - half / 3 else ("bois_2" if x > 53 else "bois_3")))
    ramp = (["roux_1", "rainette_2", "rainette_3", "rainette_4", "rainette_5"] if red
            else ["vase_1", "vase_2", "vase_3", "vase_4", "vase_5"])
    blobs = [(52, 52, 36, 28), (27, 56, 21, 17), (77, 58, 21, 17), (40, 32, 23, 19), (66, 34, 23, 19), (52, 66, 28, 17),
             (30, 42, 15, 11), (74, 45, 15, 11), (54, 24, 17, 12), (42, 62, 14, 10), (64, 64, 13, 9)]
    foliage(c, [(x + r.randint(-3, 3), y + r.randint(-2, 2), rx, ry) for x, y, rx, ry in blobs], ramp, seed)
    outline(c, "contour_2" if not red else "roux_1")
    return c


def bamboo(seed: int) -> Canvas:
    r = random.Random(seed)
    c = Canvas(56, 104)
    for i in range(7):
        x, h = 9 + i * 5 + r.randint(-1, 1), r.randint(60, 90)
        base = 98 - (i % 3) * 3
        for k in range(h):
            joint = k % 14 == 0
            for d, col in enumerate(("roseau_4" if i % 2 else "jade_4", "roseau_3" if i % 2 else "jade_3", "roseau_1")):
                c.put(x + d, base - k, ("sauge_1" if joint else col) if k % 14 != 1 else "roseau_4")
        for _ in range(9):
            ly, d = base - r.randint(h // 2, h), r.choice((-1, 1))
            for k in range(10):
                for w in range(2 if 2 < k < 7 else 1):
                    c.put(x + 1 + d * k, ly + k // 2 + w, "vase_4" if k < 4 or w else "vase_5")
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
    return thinned(big(c), "bois_1" if char == "P" else "contour_2")


def banner() -> Canvas:
    """L'oriflamme du Grand-Étang : celle du décor du Marécage."""
    c = Canvas(48, 104)
    c.rect(8, 4, 2, 97, "peau_grise_4")
    c.vline(10, 4, 100, "peau_grise_2")
    for (x, y) in ellipse(9.5, 4, 4, 4):
        c.put(x, y, "or_5" if x + y < 13 else "or_3")
    c.rect(7, 11, 37, 2, "peau_grise_4")
    c.hline(7, 43, 12, "peau_grise_2")
    for j in range(60):
        for i in range(28):
            if j > 47 and abs(i - 13.5) < (j - 47) * 1.1:
                continue
            fold = math.sin((i + j / 7) / 4.4)
            edge = j < 3 or i in (1, 26)
            c.put(14 + i, 14 + j, "sauge_8" if edge else ("portee_2" if fold > 0.5 else ("portee_1" if fold > -0.4 else "vase_3")))
    Fine(c).sprite(10, 17, ["...a....", ".aabaa..", "abacaba.", ".bbbbb.."], {"a": "gris_10", "b": "sauge_8", "c": "or_5"})
    outline(c)
    return c


def torii(s: Scene, x0: int, x1: int, base: int) -> None:
    """Le portique du pont : ses deux poteaux barrent leur case, sa poutre passe au-dessus des têtes."""
    w, h = x1 - x0 + 56, 120
    c = Canvas(w, h)
    for x in (22, w - 34):
        for y in range(16, h - 1):
            for k in range(11):
                col = "rainette_5" if k == 1 else ("rainette_4" if k < 4 else ("rainette_3" if k < 7 else ("rainette_2" if k < 9 else "rainette_1")))
                c.put(x + k, y, col if y < h - 14 else ("laque_4" if k == 1 else ("laque_3" if k < 5 else "laque_1")))
    for x in range(w):
        lift = round(((x - w / 2) / (w / 2)) ** 2 * 8)
        for k in range(11):
            col = ("laque_4", "laque_3", "laque_3", "laque_1", "rainette_5", "rainette_4", "rainette_4", "rainette_3", "rainette_3", "rainette_2", "rainette_1")[k]
            c.put(x, 10 + k - lift, col)
    for k, col in enumerate(("rainette_5", "rainette_4", "rainette_3", "rainette_3", "rainette_2", "rainette_1")):
        c.hline(12, w - 13, 36 + k, col)
    c.rect(w // 2 - 8, 19, 16, 22, "bois_1")
    c.rect(w // 2 - 6, 21, 12, 18, "or_3")
    c.frame(w // 2 - 6, 21, 12, 18, "or_5")
    Fine(c).sprite(w // 4 - 2, 13, [".aa.", "abba", ".aa."], {"a": "or_1", "b": "or_6"})
    # la corde sacrée et ses papiers
    for x in range(33, w - 34):
        sag = round(math.sin((x - 33) / (w - 67) * math.pi) * 6)
        for k, col in enumerate(("bois_5", "dorure_2" if x % 4 < 2 else "bois_4", "bois_3")):
            c.put(x, 44 + sag + k, col)
        if x % 18 == 8:
            for k in range(9):
                c.rect(x + (0, 0, 2, 2, 2, 0, 0, 0, 2)[k], 47 + sag + k, 3, 1, "gris_10" if k % 3 else "gris_8")
    outline(c, "roux_1")
    s.stamp(c, x0 - 28 + 12, base - h, base - TILE)


def basin(s: Scene) -> None:
    """Le bassin sacré (3×2 cases), au milieu de la place : la lueur bleue de l'étang et un grand lotus."""
    x0, y0 = 23 * TILE, 12 * TILE
    cx, cy = x0 + 48, y0 + 30
    for (x, y) in ellipse(cx + 4, cy + 16, 56, 28):
        s.shade([(x, y)])
    stone, water = ellipse(cx, cy, 48, 28), ellipse(cx, cy, 38, 19)
    g = s.ground
    for (x, y) in stone:
        for k in range(12):
            joint = k % 6 == 5 or (x + k // 6 * 7) % 15 == 0
            g.put(x, y + k, "peau_grise_1" if joint else ("peau_grise_3" if k % 6 == 0 else "peau_grise_2"))
    for (x, y) in stone:
        g.put(x, y, speckle("peau_grise_4" if x + y < cx + cy else "peau_grise_3", s.noise.at(x / 2.5, y / 2)))
    for (x, y) in border(stone):
        g.put(x, y, "peau_grise_6" if y < cy and x < cx + 16 else "peau_grise_2")
    for i in range(12):
        a = i * math.tau / 12
        px, py = round(cx + math.cos(a) * 43), round(cy + math.sin(a) * 23.4)
        g.rect(px - 1, py - 1, 3, 2, "portee_3")
        g.hline(px - 1, px + 1, py + 1, "portee_1")
    for (x, y) in water:
        d = math.hypot((x - cx) / 38, (y - cy) / 19)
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
    c = big(c)
    for j in range(c.h):
        for i in range(c.w):
            if c.px[j][i]:
                g.put(cx - 17 + i, cy - 18 + j, c.px[j][i])


def build() -> None:
    s = Scene("village")
    paint_ground(s)
    paint_details(s)
    paint_planks(s)
    basin(s)
    for x, y, _ in s.cells("L"):
        s.glow(x * TILE + 16, y * TILE + 20, 68)
    items = []
    for b in s.data["batiments"]:
        x, y = b["case"]
        items.append((y + 3, "maison", x, b["type"]))
    items += [(y + 1, c, x, None) for x, y, c in s.cells("LTBEJPF")]
    for (bottom, kind, x, extra) in sorted(items, key=lambda i: (i[0], i[2])):
        base, left = bottom * TILE, x * TILE
        if kind == "maison":
            s.shade(rect_mask(left + 12, base - 12, FOOTPRINT_W + 12, 20))
            for wx in (left + 28, left + 132):
                s.glow(wx, base + 16, 36)
            s.glow(left + 80, base + 16, 40)
            s.stamp(house(extra), left - 24, base - HOUSE_H, base - FOOTPRINT_H)
        elif kind in "TE":
            s.shade(ellipse(left + 22, base - 2, 40, 14))
            s.stamp(tree(x * 31 + bottom, kind == "E"), left - 36, base - 118, base - TILE)
        elif kind == "B":
            s.shade(ellipse(left + 22, base - 2, 24, 8))
            s.stamp(bamboo(x), left - 12, base - 102, base - TILE)
        elif kind == "F":
            s.stamp(banner(), left + 6, base - 104, base - TILE)
        else:
            sprite = small(kind)
            s.shade(ellipse(left + 20, base - 4, 16, 6))
            s.stamp(sprite, left + (TILE - sprite.w) // 2, base - sprite.h - 2, base - TILE)
    posts = s.cells("I")
    torii(s, posts[0][0] * TILE, posts[1][0] * TILE + 12, (posts[0][1] + 1) * TILE)
    s.save()


if __name__ == "__main__":
    build()
