"""Briques du style « décor » (T33) pour les objets et les scènes : les sorts et les artéfacts.

La barre est le décor du Marécage (tools/art/interface/decor_marecage.py) : de grands aplats, un tramage
ordonné (Bayer 4×4) seulement à la frontière de deux tons, la lumière en haut à gauche, des fonds calmes
et des silhouettes lisibles. Pas d'ombrage calculé pixel par pixel : un objet rond a trois tons (ombre
en croissant en bas à droite, ton propre, reflet en haut à gauche), une surface plane en a un ou deux.

Deux familles de briques. Les eaux du Grand-Étang (T33a) : bandes tramées (`bands()`), trois tons d'un
objet rond (`round_tones()`), ronds dans l'eau, reflets, roseaux, lisières. Les hauteurs des Oiseaux
(T33b), des reliefs escarpés dans un clair-obscur marqué (docs/ART.md, section 7) : un fond se compose de
bas en haut, `sky()`, puis des chaînes `Range` de la plus lointaine à la plus proche (`paint_range()`),
puis des nappes de brume entre elles (`mist_band()`) ; chaque pic a une face éclairée (à gauche de son
arête) et une face dans l'ombre (à droite). Un objet s'ombre en aplats d'après sa seule silhouette
(`flat()`) : la bande tournée vers la lumière prend le ton clair, la bande opposée le ton sombre, le
reste le ton moyen. `View` dessine une fois, à deux échelles (l'illustration et sa vignette).
"""
from __future__ import annotations

import math
import random
from dataclasses import dataclass, field
from typing import Sequence

from px import BAYER4, Canvas, Mask, border, ellipse, polygon, shift

Stop = tuple[float, str]
Peak = tuple[float, float, float, float]      # x du sommet, y du sommet, pente gauche, pente droite
Pt = tuple[float, float]


def bayer(x: int, y: int) -> float:
    """Seuil de tramage ordonné 4×4, entre 0 et 1."""
    return (BAYER4[y % 4][x % 4] + 0.5) / 16.0


class Noise:
    """Bruit de valeur 2D déterministe (graine), pour casser un bord ou une nappe de brume."""

    def __init__(self, seed: int) -> None:
        rng = random.Random(seed)
        self.perm = list(range(256))
        rng.shuffle(self.perm)
        self.vals = [rng.random() for _ in range(256)]

    def _v(self, ix: int, iy: int) -> float:
        return self.vals[self.perm[(self.perm[ix & 255] + iy) & 255]]

    def at(self, x: float, y: float) -> float:
        ix, iy = math.floor(x), math.floor(y)
        fx, fy = x - ix, y - iy
        sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a = self._v(ix, iy) + (self._v(ix + 1, iy) - self._v(ix, iy)) * sx
        b = self._v(ix, iy + 1) + (self._v(ix + 1, iy + 1) - self._v(ix, iy + 1)) * sx
        return a + (b - a) * sy

    def fbm(self, x: float, y: float, octaves: int = 3) -> float:
        total, amp, freq, norm = 0.0, 1.0, 1.0, 0.0
        for _ in range(octaves):
            total += amp * self.at(x * freq, y * freq)
            norm += amp
            amp *= 0.5
            freq *= 2.0
        return total / norm


def bands(cv: Canvas, x0: int, x1: int, stops: Sequence[Stop], y_end: int, dither: float = 3.0,
          tag: str = "fond") -> None:
    """Bandes horizontales d'aplats (ciel, eau) : stops = [(y de début, ton), …], jusqu'à y_end exclu.
    Chaque frontière se fond sur 2 × `dither` lignes par un tramage de Bayer progressif (0 : nette)."""
    for y in range(int(stops[0][0]), y_end):
        for x in range(x0, x1):
            tone = stops[0][1]
            for (ys, t) in stops[1:]:
                if dither <= 0:
                    if y >= ys:
                        tone = t
                    continue
                into = (y - (ys - dither)) / (2 * dither)          # 0..1 dans la zone de passage
                if into >= 1 or (into > 0 and bayer(x, y) < into):
                    tone = t
            cv.put(x, y, tone, tag)


