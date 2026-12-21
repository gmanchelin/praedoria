"""Éclosion : sous l'eau, une ponte s'ouvre et deux têtards s'en échappent vers la lumière.

Sort normal (invoquez deux jetons Têtard, puis piochez une carte ; T34 peut changer son effet, l'image
reste celle d'une éclosion). Vue sous la surface de l'étang : la lumière tombe en rayons obliques depuis
la surface, en haut à gauche ; en bas, une grappe d'œufs accrochée aux herbes d'eau, dont trois se sont
ouverts ; deux têtards nagent vers la surface, des bulles montent. La vignette : un œuf qui se déchire,
un têtard qui en sort la tête la première.
"""
from __future__ import annotations

import math
import random

from estampe import bands, bayer, round_tones
from px import Canvas, Mask, border, compose, ellipse, ellipse_rot, polygon

PEUPLE = "batraciens"
W, H = 112, 96

DEEP = ("Brume 1", "Matin 2", "Matin 1", "Vase 4", "Vase 3")
UP = {"Matin 2": "Brume 1", "Matin 1": "Matin 2", "Vase 4": "Matin 1", "Vase 3": "Vase 4", "Brume 1": "Brume 2"}
SURFACE = ("Brume 2", "Gris 11")
FLOOR = ("Vase 1", "Vase 2")
WEED = ("Vase 2", "Roseau 1", "Roseau 2")
JELLY = ("Jade 3", "Jade 4", "Jade 5")
JELLY_HI, JELLY_RIM = "Jade 6", "Jade 1"
EMBRYO = "Laque 1"
TADPOLE = ("Laque 1", "Jade 1", "Jade 2", "Jade 4")      # contour, corps, dos éclairé, ventre
TAIL_FIN = "Brume 1"
EYE = "Or 5"
BUBBLE = ("Brume 2", "Gris 11")

# (x, y, rayon), de l'arrière vers l'avant ; les œufs ouverts à part
EGGS = [(30, 66, 4.5), (38, 62, 4.5), (46, 64, 4), (25, 74, 4.5), (34, 71, 5), (43, 72, 4.5), (51, 70, 4),
        (29, 81, 4.5), (38, 80, 4.5), (47, 79, 4)]
OPEN_EGGS = [(56, 75, 4.5), (52, 61, 4)]
TADPOLES = [((60, 53), -0.8, 1.2), ((82, 30), -0.95, 1.25)]       # (centre, cap, échelle)


def water(cv: Canvas) -> None:
    bands(cv, 0, W, [(0, DEEP[0]), (14, DEEP[1]), (36, DEEP[2]), (60, DEEP[3]), (82, DEEP[4])], H, dither=2)
    # la surface vue d'en dessous : une bande claire au bord bas ondulé
    for x in range(W):
        depth = 3 + round(math.sin(x / 5.0) * 1.2 + math.sin(x / 2.3) * 0.6)
        for y in range(depth):
            cv.put(x, y, SURFACE[0], "fond")
        if x % 9 in (2, 3, 4):
            cv.put(x, 1, SURFACE[1], "fond")


def rays(cv: Canvas) -> None:
    """Les rayons de lumière obliques, depuis la surface en haut à gauche : un ton plus clair, tramé sur les
    bords et vers le fond."""
    for (x0, w) in ((6, 9), (24, 6), (40, 11), (62, 5)):
        for y in range(4, H):
            shift = y * 0.42
            for x in range(round(x0 + shift), round(x0 + shift + w)):
                if not (0 <= x < W):
                    continue
                edge = min(x - (x0 + shift), x0 + shift + w - 1 - x)
                fade = 1.0 - y / (H * 0.95)
                strength = min(1.0, edge / 2.0 + 0.25) * fade * 1.4
                if strength > 0 and bayer(x, y) < strength:
                    c = cv.get(x, y)
                    if c in UP:
                        cv.put(x, y, UP[c], "fond")


