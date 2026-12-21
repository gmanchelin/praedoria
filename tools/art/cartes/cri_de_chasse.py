"""Cri de Chasse : la tête d'un rapace, tournée vers la gauche, entre par le bord droit, casquée d'acier
poli, une écharpe rouge au cou ; le bec d'or grand ouvert, il crie. Le cri part en ondes blanches qui
s'élargissent au-dessus des pics. Son effet : une créature gagne +2/0 jusqu'à la fin du tour.
"""
from __future__ import annotations

import math

from px import Canvas, Mask, compose, ellipse, line, shift
import estampe as e

PEUPLE = "oiseaux"
W, H = 112, 96

STEEL = ("Acier 3", "Acier 5", "Acier 6")
GLINT = "Gris 11"
BEAK = ("Or 1", "Or 3", "Or 5")
CERE = ("Jaune 2", "Jaune 3")
MOUTH = ("Rouge 1", "Rouge 2")
PLUME = ("Contour 3", "Gris 1")            # plumage noir
WHITE = ("Gris 7", "Gris 10")              # plumage blanc
RED = ("Rouge 1", "Rouge 2", "Rouge 3")
WAVE = ("Gris 8", "Gris 11")

Pt = e.Pt
View = e.View
MOUTH_AT = (44, 52)                        # le point d'où part le cri, entre les deux mandibules


def background() -> Canvas:
    """Un ciel d'acier en aplats, un nuage en bande ; des pics aux faces éclairées franches et aux faces
    d'ombre sombres, sous le cri."""
    cv = Canvas(W, H, "Acier 3")
    e.sky(cv, ["Acier 3", "Acier 4", "Gris 5"], [30, 52], dither=0)
    e.cloud_band(cv, -10, 40, 30, 6, "Acier 4", rim="Acier 5", bumps=2)
    e.cloud_band(cv, 30, 84, 14, 4, "Acier 4", rim="Acier 5", bumps=3)
    far = e.Range([(8, 62, 1.2, 1.4), (34, 58, 1.8, 1.3), (60, 66, 1.4, 1.2)], "Acier 5", "Acier 3", "Gris 7",
                  "Acier 4", 5)
    e.paint_range(cv, far, H)
    near = e.Range([(-6, 74, 2.0, 1.4), (30, 82, 1.6, 1.8)], "Acier 4", "Acier 2", ledge="Acier 3",
                   ledges=[(36, 88, 6)])
    e.paint_range(cv, near, H)
    return cv


def vignette_background() -> Canvas:
    """Le même ciel resserré : un nuage, un pic sombre en bas à gauche."""
    cv = Canvas(36, 36, "Acier 3")
    e.sky(cv, ["Acier 3", "Acier 4"], [14], dither=0)
    e.cloud_band(cv, -6, 16, 12, 3, "Acier 4", rim="Acier 5", bumps=2)
    near = e.Range([(2, 28, 1.6, 1.2), (20, 32, 1.4, 1.4)], "Acier 5", "Acier 2")
    e.paint_range(cv, near, 36)
    return cv


def waves(cv: Canvas, v: View) -> None:
    """Les ondes du cri : trois arcs épais autour de la bouche, ouverts vers la gauche et un peu vers le
    haut, de plus en plus larges et pâles, effilés aux deux bouts ; une ombre sombre sous chacun."""
    cx, cy = v.p(*MOUTH_AT)
    for i, (r0, wd0, span) in enumerate(((11, 3.0, 58), (22, 3.4, 52), (34, 3.2, 46))):
        r, wd = v.r(r0), max(2.0, v.r(wd0))
        ring: Mask = set()
        for y in range(int(cy - r - 5), int(cy + r + 5)):
            for x in range(int(cx - r - 5), int(cx + 1)):
                d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                ang = math.degrees(math.atan2(y + 0.5 - cy, x + 0.5 - cx)) % 360
                off = abs(ang - 192) / span                # 0 au milieu de l'arc, 1 à ses bouts
                if off < 1 and abs(d - r) <= wd / 2 * (1 - off ** 2) + 0.35:
                    ring.add((x, y))
        cv.fill(shift(ring, 1, 1) - ring, "Acier 2", "onde")
        core = {(x, y) for (x, y) in ring if (x - 1, y - 1) in ring or (x + 1, y + 1) in ring}
        cv.fill(ring, WAVE[0], "onde")
        if i < 2:
            inner = {(x, y) for (x, y) in core if (x - 1, y) in ring and (x + 1, y) in ring}
            cv.fill(inner or core, WAVE[1], "onde")


