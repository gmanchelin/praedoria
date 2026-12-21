"""Tritus, Général Batracien : un vieux crapaud général en armure de samouraï (portrait 64×64 et vignette).

Direction japonaise de T24 (docs/ART.md, section 1), dessinée comme une estampe : contour franc, aplats,
deux à quatre tons par matière. Un kabuto de laque noire cerclé d'or, aux cornes d'or (kuwagata) et au
nénuphar en cimier ; des rabats de laque vermillon (fukigaeshi) ; un couvre-nuque et des épaulières lacés
de soie indigo ; une cuirasse vermillon au nénuphar d'or. Peau vert feuille, gorge claire, grands yeux
orange de crapaud aux paupières lourdes, longs sourcils blancs du vieux chef, tatouages turquoise.
"""
from __future__ import annotations

from px import Canvas, Mask, border, circle, curve, ellipse, mirror, polygon, rect, sprite, stroke

PEUPLE = "batraciens"
W = H = 64

# ---------------------------------------------------------------------------- couleurs

OL = "Contour 1"
SK = ("Jade 1", "Jade 2", "Jade 3", "Jade 4", "Jade 5")          # peau : contour, ombre, ton, lumière, reflet
TH = ("Jade 4", "Jade 5", "Jade 6")                                # gorge claire
LQ = ("Laque 1", "Laque 2", "Laque 3", "Laque 4")                  # laque noire
VM = ("Rainette 1", "Rainette 2", "Rainette 3", "Rainette 4")      # laque vermillon
IN = ("Dendrobate 1", "Dendrobate 2", "Dendrobate 3")              # laçages indigo
GD = ("Or 1", "Or 3", "Or 5", "Or 6")                              # or : ombre, ton, lumière, éclat
TT = ("Tatouage 1", "Tatouage 2", "Tatouage 3")
WHITE, BROW = "Gris 11", "Gris 8"

EYES = ((21, 22), (43, 22))
MOUTH = [(10, 38), (13, 36), (18, 34), (25, 33), (32, 33), (39, 33), (46, 34), (51, 36), (54, 38)]


def below_y(mask: Mask, y0: int) -> Mask:
    return {(x, y) for (x, y) in mask if y >= y0}


def above_y(mask: Mask, y0: int) -> Mask:
    return {(x, y) for (x, y) in mask if y < y0}


