"""Palissade de Roseaux : un rempart de gerbes de roseaux appointées, liées de cordes indigo, au bord de l'eau.

Artéfact technologique (Engager : l'une de vos créatures gagne +0/+2 jusqu'à la fin du tour adverse). Le
mur file en diagonale, du premier plan à gauche vers le fond à droite ; il a tenu : trois griffures de
serres l'ont rayé sans le percer, une plume d'oiseau reste prise entre deux pieux. Derrière, la bannière
du Grand-Étang. La vignette : trois pieux en gros plan, la corde, les griffures et la plume.
"""
from __future__ import annotations

from estampe import bands, bayer, cattail, glints, reed, treeline
from px import Canvas, Mask, capsule, compose, line, rect, sprite

PEUPLE = "batraciens"
W, H = 112, 96
HORIZON = 58

SKY = ("Brume 1", "Brume 2", "Matin 4")          # le zénith plus sombre, l'horizon clair
FAR, NEAR = "Matin 2", "Matin 1"
WATER = ("Matin 2", "Matin 1", "Vase 4")
WATER_UP = {"Brume 1": "Brume 2", "Matin 2": "Brume 1", "Matin 1": "Matin 2", "Vase 4": "Matin 1"}
WATER_DOWN = {"Brume 1": "Matin 2", "Matin 2": "Matin 1", "Matin 1": "Vase 4", "Vase 4": "Vase 3",
              "Brume 2": "Brume 1"}
STAKE = ("Bois 3", "Brun 5", "Brun 6", "Matin 4")          # ombre, ton propre, lumière, éclat de la coupe
STAKE_LINE = "Brun 4"                                         # les brins de la gerbe
STAKE_RIM = "Bois 2"
ROPE = ("Dendrobate 1", "Dendrobate 2", "Dendrobate 3")
MUD = ("Bois 2", "Bois 3")

# Le mur : t va de 0 (premier plan, à gauche) à 1 (fond, à droite).
WALL_X = (2, 98)
WALL_BASE = (88, 64)          # y du pied
WALL_HEIGHT = (66, 22)        # hauteur des pieux
STAKE_W = (10, 4)             # largeur d'un pieu


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def stakes() -> list[tuple[int, int, int, int]]:
    """Les pieux du premier plan au fond : (x, largeur, y du pied, y de la pointe)."""
    out = []
    x = float(WALL_X[0])
    i = 0
    while x < WALL_X[1]:
        t = (x - WALL_X[0]) / (WALL_X[1] - WALL_X[0])
        w = round(lerp(*STAKE_W, t))
        base = round(lerp(*WALL_BASE, t + w / (WALL_X[1] - WALL_X[0]) / 2))
        jitter = (0, 3, 1, 4, 2, 0, 3)[i % 7]
        top = base - round(lerp(*WALL_HEIGHT, t)) + jitter
        out.append((round(x), w, base, top))
        x += w
        i += 1
    return out


def background(cv: Canvas) -> None:
    bands(cv, 0, W, [(0, SKY[0]), (26, SKY[1]), (48, SKY[2])], HORIZON, dither=2)
    for (y, x0, x1) in ((12, 50, 98), (17, 64, 112), (36, 66, 108), (42, 84, 120)):
        cv.fill(capsule((x0, y), (x1, y), 1.3), SKY[1] if y < 26 else SKY[2], "fond")
    cv.fill(treeline(W, HORIZON - 3, 12, (8, 14), seed=21), FAR, "fond")
    cv.fill(treeline(W, HORIZON, 6, (5, 9), seed=22), NEAR, "fond")
    bands(cv, 0, W, [(HORIZON, WATER[0]), (72, WATER[1]), (88, WATER[2])], H, dither=2)
    for x in range(W):
        cv.put(x, HORIZON, "Matin 1", "fond")
    water = {(x, y) for y in range(HORIZON + 2, H) for x in range(W)}
    glints(cv, (0, HORIZON + 2, W, H - HORIZON - 2), 40, WATER_UP, seed=4, length=(3, 10), only=water)


def banner(fg: Canvas) -> None:
    """La bannière du Grand-Étang (nobori) derrière le mur : hampe, toile vermillon, nénuphar blanc."""
    x, top = 74, 14
    for y in range(top, 60):
        fg.put(x, y, "Bois 4", "hampe")
        fg.put(x + 1, y, "Bois 2", "hampe")
    fg.put(x, top - 1, "Or 5", "hampe")
    for xx in range(x + 2, x + 12):
        fg.put(xx, top + 1, "Bois 4", "hampe")
    cloth = rect(x + 2, top + 2, 9, 26)
    for (cx_, cy_) in cloth:
        tone = "Rainette 3" if cx_ < x + 9 else "Rainette 2"
        if cx_ == x + 2:
            tone = "Rainette 4"
        fg.put(cx_, cy_, tone, "toile")
    mon = [
        ".aaa.",
        "aabaa",
        "abcba",
        "aabaa",
        ".aaa.",
    ]
    fg.stamp(sprite(mon, {"a": "Gris 11", "b": "Brume 2", "c": "Jade 4"}, x + 4, top + 6), "toile")


