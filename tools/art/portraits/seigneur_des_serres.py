"""Eprex, Seigneur des Serres : un aigle royal seigneur de guerre (portrait 64×64 et vignette 36×36).

En buste, 3/4 tourné vers la gauche (les Oiseaux regardent vers la gauche). Bec crochu jaune et noir,
arcade sourcilière lourde qui durcit le regard, plumage brun sombre, camail doré sur la nuque. Demi-casque
d'acier poli cerclé d'or et cimier de plumes rousses, gorgerin, grandes épaulières, cape pourpre.
Le même dessin sert aux deux échelles (kit.View).
"""
from __future__ import annotations

from px import (Canvas, Ellipsoids, Ramp, band, border, curve, despeckle, ellipse, polygon, ramp, sprite,
                stroke)
from kit import View, polished_steel

PEUPLE = "oiseaux"

OL = "Contour 1"
F = Ramp(["Roux 1", "Roux 2", "Roux 3", "Roux 4"])          # plumage brun sombre : contour → lumière
NAPE = Ramp(["Roux 3", "Roux 4", "Roux 5", "Roux 6", "Roux 7"])   # camail doré
BEAK = Ramp(["Acier 2", "Acier 3", "Acier 5"])              # pointe du bec, corne sombre
CERE = Ramp(["Or 1", "Or 3", "Or 5"])                        # cire et bec jaunes
ST = ramp("Acier")                                           # acier poli
CAPE = ramp("Rouge", 1, 2, 3)
SPEC = "Gris 11"

# ---------------------------------------------------------------- formes, repère du 64×64
HEAD = [(36, 25, 13.5, 12.5), (28, 29.5, 9, 8), (40, 34, 10, 7)]
HELM = (36.5, 22, 14.5, 10.5)
HELM_RIM = [(21, 21.5), (27, 19), (34, 19), (42, 19.6), (48, 21.5), (51, 24.5)]
BEAK_UP = [(25, 21.6), (20, 21.6), (14.5, 23.5), (10.5, 27), (8, 31.5), (7.6, 36), (9, 39.2), (10.6, 37.4),
           (11.6, 34), (14, 31.8), (19, 31), (24.5, 31.6)]
BEAK_LOW = [(13, 33.2), (19, 32.2), (24.5, 33), (22, 35.4), (16.5, 35.6)]
CAPE_OUT = [(0, 66), (0.5, 54), (5, 46.5), (16, 42.5), (48, 42.5), (59, 46.5), (63.5, 54), (64, 66)]
CHEST = [(17, 66), (18.5, 53), (24, 46.5), (42, 46.5), (47, 52), (49, 66)]
GORGET = [(20, 43), (28, 45.5), (38, 46), (46, 44), (50, 42), (52, 46.5), (46, 50.5), (36, 52), (26, 51),
          (19.5, 48)]
PLUME = [(41, 7), (46, 3), (52.5, 2), (58, 5), (61.5, 11), (62.5, 18), (61.5, 25)]
EYE = (25, 23)                                  # coin haut gauche de l'œil (8×8)


HEAD_K = 1.3                                    # la tête est dessinée plus grande que le corps (buste « chibi »)


