"""Grenouille Sentinelle : petite grenouille de guet, debout dans le marais (illustration 112×96, vignette).

Pose simple et lisible (leçon du hoplite) : tête, buste, bras, cuisses et pieds palmés bien séparés.
Tournée vers la droite, yeux grands ouverts (aux aguets), capuche de cuir d'où sortent les yeux, gilet de
cuir, lance tenue droite, cor de guet à la ceinture. Le même dessin sert à la vignette (kit.View).
"""
from __future__ import annotations

import kit
from px import (BELLY, OUTLINE, SKIN, WOOD, Canvas, Ellipsoids, Ramp, band, border, compose, curve, despeckle,
                ellipse, polygon, sprite, stroke)
from kit import View

PEUPLE = "batraciens"
W, H = 112, 96
HORIZON = 60

OL = OUTLINE
S0, S1, S2, S3, S4, S5 = SKIN
T1, T2, T3 = BELLY
B0, B1, B2, B3, B4 = WOOD[0], WOOD[1], WOOD[2], WOOD[3], WOOD[4]
IR = ("Gris 2", "Gris 4", "Gris 5", "Gris 7")                 # fer de la lance
HORN = ("Bois 4", "Sauge 9", "Gris 8")
SKIN_ALL = Ramp([S0, S1, S2, S3, S4, S5])

# ---------------------------------------------------------------- formes (repère 112×96)
HEAD = [(60, 31, 19, 11.5), (73, 34, 10, 8), (58, 39, 15, 6), (46, 33, 7, 8),
        (52, 22.5, 6.8, 6.6), (68.5, 22, 5.2, 6.2)]
NEAR_EYE, FAR_EYE = (52, 22.5, 6.8, 6.6), (68.5, 22, 5.2, 6.2)
MOUTH = [(42.5, 35.5), (45, 38.2), (50, 39.4), (60, 39.8), (70, 39), (77, 37.2), (82.5, 34.6)]
TORSO = (58, 57, 13.5, 13)
HOOD = [(41, 38), (40, 30), (42.5, 22), (46, 17.5), (50, 15.8), (57, 17), (62, 20), (70, 20.5), (78, 23.5),
        (80, 28), (76, 30), (66, 31.5), (58, 33), (52, 36), (49, 44), (51, 49), (44, 50), (39, 46)]
SPEAR = ((34, 94), (34, 6))


