"""Grappe d'Œufs du Grand-Étang : la ponte sacrée du royaume, accrochée à une gerbe de roseaux.

Artéfact biologique (Engager : invoquez un jeton Têtard). Au matin, dans la brume, une grosse grappe
d'œufs verts translucides pend aux roseaux, à fleur d'eau ; une corde sacrée (shimenawa) et ses papiers
pliés (shide) en font un objet du culte. Dans chaque œuf, un embryon ; l'un des têtards en est déjà
sorti et file dans l'eau, à droite. La vignette : quelques œufs en gros plan, l'embryon en virgule.
"""
from __future__ import annotations

import random

import estampe
from estampe import bands, glints, reed, ripple, round_tones, treeline
from px import Canvas, Mask, border, capsule, compose, ellipse, polygon, sprite

PEUPLE = "batraciens"
W, H = 112, 96
HORIZON = 56
WATERLINE = 61            # la surface de l'eau sous la grappe

# ---------------------------------------------------------------- couleurs
SKY = ("Matin 4", "Matin 3", "Brume 1")
FAR, NEAR = "Matin 2", "Matin 1"
WATER = ("Matin 1", "Vase 4", "Vase 3")
WATER_UP = {"Matin 1": "Matin 2", "Vase 4": "Matin 1", "Vase 3": "Vase 4", "Brume 1": "Matin 3",
            "Matin 2": "Brume 1"}
WATER_DOWN = {"Matin 1": "Vase 4", "Vase 4": "Vase 3", "Vase 3": "Vase 2", "Matin 2": "Matin 1"}
JELLY = ("Jade 3", "Jade 4", "Jade 5")        # ombre, ton propre, lumière de la gelée
JELLY_HI, JELLY_RIM = "Jade 6", "Jade 1"
EMBRYO = "Laque 1"
REEDS = ("Vase 2", "Roseau 1", "Roseau 2", "Roseau 3")
ROPE = ("Bois 4", "Brun 5", "Brun 6")
PAPER = ("Gris 11", "Brume 2")

# ---------------------------------------------------------------- la grappe : (x, y, rayon), de l'arrière vers l'avant
EGGS_BACK = [(47, 38, 4), (55, 35, 4.5), (63, 37, 4), (70, 41, 4), (43, 46, 4), (51, 43, 4.5), (60, 44, 4.5),
             (68, 49, 4.5), (75, 48, 3.5)]
EGGS_FRONT = [(46, 54, 4.5), (55, 52, 4.5), (64, 54, 4.5), (72, 56, 4), (40, 53, 3.5), (50, 60, 4.5),
              (59, 61, 4.5), (68, 62, 4), (44, 62, 3.5)]
HATCHED = (75, 48)        # l'œuf vide d'où le têtard est sorti


def sky_and_water(cv: Canvas) -> None:
    bands(cv, 0, W, [(0, SKY[0]), (24, SKY[1]), (44, SKY[2])], HORIZON, dither=2)
    # le soleil du matin, pâle, en haut à gauche dans la brume
    sun = ellipse(22.5, 17.5, 9, 9)
    cv.fill(sun, "Gris 11", "fond")
    for (x, y) in border(sun):
        if estampe.bayer(x, y) < 0.5:
            cv.put(x, y, SKY[0], "fond")
    # bancs de brume devant le soleil
    for (y, x0, x1) in ((19, 6, 40), (23, 14, 52), (15, 0, 18), (31, 60, 104), (36, 76, 112)):
        cv.fill(capsule((x0, y), (x1, y), 1.2), SKY[1] if y < 24 else "Matin 4", "fond")
    cv.fill(treeline(W, HORIZON - 4, 13, (9, 15), seed=4), FAR, "fond")
    cv.fill(treeline(W, HORIZON, 7, (5, 9), seed=9), NEAR, "fond")
    bands(cv, 0, W, [(HORIZON, WATER[0]), (70, WATER[1]), (86, WATER[2])], H, dither=2)
    # le reflet brisé de la lisière, sous l'horizon
    for x in range(W):                         # le reflet sombre de la lisière, en trait brisé
        cv.put(x, HORIZON, "Vase 4", "fond")
        if (x * 5) % 13 < 8:
            cv.put(x, HORIZON + 1, "Vase 4", "fond")
    water = {(x, y) for y in range(HORIZON + 4, H) for x in range(W)}
    glints(cv, (0, HORIZON + 4, W, H - HORIZON - 4), 46, WATER_UP, seed=7, length=(3, 12), only=water)


