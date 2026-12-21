"""Autel des Serres Lacérantes : sur une terrasse de pierre, au sommet, un autel drapé de rouge, brodé
d'or des trois griffures ; dessus, la relique : trois serres d'acier poli dressées comme une couronne,
qui se recourbent vers le ciel. Deux braseros l'encadrent. La lumière tombe en haut à gauche sur la
relique ; derrière, les pics restent dans l'ombre. Un artéfact religieux : la relique donne +1/0.
"""
from __future__ import annotations

from px import Canvas, capsule, compose, ellipse, line, polygon
import estampe as e

PEUPLE = "oiseaux"
W, H = 112, 96

View = e.View
Pt = e.Pt
STEEL = ("Acier 4", "Acier 6", "Acier 7")
GLINT = "Gris 11"
STONE = ("Gris 2", "Gris 4", "Gris 5", "Gris 6")
RED = ("Rouge 1", "Rouge 2", "Rouge 3")
GOLD = ("Or 1", "Or 3", "Or 5")
FLAME = ("Roux 4", "Roux 6", "Or 6")
TERRACE = ("Contour 3", "Acier 2", "Acier 3", "Acier 4")     # joints, ombre, lumière, bord

ALTAR_TOP = 56                  # le dessus de l'autel
HALO = (56, 34, 18)             # le disque de lumière derrière la relique
# Les trois serres, plantées dans le socle : x de la base, hauteur, largeur de la base, recourbure (vers la
# gauche, comme une griffe de rapace).
CLAWS = [(46, 19, 7, 8), (57, 27, 9, 10), (68, 19, 7, 8)]
SOCLE_Y = 50
BRAZIERS = [(20, 62), (92, 62)]


def light_beam(cv: Canvas, v: View) -> None:
    """La lumière qui tombe du coin en haut à gauche sur la relique : un faisceau en éventail, plus clair
    en son cœur, qui ne touche que le ciel."""
    for (spread, c) in ((20, "Acier 3"), (13, "Acier 4"), (6, "Gris 5")):
        src = v.p(-14, -14)
        a, b = v.p(56 - spread, 56 + spread * 0.4), v.p(56 + spread, 56 - spread * 0.4)
        beam = polygon([(src[0] - 2, src[1]), (src[0] + 2, src[1] - 2), b, a])
        cv.fill({p for p in beam if cv.inside(*p)}, c, "fond")


def halo(cv: Canvas, v: View) -> None:
    """Le disque sacré derrière la relique : un aplat clair cerclé d'un anneau plus clair encore."""
    hx, hy, hr = HALO
    disc = ellipse(*v.p(hx, hy), v.r(hr), v.r(hr))
    cv.fill({p for p in disc if cv.inside(*p)}, "Acier 4", "fond")
    ring = disc - ellipse(*v.p(hx, hy), v.r(hr) - 1.2, v.r(hr) - 1.2)
    cv.fill({p for p in ring if cv.inside(*p)}, "Gris 5", "fond")


def background() -> Canvas:
    """La nuit tombe : un ciel d'acier sombre, le faisceau de lumière qui descend sur la relique et le
    disque sacré derrière elle ; des pics noirs aux faces à peine éclairées."""
    cv = Canvas(W, H, "Acier 2")
    light_beam(cv, View())
    halo(cv, View())
    far = e.Range([(14, 52, 1.6, 1.2), (40, 50, 1.9, 1.5), (84, 42, 1.8, 1.2), (106, 50, 1.4, 1.4)],
                  "Acier 4", "Contour 3", "Acier 5", "Acier 3", 4)
    e.paint_range(cv, far, H)
    return cv


