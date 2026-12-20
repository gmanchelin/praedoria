"""Chevalier Faucon Pèlerin : un faucon pèlerin en acier poli fond en piqué sur le marais, tourné vers la
gauche. Salade à queue pointue et plumet roux, moustache noire du pèlerin, ailes pointues levées en
arrière, bord d'attaque blindé, épaulière d'acier, lance serrée dans les serres, flamme rousse qui
claque. Son effet (Piqué) : il frappe plus fort quand il fond depuis une autre ligne.
"""
from __future__ import annotations

import random

from px import (GOLD, RUSSET, STEEL, Canvas, Cylinder, Ellipsoids, band, border, capsule, compose, curve,
                ellipse, gradient_bands, polygon, rect, sprite)
import kit

PEUPLE = "oiseaux"
W, H = 112, 96

OL = "Contour 1"
A1, A2, A3, A4, A5, A6, A7 = STEEL
R1, R2, R3, R4, R5, R6, R7 = RUSSET
G0, G1, G2 = GOLD
P0, P1, P2, P3 = "Gris 1", "Gris 2", "Gris 4", "Gris 5"     # plumage ardoise du pèlerin
WHITE, WHITE_SH = "Gris 10", "Gris 8"
SPEC = "Gris 11"

HEAD = (40, 46, 14.5, 13)          # dessinée dans son repère, puis collée décalée de HEAD_SHIFT
HEAD_SHIFT = (-6, 4)
BODY = (55, 53, 15, 11, -20)
LANCE = ((62, 60), (4, 90))

def steel(form, extra: float = 0.0):
    return kit.polished_steel(form, extra)


# ============================================================================ fond

def background() -> Canvas:
    """Ciel clair d'altitude, nuages, et le marais tout en bas, loin sous le piqué."""
    rng = random.Random(7)
    bg = Canvas(W, H, "Gris 8")
    gradient_bands(bg, rect(0, 0, W, 84), ["Gris 7", "Gris 8"], 0, 64, dither=8)
    for (cx, cy, n) in ((10, 20, 4), (70, 74, 5), (96, 44, 3)):
        cloud = set()
        for k in range(n):
            r = rng.uniform(3.5, 6.5)
            cloud |= ellipse(cx + k * 5.5, cy - rng.uniform(0, 3), r, r * 0.7)
        base = max(y for (_, y) in cloud) - 2
        cloud = {p for p in cloud if p[1] <= base}
        bg.fill(cloud, WHITE, "fond")
        for (x, y) in cloud:
            if (x, y + 1) not in cloud:
                bg.put(x, y, WHITE_SH, "fond")
    # le marais vu de très haut : brume dorée à l'horizon, terre, miroirs d'eau, bosquets
    bg.fill(rect(0, 84, W, H - 84), "Brume 1", "fond")
    for _ in range(10):
        x, y = rng.randint(-4, W), rng.randint(86, H)
        bg.fill(ellipse(x, y, rng.uniform(5, 12), rng.uniform(1.2, 2.5)), "Vase 5", "fond")
    for _ in range(7):
        x, y = rng.randint(0, W), rng.randint(87, H - 1)
        bg.fill(ellipse(x, y, rng.uniform(3, 7), 0.9), "Gris 8", "fond")
    bg.fill(rect(0, 84, W, 1), "Gris 7", "fond")
    return bg


# ============================================================================ sujet

def pauldron(fg: Canvas, cx: float, cy: float) -> None:
    kit.pauldron(fg, cx, cy, -40, trim=R4)


def draw_body(fg: Canvas) -> None:
    # queue barrée, étroite, qui dépasse sous l'aile proche
    tail = polygon([(62, 56), (88, 57), (89, 63), (62, 62)])
    fg.paint(tail, lambda x, y: P0 if x % 6 == 0 else (P3 if y < 59 else P2), OL, OL, tag="queue")
    for (x, y) in tail:
        if x >= 85 and (x, y) not in border(tail):
            fg.put(x, y, P0)
    form = Ellipsoids([BODY], bulge=0.1)
    body = form.mask()
    fg.paint(body, steel(form), OL, OL, tag="cuirasse")
    # arête de la cuirasse et écharpe rousse en travers, bordée d'or
    for (x, y) in curve([(43, 58), (52, 52), (63, 47)]):
        if (x, y) in body and (x, y) not in border(body):
            fg.put(x, y, A7)
            fg.put(x, y + 1, A3)
    sash = {(x, y) for (x, y) in body if 0 <= (x - 46) * 0.55 + (y - 60) * 0.85 + 2 < 4}
    fg.fill(sash, lambda x, y: R4 if y < 59 else R3, "tabard")
    for (x, y) in sash:
        if (x, y) in border(body):
            fg.put(x, y, R1)
    # cuisses emplumées (crème barrée)
    thigh = capsule((52, 60), (49, 65), 3.6, 2.8)
    fg.paint(thigh, lambda x, y: WHITE, OL, OL, tag="plume")
    for (x, y) in thigh:
        if y % 2 == 0 and (x, y) not in border(thigh):
            fg.put(x, y, P2)


