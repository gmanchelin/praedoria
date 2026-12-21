"""Repli dans le Grand-Étang : la serre d'un rapace frappe, la grenouille a déjà plongé.

Sort rapide (changez de ligne l'une de vos créatures ; elle gagne +0/+2 jusqu'à la fin du tour). Vue
plongeante sur l'étang : au centre, une gerbe d'eau en couronne d'où ne dépassent plus que les deux
pattes arrière d'une grenouille, palmes ouvertes, un trait de tatouage sur le mollet ; en haut à gauche,
la serre jaune d'un oiseau, griffes ouvertes, qui arrive trop tard. Des ronds dans l'eau, des nénuphars.
La vignette : la gerbe et les palmes en gros plan.
"""
from __future__ import annotations

import math
import random

from estampe import bands, glints, ripple, treeline
from px import Canvas, Mask, capsule, compose, ellipse, polygon, sprite

PEUPLE = "batraciens"
W, H = 112, 96
HORIZON = 26

SKY = ("Matin 4", "Matin 3")
WATER = ("Brume 1", "Matin 2", "Matin 1", "Vase 4")
WATER_UP = {"Brume 1": "Brume 2", "Matin 2": "Brume 1", "Matin 1": "Matin 2", "Vase 4": "Matin 1"}
WATER_DOWN = {"Brume 1": "Matin 2", "Matin 2": "Matin 1", "Matin 1": "Vase 4", "Vase 4": "Vase 3",
              "Brume 2": "Brume 1"}
SPRAY = ("Matin 2", "Brume 2", "Gris 11")        # ombre, ton propre, lumière de l'eau qui jaillit
SKIN = ("Jade 2", "Jade 3", "Jade 4", "Jade 5")
WEB = "Jade 3"
TOE = "Jade 6"
TATTOO = "Tatouage 2"
TALON = ("Or 1", "Or 3", "Or 5")
CLAW = ("Laque 1", "Laque 3")
PLUME = ("Acier 3", "Acier 5", "Acier 6")

SPLASH = (60, 66, 17, 5.5)        # cx, cy (la surface), rayons de la couronne


def background(cv: Canvas) -> None:
    bands(cv, 0, W, [(0, SKY[0]), (14, SKY[1])], HORIZON, dither=2)
    cv.fill(treeline(W, HORIZON - 2, 9, (7, 12), seed=31), "Matin 2", "fond")
    cv.fill(treeline(W, HORIZON, 5, (4, 8), seed=32), "Matin 1", "fond")
    bands(cv, 0, W, [(HORIZON, WATER[0]), (42, WATER[1]), (62, WATER[2]), (84, WATER[3])], H, dither=2)
    for x in range(W):
        cv.put(x, HORIZON, "Matin 1", "fond")
    water = {(x, y) for y in range(HORIZON + 1, H) for x in range(W)}
    glints(cv, (0, HORIZON + 2, W, H - HORIZON - 2), 44, WATER_UP, seed=6, length=(3, 11), only=water)


def lily(cv: Canvas, cx: float, cy: float, rx: float, notch: float, flower: bool = False) -> None:
    """Un nénuphar vu de biais (comme dans le décor) : feuille entaillée, bord sombre en bas."""
    ry = rx * 0.55
    m = ellipse(cx, cy, rx, ry)
    a = notch
    m -= polygon([(cx, cy), (cx + math.cos(a - 0.35) * rx * 1.5, cy + math.sin(a - 0.35) * ry * 1.5),
                  (cx + math.cos(a + 0.35) * rx * 1.5, cy + math.sin(a + 0.35) * ry * 1.5)])
    for (x, y) in m:
        cv.put(x + 1, y + 1, WATER_DOWN.get(cv.get(x + 1, y + 1) or "", "Vase 4"), "fond")
    for (x, y) in m:
        tone = "Vase 5"
        if (x, y + 1) not in m:
            tone = "Vase 3"
        elif (x, y - 1) not in m and x < cx:
            tone = "Roseau 3"
        cv.put(x, y, tone, "fond")
    if flower:
        cv.stamp(sprite([
            "..a..",
            ".aba.",
            "abcba",
            ".ddd.",
        ], {"a": "Gris 11", "b": "Brume 2", "c": "Or 5", "d": "Brume 1"}, round(cx - 3), round(cy - 4)), "fond")


def rings(cv: Canvas) -> None:
    cx, cy, rx, ry = SPLASH
    for (r, gap) in ((rx + 5, 0), (rx + 12, 4), (rx + 21, 3), (rx + 31, 3)):
        ripple(cv, cx, cy + 1, r, WATER_UP, ratio=0.34, gap=gap)
    # l'ombre de la gerbe sur l'eau, en bas à droite
    for (x, y) in ellipse(cx + 4, cy + 3, rx + 2, ry + 1):
        if (x, y) not in ellipse(cx, cy, rx, ry):
            c = cv.get(x, y)
            if c in WATER_DOWN and (x + y) % 2 == 0:
                cv.put(x, y, WATER_DOWN[c], "fond")