def head(fg: Canvas, v: View) -> None:
    """La tête levée, le cou, le casque qui couvre le crâne et la joue, l'œil sous la visière, l'écharpe,
    puis le bec d'or ouvert en grand."""
    # le cou : plumage noir derrière, gorge blanche devant
    neck = v.poly([(74, 56), (100, 48), (122, 60), (122, 100), (84, 100), (78, 76)])
    skull = ellipse(*v.p(92, 46), v.r(21), v.r(18))
    plumage = neck | skull
    e.flat(fg, plumage, PLUME[0], PLUME[1], None, tag="plume")
    throat = v.poly([(72, 56), (84, 58), (88, 70), (86, 84), (80, 86), (76, 70)])
    e.flat(fg, throat & plumage, WHITE[0], WHITE[1], None, k_dark=2, tag="joue")
    # l'écharpe rouge nouée au cou, deux pans qui flottent vers la droite
    scarf = v.poly([(80, 78), (100, 72), (122, 76), (122, 86), (100, 86), (82, 90)])
    tail = v.poly([(104, 80), (122, 88), (122, 98), (110, 92)])
    e.flat(fg, (scarf | tail), RED[0], RED[1], RED[2], k_light=1, k_dark=2, tag="tissu")
    # le casque : calotte, garde de joue, et la visière en pente qui durcit le regard
    helm = (skull & v.poly([(60, 20), (124, 20), (124, 64), (104, 64), (96, 58), (86, 54), (76, 48),
                             (70, 40)])) | v.poly([(70, 38), (80, 34), (96, 36), (90, 44), (78, 46), (72, 46)])
    e.flat(fg, helm, STEEL[0], STEEL[1], STEEL[2], k_light=2, k_dark=3, tag="acier")
    # le trou de l'œil, puis l'œil : iris d'or, pupille noire tournée vers l'avant, éclat
    ex, ey = v.p(82, 46)
    hole = ellipse(ex, ey, max(2.2, v.r(4.2)), max(1.8, v.r(3.2)))
    fg.fill(hole, PLUME[0], "plume")
    iris = ellipse(ex - 0.5, ey + 0.5, max(1.5, v.r(3.0)), max(1.2, v.r(2.3)))
    fg.fill(iris, BEAK[1], "œil")
    fg.fill({q for q in iris if (q[0] + 1, q[1] + 1) not in iris}, BEAK[1], "œil")
    fg.fill({q for q in iris if (q[0] - 1, q[1] - 1) not in iris and (q[0] + 1, q[1] + 1) in iris}, BEAK[2], "œil")
    fg.fill({(int(ex) - 2, int(ey)), (int(ex) - 1, int(ey)), (int(ex) - 2, int(ey) + 1), (int(ex) - 1, int(ey) + 1)},
            "Contour 1", "œil")
    fg.put(int(ex) - 2, int(ey), GLINT, "œil")
    # la visière : un bord d'acier qui descend vers le bec et coupe le haut de l'œil
    brow = v.poly([(72, 40), (90, 40), (90, 43), (74, 45)])
    e.flat(fg, brow, STEEL[0], STEEL[1], STEEL[2], k_light=1, k_dark=1, tag="acier")
    (x0, y0), (x1, y1) = v.p(74, 45), v.p(90, 43)
    for (x, y) in line((int(x0), int(y0)), (int(x1), int(y1))):
        fg.put(x, y, "Contour 2", "acier")
    # le cimier : une lame d'acier et un plumet rouge qui flotte vers l'arrière
    crest = v.poly([(80, 30), (92, 24), (112, 22), (122, 24), (122, 30), (100, 32)])
    e.flat(fg, crest - helm, RED[0], RED[1], RED[2], k_light=1, k_dark=1, tag="tissu")
    fin = v.poly([(78, 32), (92, 27), (110, 27), (96, 32)])
    e.flat(fg, fin, STEEL[0], STEEL[2], GLINT, k_light=1, k_dark=1, tag="acier")
    # le bec : la gueule rouge, la mandibule du bas ouverte, celle du haut en crochet, la cire jaune
    gape = v.poly([(76, 46), (58, 46), (46, 52), (50, 58), (76, 58)])
    e.flat(fg, gape, MOUTH[0], MOUTH[1], None, k_dark=1, tag="gueule")
    tongue = v.poly([(62, 54), (52, 54), (50, 56), (60, 57)])
    fg.fill(tongue & gape, RED[2], "gueule")
    lower = v.poly([(76, 54), (64, 56), (52, 58), (46, 62), (52, 64), (66, 63), (78, 62)])
    upper = v.poly([(76, 36), (64, 33), (54, 34), (47, 38), (43, 43), (42, 49), (44, 55), (46, 50),
                    (50, 46), (58, 45), (66, 47), (76, 50)])
    e.flat(fg, lower, BEAK[0], BEAK[1], BEAK[2], k_light=1, k_dark=2, tag="bec")
    e.flat(fg, upper, BEAK[0], BEAK[1], BEAK[2], k_light=2, k_dark=2, tag="bec")
    cere = v.poly([(72, 35), (78, 35), (78, 49), (73, 49)])
    e.flat(fg, cere & upper, CERE[0], CERE[0], CERE[1], k_light=1, tag="bec")
    nx, ny = v.p(74, 41)
    fg.put(int(nx), int(ny), BEAK[0], "bec")          # la narine


def illustration() -> Canvas:
    bg = background()
    v = View()
    waves(bg, v)
    fg = Canvas(W, H)
    head(fg, v)
    fg.outline({"bec": "Bois 1", "tissu": "Rouge 1", "acier": "Contour 2"}, default="Contour 1")
    return compose(bg, fg)


def vignette() -> Canvas:
    """Gros plan : la même tête redessinée aux deux tiers, le bec ouvert au centre, deux ondes."""
    bg = vignette_background()
    v = View(0.62, 60, 48, 20 - 60, 19 - 48)
    waves(bg, v)
    fg = Canvas(36, 36)
    head(fg, v)
    fg.outline({"bec": "Bois 1", "tissu": "Rouge 1", "acier": "Contour 2"}, default="Contour 1")
    out = compose(bg, fg)
    # 16 couleurs au plus : les tons voisins fusionnent
    merge = {"Contour 2": "Contour 1", "Contour 3": "Contour 1", "Gris 1": "Acier 2", "Gris 7": "Acier 6",
             "Jaune 2": "Or 3", "Rouge 3": "Rouge 2"}
    out.recolor(out.opaque(), lambda c: merge.get(c, c))
    return out