def round_tones(mask: Mask, cx: float, cy: float, rx: float, ry: float, dark: str, mid: str, light: str | None,
                shift: float = 0.32, hi: float = 0.42) -> dict[tuple[int, int], str]:
    """Trois tons pour un objet rond éclairé en haut à gauche : le croissant d'ombre en bas à droite (hors
    de l'ellipse décalée vers la lumière), le ton propre, le reflet (une petite ellipse en haut à gauche)."""
    lit = ellipse(cx - rx * shift * 0.6, cy - ry * shift * 0.7, rx * (1 - shift * 0.25), ry * (1 - shift * 0.25))
    spot = ellipse(cx - rx * 0.38, cy - ry * 0.4, rx * hi, ry * hi * 0.8)
    out: dict[tuple[int, int], str] = {}
    for p in mask:
        if light is not None and p in spot:
            out[p] = light
        elif p in lit:
            out[p] = mid
        else:
            out[p] = dark
    return out


def ripple(cv: Canvas, cx: float, cy: float, rx: float, table: dict[str, str], ratio: float = 0.36,
           gap: int = 5, only: Mask | None = None) -> None:
    """Un rond dans l'eau : le bord d'une ellipse aplatie, un ton plus clair, troué tous les `gap` pixels."""
    for (x, y) in border(ellipse(cx, cy, rx, max(1.0, rx * ratio))):
        if only is not None and (x, y) not in only:
            continue
        if gap and (x * 3 + y * 7) % gap == 0:
            continue
        c = cv.get(x, y)
        if c in table:
            cv.put(x, y, table[c])


def glints(cv: Canvas, area: tuple[int, int, int, int], n: int, table: dict[str, str], seed: int,
           length: tuple[int, int] = (2, 8), only: Mask | None = None) -> None:
    """Reflets horizontaux sur l'eau : des traits d'un ton plus clair, plus longs vers le bas."""
    rng = random.Random(seed)
    x0, y0, w, h = area
    for _ in range(n):
        y = y0 + rng.randint(0, h - 1)
        t = (y - y0) / max(1, h - 1)
        ln = round(length[0] + (length[1] - length[0]) * t * rng.uniform(0.5, 1.0))
        x = x0 + rng.randint(-ln, w)
        for k in range(ln):
            p = (x + k, y)
            if only is not None and p not in only:
                continue
            c = cv.get(*p)
            if c in table:
                cv.put(p[0], p[1], table[c])


def reed(cv: Canvas, base: tuple[int, int], height: int, lean: float, tones: Sequence[str], tag: str = "fond",
         thick: bool = False) -> list[tuple[int, int]]:
    """Une tige de roseau qui monte depuis son pied (tons : du pied à la pointe), légèrement penchée.
    Rend le tracé, pour y poser une massette ou une feuille."""
    bx, by = base
    pts: list[tuple[int, int]] = []
    n = len(tones)
    for k in range(height):
        t = k / max(1, height - 1)
        x = round(bx + lean * k * (0.3 + t))
        y = by - k
        pts.append((x, y))
        tone = tones[min(n - 1, int(t * n))]
        cv.put(x, y, tone, tag)
        if thick and t < 0.65:
            cv.put(x + 1, y, tones[max(0, min(n - 1, int(t * n)) - 1)], tag)
    return pts


def cattail(cv: Canvas, top: tuple[int, int], tones: tuple[str, str, str], tag: str = "fond") -> None:
    """L'épi d'une massette, 3×6, éclairé à gauche."""
    x, y = top
    rows = [".a.", "abc", "abc", "bbc", "bcc", ".c."]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != ".":
                cv.put(x - 1 + i, y + j, tones["abc".index(ch)], tag)


def treeline(w: int, base: int, height: float, step: tuple[float, float], seed: int) -> Mask:
    """Une lisière d'arbres ronds posée sur la ligne `base` (saules, aulnes)."""
    rng = random.Random(seed)
    out: Mask = set()
    x = -6.0
    while x < w + 6:
        r = rng.uniform(height * 0.55, height)
        out |= ellipse(x, base - r * 0.55, r, r * 0.8)
        x += rng.uniform(*step)
    return {(px, py) for (px, py) in out if py < base and 0 <= px < w}


# Les hauteurs des Oiseaux (T33b) : ciel, chaînes de pics, brume, ombrage en aplats, nuages.