def draw_plume(fg: Canvas) -> None:
    """Plumet roux qui flotte en arrière du casque : une mèche épaisse, effilée, en vagues."""
    spine = curve([(36, 38), (42, 34), (49, 32), (55, 28), (62, 26), (68, 22)])
    plume = set()
    for i, (x, y) in enumerate(spine):
        r = 2.6 * (1 - i / len(spine)) + 0.8
        plume |= ellipse(x + 0.5, y + 0.5, r, r)
    fg.paint(plume, lambda x, y: R5 if (x + 2 * y) % 7 < 4 else R4, R1, R1, tag="plumet")
    for (x, y) in spine[:-3]:
        fg.put(x, y - 1, R6)


def armor_tone(x: int, y: int, rel: float) -> str:
    """Lames d'acier poli sur le bord d'attaque : reflet clair en haut, horizon net, bas sombre."""
    return A6 if rel < 0.3 else (A5 if rel < 0.55 else A3)


def draw_far_wing(fg: Canvas) -> None:
    kit.bird_wing(fg, (55, 44), (76, -4), 17, ("Contour 1", "Contour 3", "Gris 1", "Gris 2"), side=1,
                  armor=3.0, armor_tone=lambda x, y, r: A4 if r < 0.5 else A2, trim=R3)


def draw_near_wing(fg: Canvas) -> None:
    kit.bird_wing(fg, (55, 52), (108, 2), 26, ("Contour 3", "Gris 1", "Gris 2", "Gris 4"), side=1,
                  armor=4.0, armor_tone=armor_tone, trim=R4, feather_w=5.0)
    pauldron(fg, 56, 48)


def draw_lance(fg: Canvas) -> None:
    p0, p1 = LANCE
    cyl = Cylinder(p0, p1, 1.3)
    shaft = capsule(p0, (13, 85.4), 1.3)
    fg.paint(shaft, lambda x, y: band(cyl.lit(x, y), [R2, R3, R4], [0.15, 0.6]), R1, R1, tag="hampe")
    tip = polygon([(16, 82.5), (18, 87), (3, 91.5), (2.5, 90.5)])
    fg.paint(tip, lambda x, y: A6 if y < 87 - (x - 10) * 0.45 else A3, OL, OL, tag="fer")
    # flamme rousse à queue d'aronde, qui claque en arrière au-dessus de la hampe
    pennant = polygon([(20, 82), (24, 74), (36, 68), (48, 63), (42, 69), (50, 69), (36, 75), (26, 81)])
    fg.paint(pennant, lambda x, y: R5 if y < 77 - (x - 22) * 0.5 else R4, R1, R2, tag="flamme")
    for (x, y) in curve([(23, 77), (33, 71), (45, 65)]):
        if (x, y) in pennant:
            fg.put(x, y, R6)
    # garde d'acier de la lance, devant les serres
    guard = polygon([(42, 64), (46, 60), (49, 64), (45, 69)])
    fg.paint(guard, lambda x, y: A6 if x + y < 109 else A3, OL, OL, tag="fer")


def draw_talons(fg: Canvas) -> None:
    """Serres jaunes refermées sur la hampe, griffes sombres."""
    fg.stamp(sprite([
        "..OOOO...",
        ".O5533O..",
        "O553331O.",
        "O33OO31O.",
        "OkO..OkO.",
        ".O....O..",
    ], {"O": OL, "5": G2, "3": G1, "1": G0, "k": A1}, 47, 63), "serres")


def draw_head(fg: Canvas) -> None:
    form = Ellipsoids([HEAD], bulge=0.15)
    head = form.mask()
    # visage ardoise sombre (le « casque » naturel du pèlerin), joue blanche
    fg.paint(head, lambda x, y: band(form.lit(x, y), [P0, P1, P2], [0.35, 0.75]), OL, OL, tag="tête")
    cheek = polygon([(36, 47), (44, 46), (49, 51), (48, 57), (42, 59.5), (36, 57)])
    cf = Ellipsoids([(42, 52, 7, 7)], bulge=0.2)
    fg.fill({p for p in cheek if p in head and p not in border(head)},
            lambda x, y: WHITE if cf.lit(x, y) > 0.35 else WHITE_SH, "joue")
    for (x, y) in border(head):
        if fg.tag(x, y) == "tête" and (x, y) in cheek:
            fg.put(x, y, OL)
    # moustache : coin noir sous l'œil
    malar = polygon([(30, 47), (37, 47.5), (36.5, 53), (34, 58), (31, 57), (29, 52)])
    fg.fill({p for p in malar if p in head}, P0, "tête")