STRAND_DOWN = {STAKE[2]: STAKE[1], STAKE[1]: STAKE_LINE, STAKE[0]: "Bois 2"}


def stake(fg: Canvas, x: int, w: int, base: int, top: int) -> Mask:
    """Un pieu : une gerbe de roseaux secs liée serré, taillée en pointe. Trois tons selon la lumière
    (gauche claire, droite dans l'ombre), des brins plus sombres un pixel sur deux, coupés par endroits,
    et quelques brins qui dépassent de la coupe."""
    body: Mask = set()
    tip = max(2, w // 2 + 1)
    cut: dict[int, int] = {}
    for xx in range(x, x + w):
        frac = (xx - x + 0.5) / w
        cut[xx] = top + round(abs(frac - 0.45) * 2 * tip)        # la pointe, taillée en biseau
        for yy in range(cut[xx], base + 1):
            body.add((xx, yy))
    for (xx, yy) in body:
        frac = (xx - x) / max(1, w - 1)
        tone = STAKE[1]
        if frac < 0.3:
            tone = STAKE[2]
        elif frac > 0.72:
            tone = STAKE[0]
        strand = (xx - x) % 2 == 1 and yy > cut[xx] + 1
        broken = (xx * 7 + (yy // 4) * 13) % 5 == 0
        if w >= 5 and strand and not broken:
            tone = STRAND_DOWN[tone]
        fg.put(xx, yy, tone, "pieu")
    for xx in range(x, x + w):
        if (xx - x + 0.5) / w < 0.45:
            fg.put(xx, cut[xx], STAKE[3], "pieu")                 # la coupe claire, côté lumière
        if w >= 6 and (xx * 5 + top) % 7 == 0:                    # un brin qui dépasse
            fg.put(xx, cut[xx] - 1, STAKE[2], "pieu")
            body.add((xx, cut[xx] - 1))
    return body


def wall(fg: Canvas) -> Mask:
    out: Mask = set()
    for (x, w, base, top) in reversed(stakes()):       # du fond vers l'avant
        out |= stake(fg, x, w, base, top)
        for xx in range(x, x + w):                      # le pied, sombre et mouillé
            fg.put(xx, base, "Bois 2", "pieu")
            fg.put(xx, base - 1, STAKE[0], "pieu")
    return out


def lashing(fg: Canvas, wall_mask: Mask, height_frac: float) -> None:
    """Une corde indigo qui ceinture le mur à une hauteur donnée (fraction de la hauteur des pieux),
    enroulée autour de chaque pieu."""
    rows = stakes()
    for (x, w, base, top) in rows:
        t = (x - WALL_X[0]) / (WALL_X[1] - WALL_X[0])
        h = lerp(*WALL_HEIGHT, t)
        y0 = round(base - h * height_frac)
        thick = 3 if w >= 6 else 2
        for xx in range(x, x + w):
            yy = y0 + round((xx - x) * -0.25)
            for k in range(thick):
                if (xx, yy + k) in wall_mask:
                    tone = ROPE[1]
                    if k == 0 and (xx - x) % 3 == 1:
                        tone = ROPE[2]
                    if (xx - x + k) % 3 == 0:
                        tone = ROPE[0]
                    if k == thick - 1:
                        tone = ROPE[0]
                    fg.put(xx, yy + k, tone, "corde")


def scratches(fg: Canvas) -> None:
    """Trois griffures de serres en diagonale : elles ont rayé les pieux sans les percer."""
    for k in range(3):
        x0, y0 = 16 + k * 5, 30 + k * 2
        path = line((x0, y0), (x0 + 12, y0 + 20))
        for i, (x, y) in enumerate(path):
            if fg.tag(x, y) == "pieu" and 0 < i < len(path) - 1:
                fg.put(x - 1, y, "Bois 1")
                fg.put(x, y, "Bois 2")
                if fg.tag(x + 1, y) == "pieu":
                    fg.put(x + 1, y, "Brun 6")


def feather(fg: Canvas, x: int, y: int) -> None:
    """Une plume d'oiseau, noire et blanche, prise entre deux pieux."""
    rows = [
        "........cc",
        "......ccab",
        "....ccaab.",
        "..ccaabb..",
        ".caabb....",
        "cabb......",
        "dd........",
    ]
    fg.stamp(sprite(rows, {"a": "Gris 11", "b": "Gris 7", "c": "Laque 1", "d": "Bois 3"}, x, y), "plume")


def bank(cv: Canvas) -> None:
    """La berge de vase au pied du mur, et le reflet des pieux dans l'eau : des colonnes plus sombres,
    coupées de lignes d'eau claire, qui s'effacent vers le bas."""
    rows = stakes()
    for (x, w, base, top) in rows:
        for xx in range(x - 1, x + w + 1):
            for k in range(3):
                cv.put(xx, base + 1 + k, MUD[0] if k else MUD[1], "fond")
    for (x, w, base, top) in rows:
        depth = (base - top) // 2
        for xx in range(x, x + w - 1):
            for k in range(4, 4 + depth):
                yy = base + k
                fade = (k - 4) / depth
                if yy >= H or bayer(xx, yy) < fade - 0.3:
                    continue
                c = cv.get(xx, yy)
                if c in WATER_DOWN:
                    cv.put(xx, yy, WATER_DOWN[c], "fond")
    reflection = {(x, y) for y in range(70, H) for x in range(0, 100)}
    glints(cv, (0, 72, 100, H - 72), 26, WATER_UP, seed=8, length=(4, 12), only=reflection)


def front_reeds(cv: Canvas) -> None:
    """Une touffe de roseaux verts et une massette au premier plan, à droite."""
    for (bx, h, lean) in ((97, 34, -0.1), (101, 42, -0.02), (104, 30, 0.08), (108, 37, 0.04), (93, 22, -0.2)):
        pts = reed(cv, (bx, H - 1), h, lean, ("Vase 3", "Roseau 1", "Roseau 2", "Roseau 3"), thick=h > 33)
        if h > 40:
            cattail(cv, (pts[int(h * 0.75)][0], pts[int(h * 0.75)][1] - 4), ("Bois 4", "Bois 3", "Bois 2"))


def far_birds(cv: Canvas) -> None:
    """Trois oiseaux au loin, de petits « v » sombres : la menace qui vient."""
    for (x, y, big) in ((86, 9, True), (96, 14, False), (79, 16, False)):
        rows = ["a...a", ".a.a.", "..a.."] if big else ["a.a", ".a."]
        cv.stamp(sprite(rows, {"a": "Gris 4"}, x, y), "fond")


def illustration() -> Canvas:
    bg = Canvas(W, H)
    background(bg)
    far_birds(bg)
    fg = Canvas(W, H)
    banner(fg)
    body = wall(fg)
    lashing(fg, body, 0.28)
    lashing(fg, body, 0.62)
    scratches(fg)
    feather(fg, 42, 27)
    fg.outline({"pieu": "Bois 1", "corde": "Dendrobate 1", "plume": "Laque 1", "toile": "Rainette 1",
                "hampe": "Bois 1"}, default="Bois 1")
    bank(bg)
    out = compose(bg, fg)
    front_reeds(out)
    return out


def vignette() -> Canvas:
    bg = Canvas(36, 36)
    bands(bg, 0, 36, [(0, "Brume 2"), (16, "Brume 1"), (30, "Matin 2")], 36, dither=2)
    fg = Canvas(36, 36)
    for (x, w, top) in ((23, 12, 11), (12, 11, 4), (1, 11, 9)):
        stake(fg, x, w, 36, top)
    for xx in range(1, 35):
        y0 = 24 + round(xx * -0.12)
        for k in range(4):
            if fg.get(xx, y0 + k) is not None:
                tone = ROPE[0] if k == 3 or (xx + k) % 3 == 0 else ROPE[1]
                if k == 0 and xx % 3 == 1:
                    tone = ROPE[2]
                fg.put(xx, y0 + k, tone, "corde")
    for k in range(3):
        for i, (x, y) in enumerate(line((15 + k * 4, 9 + k * 2), (22 + k * 4, 21 + k * 2))):
            if fg.tag(x, y) == "pieu" and i > 0:
                fg.put(x - 1, y, "Bois 1")
                fg.put(x, y, "Bois 2")
                if fg.tag(x + 1, y) == "pieu":
                    fg.put(x + 1, y, "Brun 6")
    feather_rows = [
        ".........cc",
        ".......ccab",
        ".....ccaab.",
        "...ccaabb..",
        "..caabb....",
        ".cabb......",
        "dd.........",
    ]
    fg.stamp(sprite(feather_rows, {"a": "Gris 11", "b": "Gris 7", "c": "Laque 1", "d": "Bois 3"}, 3, 15),
             "plume")
    fg.outline({"pieu": "Bois 1", "corde": "Dendrobate 1", "plume": "Laque 1"}, default="Bois 1")
    return compose(bg, fg)
