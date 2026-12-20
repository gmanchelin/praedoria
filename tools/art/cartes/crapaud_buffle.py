"""Hoplite Crapaud-Buffle : un énorme crapaud-buffle d'infanterie lourde, tourné vers la droite, dans
l'eau du marais. Casque à nasal, brigandine de cuir rivetée, grand bouclier rond peint d'un nénuphar,
lance tenue droite. Il provoque l'ennemi (on doit l'attaquer en priorité) : il campe, il défie.
"""
from __future__ import annotations

from px import (BELLY, CLOTH, IRON, SKIN, WOOD, Canvas, Cylinder, Ellipsoids, Ramp, band, border, capsule,
                compose, curve, despeckle, ellipse, line, polygon, sprite)
import kit

PEUPLE = "batraciens"
W, H = 112, 96
HORIZON = 58
WATER_Y = 88                                   # surface de l'eau, devant les pieds

OL = "Contour 2"
S0, S1, S2, S3, S4, S5 = SKIN
T1, T2, T3 = BELLY
I0, I1, I2, I3, I4, I5 = IRON
B0, B1, B2, B3, B4 = WOOD
C0, C1, C2, C3, C4 = CLOTH
E0, E1, E2 = "Or 1", "Or 3", "Or 5"
GLINT = I5
SKIN_ALL = Ramp([S0, S1, S2, S3, S4, S5])

HEAD = [(56, 30, 24, 14), (72, 35, 12, 9), (56, 44.5, 21, 6.5)]
MOUTH = [(34, 40), (42, 42.2), (52, 43.2), (62, 43), (72, 41.4), (80, 38.6), (85, 35.5)]
BODY = [(48, 67, 26, 21), (58, 71, 18, 15)]
SHIELD = (85, 64, 19, 24)
SPEAR = ((15, 100), (23, 4))


