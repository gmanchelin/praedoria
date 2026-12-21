"""Curée : la frénésie de la chasse. Au soleil couchant, sous un ciel rouge sang, une nuée de rapaces
tourne en spirale au-dessus d'une gorge entre deux pics noirs, de plus en plus serrée, et les premiers
plongent, ailes repliées, vers l'oriflamme déchirée du Grand-Étang plantée au fond. Des silhouettes
seulement, lointaines. Son effet (qui peut changer en T34) : les Oiseaux frappent plus fort les blessés.
"""
from __future__ import annotations

import math

from px import Canvas, compose, ellipse, polygon, sprite
import estampe as e

PEUPLE = "oiseaux"
W, H = 112, 96

SKY = ["Rouge 1", "Rouge 2", "Roux 4", "Roux 5", "Roux 6"]
SUN = ("Roux 7", "Or 6")
BIRD = "Contour 1"

# Les silhouettes, vues d'en dessous : ailes en M, petite tête, queue courte. # = la silhouette.
SOARING = {
    "grand": [
        "##..............##",
        ".##.............#.",
        ".####...##...####.",
        "..######.##.####..",
        "....##########....",
        "........###.......",
        "........#.#.......",
    ],
    "moyen": [
        "#..........#",
        ".##..##..##.",
        "..########..",
        "....####....",
        ".....#.#....",
    ],
    "petit": [
        "#......#",
        ".##.###.",
        "...###..",
        "....#...",
    ],
    "infime": [
        "#...#",
        ".###.",
    ],
}
# Un rapace qui plonge : ailes repliées en flèche, la tête en bas.
DIVING = {
    "grand": [
        "#.....#",
        "##...##",
        ".##.##.",
        ".#####.",
        "..###..",
        "..###..",
        "...#...",
    ],
    "petit": [
        "#...#",
        "##.##",
        ".###.",
        "..#..",
    ],
}

# La spirale : des anneaux vus en perspective, de plus en plus étroits vers le fond de la gorge.
# (centre x, centre y, rayon x, rayon y, [(angle en degrés, taille), ...]) ; 90° = devant, en bas.
RINGS = [
    (56, 16, 46, 9, [(200, "grand"), (330, "grand"), (75, "moyen"), (265, "moyen")]),
    (56, 34, 30, 6, [(20, "moyen"), (150, "moyen"), (250, "petit")]),
    (57, 47, 16, 4, [(100, "petit"), (230, "infime"), (330, "infime")]),
]
# Ceux qui plongent déjà : (x, y, taille).
DIVERS = [(50, 55, "grand"), (64, 60, "petit")]
BANNER = (58, 72)


def flip(rows: list[str]) -> list[str]:
    return [r[::-1] for r in rows]


def sky(cv: Canvas, ox: int = 0, oy: int = 0, stops: tuple[int, ...] = (16, 32, 46, 56), amp: float = 1.0) -> None:
    """Le ciel du couchant en bandes ondulées, du rouge sang en haut à l'orangé de l'horizon."""
    for y in range(cv.h):
        for x in range(cv.w):
            wx, wy = x - ox, y - oy
            wave = round(amp * (1.5 * math.sin((wx + 8) / 9.0) + 1.0 * math.sin(wx / 4.3)))
            i = sum(1 for s in stops if wy >= s + wave)
            cv.put(x, y, SKY[i], "fond")


def sun(cv: Canvas, cx: float, cy: float, r: float) -> None:
    """Le soleil bas, à demi caché par les pics : un disque pâle et son halo."""
    cv.fill(ellipse(cx, cy, r + 3, r + 3), SKY[4], "fond")
    cv.fill(ellipse(cx, cy, r, r), SUN[0], "fond")
    cv.fill({p for p in ellipse(cx - 1, cy - 1, r - 2, r - 2)}, SUN[1], "fond")