class View:
    """Dessiner une fois, à deux échelles (l'illustration et sa vignette) : k agrandit autour de (cx, cy),
    puis décale de (ox, oy). Les formes passent leurs points par p(), leurs rayons par r()."""

    def __init__(self, k: float = 1.0, cx: float = 0, cy: float = 0, ox: float = 0, oy: float = 0) -> None:
        self.k, self.cx, self.cy, self.ox, self.oy = k, cx, cy, ox, oy

    def p(self, x: float, y: float) -> Pt:
        return (self.cx + (x - self.cx) * self.k + self.ox, self.cy + (y - self.cy) * self.k + self.oy)

    def r(self, v: float) -> float:
        return v * self.k

    def poly(self, pts: list[Pt]) -> Mask:
        return polygon([self.p(*q) for q in pts])


def sky(cv: Canvas, tones: list[str], stops: list[int], dither: int = 6, x0: int = 0, x1: int | None = None) -> None:
    """Ciel en bandes horizontales : tones[i] au-dessus de stops[i]. À chaque frontière, un tramage
    progressif sur `dither` lignes (de 0 à 100 % du ton suivant), puis un aplat franc."""
    x1 = cv.w if x1 is None else x1
    for y in range(cv.h):
        for x in range(x0, x1):
            i = 0
            while i < len(stops) and y >= stops[i] + dither // 2:
                i += 1
            c = tones[min(i, len(tones) - 1)]
            if dither and i < len(stops) and i + 1 < len(tones):
                into = (y - (stops[i] - dither / 2)) / dither    # 0..1 sur la zone de transition
                if 0 <= into < 1 and bayer(x, y) < into:
                    c = tones[i + 1]
            cv.put(x, y, c, "fond")


@dataclass
class Range:
    """Une chaîne de pics : la crête est le plus haut des triangles, chaque triangle a ses deux pentes
    (en pixels de hauteur par pixel de largeur : 2 = très raide). Couleurs : face éclairée, face à
    l'ombre, et la neige des sommets (éclairée, à l'ombre) sur `snow` pixels de haut ; `ledge`, la
    couleur des corniches enneigées qui strient la face à l'ombre."""
    peaks: list[Peak]
    lit: str
    shade: str
    snow_lit: str | None = None
    snow_shade: str | None = None
    snow: int = 0
    ledge: str | None = None
    drift: float = 0.35               # l'arête descend en penchant vers la droite (vers l'ombre)
    crevices: list[tuple[int, int, int]] = field(default_factory=list)   # x, y, longueur : failles dans la lumière
    ledges: list[tuple[int, int, int]] = field(default_factory=list)     # x, y, longueur : corniches dans l'ombre
    tag: str = "fond"

    def ridge(self, x: int) -> tuple[float, int]:
        """La hauteur de la crête en x et le pic qui la porte."""
        best, who = 1e9, -1
        for i, (px_, py, sl, sr) in enumerate(self.peaks):
            dx = x - px_
            y = py + (-dx * sl if dx < 0 else dx * sr)
            if y < best:
                best, who = y, i
        return best, who

    def spine(self, i: int, y: int) -> float:
        """L'arête du pic i à la hauteur y : elle descend du sommet en penchant vers l'ombre, par facettes."""
        px_, py, _, _ = self.peaks[i]
        d = y - py
        zig = abs((d % 12) - 6) / 3.0 - 1.0          # dents de 2 pixels, en pentes de 1:3
        return px_ + d * self.drift + zig

    def owner(self, x: int, y: int, fallback: int) -> int:
        """Le pic dont la face couvre (x, y) : celui dont l'arête est la plus proche, parmi ceux qui sont
        déjà commencés à cette hauteur."""
        best, who = 1e9, fallback
        for k, (px_, py, _, _) in enumerate(self.peaks):
            if py <= y:
                d = abs(x - self.spine(k, y))
                if d < best:
                    best, who = d, k
        return who