def mouth_y(x: float) -> float | None:
    for (x0, y0), (x1, y1) in zip(MOUTH, MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return None


def skin_shade(form: Ellipsoids, thresholds: tuple[float, ...] = (0.08, 0.36, 0.64, 0.88)):
    tones = [S1, S2, S3, S4, S5][:len(thresholds) + 1]
    return lambda x, y: band(form.lit(x, y), tones, list(thresholds))


def warts(cv: Canvas, spots: list[tuple[int, int]]) -> None:
    """Pustules : point clair en haut à gauche, ombre en bas à droite (comme chez Tritus)."""
    for (x, y) in spots:
        c = cv.get(x, y)
        if c in SKIN_ALL and c != S0:
            cv.put(x, y, SKIN_ALL.shift(c, 1))
            cv.put(x + 1, y, c)
            cv.put(x, y + 1, SKIN_ALL.shift(c, -1))
            cv.put(x + 1, y + 1, SKIN_ALL.shift(c, -2))


# ============================================================================ grande illustration

def draw_legs(fg: Canvas) -> None:
    """Cuisses massives repliées, pied palmé qui s'étale dans l'eau."""
    far = (68, 86, 10, 6)
    ff = Ellipsoids([far], bulge=0.2)
    fg.paint({p for p in ellipse(*far) if p[1] < WATER_Y}, skin_shade(ff, (0.2, 0.6)), S0, S0, tag="peau")
    near = (33, 82, 13, 8)
    nf = Ellipsoids([near], bulge=0.2)
    fg.paint({p for p in ellipse(*near) if p[1] < WATER_Y}, skin_shade(nf, (0.15, 0.5, 0.82)), S0, S0, tag="peau")
    # pied : trois orteils ronds posés sur l'eau, palmure plus sombre
    fg.stamp(sprite([
        "...........OOO....",
        "....OOOO..O344O...",
        "..OO3444OO34442O..",
        ".O3444432222222OO.",
        "O344222111111222O.",
        "O2221111111111112O",
        ".OOOOOOOOOOOOOOOO.",
    ], {"O": S0, "4": S4, "3": S3, "2": S2, "1": S1}, 22, 83), "peau")


def draw_body(fg: Canvas) -> None:
    """Torse rond sous une brigandine de cuir rivetée, ceinture, jupe de gambison."""
    form = Ellipsoids(BODY, bulge=0.2)
    body = {p for p in form.mask() if p[1] < WATER_Y - 4}
    fg.paint(body, lambda x, y: band(form.lit(x, y), [B1, B2, B3, B4], [0.1, 0.45, 0.8]), B0, B0, tag="cuir")
    inner = body - border(body)
    # lames de la brigandine : un liseré sombre tous les 5 pixels, qui suit le ventre
    for (x, y) in inner:
        yy = y - 0.004 * (x - 50) ** 2
        if round(yy) % 5 == 0:
            fg.put(x, y, WOOD.shift(fg.get(x, y), -1))
        elif round(yy) % 5 == 2 and x % 4 == (round(yy) // 5) % 2 * 2:
            v = form.lit(x, y)
            fg.put(x, y, I3 if v > 0.55 else I2)                             # rivets
    # jupe de gambison sous la ceinture
    skirt = {(x, y) for (x, y) in body if y >= 78 + (x - 48) * 0.05}
    fg.fill(skirt, lambda x, y: band(form.lit(x, y), [C1, C2, C3], [0.2, 0.6]), "jupe")
    for (x, y) in skirt:
        if x % 5 == 0 and (x, y) not in border(body):
            fg.put(x, y, C1)
    for (x, y) in border(body) & skirt:
        fg.put(x, y, C0)
    belt = {(x, y) for (x, y) in body if 75 + (x - 48) * 0.05 <= y < 78 + (x - 48) * 0.05}
    fg.fill(belt, lambda x, y: B1 if y >= 77 + (x - 48) * 0.05 else B2, "ceinture")
    for (x, y) in belt & border(body):
        fg.put(x, y, B0)
    fg.stamp(sprite(["OOOO", "O44O", "OOOO"], {"O": I1, "4": I4}, 41, 75), "boucle")


def draw_head(fg: Canvas) -> None:
    form = Ellipsoids(HEAD)
    head = form.mask()

    def tone(x: int, y: int) -> str:
        v = form.lit(x, y)
        m = mouth_y(x)
        if m is not None and y > round(m):
            return band(v, [T1, T2], [0.4])
        return band(v, [S1, S2, S3, S4, S5], [0.08, 0.36, 0.64, 0.88])

    fg.paint(head, tone, S0, S0, tag="peau")
    despeckle(fg, head - border(head), keep=(S0,))
    # bouche immense : trait sombre, lèvre éclairée, commissure qui tombe (l'air buté)
    for x in range(33, 87):
        m = mouth_y(x)
        if m is None:
            continue
        y = round(m)
        if (x, y) in head:
            fg.put(x, y, S0)
            if (x, y - 1) in head and fg.get(x, y - 1) in SKIN_ALL and 40 < x < 82:
                fg.put(x, y - 1, SKIN_ALL.shift(fg.get(x, y - 1), -1))       # ombre de la lèvre
            if (x, y + 1) in head and fg.get(x, y + 1) == T1:
                fg.put(x, y + 1, T2)
    for (x, y) in ((34, 41), (35, 42), (34, 39), (35, 38)):                 # commissure qui tombe
        fg.put(x, y, S0)
    # gorge : un pli
    for (x, y) in curve([(42, 46.5), (52, 47.8), (62, 47.2)]):
        if fg.get(x, y) in BELLY:
            fg.put(x, y, T1 if fg.get(x, y) == T2 else S2)
    # glande parotoïde énorme derrière l'œil, pores sombres
    paro_e = (38, 33, 7, 4.5)
    pf = Ellipsoids([paro_e], bulge=0.1)
    paro = ellipse(*paro_e)
    fg.fill(paro, lambda x, y: band(pf.lit(x, y), [S2, S3, S4], [0.3, 0.72]))
    for (x, y) in border(paro):
        if y >= 33:
            fg.put(x, y, S1)
    for (x, y) in ((35, 32), (39, 34), (41, 32)):
        fg.put(x, y, S1)
    # narines
    for (x, y) in ((80, 31), (81, 31), (84, 32)):
        fg.put(x, y, S0)
    warts(fg, [(30, 37), (46, 37), (53, 38), (60, 37), (66, 39), (72, 34), (76, 35), (34, 41), (48, 40),
               (42, 38), (57, 34), (29, 31), (70, 30)])


def draw_eyes(fg: Canvas) -> None:
    """Grands yeux ambrés, paupière lourde : le regard du vétéran qui ne reculera pas."""
    kit.frog_eye(fg, 43, 22, "grand", SKIN, (E0, E1, E2), OL, GLINT)
    kit.frog_eye(fg, 65, 22, "petit", SKIN, (E0, E1, E2), OL, GLINT)


def draw_helm(fg: Canvas) -> None:
    """Casque rond à nasal, bandeau riveté, cabossé par les batailles."""
    rim_y = lambda x: 23.0 + (x - 56) * 0.02
    dome_e = (55, 21, 21, 13)
    dome = {(x, y) for (x, y) in ellipse(*dome_e) if y + 0.5 < rim_y(x)}
    df = Ellipsoids([dome_e, (55, 17, 15, 11)], bulge=0.05)
    fg.paint(dome, lambda x, y: band(df.lit(x, y), [I0, I1, I2, I3], [0.3, 0.66, 0.9]), OL, OL, tag="casque")
    for (x, y) in dome:                                             # bandeau
        if rim_y(x) - 4 <= y + 0.5 < rim_y(x) - 1 and (x, y) not in border(dome):
            top = y + 0.5 < rim_y(x) - 3
            fg.put(x, y, (I3 if top else I1) if x < 56 else (I2 if top else I0), "casque")
    for rx in range(38, 76, 6):
        ys = [y for (x, y) in dome if x == rx]
        if ys:
            fg.put(rx, max(ys) - 2, I4 if rx < 56 else I3)
            fg.put(rx, max(ys) - 1, I0)
    nasal = polygon([(60, 20), (64, 20), (63.5, 32), (62, 34), (60.5, 32)])
    fg.paint(nasal, lambda x, y: I3 if x < 62 else I1, OL, OL, tag="casque")
    fg.put(61, 22, I4)
    for (x, y) in ((43, 12), (44, 11), (45, 10), (46, 10), (42, 13)):   # éclat
        fg.put(x, y, I4)
    for (x, y) in ((58, 13), (59, 13), (60, 14)):                     # bosse
        fg.put(x, y, I0)
    fg.put(58, 12, I3)


def draw_shield(fg: Canvas) -> None:
    """Grand bouclier rond peint (nénuphar sur fond d'eau), bord et umbo de fer, peinture écaillée."""
    cx, cy, rx, ry = SHIELD
    disc = ellipse(cx, cy, rx, ry)
    sf = Ellipsoids([SHIELD], bulge=0.9)
    fg.paint(disc, lambda x, y: band(sf.lit(x, y), [C1, C2, C3], [0.45, 0.72]), OL, OL, tag="bouclier")
    pad = ellipse(cx - 1, cy + 1, rx * 0.6, ry * 0.6)
    pad -= polygon([(cx - 1, cy + 1), (cx + rx, cy - ry * 0.25), (cx + rx, cy + ry * 0.1)])
    fg.fill(pad, lambda x, y: band(sf.lit(x, y), [S2, S3, S4], [0.45, 0.72]), "bouclier")
    for (x, y) in border(pad):
        fg.put(x, y, S1)
    for (ex, ey) in ((cx - 8, cy - 10), (cx - 11, cy + 2), (cx - 6, cy + 12), (cx + 4, cy + 12)):
        for (x, y) in line((round(cx - 1), round(cy + 1)), (round(ex), round(ey))):
            if (x, y) in pad and (x, y) not in border(pad):
                fg.put(x, y, S2 if fg.get(x, y) != S2 else S1)
    inner = ellipse(cx, cy, rx - 2.2, ry - 2.4)
    rim = disc - inner
    rf = Ellipsoids([SHIELD], bulge=0.3)
    fg.fill(rim, lambda x, y: band(rf.lit(x, y), [I1, I2, I3, I4], [0.2, 0.55, 0.85]), "bouclier")
    for (x, y) in border(disc):
        fg.put(x, y, OL)
    for (x, y) in border(inner):
        if (x, y) not in border(disc):
            fg.put(x, y, I0)
    for (a, b) in ((-13, -15), (-17, 1), (-12, 16), (2, 22), (3, -22), (15, -9), (14, 12)):
        fg.put(round(cx + a), round(cy + b), I4 if a < 0 else I3)
    boss_e = (cx - 1, cy + 1, 4.5, 5.5)
    bf = Ellipsoids([boss_e], bulge=0.0)
    fg.paint(ellipse(*boss_e), lambda x, y: band(bf.lit(x, y), [I1, I2, I3, I5], [0.1, 0.5, 0.88]), OL, OL,
             tag="bouclier")
    for (x, y) in ((73, 51), (74, 51), (75, 52), (93, 77), (94, 77), (72, 71)):
        if fg.get(x, y) in (C1, C2, C3):
            fg.put(x, y, B3)                                          # le bois sous la peinture


def draw_spear_and_arm(fg: Canvas) -> None:
    """Lance droite, fer en feuille ; bras proche avec épaulière, main qui serre la hampe."""
    p0, p1 = SPEAR
    sh = Cylinder(p0, p1, 1.0)
    fg.paint(capsule(p0, p1, 1.0), lambda x, y: band(sh.lit(x, y), [B2, B3, B4], [0.1, 0.6]), B0, B0, tag="hampe")
    tip = polygon([(23.5, -2), (26.6, 5), (26, 10), (23.5, 13.5), (21, 10), (20.6, 5)])
    fg.paint(tip, lambda x, y: I4 if x < 23.5 else I2, OL, OL, tag="fer")
    for (x, y) in line((23, 0), (23, 11)):
        fg.put(x, y, I5 if y < 6 else I3)
    fg.stamp(sprite(["OOOO", "O33O", "OOOO"], {"O": B0, "3": B3}, 21, 13), "hampe")
    # bras : de l'épaule à la main, gros et court
    arm = capsule((36, 54), (22, 62), 6.0, 5.0)
    af = Cylinder((36, 54), (22, 62), 5.5)
    fg.paint(arm, lambda x, y: band(af.lit(x, y), [S1, S2, S3, S4], [0.05, 0.42, 0.8]), S0, S0, tag="peau")
    warts(fg, [(30, 55), (26, 60), (33, 59)])
    pe = (37, 51, 11, 7)
    pm = {p for p in ellipse(*pe) if p[1] + 0.5 < 55}
    pf = Ellipsoids([pe], bulge=0.15)
    fg.paint(pm, lambda x, y: band(pf.lit(x, y), [I1, I2, I3, I4], [0.1, 0.48, 0.82]), OL, OL, tag="épaulière")
    lame = {p for p in ellipse(36, 56, 10, 4.5) if p[1] + 0.5 >= 55 and p[1] < 59} - pm
    lf = Ellipsoids([(36, 56, 10, 4.5)], bulge=0.15)
    fg.paint(lame, lambda x, y: band(lf.lit(x, y), [I0, I1, I2], [0.1, 0.6]), OL, OL, tag="épaulière")
    for (x, y) in ((30, 47), (31, 46), (32, 45), (33, 45)):
        fg.put(x, y, I5)
    for (x, y) in ((29, 52), (37, 49), (45, 52)):
        fg.put(x, y, I4)
        fg.put(x, y + 1, I0)
    # main : quatre doigts ronds enroulés autour de la hampe
    fg.stamp(sprite([
        ".OOOO.",
        "O3443O",
        "O2332O",
        "OO22OO",
        "O3443O",
        "O2332O",
        "OO22OO",
        "O3443O",
        "O2332O",
        ".OOOO.",
    ], {"O": S0, "4": S4, "3": S3, "2": S2}, 16, 57), "main")


def draw_water_front(fg: Canvas) -> None:
    """Rides de l'eau autour des pieds, au premier plan."""
    for (x0, x1) in ((14, 40), (54, 80)):
        for x in range(x0, x1):
            if (x - x0) % 9 < 6 and fg.get(x, WATER_Y) is None:
                fg.put(x, WATER_Y + 1, "Brume 2", "eau")
        for x in range(x0 + 3, x1 - 3):
            if (x - x0) % 7 < 3:
                fg.put(x, WATER_Y + 3, "Brume 2", "eau")


def illustration() -> Canvas:
    bg = kit.swamp(W, H, horizon=HORIZON, seed=3)
    kit.lily_pad(bg, 102, 90, 7, 3)
    fg = Canvas(W, H)
    draw_legs(fg)
    draw_body(fg)
    draw_head(fg)
    draw_helm(fg)
    draw_eyes(fg)
    draw_shield(fg)
    draw_spear_and_arm(fg)
    fg.outline({"peau": S0, "main": S0, "cuir": B0, "hampe": B0, "ceinture": B0, "jupe": C0}, default=OL)
    out = compose(bg, fg)
    draw_water_front(out)
    return out


# ============================================================================ vignette 36×36

VK = 0.7


def vt(x: float, y: float) -> tuple[float, float]:
    """Du repère de l'illustration vers celui de la vignette (tête agrandie, recadrée)."""
    return (x - 56) * VK + 17, (y - 30) * VK + 16


def vignette() -> Canvas:
    """Gros plan : le casque, les yeux qui défient, le menton posé sur le bord du bouclier. 16 couleurs."""
    bg = Canvas(36, 36, "Brume 1")
    fg = Canvas(36, 36)
    ells = [(*vt(cx, cy), rx * VK, ry * VK) for (cx, cy, rx, ry) in HEAD]
    form = Ellipsoids(ells)
    head = form.mask()
    mouth = [vt(mx, my) for (mx, my) in MOUTH]

    def my_at(x: float) -> float | None:
        for (x0, y0), (x1, y1) in zip(mouth, mouth[1:]):
            if x0 <= x <= x1:
                return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
        return None

    def tone(x: int, y: int) -> str:
        v = form.lit(x, y)
        m = my_at(x + 0.5)
        if m is not None and y > round(m):
            return band(v, [T1, T2], [0.4])
        return band(v, [S1, S2, S3, S4], [0.1, 0.42, 0.76])

    fg.paint(head, tone, S0, S0, tag="peau")
    despeckle(fg, head - border(head), keep=(S0,))
    for x in range(36):
        m = my_at(x + 0.5)
        if m is not None and (x, round(m)) in head:
            fg.put(x, round(m), S0)
    fg.put(3, 24, S0)
    fg.put(3, 23, S0)
    warts(fg, [(8, 22), (14, 23), (20, 23), (26, 21), (5, 18), (11, 19)])
    fg.recolor(head, lambda c: S4 if c == S5 else c)                  # 16 couleurs : pas de reflet S5
    fg.put(30, 16, S0)
    fg.put(31, 16, S0)
    keys = {"4": S4, "3": S3, "2": S2, "O": OL, "a": E0, "A": E1, "o": OL, "w": I5}
    fg.stamp(sprite([
        "..33443..",
        ".3444433.",
        "OOOOOOOOO",
        "OaaaaaaaO",
        "OAwAoooAO",
        "OAAooooAO",
        "OAAAAAAAO",
        ".OAAAAAO.",
        "..OOOOO..",
    ], keys, 7, 8), "œil")
    fg.stamp(sprite([
        ".3443.",
        "OOOOOO",
        "OaaaaO",
        "OwooAO",
        "OAAAAO",
        ".OAAO.",
        "..OO..",
    ], keys, 22, 9), "œil")
    # casque : dôme, bandeau, nasal
    dome_e = (*vt(55, 21), 21 * VK, 13 * VK)
    dome = {(x, y) for (x, y) in ellipse(*dome_e) if y < 10}
    df = Ellipsoids([dome_e], bulge=0.05)
    fg.paint(dome, lambda x, y: band(df.lit(x, y), [I1, I2, I3], [0.4, 0.82]), OL, OL, tag="casque")
    for (x, y) in dome:
        if y == 8 and (x, y) not in border(dome):
            fg.put(x, y, I1, "casque")
    for rx in (6, 11, 16, 21, 26):
        if (rx, 7) in dome and (rx, 7) not in border(dome):
            fg.put(rx, 7, I5 if rx < 17 else I3)
    fg.paint(polygon([(19, 7), (22, 7), (21.6, 15), (20.5, 16.4), (19.4, 15)]),
             lambda x, y: I3 if x < 20 else I1, OL, OL, tag="casque")
    for (x, y) in ((8, 3), (9, 2), (10, 2)):
        fg.put(x, y, I5)
    # bord du bouclier : arc de fer peint, en bas à droite ; le menton s'y appuie
    sh = ellipse(22, 48, 27, 22)
    inner = ellipse(22, 48, 24.6, 19.8)
    pad = ellipse(20, 43, 13, 9) - polygon([(20, 43), (40, 35), (40, 40)])

    def shield_tone(x: int, y: int) -> str:
        if (x, y) not in inner:
            return I3 if x < 20 else I2                     # bord de fer éclairé par la gauche
        if (x, y) in pad:
            return S3 if x < 22 else S2                     # nénuphar peint
        return C3

    fg.paint(sh, shield_tone, OL, OL, tag="bouclier")
    for (x, y) in border(inner):
        if (x, y) in sh and (x, y) not in border(sh):
            fg.put(x, y, I1)
    for (x, y) in border(pad):
        if (x, y) in inner and (x, y) not in border(inner):
            fg.put(x, y, S1)
    for (x, y) in sh - inner:
        if (x, y) not in border(sh) and (x + y) % 9 == 0 and x < 30:
            fg.put(x, y, I5)                                # rivets du bord
    fg.outline({"peau": S0}, default=OL)
    out = compose(bg, fg)
    return out
