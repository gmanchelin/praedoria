"""Briques communes aux illustrations : fonds, yeux, armures. Elles gardent la troupe cohérente ; chaque
créature reste composée à la main autour d'elles (jamais une recoloration d'un modèle).
"""
from __future__ import annotations

import random

from px import (Canvas, Ellipsoids, Mask, Ramp, band, border, capsule, curve, ellipse, gradient_bands,
                polygon, rect, sprite)

# ============================================================================ fonds
# Recette : peu de contraste, des valeurs moyennes ou claires, des formes simples ; le sujet (contour
# sombre) passe toujours devant. Tramage permis ici seulement (grandes surfaces du ciel et de l'eau).

SWAMP = {
    "ciel": "Brume 1",          # haut du ciel
    "brume": "Brume 2",         # brume claire sur l'horizon et reflets
    "loin": "Étoffe 5",         # lisière lointaine, presque dans la brume
    "près": "Gris 3",           # lisière proche, berges
    "roseau": "Vase 5",         # roseaux des côtés
    "massette": "Bois 3",       # épis des massettes
}


def treeline(w: int, base: int, height: float, step: tuple[float, float], rng: random.Random) -> Mask:
    """Une lisière d'arbres ronds (saules, aulnes) posée sur la ligne `base`."""
    out: Mask = set()
    x = -6.0
    while x < w + 6:
        r = rng.uniform(height * 0.55, height)
        out |= ellipse(x, base - r * 0.55, r, r * 0.75)
        x += rng.uniform(*step)
    return {(px, py) for (px, py) in out | rect(0, base - 2, w, 2) if py < base}