def snow_depth(x: int, peak_x: float, snow: int) -> float:
    """La profondeur de la neige sous la crête en x : la plus grande au sommet, avec des coulées (des
    doigts de 2 pixels de large, plus ou moins longs) qui descendent dans les couloirs."""
    dx = abs(x - peak_x)
    finger = (2, 0, 4, 1, 3, 0)[(x // 2) % 6]
    return snow - dx * 0.55 + finger


def paint_range(cv: Canvas, rng_: Range, bottom: int) -> Mask:
    """Peint une chaîne jusqu'à la ligne `bottom` (exclue) ; renvoie son masque."""
    mask: Mask = set()
    for x in range(cv.w):
        top, who = rng_.ridge(x)
        y0 = int(round(top))
        for y in range(max(0, y0), bottom):
            i = rng_.owner(x, y, who)
            lit = x < rng_.spine(i, y)
            c = rng_.lit if lit else rng_.shade
            in_snow = y - y0 < snow_depth(x, rng_.peaks[who][0], rng_.snow) and y - rng_.peaks[who][1] < rng_.snow * 2
            if rng_.snow and in_snow:
                c = (rng_.snow_lit if lit else rng_.snow_shade) or c
            cv.put(x, y, c, rng_.tag)
            mask.add((x, y))
    for (cx, cy, n) in rng_.crevices:              # failles : des traits d'ombre parallèles à l'arête
        for k in range(n):
            x, y = cx + int(k * rng_.drift * 2), cy + 2 * k
            for yy in (y, y + 1):
                if (x, yy) in mask and cv.get(x, yy) == rng_.lit:
                    cv.put(x, yy, rng_.shade, rng_.tag)
    for (cx, cy, n) in rng_.ledges:                # corniches : des traits clairs qui descendent à 1:2
        for k in range(n):
            x, y = cx + k, cy + k // 2
            if (x, y) in mask and cv.get(x, y) == rng_.shade:
                cv.put(x, y, rng_.ledge or rng_.lit, rng_.tag)
    return mask


def mist_band(cv: Canvas, y0: int, y1: int, color: str, over: set[str], fade: int = 4) -> None:
    """Une nappe de brume horizontale de y0 à y1 : un aplat sur les couleurs `over`, tramé vers le haut
    sur `fade` lignes (la brume monte du fond de la vallée)."""
    for y in range(max(0, y0 - fade), min(cv.h, y1)):
        for x in range(cv.w):
            if cv.get(x, y) not in over:
                continue
            if y < y0:
                t = (y - (y0 - fade)) / fade
                if bayer(x, y) >= t:
                    continue
            cv.put(x, y, color, "fond")


def flat(cv: Canvas, mask: Mask, dark: str, mid: str, light: str | None, k_light: int = 2, k_dark: int = 2,
         tag: str | None = None, light_dir: tuple[int, int] = (-1, -1)) -> None:
    """Ombrage en aplats d'après la silhouette : un pixel dont le voisin à `k_light` pixels vers la
    lumière sort du masque est clair ; un pixel dont le voisin à `k_dark` pixels à l'opposé en sort est
    sombre. La lumière vient de `light_dir` (en haut à gauche par défaut)."""
    lx, ly = light_dir
    toward = shift(mask, -lx * k_light, -ly * k_light)     # les pixels dont le voisin côté lumière est dedans
    away = shift(mask, lx * k_dark, ly * k_dark)
    for (x, y) in mask:
        c = mid
        if (x, y) not in away:
            c = dark
        elif light is not None and (x, y) not in toward:
            c = light
        cv.put(x, y, c, tag)


def cloud_band(cv: Canvas, x0: int, x1: int, base: int, height: int, color: str, rim: str | None = None,
               under: str | None = None, bumps: int = 3, tag: str = "fond", only: set[str] | None = None) -> Mask:
    """Un nuage d'estampe : une longue bande à la base plate, au dessus en quelques bosses arrondies.
    `rim` éclaire le haut des bosses (la lumière vient d'en haut), `under` souligne la base. Avec `only`,
    le nuage ne se pose que sur ces couleurs (il passe derrière le reste)."""
    mask: Mask = set()
    span = x1 - x0
    for k in range(bumps):
        cx = x0 + span * (k + 0.5) / bumps
        r = span / bumps * 0.62
        hh = height * (1.0 if k % 2 == 0 else 0.7)
        mask |= {p for p in ellipse(cx, base, r, hh) if p[1] < base}
    mask |= {(x, y) for x in range(x0, x1) for y in range(base - max(2, height // 3), base)}
    mask = {(x, y) for (x, y) in mask if cv.inside(x, y) and (only is None or cv.get(x, y) in only)}
    for (x, y) in mask:
        c = color
        if rim is not None and (x, y - 1) not in mask:
            c = rim
        if under is not None and (x, y + 1) not in mask and y == base - 1:
            c = under
        cv.put(x, y, c, tag)
    return mask
