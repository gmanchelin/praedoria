"""Outils communs aux générateurs de l'habillage de l'interface (T18a).

- Palette : lue dans docs/art/praedoria.gpl. Chaque couleur a une clé courte tirée de son nom :
  « Sauge 3 » -> "sauge_3", « Peau grise 2 » -> "peau_grise_2", « Portée 1 » -> "portee_1".
- Canvas : une grille de clés de palette (None = transparent). On ne dessine qu'avec des clés de la
  palette, ce qui garantit que l'image finale n'a aucune couleur hors palette.
- save_strict : refuse une image à la mauvaise taille, avec une couleur hors palette ou un alpha autre
  que 0 ou 255.

Aucune dépendance hors Pillow.
"""
from __future__ import annotations

import math
import random
import unicodedata
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
GPL = ROOT / "docs" / "art" / "praedoria.gpl"


def _key(name: str) -> str:
    text = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode("ascii")
    return "_".join(text.lower().replace("-", " ").split())


def load_palette(path: Path = GPL) -> dict[str, tuple[int, int, int]]:
    pal: dict[str, tuple[int, int, int]] = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        parts = line.split()
        if len(parts) >= 4 and all(p.isdigit() for p in parts[:3]):
            pal[_key(" ".join(parts[3:]))] = (int(parts[0]), int(parts[1]), int(parts[2]))
    return pal


PAL = load_palette()
RGB_SET = set(PAL.values())


def rgb(key: str) -> tuple[int, int, int]:
    return PAL[key]


def luma(key: str) -> float:
    r, g, b = PAL[key]
    return 0.299 * r + 0.587 * g + 0.114 * b


class Canvas:
    """Grille de clés de palette ; None = transparent."""

    def __init__(self, w: int, h: int, fill: str | None = None):
        self.w, self.h = w, h
        if fill is not None and fill not in PAL:
            raise KeyError(fill)
        self.px: list[list[str | None]] = [[fill] * w for _ in range(h)]

    # -- accès
    def inside(self, x: int, y: int) -> bool:
        return 0 <= x < self.w and 0 <= y < self.h

    def put(self, x: int, y: int, c: str | None) -> None:
        if c is not None and c not in PAL:
            raise KeyError(c)
        if self.inside(x, y):
            self.px[y][x] = c

    def get(self, x: int, y: int) -> str | None:
        if self.inside(x, y):
            return self.px[y][x]
        return None

    # -- primitives
    def rect(self, x: int, y: int, w: int, h: int, c: str | None) -> None:
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.put(xx, yy, c)

    def hline(self, x0: int, x1: int, y: int, c: str | None) -> None:
        for x in range(min(x0, x1), max(x0, x1) + 1):
            self.put(x, y, c)

    def vline(self, x: int, y0: int, y1: int, c: str | None) -> None:
        for y in range(min(y0, y1), max(y0, y1) + 1):
            self.put(x, y, c)

    def frame(self, x: int, y: int, w: int, h: int, c: str) -> None:
        self.hline(x, x + w - 1, y, c)
        self.hline(x, x + w - 1, y + h - 1, c)
        self.vline(x, y, y + h - 1, c)
        self.vline(x + w - 1, y, y + h - 1, c)

    def fill(self, mask, c) -> None:
        """c : une clé, ou une fonction (x, y) -> clé."""
        for (x, y) in mask:
            self.put(x, y, c(x, y) if callable(c) else c)

    def sprite(self, ox: int, oy: int, rows: list[str], keys: dict[str, str | None]) -> None:
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                if ch in keys:
                    self.put(ox + i, oy + j, keys[ch])

    def paste(self, other: "Canvas", ox: int, oy: int) -> None:
        for y in range(other.h):
            for x in range(other.w):
                c = other.px[y][x]
                if c is not None:
                    self.put(ox + x, oy + y, c)

    def copy(self) -> "Canvas":
        out = Canvas(self.w, self.h)
        out.px = [row[:] for row in self.px]
        return out

    def crop(self, x: int, y: int, w: int, h: int) -> "Canvas":
        out = Canvas(w, h)
        for yy in range(h):
            for xx in range(w):
                out.px[yy][xx] = self.get(x + xx, y + yy)
        return out

    def recolor(self, mapping: dict[str, str]) -> "Canvas":
        out = self.copy()
        for y in range(self.h):
            for x in range(self.w):
                c = out.px[y][x]
                if c in mapping:
                    out.px[y][x] = mapping[c]
        return out

    def to_image(self) -> Image.Image:
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        data = []
        for row in self.px:
            for c in row:
                data.append((0, 0, 0, 0) if c is None else PAL[c] + (255,))
        img.putdata(data)
        return img

    def colors(self) -> set[str]:
        return {c for row in self.px for c in row if c is not None}


# -- masques ------------------------------------------------------------------

def ellipse(cx: float, cy: float, rx: float, ry: float) -> set[tuple[int, int]]:
    out = set()
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx = (x + 0.5 - cx) / rx
            dy = (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                out.add((x, y))
    return out


def polygon(pts: list[tuple[float, float]]) -> set[tuple[int, int]]:
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    out = set()
    n = len(pts)
    for y in range(int(min(ys)) - 1, int(max(ys)) + 2):
        for x in range(int(min(xs)) - 1, int(max(xs)) + 2):
            px, py = x + 0.5, y + 0.5
            inside = False
            j = n - 1
            for i in range(n):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > py) != (yj > py):
                    if px < xi + (py - yi) * (xj - xi) / (yj - yi):
                        inside = not inside
                j = i
            if inside:
                out.add((x, y))
    return out


def rect_mask(x: int, y: int, w: int, h: int) -> set[tuple[int, int]]:
    return {(xx, yy) for yy in range(y, y + h) for xx in range(x, x + w)}