def spikes(rng: random.Random) -> list[tuple[float, float, float, float, bool]]:
    """Les jets de la couronne : (x du pied, y du pied, hauteur, penchant, devant ?)."""
    cx, cy, rx, ry = SPLASH
    out = []
    n = 15
    for i in range(n):
        t = math.tau * (i + 0.3) / n
        x = cx + math.cos(t) * rx
        y = cy + math.sin(t) * ry
        front = math.sin(t) > 0
        h = rng.uniform(11, 20) if not front else rng.uniform(7, 12)
        if abs(math.cos(t)) > 0.8:
            h *= 0.75
        lean = math.cos(t) * 0.45
        out.append((x, y, h, lean, front))
    return out


def jet(cv: Canvas, x: float, y: float, h: float, lean: float, rng: random.Random) -> Mask:
    """Un jet d'eau : une pointe qui s'effile vers le haut, une goutte détachée au-dessus."""
    top = (x + lean * h, y - h)
    m = capsule((x, y), top, 2.6, 0.6)
    for (px_, py_) in m:
        tone = SPRAY[1]
        if (px_ - 1, py_) not in m:
            tone = SPRAY[2]
        elif (px_ + 1, py_) not in m:
            tone = SPRAY[0]
        cv.put(px_, py_, tone, "eau")
    dx, dy = round(top[0] + lean * 4), round(top[1] - rng.uniform(3, 6))
    cv.put(dx, dy, SPRAY[2], "eau")
    cv.put(dx, dy + 1, SPRAY[1], "eau")
    return m


def crown(cv: Canvas, front: bool) -> None:
    rng = random.Random(12)
    for (x, y, h, lean, is_front) in spikes(rng):
        if is_front == front:
            jet(cv, x, y, h, lean, rng)
    cx, cy, rx, ry = SPLASH
    if front:
        # le bourrelet d'écume au ras de l'eau, devant
        rim = ellipse(cx, cy, rx + 1, ry + 1) - ellipse(cx, cy - 1, rx - 2, ry - 1)
        for (x, y) in rim:
            if y >= cy - 1:
                cv.put(x, y, SPRAY[2] if (x + y) % 3 else SPRAY[1], "eau")
    else:
        hole = ellipse(cx, cy, rx - 1, ry - 0.5)
        for (x, y) in hole:
            cv.put(x, y, "Vase 4" if y > cy - 2 else "Matin 1", "eau")


def foot(cv: Canvas, ankle: tuple[float, float], angle: float, k: float = 1.0) -> None:
    """Une palme de grenouille : quatre doigts en éventail, reliés par la palme, bouts ronds clairs."""
    ax, ay = ankle
    toes = []
    for i, spread in enumerate((-0.55, -0.18, 0.18, 0.55)):
        a = angle + spread
        length = (9 if i in (1, 2) else 7.5) * k
        toes.append((ax + math.cos(a) * length, ay + math.sin(a) * length))
    web = polygon([(ax, ay)] + [(ax + (tx - ax) * 0.78, ay + (ty - ay) * 0.78) for (tx, ty) in toes])
    for (x, y) in web:
        cv.put(x, y, WEB, "peau")
    for (tx, ty) in toes:
        toe = capsule((ax, ay), (tx, ty), 0.9 * k, 0.9 * k)
        for (x, y) in toe:
            cv.put(x, y, SKIN[3] if (x - 1, y) not in toe else SKIN[2], "peau")
        for (x, y) in ellipse(tx, ty, 1.4 * k, 1.4 * k):
            cv.put(x, y, TOE, "peau")


LEGS = [((55, 64), (49, 51), (44, 39), -2.25), ((65, 64), (72, 52), (78, 40), -0.9)]
VIG_LEGS = [((15, 37), (12, 28), (11, 20), -1.95), ((21, 37), (24, 28), (25, 20), -1.2)]


def leg(cv: Canvas, base: tuple[float, float], knee: tuple[float, float], ankle: tuple[float, float],
        angle: float, k: float = 1.0) -> None:
    """Une patte arrière qui sort de l'eau : la cuisse épaisse, le jarret, puis la palme ouverte. Un trait
    de tatouage turquoise suit la cuisse."""
    thigh = capsule(base, knee, 3.8 * k, 3.0 * k)
    shin = capsule(knee, ankle, 2.6 * k, 1.7 * k)
    whole = thigh | shin
    for (x, y) in whole:
        tone = SKIN[2]
        if (x - 1, y) not in whole or (x, y - 1) not in whole:
            tone = SKIN[3]
        elif (x + 1, y) not in whole or (x + 2, y) not in whole:
            tone = SKIN[1]
        cv.put(x, y, tone, "peau")
    # la séparation entre la cuisse et le jarret, côté ombre
    for (x, y) in shin - thigh:
        if any((x + dx, y + dy) in thigh - shin for dx, dy in ((0, 1), (1, 0), (-1, 0))):
            cv.put(x, y, SKIN[0], "peau")
    steps = 8
    for t in range(1, steps):
        x = round(base[0] + (knee[0] - base[0]) * t / steps - 1)
        y = round(base[1] + (knee[1] - base[1]) * t / steps)
        if (x, y) in thigh:
            cv.put(x, y, TATTOO, "peau")
    foot(cv, ankle, angle, k)