class Eprex:
    def __init__(self, cv: Canvas, view: View) -> None:
        self.cv, self.body = cv, view
        ox, oy = view.p(35, 31.5)
        self.v = View(view.k * HEAD_K, 33, 30, ox, oy)   # repère de la tête

    def steel(self, mask: set, ell: tuple[float, ...], extra: float = 0.0, tag: str = "acier",
              bulge: float = 0.08, view: View | None = None) -> None:
        form = Ellipsoids([(view or self.body).ell(*ell)], bulge=bulge)
        self.cv.paint(mask, polished_steel(form, extra, spec=SPEC), OL, OL, tag=tag)

    # -- cape et corps
    def cape(self) -> None:
        v, cv = self.body, self.cv
        m = polygon(v.pts(CAPE_OUT))
        form = Ellipsoids([v.ell(30, 60, 36, 18)], bulge=0.4)
        cv.paint(m, lambda x, y: band(form.lit(x, y), CAPE, [0.35, 0.75]), OL, tag="cape")
        if v.small:
            return
        for pts in ([(8, 50), (6, 58), (5, 66)], [(57, 50), (59, 58), (60, 66)]):
            for (x, y) in curve(v.pts(pts)):
                if cv.tag(x, y) == "cape" and cv.get(x, y) != OL:
                    cv.put(x, y, CAPE[0])
                    if cv.tag(x - 1, y) == "cape" and cv.get(x - 1, y) != OL:
                        cv.put(x - 1, y, CAPE[2])

    def chest(self) -> None:
        v, cv = self.body, self.cv
        m = polygon(v.pts(CHEST))
        self.steel(m, (31, 56, 17, 13), 0.0, "cuirasse", bulge=0.3)
        # arête médiane de la cuirasse et liseré d'or
        if not v.small:
            for (x, y) in curve(v.pts([(30, 47), (29.5, 56), (29, 66)])):
                if cv.tag(x, y) == "cuirasse" and cv.get(x, y) != OL:
                    cv.put(x, y, ST[5])
                    if cv.tag(x + 1, y) == "cuirasse":
                        cv.put(x + 1, y, ST[2])

    def gorget(self) -> None:
        v, cv = self.body, self.cv
        m = polygon(v.pts(GORGET))
        self.steel(m, (35, 46, 18, 6), 0.08, "gorgerin", bulge=0.25)
        for (x, y) in m:                                   # bord du haut roulé, liseré d'or
            if (x, y - 1) not in m and (x, y + 1) in m and (x, y) not in border(m):
                cv.put(x, y, CERE[2] if x < v.p(34, 0)[0] else CERE[1], "or")
        if not v.small:
            for (x, y) in ((25, 48), (34, 49), (43, 47)):
                cv.put(*v.px(x, y), CERE[2])
                cv.put(*v.px(x + 1, y + 1), CERE[0])

    def pauldrons(self) -> None:
        """Épaulières anguleuses : trois lames sur l'épaule proche (à droite), une sur la lointaine."""
        v, cv = self.body, self.cv
        plates = [
            ([(1, 52), (6, 47.5), (15, 46), (23, 48.5), (20, 53), (10, 53.5), (2, 56)], (12, 52, 14, 9), 0.0),
            ([(40, 55), (48, 51.5), (58, 52), (64, 56), (64, 60), (54, 57.5), (42, 59)], (52, 58, 14, 8), 0.0),
            ([(38, 50.5), (47, 46.5), (58, 47), (64, 51), (64, 55.5), (53, 53), (40, 54.5)], (52, 53, 15, 8), 0.08),
            ([(35, 46), (45, 41), (56, 41), (63, 45), (62.5, 50.5), (50, 48.5), (38, 50)], (50, 47, 16, 9), 0.16),
        ]
        for pts, ell, extra in plates:
            m = polygon(v.pts(pts))
            self.steel(m, ell, extra, "épaulière", bulge=0.12)
            if not v.small:
                for (x, y) in m:                           # liseré roux au bas de chaque lame
                    if (x, y + 1) not in m and (x, y) not in border(m) and (x, y - 1) in m:
                        cv.put(x, y, NAPE[1], "liseré")
                for (x, y) in m:                           # arête vive en haut de la lame
                    if (x, y - 1) not in m and (x, y) not in border(m) or (
                            (x, y - 2) not in m and (x, y - 1) in m and (x, y - 1) in border(m) and (x, y) not in border(m)):
                        if cv.get(x, y) in ST[2:5]:
                            cv.put(x, y, ST[5])
        for (x, y) in ((46, 43.5), (57, 44), (12, 48.5)):  # rivets d'or
            cv.put(*v.px(x, y), CERE[2])
            if not v.small:
                cv.put(*v.px(x + 1, y + 1), CERE[0])

    # -- tête
    def head(self) -> set:
        v, cv = self.v, self.cv
        form = Ellipsoids([v.ell(*e) for e in HEAD])
        head = form.mask()
        light = Ellipsoids([v.ell(35, 27, 17, 15)], bulge=0.2)

        def tone(x: int, y: int) -> str:
            return band(light.lit(x, y), F[1:], [0.38, 0.74])

        cv.paint(head, tone, OL, OL, tag="tête")
        # camail doré : nuque et joue arrière, en mèches pointues qui descendent
        nape = polygon(v.pts([(42, 19), (47, 17), (51.5, 21), (53.5, 28), (54, 35), (52.5, 41), (50, 37.5),
                              (48.5, 42.5), (46, 38), (44, 42), (43, 34), (41, 27)]))
        nf = Ellipsoids([v.ell(46, 28, 10, 14)], bulge=0.25)
        cv.paint(nape, lambda x, y: band(nf.lit(x, y), NAPE[1:], [0.25, 0.55, 0.85]), OL, tag="camail")
        if not v.small:
            # mèches : un trait sombre entre deux plumes, pointe claire
            for pts in ([(46.5, 24), (48, 32), (47.5, 39)], [(50, 24), (51.5, 31), (51, 37)]):
                for (x, y) in curve(v.pts(pts)):
                    if cv.tag(x, y) == "camail" and cv.get(x, y) != OL:
                        cv.put(x, y, NAPE.shift(cv.get(x, y), -2))
        # plumes de la joue : petites écailles sombres
        if not v.small:
            for (x, y) in ((33, 33), (36, 35), (31, 36), (38, 31), (35, 38), (42, 37)):
                p = v.px(x, y)
                if cv.tag(*p) == "tête" and cv.get(*p) != OL:
                    cv.put(*p, F.shift(cv.get(*p), -1))
                    cv.put(p[0] - 1, p[1] - 1, F.shift(cv.get(p[0] - 1, p[1] - 1), 1)
                           if cv.tag(p[0] - 1, p[1] - 1) == "tête" and cv.get(p[0] - 1, p[1] - 1) != OL
                           else cv.get(p[0] - 1, p[1] - 1))
        despeckle(cv, head - border(head), keep=(OL,))
        if not v.small:
            # écailles des plumes : petits chevrons sombres en quinconce, seulement dans la lumière
            for (x, y) in sorted(head - border(head)):
                if cv.tag(x, y) == "tête" and y % 3 == 0 and (x + (y // 3) * 2) % 5 == 0 \
                        and cv.get(x, y) in (F[2], F[3]):
                    cv.put(x, y, F.shift(cv.get(x, y), -1))
            # mèches du camail : un trait sombre toutes les trois colonnes
            for (x, y) in sorted(nape - border(nape)):
                if (x + y // 4) % 3 == 0 and cv.get(x, y) in NAPE[2:]:
                    cv.put(x, y, NAPE.shift(cv.get(x, y), -1))
            # passage du brun au doré : une rangée sombre au bord avant du camail
            for (x, y) in nape:
                if cv.tag(x - 1, y) == "tête" and cv.get(x, y) != OL:
                    cv.put(x, y, NAPE[0])
        return head

    def beak(self) -> None:
        v, cv = self.v, self.cv
        up = polygon(v.pts(BEAK_UP))
        low = polygon(v.pts(BEAK_LOW))
        lf = Ellipsoids([v.ell(17, 27, 10, 6.5, -20)], bulge=0.2)
        cv.paint(low, lambda x, y: CERE[0], OL, OL, tag="bec")

        def tone(x: int, y: int) -> str:
            X = (x + 0.5 - v.ox) / v.k + v.cx
            lit = lf.lit(x, y)
            if X < 13.5:                                   # pointe noire du crochet
                return band(lit, BEAK, [0.45, 0.85])
            return band(lit, CERE, [0.3, 0.72])

        cv.paint(up, tone, OL, OL, tag="bec")
        # arête du bec éclairée, commissure sombre jusque sous l'œil
        if not v.small:
            for (x, y) in curve(v.pts([(21, 23), (16, 24.5), (12.5, 27.5), (10, 31.5)])):
                if cv.tag(x, y) == "bec" and cv.get(x, y) != OL:
                    cv.put(x, y, BEAK[2] if self.x64(x) < 13.5 else CERE[2])
            cv.put(*v.px(19.5, 26), OL)                    # narine
            cv.put(*v.px(20.5, 26), OL)
        for (x, y) in curve(v.pts([(14, 32.6), (20, 32), (27, 32.8)])):
            if cv.tag(x, y) in ("bec", "tête"):
                cv.put(x, y, OL)

    def x64(self, x: int) -> float:
        return (x + 0.5 - self.v.ox) / self.v.k + self.v.cx

    def eye(self) -> None:
        v, cv = self.v, self.cv
        if v.small:
            x, y = v.px(24.5, 22.5)
            cv.stamp(sprite([
                "yyyy.",
                "yKKKy",
                "ywKKy",
                "yKKYy",
                ".yYy.",
            ], {"y": CERE[1], "Y": CERE[2], "K": OL, "w": SPEC}, x, y), "œil")
        else:
            x, y = v.px(24.2, 21.6)
            cv.stamp(sprite([
                "...yyyy...",
                ".yyYYYYyy.",
                "yYYKKKKYYy",
                "yYKwwKKKYy",
                "yYKwKKKKYy",
                "yYKKKKKKYy",
                "yLYKKKKYLy",
                ".yLLYYLLy.",
                "...yyyy...",
            ], {"y": CERE[0], "Y": CERE[1], "L": CERE[2], "K": OL, "w": SPEC}, x, y), "œil")
        # garde du casque sur l'arcade : une corniche d'acier qui coupe le haut de l'œil (regard dur)
        guard = polygon(v.pts([(21.5, 21.5), (27, 19), (35, 19.5), (36, 22.5), (31, 23.2), (26.5, 24.4),
                               (22.5, 24.6)]))
        self.steel(guard, (29, 19, 9, 5), 0.0, "casque", bulge=0.1, view=v)
        for (x, y) in guard:
            if (x, y + 1) not in guard and cv.tag(x, y + 1) in ("œil", "tête", "bec"):
                cv.put(x, y + 1, OL, "arcade")

    # -- casque et cimier
    def helm(self) -> None:
        v, cv = self.v, self.cv
        rim = curve(v.pts(HELM_RIM))
        rim_y = {}
        for (x, y) in rim:
            rim_y[x] = min(rim_y.get(x, 99), y)
        dome = {(x, y) for (x, y) in ellipse(*v.ell(*HELM)) if x in rim_y and y <= rim_y[x]}
        self.steel(dome, HELM, -0.22, "casque", bulge=0.1, view=v)
        for (x, y) in rim:                                   # cercle d'or au bas du casque
            if (x, y) in dome or (x, y - 1) in dome:
                cv.put(x, y, CERE[2] if x < v.p(36, 0)[0] else CERE[1], "or")
                if not v.small and cv.tag(x, y + 1) in ("tête", "camail"):
                    c = cv.get(x, y + 1)
                    if c in F and c != OL:
                        cv.put(x, y + 1, F.shift(c, -1))
                    elif c in NAPE:
                        cv.put(x, y + 1, NAPE.shift(c, -1))
        # arête médiane, de l'avant vers la nuque : ligne claire, ombre franche à droite
        for (x, y) in curve(v.pts([(29.5, 13.5), (34, 11.6), (40, 11.8), (45.5, 14.5)])):
            if (x, y) in dome and (x, y) not in border(dome):
                cv.put(x, y, ST[6] if x < v.p(37, 0)[0] else ST[5])
                if (x, y + 1) in dome and (x, y + 1) not in border(dome):
                    cv.put(x, y + 1, ST[2])
        if not v.small:                                      # rivets sur le cercle
            for (x, y) in ((28, 18.6), (36, 18.3), (44, 19.6)):
                cv.put(*v.px(x, y), CERE[2])

    def plume(self) -> None:
        v, cv = self.body, self.cv
        crest = polygon(v.pts([(38, 9.5), (40.5, 4), (46, 0.6), (53.5, 0.2), (59, 2.6), (62.6, 7.6),
                                (63.8, 15), (63.4, 24), (61, 31), (60, 23), (58.4, 15.5), (55, 10.4),
                                (49.5, 8.2), (43.5, 9.6)]))
        form = Ellipsoids([v.ell(52, 10, 13, 14)], bulge=0.2)
        cv.paint(crest, lambda x, y: band(form.lit(x, y), ["Roux 2", "Roux 3", "Roux 4", "Roux 5"],
                                          [0.3, 0.55, 0.8]), OL, tag="cimier")
        if not v.small:
            # crins : des traits sombres qui suivent la courbe du cimier
            for pts in ([(42, 7), (48, 3.5), (55, 3.6), (60, 8), (61.5, 16), (61.5, 24)],
                        [(44.5, 8.3), (50.5, 6), (56, 7.4), (59.4, 12.5), (60.2, 19)]):
                for (x, y) in curve(v.pts(pts)):
                    if cv.tag(x, y) == "cimier" and cv.get(x, y) != OL:
                        cv.put(x, y, "Roux 2" if cv.get(x, y) != "Roux 2" else OL)
        # douille du cimier sur le casque
        x, y = v.px(40, 7)
        cv.put(x, y, CERE[2], "or")
        cv.put(x + 1, y, CERE[1], "or")
        if not v.small:
            cv.put(x, y + 1, CERE[1], "or")
            cv.put(x + 1, y + 1, CERE[0], "or")


def draw(cv: Canvas, view: View) -> None:
    art = Eprex(cv, view)
    art.cape()
    art.chest()
    art.head()
    art.gorget()
    art.pauldrons()
    art.beak()
    art.helm()
    art.plume()
    art.eye()


def portrait() -> Canvas:
    cv = Canvas(64, 64)
    draw(cv, View())
    cv.subject = cv.opaque()
    return cv


VIGNETTE_MERGE = {
    "Roux 1": "Contour 1", "Roux 7": "Roux 6", "Acier 1": "Contour 1", "Acier 7": "Acier 6",
    "Gris 11": "Acier 6", "Rouge 3": "Rouge 2", "Or 1": "Or 3", "Acier 4": "Acier 3", "Roux 2": "Roux 3",
}


def vignette() -> Canvas:
    view = View(k=0.66, cx=32, cy=27, ox=19, oy=18)
    cv = Canvas(36, 36, "Acier 5")
    for y in range(36):                     # fond : ciel pâle, horizon bas plus sombre
        for x in range(36):
            if y >= 29 or (y >= 27 and (x + y) % 2 == 0):
                cv.put(x, y, "Acier 4", "fond")
    subject = Canvas(36, 36)
    draw(subject, view)
    cv.paste(subject)
    cv.recolor(cv.opaque(), lambda c: VIGNETTE_MERGE.get(c, c))
    cv.subject = subject.opaque()
    return cv
