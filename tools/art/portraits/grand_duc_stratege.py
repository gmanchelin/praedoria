"""Bubos, Grand-Duc Stratège : un hibou grand-duc, stratège et savant (portrait 64×64 et vignette 36×36).

En buste, 3/4 tourné vers la gauche. Aigrettes dressées, disque facial fauve cerné de sombre, sourcils
clairs en V, immenses yeux orange, petit bec crochu sombre, plumage fauve strié. Monocle d'or (le
stratège) relié par une chaînette, gorgerin d'acier, manteau bleu nuit à haut col bordé d'or.
Le même dessin sert aux deux échelles (kit.View).
"""
from __future__ import annotations

from px import (Canvas, Ellipsoids, Ramp, band, border, curve, despeckle, ellipse, polygon, ramp, sprite)
from kit import View, polished_steel

PEUPLE = "oiseaux"

OL = "Contour 1"
F = Ramp(["Roux 1", "Roux 2", "Roux 3", "Roux 4", "Roux 5"])      # plumage fauve, strié de brun
DISC = Ramp(["Roux 3", "Roux 4", "Roux 5", "Roux 6"])             # disque facial
PALE = ("Gris 7", "Gris 8")                                        # sourcils, gorge
IRIS = ("Roux 4", "Roux 5", "Or 5")                                 # yeux orange : ombre, ton, lumière
BEAK = ("Acier 1", "Acier 3")
COAT = ramp("Marine", 1, 2, 3, 4)
GOLD = ("Or 1", "Or 3", "Or 5")
SPEC = "Gris 11"

HEAD = [(33, 25, 19.5, 16.5), (32, 33, 15, 10)]
DISCS = [((21, 27, 7.8, 8.8), "far"), ((38.5, 26.5, 10.2, 10), "near")]
EYES = {"far": (21.6, 26.8, 5.0, 5.4), "near": (38.6, 26.4, 6.6, 6.6)}
TUFTS = [[(14.5, 15), (11, 7), (9.5, 1.5), (15, 5.5), (20.5, 12)],
         [(41.5, 11.5), (47, 3.5), (53.5, -0.5), (53, 6.5), (50, 14)]]
COAT_OUT = [(0, 66), (1, 54), (6, 46.5), (14, 42), (24, 40), (44, 40), (54, 42.5), (60, 47), (63.5, 55), (64, 66)]
COLLAR_L = [(4, 50), (4.5, 41), (7, 35.5), (11, 34), (14.5, 37.5), (16.5, 44), (14, 50)]
COLLAR_R = [(50, 46), (51.5, 37.5), (55, 33.5), (59, 34.5), (61.5, 40), (62, 48), (58, 51)]
BIB = [(22, 66), (21, 52), (24, 44), (32, 41.5), (41, 43), (44, 52), (44, 66)]
GORGET = [(19, 43.5), (27, 46), (37, 46.5), (46, 44), (48, 47.5), (42, 51), (32, 52.2), (23, 50.6), (18.5, 47)]


