"""Nid de Guet : un nid de branches tressées, cerclé d'acier, au sommet d'une aiguille de roche ; une
longue-vue d'acier poli montée sur pivot vise les pics lointains, une flamme rouge claque au mât. Un
artéfact technologique : le nid de veille des Oiseaux. Son effet : une créature gagne +1 de portée.
"""
from __future__ import annotations

from px import Canvas, Mask, capsule, compose, ellipse, line
import estampe as e

PEUPLE = "oiseaux"
W, H = 112, 96

View = e.View
STEEL = ("Acier 3", "Acier 5", "Acier 6")
STEEL_DARK = ("Acier 2", "Acier 3", "Acier 5")
GLINT = "Gris 11"
WOOD = ("Bois 2", "Bois 3", "Bois 4", "Bois 5")
RED = ("Rouge 1", "Rouge 2", "Rouge 3")
BRASS = ("Or 1", "Or 3", "Or 5")
LENS = ("Eau 2", "Eau 4")
ROCK = ("Acier 5", "Acier 2")          # face éclairée, face à l'ombre de l'aiguille

NEST = [(46, 46), (100, 46), (98, 52), (92, 58), (82, 62), (64, 62), (54, 58), (48, 52)]
MAST = ((84, 46), (84, 6))
SCOPE = ((70, 36), (26, 24))           # l'oculaire, puis l'objectif
PIVOT = (64, 40)


def background() -> Canvas:
    """Un ciel d'altitude en aplats, sombre en haut, clair à l'horizon, des nuages en bandes ; les pics
    lointains enneigés, aux faces d'ombre franches."""
    cv = Canvas(W, H, "Acier 3")
    e.sky(cv, ["Acier 3", "Acier 4", "Gris 5", "Gris 7"], [14, 34, 58], dither=0)
    e.cloud_band(cv, 2, 46, 14, 4, "Acier 4", rim="Acier 5", bumps=3)
    e.cloud_band(cv, 78, 122, 34, 4, "Gris 5", rim="Gris 6", bumps=3)
    far = e.Range([(8, 66, 1.6, 1.2), (30, 56, 1.9, 1.5), (104, 62, 1.6, 1.4)], "Gris 6", "Acier 4", "Gris 10",
                  "Gris 5", 4, crevices=[(22, 66, 4)])
    e.paint_range(cv, far, H)
    mid = e.Range([(-4, 76, 1.4, 1.0), (24, 86, 1.0, 1.4), (110, 80, 1.6, 1.2)], "Acier 4", "Acier 2",
                  ledge="Acier 3", ledges=[(30, 90, 5)])
    e.paint_range(cv, mid, H)
    return cv


