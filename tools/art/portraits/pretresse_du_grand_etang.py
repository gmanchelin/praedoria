"""Litoria, Prêtresse du Grand-Étang : une rainette prêtresse (portrait 64×64 et vignette 36×36).

Rainette de White : tête large et lisse, peau jade brillante (reflets blancs, pas de pustules), gros yeux
d'or aux paupières lourdes, pli de peau au-dessus du tympan, sourire paisible. Voile de lin blanc cerclé
d'or, pierre d'eau au front, nénuphar à la tempe, robe bleu-gris et pendentif d'eau qui luit sous la
gorge. 3/4 tournée vers la droite, comme les Batraciens. Le même dessin sert aux deux échelles (kit.View).
"""
from __future__ import annotations

import math

from px import (BELLY, Canvas, Ellipsoids, Ramp, band, border, curve, despeckle, ellipse, polygon, ramp,
                sprite)
from kit import View

PEUPLE = "batraciens"

OL = "Contour 2"
SK = Ramp(["Vase 1", "Vase 2", "Vase 3", "Vase 4", "Vase 5", "Brume 1", "Brume 2"])   # contour → reflet
T1, T2, T3 = BELLY                                                                    # gorge crème
SHINE = "Gris 10"                                                                     # peau lisse, brillante
E0, E1, E2 = "Or 1", "Or 3", "Or 5"
VEIL = Ramp(["Gris 1", "Gris 2", "Gris 4", "Gris 5", "Gris 7", "Gris 8"])            # lin blanc
ROBE = ramp("Étoffe", 1, 2, 3, 4)
WATER = ramp("Eau", 2, 3, 4, 5)
LILY = ("Magie 1", "Magie 2")

SKIN_ALL = Ramp(list(SK))

# ---------------------------------------------------------------- formes, dans le repère du 64×64
HEAD = [(34, 32, 20, 11.5), (49, 34, 10, 7.5), (32, 40.5, 17, 6.5), (18, 33.5, 7.5, 8.5),
        (25, 24.5, 7.5, 7.5), (45.5, 24, 5.5, 6.8)]
MOUTH = [(12, 35.2), (13.5, 37.6), (16, 39.4), (21, 40.6), (28, 41.2), (36, 41), (44, 40), (51, 38.4),
         (56, 36.6), (59.5, 34.6)]
TIARA = [(12.5, 27), (15, 23.4), (20, 21), (27, 20.6), (35, 20.4), (43, 20.8), (50, 22), (55, 25)]
VEIL_OUT = [(2, 66), (2.5, 54), (5, 42), (7.5, 33), (10, 26), (13.5, 21), (18, 18.5), (24, 19), (32, 21.5),
            (46, 22), (53, 24), (56.5, 28), (58, 34), (57.5, 42), (59.5, 52), (62.5, 66), (48, 66),
            (48, 56), (50, 48), (32, 46), (19, 48), (17.5, 56), (17, 66)]
ROBE_OUT = [(1, 66), (3, 58), (9, 52.5), (19, 49.5), (46, 49.5), (55, 52), (61, 57), (63, 66)]
PENDANT = (33.0, 55.5)                       # pierre d'eau qui luit sous la gorge
NEAR_EYE = ((25, 24.5, 7.5, 7.5), (26, 25.6, 5.4, 5.0), 24)
FAR_EYE = ((45.5, 24, 5.5, 6.8), (46.6, 25.2, 3.5, 4.8), 24)


def hem_y(x: float) -> float:
    """Hauteur du diadème sur le crâne, à l'abscisse x (repère 64)."""
    pts = TIARA
    if x <= pts[0][0]:
        return pts[0][1]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return pts[-1][1]