def side_reeds(cv: Canvas) -> None:
    """Des roseaux et des massettes sur les deux bords, un nénuphar en bas à gauche."""
    for (bx, h, lean) in ((3, 40, 0.05), (7, 31, 0.15), (11, 22, -0.1), (100, 30, -0.12), (105, 38, -0.04),
                          (109, 25, 0.1)):
        pts = reed(cv, (bx, H - 1), h, lean, REEDS, thick=h > 30)
        if h > 30:
            k = int(h * 0.74)
            estampe.cattail(cv, (pts[k][0], pts[k][1] - 4), ("Roux 4", "Roux 3", "Roux 2"))
    # un nénuphar en bas à gauche, à plat
    pad = ellipse(25, 88, 10, 4) - polygon([(25, 88), (37, 82), (37, 88)])
    cv.fill(pad, "Vase 5", "fond")
    for (x, y) in pad:
        if (x, y + 1) not in pad:
            cv.put(x, y, "Vase 2", "fond")
        elif (x, y - 1) not in pad and x < 24:
            cv.put(x, y, "Roseau 3", "fond")


def stalks(fg: Canvas) -> None:
    """La gerbe de roseaux qui porte la grappe, plantée derrière elle : des tiges de 2 pixels, éclairées
    à gauche, sans contour (elles restent fines)."""
    for (bx, h, lean) in ((53, 60, -0.05), (57, 68, 0.0), (61, 58, 0.06), (65, 50, 0.1)):
        for k in range(h):
            t = k / (h - 1)
            x = round(bx + lean * k * (0.3 + t))
            y = WATERLINE + 2 - k
            fg.put(x, y, "Roseau 3" if t > 0.5 else "Roseau 2", "roseau")
            fg.put(x + 1, y, "Roseau 1" if t > 0.3 else "Vase 2", "roseau")
        tip = (round(bx + lean * (h - 1) * 1.3), WATERLINE + 3 - h)
        fg.put(tip[0], tip[1], "Roseau 4", "roseau")
    # une longue feuille arquée vers la gauche
    for k in range(13):
        x = 56 - k
        y = 20 - k + (k * k) // 10
        fg.put(x, y, "Roseau 3" if k < 8 else "Roseau 4", "roseau")
        fg.put(x, y + 1, "Roseau 1", "roseau")


def rope(fg: Canvas) -> None:
    """La corde sacrée nouée autour de la gerbe : de la paille torsadée qui ploie un peu, et deux papiers
    blancs pliés en zigzag qui en pendent."""
    path = [(44, 23), (50, 25.5), (57, 26.5), (64, 25.5), (71, 23)]
    body: Mask = set()
    for a, b in zip(path, path[1:]):
        body |= capsule(a, b, 2.4)
    for (x, y) in body:
        tone = ROPE[1]
        if (x + y) % 4 == 0:
            tone = ROPE[0]                      # la torsade
        elif (x, y - 1) not in body or (x + y) % 4 == 3:
            tone = ROPE[2]
        if (x, y + 1) not in body:
            tone = ROPE[0]
        fg.put(x, y, tone, "corde")
    # les bouts de paille qui pendent sous le nœud, au milieu
    for (x0, y0, x1, y1) in ((55, 28, 54, 35), (58, 28, 59, 34), (61, 28, 62, 33)):
        for (x, y) in capsule((x0, y0), (x1, y1), 0.6):
            fg.put(x, y, ROPE[2] if y < y0 + 2 else ROPE[1], "corde")
    zig = [
        "aaaa..",
        "aaaab.",
        ".aaaab",
        "..aaaa",
        "..aaab",
        ".aaaa.",
        "aaaab.",
        "aaab..",
        ".aaaa.",
        "..aaab",
        "..aaa.",
    ]
    for (x, y) in ((43, 25), (67, 25)):
        fg.stamp(sprite(zig, {"a": PAPER[0], "b": PAPER[1]}, x, y), "papier")


