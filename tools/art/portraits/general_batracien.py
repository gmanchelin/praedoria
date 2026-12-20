"""Tritus, Général Batracien : vieux crapaud général d'un royaume des marais (portrait 64×64 et vignette).

Le visage reprend celui du portrait de Gabriel (data/images/praedoria-art/portrait_crapaud_general.py) :
mêmes formes, même ombrage, mêmes yeux et sourcils. Seule la tenue change : chapel de fer cerclé d'or,
gorgerin, épaulière, cotte de mailles et cape bleu-gris fermée par une agrafe d'or.
"""
from __future__ import annotations

import math

from px import (BELLY, GOLD, IRON, SKIN, Canvas, Cylinder, Ellipsoids, Ramp, band, border, compose, curve,
                despeckle, ellipse, polygon, ramp, sprite, stroke)

PEUPLE = "batraciens"
W = H = 64

OL = "Contour 2"
S0, S1, S2, S3, S4, S5 = SKIN                    # dos : du contour au reflet
T1, T2, T3 = BELLY                               # gorge
E0, E1, E2 = "Or 1", "Or 3", "Or 5"             # iris ambre
WHITE = "Gris 11"
BROW_LIGHT, BROW_DARK = "Gris 8", "Gris 5"
I0, I1, I2, I3, I4, I5 = IRON                    # fer du casque et du gorgerin
G0, G1, G2 = GOLD
C = ramp("Étoffe")                               # cape
GEM = ("Eau 2", "Eau 4")

SKIN_ALL = Ramp([S0, S1, S2, S3, S4, S5])


def down(c: str | None, n: int = 1) -> str | None:
    """Un cran plus sombre, sur la peau du dos ou de la gorge (comme DOWN chez Gabriel)."""
    for _ in range(n):
        if c in BELLY:
            c = S2 if c == T1 else BELLY.shift(c, -1)
        else:
            c = SKIN_ALL.shift(c, -1)
    return c


def up(c: str | None) -> str | None:
    if c in BELLY:
        return BELLY.shift(c, 1)
    return SKIN_ALL.shift(c, 1)


def is_skin(c: str | None) -> bool:
    return c in SKIN_ALL or c in BELLY


# ============================================================================ portrait 64×64

HEAD_ELL = [(32, 24, 23, 7), (33, 31, 22.5, 14.5), (47.5, 33.5, 10.5, 9), (30, 39.5, 17.5, 8.5),
            (16, 30.5, 8, 9.5)]
MOUTH = [(10, 40), (13, 38.2), (18, 37), (26, 36.3), (36, 36.1), (46, 35.9), (52, 35.3), (58, 34.6)]


