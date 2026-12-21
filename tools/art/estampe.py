"""Briques du style « décor » (T33) pour les objets et les scènes : les sorts et les artéfacts.

La barre est le décor du Marécage (tools/art/interface/decor_marecage.py) : de grands aplats, un tramage
ordonné (Bayer 4×4) seulement à la frontière de deux tons, la lumière en haut à gauche, des fonds calmes
et des silhouettes lisibles. Pas d'ombrage calculé pixel par pixel : un objet rond a trois tons (ombre
en croissant en bas à droite, ton propre, reflet en haut à gauche), une surface plane en a un ou deux.
"""
from __future__ import annotations

import math
import random
from typing import Sequence

from px import BAYER4, Canvas, Mask, border, ellipse

Stop = tuple[float, str]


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