def terrace(cv: Canvas, v: View) -> None:
    """La terrasse : des dalles sombres en perspective ; la moitié gauche dans la lumière qui tombe, la
    droite dans l'ombre. Plus sombre que l'autel, qui ressort."""
    dark, shade, lit, edge = TERRACE
    top = v.p(0, 74)[1]
    for y in range(int(top), cv.h):
        for x in range(cv.w):
            c = lit if x < v.p(56, 0)[0] + (y - top) * 0.6 else shade
            cv.put(x, y, c, "fond")
    for y in range(int(top), cv.h):
        cv.put(int(v.p(56, 0)[0] + (y - top) * 0.6), y, dark, "fond")
    for yy in (74, 84):
        y = int(v.p(0, yy)[1])
        for x in range(cv.w):
            if cv.inside(x, y):
                cv.put(x, y, edge if yy == 74 else dark, "fond")
    for xx in (20, 92):
        for k in range(0, 30):
            a = v.p(xx + (xx - 56) * k * 0.04, 74 + k)
            if cv.inside(int(a[0]), int(a[1])):
                cv.put(int(a[0]), int(a[1]), dark, "fond")


def altar(fg: Canvas, v: View) -> None:
    """L'autel : une table de pierre (dessus clair, face, arêtes éclairée et à l'ombre), drapée d'un tissu
    rouge à frange d'or, brodé des trois griffures."""
    top = v.poly([(32, 52), (84, 52), (86, 56), (30, 56)])
    face = v.poly([(32, 56), (84, 56), (84, 78), (32, 78)])
    plinth = v.poly([(28, 76), (88, 76), (90, 80), (26, 80)])
    fg.fill(face, STONE[1], "pierre")
    fg.fill({(x, y) for (x, y) in face if (x - 2, y) not in face}, STONE[2], "pierre")     # l'arête éclairée
    fg.fill({(x, y) for (x, y) in face if (x + 3, y) not in face}, STONE[0], "pierre")     # l'arête à l'ombre
    fg.fill(top, STONE[3], "pierre")
    fg.fill(plinth, STONE[2], "pierre")
    fg.fill({(x, y) for (x, y) in plinth if (x, y + 1) not in plinth}, STONE[0], "pierre")
    # les joints des pierres de la face
    for yy in (64, 71):
        for (x, y) in line(tuple(map(int, v.p(34, yy))), tuple(map(int, v.p(85, yy)))):
            if (x, y) in face:
                fg.put(x, y, STONE[0], "pierre")
    # le drap rouge, qui tombe du dessus et s'arrête en pointe, frangé d'or
    cloth = v.poly([(44, 52), (76, 52), (76, 70), (60, 76), (44, 70)])
    e.flat(fg, cloth, RED[0], RED[1], RED[2], k_light=1, k_dark=2, tag="tissu")
    hem = {(x, y) for (x, y) in cloth if (x, y + 1) not in cloth or (x, y + 2) not in cloth}
    fg.fill(hem, GOLD[1], "or")
    fg.fill({(x, y) for (x, y) in hem if (x, y + 1) not in cloth and x % 2 == 0}, GOLD[0], "or")
    # les trois griffures brodées d'or
    for i in range(3):
        a, b = v.p(53 + i * 5, 57), v.p(49 + i * 5, 66)
        for (x, y) in line((int(a[0]), int(a[1])), (int(b[0]), int(b[1]))):
            fg.put(x, y, GOLD[2], "or")
            fg.put(x + 1, y, GOLD[1], "or")


def bezier(p0: Pt, p1: Pt, p2: Pt, n: int) -> list[Pt]:
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in (i / n for i in range(n + 1))]


