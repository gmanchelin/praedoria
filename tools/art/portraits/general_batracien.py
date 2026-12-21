"""Tritus, Général Batracien : un vieux crapaud brun, général samouraï, campé dans un champ du marais.

Vu de trois quarts et en contre-plongée, il nous toise, une tige de bambou au coin de la bouche, la main
gauche sur le fourreau, le pouce sur la garde, prêt à dégainer. Peau brune parcourue de traits bordeaux,
armure de laque noire bordée d'or et lacée d'indigo. Derrière lui, un champ dégagé aux teintes du marais
et, dans la brume, une pagode. Direction de Gabriel du 21 décembre (T26).

Trois images : l'illustration 112×96 (la carte zoomée), le portrait 64×64 (l'écran d'avant-combat, un
cadrage serré de l'illustration) et la vignette 36×36 (la mini-carte, redessinée).
"""
from __future__ import annotations

import random

from px import (Canvas, Mask, border, capsule, circle, curve, ellipse, gradient_bands, polygon, rect, sprite,
                stroke)

PEUPLE = "batraciens"
W, H = 112, 96

# ---------------------------------------------------------------------------- couleurs

OL = "Contour 1"
SK = ("Brun 1", "Brun 2", "Brun 3", "Brun 4", "Brun 5", "Brun 6")   # peau : contour … reflet
BX = ("Bordeaux 1", "Bordeaux 2", "Bordeaux 3")                     # tatouages
LQ = ("Laque 1", "Laque 2", "Laque 3", "Laque 4")
GD = ("Or 1", "Or 3", "Or 5")
IN = ("Dendrobate 1", "Dendrobate 2")
SKY = ("Brume 1", "Brume 2")
FAR = ("Étoffe 3", "Étoffe 4", "Étoffe 5")                          # le lointain : collines, pagode
FIELD = ("Vase 2", "Vase 3", "Vase 4", "Vase 5")
GRASS = ("Roseau 2", "Roseau 3")

HORIZON = 64


# ---------------------------------------------------------------------------- le fond

