"""Serres Lacérantes : une serre de rapace fond du coin en haut à droite, doigts ouverts, griffes noires
en crochet ; la patte est gainée d'acier poli, nouée d'un ruban rouge.
Trois griffures blanches, bordées de rouge, déchirent l'air devant ses griffes.
Derrière, des pics dans un ciel d'orage, en clair-obscur. Son effet : 2 dégâts à une créature.
"""
from __future__ import annotations

import math

from px import Canvas, Mask, capsule, compose, ellipse, polygon, shift
import estampe as e

PEUPLE = "oiseaux"
W, H = 112, 96

OL_FOOT = "Bois 1"                     # contour chaud autour de la peau jaune
SKIN = ("Jaune 1", "Jaune 2", "Jaune 3")
CLAW = ("Contour 1", "Laque 2", "Acier 4")
STEEL = ("Acier 3", "Acier 5", "Acier 6")
GLINT = "Gris 11"
RED = ("Rouge 1", "Rouge 2", "Rouge 3")
SLASH = ("Rouge 2", "Gris 8", "Gris 11")

Pt = e.Pt
View = e.View


# Le pied, dessiné dans le repère de l'illustration. Chaque doigt : la base, le bout, sa largeur, puis la
# direction de sa griffe (en degrés, 0 = vers la droite, 90 = vers le bas), sa longueur et sa courbure
# (en degrés, le signe donne le sens : la griffe se recourbe vers la paume).
ANKLE = (78, 26)
TOES = [
    ((74, 30), (50, 36), 6.0, 185, 20, -85),   # le doigt du haut, tendu vers la gauche
    ((74, 33), (58, 52), 6.0, 145, 20, -80),   # le doigt du milieu
    ((78, 34), (74, 56), 5.6, 100, 18, 80),    # le doigt du bas
]
HALLUX = ((84, 30), (93, 42), 5.0, 55, 15, 85)   # le pouce, en arrière


def background() -> Canvas:
    """Ciel d'orage en aplats, une trouée pâle à l'horizon derrière la serre ; à gauche, les pics proches
    aux faces d'ombre presque noires, sur lesquels les griffures ressortent."""
    cv = Canvas(W, H, "Acier 2")
    e.sky(cv, ["Acier 2", "Acier 3", "Gris 5", "Gris 7"], [24, 44, 56], dither=0)
    e.cloud_band(cv, -6, 50, 24, 6, "Acier 3", rim="Acier 4")
    e.cloud_band(cv, 60, 124, 44, 5, "Acier 4", rim="Gris 5", bumps=4)
    far = e.Range([(14, 58, 1.0, 0.9), (40, 56, 1.1, 1.0), (66, 50, 1.4, 0.9), (88, 60, 1.0, 1.0),
                   (106, 56, 1.2, 1.0)], "Acier 4", "Acier 3", "Gris 6", "Acier 4", 5)
    e.paint_range(cv, far, H)
    near = e.Range([(-4, 40, 2.0, 1.1), (26, 60, 1.6, 1.3), (100, 74, 2.0, 1.4)], "Acier 3", "Contour 3",
                   ledge="Acier 2", ledges=[(36, 78, 6), (4, 54, 5), (12, 66, 6), (104, 82, 5)],
                   crevices=[(8, 50, 5)])
    e.paint_range(cv, near, H)
    return cv


def vignette_background() -> Canvas:
    """Le même ciel, resserré : le haut sombre, la trouée pâle en bas, derrière les griffes noires."""
    cv = Canvas(36, 36, "Acier 2")
    e.sky(cv, ["Acier 2", "Acier 3", "Gris 5", "Gris 7"], [8, 16, 25], dither=0)
    e.cloud_band(cv, -4, 22, 8, 3, "Acier 3", rim="Acier 4", bumps=2)
    far = e.Range([(6, 28, 1.0, 1.0), (30, 30, 1.2, 1.0)], "Acier 4", "Acier 3")
    e.paint_range(cv, far, 36)
    return cv


