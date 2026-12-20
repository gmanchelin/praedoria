"""Crécerelle Éclaireuse : petite crécerelle éclaireuse perchée sur un pieu du marais (illustration 112×96,
vignette 36×36).

Pose perchée et lisible (leçon du faucon) : tête, poitrine, une seule aile repliée en trois grandes masses
(couvertures, rémiges, pointes sombres), longue queue barrée, serres sur le pieu. Tournée vers la gauche.
Calotte d'acier cerclée d'or et petite aigrette rousse, foulard roux, carquois sur le dos (l'éclaireuse
est archère). Le même dessin sert à la vignette (kit.View).
"""
from __future__ import annotations

import kit
from px import (OUTLINE, Canvas, Ellipsoids, Ramp, band, border, compose, curve, despeckle, ellipse, polygon,
                sprite, stroke)
from kit import View, polished_steel

PEUPLE = "oiseaux"
W, H = 112, 96
HORIZON = 70

OL = OUTLINE
BACK = Ramp(["Roux 2", "Roux 3", "Roux 4", "Roux 5"])          # dos et aile roux
CREAM = Ramp(["Roux 5", "Roux 6", "Roux 7"])                    # poitrine et joues crème
GREY = Ramp(["Acier 2", "Acier 3", "Acier 4", "Acier 5"])       # tête et queue gris bleuté
DARK = "Contour 3"                                              # taches, moustache, pointes des ailes
WOOD = Ramp(["Bois 1", "Bois 2", "Bois 3", "Bois 4"])
GOLD = ("Or 1", "Or 3", "Or 5")

HEAD = [(50, 28, 11.5, 10.5), (45, 32, 7, 6)]
BODY = (60, 52, 13, 20, -14)
WING = [(64, 37), (72, 40), (77, 50), (78.5, 62), (77, 74), (73, 82), (69, 76), (64, 62), (61, 48)]
TAIL = [(65, 66), (72, 68), (83, 86), (80, 90), (74, 91), (64, 76)]
POST = (51, 73.5, 15, 26)                                         # x, y, largeur, hauteur
QUIVER = ((71, 48), (77, 28))