def claws(fg: Canvas, v: View) -> None:
    """La relique : trois serres d'acier poli dressées sur un socle d'or, recourbées vers la gauche comme
    des griffes de rapace, le dos éclairé, la pointe fine."""
    for (x, h, wb, bend) in CLAWS:
        yb = SOCLE_Y
        tip = (x - bend * 1.15, yb - h * 0.9)                                       # la pointe retombe un peu
        back = bezier((x + wb / 2, yb), (x + wb * 0.6, yb - h * 1.12), tip, 16)     # le dos, convexe
        belly = bezier((x - wb / 2, yb), (x - wb * 0.05, yb - h * 0.66), tip, 16)  # le ventre, creux
        blade = v.poly(back + belly[::-1])
        e.flat(fg, blade, STEEL[0], STEEL[1], STEEL[2], k_light=max(1, round(v.r(2))), k_dark=max(1, round(v.r(2))),
               tag="acier")
        # le fil du dos : une ligne blanche qui suit la courbe, du milieu vers la pointe
        for (px_, py_) in back[5:15]:
            q = v.p(px_ - 2.0, py_ + 0.5)
            qi = (int(q[0]), int(q[1]))
            if qi in blade and fg.get(*qi) != STEEL[0]:
                fg.put(*qi, GLINT, "acier")
    socle = v.poly([(38, 54), (76, 54), (74, 48), (40, 48)])
    e.flat(fg, socle, GOLD[0], GOLD[1], GOLD[2], k_light=1, k_dark=2, tag="or")
    for xx in range(41, 74, 4):
        q = v.p(xx, 51)
        fg.put(int(q[0]), int(q[1]), GOLD[0], "or")


def brazier(fg: Canvas, v: View, x: float, y: float) -> None:
    """Un brasero : un pied de fer, une vasque, une flamme à trois tons."""
    leg = capsule(v.p(x, y), v.p(x, y + 14), max(0.8, v.r(1.2)))
    e.flat(fg, leg, "Acier 2", "Acier 4", None, k_dark=1, tag="fer")
    foot = v.poly([(x - 4, y + 14), (x + 4, y + 14), (x + 5, y + 16), (x - 5, y + 16)])
    fg.fill(foot, "Acier 3", "fer")
    bowl = v.poly([(x - 6, y - 2), (x + 6, y - 2), (x + 4, y + 2), (x - 4, y + 2)])
    e.flat(fg, bowl, GOLD[0], GOLD[1], GOLD[2], k_light=1, k_dark=1, tag="or")
    flame = v.poly([(x - 5, y - 2), (x - 4, y - 7), (x - 2, y - 6), (x - 1, y - 12), (x + 1, y - 8),
                    (x + 3, y - 10), (x + 4, y - 5), (x + 5, y - 2)])
    fg.fill(flame, FLAME[0], "flamme")
    inner = v.poly([(x - 3, y - 2), (x - 1, y - 7), (x + 1, y - 5), (x + 3, y - 2)])
    fg.fill(inner & flame, FLAME[1], "flamme")
    core = v.poly([(x - 1, y - 2), (x, y - 4), (x + 2, y - 2)])
    fg.fill(core & flame, FLAME[2], "flamme")


def draw(bg: Canvas, fg: Canvas, v: View) -> None:
    terrace(bg, v)
    for (x, y) in BRAZIERS:
        brazier(fg, v, x, y)
    altar(fg, v)
    claws(fg, v)
    fg.outline({"tissu": "Rouge 1", "or": "Bois 1", "flamme": "Roux 3", "pierre": "Contour 2"},
               default="Contour 1")


def illustration() -> Canvas:
    bg = background()
    fg = Canvas(W, H)
    draw(bg, fg, View())
    return compose(bg, fg)


def vignette() -> Canvas:
    """Gros plan sur la relique et le haut de l'autel, redessinés aux trois quarts ; les pointes restent
    hors des coins du haut (le coût et les PV s'y peignent)."""
    v = View(0.75, 56, 44, -38, -22)
    bg = Canvas(36, 36, "Acier 2")
    light_beam(bg, v)
    halo(bg, v)
    fg = Canvas(36, 36)
    draw(bg, fg, v)
    out = compose(bg, fg)
    # 16 couleurs au plus : les tons voisins fusionnent
    merge = {"Contour 2": "Contour 1", "Rouge 3": "Rouge 2", "Roux 3": "Roux 4", "Gris 6": "Gris 5"}
    out.recolor(out.opaque(), lambda c: merge.get(c, c))
    return out