def slash(cv: Canvas, p0: Pt, p1: Pt, bend: float, width: float) -> None:
    """Une griffure : un croissant blanc, effilé aux deux bouts, bordé de rouge du côté de l'ombre."""
    mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2
    dx, dy = p1[0] - p0[0], p1[1] - p0[1]
    n = math.hypot(dx, dy)
    mid = (mx - dy / n * bend, my + dx / n * bend)
    pts = [p0, ((p0[0] + mid[0]) / 2 - dy / n * bend * 0.25, (p0[1] + mid[1]) / 2 + dx / n * bend * 0.25), mid,
           ((mid[0] + p1[0]) / 2 - dy / n * bend * 0.25, (mid[1] + p1[1]) / 2 + dx / n * bend * 0.25), p1]
    widths = [0.5, width * 0.35, width / 2, width * 0.35, 0.5]
    core: Mask = set()
    for (a, b, ra, rb) in zip(pts, pts[1:], widths, widths[1:]):
        core |= capsule(a, b, ra, rb)
    edge = shift(core, 1, 1) - core
    cut = shift(core, -1, -1) - core - edge
    cv.fill(edge | shift(edge, 1, 0) - core, SLASH[0], "griffure")
    cv.fill(cut, "Contour 3", "griffure")
    e.flat(cv, core, SLASH[1], SLASH[2], None, k_dark=1, tag="griffure")


def toe(fg: Canvas, v: View, base: Pt, end: Pt, width: float, claw_dir: float, claw_len: float,
        curl: float) -> None:
    """Un doigt en phalanges renflées (une chaîne de perles qui s'amincit), les plis sombres entre elles,
    puis sa griffe noire, épaisse à la base, recourbée en crochet."""
    b, t = v.p(*base), v.p(*end)
    w = v.r(width)
    beads = 4
    mask: Mask = set()
    centers: list[tuple[Pt, float]] = []
    for i in range(beads):
        f = (i + 0.5) / beads
        c = (b[0] + (t[0] - b[0]) * f, b[1] + (t[1] - b[1]) * f)
        r = w * (1.0 - 0.28 * f)
        centers.append((c, r))
        mask |= ellipse(c[0], c[1], r, r)
    mask |= capsule(b, t, w * 0.8, w * 0.62)
    e.flat(fg, mask, SKIN[0], SKIN[1], SKIN[2], k_light=max(1, round(w * 0.35)), k_dark=max(1, round(w * 0.4)),
           tag="peau")
    # les plis entre les phalanges : un petit arc sombre côté ombre de chaque perle
    for (c, r), (c2, _) in zip(centers, centers[1:]):
        ax, ay = (c[0] + c2[0]) / 2, (c[1] + c2[1]) / 2
        dx, dy = c2[0] - c[0], c2[1] - c[1]
        n = math.hypot(dx, dy) or 1
        nx, ny = -dy / n, dx / n                       # en travers du doigt
        for s in range(-1, int(r) + 1):
            x, y = int(round(ax + nx * s)), int(round(ay + ny * s))
            if (x, y) in mask and fg.get(x, y) != SKIN[0]:
                fg.put(x, y, SKIN[0], "peau")
    # la griffe : du bout du doigt, un croc qui part dans `claw_dir` puis se recourbe de `curl` degrés
    a0 = math.radians(claw_dir)
    L = v.r(claw_len)
    root = (t[0] + math.cos(a0) * w * 0.3, t[1] + math.sin(a0) * w * 0.3)
    pts, widths = [root], [w * 0.8]
    x, y = root
    steps = 5
    for i in range(1, steps + 1):
        ang = a0 + math.radians(curl) * (i / steps) ** 1.4
        x += math.cos(ang) * L / steps
        y += math.sin(ang) * L / steps
        pts.append((x, y))
        widths.append(max(0.8, w * 0.8 * (1 - i / steps) ** 0.8))
    claw: Mask = set()
    for (pa, pb, ra, rb) in zip(pts, pts[1:], widths, widths[1:]):
        claw |= capsule(pa, pb, ra, rb)
    claw -= mask
    e.flat(fg, claw, CLAW[0], CLAW[1], CLAW[2], k_light=1, k_dark=max(1, round(w * 0.4)), tag="griffe")