class Kestrel:
    def __init__(self, cv: Canvas, view: View) -> None:
        self.cv, self.v = cv, view

    def to(self, x: int, y: int) -> tuple[float, float]:
        v = self.v
        return (x + 0.5 - v.ox) / v.k + v.cx, (y + 0.5 - v.oy) / v.k + v.cy

    def post(self) -> None:
        v, cv = self.v, self.cv
        x, y, w, h = POST
        m = polygon(v.pts([(x, y + 2), (x + 3, y), (x + w - 2, y + 0.5), (x + w, y + 2.5), (x + w, y + h),
                           (x, y + h)]))
        form = Ellipsoids([v.ell(x + w / 2, y + h, w * 0.7, h * 1.4)], bulge=0.3)
        cv.paint(m, lambda px, py: band(form.lit(px, py), WOOD[1:], [0.4, 0.75]), WOOD[0], tag="pieu")
        if not v.small:
            for gx in (x + 4, x + 8.5):                     # veines du bois
                for (px, py) in curve(v.pts([(gx, y + 5), (gx + 0.5, y + 14), (gx - 0.4, y + h)])):
                    if cv.tag(px, py) == "pieu" and cv.get(px, py) != WOOD[0]:
                        cv.put(px, py, WOOD.shift(cv.get(px, py), -1))
            for (px, py) in curve(v.pts([(x + 1, y + 2), (x + w - 1, y + 2.5)])):   # dessus éclairé
                if cv.tag(px, py) == "pieu":
                    cv.put(px, py, WOOD[3])

    def quiver(self) -> None:
        v, cv = self.v, self.cv
        if v.small:
            return
        tube = stroke(v.pts(list(QUIVER)), 5.0)
        qf = Ellipsoids([v.ell(75, 38, 4, 13, 18)], bulge=0.3)
        cv.paint(tube, lambda x, y: band(qf.lit(x, y), WOOD[1:], [0.4, 0.75]), WOOD[0], tag="carquois")
        # empennages des flèches qui dépassent : trois plumes rousses et grises
        for (fx, fy), c in (((74.5, 19.5), BACK[3]), ((78, 18.5), GREY[3]), ((81.5, 20.5), BACK[2])):
            cv.stamp(sprite([
                ".cc.",
                "cCCc",
                "cCCc",
                "cCCc",
                ".OO.",
                ".OO.",
            ], {"c": c, "C": BACK[1] if c != GREY[3] else GREY[1], "O": WOOD[0]}, *v.px(fx - 1.5, fy)), "flèche")

    def tail(self) -> None:
        v, cv = self.v, self.cv
        m = polygon(v.pts(TAIL))
        tf = Ellipsoids([v.ell(74, 78, 8, 12, -35)], bulge=0.3)
        cv.paint(m, lambda x, y: band(tf.lit(x, y), GREY[1:], [0.4, 0.75]), OL, tag="queue")
        # barre noire au bout de la queue, liseré clair
        for (x, y) in m:
            Y = self.to(x, y)[1]
            if 83 <= Y < 87:
                cv.put(x, y, DARK, "queue")
            elif Y >= 87 and (x, y) not in border(m):
                cv.put(x, y, CREAM[2], "queue")

    def body(self) -> None:
        v, cv = self.v, self.cv
        m = Ellipsoids([v.ell(*BODY)]).mask()
        form = Ellipsoids([v.ell(*BODY)], bulge=0.25)

        def tone(x: int, y: int) -> str:
            X, Y = self.to(x, y)
            lit = form.lit(x, y)
            if X < 60 + (Y - 52) * 0.25:                       # poitrine crème, devant
                return band(lit, CREAM, [0.35, 0.7])
            return band(lit, BACK, [0.2, 0.5, 0.8])

        cv.paint(m, tone, OL, tag="corps")
        if not v.small:
            # gouttes sombres sur la poitrine, taches sur le dos
            for (x, y) in ((52, 48), (55, 52), (51, 56), (55, 60), (53, 64), (58, 45), (57, 67)):
                p = v.px(x, y)
                if cv.tag(*p) == "corps" and cv.get(*p) in CREAM:
                    cv.put(*p, BACK[1])
                    cv.put(p[0], p[1] + 1, BACK[1])
        # serres jaunes agrippées au pieu
        for (fx, fy) in ((55, 71.5), (61, 72)):
            x, y = v.px(fx, fy)
            if v.small:
                cv.stamp(sprite(["YY", "OO"], {"Y": GOLD[2], "O": OL}, x, y), "serre")
            else:
                cv.stamp(sprite([
                    ".YY..",
                    "YyyY.",
                    "OyOyO",
                    "O.O.O",
                ], {"Y": GOLD[2], "y": GOLD[1], "O": OL}, x - 1, y), "serre")

    def wing(self) -> None:
        """Aile repliée : trois grandes masses lisibles, pas de plumes une à une."""
        v, cv = self.v, self.cv
        m = polygon(v.pts(WING))
        wf = Ellipsoids([v.ell(70, 55, 10, 24, -8)], bulge=0.25)

        def tone(x: int, y: int) -> str:
            X, Y = self.to(x, y)
            lit = wf.lit(x, y)
            if Y > 66 - (X - 64) * 0.2:                        # pointes des rémiges, sombres
                return band(lit, [DARK, GREY[0], GREY[1]], [0.5, 0.85])
            if Y > 52:                                         # rémiges secondaires
                return band(lit, BACK[:3], [0.35, 0.72])
            return band(lit, BACK[1:], [0.3, 0.7])             # couvertures

        cv.paint(m, tone, OL, OL, tag="aile")
        if not v.small:
            # bords des masses : arête claire au-dessus, ombre dessous ; deux encoches de plumes
            for (x, y) in sorted(m - border(m)):
                below = cv.get(x, y + 1)
                here = cv.get(x, y)
                if (x, y + 1) in m and here != below and here in BACK and (below in BACK[:2] or below in (DARK, GREY[0], GREY[1])):
                    cv.put(x, y + 1, OL if below == DARK else BACK[0])
            for (x, y) in ((70, 44), (74, 47), (67, 50), (72, 56), (76, 58)):
                p = v.px(x, y)
                if cv.tag(*p) == "aile" and cv.get(*p) in BACK:
                    cv.put(*p, DARK)
            for pts in ([(68, 66), (70, 76)], [(72, 66), (73.5, 77)]):     # séparation des pointes
                for (x, y) in curve(v.pts(pts)):
                    if cv.tag(x, y) == "aile" and cv.get(x, y) != OL:
                        cv.put(x, y, OL)

    def head(self) -> None:
        v, cv = self.v, self.cv
        m = Ellipsoids([v.ell(*e) for e in HEAD]).mask()
        form = Ellipsoids([v.ell(50, 28, 13, 12)], bulge=0.2)

        def tone(x: int, y: int) -> str:
            X, Y = self.to(x, y)
            lit = form.lit(x, y)
            if Y > 27 + (X - 44) * 0.15 and X < 54:            # joue et gorge crème
                return band(lit, CREAM, [0.3, 0.66])
            return band(lit, GREY[1:], [0.3, 0.66])

        cv.paint(m, tone, OL, OL, tag="tête")
        despeckle(cv, m - border(m), keep=(OL,))
        # moustache noire sous l'œil (la « larme » des crécerelles)
        for (x, y) in curve(v.pts([(45, 31), (46, 35), (46.5, 38)])):
            if (x, y) in m:
                cv.put(x, y, DARK, "tête")
                if not v.small and (x + 1, y) in m:
                    cv.put(x + 1, y, DARK, "tête")
        # bec crochu gris, cire jaune
        beak = polygon(v.pts([(41, 25.5), (37, 26.5), (34.6, 29.5), (34.4, 33), (36, 31.6), (39, 31), (41.5, 30.5)]))
        cv.paint(beak, lambda x, y: GREY[3] if self.to(x, y)[1] < 28.5 else GREY[1], OL, OL, tag="bec")
        for (x, y) in curve(v.pts([(41, 25.8), (41.6, 30.2)])):
            cv.put(x, y, GOLD[2], "bec")
        # œil
        if v.small:
            cv.stamp(sprite([
                ".yy.",
                "yKKy",
                "ywKy",
                ".yy.",
            ], {"y": GOLD[2], "K": OL, "w": "Gris 11"}, *v.px(42.5, 22.5)), "œil")
        else:
            kit.raptor_eye(cv, *v.px(41.5, 21.5), ring=(GOLD[1], GOLD[2]))

    def scarf(self) -> None:
        """Foulard roux noué au cou, un pan qui flotte en arrière."""
        v, cv = self.v, self.cv
        knot = polygon(v.pts([(46, 38), (52, 36.5), (60, 37), (63, 40), (58, 43), (50, 43.5), (45.5, 41.5)]))
        tail = polygon(v.pts([(60, 38), (68, 39), (75, 42.5), (71, 44), (66, 43.5), (61, 42.5)]))
        sf = Ellipsoids([v.ell(55, 40, 10, 4)], bulge=0.3)
        for m in (tail, knot):
            cv.paint(m, lambda x, y: band(sf.lit(x, y), ["Rouge 1", "Rouge 2", "Rouge 3"], [0.3, 0.7]), OL,
                     tag="foulard")

    def helm(self) -> None:
        v, cv = self.v, self.cv
        dome = {(x, y) for (x, y) in ellipse(*v.ell(51, 22.5, 11, 8.5)) if self.to(x, y)[1] < 22.5}
        hf = Ellipsoids([v.ell(51, 22, 11, 8.5)], bulge=0.1)
        cv.paint(dome, polished_steel(hf, 0.0), OL, OL, tag="casque")
        for (x, y) in dome:                                    # cercle d'or au bas de la calotte
            if (x, y + 1) not in dome and (x, y) not in border(dome) | {(x, y) for (x, y) in dome if cv.get(x - 1, y) is None}:
                cv.put(x, y, GOLD[2] if self.to(x, y)[0] < 50 else GOLD[1], "or")
        # petite aigrette rousse à l'arrière
        tuft = polygon(v.pts([(57, 15.5), (62, 9.5), (66, 7.5), (64.5, 12), (61, 17.5)]))
        cv.paint(tuft, lambda x, y: BACK[3] if self.to(x, y)[1] < 12 else BACK[2], OL, tag="aigrette")