class Bubos:
    def __init__(self, cv: Canvas, view: View) -> None:
        self.cv, self.v = cv, view

    def x64(self, x: int) -> float:
        return (x + 0.5 - self.v.ox) / self.v.k + self.v.cx

    def coat(self) -> None:
        v, cv = self.v, self.cv
        form = Ellipsoids([v.ell(30, 60, 36, 18)], bulge=0.4)
        cv.paint(polygon(v.pts(COAT_OUT)), lambda x, y: band(form.lit(x, y), COAT[1:], [0.3, 0.7]), OL, tag="manteau")
        # haut col dressé derrière la tête, bordé d'or
        for pts, lit in ((COLLAR_L, True), (COLLAR_R, False)):
            m = polygon(v.pts(pts))
            cv.paint(m, COAT[2] if lit else COAT[1], OL, tag="col")
            for (x, y) in border(m):
                if cv.get(x, y) != OL and (cv.get(x - 1, y) == OL or cv.get(x, y - 1) == OL):
                    cv.put(x, y, GOLD[2] if lit else GOLD[1], "or")
        # plastron de plumes claires striées entre les pans
        bib = polygon(v.pts(BIB))
        bf = Ellipsoids([v.ell(32, 54, 13, 12)], bulge=0.3)
        cv.paint(bib, lambda x, y: band(bf.lit(x, y), ["Roux 6", "Roux 7", "Gris 8"], [0.35, 0.72]), OL, tag="plastron")
        if not v.small:
            for (x, y) in sorted(bib - border(bib)):        # stries verticales du plumage, en flammèches
                if x % 3 == 0 and (y + x) % 5 in (0, 1):
                    cv.put(x, y, F[2] if (y + x) % 5 == 0 else "Roux 5", "plastron")
            for (x, y) in border(bib):                      # bords du manteau : liseré d'or
                if cv.tag(x - 1, y) == "manteau" or cv.tag(x + 1, y) == "manteau":
                    cv.put(x, y, GOLD[1], "or")

    def gorget(self) -> None:
        v, cv = self.v, self.cv
        m = polygon(v.pts(GORGET))
        form = Ellipsoids([v.ell(33, 47, 16, 6)], bulge=0.25)
        cv.paint(m, polished_steel(form, 0.2, spec=SPEC), OL, OL, tag="gorgerin")
        for (x, y) in m:
            if (x, y - 1) not in m and (x, y + 1) in m and (x, y) not in border(m):
                cv.put(x, y, GOLD[2] if self.x64(x) < 34 else GOLD[1], "or")
        # médaille d'or au centre
        x, y = v.px(32, 52.5)
        if v.small:
            cv.put(x, y, GOLD[2], "or")
            cv.put(x, y + 1, GOLD[1], "or")
        else:
            cv.stamp(sprite([
                ".oGo.",
                "oGLGo",
                "oGGGo",
                ".ooo.",
            ], {"o": GOLD[0], "G": GOLD[1], "L": GOLD[2]}, x - 2, y), "or")

    def head(self) -> set:
        v, cv = self.v, self.cv
        head = Ellipsoids([v.ell(*e) for e in HEAD]).mask()
        light = Ellipsoids([v.ell(32, 25, 22, 19)], bulge=0.2)
        cv.paint(head, lambda x, y: band(light.lit(x, y), F[1:5], [0.22, 0.5, 0.8]), OL, OL, tag="tête")
        # aigrettes
        for pts in TUFTS:
            m = polygon(v.pts(pts))
            tf = Ellipsoids([v.ell(sum(p[0] for p in pts) / 5, sum(p[1] for p in pts) / 5, 6, 8)], bulge=0.2)
            cv.paint(m, lambda x, y, f=tf: band(f.lit(x, y), F[1:4], [0.35, 0.7]), OL, tag="aigrette")
            if not v.small:
                a, b = pts[2], pts[0]
                for (x, y) in curve(v.pts([(a[0] + (b[0] - a[0]) * 0.15, a[1] + 2), ((a[0] + b[0]) / 2 + 1, (a[1] + b[1]) / 2 + 1)])):
                    if cv.tag(x, y) == "aigrette" and cv.get(x, y) != OL:
                        cv.put(x, y, F[0])
        # stries du plumage sur le crâne
        if not v.small:
            for (x, y) in sorted(head - border(head)):       # flammèches sombres, verticales
                if x % 3 == 1 and (y + 2 * x) % 6 in (0, 1) and cv.get(x, y) in F[2:]:
                    cv.put(x, y, F.shift(cv.get(x, y), -1))
        despeckle(cv, head - border(head), keep=(OL, F[1]))
        return head

    def face(self) -> None:
        v, cv = self.v, self.cv
        # disques faciaux fauves cernés de sombre
        for ell, side in DISCS:
            m = ellipse(*v.ell(*ell))
            df = Ellipsoids([v.ell(*ell)], bulge=0.4)
            cv.fill(m, lambda x, y, f=df: band(f.lit(x, y), DISC[0:3], [0.3, 0.68]), "disque")
            for (x, y) in border(m):
                if self.x64(x) < ell[0] - ell[2] * 0.3 or y > v.p(0, ell[1])[1] or side == "near":
                    cv.put(x, y, F[1], "disque")
            # rayons fins du disque
            if not v.small:
                cx, cy = v.p(ell[0], ell[1])
                for (dx, dy) in ((-1, 1), (0, 1), (1, 1)):
                    for k in range(round(v.r(ell[2])) - 1, round(v.r(ell[2])) + 1):
                        p = (round(cx + dx * k * 0.7), round(cy + dy * k * 0.75))
                        if cv.tag(*p) == "disque" and cv.get(*p) != F[1]:
                            cv.put(*p, DISC.shift(cv.get(*p), -1))
        # sourcils clairs en V entre les yeux, qui montent vers les aigrettes
        brow = [[(28, 30.5), (28.2, 23.5), (25, 18), (18, 15)], [(30, 30.5), (31, 22.5), (35.5, 16.8), (44.5, 13.5)]]
        for pts in brow:
            for (x, y) in curve(v.pts(pts)):
                cv.put(x, y, PALE[1], "sourcil")
                if not v.small:
                    cv.put(x + (1 if self.x64(x) > 29 else -1), y + 1, PALE[0], "sourcil")

    def eye(self, side: str) -> None:
        v, cv = self.v, self.cv
        cx, cy, rx, ry = EYES[side]
        m = ellipse(*v.ell(cx, cy, rx, ry))
        ex, ey = v.p(cx, cy)
        r = v.r(ry)
        for (x, y) in m:
            dy = (y + 0.5 - ey) / r
            cv.put(x, y, IRIS[2] if dy > 0.35 else (IRIS[1] if dy > -0.45 else IRIS[0]), "œil")
        for (x, y) in border(m):
            cv.put(x, y, OL, "œil")
        # grosse pupille noire, double éclat
        pr = v.r(2.5 if side == "near" else 2.1)
        for (x, y) in ellipse(ex + 0.2, ey + 0.3, pr, pr * 1.05):
            cv.put(x, y, OL, "œil")
        gx, gy = round(ex - pr * 0.7), round(ey - pr * 0.6)
        cv.put(gx, gy, SPEC, "œil")
        if not v.small and side == "near":
            cv.put(gx + 1, gy, SPEC, "œil")
            cv.put(gx + 3, gy + 3, PALE[1], "œil")
        # paupière : une ligne sombre qui coupe le haut (regard calme et perçant)
        lid = round(ey - r * 0.62)
        for (x, y) in m:
            if y < lid:
                cv.put(x, y, F[2] if (x, y) not in border(m) else OL, "œil")
            elif y == lid and (x, y) not in border(m):
                cv.put(x, y, OL, "œil")

    def beak(self) -> None:
        v, cv = self.v, self.cv
        m = polygon(v.pts([(26.4, 29.5), (31, 29.5), (30.6, 33), (28.4, 37.8), (27.2, 35), (26.2, 32)]))
        cv.paint(m, lambda x, y: BEAK[1] if self.x64(x) < 28.8 else BEAK[0], OL, OL, tag="bec")
        if not v.small:
            cv.put(*v.px(27.6, 30.5), "Acier 5")

    def monocle(self) -> None:
        """Monocle d'or sur l'œil proche, chaînette qui descend jusqu'au gorgerin."""
        v, cv = self.v, self.cv
        cx, cy, rx, ry = EYES["near"]
        ring = border(ellipse(*v.ell(cx, cy, rx + 1.6, ry + 1.6)))
        for (x, y) in ring:
            up_left = self.x64(x) < cx and (y + 0.5) < v.p(0, cy)[1]
            cv.put(x, y, GOLD[2] if up_left else GOLD[1], "monocle")
        if v.small:
            return
        # reflet sur le verre, en haut à gauche
        for (x, y) in ((35, 22), (36, 21)):
            p = v.px(x, y)
            if cv.tag(*p) == "œil" and cv.get(*p) != OL:
                cv.put(*p, PALE[1])
        for i, (x, y) in enumerate(curve(v.pts([(45.5, 31.5), (47, 37), (45.5, 42), (42, 45.5)]))):
            if cv.tag(x, y) not in ("monocle",):
                cv.put(x, y, GOLD[1] if i % 2 else GOLD[0], "chaîne")


