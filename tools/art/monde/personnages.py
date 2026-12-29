"""Les habitants : une planche de 32×32 par image, data/images/monde/personnages/<apparence>.png (96×128).

Colonnes : debout, un pas, l'autre pas. Lignes : de face, de dos, vers la droite, vers la gauche (le miroir de
la droite). Un corps se monte par morceaux (jambes, habit, bras, tête), chacun avec son contour ; les pieds
touchent la dernière ligne, et les lignes du haut restent libres pour les chapeaux.
"""
from __future__ import annotations

from terrain import Canvas, OUT, ellipse, line, outer, polygon, rect_mask, save_strict

SIZE = 32
INK = "contour_2"

SKINS = {
    "vert": ("jade_2", "jade_3", "jade_4", "jade_6"), "orange": ("rainette_3", "rainette_4", "rainette_5", "matin_4"),
    "bleu": ("dendrobate_2", "dendrobate_3", "dendrobate_4", "dendrobate_5"), "jaune": ("jaune_1", "jaune_2", "jaune_3", "jaune_4"),
    "brun": ("brun_3", "brun_4", "brun_5", "brun_6"), "rose": ("laque_rouge_1", "axolotl_1", "axolotl_2", "gris_11"),
    "sauge": ("sauge_3", "sauge_5", "sauge_7", "sauge_9"), "violet": ("violet_4", "violet_5", "magie_2", "gris_8"),
}
CLOTHS = {
    "indigo": ("dendrobate_1", "dendrobate_2", "dendrobate_3"), "laque": ("rainette_1", "rainette_2", "rainette_3"),
    "blanc": ("gris_5", "gris_7", "gris_10"), "ocre": ("or_1", "or_3", "or_5"), "gris": ("etoffe_2", "etoffe_3", "etoffe_4"),
    "sarcelle": ("tatouage_1", "portee_1", "portee_2"), "noir": ("laque_1", "laque_2", "laque_3"), "mauve": ("violet_3", "violet_4", "violet_5"),
    "vert": ("vase_3", "vase_4", "vase_5"), "bois": ("bois_2", "bois_3", "bois_4"),
}

# apparence : tête, peau, habit, ceinture, ce qui s'ajoute, enfant
PEOPLE = {
    "heros_guerrier": ("grenouille", "vert", "indigo", "rainette_4", ["bandeau", "katana"], False),
    "garde": ("grenouille", "orange", "laque", "or_3", ["kabuto", "lance"], False),
    "moine": ("salamandre", "jaune", "ocre", "roux_3", ["perles"], False),
    "marchande": ("grenouille", "bleu", "sarcelle", "or_5", ["paille"], False),
    "ancien": ("grenouille", "brun", "gris", "bois_2", ["taches", "barbe"], False),
    "enfant_vert": ("grenouille", "vert", "laque", "or_5", ["bandeau"], True),
    "enfant_rose": ("axolotl", "rose", "sarcelle", "gris_10", [], True),
    "pecheur": ("grenouille", "sauge", "indigo", "bois_4", ["paille"], False),
    "salamandre": ("salamandre", "orange", "vert", "gris_8", ["taches", "tablier"], False),
    "doyenne": ("grenouille", "sauge", "mauve", "or_3", ["chignon", "tatouage"], False),
    "scribe": ("grenouille", "jaune", "noir", "gris_7", [], False),
    "forgeron": ("grenouille", "brun", "noir", "roux_3", ["taches", "bandeau", "tablier"], False),
    "apprentie": ("grenouille", "orange", "bois", "roux_5", ["bandeau"], False),
    "cuisiniere": ("grenouille", "vert", "ocre", "gris_8", ["tablier"], False),
    "jeune_pecheur": ("grenouille", "sauge", "sarcelle", "bois_4", ["bandeau"], False),
    "soigneuse": ("axolotl", "rose", "blanc", "jade_3", [], False),
    "blesse": ("grenouille", "vert", "gris", "bois_3", ["bandage"], False),
}
SPOTS = {"face": [(16, 9), (12, 12), (21, 12), (7, 15), (25, 14)], "dos": [(16, 10), (11, 13), (21, 12), (16, 16), (7, 15), (25, 15)],
         "profil": [(9, 12), (13, 10), (8, 16), (14, 15), (24, 12)]}