def draw(cv: Canvas, view: View) -> None:
    art = Kestrel(cv, view)
    art.post()
    art.quiver()
    art.tail()
    art.body()
    art.wing()
    art.head()
    art.scarf()
    art.helm()


def illustration() -> Canvas:
    bg = kit.swamp(W, H, horizon=HORIZON, seed=21)
    fg = Canvas(W, H)
    draw(fg, View())
    fg.outline({"pieu": WOOD[0], "carquois": WOOD[0]}, default=OL)
    return compose(bg, fg)


VIGNETTE_MERGE = {"Gris 11": "Roux 7", "Contour 3": "Contour 1", "Roux 2": "Roux 3", "Acier 5": "Acier 4",
                  "Rouge 3": "Rouge 2", "Or 1": "Or 3", "Bois 1": "Contour 1", "Bois 4": "Bois 3",
                  "Brume 2": "Brume 1", "Acier 7": "Acier 6", "Acier 1": "Contour 1"}


def vignette() -> Canvas:
    view = View(k=0.95, cx=52, cy=32, ox=18, oy=20)
    cv = Canvas(36, 36, "Brume 1")
    for y in range(36):
        for x in range(36):
            if y >= 31:
                cv.put(x, y, "Gris 3", "fond")
            elif y >= 28 and (x * 5 + y * 3) % 9 < 5:
                cv.put(x, y, "Étoffe 5", "fond")
    fg = Canvas(36, 36)
    draw(fg, view)
    fg.outline({"pieu": WOOD[0]}, default=OL)
    cv.paste(fg)
    cv.recolor(cv.opaque(), lambda c: VIGNETTE_MERGE.get(c, c))
    cv.subject = fg.opaque()
    return cv