def banner(cv: Canvas, x: int, y: int) -> None:
    """L'oriflamme du Grand-Étang, déchirée, sur sa hampe plantée au fond de la gorge (6 × 11)."""
    for k in range(11):
        cv.put(x, y + k, "Bois 2", "fond")
    cloth = sprite([
        "abbb",
        "abcb",
        "abbb.",
        "abb",
        "ab.b",
        "a..",
    ], {"a": "Portée 1", "b": "Portée 2", "c": "Gris 10"}, x + 1, y + 1)
    cv.stamp(cloth, "fond")


def background(ox: int = 0, oy: int = 0, w: int = W, h: int = H) -> Canvas:
    cv = Canvas(w, h, SKY[0])
    sky(cv, ox, oy)
    sun(cv, 30 + ox, 62 + oy, 9)
    far = e.Range([(14 + ox, 60 + oy, 1.4, 1.0), (40 + ox, 66 + oy, 1.2, 1.5), (80 + ox, 58 + oy, 1.6, 1.2),
                   (104 + ox, 64 + oy, 1.4, 1.0)], "Roux 3", "Roux 2", tag="fond")
    e.paint_range(cv, far, h)
    near = e.Range([(-8 + ox, 44 + oy, 1.8, 1.4), (6 + ox, 58 + oy, 2.2, 1.3), (98 + ox, 40 + oy, 2.0, 1.6),
                    (118 + ox, 50 + oy, 1.5, 1.5)], "Roux 2", "Contour 3", ledge="Roux 1",
                   ledges=[(104 + ox, 56 + oy, 6), (112 + ox, 72 + oy, 5)], crevices=[(0 + ox, 62 + oy, 5)],
                   tag="fond")
    e.paint_range(cv, near, h)
    # le fond de la gorge : un ressaut où l'oriflamme est plantée, son bord éclairé par le couchant
    floor = polygon([(28 + ox, 97 + oy), (42 + ox, 86 + oy), (60 + ox, 83 + oy), (80 + ox, 88 + oy),
                     (92 + ox, 97 + oy)])
    cv.fill({p for p in floor if cv.inside(*p)}, "Roux 1", "fond")
    cv.fill({(x, y) for (x, y) in floor if (x, y - 1) not in floor and cv.inside(x, y)}, "Roux 3", "fond")
    banner(cv, BANNER[0] + ox, BANNER[1] + oy)
    return cv


def flock(cv: Canvas, ox: int = 0, oy: int = 0) -> None:
    for (cx, cy, rx, ry, birds) in RINGS:
        for (deg, size) in birds:
            a = math.radians(deg)
            rows = SOARING[size]
            if math.cos(a) > 0:                       # côté droit de la ronde : il vole dans l'autre sens
                rows = flip(rows)
            x = int(round(cx + rx * math.cos(a) - len(rows[0]) / 2)) + ox
            y = int(round(cy + ry * math.sin(a) - len(rows) / 2)) + oy
            cv.stamp(sprite(rows, {"#": BIRD}, x, y), "oiseau")
    for (x, y, size) in DIVERS:
        rows = DIVING[size]
        cv.stamp(sprite(rows, {"#": BIRD}, x + ox - len(rows[0]) // 2, y + oy), "oiseau")


def illustration() -> Canvas:
    bg = background()
    fg = Canvas(W, H)
    flock(fg)
    return compose(bg, fg)


def vignette() -> Canvas:
    """La ronde en gros plan, recomposée : le couchant, deux pics noirs, trois rapaces qui tournent et un
    qui plonge. Les coins du haut restent au ciel (le coût s'y peint)."""
    bg = Canvas(36, 36, SKY[0])
    sky(bg, stops=(5, 12, 19, 25), amp=0.6)
    sun(bg, 9, 28, 5)
    peaks = e.Range([(-6, 22, 1.6, 1.3), (38, 18, 1.6, 1.4)], "Roux 2", "Contour 3", tag="fond")
    e.paint_range(bg, peaks, 36)
    fg = Canvas(36, 36)
    for (rows, x, y) in ((SOARING["grand"], 9, 11), (SOARING["moyen"], 1, 20), (flip(SOARING["petit"]), 26, 19),
                         (DIVING["grand"], 16, 23)):
        fg.stamp(sprite(rows, {"#": BIRD}, x, y), "oiseau")
    return compose(bg, fg)
