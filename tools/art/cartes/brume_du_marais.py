"""Brume du Marais : la nuit, la brume des Batraciens se couche sur un rapace et le tient immobile.

Sort normal (engagez une créature adverse : elle ne se dégage pas au prochain tour de son propriétaire).
Un oiseau de proie, une silhouette sombre, est perché sur la branche d'un arbre mort ; de longues bandes
de brume plates aux bouts arrondis, comme dans les estampes (suyari-gasumi), passent devant lui et le
ligotent ; leurs bords s'ourlent du turquoise des tatouages batraciens, la marque du sort. L'oiseau a
les yeux mi-clos. La vignette : la tête de l'oiseau dans la brume, en gros plan.
"""
from __future__ import annotations

import math

from estampe import Noise, bands, bayer, cattail, reed
from px import Canvas, Mask, capsule, compose, ellipse, ellipse_rot, grow, polygon, sprite

PEUPLE = "batraciens"
W, H = 112, 96
HORIZON = 62

NIGHT = ("Vase 2", "Vase 3", "Vase 4")
WATER = ("Vase 2", "Vase 1")
WATER_UP = {"Vase 1": "Vase 2", "Vase 2": "Vase 3", "Vase 3": "Vase 4"}
MOON = ("Brume 1", "Brume 2", "Gris 11")
MIST = ("Matin 2", "Matin 3", "Matin 4")            # ombre, ton propre, bord éclairé du ruban
SPELL = ("Tatouage 2", "Tatouage 3")
BIRD = ("Acier 1", "Acier 2", "Acier 3", "Acier 4")
CHEST = ("Acier 4", "Acier 5")
TREE = ("Bois 1", "Bois 2", "Bois 3")
BANK_UP = {"Vase 1": "Vase 2", "Vase 2": "Vase 3", "Vase 3": "Vase 4", "Vase 4": "Matin 1", "Matin 1": "Matin 2"}

# l'oiseau perché (repère 112×96)
HEAD = (57.5, 31.5, 6.0)
BODY = (62, 48, 8.5, 13, 4)             # cx, cy, rx, ry, angle
WING = (65.5, 48, 6, 13, 6)
TAIL = [(58, 57), (67, 57), (69, 79), (61, 79)]
NECK = [(52, 33), (60, 26), (68, 40), (55, 42)]
# les boucles du ruban de brume qui ligote l'oiseau : centre, rayons, angle, épaisseur
LOOPS = [((63, 47), 17, 4.0, -8, 1.9), ((64, 59), 19, 4.5, -6, 2.1)]