def mouth_y(x: float) -> float | None:
    for (x0, y0), (x1, y1) in zip(MOUTH, MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return None


class Sentinel:
    def __init__(self, cv: Canvas, view: View) -> None:
        self.cv, self.v = cv, view

    def to(self, x: int, y: int) -> tuple[float, float]:
        v = self.v
        return (x + 0.5 - v.ox) / v.k + v.cx, (y + 0.5 - v.oy) / v.k + v.cy

    def skin(self, mask: set, ells: list, tag: str, belly_test=None,
             th: tuple[float, float, float] = (0.22, 0.5, 0.8)) -> None:
        form = Ellipsoids([self.v.ell(*e) for e in ells], bulge=0.2)

        def tone(x: int, y: int) -> str:
            lit = form.lit(x, y)
            if belly_test and belly_test(*self.to(x, y)):
                return band(lit, [T1, T2, T3], [0.3, 0.62])
            return band(lit, [S2, S3, S4, S5], list(th))

        self.cv.paint(mask, tone, S0, S0, tag=tag)

    # -- jambes : cuisses repliées, pieds palmés posés dans l'eau
    def legs(self) -> None:
        v, cv = self.v, self.cv
        for thigh, shin, foot in (((65, 76.5, 9, 7.5, -25), [(70, 81), (73, 89)], (73, 89)),
                                  ((50.5, 76.5, 9.5, 7.8, 25), [(46, 81), (43, 89)], (40, 89))):
            m = Ellipsoids([v.ell(*thigh)]).mask() | stroke(v.pts(shin), v.r(3.2))
            self.skin(m, [thigh, (shin[0][0], shin[0][1] + 3, 4, 6)], "peau", th=(0.36, 0.64, 0.9))
            # pli de la cuisse repliée sur le mollet
            if not v.small:
                for (x, y) in curve(v.pts([(thigh[0] - 5, thigh[1] + 4), (thigh[0], thigh[1] + 6.5),
                                           (thigh[0] + 5, thigh[1] + 4)])):
                    if (x, y) in m and cv.get(x, y) not in (S0, None):
                        cv.put(x, y, S1)
            fx, fy = v.px(*foot)
            cv.stamp(sprite([
                "..OO.OO.OO..",
                ".O33O33O33O.",
                "O3442442443O",
                "OOOOOOOOOOOO",
            ], {"O": S0, "3": S2, "4": S3, "2": S1}, fx - 6, fy - 2), "pied")

    def torso(self) -> None:
        v, cv = self.v, self.cv
        m = ellipse(*v.ell(*TORSO))
        self.skin(m, [TORSO], "peau", belly_test=lambda X, Y: X > 56)
        # gilet de cuir : deux pans ouverts sur le ventre clair
        vest = polygon(v.pts([(45, 50), (52, 45), (57, 46), (58, 58), (60, 69), (52, 70), (45, 64)]))
        vest |= polygon(v.pts([(66, 46), (70, 48), (71.5, 56), (69, 66), (65, 69), (64, 58)]))
        vest &= m
        vf = Ellipsoids([v.ell(*TORSO)], bulge=0.3)
        cv.paint(vest, lambda x, y: band(vf.lit(x, y), [B1, B2, B3], [0.3, 0.66]), B0, B0, tag="cuir")
        # ceinture et boucle
        belt = {(x, y) for (x, y) in m if abs(self.to(x, y)[1] - 64.5) < 1.6}
        cv.fill(belt, lambda x, y: B1 if self.to(x, y)[0] > 60 else B2, "ceinture")
        bx, by = v.px(60.5, 63.5)
        cv.put(bx, by, "Or 3", "or")
        cv.put(bx + 1, by, "Or 1", "or")
        if not v.small:
            cv.put(bx, by + 1, "Or 1", "or")
            for (x, y) in border(vest):                     # coutures claires du gilet
                if cv.get(x - 1, y) is not None and cv.tag(x - 1, y) == "cuir" and (x + y) % 3 == 0:
                    cv.put(x, y, B3)

    def horn(self) -> None:
        """Cor de guet pendu à la hanche (côté lointain)."""
        v, cv = self.v, self.cv
        if v.small:
            return
        path = v.pts([(66, 66), (71, 69.5), (76, 69), (79, 65.5)])
        widths = [1.2, 1.8, 2.4, 3.0]
        m = set()
        for i in range(len(path) - 1):
            m |= stroke([path[i], path[i + 1]], widths[i])
        hf = Ellipsoids([v.ell(73, 67, 7, 3)], bulge=0.3)
        cv.paint(m, lambda x, y: band(hf.lit(x, y), HORN, [0.35, 0.75]), OL, B0, tag="cor")
        for (x, y) in curve(v.pts([(70.5, 67.5), (71, 70.5)])):
            cv.put(x, y, "Or 3", "or")
        for (x, y) in curve(v.pts([(62, 60), (67, 66)])):  # lanière
            if cv.tag(x, y) != "cor":
                cv.put(x, y, B1, "ceinture")

    def head(self) -> None:
        v, cv = self.v, self.cv
        head = Ellipsoids([v.ell(*e) for e in HEAD]).mask()
        form = Ellipsoids([v.ell(61, 30, 24, 15), v.ell(*NEAR_EYE), v.ell(*FAR_EYE)], bulge=0.2)

        def tone(x: int, y: int) -> str:
            X, Y = self.to(x, y)
            my = mouth_y(X)
            lit = form.lit(x, y)
            if my is not None and Y > my + 0.5:
                return band(lit, [T1, T2, T3], [0.3, 0.62])
            return band(lit, [S2, S3, S4, S5], [0.2, 0.48, 0.78])

        cv.paint(head, tone, S0, S0, tag="peau")
        despeckle(cv, head - border(head), keep=(S0,))
        seen = set()
        for i in range(400):
            X = MOUTH[0][0] + (MOUTH[-1][0] - MOUTH[0][0]) * i / 399
            Y = mouth_y(X)
            if Y is None:
                continue
            p = v.px(X - 0.5, Y - 0.5)
            if p in head and p not in seen:
                seen.add(p)
                cv.put(*p, S0)
        if not v.small:
            for p in seen:
                q = (p[0], p[1] + 1)
                if q not in seen and cv.get(*q) in (T1, T2):
                    cv.put(*q, BELLY.shift(cv.get(*q), 1))
            # narines, tympan, quelques taches sombres
            for (x, y) in ((77, 29.5), (78, 29.5), (81.5, 31)):
                cv.put(*v.px(x, y), S0)
            for (x, y) in ((47, 30), (56, 33), (63, 32.5), (70, 31), (49, 35)):
                p = v.px(x, y)
                if cv.get(*p) in (S3, S4, S5):
                    cv.put(*p, SKIN_ALL.shift(cv.get(*p), -2))
                    cv.put(p[0] + 1, p[1], SKIN_ALL.shift(cv.get(p[0] + 1, p[1]), -1) if cv.get(p[0] + 1, p[1]) in (S3, S4, S5) else cv.get(p[0] + 1, p[1]))
        else:
            cv.put(*v.px(78, 29.5), S0)

    def hood(self) -> None:
        """Capuche de cuir : couvre la nuque et l'arrière du crâne, les yeux passent devant."""
        v, cv = self.v, self.cv
        m = polygon(v.pts(HOOD))
        bumps = ellipse(*v.ell(*NEAR_EYE)) | ellipse(*v.ell(*FAR_EYE))
        m -= bumps
        hf = Ellipsoids([v.ell(56, 28, 22, 16)], bulge=0.25)
        cv.paint(m, lambda x, y: band(hf.lit(x, y), [B1, B2, B3, B4], [0.2, 0.5, 0.82]), B0, B0, tag="cuir")
        # ourlet du bord avant (sous les yeux) : épaisseur claire, ombre sur la peau
        for (x, y) in border(m):
            if cv.tag(x + 1, y) == "peau" or cv.tag(x, y + 1) == "peau":
                cv.put(x, y, B4 if self.to(x, y)[0] < 60 else B3, "cuir")
                q = (x, y + 1)
                if cv.tag(*q) == "peau" and cv.get(*q) in SKIN_ALL and cv.get(*q) != S0:
                    cv.put(*q, SKIN_ALL.shift(cv.get(*q), -1))
        if not v.small:
            for (x, y) in curve(v.pts([(44, 24), (43, 34), (45, 44)])):     # couture
                if cv.tag(x, y) == "cuir" and cv.get(x, y) != B0:
                    cv.put(x, y, B1)

    def eyes(self) -> None:
        v, cv = self.v, self.cv
        if v.small:
            kit.frog_eye(cv, *v.px(47.5, 17.5), "petit", SKIN)
            kit.frog_eye(cv, *v.px(64.5, 17), "petit", SKIN)
            return
        # yeux grands ouverts : la paupière découvre presque tout l'iris (aux aguets)
        keys = {"5": S5, "4": S4, "3": S3, "O": OL, "a": "Or 1", "A": "Or 3", "L": "Or 5", "o": OL, "w": "Gris 11"}
        cv.stamp(sprite([
            "...445543...",
            "..OOOOOOOO..",
            ".OaaaaaaaaO.",
            "OAAwAAAAAAAO",
            "OAwwAoooooAO",
            "OAAAAoooooAO",
            "OAAAAAAAAAAO",
            ".OALLLLLLAO.",
            "..OOLLLLOO..",
            "....OOOO....",
        ], keys, *v.px(46, 16.5)), "œil")
        cv.stamp(sprite([
            "..4553..",
            ".OOOOOO.",
            "OaaaaaaO",
            "OwAAAAAO",
            "OAAAoooO",
            "OAAAoooO",
            ".OALLLO.",
            "..OOOO..",
        ], keys, *v.px(64.5, 17)), "œil")

    def spear_and_arm(self) -> None:
        v, cv = self.v, self.cv
        (x0, y0), (x1, y1) = SPEAR
        if v.small:                                  # la vignette est un gros plan de la tête
            return
        shaft = stroke(v.pts([(x0, y0), (x1, y1 + 10)]), v.r(1.1) if not v.small else 0.8)
        cv.paint(shaft, lambda x, y: B3 if (x + 0.5) < v.p(x0, 0)[0] else B2, B0, tag="hampe")
        # fer en feuille
        blade = polygon(v.pts([(34, 3), (37, 9), (36.6, 14), (34.6, 17.5), (33.4, 17.5), (31.4, 14), (31, 9)]))
        cv.paint(blade, lambda x, y: IR[3] if (x + 0.5) < v.p(34, 0)[0] else IR[1], OL, tag="fer")
        if not v.small:
            for (x, y) in curve(v.pts([(34, 5), (34, 16)])):
                cv.put(x, y, IR[2], "fer")
            for (x, y) in curve(v.pts([(32.5, 19), (35.5, 19)])):
                cv.put(x, y, B1, "hampe")
        # bras proche : de l'épaule à la main qui serre la hampe
        arm = stroke(v.pts([(48, 50), (42, 56), (36.5, 55)]), v.r(3.0))
        self.skin(arm, [(42, 53, 8, 4.5)], "peau")
        hx, hy = v.px(33, 52)
        if v.small:
            cv.stamp(sprite(["O33O", "O44O", "OOOO"], {"O": S0, "3": S3, "4": S4}, hx, hy), "main")
        else:
            cv.stamp(sprite([
                ".OOO...",
                "O343O..",
                "O4434O.",
                "O3443O.",
                "O4434O.",
                ".OOOOO.",
            ], {"O": S0, "3": S3, "4": S4}, hx - 1, hy), "main")
        # bras lointain : il pend le long du corps, main ouverte
        if not v.small:
            arm2 = stroke(v.pts([(70, 50), (74.5, 56), (75, 62)]), v.r(2.4))
            self.skin(arm2, [(73, 56, 4, 7)], "peau", th=(0.5, 0.75, 0.95))
            cv.stamp(sprite([
                ".O.O.",
                "O3O3O",
                "O222O",
                ".OOO.",
            ], {"O": S0, "3": S2, "2": S1}, *v.px(73, 62)), "main")


def draw(cv: Canvas, view: View) -> None:
    art = Sentinel(cv, view)
    art.legs()
    art.torso()
    art.head()
    art.hood()
    art.eyes()
    art.spear_and_arm()


def illustration() -> Canvas:
    bg = kit.swamp(W, H, horizon=HORIZON, seed=11)
    kit.lily_pad(bg, 92, 88, 8, 3)
    kit.lily_pad(bg, 14, 80, 6, 2)
    fg = Canvas(W, H)
    draw(fg, View())
    fg.outline({"peau": S0, "main": S0, "pied": S0, "cuir": B0, "hampe": B0, "ceinture": B0, "cor": B0},
               default=OL)
    out = compose(bg, fg)
    # l'eau mouille les pieds : petites rides claires de part et d'autre
    for (x, y) in ((30, 92), (31, 92), (32, 92), (47, 92), (48, 92), (49, 91), (78, 92), (79, 92), (80, 91)):
        if out.tag(x, y) == "fond":
            out.put(x, y, kit.SWAMP["brume"], "fond")
    return out


VIGNETTE_MERGE = {"Gris 11": "Gris 8", "Sauge 9": "Sauge 7", "Bois 5": "Bois 4", "Or 5": "Or 3",
                  "Gris 2": "Bois 1", "Gris 4": "Gris 7", "Gris 5": "Gris 7", "Sauge 5": "Sauge 4",
                  "Brume 2": "Brume 1", "Contour 1": "Sauge 1", "Bois 2": "Bois 3", "Sauge 8": "Sauge 6"}


def vignette() -> Canvas:
    view = View(k=0.74, cx=62, cy=30, ox=19, oy=23)
    cv = Canvas(36, 36, "Brume 1")
    for y in range(36):
        for x in range(36):
            if y >= 27:
                cv.put(x, y, "Brume 2" if (x * 3 + y) % 7 == 0 else "Gris 3", "fond")
            elif y >= 24 and (x * 5 + y * 3) % 9 < 5:
                cv.put(x, y, "Étoffe 5", "fond")
    fg = Canvas(36, 36)
    draw(fg, view)
    fg.outline({"peau": S0, "main": S0, "cuir": B0, "hampe": B0}, default=OL)
    cv.paste(fg)
    cv.recolor(cv.opaque(), lambda c: VIGNETTE_MERGE.get(c, c))
    cv.subject = fg.opaque()
    return cv