def legs(cv: Canvas) -> None:
    """Les deux pattes arrière qui disparaissent dans la gerbe, palmes vers le ciel."""
    for (base, knee, ankle, angle) in LEGS:
        leg(cv, base, knee, ankle, angle, k=1.25)


def talon(cv: Canvas) -> None:
    """La serre du rapace, en haut à gauche : la culotte de plumes grises, le tarse jaune écaillé, trois
    doigts ouverts vers la gerbe, griffes noires crochues."""
    leg = capsule((-2, -4), (20, 16), 4.2, 3.4)
    for (x, y) in leg:
        tone = TALON[1]
        if (x - 1, y) not in leg or (x, y - 1) not in leg:
            tone = TALON[2]
        elif (x + 1, y) not in leg or (x, y + 1) not in leg:
            tone = TALON[0]
        elif (x + 2 * y) % 5 == 0:
            tone = TALON[0]                           # les écailles
        cv.put(x, y, tone, "serre")
    plume = ellipse(2, -2, 11, 9)
    for (x, y) in plume:
        tone = PLUME[1]
        if (x + y) % 4 == 0 and y > 0:
            tone = PLUME[0]
        if (x - 1, y) not in plume:
            tone = PLUME[2]
        cv.put(x, y, tone, "plume")
    for (end, claw_dir) in (((33, 26), (1, 1)), ((27, 31), (0, 1)), ((35, 18), (1, 0))):
        toe = capsule((20, 16), end, 2.4, 1.7)
        for (x, y) in toe:
            tone = TALON[1]
            if (x - 1, y) not in toe or (x, y - 1) not in toe:
                tone = TALON[2]
            elif (x + 1, y) not in toe or (x, y + 1) not in toe:
                tone = TALON[0]
            cv.put(x, y, tone, "serre")
        ex, ey = end
        dx, dy = claw_dir
        claw = capsule((ex, ey), (ex + dx * 3 + dy * 1, ey + dy * 3 + dx * 1), 1.3, 0.5)
        claw |= capsule((ex + dx * 3 + dy, ey + dy * 3 + dx), (ex + dx * 3 - dx * 1 + dy * 0, ey + dy * 5 + dx * 2), 0.6)
        for (x, y) in claw:
            cv.put(x, y, CLAW[0] if (x - 1, y) in claw else CLAW[1], "griffe")
    # le doigt arrière
    back = capsule((18, 18), (12, 24), 1.8, 1.4)
    for (x, y) in back:
        cv.put(x, y, TALON[0] if (x + 1, y) not in back else TALON[1], "serre")
    for (x, y) in capsule((12, 24), (10, 28), 1.0, 0.5):
        cv.put(x, y, CLAW[0], "griffe")


def illustration() -> Canvas:
    bg = Canvas(W, H)
    background(bg)
    lily(bg, 18, 74, 10, 0.4, flower=True)
    lily(bg, 96, 50, 8, 2.6)
    lily(bg, 88, 86, 11, 3.6)
    rings(bg)
    back = Canvas(W, H)
    crown(back, front=False)
    fg = Canvas(W, H)
    legs(fg)
    fg.outline({"peau": "Jade 1"}, default="Jade 1")
    front = Canvas(W, H)
    crown(front, front=True)
    claws = Canvas(W, H)
    talon(claws)
    claws.outline({"serre": "Or 1", "plume": "Acier 2", "griffe": "Contour 1"}, default="Contour 1")
    out = compose(bg, back)
    out.paste(fg)
    out.paste(front)
    out.paste(claws)
    out.subject = back.opaque() | fg.opaque() | front.opaque() | claws.opaque()
    return out


def vignette() -> Canvas:
    bg = Canvas(36, 36)
    bands(bg, 0, 36, [(0, WATER[0]), (14, WATER[1]), (30, WATER[2])], 36, dither=2)
    for (r, gap) in ((15, 0), (21, 3)):
        ripple(bg, 18, 31, r, WATER_UP, ratio=0.3, gap=gap)
    fg = Canvas(36, 36)
    for (base, knee, ankle, angle) in VIG_LEGS:
        leg(fg, base, knee, ankle, angle, k=1.2)
    fg.outline({"peau": "Jade 1"}, default="Jade 1")
    out = compose(bg, fg)
    rng = random.Random(4)
    for (x, h, lean) in ((5, 9, -0.5), (9, 6, -0.3), (27, 7, 0.3), (31, 10, 0.5), (14, 4, -0.1), (22, 4, 0.1)):
        jet(out, x, 35, h, lean, rng)
    return out