def pagoda(cv: Canvas, x0: int, base: int) -> None:
    """Une pagode à trois toits, dans la brume : une silhouette claire, peu contrastée."""
    tiers = [(30, 9), (24, 8), (18, 7)]           # (largeur du toit, hauteur de l'étage)
    cx = x0 + 15
    y = base
    for (w, h) in tiers:
        body = rect(cx - w // 2 + 4, y - h, w - 8, h)
        cv.fill(body, FAR[1], "fond")
        for x in range(cx - w // 2 + 6, cx + w // 2 - 5, 3):      # les piliers
            for yy in range(y - h + 2, y):
                cv.put(x, yy, FAR[0], "fond")
        roof_y = y - h
        roof = polygon([(cx - w // 2 - 2, roof_y + 1), (cx - w // 2 + 3, roof_y - 1), (cx - 3, roof_y - 4),
                        (cx + 3, roof_y - 4), (cx + w // 2 - 3, roof_y - 1), (cx + w // 2 + 2, roof_y + 1),
                        (cx + w // 2, roof_y + 2), (cx - w // 2, roof_y + 2)])
        cv.fill(roof, FAR[0], "fond")
        for (x, yy) in border(roof):
            if (x, yy - 1) not in roof:
                cv.put(x, yy, FAR[2], "fond")                      # l'arête du toit, éclairée
        y = roof_y - 4
    for yy in range(y - 9, y + 1):                                 # la flèche et ses anneaux
        cv.put(cx, yy, FAR[0], "fond")
        if yy % 2 == 0 and yy > y - 7:
            cv.put(cx - 1, yy, FAR[0], "fond")
            cv.put(cx + 1, yy, FAR[0], "fond")


def background() -> Canvas:
    bg = Canvas(W, H, SKY[0])
    gradient_bands(bg, rect(0, 0, W, HORIZON), [FAR[2], SKY[0], SKY[1]], 0, HORIZON, dither=0)   # aplats d'estampe
    rng = random.Random(7)
    # collines et lisière lointaines
    hills = {(x, y) for x in range(W) for y in range(H)
             if y >= HORIZON - 5 - 3 * abs(((x + 20) % 56) / 28 - 1) ** 2}
    bg.fill(hills, FAR[2], "fond")
    pagoda(bg, 6, HORIZON)
    trees: Mask = set()
    for x0 in range(36, W, 9):
        trees |= ellipse(x0 + rng.randint(-2, 2), HORIZON - 2, 6, 3 + rng.random() * 2)
    bg.fill({p for p in trees if p[1] <= HORIZON}, FAR[1], "fond")
    # le champ : des bandes de plus en plus sombres vers nous, une flaque qui reflète le ciel
    gradient_bands(bg, rect(0, HORIZON, W, H - HORIZON), [FIELD[3], FIELD[2], FIELD[1]], HORIZON, H, dither=0)
    puddle = ellipse(20, HORIZON + 7, 16, 1.6) | ellipse(44, HORIZON + 11, 10, 1.2)
    bg.fill(puddle, SKY[0], "fond")
    # touffes d'herbe couchées par le vent (vers la droite)
    for _ in range(26):
        x = rng.randint(0, W - 1)
        y = rng.randint(HORIZON + 4, H - 1)
        h = 2 + (y - HORIZON) // 7
        for k in range(h):
            bg.put(x + k // 2, y - k, GRASS[1] if y < HORIZON + 16 else GRASS[0], "fond")
    return bg


# ---------------------------------------------------------------------------- le personnage

def lit3(x: float, y: float, cx: float, cy: float, rx: float, ry: float) -> int:
    """La lumière vient du haut à gauche : 2 = éclairé, 1 = ton moyen, 0 = ombre. Les limites sont des
    ellipses décalées vers la lumière : elles suivent la rondeur de la forme (centre (cx, cy))."""
    lx, ly = (x - (cx - 0.38 * rx)) / (0.72 * rx), (y - (cy - 0.42 * ry)) / (0.66 * ry)
    if lx * lx + ly * ly < 1:
        return 2
    mx, my = (x - (cx - 0.14 * rx)) / (1.02 * rx), (y - (cy - 0.16 * ry)) / (1.0 * ry)
    return 1 if mx * mx + my * my < 1 else 0


def skin_tone(level: int) -> str:
    return (SK[2], SK[3], SK[4])[level]


# -- la tête

CRANIUM = (70, 21, 17, 10)
SNOUT = (81, 24, 10, 7)
JAW = (70, 30, 16, 6)
NEAR_EYE = (62, 14)
FAR_EYE = (80, 12)
GLAND = (54, 22, 6, 5)
MOUTH = [(55, 30), (59, 29), (66, 28), (74, 27), (82, 26), (88, 24), (91, 23)]


def mouth_y(x: float) -> float:
    for (x0, y0), (x1, y1) in zip(MOUTH, MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return -99.0 if x > MOUTH[-1][0] else 99.0


def head_mask() -> Mask:
    m = ellipse(*CRANIUM) | ellipse(*SNOUT) | ellipse(*JAW) | ellipse(*GLAND)
    m |= circle(NEAR_EYE[0], NEAR_EYE[1], 7.2) | circle(FAR_EYE[0], FAR_EYE[1], 5.6)
    return m


def head(cv: Canvas) -> None:
    m = head_mask()

    def tone(x: int, y: int) -> str:
        if y > mouth_y(x):                                   # la gorge, vue d'en dessous
            if y <= mouth_y(x) + 1.5:
                return SK[2]                                 # l'ombre de la mâchoire du haut
            return SK[4] if x < 66 else SK[3]
        if (x, y) in ellipse(*SNOUT) and x > 80:
            return skin_tone(lit3(x, y, *SNOUT))
        return skin_tone(lit3(x, y, 70, 19, 19, 13))

    cv.paint(m, tone, SK[0], SK[0], "peau")
    for x in range(MOUTH[0][0], MOUTH[-1][0] + 1):          # la bouche, ferme
        y = round(mouth_y(x))
        cv.put(x, y, OL if 58 < x < 86 else SK[0], "peau")
        if x < 84:
            cv.put(x, y - 1, SK[2], "peau")                  # l'ombre de la lèvre du haut
    for (x, y) in ((56, 31), (57, 32)):                      # le pli au coin de la bouche
        cv.put(x, y, SK[1], "peau")
    cv.put(88, 22, SK[1], "peau")                            # la narine


def eye(cv: Canvas, cx: int, cy: int, r: float, near: bool) -> None:
    """Œil plissé qui nous toise : la paupière lourde, en pente vers le milieu du visage (à droite pour
    l'œil proche, à gauche pour l'œil lointain) ; le bas plissé ; iris d'or, pupille horizontale basse (il
    regarde vers nous, en bas) ; la crête osseuse au-dessus, qui suit la paupière."""
    slope = 0.55 if near else -0.45
    globe = circle(cx, cy, r)
    lid = lambda x: cy - 2.0 + slope * (x - cx)              # noqa: E731
    low = cy + r - 1.6                                       # le bas de l'œil, plissé
    for (x, y) in globe:
        if y < lid(x) - 0.5:
            c = (SK[4] if x < cx else SK[3]) if near else SK[3]
        elif y < lid(x) + 0.5:
            c = SK[0]
        elif y > low + 0.5:
            c = SK[3] if near else SK[2]                     # la paupière du bas
        elif y > low - 0.5:
            c = SK[0]
        elif y < lid(x) + 1.5:
            c = GD[1]                                        # l'ombre de la paupière
        else:
            c = GD[2]
        cv.put(x, y, c, "œil")
    for (x, y) in border(globe):
        cv.put(x, y, SK[0], "œil")
    w = 4 if near else 3
    py = round(low - 1)
    for x in range(cx - 1, cx - 1 + w):
        if cv.get(x, py) in (GD[1], GD[2]):
            cv.put(x, py, OL, "œil")
        if near and cv.get(x, py - 1) in (GD[1], GD[2]):
            cv.put(x, py - 1, OL, "œil")
    gx = cx - 2
    if cv.get(gx, py - 1) in (GD[1], GD[2]):
        cv.put(gx, py - 1, "Gris 11", "œil")
    for dx in range(-round(r) - 1, round(r) + 2):           # la crête, sur la peau seulement
        y = round(lid(cx + dx) - r * 0.6 - 0.4)
        if cv.tag(cx + dx, y) in ("peau", "œil") and cv.get(cx + dx, y - 1) is not None:
            cv.put(cx + dx, y, SK[1], "crête")
            cv.put(cx + dx, y - 1, SK[5] if near and dx < 1 else SK[4], "crête")


def warts(cv: Canvas) -> None:
    """Les verrues du crapaud, sur le crâne et la glande : un pixel clair, son ombre en bas à droite."""
    for (x, y) in ((52, 19), (55, 17), (51, 23), (56, 25), (58, 21), (69, 8), (72, 10), (75, 17),
                   (70, 16), (66, 22), (78, 20), (84, 17)):
        c = cv.get(x, y)
        if cv.tag(x, y) != "peau" or c not in SK[2:5]:
            continue
        cv.put(x, y, SK[SK.index(c) + 1], "peau")
        below = cv.get(x + 1, y + 1)
        if cv.tag(x + 1, y + 1) == "peau" and below in SK[3:]:
            cv.put(x + 1, y + 1, SK[SK.index(below) - 1], "peau")


def bamboo(cv: Canvas) -> None:
    """La tige de bambou au coin de la bouche, qui pointe vers l'arrière en remontant."""
    stem = stroke(curve([(58, 29), (52, 27), (45, 24)]), 1.6)
    cv.fill(stem, "Roseau 3", "bambou")
    for (x, y) in stem:
        if (x, y - 1) not in stem:
            cv.put(x, y, "Roseau 4", "bambou")
    for (x, y) in ((51, 26), (51, 27), (52, 27)):           # un nœud du bambou
        cv.put(x, y, "Vase 2", "bambou")


# -- le corps

TORSO = [(50, 38), (60, 34), (86, 34), (97, 38), (101, 48), (103, 60), (100, 72), (96, 79), (52, 79),
         (49, 62), (48, 48)]


def torso(cv: Canvas) -> None:
    """La cuirasse (dō) de laque noire, bombée vers l'avant par le ventre, bordée d'or, au nénuphar d'or.
    Sur la laque, un reflet en croissant qui suit le ventre, et un trait d'éclat dedans."""
    m = polygon(TORSO)
    belly = (80, 60, 23, 22)

    def tone(x: int, y: int) -> str:
        level = lit3(x, y, *belly)
        return (LQ[0], LQ[1], LQ[2])[level]

    cv.paint(m, tone, OL, OL, "laque")
    for (x, y) in m:                                         # l'éclat : l'arc du haut-gauche du ventre
        d = ((x - 78) / 22) ** 2 + ((y - 60) / 21) ** 2
        if 0.80 < d < 0.86 and x < 80 and y < 64 and (x, y) not in border(m):
            cv.put(x, y, LQ[3], "laque")
    for x in range(51, 97):                                  # le bord d'or du haut
        for y in (36, 37):
            if (x, y) in m and (x, y) not in border(m) and (x, y - 1) in m:
                cv.put(x, y, (GD[2] if y == 36 else GD[1]) if x < 78 else GD[0], "or")
    for (x, y) in m:                                         # les plaques du bas, lacées
        if y >= 64 and (x, y) not in border(m):
            row = (y - 64) % 4
            if row == 0:
                cv.put(x, y, GD[1] if x < 70 else GD[0] if x < 92 else LQ[1], "or")
            elif row == 2 and x % 4 == 0:
                cv.put(x, y, IN[1] if x < 80 else IN[0], "laque")
    mon = circle(86, 51, 4.2)
    cv.paint(mon, lambda x, y: GD[2] if x + y < 135 else GD[1], GD[0], GD[0], "or")
    for (x, y) in ((86, 51), (87, 50), (88, 49)):
        cv.put(x, y, GD[0], "or")


def obi(cv: Canvas) -> None:
    """La ceinture bordeaux, où passe le fourreau ; ses deux pans, noués dans le dos, flottent au vent."""
    for pts, wdt in (([(53, 79), (45, 77), (38, 80), (30, 77)], 4.2), ([(53, 81), (46, 84), (40, 87), (33, 88)], 3.6)):
        tail = stroke(curve(pts), wdt)
        cv.paint(tail, lambda x, y: BX[2] if y < 80 else BX[1], OL, OL, "ceinture")
    m = polygon([(50, 77), (98, 76), (99, 82), (50, 83)])
    cv.paint(m, lambda x, y: BX[2] if y == 77 or (y == 78 and x < 80) else BX[1] if x < 84 else BX[0],
             OL, OL, "ceinture")


def kusazuri(cv: Canvas) -> None:
    """La jupe de plaques, évasée vers nous : des pans jointifs de laque bordés d'or, lacés d'indigo,
    séparés par un trait sombre."""
    m = polygon([(48, 82), (101, 81), (110, 96), (38, 96)])
    seams = [((61, 82), (57, 96)), ((76, 82), (76, 96)), ((91, 82), (95, 96))]
    seam_px: Mask = set()
    for a, b in seams:
        seam_px |= set(curve([a, b]))

    def tone(x: int, y: int) -> str:
        if (x, y) in seam_px:
            return OL
        row = (y - 82) % 5
        lit = x < 72
        if row == 0:
            return GD[1] if lit else GD[0]
        if row in (2, 3) and x % 3 == 0:
            return IN[1] if lit else IN[0]
        return LQ[2] if lit and row == 1 else LQ[1] if x < 86 else LQ[0]

    cv.paint(m, tone, OL, OL, "laque")


def sode(cv: Canvas) -> None:
    """L'épaulière proche, lacée d'indigo, qui pend du côté gauche ; l'autre dépasse à peine à droite."""
    near = polygon([(40, 38), (57, 35), (60, 56), (44, 60)])
    far = polygon([(95, 37), (105, 41), (104, 51), (99, 49)])
    for m, lit in ((far, False), (near, True)):
        for (x, y) in m:
            row = (y - 38 - (x - 40) // 4) % 5
            if (x, y) in border(m):
                c = OL
            elif row == 0:
                c = GD[1] if lit else GD[0]
            elif row in (2, 3) and x % 3 == 1:
                c = IN[1] if lit else IN[0]
            else:
                c = LQ[2] if lit and row == 1 else LQ[1] if lit else LQ[0]
            cv.put(x, y, c, "laque")


def near_arm(cv: Canvas) -> None:
    """Le bras proche, coude écarté, le poing sur la hanche : la peau tatouée de traits bordeaux."""
    upper = capsule((50, 55), (40, 69), 4.6)
    fore = capsule((40, 69), (53, 78), 4.2)
    fist = ellipse(55, 78, 5, 4.5)
    for m, c in ((upper, (44, 60)), (fore, (45, 72)), (fist, (54, 76))):
        cv.paint(m, lambda x, y, c=c: skin_tone(lit3(x, y, c[0], c[1], 6, 6)), SK[0], SK[0], "peau")
    for (x, y) in ((55, 80), (57, 79), (58, 77)):            # les jointures du poing
        cv.put(x, y, SK[1], "peau")


def far_arm(cv: Canvas) -> None:
    """Le bras lointain sort de derrière le ventre et descend vers le fourreau : une manche indigo, une
    plaque d'avant-bras en laque bordée d'or."""
    sleeve = capsule((102, 58), (97, 72), 4.2)
    cv.paint(sleeve, lambda x, y: IN[1] if x < 100 else IN[0], OL, OL, "manche")
    plate = capsule((100, 63), (96, 74), 2.6)
    cv.paint(plate, lambda x, y: LQ[2] if x < 98 else LQ[1], GD[0], GD[0], "laque")


TSUKA = [(97, 75), (109, 67)]


def katana(cv: Canvas) -> None:
    """Le katana dans la ceinture : la poignée tressée qui pointe vers l'avant, la garde d'or ; la main
    gauche serre le fourreau juste sous la garde, le pouce posé dessus, prête à dégainer."""
    saya = stroke([(95, 77), (86, 81)], 3.4)
    cv.paint(saya, lambda x, y: LQ[2] if y + x // 4 < 101 else LQ[1], OL, OL, "laque")
    tsuka = stroke(TSUKA, 3.6)
    edge = border(tsuka)

    def wrap(x: int, y: int) -> str:
        return "Gris 11" if (x + y) % 3 != 0 and (x - y) % 3 != 0 else LQ[0]

    cv.paint(tsuka, wrap, OL, OL, "katana")
    for (x, y) in ((109, 66), (110, 66), (110, 67), (109, 67), (110, 68)):   # le pommeau d'or
        cv.put(x, y, GD[1], "or")
    tsuba = ellipse(96, 76, 1.6, 3.6)
    cv.paint(tsuba, lambda x, y: GD[2] if y < 76 else GD[1], GD[0], GD[0], "or")
    hand = [
        "..oooo...",
        ".oMLLMo..",
        "oMLLLMMo.",
        "oMMMMMDo.",
        "oDMdMdDo.",
        ".oDdDdo..",
        "..oooo...",
    ]
    keys = {"o": SK[0], "L": SK[4], "M": SK[3], "D": SK[2], "d": SK[1]}
    cv.stamp(sprite(hand, keys, 87, 77), "peau")
    for (x, y) in ((93, 76), (94, 75), (93, 77)):            # le pouce sur la garde
        cv.put(x, y, SK[4], "peau")
    cv.put(95, 75, SK[0], "peau")


TATTOO_PATHS = [
    [(55, 18), (53, 20), (52, 23)],                          # deux rayures sur la nuque, derrière l'œil,
    [(59, 19), (57, 22), (56, 25)],                          # qui suivent l'arrondi de la tête
    [(48, 57), (44, 60), (42, 64)],                          # le bras, en anneaux souples
    [(50, 62), (46, 66), (44, 70)],
    [(42, 73), (45, 75), (48, 75)],
]


def tattoos(cv: Canvas) -> None:
    """Les traits bordeaux de la peau, épais de deux pixels : sur le crâne, la glande, et le bras."""
    for pts in TATTOO_PATHS:
        for (x, y) in stroke(curve(pts), 1.8):
            c = cv.get(x, y)
            if cv.tag(x, y) in ("peau", "crête") and c not in (SK[0], SK[1]):
                cv.put(x, y, BX[2] if c in (SK[4], SK[5]) else BX[1], "tatouage")


def figure() -> Canvas:
    """Tritus seul, sur un fond transparent."""
    fg = Canvas(W, H)
    kusazuri(fg)
    torso(fg)
    obi(fg)
    sode(fg)
    near_arm(fg)
    far_arm(fg)
    head(fg)
    warts(fg)
    eye(fg, NEAR_EYE[0], NEAR_EYE[1], 5.4, True)
    eye(fg, FAR_EYE[0], FAR_EYE[1], 4.2, False)
    katana(fg)
    tattoos(fg)
    bamboo(fg)
    fg.outline({"peau": SK[0], "bambou": "Vase 2", "katana": OL}, default=OL)
    return fg


def illustration() -> Canvas:
    fg = figure()
    out = background()
    out.paste(fg)
    out.subject = fg.opaque()
    return out


def portrait() -> Canvas:
    """Le cadrage serré de l'écran d'avant-combat : 64×64, pris dans l'illustration (la tête, l'épaule
    et le poing sur la hanche). Un recadrage, jamais une réduction."""
    fig = figure()
    out = Canvas(64, 64)
    for y in range(64):
        for x in range(64):
            c = fig.get(x + 40, y + 2)
            if c is not None:
                out.put(x, y, c, fig.tag(x + 40, y + 2))
    out.subject = out.opaque()
    return out


# ---------------------------------------------------------------------------- vignette 36×36

def vignette() -> Canvas:
    """Gros plan redessiné à 36×36 (16 couleurs) : la tête de trois quarts qui nous toise d'en haut, la
    gorge claire vue d'en dessous, la tige de bambou, un trait bordeaux, le col de l'armure. La carte d'un
    commandant n'a ni coût ni PV : ses coins restent libres."""
    bg = Canvas(36, 36, SKY[0])
    cv = Canvas(36, 36)
    # le col de l'armure et l'épaulière proche
    collar = polygon([(5, 27), (33, 25), (36, 29), (36, 36), (2, 36)])
    cv.paint(collar, lambda x, y: LQ[1] if x < 18 else LQ[0], OL, OL, "laque")
    for x in range(3, 36):
        y = 27 - (x - 5) // 14
        if (x, y) in collar and (x, y) not in border(collar):
            cv.put(x, y, GD[1], "or")
    sode_m = polygon([(0, 27), (8, 26), (10, 36), (0, 36)])
    cv.paint(sode_m, lambda x, y: GD[1] if (y - 27) % 4 == 0 else LQ[1], OL, OL, "laque")
    # la tête : crâne, museau, mâchoire, glande, les bosses des yeux
    m = (ellipse(18, 14, 13, 7.5) | ellipse(26, 16, 7.5, 5.5) | ellipse(18, 21, 12, 4.5) | ellipse(6, 15, 4.5, 4)
         | circle(12, 9, 5.6) | circle(25, 8, 4.4))
    mouth = [(5, 22), (9, 21), (15, 20), (21, 19), (27, 18), (31, 16), (33, 15)]

    def my(x: float) -> float:
        for (x0, y0), (x1, y1) in zip(mouth, mouth[1:]):
            if x0 <= x <= x1:
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        return -99.0 if x > mouth[-1][0] else 99.0

    def tone(x: int, y: int) -> str:
        if y > my(x):                                        # la gorge, claire, vue d'en dessous
            return SK[4] if x < 16 else SK[3]
        return skin_tone(lit3(x, y, 18, 12, 15, 10))

    cv.paint(m, tone, SK[0], SK[0], "peau")
    for x in range(mouth[0][0], mouth[-1][0] + 1):
        y = round(my(x))
        cv.put(x, y, OL if 7 < x < 30 else SK[0], "peau")
        if x < 29 and cv.get(x, y - 1) in SK[3:]:
            cv.put(x, y - 1, SK[2], "peau")
    cv.put(31, 13, SK[1], "peau")                            # la narine
    eye(cv, 12, 9, 4.4, True)
    eye(cv, 25, 8, 3.5, False)
    for (x, y) in ((5, 12), (5, 13), (4, 14), (4, 15),             # les deux rayures bordeaux de la nuque,
                   (8, 12), (8, 13), (7, 14), (7, 15), (7, 16)):    # posées à la main : à cette taille, un pixel
        if cv.tag(x, y) in ("peau", "crête") and cv.get(x, y) not in (SK[0], SK[1]):
            cv.put(x, y, BX[1], "tatouage")
    stem = stroke(curve([(8, 21), (4, 19), (0, 16)]), 2.0)  # la tige de bambou, au coin de la bouche
    cv.fill(stem, "Roseau 3", "bambou")
    for (x, y) in stem:
        if (x, y - 1) not in stem:
            cv.put(x, y, "Roseau 4", "bambou")
    cv.outline({"peau": SK[0], "bambou": SK[0]}, default=OL)
    out = bg.copy()
    out.paste(cv)
    out.subject = cv.opaque()
    return out