def draw_helm(fg: Canvas) -> None:
    """Salade d'acier poli : bombée, longue queue pointue, crête, arcade qui durcit le regard."""
    pts = [(26, 42), (27, 37), (31, 33), (37, 30.5), (44, 30), (50, 31.5), (55, 33.5), (70, 28.5),
           (61, 37.5), (56, 42), (52, 46), (47, 49.5), (44, 47), (42, 43), (38, 40.2), (33, 41), (29, 43.5)]
    helm = polygon(pts)
    form = Ellipsoids([(42, 40, 15, 11), (58, 35, 12, 4.5, -20)], bulge=0.1)
    fg.paint(helm, steel(form), OL, OL, tag="casque")
    # crête qui court du front à la queue
    for (x, y) in curve([(28, 36), (34, 31.5), (42, 30.5), (52, 32), (66, 29.5)]):
        if (x, y) in helm and (x, y) not in border(helm):
            fg.put(x, y, A7)
            if (x, y + 1) in helm and (x, y + 1) not in border(helm):
                fg.put(x, y + 1, A3)
    # liseré d'or du bord, rivets
    for (x, y) in border(helm):
        if 30 <= x <= 46 and fg.get(x, y - 1) not in (None,) and (x, y + 1) not in helm:
            fg.put(x, y - 1, G1, "or")
    fg.put(48, 44, G2)
    fg.put(52, 40, G2)


def draw_face(fg: Canvas) -> None:
    """Bec crochu (cire jaune, pointe ardoise), œil sombre cerclé de jaune."""
    beak = polygon([(28, 41.5), (24, 42), (19, 44), (15, 47.5), (14, 51), (15.5, 53.5), (17, 51.5),
                    (20, 49.5), (25, 49), (28.5, 48)])
    bf = Ellipsoids([(22, 46, 8, 5, 20)], bulge=0.2)
    fg.paint(beak, lambda x, y: band(bf.lit(x, y), [A2, A3, A5], [0.3, 0.75]), OL, OL, tag="bec")
    for (x, y) in ((14, 51), (15, 52), (15, 53)):
        fg.put(x, y, A1)
    cere = polygon([(25.5, 41.5), (29.5, 41), (30, 47.5), (26, 48)])
    fg.paint(cere, lambda x, y: G2 if y < 44 else G1, OL, OL, tag="cire")
    fg.put(27, 44, OL)                                    # narine
    lower = polygon([(28, 48.5), (22, 50.5), (19, 52.5), (21, 54), (27, 52.5)])
    fg.paint(lower, lambda x, y: A3, OL, OL, tag="bec")
    kit.raptor_eye(fg, 29, 40)
    # arcade : le bord du casque descend sur l'œil, le regard devient dur
    for (x, y) in ((30, 40), (31, 40), (32, 40), (33, 40), (34, 40), (35, 40), (36, 41), (31, 41), (32, 41),
                   (33, 41)):
        fg.put(x, y, OL if y == 41 else A5)


def illustration() -> Canvas:
    bg = background()
    fg = Canvas(W, H)
    draw_far_wing(fg)
    draw_body(fg)
    draw_plume(fg)
    draw_near_wing(fg)
    draw_lance(fg)
    draw_talons(fg)
    head = Canvas(W, H)
    draw_head(head)
    draw_helm(head)
    draw_face(head)
    fg.paste(head, *HEAD_SHIFT)
    fg.outline({"plumet": R1, "flamme": R1, "hampe": R1}, default=OL)
    return compose(bg, fg)


# Vignette : la tête est déjà dessinée en grand (proportions chibi) ; on la recompose à l'échelle native
# dans le cadre 36×36 (jamais de réduction), avec le plumet, l'épaulière et un ciel uni. 16 couleurs.
VIGNETTE_SHIFT = (-13, -29)
VIGNETTE_MERGE = {A3: A2, WHITE_SH: "Gris 7", G2: G1, R5: R4, R6: R4, A7: SPEC, P2: P1}


def vignette() -> Canvas:
    bg = Canvas(36, 36, "Gris 8")
    for y in range(0, 12):
        for x in range(36):
            if y < 9 or (x + y) % 2 == 0:
                bg.put(x, y, "Gris 7", "fond")
    big = Canvas(W, H)
    # plumet derrière le casque, plus fourni qu'en grand
    spine = curve([(44, 33), (50, 30), (56, 27), (62, 26), (68, 22)])
    plume = set()
    for i, (x, y) in enumerate(spine):
        r = 3.0 * (1 - i / len(spine)) + 1.0
        plume |= ellipse(x + 0.5, y + 0.5, r, r)
    big.paint(plume, lambda x, y: R4 if (x + 2 * y) % 7 < 4 else R3, R1, R1, tag="plumet")
    pauldron(big, 54, 62)
    draw_head(big)
    draw_helm(big)
    draw_face(big)
    fg = Canvas(36, 36)
    fg.paste(big, *VIGNETTE_SHIFT)
    fg.recolor(fg.opaque(), lambda c: VIGNETTE_MERGE.get(c, c))
    fg.outline({"plumet": R1}, default=OL)
    return compose(bg, fg)