def mouth_y(x: float) -> float | None:
    for (x0, y0), (x1, y1) in zip(MOUTH, MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return None


def draw_cloak(cv: Canvas) -> None:
    """Cape sur les épaules : lumière sur l'épaule proche, plis qui tombent."""
    form = Ellipsoids([(26, 60, 36, 16)], bulge=0.35)
    body = polygon([(0, 70), (1, 60), (4, 55), (10, 50.5), (20, 47.5), (46, 47.5), (55, 50.5), (60, 55),
                    (63, 60), (64, 70)])
    cv.paint(body, lambda x, y: band(form.lit(x, y), C[1:5], [0.15, 0.5, 0.8]), C[0], tag="cape")
    # plis : un creux sombre bordé d'une arête claire à sa gauche
    for pts in ([(56, 53), (57, 58), (59, 64)], [(23, 56), (22, 60), (21, 64)]):
        for (x, y) in curve(pts):
            if cv.tag(x, y) == "cape" and cv.get(x, y) != C[0]:
                cv.put(x, y, C.shift(cv.get(x, y), -1))
                if cv.tag(x - 1, y) == "cape" and cv.get(x - 1, y) != C[0]:
                    cv.put(x - 1, y, C.shift(cv.get(x - 1, y), 1))


def draw_chest(cv: Canvas) -> None:
    """Mailles entre les pans de la cape, pans de la cape, gorgerin."""
    mail = polygon([(31, 70), (32, 58), (35, 52), (47, 52), (50, 58), (51, 70)])
    form = Ellipsoids([(38, 62, 14, 12)], bulge=0.3)

    def mail_tone(x: int, y: int) -> str:
        base = 1 + (form.lit(x, y) > 0.55)                      # I1 ou I2
        if y % 2 == 0 and (x + y // 2) % 2 == 0:
            return IRON[base + 1]                               # haut éclairé de chaque anneau
        if y % 2 == 1 and (x + y // 2) % 2 == 1:
            return IRON[base - 1]                               # creux entre les anneaux
        return IRON[base]

    cv.paint(mail, mail_tone, I0, I0, tag="mailles")
    # pans de la cape qui bordent les mailles
    for edge, light_side in (([(32, 54), (30, 58), (28, 64), (27, 70)], True),
                             ([(49, 53), (50, 58), (52, 64), (53, 70)], False)):
        lapel = stroke(edge, 3.2)
        cv.fill(lapel, C[3] if light_side else C[2], "cape")
        for (x, y) in curve(edge):
            ox = 2 if light_side else -2
            if cv.tag(x + ox, y) == "mailles":
                cv.put(x + ox, y, I0)
    # gorgerin : croissant de fer sous la gorge
    gorget = polygon([(20, 47), (30, 50.5), (40, 51.2), (50, 49.5), (55.5, 47.2), (58, 49.5), (55, 53.5),
                      (46, 56.2), (37, 56.6), (28, 55.4), (21, 52)])
    gform = Cylinder((20, 49.5), (59, 48), 5.0)

    def gorget_tone(x: int, y: int) -> str:
        v = gform.lit(x, y) + 0.3 - (x - 20) * 0.012
        return band(v, [I1, I2, I3, I4], [0.1, 0.45, 0.78])

    cv.paint(gorget, gorget_tone, OL, I0, tag="gorgerin")
    for (x, y) in gorget:                                         # bord supérieur roulé, éclairé
        if (x, y - 1) not in gorget and (x, y + 1) in gorget and (x, y + 2) in gorget:
            cv.put(x, y + 1, I5 if x < 34 else (I4 if x < 48 else I3))
    for (x, y) in ((27, 53), (36, 54), (45, 54), (52, 51)):      # rivets
        cv.put(x, y, I4 if x < 40 else I3)
        cv.put(x + 1, y + 1, I0)


def draw_pauldron(cv: Canvas) -> None:
    """Épaulière de fer à deux lames sur l'épaule proche ; chaque lame passe sous la précédente."""
    plates = [(12.5, 61.5, 9.5, 4.2), (13, 57.2, 10.2, 4.4), (14, 51.5, 11, 6.2)]
    for i, ell in enumerate(plates):
        m = ellipse(*ell)
        if i < 2:
            m = {(x, y) for (x, y) in m if y + 0.5 >= ell[1] - 1.5}
        form = Ellipsoids([ell], bulge=0.25)
        cv.paint(m, lambda x, y, f=form: band(f.lit(x, y), [I1, I2, I3, I4], [0.0, 0.42, 0.75]), OL, I0,
                 tag="épaulière")
    big = ellipse(*plates[2])
    for (x, y) in border(big):                                    # ombre de la grande lame sur la suivante
        if (x, y + 1) not in big and cv.tag(x, y + 1) == "épaulière":
            cv.put(x, y + 1, I0)
    for (x, y) in ((7, 48), (8, 47), (9, 47), (10, 46)):          # éclat
        cv.put(x, y, I5)
    for (x, y) in ((6, 53), (13, 55), (20, 53)):                  # rivets
        cv.put(x, y, I4)
        cv.put(x, y + 1, I0)
    for (x, y) in ((15, 49), (16, 49), (17, 50)):                 # rayure
        cv.put(x, y, I4)


def draw_clasp(cv: Canvas) -> None:
    """Deux agrafes d'or reliées par une chaînette : elles ferment la cape sur la poitrine."""
    cv.stamp(sprite([
        ".oGo.",
        "oGbGo",
        "GbBbG",
        "oGbGo",
        ".ooo.",
    ], {"G": G1, "o": G0, "b": GEM[0], "B": GEM[1]}, 29, 53), "agrafe")
    cv.put(30, 54, G2)
    cv.stamp(sprite([
        ".oo.",
        "oGGo",
        "oGoo",
        ".oo.",
    ], {"G": G1, "o": G0}, 48, 53), "agrafe")
    for (x, y) in curve([(34, 56), (41, 58.5), (48, 56)]):
        cv.put(x, y, G1 if x % 2 else G0, "agrafe")
    for (x, y) in border(set(sprite([".ooo.", "ooooo", "ooooo", "ooooo", ".ooo."], {"o": G0}, 29, 53))):
        pass


def draw_head(cv: Canvas) -> set[tuple[int, int]]:
    form = Ellipsoids(HEAD_ELL)
    head = {(x, y) for (x, y) in form.mask() if y >= 14}

    def head_shade(x: int, y: int) -> str:
        v = form.lit(x, y)
        my = mouth_y(x)
        if my is not None and y > round(my):
            return band(v, [T1, T2, T3], [0.3, 0.6])
        return band(v, [S1, S2, S3, S4, S5], [0.1, 0.38, 0.66, 0.9])

    cv.paint(head, head_shade, S0, S0, tag="tête")
    despeckle(cv, head - border(head), keep=(S0,))
    # dessous du goitre plus sombre
    for (x, y) in head:
        if (x, y + 1) in head and (x, y + 2) not in head and cv.get(x, y) in (T2, T3):
            cv.put(x, y, T1)
    # bouche : trait sombre, lèvre inférieure claire
    for x in range(10, 58):
        my = mouth_y(x)
        assert my is not None
        yy = round(my)
        if (x, yy) in head and cv.get(x, yy) != S0:
            cv.put(x, yy, S0)
            if (x, yy + 1) in head and cv.get(x, yy + 1) != S0:
                cv.put(x, yy + 1, up(cv.get(x, yy + 1)))
    # plis du goitre
    for (x, y) in [(20, 42), (21, 43), (22, 43), (23, 43), (24, 43), (25, 43), (26, 42),
                   (30, 44), (31, 45), (32, 45), (33, 45), (34, 45), (35, 45), (36, 44)]:
        if cv.get(x, y) in BELLY:
            cv.put(x, y, T1 if cv.get(x, y) != T1 else S2)
    # glande parotoïde derrière l'œil proche
    paro_form = Ellipsoids([(14.5, 27.5, 5.5, 3.3)])
    paro = ellipse(14.5, 28, 5.5, 3.3)
    cv.fill(paro, lambda x, y: band(paro_form.lit(x, y), [S2, S3, S4], [0.35, 0.75]))
    for (x, y) in border(paro):
        if y >= 29:
            cv.put(x, y, S2)
    # narines
    for (x, y) in ((51, 29), (52, 29), (55, 30)):
        cv.put(x, y, S0)
    cv.put(52, 28, S1)
    # pustules : point clair en haut à gauche, ombre en bas à droite
    for (x, y) in [(20, 34), (24, 32), (12, 34), (34, 32), (31, 29), (37, 30), (16, 24), (11, 25), (41, 33),
                   (16, 36), (28, 33), (50, 32), (54, 33), (9, 29), (19, 31), (39, 34)]:
        c = cv.get(x, y)
        if c in SKIN_ALL and c != S0:
            cv.put(x, y, up(c))
            cv.put(x + 1, y, c)
            cv.put(x, y + 1, down(c))
            cv.put(x + 1, y + 1, down(c, 2))
    return head


def draw_eye(cv: Canvas, bump: tuple[float, float, float, float], iris: tuple[float, float, float, float],
             lid_y: int, pupil: list[tuple[int, int]], glint: list[tuple[int, int]]) -> None:
    form = Ellipsoids([bump])
    bm = ellipse(*bump)

    def skin(x: int, y: int) -> str:
        return band(form.lit(x, y), [S2, S3, S4, S5], [0.3, 0.6, 0.85])

    cv.fill(bm, skin, "œil")
    for (x, y) in border(bm):
        cv.put(x, y, S0 if y + 0.5 >= bump[1] - 1 else down(skin(x, y)))
    im = ellipse(*iris)
    ie = border(im)
    for (x, y) in im:
        if y < lid_y:
            cv.put(x, y, down(skin(x, y)))          # paupière lourde
        elif y == lid_y:
            cv.put(x, y, OL)                       # bord de paupière
        elif (x, y) in ie:
            cv.put(x, y, OL)                       # contour de l'iris
        elif y == lid_y + 1:
            cv.put(x, y, E0)                       # ombre de la paupière sur l'iris
        elif y >= iris[1] + iris[3] - 2.5:
            cv.put(x, y, E2)                       # bas de l'iris éclairé
        else:
            cv.put(x, y, E1)
    for (x, y) in pupil:
        cv.put(x, y, OL)
    for (x, y) in glint:
        cv.put(x, y, WHITE)


def draw_eyes(cv: Canvas) -> None:
    draw_eye(cv, (25.5, 25.5, 7.2, 8), (26.5, 26.3, 5.2, 5.3), 23,
             [(25, 26), (26, 26), (27, 26), (28, 26), (29, 26), (25, 27), (26, 27), (27, 27), (28, 27), (29, 27)],
             [(23, 25), (24, 25), (23, 26)])
    draw_eye(cv, (46, 25.5, 5.4, 7.6), (47, 26.3, 3.6, 5.3), 23,
             [(47, 26), (48, 26), (49, 26), (47, 27), (48, 27), (49, 27)], [(45, 25)])
    # poches sous les yeux, rides entre les yeux
    for (x, y) in [(20, 34), (21, 35), (22, 35), (23, 35), (24, 35), (25, 35), (26, 35), (27, 35), (28, 35),
                   (29, 34), (43, 34), (44, 35), (45, 35), (46, 35), (47, 35), (48, 34),
                   (35, 23), (36, 24), (36, 25), (37, 26), (38, 23), (38, 24), (39, 25)]:
        c = cv.get(x, y)
        if c in SKIN_ALL and c != S0:
            cv.put(x, y, down(c))


# Chapel de fer : un dôme à crête sur le crâne, un large bord qui retombe en cloche et ombre le regard.
BRIM_CX, BRIM_RX = 32.5, 31.0
DOME = (31.0, 15.0, 15.0, 13.4)


def brim_top(x: float) -> float:
    u = (x + 0.5 - BRIM_CX) / BRIM_RX
    return 12.8 + 5.6 * u * u


def brim_thickness(x: float) -> float:
    u = (x + 0.5 - BRIM_CX) / BRIM_RX
    return 7.4 - 3.6 * abs(u)


def brim_mask() -> set[tuple[int, int]]:
    """Le bord du chapel : un arc épais dont les pointes retombent."""
    out = set()
    for x in range(W):
        if abs(x + 0.5 - BRIM_CX) > BRIM_RX:
            continue
        top = brim_top(x)
        for y in range(H):
            if top <= y + 0.5 <= top + brim_thickness(x):
                out.add((x, y))
    return out


def draw_helm(cv: Canvas) -> None:
    brim = brim_mask()
    peak = polygon([(17.5, 10), (24, 3.5), (31.5, 0.2), (38, 3.2), (44.5, 9.5)])
    dome = {(x, y) for (x, y) in ellipse(*DOME) | peak if y + 0.5 < brim_top(x) + 1.5}
    dome_form = Ellipsoids([DOME, (31.0, 11.0, 12.5, 11.2)], bulge=0.05)

    def dome_tone(x: int, y: int) -> str:
        return band(dome_form.lit(x, y), [I0, I1, I2, I3], [0.3, 0.7, 0.93])

    cv.paint(dome, dome_tone, OL, OL, tag="casque")
    # crête de l'avant vers l'arrière : arête claire, ombre franche à sa droite
    for (x, y) in curve([(32, 1.5), (35, 4.5), (38, 8.5), (40, 13.5)]):
        if (x, y) in dome and (x, y) not in border(dome):
            cv.put(x, y, I2 if y > 6 else I3)
            if (x + 1, y) in dome and (x + 1, y) not in border(dome):
                cv.put(x + 1, y, I0)
    for (x, y) in ((22, 6), (21, 7), (20, 8)):                    # éclat du métal
        cv.put(x, y, I4)
    for (x, y) in ((23, 6), (19, 9), (21, 6)):
        cv.put(x, y, I3)
    for (x, y) in ((27, 10), (28, 10), (28, 11)):                 # bosse
        cv.put(x, y, I0)
    cv.put(27, 9, I2)

    def brim_tone(x: int, y: int) -> str:
        depth = y + 0.5 - brim_top(x)                              # 0 au ras du dôme
        side = (x + 0.5 - 2) / 60                                  # 0 à gauche, 1 à droite
        v = 1.0 - side - 0.1 * depth
        return band(v, [I0, I1, I2], [0.25, 0.6])

    cv.paint(brim, brim_tone, OL, OL, tag="casque")
    # arête éclairée le long du haut du bord (à gauche) ; liseré d'or au ras de la tranche
    for (x, y) in brim:
        if (x, y - 1) not in brim and (x, y + 1) in brim and (x, y) not in border(brim) | set():
            pass
    for x in range(W):
        col = sorted(y for (xx, y) in brim if xx == x)
        if len(col) < 4:
            continue
        top, bottom = col[0], col[-1]
        if x < 34 and (x - 1, top) in brim and (x + 1, top) in brim:
            cv.put(x, top + 1, I3 if x < 22 else I2)
        cv.put(x, bottom - 1, G2 if x < 22 else (G1 if x < 46 else G0), "or")
    # rouille discrète
    for (x, y) in ((54, 17), (55, 17)):
        if cv.tag(x, y) == "casque" and cv.get(x, y) not in (OL, I0):
            cv.put(x, y, "Bois 3")


def draw_hat_shadow(cv: Canvas) -> None:
    """Ombre portée du bord du chapel sur le visage et les yeux."""
    for y in range(H - 1, 0, -1):
        for x in range(W):
            if cv.tag(x, y) in ("tête", "œil") and cv.tag(x, y - 1) == "casque":
                c = cv.get(x, y)
                if is_skin(c) and c != S0:
                    cv.put(x, y, down(c, 2))
                    if cv.tag(x, y + 1) in ("tête", "œil") and is_skin(cv.get(x, y + 1)) and x > 14:
                        cv.put(x, y + 1, down(cv.get(x, y + 1)))


BROW_NEAR = (15, 17, [
    "W.................",
    "wWW.W.............",
    ".wWWWWW.W.........",
    "..wWWWWWWWW.......",
    "...wwWWWWWWWWW....",
    ".....wwwWWWWWWWW..",
    "........wwwwwWWWW.",
])
BROW_FAR = (41, 18, [
    "...........W.",
    "........W.WWW",
    "......WWWWWw.",
    "...WWWWWWWw..",
    "WWWWWWwwww...",
    "wwwww........",
])


def draw_hair(cv: Canvas, head: set[tuple[int, int]]) -> None:
    for (ox, oy, rows) in (BROW_NEAR, BROW_FAR):
        cv.stamp(sprite(rows, {"W": BROW_LIGHT, "w": BROW_DARK}, ox, oy), "sourcil")
    for y in range(H - 1, 0, -1):
        for x in range(W):
            if cv.tag(x, y - 1) == "sourcil" and cv.tag(x, y) in ("tête", "œil") and is_skin(cv.get(x, y)):
                c = cv.get(x, y)
                cv.put(x, y, S0 if c in (S1, S2) else down(c, 2))
    # mèche blanche qui dépasse du casque, derrière la tête
    cv.stamp(sprite([
        "wWWWw",
        ".wWWw",
        ".W.w.",
        ".w...",
    ], {"W": BROW_LIGHT, "w": BROW_DARK}, 8, 21), "poil")
    # barbiche sous le menton
    for i, cx in enumerate([42, 44, 46]):
        bottom = max(y for (x, y) in head if x == cx)
        cv.put(cx, bottom, BROW_DARK, "poil")
        for k in range(1, 3 + (i == 1)):
            cv.put(cx + (k == 3) * (1 if i == 2 else 0), bottom + k, BROW_LIGHT if k < 3 else BROW_DARK, "poil")
    # contour des poils là où ils touchent le vide
    for y in range(H):
        for x in range(W):
            if cv.tag(x, y) in ("sourcil", "poil"):
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if cv.inside(x + dx, y + dy) and cv.get(x + dx, y + dy) is None:
                        cv.put(x + dx, y + dy, S0)


def portrait() -> Canvas:
    cv = Canvas(W, H)
    draw_cloak(cv)
    draw_chest(cv)
    draw_pauldron(cv)
    draw_clasp(cv)
    head = draw_head(cv)
    draw_eyes(cv)
    draw_helm(cv)
    draw_hat_shadow(cv)
    draw_hair(cv, head)
    cv.subject = cv.opaque()
    return cv


# ============================================================================ vignette 36×36
# Gros plan redessiné (pas une réduction) : même construction à l'échelle 3/4, yeux posés à la main,
# 16 couleurs au plus. Le fond reste calme ; les coins du haut peuvent être couverts par les cases.

VK = 0.75


def vt(x: float, y: float) -> tuple[float, float]:
    """Du repère du portrait 64×64 vers celui de la vignette."""
    return (x - 33) * VK + 18, (y - 31) * VK + 22


def vignette() -> Canvas:
    cv = Canvas(36, 36, "Étoffe 3")
    # fond : un halo d'eau sombre derrière la tête, très peu contrasté
    for y in range(36):
        for x in range(36):
            if y >= 27 or (x + y) % 2 == 0 and y >= 26:
                cv.put(x, y, I0, "fond")
    subject = Canvas(36, 36)
    # cape et gorgerin
    cape = polygon([(-2, 40), (0, 31), (8, 28.5), (28, 28.5), (36, 31), (38, 40)])
    cform = Ellipsoids([(16, 36, 22, 9)], bulge=0.4)
    subject.paint(cape, lambda x, y: band(cform.lit(x, y), [C[1], C[2]], [0.45]), OL, tag="cape")
    gorget = polygon([(7, 29), (14, 31), (22, 31.2), (30, 29.5), (32, 31.5), (27, 34.5), (17, 35.2),
                      (9, 33.5)])
    gf = Cylinder((7, 31), (32, 31), 3.2)
    subject.paint(gorget, lambda x, y: band(gf.lit(x, y) + 0.3 - x * 0.015, [I1, I2], [0.35]), OL, I0,
                  tag="gorgerin")
    subject.put(15, 33, E1, "or")
    subject.put(16, 33, E0, "or")
    # tête
    ells = [(*vt(cx, cy), rx * VK, ry * VK) for (cx, cy, rx, ry) in HEAD_ELL]
    form = Ellipsoids(ells)
    head = {(x, y) for (x, y) in form.mask() if y >= 6}
    mouth = [vt(mx, my) for (mx, my) in MOUTH]

    def my_at(x: float) -> float | None:
        for (x0, y0), (x1, y1) in zip(mouth, mouth[1:]):
            if x0 <= x <= x1:
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        return None

    def head_shade(x: int, y: int) -> str:
        v = form.lit(x, y)
        m = my_at(x + 0.5)
        if m is not None and y > round(m):
            return band(v, [T1, T2], [0.45])
        return band(v, [S1, S2, S3, S4], [0.12, 0.42, 0.75])

    subject.paint(head, head_shade, S0, S0, tag="tête")
    despeckle(subject, head - border(head), keep=(S0,))
    for x in range(36):
        m = my_at(x + 0.5)
        if m is None:
            continue
        yy = round(m)
        if (x, yy) in head and subject.get(x, yy) != S0:
            subject.put(x, yy, S0)
            if (x, yy + 1) in head and subject.get(x, yy + 1) == T1:
                subject.put(x, yy + 1, T2)
    for (x, y) in [(10, 30), (11, 31), (12, 31), (13, 31), (14, 30), (18, 31), (19, 32), (20, 32), (21, 31)]:
        if subject.get(x, y) in (T1, T2):
            subject.put(x, y, T1 if subject.get(x, y) == T2 else S2)
    # pustules
    for (x, y) in [(8, 22), (11, 25), (5, 24), (21, 23), (24, 24), (30, 23), (16, 25)]:
        c = subject.get(x, y)
        if c in (S2, S3, S4):
            subject.put(x, y, SKIN_ALL.shift(c, 1) if c != S4 else S4)
            subject.put(x + 1, y + 1, SKIN_ALL.shift(c, -1))
    subject.put(30, 20, S0)
    subject.put(31, 20, S0)
    # yeux : bosse, paupière lourde, iris ambre, pupille horizontale
    subject.stamp(sprite([
        "...4433...",
        "..443332..",
        ".4OOOOOOO.",
        "4OaaaaaaaO",
        "OAAoooooAO",
        "OAAoooooAO",
        "OAAAAAAAAO",
        ".OAAAAAAO.",
        "..OOOOOO..",
    ], {"4": S4, "3": S3, "2": S2, "O": OL, "a": E0, "A": E1, "o": OL}, 8, 12), "œil")
    subject.put(10, 16, "Gris 8")
    subject.put(10, 17, "Gris 8")
    subject.stamp(sprite([
        "..333..",
        ".43332.",
        ".OOOOO.",
        "OaaaaaO",
        "OAoooAO",
        "OAoooAO",
        "OAAAAAO",
        ".OAAAO.",
        "..OOO..",
    ], {"4": S4, "3": S3, "2": S2, "O": OL, "a": E0, "A": E1, "o": OL}, 25, 12), "œil")
    subject.put(26, 16, "Gris 8")
    # sourcils blancs en broussaille
    subject.stamp(sprite([
        "W...........",
        "wWW.W.......",
        ".wWWWWWW....",
        "..wwWWWWWW..",
        "....wwwwWWW.",
    ], {"W": BROW_LIGHT, "w": I2}, 5, 9), "sourcil")
    subject.stamp(sprite([
        ".......W.",
        "....WW.WW",
        ".WWWWWWw.",
        "WWwwww...",
    ], {"W": BROW_LIGHT, "w": I2}, 24, 10), "sourcil")
    # chapel de fer : dôme pointu coupé par le cadre, bord en cloche
    dome_ell = (17.0, 4.5, 12.5, 9.0)
    peak = polygon([(6, 4), (12, -1), (17.5, -4), (23, -1), (29, 4)])
    dome = {(x, y) for (x, y) in ellipse(*dome_ell) | peak if y < 6}
    df = Ellipsoids([dome_ell], bulge=0.05)
    subject.paint(dome, lambda x, y: band(df.lit(x, y), [I0, I1, I2], [0.3, 0.78]), OL, OL, tag="casque")
    for (x, y) in curve([(19, 0), (20.5, 2.5), (21.5, 5)]):
        subject.put(x, y, I2)
        subject.put(x + 1, y, I0)
    for (x, y) in ((11, 1), (10, 2)):
        subject.put(x, y, BROW_LIGHT)
    brim = set()
    for x in range(36):
        u = (x + 0.5 - 18) / 21
        top = 4.6 + 3.6 * u * u
        th = 5.4 - 2.2 * abs(u)
        for y in range(36):
            if top <= y + 0.5 <= top + th:
                brim.add((x, y))
    bf = lambda x, y: band(1.0 - x / 36 - 0.1 * (y - 4), [I0, I1, I2], [0.25, 0.6])
    subject.paint(brim, bf, OL, OL, tag="casque")
    for x in range(36):
        col = sorted(y for (xx, y) in brim if xx == x)
        if len(col) >= 4:
            subject.put(x, col[-1] - 1, E1 if x < 26 else E0, "or")
    # ombre du bord sur le visage
    for y in range(35, 0, -1):
        for x in range(36):
            if subject.tag(x, y) in ("tête", "œil") and subject.tag(x, y - 1) == "casque":
                c = subject.get(x, y)
                if c in SKIN_ALL and c != S0:
                    subject.put(x, y, SKIN_ALL.shift(c, -2))
    # contour des sourcils contre le fond
    for y in range(36):
        for x in range(36):
            if subject.tag(x, y) == "sourcil":
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if subject.get(x + dx, y + dy) is None:
                        subject.put(x + dx, y + dy, S0)
    out = compose(cv, subject)
    return out