def mouth_y(x: float) -> float | None:
    for (x0, y0), (x1, y1) in zip(MOUTH, MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return None


class Litoria:
    """Le dessin, posé dans une vue (portrait ou vignette)."""

    def __init__(self, cv: Canvas, view: View) -> None:
        self.cv, self.v = cv, view

    # -- conversions
    def to64(self, x: int, y: int) -> tuple[float, float]:
        v = self.v
        return (x + 0.5 - v.ox) / v.k + v.cx, (y + 0.5 - v.oy) / v.k + v.cy

    def glow(self, x: int, y: int) -> float:
        """Lueur du pendentif : 1 au contact, 0 au-delà de 13 px (repère 64)."""
        X, Y = self.to64(x, y)
        d = math.hypot(X - PENDANT[0], (Y - PENDANT[1]) * 1.15)
        return max(0.0, 1.0 - d / 13.0)

    # -- robe et pendentif
    def robe(self) -> None:
        v, cv = self.v, self.cv
        form = Ellipsoids([v.ell(30, 62, 34, 14)], bulge=0.35)
        body = polygon(v.pts(ROBE_OUT))

        def tone(x: int, y: int) -> str:
            t = form.lit(x, y) + 0.55 * self.glow(x, y)
            return band(t, ROBE[1:], [0.3, 0.72])

        cv.paint(body, tone, OL, tag="robe")
        # encolure bordée d'or
        for (x, y) in curve(v.pts([(19, 50), (26, 52.6), (33, 53.4), (40, 52.6), (46, 50)])):
            if cv.tag(x, y) == "robe":
                cv.put(x, y, E1 if x < v.p(38, 0)[0] else E0, "or")
                if not v.small and cv.tag(x, y + 1) == "robe":
                    cv.put(x, y + 1, ROBE[0])

    def stole(self) -> None:
        """Étole bleue bordée d'or, de part et d'autre du pendentif (portrait seulement)."""
        v, cv = self.v, self.cv
        if v.small:
            return
        for pts, lit in (([(23, 51), (22, 57), (21, 66)], True), ([(43, 51), (44, 57), (45, 66)], False)):
            band_mask = set()
            for (x, y) in curve(v.pts(pts)):
                for dx in range(-2, 3):
                    band_mask.add((x + dx, y))
            band_mask = {(x, y) for (x, y) in band_mask if cv.tag(x, y) == "robe"}
            for (x, y) in band_mask:
                left = (x - 1, y) not in band_mask
                right = (x + 1, y) not in band_mask
                if left or right:
                    cv.put(x, y, (E1 if lit else E0) if left else E0, "étole")
                else:
                    g = self.glow(x, y)
                    cv.put(x, y, WATER[1] if (lit or g > 0.35) else WATER[0], "étole")

    def pendant(self) -> None:
        v, cv = self.v, self.cv
        px, py = v.p(*PENDANT)
        if v.small:
            cv.stamp(sprite([
                ".o.",
                "oBo",
                "BLB",
                ".B.",
            ], {"o": E0, "B": WATER[1], "L": WATER[3]}, round(px) - 1, round(py) - 2), "pendentif")
            return
        # chaînette d'or qui descend de l'encolure
        cv.stamp(sprite([
            "..oGo..",
            ".bBBBb.",
            "bBLLBBb",
            "bBLWBBb",
            ".bBBBb.",
            "..bBb..",
            "...b...",
        ], {"o": E0, "G": E2, "b": WATER[0], "B": WATER[1], "L": WATER[2], "W": WATER[3]},
            round(px) - 3, round(py) - 3), "pendentif")

    # -- voile
    def veil_back(self) -> None:
        """Le voile entier, derrière la tête : il couvre le crâne et retombe sur les épaules."""
        v, cv = self.v, self.cv
        veil = polygon(v.pts(VEIL_OUT))
        form = Ellipsoids([v.ell(33, 24, 27, 26), v.ell(9, 52, 8, 16), v.ell(56, 52, 7, 16)], bulge=0.25)

        def tone(x: int, y: int) -> str:
            return band(form.lit(x, y), VEIL[1:], [0.05, 0.3, 0.6, 0.85])

        cv.paint(veil, tone, VEIL[0], tag="voile")
        if v.small:
            return
        # plis qui tombent sur les épaules : creux sombre, arête claire à sa gauche
        for pts in ([(9, 38), (8, 48), (8, 58), (9, 66)], [(14, 42), (13, 52), (13, 66)],
                    [(55, 40), (56, 50), (58, 60), (59, 66)]):
            for (x, y) in curve(v.pts(pts)):
                c = cv.get(x, y)
                if cv.tag(x, y) == "voile" and c not in (VEIL[0], None):
                    cv.put(x, y, VEIL.shift(c, -1))
                    if cv.tag(x - 1, y) == "voile" and cv.get(x - 1, y) not in (VEIL[0], None):
                        cv.put(x - 1, y, VEIL.shift(cv.get(x - 1, y), 1))

    def tiara(self) -> None:
        """Diadème d'or posé sur le crâne, derrière les yeux : il retient le voile. Au milieu, un fleuron
        en pointe serti d'une pierre d'eau, qui dépasse de la silhouette."""
        v, cv = self.v, self.cv
        bumps = ellipse(*v.ell(*NEAR_EYE[0])) | ellipse(*v.ell(*FAR_EYE[0]))
        for (x, y) in curve(v.pts(TIARA)):
            X = self.to64(x, y)[0]
            if cv.tag(x, y) == "tête" and (x, y) not in bumps:
                cv.put(x, y, E2 if X < 26 else (E1 if X < 44 else E0), "or")
                if not v.small and cv.tag(x, y + 1) == "tête" and (x, y + 1) not in bumps:
                    cv.put(x, y + 1, E0, "or")
                    c = cv.get(x, y + 2)
                    if cv.tag(x, y + 2) == "tête" and c in SKIN_ALL and c != SK[0]:
                        cv.put(x, y + 2, SK.shift(c, -1))          # ombre du diadème sur la peau
        gx, gy = v.p(35.5, 18)
        if v.small:
            cv.stamp(sprite([
                ".O.",
                "OLO",
                "OBO",
                "oOo",
            ], {"O": E0, "o": E1, "L": WATER[3], "B": WATER[1]}, round(gx) - 1, round(gy) - 2), "or")
        else:
            cv.stamp(sprite([
                "...O...",
                "..OGO..",
                ".OGLGO.",
                "OGBWBEO",
                "OGBBbEO",
                ".OEbEO.",
                "OEEOEEO",
                ".O...O.",
            ], {"O": OL, "G": E2, "E": E1, "B": WATER[1], "L": WATER[2], "W": WATER[3], "b": WATER[0]},
                round(gx) - 3, round(gy) - 4), "or")

    def lily(self) -> None:
        """Nénuphar piqué dans le voile, à la tempe (portrait seulement)."""
        if self.v.small:
            return
        x, y = self.v.p(9.5, 27)
        self.cv.stamp(sprite([
            "..p.p..",
            ".pPpPp.",
            "pPPgPPp",
            ".pPGPp.",
            "..ppp..",
            ".vv.vv.",
        ], {"p": LILY[0], "P": LILY[1], "g": E1, "G": E2, "v": SK[3]}, round(x) - 3, round(y) - 3), "fleur")

    # -- tête
    def head(self) -> set[tuple[int, int]]:
        v, cv = self.v, self.cv
        head = Ellipsoids([v.ell(*e) for e in HEAD]).mask()
        # l'éclairage suit une seule grande forme (plus les bosses des yeux) : de grands aplats,
        # pas les taches claires que ferait chaque petit ellipsoïde
        form = Ellipsoids([v.ell(35, 31, 27, 17), v.ell(*NEAR_EYE[0]), v.ell(*FAR_EYE[0])], bulge=0.2)
        jaw = Ellipsoids([v.ell(33, 40, 22, 8)], bulge=0.3)

        def tone(x: int, y: int) -> str:
            lit = form.lit(x, y)
            X, Y = self.to64(x, y)
            my = mouth_y(X)
            under = my is not None and Y > my + 0.5
            g = self.glow(x, y)
            if under:
                return band(jaw.lit(x, y) + 0.9 * g, [T1, T2, T3], [0.3, 0.62])
            return band(lit, SK[2:6], [0.16, 0.44, 0.74])

        cv.paint(head, tone, SK[0], SK[0], tag="tête")
        despeckle(cv, head - border(head), keep=(SK[0],))
        # bouche : trait sombre et long, coin relevé ; lèvre inférieure claire
        mouth = [v.px(x, y) for (x, y) in self._mouth_samples()]
        seen = set()
        for (x, y) in mouth:
            if (x, y) in seen or (x, y) not in head:
                continue
            seen.add((x, y))
            cv.put(x, y, SK[0])
        for (x, y) in seen:
            below = (x, y + 1)
            if below not in seen and below in head and cv.get(*below) in (T1, T2, T3) and not v.small:
                cv.put(*below, BELLY.shift(cv.get(*below), 1))
        # coin de la bouche : petite fossette du sourire
        cx, cy = v.px(12, 34.6)
        cv.put(cx, cy, SK[0])
        if not v.small:
            cv.put(cx, cy - 1, SK[0])
            cv.put(cx + 1, cy - 2, SK[1])
        if not v.small:                                   # joue relevée par le sourire
            for (x, y) in ((13, 33), (14, 33), (14, 34), (15, 35)):
                c = cv.get(x, y)
                if c in SKIN_ALL and c != SK[0]:
                    cv.put(x, y, SK.shift(c, 1))
            for (x, y) in ((15, 36), (16, 37)):
                c = cv.get(x, y)
                if c in SKIN_ALL and c != SK[0]:
                    cv.put(x, y, SK.shift(c, -1))
        # pli de peau au-dessus du tympan : arête claire, ombre dessous
        if not v.small:
            for (x, y) in curve(v.pts([(18.5, 19.5), (15, 23), (13, 28), (13, 34)])):
                if (x, y) in head and cv.get(x, y) != SK[0]:
                    cv.put(x, y, SK.shift(cv.get(x, y), 1))
                    if (x + 1, y + 1) in head and cv.get(x + 1, y + 1) != SK[0]:
                        cv.put(x + 1, y + 1, SK.shift(cv.get(x + 1, y + 1), -1))
            # tympan : un disque à peine plus sombre, bord clair en bas à droite
            tym = ellipse(*v.ell(17.5, 30.5, 2.6, 2.6))
            for (x, y) in tym:
                if cv.get(x, y) in SKIN_ALL and cv.get(x, y) != SK[0]:
                    cv.put(x, y, SK.shift(cv.get(x, y), -1))
            for (x, y) in border(tym):
                if x + y > sum(v.p(17.5, 30.5)) and cv.get(x, y) in SKIN_ALL:
                    cv.put(x, y, SK.shift(cv.get(x, y), 1))
        # narines
        for (x, y) in ((54, 29.5), (55, 29.5), (58.4, 30.6)):
            cv.put(*v.px(x, y), SK[1] if v.small else SK[0])
        # peau lisse : reflets brillants (blancs), au lieu des pustules du crapaud
        shines = [(20, 18.5), (21, 18.5), (41.5, 18.5), (47, 27.5), (48, 27.5)]
        if v.small:
            shines = [(20.5, 18.5), (47.5, 27.5)]
        for (x, y) in shines:
            p = v.px(x, y)
            if p in head and cv.get(*p) in SK[4:]:
                cv.put(*p, SHINE)
        # quelques taches claires sur les flancs, comme les rainettes (portrait seulement)
        if not v.small:
            for (x, y) in [(15, 29), (11, 31), (21, 34), (52, 31), (55, 33), (38, 34), (44, 33)]:
                c = cv.get(x, y)
                if c in SK[2:5]:
                    cv.put(x, y, SK.shift(c, 2))
                    if cv.get(x + 1, y + 1) in SK[2:6]:
                        cv.put(x + 1, y + 1, SK.shift(cv.get(x + 1, y + 1), -1))
        return head

    def _mouth_samples(self) -> list[tuple[float, float]]:
        out = []
        for i in range(600):
            x = MOUTH[0][0] + (MOUTH[-1][0] - MOUTH[0][0]) * i / 599
            y = mouth_y(x)
            if y is not None:
                out.append((x - 0.5, y - 0.5))
        return out

    def eye(self, bump: tuple[float, float, float, float], iris: tuple[float, float, float, float],
            lid: float, near: bool) -> None:
        v, cv = self.v, self.cv
        if v.small:
            self._eye_small(near)
            return
        im = ellipse(*v.ell(*iris))
        edge = border(im)
        cx, cy = v.p(iris[0], iris[1])
        lid_y = round(v.p(0, lid)[1])
        for (x, y) in im:
            if y < lid_y:
                c = cv.get(x, y)
                cv.put(x, y, SK.shift(c, -1) if c in SKIN_ALL and c != SK[0] else SK[2], "œil")
            elif y == lid_y:
                cv.put(x, y, OL, "œil")
            elif (x, y) in edge:
                cv.put(x, y, OL, "œil")
            elif y == lid_y + 1:
                cv.put(x, y, E0, "œil")
            elif y + 0.5 >= cy + v.r(iris[3]) - 2.2:
                cv.put(x, y, E2, "œil")
            else:
                cv.put(x, y, E1, "œil")
        # paupière : bourrelet éclairé au-dessus du bord
        for (x, y) in im:
            if y == lid_y - 1 and (x, y - 1) in im and cv.get(x, y) in SKIN_ALL:
                cv.put(x, y, SK.shift(cv.get(x, y), 2))
        # pupille horizontale, en fente arrondie
        w = 5 if near else 3
        px0 = round(cx) - w // 2
        py = round(cy) + 1
        for dx in range(w):
            cv.put(px0 + dx, py, OL, "œil")
            if 0 < dx < w - 1 or w == 3:
                cv.put(px0 + dx, py - 1, OL, "œil")
        # éclat
        gx = round(cx - v.r(iris[2]) * 0.55)
        cv.put(gx, py - 1, SHINE, "œil")
        if near:
            cv.put(gx, py, SHINE, "œil")
        # filet doré sous la pupille
        cv.put(round(cx) + (1 if near else 0), py + 2, E2, "œil")

    def _eye_small(self, near: bool) -> None:
        v, cv = self.v, self.cv
        keys = {"5": SK[5], "4": SK[4], "3": SK[3], "O": OL, "a": E0, "A": E1, "L": E2, "o": OL, "w": SHINE}
        if near:
            x, y = v.px(19.5, 18.5)
            rows = [
                "..3445443..",
                ".344444433.",
                "OOOOOOOOOO.",
                "OaaaaaaaaO.",
                "OwAoooooAO.",
                "OAAoooAAAO.",
                ".OALLLLAO..",
                "..OOOOOO...",
            ]
        else:
            x, y = v.px(42, 18.5)
            rows = [
                ".3443.",
                "344433",
                "OOOOOO",
                "OaaaaO",
                "OwoooO",
                "OAALAO",
                ".OOOO.",
            ]
        cv.stamp(sprite(rows, keys, x, y), "œil")


# ============================================================================ portrait 64×64

def portrait() -> Canvas:
    cv = Canvas(64, 64)
    art = Litoria(cv, View())
    art.veil_back()
    art.robe()
    art.stole()
    art.pendant()
    art.head()
    art.eye(*NEAR_EYE, near=True)
    art.eye(*FAR_EYE, near=False)
    art.tiara()
    art.lily()
    cv.subject = cv.opaque()
    return cv


# ============================================================================ vignette 36×36

def vignette() -> Canvas:
    view = View(k=0.62, cx=35, cy=30, ox=18, oy=19)
    cv = Canvas(36, 36, "Étoffe 3")
    for y in range(36):                       # fond : eau sombre en bas, très peu contrastée
        for x in range(36):
            if y >= 30 or (y >= 28 and (x + y) % 2 == 0):
                cv.put(x, y, "Étoffe 2", "fond")
    subject = Canvas(36, 36)
    art = Litoria(subject, view)
    art.veil_back()
    art.robe()
    art.pendant()
    art.head()
    art.eye(*NEAR_EYE, near=True)
    art.eye(*FAR_EYE, near=False)
    art.tiara()
    cv.paste(subject)
    cv.recolor(cv.opaque(), lambda c: VIGNETTE_MERGE.get(c, c))
    cv.subject = subject.opaque()
    return cv


# 16 couleurs au plus : on fusionne les tons voisins
VIGNETTE_MERGE = {
    "Contour 2": "Vase 1", "Vase 2": "Vase 1", "Brume 2": "Brume 1", "Sauge 9": "Sauge 7",
    "Gris 2": "Gris 4", "Gris 5": "Gris 4", "Gris 8": "Gris 7", "Gris 10": "Gris 7", "Étoffe 4": "Étoffe 3",
    "Étoffe 1": "Étoffe 2", "Or 5": "Or 3", "Eau 3": "Eau 2", "Eau 5": "Eau 4",
}