def egg(fg: Canvas, x: float, y: float, r: float, rng: random.Random, empty: bool = False) -> None:
    m = ellipse(x + 0.5, y + 0.5, r, r)
    tones = round_tones(m, x + 0.5, y + 0.5, r, r, JELLY[0], JELLY[1], JELLY[2], shift=0.4, hi=0.38)
    for p, c in tones.items():
        fg.put(p[0], p[1], c, "oeuf")
    # séparation avec l'œuf de derrière : bas et droite du bord, d'un ton plus sombre
    for (px_, py_) in border(m):
        if px_ > x + r * 0.3 or py_ > y + r * 0.3:
            fg.put(px_, py_, JELLY[0], "oeuf")
    fg.put(round(x - r * 0.45), round(y - r * 0.5), JELLY_HI, "oeuf")
    if empty:
        for (px_, py_) in ellipse(x + 0.5, y + 0.5, r - 1.5, r - 1.5):
            fg.put(px_, py_, JELLY[0], "oeuf")
        fg.put(round(x + 1), round(y), "Jade 2", "oeuf")
        return
    ex, ey = round(x), round(y)
    for (dx, dy) in ((0, 0), (1, 0), (0, 1), (1, 1)):
        fg.put(ex + dx, ey + dy, EMBRYO, "oeuf")
    tail = rng.choice(((2, 1), (-1, 1), (1, 2), (2, 0)))
    if r >= 4 and rng.random() < 0.6:
        fg.put(ex + tail[0], ey + tail[1], EMBRYO, "oeuf")
    fg.put(ex, ey, "Laque 3", "oeuf")


CLUSTER_LIGHT = (52, 42, 22, 20)      # la grappe entière est ronde : hors de cette ellipse, un ton plus bas
DOWN_ONE = {"Jade 5": "Jade 4", "Jade 4": "Jade 3", "Jade 3": "Jade 2", "Jade 6": "Jade 5"}


def jelly_mass(fg: Canvas, eggs: list[tuple[float, float, float]]) -> None:
    """La gelée commune où baignent les œufs : sombre, elle soude la grappe en une seule masse."""
    mass: Mask = set()
    for (x, y, r) in eggs:
        mass |= ellipse(x + 0.5, y + 0.5, r + 0.8, r + 0.8)
    fg.fill(mass, "Jade 2", "oeuf")


def cluster(fg: Canvas) -> Mask:
    rng = random.Random(3)
    jelly_mass(fg, EGGS_BACK + EGGS_FRONT)
    for (x, y, r) in EGGS_BACK:
        egg(fg, x, y, r, rng, empty=(x, y) == HATCHED)
    for (x, y, r) in EGGS_FRONT:
        egg(fg, x, y, r, rng)
    eggs = fg.region("oeuf")
    lit = ellipse(*CLUSTER_LIGHT)
    for (x, y) in eggs - lit:
        c = fg.get(x, y)
        if c in DOWN_ONE:
            fg.put(x, y, DOWN_ONE[c])
    return eggs