def reed_clump(cv: Canvas, x: int, bottom: int, height: int, rng: random.Random, color: str, head: str) -> None:
    """Une touffe de roseaux et de massettes (formes simples, deux tons)."""
    for i in range(rng.randint(3, 5)):
        bx = x + rng.randint(-3, 3)
        top = bottom - height + rng.randint(0, height // 3)
        lean = rng.uniform(-3, 3)
        blade = curve([(bx, bottom), (bx + lean * 0.3, (bottom + top) / 2), (bx + lean, top)])
        cv.fill(set(blade), color, "fond")
        if i % 2 == 0:
            hx, hy = blade[-1]
            cv.fill(rect(hx, hy + 2, 2, 4), head, "fond")


def swamp(w: int, h: int, horizon: int, seed: int = 1, reeds: bool = True) -> Canvas:
    """Marais dans la brume : ciel pâle et bancs de brume, deux lisières d'arbres ronds, eau calme avec
    reflets, touffes de roseaux sur les côtés. 6 couleurs (voir SWAMP)."""
    rng = random.Random(seed)
    cv = Canvas(w, h, SWAMP["ciel"])
    # bancs de brume : longues bandes arrondies, plus nombreuses vers l'horizon
    for i in range(5):
        y = rng.uniform(horizon * 0.25, horizon - 8) if i else horizon - 14
        x = rng.uniform(-10, w - 20)
        length = rng.uniform(25, 50)
        cv.fill(capsule((x, y), (x + length, y), rng.uniform(1.0, 2.2)), SWAMP["brume"], "fond")
    cv.fill(rect(0, horizon - 12, w, 12), SWAMP["brume"], "fond")
    cv.fill(treeline(w, horizon - 3, 11, (8, 14), rng), SWAMP["loin"], "fond")
    cv.fill(treeline(w, horizon, 6, (5, 9), rng), SWAMP["près"], "fond")
    # eau : claire, le reflet de la lisière se brise sous l'horizon, quelques reflets de ciel
    cv.fill(rect(0, horizon, w, h - horizon), SWAMP["ciel"], "fond")
    for y in range(horizon, horizon + 3):
        for x in range(w):
            if (x * 7 + y * 3) % 11 < 9 - 3 * (y - horizon):
                cv.put(x, y, SWAMP["près"], "fond")
    for _ in range(int(w * (h - horizon) / 90)):
        y = rng.randint(horizon + 4, h - 1)
        length = 2 + int((y - horizon) / (h - horizon) * rng.uniform(3, 10))
        x = rng.randint(-length, w)
        cv.fill(rect(x, y, length, 1), SWAMP["brume"], "fond")
    if reeds:
        reed_clump(cv, 5, h, 30, rng, SWAMP["roseau"], SWAMP["massette"])
        reed_clump(cv, w - 6, h, 26, rng, SWAMP["roseau"], SWAMP["massette"])
    return cv


def lily_pad(cv: Canvas, cx: int, cy: int, rx: int, ry: int, light: str = "Vase 5", dark: str = "Gris 3") -> None:
    """Nénuphar vu de biais : une ellipse entaillée d'un coin, ombrée par en dessous."""
    pad = ellipse(cx + 0.5, cy + 0.5, rx, ry)
    pad -= polygon([(cx + 0.5, cy + 0.5), (cx + rx + 2, cy - ry * 0.7), (cx + rx + 2, cy + 0.2)])
    cv.fill(pad, light, "fond")
    for (x, y) in pad:
        if (x, y + 1) not in pad:
            cv.put(x, y, dark, "fond")


def sky(w: int, h: int, seed: int = 1) -> Canvas:
    """Ciel d'altitude : bandes pâles, nuages arrondis à la base plate. 5 couleurs."""
    rng = random.Random(seed)
    cv = Canvas(w, h)
    gradient_bands(cv, rect(0, 0, w, h), ["Gris 7", "Gris 8"], 0, h, dither=6)
    for _ in range(4):
        cx, cy = rng.uniform(0, w), rng.uniform(h * 0.15, h * 0.8)
        cloud: Mask = set()
        for k in range(rng.randint(3, 5)):
            r = rng.uniform(4, 8)
            cloud |= ellipse(cx + k * r * 0.9, cy - rng.uniform(0, r * 0.5), r, r * 0.7)
        base = max(y for (_, y) in cloud) - 2
        cloud = {(x, y) for (x, y) in cloud if y <= base}
        cv.fill(cloud, "Gris 10", "fond")
        for (x, y) in cloud:
            if (x, y + 1) not in cloud or (x, y + 2) not in cloud:
                cv.put(x, y, "Gris 8", "fond")
    return cv


# ============================================================================ yeux

def frog_eye(cv: Canvas, x: int, y: int, size: str, skin: Ramp, iris: tuple[str, str, str] = ("Or 1", "Or 3", "Or 5"),
             outline: str = "Contour 2", glint: str = "Gris 8", tag: str = "œil") -> None:
    """Œil de batracien (celui du Hoplite Crapaud-Buffle) : bosse de peau, paupière lourde qui coupe le
    haut de l'iris, iris ambré éclairé par en dessous, pupille horizontale, éclat en haut à gauche.
    `size` : « grand » (œil proche, 13×10) ou « petit » (œil lointain, 8×9). (x, y) = coin haut gauche.
    `skin` : rampe de la peau (SKIN). `iris` : (ombre, ton, lumière)."""
    keys = {"4": skin[-2], "3": skin[-3], "2": skin[-4], "O": outline, "a": iris[0], "A": iris[1],
            "L": iris[2], "o": outline, "w": glint}
    if size == "grand":
        rows = [
            "...334433....",
            ".3344444332..",
            "3OOOOOOOOOO2.",
            "OaaaaaaaaaaO.",
            "OAwAooooooAO.",
            "OAAoooooooAO.",
            "OAAAAAAAAAAO.",
            ".OAAALLLAAO..",
            "..OOALLAOO...",
            "....OOOO.....",
        ]
    else:
        rows = [
            "..3443..",
            ".344332.",
            "OOOOOOOO",
            "OaaaaaaO",
            "OwAoooAO",
            "OAoooAAO",
            "OAAAAAAO",
            ".OALLAO.",
            "..OOOO..",
        ]
    cv.stamp(sprite(rows, keys, x, y), tag)


def raptor_eye(cv: Canvas, x: int, y: int, ring: tuple[str, str] = ("Or 3", "Or 5"), iris: str = "Contour 1",
               glint: str = "Gris 11", tag: str = "œil") -> None:
    """Œil de rapace (celui du Chevalier Faucon Pèlerin), 8×8 : grand œil sombre, cercle orbital jaune
    éclairé par en dessous, double éclat. Poser ensuite une arcade (bord de casque ou sourcil sombre) sur
    sa ligne du haut pour durcir le regard. (x, y) = coin haut gauche."""
    rows = [
        "..yyyy..",
        ".yKKKKy.",
        "yKwwKKKy",
        "yKwKKKKy",
        "yKKKKKKy",
        "yYKKKKYy",
        ".yYYYYy.",
        "..yyyy..",
    ]
    cv.stamp(sprite(rows, {"y": ring[0], "Y": ring[1], "K": iris, "w": glint}, x, y), tag)


# ============================================================================ métal

def polished_steel(form, extra: float = 0.0, tones: Ramp | None = None, spec: str = "Gris 11"):
    """Teinte d'acier poli (Oiseaux) : reflet du ciel en haut, du sol en bas, horizon net, éclat
    spéculaire. Renvoie une fonction (x, y) -> couleur pour Canvas.paint(). `extra` éclaircit."""
    from px import STEEL, chrome, specular
    t = tones or STEEL

    def tone(x: int, y: int) -> str:
        n = form.normal(x, y)
        if specular(n, power=40) > 0.75:
            return spec
        return band(chrome(n) + extra, [t[1], t[2], t[3], t[4], t[5]], [0.3, 0.48, 0.62, 0.8])
    return tone


def worn_iron(form, tones: Ramp | None = None):
    """Teinte de fer terne (Batraciens) : ombrage doux, peu de reflets ; à compléter par des éclats posés
    à la main et quelques marques d'usure (bosses, rayures, rouille en Bois 3)."""
    from px import IRON
    t = tones or IRON
    return lambda x, y: band(form.lit(x, y), [t[1], t[2], t[3], t[4]], [0.1, 0.48, 0.82])


def pauldron(cv: Canvas, cx: float, cy: float, angle: float, trim: str | None = "Roux 4",
             rivets: tuple[str, str] = ("Or 5", "Or 3"), outline: str = "Contour 1") -> None:
    """Épaulière d'acier poli à deux lames (Oiseaux), liseré coloré sous chaque lame, deux rivets d'or."""
    import math
    a = math.radians(angle)
    for (du, rx, ry) in ((5.0, 7.5, 5.5), (0.0, 9.5, 7.0)):
        e = (cx + du * math.cos(a) * 0.8, cy + du * math.sin(a), rx, ry, angle)
        m = Ellipsoids([e]).mask()
        cv.paint(m, polished_steel(Ellipsoids([e], bulge=0.05), 0.12), outline, outline, tag="lame")
        if trim:
            for (x, y) in m:
                if (x, y + 1) not in m and (x, y) not in border(m) and (x, y - 1) in m:
                    cv.put(x, y, trim, "liseré")
    cv.put(round(cx) - 3, round(cy) - 2, rivets[0])
    cv.put(round(cx) + 3, round(cy) + 1, rivets[1])


# ============================================================================ ailes

def bird_wing(cv: Canvas, shoulder: tuple[float, float], tip: tuple[float, float], chord: float,
              tones: tuple[str, str, str, str], side: int = 1, armor: float = 0.0,
              armor_tone=None, trim: str | None = None, rows: tuple[float, float] = (0.28, 0.5),
              feather_w: float = 4.0, slant: float = 0.45, tag: str = "aile") -> Mask:
    """Aile d'oiseau en rangées : (lames d'acier), petites couvertures festonnées, grandes couvertures,
    rémiges inclinées vers la pointe dont les bouts arrondis font le bord de fuite. Dessinée dans le repère
    de l'aile : u le long du bord d'attaque (épaule -> pointe), v vers le bord de fuite.
    `chord` : largeur à l'épaule (l'aile s'effile jusqu'à la pointe). `side` : 1 si le bord de fuite est à
    droite du bord d'attaque en allant vers la pointe, -1 sinon. `tones` : (sombre, bas, moyen, clair).
    `armor` : épaisseur des lames d'acier le long du bord d'attaque (0 = aile nue), teintes données par
    `armor_tone(x, y, v_relatif)`. Renvoie le masque de l'aile (le contour est à faire par l'appelant)."""
    import math
    sx, sy = shoulder
    tx, ty = tip
    length = math.hypot(tx - sx, ty - sy)
    eu = ((tx - sx) / length, (ty - sy) / length)
    ev = (-eu[1] * side, eu[0] * side)
    dark, low, mid, light = tones

    def width(u: float) -> float:
        t = max(0.0, min(1.0, u / length))
        return chord * (1 - t) ** 0.75

    out: Mask = set()
    x0 = math.floor(min(sx, tx) - chord - 2)
    x1 = math.ceil(max(sx, tx) + chord + 2)
    y0 = math.floor(min(sy, ty) - chord - 2)
    y1 = math.ceil(max(sy, ty) + chord + 2)
    pixels: dict[tuple[int, int], str] = {}
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px, py = x + 0.5 - sx, y + 0.5 - sy
            u = px * eu[0] + py * eu[1]
            v = px * ev[0] + py * ev[1]
            if u < -1 or u > length or v < 0:
                continue
            w = width(u)
            # rémiges : cellules le long de u, inclinées vers la pointe ; bout arrondi
            us = u + slant * v
            k = math.floor(us / feather_w)
            local = (us - k * feather_w) / feather_w            # 0..1 dans la plume
            tip_v = width(k * feather_w + feather_w / 2 - slant * v) - 1.6 * (2 * local - 1) ** 2
            if v > max(tip_v, w * rows[1]) or v > w + 0.5:
                continue
            rel = v / max(w, 0.01)
            if armor and v < armor:
                c = armor_tone(x, y, v / armor) if armor_tone else light
            elif rel < rows[1]:
                cell = (u % 6) / 6
                arc = 0.09 * (1 - (2 * cell - 1) ** 2)               # festons : un arc par plume
                if rows[0] - 0.08 + arc < rel <= rows[0] + arc or rows[1] - 0.08 + arc < rel <= rows[1] + arc:
                    c = dark if rel > rows[0] + 0.02 else low
                else:
                    c = light if rel < rows[0] else mid
            else:
                if local > 0.82:
                    c = dark                                     # séparation entre deux rémiges
                elif v > tip_v - 4:
                    c = low if local > 0.3 else mid              # bout de plume plus sombre
                elif local < 0.2 and rel > 0.7:
                    c = light                                    # bord éclairé, vers le bout
                else:
                    c = mid
            pixels[(x, y)] = c
            out.add((x, y))
    for (x, y), c in pixels.items():
        cv.put(x, y, c, tag)
    if armor and trim:
        for (x, y) in out:
            px, py = x + 0.5 - sx, y + 0.5 - sy
            v = px * ev[0] + py * ev[1]
            if armor - 1.0 <= v < armor:
                cv.put(x, y, trim, "liseré")
    return out


# ============================================================================ portraits : dessiner une fois, à deux échelles

class View:
    """Repère de dessin : les scripts de portrait écrivent leurs formes dans le repère du 64×64, et la
    vue les place à l'échelle voulue (k = 1 pour le portrait, ≈ 0,6 pour la vignette 36×36).
    (cx, cy) du repère d'origine tombe en (ox, oy) de la toile."""

    def __init__(self, k: float = 1.0, cx: float = 0.0, cy: float = 0.0, ox: float = 0.0, oy: float = 0.0) -> None:
        self.k, self.cx, self.cy, self.ox, self.oy = k, cx, cy, ox, oy

    def p(self, x: float, y: float) -> tuple[float, float]:
        return (x - self.cx) * self.k + self.ox, (y - self.cy) * self.k + self.oy

    def pts(self, pts) -> list[tuple[float, float]]:
        return [self.p(x, y) for (x, y) in pts]

    def r(self, v: float) -> float:
        return v * self.k

    def ell(self, cx: float, cy: float, rx: float, ry: float, *rest: float) -> tuple[float, ...]:
        x, y = self.p(cx, cy)
        return (x, y, rx * self.k, ry * self.k, *rest)

    def px(self, x: float, y: float) -> tuple[int, int]:
        """Un point de détail (pustule, narine) : arrondi au pixel."""
        a, b = self.p(x + 0.5, y + 0.5)
        return int(a), int(b)

    @property
    def small(self) -> bool:
        return self.k < 0.8