def needle(fg: Canvas, v: View) -> Mask:
    """L'aiguille de roche : une face éclairée à gauche, une face d'ombre presque noire à droite, quelques
    failles et corniches."""
    rock = v.poly([(40, 100), (46, 84), (52, 70), (56, 62), (60, 59), (88, 59), (91, 66), (95, 78), (100, 90),
                   (106, 100)])
    for (x, y) in rock:
        sx = v.p(70 + (y - v.p(0, 57)[1]) / v.k * 0.25 + (2 if (int(y / v.k) // 6) % 2 else 0), 0)[0]
        fg.put(x, y, ROCK[0] if x < sx else ROCK[1], "roche")
    for (a, b) in (((58, 66), (62, 76)), ((52, 80), (56, 88)), ((64, 84), (66, 92))):
        for (x, y) in line(tuple(map(int, v.p(*a))), tuple(map(int, v.p(*b)))):
            if (x, y) in rock and fg.get(x, y) == ROCK[0]:
                fg.put(x, y, "Acier 3", "roche")
    # des taches de lichen et d'usure : un ton plus sombre dans la lumière, plus clair dans l'ombre
    for (cx, cy, n) in ((60, 70, 3), (54, 86, 4), (66, 78, 2), (86, 76, 3), (90, 90, 2), (62, 94, 3)):
        for k in range(n):
            q = tuple(map(int, v.p(cx + k, cy + (k % 2))))
            if q in rock:
                fg.put(*q, "Acier 4" if fg.get(*q) == ROCK[0] else "Acier 3", "roche")
    for (a, b) in (((80, 70), (86, 73)), ((84, 84), (92, 88))):
        for (x, y) in line(tuple(map(int, v.p(*a))), tuple(map(int, v.p(*b)))):
            if (x, y) in rock and fg.get(x, y) == ROCK[1]:
                fg.put(x, y, "Acier 3", "roche")
    return rock


def nest(fg: Canvas, v: View) -> None:
    """Le nid : des branches tressées en biais, le bord du haut éclairé, deux cercles d'acier rivetés."""
    bowl = v.poly(NEST)
    fg.fill(bowl, WOOD[0], "bois")
    # des branches entrecroisées : de courts traits penchés d'un côté puis de l'autre, plus clairs en haut
    x0, y0, x1, y1 = 44, 44, 102, 64
    k = 0
    for yy in range(y0, y1, 2):
        for xx in range(x0 - 6 + (yy * 5) % 7, x1, 7):
            k += 1
            dy = 1 if k % 2 else -1
            a, b = v.p(xx, yy), v.p(xx + 6, yy + dy * 2)
            lit = WOOD[2] if yy < 54 else WOOD[1]
            for (x, y) in line((int(a[0]), int(a[1])), (int(b[0]), int(b[1]))):
                if (x, y) in bowl:
                    fg.put(x, y, lit, "bois")
    top = {(x, y) for (x, y) in bowl if (x, y - 1) not in bowl}
    fg.fill(top, WOOD[3], "bois")
    fg.fill({(x, y + 1) for (x, y) in top if (x, y + 1) in bowl and x % 3 != 0}, WOOD[2], "bois")
    # des brindilles qui dépassent du bord
    for (a, b) in (((48, 46), (43, 42)), ((98, 46), (103, 43)), ((56, 46), (53, 41)), ((92, 46), (95, 41))):
        for (x, y) in line(tuple(map(int, v.p(*a))), tuple(map(int, v.p(*b)))):
            if fg.get(x, y) is None:
                fg.put(x, y, WOOD[1], "bois")
    # deux cercles d'acier
    for yy in (50, 56):
        hoop = {(x, y) for (x, y) in bowl if abs(y - v.p(0, yy)[1]) < 0.6 * max(1.0, v.k)}
        fg.fill(hoop, STEEL[1], "acier")
        fg.fill({(x, y + 1) for (x, y) in hoop if (x, y + 1) in bowl}, STEEL_DARK[0], "acier")
        for (x, y) in hoop:
            if round((x - v.ox) / v.k) % 8 == 3:
                fg.put(x, y, GLINT, "acier")


def mast(fg: Canvas, v: View) -> None:
    """Le mât d'acier, son fleuron d'or, et la flamme rouge à deux pointes qui claque vers la droite."""
    (x0, y0), (x1, y1) = MAST
    pole = capsule(v.p(x0, y0), v.p(x1, y1), max(0.8, v.r(1.2)))
    e.flat(fg, pole, STEEL_DARK[0], STEEL[1], STEEL[2], k_light=1, k_dark=1, tag="acier")
    fx, fy = v.p(x1, y1 - 2)
    fg.fill(ellipse(fx, fy, max(1.0, v.r(1.8)), max(1.0, v.r(1.8))), BRASS[1], "or")
    fg.put(int(fx) - 1, int(fy) - 1, BRASS[2], "or")
    flag = v.poly([(81, 11), (96, 13), (110, 12), (102, 17), (110, 23), (96, 21), (81, 20)])
    e.flat(fg, flag, RED[0], RED[1], RED[2], k_light=1, k_dark=2, tag="tissu")
    # un pli : une ligne d'ombre au milieu de la flamme
    for (x, y) in line(tuple(map(int, v.p(86, 16))), tuple(map(int, v.p(98, 17)))):
        if (x, y) in flag:
            fg.put(x, y, RED[0], "tissu")


def scope(fg: Canvas, v: View) -> None:
    """La longue-vue : un tube d'acier poli qui s'évase vers l'objectif, deux bagues de laiton, la lentille
    qui renvoie le ciel ; sur un pivot à fourche planté dans le nid."""
    (ex, ey), (ox_, oy_) = SCOPE
    px_, py_ = PIVOT
    post = capsule(v.p(px_, py_ - 2), v.p(px_, py_ + 8), max(0.8, v.r(1.6)))
    e.flat(fg, post, STEEL_DARK[0], STEEL[1], None, k_dark=1, tag="acier")
    # le rouage du pivot, en laiton
    gx, gy = v.p(px_ + 0.5, py_ + 4)
    gear = ellipse(gx, gy, max(1.5, v.r(3.2)), max(1.5, v.r(3.2)))
    if v.k >= 0.9:
        gear |= {(int(gx) + dx, int(gy) + dy) for (dx, dy) in ((-4, 0), (4, 0), (0, -4), (0, 4), (-3, -3), (3, 3),
                                                                (-3, 3), (3, -3))}
    e.flat(fg, gear, BRASS[0], BRASS[1], BRASS[2], k_light=1, k_dark=1, tag="or")
    fg.put(int(gx), int(gy), BRASS[0], "or")
    tube = capsule(v.p(ex, ey), v.p(ox_, oy_), v.r(3.0), v.r(4.2))
    e.flat(fg, tube, STEEL[0], STEEL[1], STEEL[2], k_light=1, k_dark=2, tag="acier")
    # le reflet du tube, un trait blanc le long du dessus
    for t in range(6, 30):
        f = t / 40
        x, y = v.p(ex + (ox_ - ex) * f, ey + (oy_ - ey) * f - 2.4)
        if (int(x), int(y)) in tube and fg.get(int(x), int(y)) == STEEL[2]:
            fg.put(int(x), int(y), GLINT, "acier")
    # les bagues de laiton, en travers du tube
    for f in (0.18, 0.62):
        cx, cy = ex + (ox_ - ex) * f, ey + (oy_ - ey) * f
        ring = {(x, y) for (x, y) in tube if abs((x - v.p(cx, cy)[0]) * 0.97 + (y - v.p(cx, cy)[1]) * 0.25)
                < max(0.9, v.r(1.0))}
        e.flat(fg, ring, BRASS[0], BRASS[1], BRASS[2], k_light=1, k_dark=1, tag="or")
    # l'objectif : le bout évasé, la lentille bleue et son éclat
    lx, ly = v.p(ox_ + 0.5, oy_)
    hood = capsule(v.p(ox_ + 3, oy_ + 0.8), v.p(ox_ - 1, oy_ - 0.2), v.r(5.0))
    e.flat(fg, hood, STEEL_DARK[0], STEEL[1], STEEL[2], k_light=1, k_dark=2, tag="acier")
    lens = ellipse(lx, ly, max(1.2, v.r(1.6)), max(1.8, v.r(3.8)))
    fg.fill(lens, LENS[0], "verre")
    fg.fill({(x, y) for (x, y) in lens if (x, y - 1) not in lens or (x - 1, y) not in lens}, LENS[1], "verre")
    fg.put(int(lx), int(ly) - 1, GLINT, "verre")


def draw(fg: Canvas, v: View) -> None:
    needle(fg, v)
    mast(fg, v)
    nest(fg, v)
    scope(fg, v)
    fg.outline({"bois": "Bois 1", "tissu": "Rouge 1", "or": "Bois 1"}, default="Contour 2")


def illustration() -> Canvas:
    bg = background()
    fg = Canvas(W, H)
    draw(fg, View())
    return compose(bg, fg)


def vignette() -> Canvas:
    bg = Canvas(36, 36, "Gris 7")
    e.sky(bg, ["Acier 4", "Gris 5", "Gris 7"], [8, 22], dither=0)
    e.cloud_band(bg, 14, 40, 8, 3, "Gris 5", rim="Gris 6", bumps=2)
    peaks = e.Range([(4, 26, 1.4, 1.2), (30, 30, 1.2, 1.2)], "Gris 7", "Acier 4", "Gris 10", "Gris 5", 3)
    e.paint_range(bg, peaks, 36)
    fg = Canvas(36, 36)
    draw(fg, View(0.62, 64, 40, -36, -16))
    out = compose(bg, fg)
    # 16 couleurs au plus : les tons voisins fusionnent
    merge = {"Contour 2": "Contour 1", "Acier 6": "Gris 7", "Rouge 3": "Rouge 2", "Bois 5": "Bois 4",
             "Gris 6": "Gris 7", "Gris 11": "Gris 10"}
    out.recolor(out.opaque(), lambda c: merge.get(c, c))
    return out