def under_water(cv: Canvas, eggs: Mask) -> None:
    """Le bas de la grappe trempe : sous la ligne d'eau, les œufs s'assombrissent ; un reflet en dessous."""
    for (x, y) in eggs:
        if y >= WATERLINE:
            c = cv.get(x, y)
            darker = {"Jade 5": "Jade 3", "Jade 4": "Jade 3", "Jade 3": "Jade 2", "Jade 6": "Jade 4",
                      "Laque 3": "Laque 1"}.get(c or "", c)
            cv.put(x, y, darker)
    for x in range(36, 78):
        if (x, WATERLINE) in eggs and (x + WATERLINE) % 3:
            cv.put(x, WATERLINE, "Matin 2")
    ripple(cv, 57, WATERLINE + 4, 27, WATER_UP, ratio=0.2, gap=4)
    ripple(cv, 57, WATERLINE + 6, 33, WATER_UP, ratio=0.2, gap=3)


def tadpole(cv: Canvas, x: int, y: int) -> None:
    """Le têtard sorti de la grappe, vu de dessus sous la surface, qui file vers la droite."""
    body = [
        "........bbb..",
        "a.....bbdbbc.",
        ".aa.abbbbbbcc",
        "...aabbbbbbcc",
        ".aa..bbbbbcc.",
        "a......ccc...",
    ]
    cv.stamp(sprite(body, {"a": "Vase 2", "b": "Jade 1", "c": "Laque 1", "d": "Jade 3"}, x, y))
    for k, (dx, rx) in enumerate(((-3, 3), (-9, 5))):
        ripple(cv, x + dx, y + 2, rx, WATER_UP, ratio=0.4, gap=0 if k == 0 else 3)


def illustration() -> Canvas:
    bg = Canvas(W, H)
    sky_and_water(bg)
    side_reeds(bg)
    fg = Canvas(W, H)
    stalks(fg)
    eggs = cluster(fg)
    rope(fg)
    fg.outline({"oeuf": JELLY_RIM, "corde": "Bois 2", "papier": "Gris 5"}, default="Vase 1",
               mask=fg.opaque() - fg.region("roseau"))
    out = compose(bg, fg)
    under_water(out, {p for p in eggs if p in out.subject})
    tadpole(out, 82, 77)
    return out


def vignette() -> Canvas:
    bg = Canvas(36, 36)
    bands(bg, 0, 36, [(0, "Matin 3"), (14, "Matin 2"), (27, "Matin 1")], 36, dither=4)
    fg = Canvas(36, 36)
    eggs = [(8, 14, 6), (19, 11, 6.5), (29, 15, 6), (13, 24, 6.5), (25, 25, 6.5), (4, 28, 5), (34, 28, 5),
            (19, 33, 5.5)]
    jelly_mass(fg, eggs)
    for (x, y, r) in eggs:
        big_egg(fg, x, y, r)
    fg.outline({"oeuf": JELLY_RIM}, default=JELLY_RIM)
    return compose(bg, fg)


def big_egg(fg: Canvas, x: float, y: float, r: float) -> None:
    """Un œuf du gros plan : gelée à trois tons, embryon en virgule, éclat."""
    m = ellipse(x + 0.5, y + 0.5, r, r)
    for p, c in round_tones(m, x + 0.5, y + 0.5, r, r, JELLY[0], JELLY[1], JELLY[2], shift=0.4, hi=0.4).items():
        fg.put(p[0], p[1], c, "oeuf")
    for (px_, py_) in border(m):
        if px_ > x + r * 0.2 or py_ > y + r * 0.2:
            fg.put(px_, py_, JELLY[0], "oeuf")
    embryo = [
        ".bb.",
        "bbbb",
        "bbbb",
        ".bb.",
        "..b.",
        "...b",
    ]
    fg.stamp(sprite(embryo, {"b": EMBRYO}, round(x) - 1, round(y) - 2), "oeuf")
    fg.put(round(x) - 1, round(y) - 1, "Laque 3", "oeuf")
    fg.put(round(x - r * 0.5), round(y - r * 0.55), JELLY_HI, "oeuf")
    fg.put(round(x - r * 0.5) + 1, round(y - r * 0.55), JELLY_HI, "oeuf")