def mouth_y(x: float) -> float:
    for (x0, y0), (x1, y1) in zip(MOUTH, MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return 99.0


# ---------------------------------------------------------------------------- casque

def horns(cv: Canvas) -> None:
    """Les cornes d'or (kuwagata) : deux lames larges qui s'ouvrent en V derrière le cimier."""
    left = polygon([(29, 15), (25, 15), (19, 9), (14, 4), (11, 0), (14, 0), (19, 4), (25, 9)])
    for m, lit in ((left, True), (mirror(left, 31.5), False)):
        edge = border(m)

        def tone(x: int, y: int, lit: bool = lit, m: Mask = m) -> str:
            if not lit:
                return GD[1] if (x - 1, y) in m else GD[0]
            return GD[2] if (x + 1, y) not in m or (x + 1, y + 1) not in m else GD[1]

        cv.paint(m, tone, GD[0], GD[0], "or")


def shikoro(cv: Canvas) -> None:
    """Le couvre-nuque : trois rangées de plaques de laque qui s'évasent en cloche, lacées d'indigo."""
    m = polygon([(14, 15), (50, 15), (63, 37), (1, 37)])
    for (x, y) in m:
        row = (y - 17) % 5
        if row == 0:
            c = GD[1] if x < 32 else GD[0]          # le bord doré de chaque plaque
        elif row == 1:
            c = LQ[3] if x < 26 else LQ[2]
        elif x % 3 == 0:
            c = IN[1] if x < 32 else IN[0]          # les laçages
        else:
            c = LQ[1]
        cv.put(x, y, c, "laque")


def fukigaeshi(cv: Canvas) -> None:
    """Les rabats vermillon, retournés vers l'arrière de chaque côté du casque, bordés d'or."""
    for side in (-1, 1):
        flap = polygon([(32 + side * 12, 10), (32 + side * 21, 9), (32 + side * 25, 19), (32 + side * 14, 18)])
        lit = side < 0
        inner = border(flap)
        cv.paint(flap, VM[3] if lit else VM[2], GD[1] if lit else GD[0], GD[1] if lit else GD[0], "vermillon")
        # une fleur de nénuphar d'or sur chaque rabat
        fx, fy = 32 + side * 19, 14
        for (x, y) in ((fx, fy), (fx - 1, fy), (fx + 1, fy), (fx, fy - 1)):
            if (x, y) in flap and (x, y) not in inner:
                cv.put(x, y, GD[2] if lit else GD[1], "or")


def bowl(cv: Canvas) -> None:
    """La bombe de laque noire, ses côtes, son cercle d'or et le nénuphar du cimier."""
    m = above_y(ellipse(32, 18, 18, 14), 18)
    shine = {(19, 12), (19, 11), (20, 10), (20, 9), (21, 8), (22, 7), (23, 7), (24, 6), (25, 6)}

    def tone(x: int, y: int) -> str:
        if (x, y) in shine:
            return LQ[3]
        if (x, y) in ellipse(25, 10, 7, 5):
            return LQ[2]
        return LQ[2] if x < 30 and y > 12 else LQ[1]

    cv.paint(m, tone, OL, OL, "laque")
    for x in (23, 28, 36, 41):                   # les côtes de la bombe
        for y in range(6, 16):
            if (x, y) in m and (x, y) not in border(m) and cv.get(x, y) != LQ[3]:
                cv.put(x, y, LQ[1] if x > 30 else LQ[3], "laque")
    for x in range(15, 50):                      # le cercle d'or
        for y in (16, 17):
            if (x, y) in m:
                cv.put(x, y, (GD[2] if y == 16 else GD[1]) if x < 34 else (GD[1] if y == 16 else GD[0]), "or")
    # le cimier : un nénuphar vert entaillé, cerclé d'or
    pad = circle(32, 9, 4.2)
    cv.paint(pad, lambda x, y: SK[3] if x + y < 41 else SK[2], GD[0], GD[1], "or")
    for (x, y) in ((32, 9), (33, 8), (34, 7), (35, 6)):
        cv.put(x, y, GD[0], "or")
    cv.put(30, 7, SK[4], "or")


# ---------------------------------------------------------------------------- corps

def body(cv: Canvas) -> None:
    # épaulières (sode) : de grandes plaques de laque noire, bordées d'or, aux laçages indigo
    left = polygon([(1, 42), (15, 38), (19, 64), (0, 64)])
    for m, lit in ((left, True), (mirror(left, 31.5), False)):
        for (x, y) in m:
            row = (y - 40) % 6
            if row == 0:
                c = GD[1] if lit else GD[0]
            elif row == 1:
                c = LQ[3] if lit else LQ[2]
            elif row in (3, 4) and x % 4 == 1:
                c = IN[2] if lit else IN[1]
            else:
                c = LQ[2] if lit and row == 2 else LQ[1] if lit else LQ[0]
            cv.put(x, y, c, "laque")
    # cuirasse (dō) vermillon : la plaque haute lisse au nénuphar d'or, les plaques basses lacées d'indigo
    do = polygon([(17, 41), (47, 41), (50, 53), (50, 64), (14, 64), (14, 53)])
    shine = {(20, y) for y in range(46, 52)} | {(21, 45), (21, 46)}

    def tone(x: int, y: int) -> str:
        if y >= 54:
            row = (y - 54) % 5
            if row == 0:
                return GD[1] if x < 36 else GD[0]
            if row == 1:
                return VM[3] if x < 30 else VM[2]
            if row == 3 and x % 4 == 2:
                return IN[1] if x < 36 else IN[0]
            return VM[2] if x < 40 else VM[1]
        if (x, y) in shine:
            return VM[3]
        return VM[2] if x < 42 else VM[1]

    cv.paint(do, tone, OL, OL, "vermillon")
    for x in range(14, 51):
        if (x, 44) in do:
            cv.put(x, 44, GD[1] if x < 36 else GD[0], "or")
        if (x, 43) in do and (x, 42) in do:
            cv.put(x, 43, LQ[2] if x < 36 else LQ[1], "laque")
            cv.put(x, 42, LQ[2] if x < 36 else LQ[1], "laque")
    mon = [
        "..OOO..",
        ".OLLLO.",
        "OLLLAoO",
        "OLLAoAO",
        "OLAoAAO",
        ".OAAAO.",
        "..OOO..",
    ]
    cv.stamp(sprite(mon, {"O": GD[0], "L": GD[2], "A": GD[1], "o": GD[0]}, 29, 46), "or")


# ---------------------------------------------------------------------------- tête

def head_mask() -> Mask:
    face = ellipse(32, 30, 23, 10.5) | ellipse(32, 36, 18.5, 7)
    bumps = circle(EYES[0][0], EYES[0][1], 8) | circle(EYES[1][0], EYES[1][1], 8)
    return face | bumps


def head(cv: Canvas) -> None:
    m = head_mask()
    light = ellipse(28, 25, 14, 8)              # la grande forme éclairée, en haut à gauche du museau
    under_eyes = (ellipse(EYES[0][0] + 1, EYES[0][1] + 8, 7, 2) | ellipse(EYES[1][0] + 1, EYES[1][1] + 8, 7, 2))

    def skin(x: int, y: int) -> str:
        my = mouth_y(x)
        if y > my:                                           # la gorge, sous la mâchoire
            if y <= my + 1:
                return SK[2] if x < 44 else SK[1]           # l'ombre portée par la mâchoire du haut
            return TH[0] if x < 36 and y < 40 else SK[3] if x < 44 else SK[2]
        if y >= my - 1 and abs(x - 32) > 8:
            return SK[2] if x < 40 else SK[1]               # la lèvre du haut qui tourne
        if (x, y) in under_eyes:
            return SK[2] if x < 30 else SK[1]
        if (x, y) in light:
            return SK[3]
        if x < 14 or x > 45:
            return SK[1]                                     # les côtés qui fuient
        return SK[2]

    cv.paint(m, skin, SK[0], OL, "peau")
    for x in range(MOUTH[0][0] + 1, MOUTH[-1][0]):          # la bouche, les coins tombants
        y = round(mouth_y(x))
        cv.put(x, y, OL if abs(x - 32) < 19 else SK[0], "peau")
        if abs(x - 32) > 17:
            cv.put(x, y + 1, SK[0], "peau")
    for (x, y) in ((27, 39), (28, 39), (29, 39), (30, 40), (34, 40), (35, 40)):   # un pli de la gorge
        cv.put(x, y, SK[2], "peau")
    for p in ((29, 30), (35, 30)):                          # narines
        cv.put(*p, SK[0], "peau")
    warts(cv, ((17, 31), (13, 30), (15, 34), (25, 31), (39, 31), (47, 30), (50, 33), (45, 32), (11, 33)))


def warts(cv: Canvas, spots: tuple[tuple[int, int], ...]) -> None:
    """Les verrues du crapaud : un pixel plus clair, son ombre en bas à droite."""
    for (x, y) in spots:
        c = cv.get(x, y)
        if c not in SK[1:]:
            continue
        cv.put(x, y, SK[min(SK.index(c) + 1, 4)], "peau")
        if cv.get(x + 1, y + 1) in SK[2:]:
            cv.put(x + 1, y + 1, SK[SK.index(cv.get(x + 1, y + 1)) - 1], "peau")


KUMADORI = [                    # sous l'œil gauche, tel qu'à l'écran ; le droit en miroir (r : rouge, d : son ombre)
    "rr..........",
    ".rrr........",
    "..drrr......",
    "....drrrr...",
    "......ddrrr.",
    "........dd..",
]


def tattoos(cv: Canvas) -> None:
    """Les lignes rouges du visage, à la manière du maquillage kumadori : sous chaque œil, un trait épais
    qui suit le bas du globe et s'effile vers l'arrière, en remontant."""
    for side in (-1, 1):
        lit = side < 0
        keys = {"r": VM[2] if lit else VM[1], "d": VM[1] if lit else VM[0]}
        for (x, y), c in sprite(KUMADORI, keys, 0, 0).items():
            px, py = (x + 9, y + 25) if lit else (54 - x, y + 25)
            if cv.get(px, py) in SK[1:]:                     # sur la peau seulement, jamais sur l'œil
                cv.put(px, py, c, "tatouage")


def eye_bags(cv: Canvas) -> None:
    """Les poches sous les yeux du vieux chef : un pli sombre qui suit le bas de chaque globe."""
    for (cx, cy) in EYES:
        for dx in range(-4, 5):
            cv.put(cx + dx, cy + 8 + (abs(dx) > 2), SK[1] if cx < 32 else SK[0], "peau")


def eye(cv: Canvas, cx: int, cy: int, lit: bool, inner: int) -> None:
    """Un grand œil de crapaud : globe rond cerclé de vert sombre, paupière lourde en pente (plus basse
    côté nez), iris orange éclairé par en dessous, pupille horizontale, un éclat blanc ; au-dessus, la crête
    osseuse du crapaud, qui descend vers le nez : le regard sévère du vieux chef.
    `inner` vaut +1 si le nez est à droite de l'œil, -1 s'il est à gauche."""
    globe = circle(cx, cy, 6.6)
    lid_y = lambda x: cy - 2.0 + 0.30 * (x - cx) * inner      # noqa: E731
    lid_light, lid_dark = (SK[3], SK[2]) if lit else (SK[2], SK[1])
    for (x, y) in globe:
        ly = lid_y(x)
        if y < ly - 0.5:
            c = lid_light if (cx - x) + (cy - y) > 4 else lid_dark
        elif y < ly + 0.5:
            c = OL
        elif y < ly + 1.5:
            c = VM[1]                                          # l'ombre de la paupière sur l'iris
        elif y >= cy + 3:
            c = GD[2] if abs(x - cx) < 3 else VM[3]
        else:
            c = VM[3]
        cv.put(x, y, c, "œil")
    for (x, y) in border(globe):
        if y > lid_y(x):
            cv.put(x, y, SK[0], "œil")
    for (x, y) in rect(cx - 2 + (inner > 0), cy + 1, 5, 2):     # la pupille, horizontale
        cv.put(x, y, OL, "œil")
    gx = cx - 3 if inner > 0 else cx - 4
    for (x, y) in ((gx, cy), (gx + 1, cy), (gx, cy + 1)):
        cv.put(x, y, WHITE, "œil")
    # la crête : un bourrelet sombre au-dessus de la paupière, plus bas côté nez
    for dx in range(-6, 7):
        x = cx + dx
        y = round(cy - 6.2 + 0.45 * dx * inner + 0.06 * dx * dx)
        cv.put(x, y, SK[0], "crête")
        cv.put(x, y - 1, (SK[4] if lit else SK[3]) if abs(dx) < 5 else SK[2], "crête")


# ---------------------------------------------------------------------------- portrait 64×64

def portrait() -> Canvas:
    cv = Canvas(W, H)
    horns(cv)
    body(cv)
    shikoro(cv)
    fukigaeshi(cv)
    bowl(cv)
    head(cv)
    eye_bags(cv)
    for i, (x, y) in enumerate(EYES):
        eye(cv, x, y, i == 0, 1 if i == 0 else -1)
    tattoos(cv)
    cv.outline({"peau": SK[0], "or": GD[0], "vermillon": VM[0]}, default=OL)
    cv.subject = cv.opaque()
    return cv


# ---------------------------------------------------------------------------- vignette 36×36

V_EYES = ((12, 16), (24, 16))
V_MOUTH = [(5, 25), (8, 23), (13, 22), (18, 22), (23, 22), (28, 23), (31, 25)]


def v_mouth_y(x: float) -> float:
    for (x0, y0), (x1, y1) in zip(V_MOUTH, V_MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return 99.0


def v_eye(cv: Canvas, cx: int, cy: int, lit: bool, inner: int) -> None:
    """L'œil de la vignette, redessiné à sa taille : globe, paupière en pente, iris orange, pupille,
    éclat, et la crête au-dessus."""
    globe = circle(cx, cy, 4.4)
    for (x, y) in globe:
        ly = cy - 1.2 + 0.3 * (x - cx) * inner
        if y < ly - 0.5:
            c = SK[3] if lit else SK[2]
        elif y < ly + 0.5:
            c = OL
        elif y >= cy + 2:
            c = GD[2] if abs(x - cx) < 2 else VM[3]
        else:
            c = VM[3]
        cv.put(x, y, c, "œil")
    for (x, y) in border(globe):
        if y > cy - 1.2 + 0.3 * (x - cx) * inner:
            cv.put(x, y, SK[0], "œil")
    for x in range(cx - 1 + (inner > 0), cx + 2 + (inner > 0)):
        cv.put(x, cy + 1, OL, "œil")
    cv.put(cx - 2 if inner > 0 else cx - 3, cy, WHITE, "œil")
    for dx in range(-4, 5):                                  # la crête
        y = round(cy - 4.6 + 0.4 * dx * inner)
        cv.put(cx + dx, y, SK[0], "crête")
        cv.put(cx + dx, y - 1, SK[3] if lit and abs(dx) < 4 else SK[2], "crête")


def vignette() -> Canvas:
    """Gros plan sur la tête, redessiné à 36×36 : les mêmes formes que le portrait, à leur taille."""
    bg = Canvas(36, 36, "Vase 2")
    for (x, y) in polygon([(11, 0), (25, 0), (25, 36), (11, 36)]):   # la bannière du fond, à peine plus claire
        bg.put(x, y, "Vase 3")
    cv = Canvas(36, 36)
    # cornes
    left = polygon([(16, 9), (13, 9), (9, 4), (6, 0), (9, 0), (12, 4)])
    for m, lit in ((left, True), (mirror(left, 17.5), False)):
        cv.paint(m, GD[2] if lit else GD[1], OL, OL, "or")
    # corps : épaulières et cuirasse
    for m, lit in ((polygon([(0, 30), (8, 28), (10, 36), (0, 36)]), True),
                   (polygon([(36, 30), (28, 28), (26, 36), (36, 36)]), False)):
        cv.fill(m, lambda x, y, lit=lit: (GD[1] if (y - 29) % 4 == 0 else LQ[1] if lit else LQ[0]), "laque")
    do = polygon([(9, 29), (27, 29), (28, 36), (8, 36)])
    cv.paint(do, lambda x, y: VM[2] if x < 22 else VM[1], OL, OL, "vermillon")
    for x in range(8, 29):
        if (x, 30) in do:
            cv.put(x, 30, LQ[1], "laque")
            cv.put(x, 31, GD[1], "or")
    cv.stamp(sprite([".O.", "OLO", ".O."], {"O": GD[1], "L": GD[2]}, 17, 33), "or")
    # couvre-nuque
    nape = polygon([(8, 9), (28, 9), (36, 23), (0, 23)])
    cv.fill(nape, lambda x, y: (GD[1] if (y - 12) % 5 == 0 else LQ[1]), "laque")
    # rabats vermillon
    for side in (-1, 1):
        flap = polygon([(18 + side * 7, 6), (18 + side * 13, 6), (18 + side * 14, 12), (18 + side * 8, 11)])
        cv.paint(flap, VM[3] if side < 0 else VM[2], GD[1], GD[1], "vermillon")
    # bombe
    bowl_m = above_y(ellipse(18, 11, 11, 9), 11)
    cv.paint(bowl_m, lambda x, y: LQ[2] if x < 17 else LQ[1], OL, OL, "laque")
    for x in range(7, 30):
        if (x, 10) in bowl_m:
            cv.put(x, 10, GD[2] if x < 18 else GD[1], "or")
    for (x, y) in ((11, 7), (12, 6), (13, 5)):
        cv.put(x, y, LQ[2] if cv.get(x, y) else None, "laque")
    pad = circle(18, 6, 2.6)
    cv.paint(pad, lambda x, y: SK[3] if x + y < 24 else SK[2], GD[1], GD[1], "or")
    # tête
    m = ellipse(18, 20, 15, 6.5) | ellipse(18, 24, 12, 4.5) | circle(12, 16, 5.2) | circle(24, 16, 5.2)
    light = ellipse(15, 17, 9, 5)

    def skin(x: int, y: int) -> str:
        my = v_mouth_y(x)
        if y > my:
            return SK[2] if y <= my + 1 or x > 26 else SK[3]
        if (x, y) in light:
            return SK[3]
        return SK[1] if x < 7 or x > 28 else SK[2]

    cv.paint(m, skin, SK[0], OL, "peau")
    for x in range(V_MOUTH[0][0] + 1, V_MOUTH[-1][0]):
        cv.put(x, round(v_mouth_y(x)), OL if abs(x - 18) < 12 else SK[0], "peau")
    for p in ((16, 20), (20, 20)):
        cv.put(*p, SK[0], "peau")
    for i, (x, y) in enumerate(V_EYES):
        v_eye(cv, x, y, i == 0, 1 if i == 0 else -1)
    # le trait rouge sous chaque œil, qui file vers l'arrière en remontant
    for side, (cx, _) in zip((-1, 1), V_EYES):
        for k, y in ((-1, 21), (0, 21), (1, 21), (2, 21), (3, 20), (4, 20), (5, 19)):
            cv.put(cx + side * k, y, VM[2] if side < 0 else VM[1], "tatouage")
    cv.outline({"peau": SK[0], "or": OL, "vermillon": OL}, default=OL)
    out = bg.copy()
    out.paste(cv)
    out.subject = cv.opaque()
    return out