N4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
N8 = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))


def border(mask: set[tuple[int, int]], diag: bool = False) -> set[tuple[int, int]]:
    nb = N8 if diag else N4
    return {(x, y) for (x, y) in mask if any((x + dx, y + dy) not in mask for dx, dy in nb)}


def outer(mask: set[tuple[int, int]], diag: bool = False) -> set[tuple[int, int]]:
    """Pixels hors du masque qui le touchent (contour extérieur)."""
    nb = N8 if diag else N4
    return {(x + dx, y + dy) for (x, y) in mask for dx, dy in nb} - mask


def line(x0: float, y0: float, x1: float, y1: float) -> list[tuple[int, int]]:
    """Ligne de Bresenham (pixels entiers, sans doublons)."""
    x0, y0, x1, y1 = round(x0), round(y0), round(x1), round(y1)
    pts = []
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    while True:
        pts.append((x0, y0))
        if x0 == x1 and y0 == y1:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy
    return pts


def bezier(pts: list[tuple[float, float]], steps: int = 64) -> list[tuple[float, float]]:
    out = []
    n = len(pts) - 1
    for i in range(steps + 1):
        t = i / steps
        x = y = 0.0
        for k, (px, py) in enumerate(pts):
            b = math.comb(n, k) * (t ** k) * ((1 - t) ** (n - k))
            x += b * px
            y += b * py
        out.append((x, y))
    return out


def thick_path(path: list[tuple[float, float]], width_fn) -> set[tuple[int, int]]:
    """Masque d'un trait épais le long d'un chemin ; width_fn(t) donne le rayon (t de 0 à 1)."""
    out = set()
    n = len(path)
    for i, (x, y) in enumerate(path):
        r = width_fn(i / max(1, n - 1))
        out |= ellipse(x, y, max(0.5, r), max(0.5, r))
    return out


# -- lumière et bruit ------------------------------------------------------------

def norm(v):
    l = math.sqrt(sum(a * a for a in v))
    return tuple(a / l for a in v)


LIGHT = norm((-0.6, -0.8, 0.7))


def lambert(x: int, y: int, cx: float, cy: float, rx: float, ry: float, lift: float = 0.15) -> float:
    dx = (x + 0.5 - cx) / rx
    dy = (y + 0.5 - cy) / ry
    d = dx * dx + dy * dy
    if d > 1.0:
        return -1.0
    n = norm((dx, dy, math.sqrt(1.0 - d) + lift))
    return n[0] * LIGHT[0] + n[1] * LIGHT[1] + n[2] * LIGHT[2]


def band(v: float, ramp: list[str], thresholds: list[float]) -> str:
    for t, c in zip(thresholds, ramp):
        if v < t:
            return c
    return ramp[-1]


BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def bayer(x: int, y: int) -> float:
    """Seuil de tramage ordonné 4x4, entre 0 et 1."""
    return (BAYER4[y % 4][x % 4] + 0.5) / 16.0


class ValueNoise:
    """Bruit de valeur 2D déterministe (graine), avec octaves."""

    def __init__(self, seed: int):
        self.rng = random.Random(seed)
        self.perm = list(range(256))
        self.rng.shuffle(self.perm)
        self.vals = [self.rng.random() for _ in range(256)]

    def _v(self, ix: int, iy: int) -> float:
        return self.vals[self.perm[(self.perm[ix & 255] + iy) & 255]]

    def at(self, x: float, y: float) -> float:
        ix, iy = math.floor(x), math.floor(y)
        fx, fy = x - ix, y - iy
        sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a = self._v(ix, iy) + (self._v(ix + 1, iy) - self._v(ix, iy)) * sx
        b = self._v(ix, iy + 1) + (self._v(ix + 1, iy + 1) - self._v(ix, iy + 1)) * sx
        return a + (b - a) * sy

    def fbm(self, x: float, y: float, octaves: int = 4, lac: float = 2.0, gain: float = 0.5) -> float:
        total, amp, freq, norm_ = 0.0, 1.0, 1.0, 0.0
        for _ in range(octaves):
            total += amp * self.at(x * freq, y * freq)
            norm_ += amp
            amp *= gain
            freq *= lac
        return total / norm_


# -- export ------------------------------------------------------------------

def pixels(img: Image.Image) -> list[tuple[int, int, int, int]]:
    """Pixels RGBA, ligne par ligne (get_flattened_data remplace getdata depuis Pillow 12)."""
    rgba = img.convert("RGBA")
    flat = getattr(rgba, "get_flattened_data", None)
    return list(flat() if flat else rgba.getdata())


def check_image(img: Image.Image, size: tuple[int, int]) -> list[str]:
    errors = []
    if img.size != tuple(size):
        errors.append(f"taille {img.size[0]}x{img.size[1]} au lieu de {size[0]}x{size[1]}")
    bad_alpha = 0
    off = set()
    for (r, g, b, a) in pixels(img):
        if a not in (0, 255):
            bad_alpha += 1
        elif a == 255 and (r, g, b) not in RGB_SET:
            off.add((r, g, b))
    if bad_alpha:
        errors.append(f"{bad_alpha} pixels semi-transparents")
    if off:
        errors.append(f"{len(off)} couleurs hors palette, ex. {sorted(off)[:4]}")
    return errors


def save_strict(canvas: Canvas | Image.Image, path: Path, size: tuple[int, int]) -> None:
    img = canvas.to_image() if isinstance(canvas, Canvas) else canvas
    errors = check_image(img, size)
    if errors:
        raise ValueError(f"{path} refusée : " + " ; ".join(errors))
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)


def upscale(img: Image.Image, k: int) -> Image.Image:
    return img.resize((img.width * k, img.height * k), Image.NEAREST)