def leg(fg: Canvas, v: View) -> None:
    """La patte : la jambière d'acier poli en trois lames, le ruban rouge noué au-dessus de la cheville,
    ses deux pans qui claquent vers le haut et la droite."""
    ax, ay = ANKLE
    ux, uy = 0.755, -0.656                     # de la cheville vers le coin en haut à droite
    nx, ny = 0.656, 0.755                      # en travers de la patte
    top = (ax + ux * 52, ay + uy * 52)
    shin = capsule(v.p(*top), v.p(ax, ay), v.r(8.5), v.r(6.5))
    e.flat(fg, shin, STEEL[0], STEEL[1], STEEL[2], k_light=max(1, round(v.r(2))), k_dark=max(1, round(v.r(3))),
           tag="acier")
    # les jointures des lames : une ligne sombre, et sous elle (vers la cheville) le bord éclairé de la lame
    for d in (8, 30):
        cx, cy = ax + ux * d, ay + uy * d
        for s_ in range(-10, 11):
            x, y = v.p(cx + nx * s_ * 0.5, cy + ny * s_ * 0.5)
            for (px_, py_, col) in ((x, y, STEEL[0]), (x - ux * 1.2 * v.k, y - uy * 1.2 * v.k, STEEL[2])):
                q = (int(round(px_)), int(round(py_)))
                if q in shin and fg.get(*q) != STEEL[0] or (col == STEEL[0] and q in shin):
                    fg.put(*q, col, "acier")
    # l'éclat : un trait blanc le long du flanc éclairé
    for d in range(4, 40):
        if d in (7, 8, 9, 17, 18, 19, 20, 21, 29, 30, 31):
            continue
        x, y = v.p(ax + ux * d - nx * 3.6, ay + uy * d - ny * 3.6)
        q = (int(round(x)), int(round(y)))
        if q in shin and fg.get(*q) == STEEL[2]:
            fg.put(*q, GLINT, "acier")
    # le ruban : une bande en travers, puis deux pans qui flottent vers le haut et la droite
    kx, ky = ax + ux * 19, ay + uy * 19
    knot = capsule(v.p(kx - nx * 9, ky - ny * 9), v.p(kx + nx * 9, ky + ny * 9), v.r(2.4)) & \
        capsule(v.p(*top), v.p(ax, ay), v.r(9.5), v.r(7.5))
    tail1 = polygon([v.p(kx + nx * 6, ky + ny * 6), v.p(kx + nx * 8 + 14, ky + ny * 8 - 2),
                     v.p(kx + nx * 8 + 26, ky + ny * 8 + 4), v.p(kx + nx * 8 + 18, ky + ny * 8 - 4),
                     v.p(kx + nx * 4 + 8, ky + ny * 4 - 6)])
    tail2 = polygon([v.p(kx + nx * 7, ky + ny * 7 + 1), v.p(kx + nx * 8 + 10, ky + ny * 8 + 6),
                     v.p(kx + nx * 8 + 20, ky + ny * 8 + 14), v.p(kx + nx * 8 + 14, ky + ny * 8 + 6),
                     v.p(kx + nx * 8 + 2, ky + ny * 8 - 1)])
    for t in (tail2, tail1):
        e.flat(fg, t - shin, RED[0], RED[1], RED[2], k_light=1, k_dark=1, tag="tissu")
    e.flat(fg, knot, RED[0], RED[1], RED[2], k_light=1, k_dark=1, tag="tissu")


def foot(fg: Canvas, v: View) -> None:
    leg(fg, v)
    toe(fg, v, *HALLUX)
    for t in TOES:
        toe(fg, v, *t)
    fg.outline({"peau": OL_FOOT, "griffe": "Contour 1", "acier": "Contour 2", "tissu": "Rouge 1"},
               default="Contour 1")


def illustration() -> Canvas:
    bg = background()
    for (a, b, bend, wd) in (((40, 54), (2, 80), 3, 5), ((54, 64), (14, 94), 3, 6), ((74, 72), (46, 98), 2, 5)):
        slash(bg, a, b, bend, wd)
    fg = Canvas(W, H)
    foot(fg, View())
    return compose(bg, fg)


def vignette() -> Canvas:
    """Gros plan sur les griffes : le pied redessiné aux deux tiers, calé à droite, deux griffures."""
    bg = vignette_background()
    for (a, b, bend, wd) in (((12, 21), (-2, 31), 1.0, 3), ((20, 28), (6, 38), 1.0, 3)):
        slash(bg, a, b, bend, wd)
    fg = Canvas(36, 36)
    foot(fg, View(0.55, 66, 44, 22 - 66, 17 - 44))
    out = compose(bg, fg)
    # 16 couleurs au plus : les tons voisins fusionnent
    merge = {"Contour 2": "Contour 1", "Rouge 3": "Rouge 2", "Contour 3": "Contour 1", "Acier 4": "Acier 3"}
    out.recolor(out.opaque(), lambda c: merge.get(c, c))
    return out