def sky(cv: Canvas) -> None:
    bands(cv, 0, W, [(0, NIGHT[0]), (22, NIGHT[1]), (46, NIGHT[2])], HORIZON, dither=2)
    moon = ellipse(24.5, 16.5, 8, 8)
    cv.fill(moon, MOON[1], "fond")
    cv.fill(ellipse(23.5, 15.5, 6, 6) & moon, MOON[2], "fond")
    for (x, y) in moon:
        if (x + 1, y) not in moon or (x, y + 1) not in moon:
            cv.put(x, y, MOON[0], "fond")
    trees: Mask = set()
    for (cx, r) in ((6, 9), (18, 7), (30, 10), (44, 6), (56, 8), (70, 6), (82, 9), (96, 7), (108, 9)):
        trees |= ellipse(cx, HORIZON - r * 0.5, r, r * 0.8)
    cv.fill({(x, y) for (x, y) in trees if y < HORIZON and 0 <= x < W}, "Vase 3", "fond")
    bands(cv, 0, W, [(HORIZON, WATER[0]), (80, WATER[1])], H, dither=2)
    # le reflet de la lune : des traits clairs, de plus en plus courts et espacés vers le bas
    for i, y in enumerate(range(HORIZON + 2, H - 4, 3)):
        half = max(1, 7 - i // 2)
        off = (-1, 1, 0, 2, -2)[i % 5]
        for x in range(24 - half + off, 24 + half + off):
            cv.put(x, y, "Brume 1" if i < 4 and abs(x - 24 - off) < half - 2 else "Vase 4", "fond")


def tree(fg: Canvas) -> None:
    """L'arbre mort à droite : un tronc penché, une branche qui part vers la gauche, un moignon."""
    trunk = polygon([(94, 96), (104, 96), (101, 70), (99, 34), (96, 26), (93, 34), (94, 70)])
    branch = capsule((96, 64), (46, 63), 2.6, 1.6) | capsule((52, 63), (44, 56), 1.2, 0.8)
    stub = capsule((99, 40), (108, 32), 1.4, 1.0)
    wood = trunk | branch | stub
    for (x, y) in wood:
        tone = TREE[1]
        if (x - 1, y) not in wood or (x, y - 1) not in wood:
            tone = TREE[2]
        elif (x + 1, y) not in wood or (x, y + 1) not in wood:
            tone = TREE[0]
        fg.put(x, y, tone, "bois")


def bird(fg: Canvas) -> Mask:
    """Le rapace perché, droit, tourné vers la gauche : dos et aile repliée sombres, poitrine claire barrée,
    sourcil osseux, bec crochu à la cire jaune. Ses yeux se ferment à demi : la brume l'endort."""
    hx, hy, hr = HEAD
    head = ellipse(hx, hy, hr, hr * 0.9)
    body = ellipse_rot(*BODY)
    tail = polygon(TAIL)
    mass = head | body | tail | polygon(NECK)
    for (x, y) in mass:
        tone = BIRD[1]
        if (x - 1, y) not in mass or (x, y - 1) not in mass:
            tone = BIRD[2]
        fg.put(x, y, tone, "oiseau")
    chest = (ellipse_rot(57.5, 47, 5, 11, 4) | ellipse(54.5, 37, 3, 3)) & mass
    for (x, y) in chest:
        tone = CHEST[1]
        if y % 3 == 0 and y > 40 and (x + y // 3) % 3:
            tone = CHEST[0]                     # le barrage de la poitrine
        fg.put(x, y, tone, "oiseau")
    wing = ellipse_rot(*WING) & mass
    for (x, y) in wing:
        tone = BIRD[1]
        if (x + 1, y) not in wing or (x, y + 1) not in wing:
            tone = BIRD[0]
        elif (x - 1, y) not in wing:
            tone = BIRD[3] if y < 48 else BIRD[2]
        fg.put(x, y, tone, "oiseau")
    for k in range(4):                         # les rangées de plumes de l'aile, un trait clair
        for x in range(62, 70):
            y = 41 + k * 5 + (x - 62) // 3
            if (x, y) in wing and (x + 1, y) in wing and (x - 1, y) in wing:
                fg.put(x, y, BIRD[2], "oiseau")
    beak = sprite([
        "....cc",
        "...ccc",
        "..bbbb",
        ".bbbd.",
        ".bd...",
        "bd....",
    ], {"b": BIRD[3], "c": "Or 3", "d": BIRD[0]}, 47, 29)
    fg.stamp(beak, "oiseau")
    # le sourcil osseux, puis l'œil mi-clos : paupière lourde, fente jaune en dessous
    for (x, y, c) in ((53, 28, BIRD[0]), (54, 28, BIRD[0]), (55, 28, BIRD[0]), (56, 28, BIRD[0]),
                      (57, 27, BIRD[0]), (54, 29, BIRD[0]), (55, 29, BIRD[0]), (56, 29, BIRD[1]),
                      (54, 30, "Or 5"), (55, 30, "Or 3"), (56, 30, "Or 1"), (53, 27, BIRD[3]),
                      (54, 27, BIRD[3])):
        fg.put(x, y, c, "oiseau")
    return mass


def ring(center: tuple[float, float], rx: float, ry: float, angle: float, half: float) -> list[tuple[Mask, bool]]:
    """Les morceaux d'une boucle de ruban : (masque, devant ?) ; devant = la moitié basse de l'ellipse."""
    cx, cy = center
    a = math.radians(angle)
    parts: list[tuple[Mask, bool]] = []
    steps = 72
    for i in range(steps):
        t0, t1 = math.tau * i / steps, math.tau * (i + 1) / steps
        p = []
        for t in (t0, t1):
            x, y = math.cos(t) * rx, math.sin(t) * ry
            p.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
        parts.append((capsule(p[0], p[1], half), math.sin((t0 + t1) / 2) > 0))
    return parts


def paint_ribbon(cv: Canvas, mask: Mask, front: bool) -> None:
    """Le ruban de brume : ton propre, bord haut éclairé, bord bas ourlé du turquoise du sort ; la
    partie de derrière est d'un ton plus sombre."""
    for (x, y) in mask:
        if not cv.inside(x, y):
            continue
        tone = MIST[1] if front else MIST[0]
        if (x, y - 1) not in mask:
            tone = MIST[2] if front else MIST[1]
        elif (x, y + 1) not in mask:
            tone = SPELL[1] if front else SPELL[0]
        cv.put(x, y, tone, "brume")


def ribbons(cv: Canvas, bird_mask: Mask, front: bool) -> None:
    for (center, rx, ry, angle, half) in LOOPS:
        parts = ring(center, rx, ry, angle, half)
        mask: Mask = set()
        for (m, is_front) in parts:
            if is_front == front:
                mask |= m
        if not front:
            mask -= bird_mask
        paint_ribbon(cv, mask, front)
    if front:
        # la traîne : le ruban part de la boucle basse et s'étire vers la gauche, au ras de l'eau
        tail: Mask = set()
        pts = [(46, 62), (34, 66), (22, 64), (10, 68), (-4, 66)]
        for i, (p, q) in enumerate(zip(pts, pts[1:])):
            tail |= capsule(p, q, 2.0 - i * 0.3)
        paint_ribbon(cv, tail, True)


def mist_bank(cv: Canvas) -> None:
    """La brume basse sur l'eau : un ton plus clair, en nappes étirées, tramée sur les bords (comme le
    décor) ; une nappe sur l'horizon, une plus épaisse au ras de l'eau."""
    noise = Noise(5)
    for (cy, spread, top) in ((HORIZON - 1, 5, 2), (85, 9, 3)):
        for y in range(cy - spread * 2, min(H, cy + spread * 2)):
            for x in range(W):
                v = 1 - abs(y - cy) / spread + (noise.fbm(x / 20, y / 4) - 0.5) * 2.2
                steps = 0
                for (k, t) in enumerate((0.15, 0.55, 0.9)[:top]):
                    if v > t + 0.12 or (v > t and bayer(x, y) < (v - t) / 0.12):
                        steps = k + 1
                c = cv.get(x, y)
                for _ in range(steps):
                    c = BANK_UP.get(c or "", c)
                cv.put(x, y, c)


def front_reeds(cv: Canvas) -> None:
    """Des roseaux en ombres chinoises au premier plan, à gauche, et une massette."""
    for (bx, h, lean) in ((3, 30, 0.1), (7, 38, 0.02), (10, 24, -0.12), (14, 18, 0.15)):
        pts = reed(cv, (bx, H - 1), h, lean, ("Vase 1", "Vase 1", "Vase 2"))
        if h > 35:
            k = int(h * 0.75)
            cattail(cv, (pts[k][0], pts[k][1] - 4), ("Vase 2", "Vase 1", "Contour 1"))


def illustration() -> Canvas:
    bg = Canvas(W, H)
    sky(bg)
    mist_bank(bg)
    fg = Canvas(W, H)
    tree(fg)
    body = bird(fg)
    fg.outline({"oiseau": "Contour 1", "bois": "Contour 1"}, default="Contour 1")
    out = compose(bg, fg)
    ribbons(out, grow(body, 1), front=False)
    ribbons(out, body, front=True)
    front_reeds(out)
    out.subject = out.subject | out.region("brume")
    return out


def vignette() -> Canvas:
    """Gros plan redessiné : la tête du rapace, l'œil mi-clos, un anneau de brume autour du cou."""
    bg = Canvas(36, 36)
    bands(bg, 0, 36, [(0, NIGHT[1]), (24, NIGHT[2])], 36, dither=2)
    fg = Canvas(36, 36)
    head = ellipse(21, 15.5, 9.5, 8.6)
    shoulders = ellipse(25, 36, 14, 13)
    mass = head | shoulders | polygon([(13, 20), (27, 14), (34, 26), (14, 30)])
    for (x, y) in mass:
        tone = BIRD[1]
        if (x - 1, y) not in mass or (x, y - 1) not in mass:
            tone = BIRD[2]
        fg.put(x, y, tone, "oiseau")
    chest = (ellipse(16, 30, 6, 10) | ellipse(15, 21, 4, 4)) & mass
    for (x, y) in chest:
        tone = CHEST[1]
        if y % 3 == 0 and y > 24 and (x + y // 3) % 3:
            tone = CHEST[0]
        fg.put(x, y, tone, "oiseau")
    beak = sprite([
        "......cc",
        "....cccc",
        "..bbbbcc",
        ".bbbbbb.",
        "bbbbbd..",
        "bbd.....",
        ".bd.....",
        "..d.....",
    ], {"b": BIRD[3], "c": "Or 3", "d": BIRD[0]}, 5, 12)
    fg.stamp(beak, "oiseau")
    eye = sprite([
        "eeaaaaaaa",
        ".aaaaaaa.",
        "..aaaab..",
        "..fghi...",
        "...ff....",
    ], {"a": BIRD[0], "b": BIRD[1], "e": BIRD[3], "f": "Or 1", "g": "Or 5", "h": "Or 3", "i": "Or 1"}, 12, 10)
    fg.stamp(eye, "oiseau")
    fg.outline({"oiseau": "Contour 1"}, default="Contour 1")
    out = compose(bg, fg)
    for (front, y, rx) in ((False, 26, 22), (True, 26, 22)):
        mask: Mask = set()
        for (m, is_front) in ring((22, y), rx, 4.5, -8, 2.2):
            if is_front == front:
                mask |= m
        if not front:
            mask -= grow(fg.opaque(), 1)
        paint_ribbon(out, mask, front)
    return out