def floor(cv: Canvas) -> None:
    """Le fond de l'étang : deux bosses de vase sombre, des herbes d'eau qui ondulent."""
    mounds = ellipse(20, 104, 46, 18) | ellipse(86, 108, 40, 18)
    for (x, y) in mounds:
        if cv.inside(x, y):
            cv.put(x, y, FLOOR[1] if (x, y - 1) not in mounds else "Vase 3", "fond")
    for (x, y) in ellipse(20, 108, 40, 16) | ellipse(88, 112, 34, 16):
        if cv.inside(x, y):
            cv.put(x, y, FLOOR[0], "fond")
    for (bx, h) in ((8, 46), (14, 36), (60, 30), (96, 40), (102, 52), (107, 34)):
        for k in range(h):
            x = round(bx + math.sin(k / 6.0 + bx) * 1.8)
            y = H - 1 - k
            cv.put(x, y, WEED[1] if k < h * 0.6 else WEED[2], "fond")
            if k % 7 == 3 and k > 6:
                side = 1 if (k // 7) % 2 else -1
                for j in range(1, 4):
                    cv.put(x + side * j, y - j // 2, WEED[1], "fond")


def stems(fg: Canvas) -> None:
    """Les herbes d'eau où la ponte est accrochée."""
    for (bx, top) in ((34, 50), (42, 54), (28, 58)):
        for y in range(top, H):
            x = round(bx + math.sin(y / 5.0) * 1.0)
            fg.put(x, y, WEED[2], "herbe")
            fg.put(x + 1, y, WEED[0], "herbe")


def egg(fg: Canvas, x: float, y: float, r: float, rng: random.Random) -> None:
    m = ellipse(x + 0.5, y + 0.5, r, r)
    for p, c in round_tones(m, x + 0.5, y + 0.5, r, r, JELLY[0], JELLY[1], JELLY[2], shift=0.4, hi=0.38).items():
        fg.put(p[0], p[1], c, "oeuf")
    for (px_, py_) in border(m):
        if px_ > x + r * 0.3 or py_ > y + r * 0.3:
            fg.put(px_, py_, JELLY[0], "oeuf")
    fg.put(round(x - r * 0.45), round(y - r * 0.5), JELLY_HI, "oeuf")
    ex, ey = round(x), round(y)
    for (dx, dy) in ((0, 0), (1, 0), (0, 1), (1, 1)):
        fg.put(ex + dx, ey + dy, EMBRYO, "oeuf")
    if rng.random() < 0.7:
        fg.put(ex + rng.choice((-1, 2)), ey + 1 + rng.choice((0, 1)), EMBRYO, "oeuf")


def open_egg(fg: Canvas, x: float, y: float, r: float, toward: float) -> None:
    """Un œuf ouvert : la gelée vide (sans embryon), déchirée du côté où le têtard est parti, les deux
    lambeaux de la déchirure retroussés."""
    cx, cy = x + 0.5, y + 0.5
    m = ellipse(cx, cy, r, r)
    gap = polygon([(cx, cy), (cx + math.cos(toward - 0.55) * r * 1.6, cy + math.sin(toward - 0.55) * r * 1.6),
                   (cx + math.cos(toward + 0.55) * r * 1.6, cy + math.sin(toward + 0.55) * r * 1.6)])
    shell = m - gap
    tones = round_tones(m, cx, cy, r, r, JELLY[0], JELLY[1], JELLY[2], shift=0.4, hi=0.38)
    inner = ellipse(cx + 0.5, cy + 0.5, r - 2, r - 2)
    for p in shell:
        tone = tones[p]
        if p in inner:
            tone = {JELLY[2]: JELLY[1], JELLY[1]: JELLY[0], JELLY[0]: "Jade 2"}[tone]   # le creux vide
        fg.put(p[0], p[1], tone, "oeuf")
    for s_ in (-1, 1):
        a = toward + s_ * 0.55
        for d in (r - 0.5, r + 0.6):
            fg.put(round(cx + math.cos(a) * d - 0.5), round(cy + math.sin(a) * d - 0.5), "Jade 6", "oeuf")


def tadpole(fg: Canvas, center: tuple[float, float], heading: float, k: float) -> None:
    """Un têtard vu de côté : grosse tête ronde, dos éclairé, ventre clair, œil doré, queue à nageoire
    pâle qui ondule derrière lui."""
    cx, cy = center
    hx, hy = math.cos(heading), math.sin(heading)
    n = int(15 * k)

    def along(i: int) -> tuple[float, float]:
        t = i / n
        wig = math.sin(t * 5.5 + 0.8) * 2.2 * t * k
        return cx - hx * (3.5 * k + i) - hy * wig, cy - hy * (3.5 * k + i) + hx * wig

    fin: Mask = set()
    for i in range(n):
        x, y = along(i)
        r = max(0.6, 2.3 * (1 - i / n) * k)
        fin |= ellipse(x, y, r, r)
    for (x, y) in fin:
        fg.put(x, y, TAIL_FIN, "tetard")
    for i in range(n - 2):
        x, y = along(i)
        fg.put(round(x - 0.5), round(y - 0.5), TADPOLE[2], "tetard")
    body = ellipse_rot(cx, cy, 5.2 * k, 4.2 * k, math.degrees(heading))
    for (x, y) in body:
        tone = TADPOLE[1]
        if (x, y - 1) not in body or (x - 1, y) not in body:
            tone = TADPOLE[2]
        fg.put(x, y, tone, "tetard")
    px_, py_ = -hy, hx                      # le côté du ventre, perpendiculaire au cap
    if py_ < 0:
        px_, py_ = hy, -hx
    belly = ellipse_rot(cx + px_ * 2.2 * k, cy + py_ * 2.2 * k, 3.6 * k, 1.8 * k, math.degrees(heading)) & body
    for (x, y) in belly:
        fg.put(x, y, TADPOLE[3], "tetard")
    ex, ey = round(cx + hx * 2.6 * k - 0.5), round(cy + hy * 2.6 * k - 1.0 * k)
    fg.put(ex, ey, EYE, "tetard")
    fg.put(ex + 1, ey, TADPOLE[0], "tetard")
    if k > 1.2:
        fg.put(ex, ey + 1, TADPOLE[0], "tetard")
        fg.put(ex + 1, ey + 1, TADPOLE[0], "tetard")


def bubbles(cv: Canvas) -> None:
    for (x, y, big) in ((58, 46, False), (61, 38, True), (57, 30, False), (62, 20, True), (49, 52, False),
                        (91, 20, False), (93, 13, True), (24, 50, False), (27, 42, True)):
        if big:
            ring = border(ellipse(x + 0.5, y + 0.5, 2, 2))
            for (px_, py_) in ring:
                cv.put(px_, py_, BUBBLE[0])
            cv.put(x - 1, y - 1, BUBBLE[1])
        else:
            cv.put(x, y, BUBBLE[1])
            cv.put(x + 1, y + 1, BUBBLE[0])


def illustration() -> Canvas:
    bg = Canvas(W, H)
    water(bg)
    rays(bg)
    floor(bg)
    fg = Canvas(W, H)
    stems(fg)
    rng = random.Random(2)
    mass: Mask = set()
    for (x, y, r) in EGGS + OPEN_EGGS:
        mass |= ellipse(x + 0.5, y + 0.5, r + 0.8, r + 0.8)
    fg.fill(mass, "Jade 2", "oeuf")
    for (x, y, r) in EGGS:
        egg(fg, x, y, r, rng)
    open_egg(fg, *OPEN_EGGS[0], toward=-0.6)
    open_egg(fg, *OPEN_EGGS[1], toward=-1.0)
    for (center, heading, k) in TADPOLES:
        tadpole(fg, center, heading, k)
    fg.outline({"oeuf": JELLY_RIM, "tetard": TADPOLE[0], "herbe": "Vase 1"}, default="Vase 1",
               mask=fg.opaque() - fg.region("herbe"))
    out = compose(bg, fg)
    bubbles(out)
    return out


def vignette() -> Canvas:
    bg = Canvas(36, 36)
    bands(bg, 0, 36, [(0, DEEP[1]), (18, DEEP[2]), (32, DEEP[3])], 36, dither=2)
    for (x0, w) in ((2, 5), (14, 4)):
        for y in range(0, 36):
            for x in range(round(x0 + y * 0.4), round(x0 + y * 0.4 + w)):
                c = bg.get(x, y)
                if c in UP and bayer(x, y) < 0.8 - y / 50:
                    bg.put(x, y, UP[c])
    fg = Canvas(36, 36)
    mass = ellipse(5, 31, 8, 7) | ellipse(16, 36, 8, 4) | ellipse(31, 35, 6, 4)
    fg.fill(mass, "Jade 2", "oeuf")
    rng = random.Random(5)
    for (x, y, r) in ((15, 34, 4), (31, 35, 4)):
        egg(fg, x, y, r, rng)
    # l'œuf qu'il vient de quitter, déchiré vers le haut à droite, et le têtard qui file
    open_egg(fg, 5, 29, 6, toward=-0.7)
    tadpole(fg, (21, 16), -0.6, 1.5)
    fg.outline({"oeuf": JELLY_RIM, "tetard": TADPOLE[0]}, default=JELLY_RIM)
    out = compose(bg, fg)
    for (x, y) in ((28, 8), (25, 4)):
        out.put(x, y, BUBBLE[1])
        out.put(x + 1, y + 1, BUBBLE[0])
    return out