def draw(cv: Canvas, view: View) -> None:
    art = Bubos(cv, view)
    art.coat()
    art.head()
    art.face()
    art.eye("far")
    art.eye("near")
    art.beak()
    art.gorget()
    art.monocle()


def portrait() -> Canvas:
    cv = Canvas(64, 64)
    draw(cv, View())
    cv.subject = cv.opaque()
    return cv


VIGNETTE_MERGE = {
    "Roux 1": "Contour 1", "Roux 7": "Roux 6", "Gris 11": "Gris 8", "Gris 7": "Gris 8", "Marine 1": "Contour 1",
    "Acier 1": "Contour 1", "Acier 6": "Acier 5", "Acier 7": "Acier 5", "Acier 2": "Acier 3", "Or 1": "Roux 3",
    "Acier 4": "Acier 3", "Marine 4": "Marine 3",
}


def vignette() -> Canvas:
    view = View(k=0.7, cx=32, cy=27, ox=18, oy=17)
    cv = Canvas(36, 36, "Acier 4")
    for y in range(36):
        for x in range(36):
            if y >= 30 or (y >= 28 and (x + y) % 2 == 0):
                cv.put(x, y, "Acier 3", "fond")
    subject = Canvas(36, 36)
    draw(subject, view)
    cv.paste(subject)
    cv.recolor(cv.opaque(), lambda c: VIGNETTE_MERGE.get(c, c))
    cv.subject = subject.opaque()
    return cv