class Body:
    """Une image d'un personnage en cours de montage. dy : le corps se soulève d'un pixel à chaque pas."""

    def __init__(self, look: tuple, view: str, step: int):
        self.head, skin, cloth, self.belt, self.extras, self.child = look
        self.view, self.step = view, step
        self.s1, self.s2, self.s3, self.belly = SKINS[skin]
        self.c1, self.c2, self.c3 = CLOTHS[cloth]
        self.c = Canvas(SIZE, SIZE)
        self.dy = -1 if step else 0
        self.low = 4 if self.child else 0          # un enfant : la même tête, plus bas sur un corps plus court
        self.hy = self.dy + self.low

    def part(self, mask: set, color, ink: str = INK) -> None:
        for (x, y) in outer(mask):
            self.c.put(x, y, ink)
        self.c.fill(mask, color)

    def dots(self, points, color: str, dy: int) -> None:
        for (x, y) in points:
            self.c.put(x, y + dy, color)

    def build(self) -> Canvas:
        side = self.view == "profil"
        if self.view == "dos" and "lance" in self.extras:
            self.spear(28)
        self.legs_side() if side else self.legs_front()
        if side and "katana" in self.extras:       # le fourreau dépasse derrière lui
            self.sheath((2, 28), (13, 24))
        self.torso()
        if self.view == "dos" and "katana" in self.extras:
            self.sheath((6, 19), (24, 28))
        self.newt_head() if self.head != "grenouille" else self.frog_head()
        for name in self.extras:
            drawn = getattr(self, name, None)
            if drawn is not None:
                drawn()
        return self.c

    # -- le corps
    def legs_front(self) -> None:
        for foot, x in ((1, 11), (2, 18)):
            up = 2 if self.step == foot else 0
            self.part(rect_mask(x, 26 - up, 3, 4), self.c1)
            shoe = rect_mask(x - 1, 29 - up, 5, 2)
            self.part(shoe, lambda _, y, top=29 - up: self.s3 if y == top else self.s2)

    def legs_side(self) -> None:
        feet = ((13, 0), (16, 0)) if self.step == 0 else (((9, 1), (19, 0)) if self.step == 1 else ((10, 0), (18, 1)))
        for i, (x, up) in enumerate(feet):
            hip = 14 if i == 0 else 16
            leg = polygon([(hip - 1, 25), (hip + 3, 25), (x + 3, 30 - up), (x, 30 - up)])
            self.part(leg, self.c1)
            self.part(rect_mask(x, 29 - up, 5, 2), lambda _, y, top=29 - up: self.s3 if y == top else self.s2)

    def torso(self) -> None:
        d, top = self.dy, 19 + self.low + self.dy
        side = self.view == "profil"
        x0, x1 = (10, 21) if side else (9, 23)
        mask = polygon([(x0 + 1, top), (x1 - 1, top), (x1, 28 + d), (x0, 28 + d)])
        belt = 24 + d + self.low // 2

        def cloth(x: int, y: int) -> str:
            if belt <= y < belt + 2:
                return self.belt
            if y == belt + 2 or x in (x0, x1 - 1):
                return self.c1
            if y > belt and x % 4 == 1:            # les plis du bas
                return self.c1
            return self.c3 if y < belt and x0 + 2 < x < x0 + 6 else self.c2
        self.part(mask, cloth)
        if self.view == "face":                    # les pans croisés du kimono
            for k in range(belt - top):
                self.c.put(13 + k, top + k, self.c3)
                self.c.put(14 + k, top + k, self.c1)
                self.c.put(19 - k, top + k, self.c3) if k < 3 else None
                for x in range(14 + k + 1, 19 - k):
                    self.c.put(x, top + k, self.belly)
        swing = 0 if self.step == 0 else (1 if self.step == 1 else -1)
        if side:
            self.arm(15 + swing * 2, d)
        else:
            self.arm(8, d + max(0, swing))
            self.arm(24, d + max(0, -swing))

    def arm(self, x: int, d: int) -> None:
        y = 22 + self.low // 2 + d
        hand = ellipse(x, y + 3.5, 1.6, 1.6)
        self.part(hand, self.s2)
        self.part(ellipse(x, y, 2.6, 3.1), lambda px, py: self.c3 if py < y - 1 else (self.c1 if py > y + 1 else self.c2))

    # -- les têtes
    def skin(self, cy: float, ry: float):
        """La peau, claire en haut, sombre en bas : un ombrage que le miroir ne retourne pas."""
        def color(x: int, y: int) -> str:
            v = (y + 0.5 - cy) / ry + abs(x + 0.5 - 16) / 40
            return self.s3 if v < -0.25 else (self.s2 if v < 0.62 else self.s1)
        return color

    def band(self, head: set, rows: tuple[int, ...], colors: tuple[str, str]) -> None:
        for (x, y) in head:
            if y - self.hy in rows:
                self.c.put(x, y, colors[0] if y - self.hy < rows[-1] else colors[1])

    def forehead(self, head: set) -> None:
        h = self.hy
        if "taches" in self.extras:
            for (x, y) in SPOTS[self.view]:
                for p in ellipse(x, y + h, 1.7, 1.3):
                    if p in head:
                        self.c.put(*p, self.s1)
        if "bandeau" in self.extras:
            self.band(head, (10, 11, 12), ("rainette_4", "rainette_2"))
            if self.view == "face":
                self.c.rect(14, 10 + h, 4, 2, "gris_10")
        if "bandage" in self.extras:
            self.band(head, (9, 10, 11, 12), ("gris_10", "gris_7"))
            self.dots([(18, 10), (19, 10), (18, 11)], "rouge_3", h)

    def frog_head(self) -> None:
        h, view = self.hy, self.view
        side = view == "profil"
        cx = 17 if side else 16
        head = ellipse(cx, 14 + h, 12 if side else 12.6, 6.6)
        bumps = [(20, 8.6)] if side else [(9, 8.6), (23, 8.6)]
        for (ex, ey) in bumps:
            self.part(ellipse(ex, ey + h, 4.4, 4.2), self.s3)
        self.part(head, self.skin(14 + h, 6.6))
        self.forehead(head)
        for (ex, ey) in bumps:                      # le globe de l'œil se fond dans le crâne, sans trait
            self.c.fill({p for p in ellipse(ex, ey + h, 4.4, 4.2) if p[1] < 12 + h}, self.s3)
        if view == "dos":
            for (ex, ey) in bumps:
                self.c.fill({p for p in ellipse(ex, ey + h, 4.4, 4.2) if 9 + h < p[1] < 12 + h}, self.s2)
            self.dots([(16, y) for y in (13, 15, 17)] + [(15, y) for y in (13, 15, 17)], self.s1, h)
            return
        throat = {p for p in head if p[1] >= 17 + h and (not side or p[0] > 15)}
        self.c.fill(throat, self.belly)
        mouth = range(17, 28) if side else range(6, 26)
        for x in mouth:
            up = 1 if x in (mouth[0], mouth[-1]) else 0
            self.c.put(x, 17 + h - up, INK)
        for (ex, ey) in bumps:
            ox = 1 if side else 0
            self.c.fill(ellipse(ex + ox, ey + h, 3, 3), "gris_11")
            pupil = ex + 1 if side else (ex if ex < 16 else ex - 2)
            self.c.rect(int(pupil), 7 + h, 2, 4, "contour_1")
            self.c.put(int(pupil), 7 + h, "gris_11")
        self.dots([(26, 13)] if side else [(14, 14), (17, 14)], self.s1, h)

    def newt_head(self) -> None:
        h, view = self.hy, self.view
        side = view == "profil"
        cx = 17 if side else 16
        if self.head == "axolotl":
            for sx in ((-1,) if side else (-1, 1)):
                for (tx, ty) in ((8, -6), (9.5, 0), (8, 5)):
                    x0, y0 = cx + sx * 8, 12 + h + ty * 0.3
                    stem = set(line(x0, y0, x0 + sx * tx * 0.62, y0 + ty * 0.72))
                    stem |= {(x, y + 1) for x, y in stem}
                    self.part(stem, "rouge_3")
                    for (x, y) in list(stem)[::3]:
                        self.c.put(x, y, "axolotl_1")
        head = ellipse(cx, 12.5 + h, 10, 7.8)
        if side:
            head |= ellipse(22, 14.5 + h, 7, 5)
        self.part(head, self.skin(12.5 + h, 7.8))
        self.forehead(head)
        if view == "dos":
            self.dots([(x, y) for x in (15, 16) for y in (9, 11, 13, 15)], self.s1, h)
            return
        self.c.fill({p for p in head if p[1] >= 17 + h and (not side or p[0] > 16)}, self.belly)
        for x in (range(20, 28) if side else range(12, 20)):
            edge = x in ((20,) if side else (12, 19))
            self.c.put(x, 17 + h - (1 if edge else 0), INK)
        for ex in ((21,) if side else (9, 20)):
            self.c.fill({(ex + i, 11 + h + j) for i in range(3) for j in range(4)} - {(ex, 14 + h), (ex + 2, 14 + h)}, "contour_1")
            self.c.rect(ex, 11 + h, 1, 2, "gris_11")
        if self.head == "axolotl":                  # des joues roses
            self.dots([(18, 16), (19, 16)] if side else [(7, 16), (8, 16), (23, 16), (24, 16)], "laque_rouge_3", h)

    # -- ce qui s'ajoute
    def bandeau(self) -> None:                      # le nœud ; le bandeau lui-même passe sous les yeux
        if self.view == "face":
            return
        x, flutter = (16, 0) if self.view == "dos" else (5, self.step % 2)
        for k in range(5):
            lean = -k // 2 if self.view == "dos" else -k
            for i in (0, 1):
                self.c.put(x + lean + i, 12 + k + self.hy - flutter * (k // 3), "rainette_4" if i else "rainette_2")
            if self.view == "dos":
                self.c.put(x + 1 + k // 2, 12 + k + self.hy, "rainette_3")

    def sheath(self, start: tuple[int, int], end: tuple[int, int]) -> None:
        d = self.dy
        mask = {(x, y + d) for x, y in line(*start, *end)}
        mask |= {(x, y + 1) for x, y in mask}
        self.part(mask, lambda x, y: "laque_3" if (x, y - 1) not in mask else "laque_1")

    def katana(self) -> None:
        d = self.dy
        if self.view == "dos":
            hilt = [(3, 17), (4, 18)]
        elif self.view == "face":
            hilt = [(21, 24), (22, 23), (23, 22), (24, 21), (25, 20)]
        else:
            hilt = [(20, 22), (21, 22), (22, 21), (23, 21), (24, 20)]
        mask = {(x, y + d) for x, y in hilt} | {(x, y + 1 + d) for x, y in hilt}
        self.part(mask, lambda x, y: "gris_8" if (x + y) % 2 else "laque_3")
        if self.view != "dos":
            gx, gy = hilt[0]
            self.dots([(gx - 1, gy - 1), (gx - 1, gy), (gx, gy + 1), (gx, gy + 2)], "or_5", d)
        else:
            self.dots([(5, 18), (6, 18), (5, 19), (5, 20)], "or_5", d)

    def kabuto(self) -> None:
        h, view = self.hy, self.view
        low = 15 if view == "dos" else 7
        cx = 15 if view == "profil" else 16
        dome = {p for p in ellipse(cx, 9 + h, 11.5, 7.5) if p[1] < low + h}
        if view == "profil":                         # le couvre-nuque descend derrière
            dome |= polygon([(3, 7 + h), (9, 6 + h), (9, 16 + h), (2, 17 + h)])
        self.part(dome, lambda x, y: "rainette_1" if (y - h) % 3 == 0 and (y - h > 7) else
                  ("rainette_4" if y < 4 + h else ("rainette_3" if y < 10 + h else "rainette_2")))
        for x in range(cx - 11, cx + 11):
            if (x, low - 1 + h) in dome:
                self.c.put(x, low - 1 + h, "or_3")
        if view == "dos":
            return
        if view == "face":
            for sx in (-1, 1):
                base = 15 if sx < 0 else 16
                horn = {(base + sx * (1 + k), 5 - round(k * k / 9) + h) for k in range(7)}
                horn |= {(x, y - 1) for x, y in horn}
                self.part(horn, lambda x, y: "or_5" if (x, y - 1) not in horn else "or_3")
            self.c.rect(15, 4 + h, 2, 3, "or_6")
        else:
            horn = {(23 + k, 5 - round(k * k / 5) + h) for k in range(5)} | {(23 + k, 4 - round(k * k / 5) + h) for k in range(5)}
            self.part(horn, "or_5")

    def spear(self, x: int) -> None:
        shaft = rect_mask(x, 8, 2, 23)
        self.part(shaft, lambda px, _: "roux_5" if px == x else "roux_3")
        self.part(polygon([(x + 1, 0.5), (x + 3, 5), (x + 2, 8), (x, 8), (x - 1, 5)]), lambda px, _: "acier_7" if px <= x else "acier_5")
        self.c.rect(x, 8, 2, 2, "rainette_3")

    def lance(self) -> None:
        if self.view == "face":
            self.spear(2)
        elif self.view == "profil":
            self.spear(27)

    def paille(self) -> None:
        h = self.hy
        cone = polygon([(15, h), (17, h), (28, 5 + h), (4, 5 + h)]) | ellipse(16, 5.5 + h, 14.5, 1.6)
        self.part(cone, lambda x, y: "dorure_1" if y > 5 + h or (x * 3 + y * (1 if x < 16 else -1)) % 7 == 0 else
                  ("matin_4" if x < 15 and y < 5 + h else "dorure_2"), "bois_1")

    def perles(self) -> None:
        if self.view == "dos":
            return
        beads = [(10, 19), (12, 21), (14, 22), (17, 22), (19, 21), (21, 19)] if self.view == "face" else [(14, 20), (16, 21), (18, 21), (20, 19)]
        for i, (x, y) in enumerate(beads):
            self.c.rect(x, y + self.dy, 2, 2, "roux_3")
            self.c.put(x, y + self.dy, "or_6" if i % 2 else "or_5")

    def barbe(self) -> None:
        if self.view == "dos":
            return
        h = self.hy
        pts = [(9, 18), (23, 18), (20, 22), (16, 26), (12, 22)] if self.view == "face" else [(19, 18), (28, 18), (27, 22), (23, 25), (20, 22)]
        self.part(polygon([(x, y + h) for x, y in pts]), lambda x, y: "gris_7" if x % 3 == 0 and y > 19 + h else "gris_10", "gris_4")

    def chignon(self) -> None:
        h = self.hy
        x = 12 if self.view == "profil" else 16
        self.part(ellipse(x, 5 + h, 4, 3), lambda px, py: "gris_7" if py < 5 + h else "gris_5")
        self.dots([(x + k, 3 + h - (1 if k > 5 else 0)) for k in range(-6, 7) if abs(k) > 3], "or_5", 0)

    def tablier(self) -> None:
        d = self.dy
        if self.view == "dos":
            self.dots([(14, 24), (15, 25), (16, 25), (17, 24), (14, 26), (17, 26), (13, 25), (18, 25)], "gris_10", d)
            return
        x0, w = (12, 8) if self.view == "face" else (17, 4)
        self.c.rect(x0 + 1, 20 + d, w - 2, 4, "gris_10")
        self.c.rect(x0, 24 + d, w, 5, "gris_8")
        self.c.hline(x0, x0 + w - 1, 24 + d, "gris_6")
        self.c.hline(x0, x0 + w - 1, 28 + d, "gris_6")

    def tatouage(self) -> None:
        marks = {"face": [(5, 14), (6, 15), (5, 16), (26, 14), (25, 15), (26, 16), (15, 11), (16, 11), (15, 12), (16, 12)],
                 "dos": [(15, 10), (16, 10), (14, 11), (17, 11), (15, 12), (16, 12)],
                 "profil": [(12, 14), (13, 15), (12, 16), (14, 13)]}[self.view]
        self.dots(marks, "tatouage_2", self.hy)


def flipped(c: Canvas) -> Canvas:
    out = Canvas(c.w, c.h)
    out.px = [row[::-1] for row in c.px]
    return out


def sheet(name: str) -> Canvas:
    out = Canvas(SIZE * 3, SIZE * 4)
    for step in range(3):
        for row, view in enumerate(("face", "dos", "profil", "profil")):
            drawn = Body(PEOPLE[name], view, step).build()
            out.paste(flipped(drawn) if row == 3 else drawn, step * SIZE, row * SIZE)
    return out


def build() -> None:
    for name in PEOPLE:
        save_strict(sheet(name), OUT / "personnages" / f"{name}.png", (SIZE * 3, SIZE * 4))
    print(f"personnages : {len(PEOPLE)} planches de {SIZE * 3}×{SIZE * 4}")


if __name__ == "__main__":
    build()
