"""Boîte à outils pixel art de Praedoria : palette, toile, formes, ombrage, contour, export strict.

Tout se passe sur la grille : les formes sont des ensembles de pixels (« masques »), la toile range un
nom de couleur de la palette par pixel. Rien n'est lissé, rien n'est réduit : on dessine à la taille
native. Mode d'emploi et exemples : tools/art/README.md.
"""
from __future__ import annotations

import io
import math
import time
from pathlib import Path
from typing import Callable, Iterable, Sequence

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
GPL = ROOT / "docs" / "art" / "praedoria.gpl"

Pixel = tuple[int, int]
Mask = set[Pixel]
Point = tuple[float, float]
Vec3 = tuple[float, float, float]

N4: tuple[Pixel, ...] = ((1, 0), (-1, 0), (0, 1), (0, -1))
N8: tuple[Pixel, ...] = N4 + ((1, 1), (1, -1), (-1, 1), (-1, -1))


# ============================================================================ palette

class Palette:
    """Les couleurs de docs/art/praedoria.gpl, par nom (« Sauge 3 ») et par groupe."""

    def __init__(self, path: Path = GPL) -> None:
        self.rgb: dict[str, tuple[int, int, int]] = {}
        self.groups: dict[str, list[str]] = {}
        group = "?"
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.startswith("# Groupe :"):
                group = line.removeprefix("# Groupe :").strip()
                self.groups[group] = []
            elif line.strip()[:1].isdigit():
                parts = line.split()
                name = " ".join(parts[3:])
                self.rgb[name] = (int(parts[0]), int(parts[1]), int(parts[2]))
                self.groups.setdefault(group, []).append(name)
        self.by_rgb: dict[tuple[int, int, int], str] = {}
        for name, value in self.rgb.items():
            self.by_rgb.setdefault(value, name)

    def __contains__(self, name: object) -> bool:
        return name in self.rgb

    def __getitem__(self, name: str) -> tuple[int, int, int]:
        try:
            return self.rgb[name]
        except KeyError:
            raise KeyError(f"couleur absente de la palette : {name!r}") from None

    def family(self, prefix: str) -> list[str]:
        """Les couleurs « prefix 1 », « prefix 2 »… dans l'ordre de leur numéro."""
        found = [n for n in self.rgb if n.rsplit(" ", 1)[0] == prefix and n.rsplit(" ", 1)[-1].isdigit()]
        if not found:
            raise KeyError(f"aucune couleur nommée {prefix!r} dans la palette")
        return sorted(found, key=lambda n: int(n.rsplit(" ", 1)[1]))


PAL = Palette()


class Ramp(list):
    """Une rampe de couleurs, de la plus sombre à la plus claire (noms de la palette)."""

    def __init__(self, names: Iterable[str]) -> None:
        super().__init__(names)
        for name in self:
            PAL[name]  # erreur claire si un nom n'existe pas

    def at(self, i: int) -> str:
        return self[max(0, min(len(self) - 1, i))]

    def shift(self, color: str | None, n: int) -> str | None:
        """La couleur n crans plus claire (n > 0) ou plus sombre (n < 0) ; inchangée si hors rampe."""
        if color not in self:
            return color
        return self.at(self.index(color) + n)

    def tone(self, v: float, thresholds: Sequence[float] | None = None) -> str:
        """Choisit un ton selon v. Sans seuils, v de 0 à 1 se répartit également sur la rampe."""
        if thresholds is None:
            return self.at(int(v * len(self)))
        return band(v, self, thresholds)


def ramp(prefix: str, *numbers: int) -> Ramp:
    """ramp('Acier') : toute la famille ; ramp('Sauge', 1, 2, 3) : seulement ces numéros."""
    if numbers:
        return Ramp(f"{prefix} {n}" for n in numbers)
    return Ramp(PAL.family(prefix))


def band(v: float, tones: Sequence[str], thresholds: Sequence[float]) -> str:
    """Le ton tones[i] du premier seuil thresholds[i] que v ne dépasse pas (len(tones) = seuils + 1)."""
    for t, c in zip(thresholds, tones):
        if v < t:
            return c
    return tones[len(thresholds)] if len(tones) > len(thresholds) else tones[-1]


# Rampes communes (voir README) : utiliser celles-ci garde la troupe cohérente.
SKIN = ramp("Sauge", 1, 2, 3, 4, 6, 8)          # peau des Batraciens, du contour au reflet
BELLY = ramp("Sauge", 5, 7, 9)                  # gorge et ventre clairs
GREY_SKIN = ramp("Peau grise")                  # peau âgée ou terne
IRON = ramp("Gris", 1, 2, 4, 5, 7, 8)           # fer terne des Batraciens
STEEL = ramp("Acier")                           # acier poli des Oiseaux
RUSSET = ramp("Roux")                           # plumage et héraldique des Oiseaux
GOLD = ramp("Or", 1, 3, 5)                      # or (petites touches seulement)
CLOTH = ramp("Étoffe")                          # tissus ternes des Batraciens
WOOD = ramp("Bois")                             # bois et cuir usés
WATER = ramp("Eau")
MUD = ramp("Vase")
REED = ramp("Roseau")
OUTLINE = "Contour 1"                           # contour par défaut, jamais noir pur


# ============================================================================ toile

class Canvas:
    """Une image en cours de dessin : un nom de couleur (ou None, transparent) et une étiquette par pixel.

    L'étiquette (« peau », « bouclier »…) sert à retrouver une zone déjà peinte, à choisir la couleur du
    contour selon la matière, et à garder le sujet (pour le test de la silhouette).
    """

    def __init__(self, w: int, h: int, fill: str | None = None) -> None:
        if fill is not None:
            PAL[fill]
        self.w, self.h = w, h
        self.px: list[list[str | None]] = [[fill] * w for _ in range(h)]
        self.tags: list[list[str | None]] = [[None] * w for _ in range(h)]
        self.subject: Mask = set()

    # -- accès
    def inside(self, x: int, y: int) -> bool:
        return 0 <= x < self.w and 0 <= y < self.h

    def get(self, x: int, y: int) -> str | None:
        return self.px[y][x] if self.inside(x, y) else None

    def tag(self, x: int, y: int) -> str | None:
        return self.tags[y][x] if self.inside(x, y) else None

    def put(self, x: int, y: int, color: str | None, tag: str | None = None) -> None:
        if not self.inside(x, y):
            return
        if color is not None and color not in PAL.rgb:
            raise KeyError(f"couleur absente de la palette : {color!r}")
        self.px[y][x] = color
        if tag is not None:
            self.tags[y][x] = tag

    def fill(self, mask: Iterable[Pixel], color: str | Callable[[int, int], str | None],
             tag: str | None = None) -> None:
        """Remplit un masque d'une couleur, ou d'une fonction (x, y) -> couleur."""
        for (x, y) in mask:
            self.put(x, y, color(x, y) if callable(color) else color, tag)

    def stamp(self, pixels: dict[Pixel, str], tag: str | None = None) -> None:
        """Pose un dessin fait à la main (voir sprite())."""
        for (x, y), c in pixels.items():
            self.put(x, y, c, tag)

    def recolor(self, mask: Iterable[Pixel], fn: Callable[[str], str | None]) -> None:
        """Change la couleur des pixels opaques du masque : fn(couleur) -> nouvelle couleur."""
        for (x, y) in mask:
            c = self.get(x, y)
            if c is not None:
                self.put(x, y, fn(c))

    def darken(self, mask: Iterable[Pixel], tones: Ramp, n: int = 1) -> None:
        self.recolor(mask, lambda c: tones.shift(c, -n))

    def lighten(self, mask: Iterable[Pixel], tones: Ramp, n: int = 1) -> None:
        self.recolor(mask, lambda c: tones.shift(c, n))

    # -- masques lus sur la toile
    def opaque(self) -> Mask:
        return {(x, y) for y in range(self.h) for x in range(self.w) if self.px[y][x] is not None}

    def region(self, *tags: str) -> Mask:
        return {(x, y) for y in range(self.h) for x in range(self.w) if self.tags[y][x] in tags}

    def colors(self) -> set[str]:
        return {c for row in self.px for c in row if c is not None}

    # -- peinture façon portraits de Gabriel
    def paint(self, mask: Mask, shade: str | Callable[[int, int], str | None], outer: str | None,
              inner: str | None = None, tag: str | None = None) -> None:
        """Remplit le masque puis trace son contour intérieur : `outer` contre le vide, `inner` contre
        ce qui était déjà peint (None : on garde la couleur de remplissage côté intérieur)."""
        edge = border(mask)
        void = {(x, y) for (x, y) in edge
                if any(self.get(x + dx, y + dy) is None and (x + dx, y + dy) not in mask for dx, dy in N4)}
        self.fill(mask, shade, tag)
        for (x, y) in edge:
            if (x, y) in void:
                if outer is not None:
                    self.put(x, y, outer, tag)
            elif inner is not None:
                self.put(x, y, inner, tag)

    def outline(self, colors: dict[str, str] | None = None, default: str = OUTLINE,
                light: str | None = None, mask: Mask | None = None) -> None:
        """Contour extérieur du dessin : chaque pixel opaque qui touche le vide prend la couleur de
        contour de sa matière (colors[étiquette]), sinon `default`. Avec `light`, les bords tournés vers
        la lumière (en haut à gauche) prennent cette couleur, plus douce (« sel-out »)."""
        colors = colors or {}
        targets = mask if mask is not None else self.opaque()

        def void(x: int, y: int) -> bool:
            return self.inside(x, y) and self.get(x, y) is None

        edge = [(x, y) for (x, y) in targets if self.get(x, y) is not None
                and any(void(x + dx, y + dy) for dx, dy in N4)]
        for (x, y) in edge:
            c = colors.get(self.tag(x, y) or "", default)
            lit_side = void(x - 1, y) or void(x, y - 1)
            dark_side = void(x + 1, y) or void(x, y + 1)
            if light is not None and lit_side and not dark_side:
                c = light
            self.put(x, y, c)

    def outline_outside(self, colors: dict[str, str] | None = None, default: str = OUTLINE) -> None:
        """Comme outline(), mais le contour est ajouté à l'extérieur (la silhouette grossit d'un pixel)."""
        colors = colors or {}
        add: dict[Pixel, str] = {}
        for (x, y) in self.opaque():
            for dx, dy in N4:
                if self.inside(x + dx, y + dy) and self.get(x + dx, y + dy) is None:
                    add.setdefault((x + dx, y + dy), colors.get(self.tag(x, y) or "", default))
        for (x, y), c in add.items():
            self.put(x, y, c, "contour")

    # -- calques
    def paste(self, other: Canvas, dx: int = 0, dy: int = 0) -> None:
        """Colle les pixels opaques d'une autre toile (étiquettes comprises)."""
        for y in range(other.h):
            for x in range(other.w):
                c = other.px[y][x]
                if c is not None:
                    self.put(x + dx, y + dy, c, other.tags[y][x])

    def copy(self) -> Canvas:
        out = Canvas(self.w, self.h)
        out.px = [row[:] for row in self.px]
        out.tags = [row[:] for row in self.tags]
        out.subject = set(self.subject)
        return out

    def flipped(self) -> Canvas:
        """Miroir gauche-droite (pour réutiliser un élément ; jamais pour retourner une créature entière :
        la lumière viendrait alors de la droite)."""
        out = Canvas(self.w, self.h)
        out.px = [row[::-1] for row in self.px]
        out.tags = [row[::-1] for row in self.tags]
        out.subject = {(self.w - 1 - x, y) for (x, y) in self.subject}
        return out

    # -- export
    def to_image(self) -> Image.Image:
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        data = [(*PAL[c], 255) if c is not None else (0, 0, 0, 0) for row in self.px for c in row]
        img.putdata(data)
        return img

    def save(self, path: Path | str, size: tuple[int, int], opaque: bool, max_colors: int) -> None:
        save(self.to_image(), path, size, opaque, max_colors)


def compose(background: Canvas, subject: Canvas) -> Canvas:
    """Colle le sujet (déjà contourné) sur le fond ; le résultat retient le masque du sujet."""
    out = background.copy()
    out.paste(subject)
    out.subject = subject.opaque()
    return out


# ============================================================================ export strict

class ArtError(ValueError):
    pass


def rgba_pixels(img: Image.Image) -> list[tuple[int, int, int, int]]:
    rgba = img.convert("RGBA")
    getter = getattr(rgba, "get_flattened_data", None) or rgba.getdata
    return list(getter())


def violations(img: Image.Image, size: tuple[int, int] | None, opaque: bool | None,
               max_colors: int | None) -> list[str]:
    """Les manquements d'une image aux règles de la bible (liste vide si tout va bien)."""
    problems: list[str] = []
    if size is not None and img.size != size:
        problems.append(f"taille {img.size[0]}×{img.size[1]} au lieu de {size[0]}×{size[1]}")
    pixels = rgba_pixels(img)
    alphas = {p[3] for p in pixels}
    if alphas - {0, 255}:
        problems.append("semi-transparence (alpha autre que 0 ou 255)")
    if opaque is True and 0 in alphas:
        problems.append("pixels transparents dans une image qui doit être opaque")
    colors = {p[:3] for p in pixels if p[3] == 255}
    outside = sorted(c for c in colors if c not in PAL.by_rgb)
    if outside:
        sample = ", ".join("#%02x%02x%02x" % c for c in outside[:6])
        problems.append(f"{len(outside)} couleur(s) hors palette : {sample}")
    if max_colors is not None and len(colors) > max_colors:
        problems.append(f"{len(colors)} couleurs (au plus {max_colors})")
    return problems


def save(img: Image.Image, path: Path | str, size: tuple[int, int], opaque: bool, max_colors: int) -> None:
    """Enregistre en PNG après vérification ; refuse (ArtError) une image hors des règles."""
    problems = violations(img, size, opaque, max_colors)
    if problems:
        raise ArtError(f"{Path(path).name} refusée : " + " ; ".join(problems))
    target = Path(path)
    target.parent.mkdir(parents=True, exist_ok=True)
    buffer = io.BytesIO()
    img.save(buffer, format="PNG")
    data = buffer.getvalue()
    if target.exists() and target.read_bytes() == data:
        return                                   # inchangée : on ne touche pas au fichier
    for attempt in range(5):                     # Windows : un aperçu ou l'antivirus peut tenir le fichier
        try:
            target.write_bytes(data)
            return
        except OSError:
            if attempt == 4:
                raise
            time.sleep(0.2 * (attempt + 1))


# ============================================================================ formes (masques)
# Convention : le pixel (x, y) couvre le carré [x, x+1[ × [y, y+1[ ; une forme contient les pixels dont
# le centre (x + 0.5, y + 0.5) est dedans. Centre entier = forme de largeur paire, centre en .5 = impaire.

def ellipse(cx: float, cy: float, rx: float, ry: float) -> Mask:
    out: Mask = set()
    for y in range(math.floor(cy - ry) - 1, math.ceil(cy + ry) + 1):
        for x in range(math.floor(cx - rx) - 1, math.ceil(cx + rx) + 1):
            dx = (x + 0.5 - cx) / rx
            dy = (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                out.add((x, y))
    return out


def ellipse_rot(cx: float, cy: float, rx: float, ry: float, angle: float) -> Mask:
    """Ellipse tournée de `angle` degrés (sens horaire à l'écran, puisque y descend)."""
    a = math.radians(angle)
    ca, sa = math.cos(a), math.sin(a)
    r = max(rx, ry)
    out: Mask = set()
    for y in range(math.floor(cy - r) - 1, math.ceil(cy + r) + 1):
        for x in range(math.floor(cx - r) - 1, math.ceil(cx + r) + 1):
            px, py = x + 0.5 - cx, y + 0.5 - cy
            u, v = px * ca + py * sa, -px * sa + py * ca
            if (u / rx) ** 2 + (v / ry) ** 2 <= 1.0:
                out.add((x, y))
    return out


def circle(cx: float, cy: float, r: float) -> Mask:
    return ellipse(cx, cy, r, r)


def rect(x: int, y: int, w: int, h: int) -> Mask:
    return {(i, j) for j in range(y, y + h) for i in range(x, x + w)}


def rounded_rect(x: int, y: int, w: int, h: int, r: int) -> Mask:
    """Rectangle aux coins arrondis (r en pixels), symétrique."""
    out = rect(x, y, w, h)
    for (i, j) in list(out):
        cx = x + r if i < x + r else (x + w - r if i >= x + w - r else None)
        cy = y + r if j < y + r else (y + h - r if j >= y + h - r else None)
        if cx is not None and cy is not None and math.hypot(i + 0.5 - cx, j + 0.5 - cy) > r:
            out.discard((i, j))
    return out


def polygon(pts: Sequence[Point]) -> Mask:
    out: Mask = set()
    ys = [p[1] for p in pts]
    xs = [p[0] for p in pts]
    n = len(pts)
    for y in range(math.floor(min(ys)), math.ceil(max(ys)) + 1):
        py = y + 0.5
        crossings: list[float] = []
        for i in range(n):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % n]
            if (y0 > py) != (y1 > py):
                crossings.append(x0 + (py - y0) * (x1 - x0) / (y1 - y0))
        crossings.sort()
        for a, b in zip(crossings[::2], crossings[1::2]):
            for x in range(math.floor(min(xs)), math.ceil(max(xs)) + 1):
                if a <= x + 0.5 < b:
                    out.add((x, y))
    return out


def capsule(p0: Point, p1: Point, r0: float, r1: float | None = None) -> Mask:
    """Segment épais aux bouts arrondis, rayon r0 au départ et r1 à l'arrivée (membres, hampes, plumes)."""
    r1 = r0 if r1 is None else r1
    (x0, y0), (x1, y1) = p0, p1
    vx, vy = x1 - x0, y1 - y0
    length2 = vx * vx + vy * vy or 1e-9
    rmax = max(r0, r1)
    out: Mask = set()
    for y in range(math.floor(min(y0, y1) - rmax) - 1, math.ceil(max(y0, y1) + rmax) + 1):
        for x in range(math.floor(min(x0, x1) - rmax) - 1, math.ceil(max(x0, x1) + rmax) + 1):
            px, py = x + 0.5, y + 0.5
            t = max(0.0, min(1.0, ((px - x0) * vx + (py - y0) * vy) / length2))
            r = r0 + (r1 - r0) * t
            if math.hypot(px - (x0 + t * vx), py - (y0 + t * vy)) <= r:
                out.add((x, y))
    return out


def sprite(rows: Sequence[str], keys: dict[str, str], ox: int = 0, oy: int = 0) -> dict[Pixel, str]:
    """Un dessin fait à la main, ligne par ligne : chaque caractère de `keys` donne une couleur, les
    autres (« . ») sont transparents. À poser avec Canvas.stamp()."""
    out: dict[Pixel, str] = {}
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in keys:
                PAL[keys[ch]]
                out[(ox + i, oy + j)] = keys[ch]
    return out


def mask_of(rows: Sequence[str], ox: int = 0, oy: int = 0, on: str = "#") -> Mask:
    """Un masque dessiné à la main : les caractères `on` sont dedans."""
    return {(ox + i, oy + j) for j, row in enumerate(rows) for i, ch in enumerate(row) if ch in on}


# ---------------------------------------------------------------------------- lignes et courbes

def line(p0: Pixel, p1: Pixel) -> list[Pixel]:
    """Ligne de Bresenham entre deux pixels : marches régulières, sans doublon."""
    (x0, y0), (x1, y1) = (round(p0[0]), round(p0[1])), (round(p1[0]), round(p1[1]))
    dx, dy = abs(x1 - x0), -abs(y1 - y0)
    sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
    err = dx + dy
    out: list[Pixel] = []
    while True:
        out.append((x0, y0))
        if (x0, y0) == (x1, y1):
            return out
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x0 += sx
        if e2 <= dx:
            err += dx
            y0 += sy


def polyline(pts: Sequence[Pixel]) -> list[Pixel]:
    out: list[Pixel] = []
    for a, b in zip(pts, pts[1:]):
        seg = line(a, b)
        out.extend(seg[1:] if out else seg)
    return pixel_perfect(out)


def pixel_perfect(path: list[Pixel]) -> list[Pixel]:
    """Retire les coins en L d'un tracé d'un pixel d'épaisseur (le « pixel perfect » d'Aseprite)."""
    out: list[Pixel] = []
    for p in path:
        if out and out[-1] == p:
            continue
        out.append(p)
        if len(out) >= 3:
            (ax, ay), (bx, by), (cx, cy) = out[-3], out[-2], out[-1]
            if abs(ax - cx) == 1 and abs(ay - cy) == 1 and (abs(ax - bx) + abs(ay - by)) == 1:
                del out[-2]
    return out


def curve(pts: Sequence[Point], samples: int = 400) -> list[Pixel]:
    """Courbe lisse d'un pixel d'épaisseur passant par les points (Catmull-Rom), sans coins en L."""
    if len(pts) == 2:
        return line((math.floor(pts[0][0]), math.floor(pts[0][1])), (math.floor(pts[1][0]), math.floor(pts[1][1])))
    ext = [pts[0]] + list(pts) + [pts[-1]]
    raw: list[Pixel] = []
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        steps = max(8, samples // (len(pts) - 1))
        for s in range(steps + 1):
            t = s / steps
            t2, t3 = t * t, t * t * t
            x = 0.5 * (2 * p1[0] + (-p0[0] + p2[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2
                       + (-p0[0] + 3 * p1[0] - 3 * p2[0] + p3[0]) * t3)
            y = 0.5 * (2 * p1[1] + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2
                       + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
            p = (math.floor(x), math.floor(y))
            if raw and max(abs(p[0] - raw[-1][0]), abs(p[1] - raw[-1][1])) > 1:
                raw.extend(line(raw[-1], p)[1:])
            elif not raw or raw[-1] != p:
                raw.append(p)
    return pixel_perfect(raw)


def stroke(path: Sequence[Point], width: float) -> Mask:
    """Tracé épais le long d'une polyligne (largeur en pixels)."""
    out: Mask = set()
    for a, b in zip(path, path[1:]):
        out |= capsule(a, b, width / 2)
    return out


# ---------------------------------------------------------------------------- opérations sur les masques

def border(mask: Mask, n8: bool = False) -> Mask:
    """Les pixels du masque qui touchent l'extérieur (contour intérieur)."""
    nb = N8 if n8 else N4
    return {(x, y) for (x, y) in mask if any((x + dx, y + dy) not in mask for dx, dy in nb)}


def halo(mask: Mask, n8: bool = False) -> Mask:
    """Les pixels hors du masque qui le touchent (contour extérieur)."""
    nb = N8 if n8 else N4
    return {(x + dx, y + dy) for (x, y) in mask for dx, dy in nb if (x + dx, y + dy) not in mask}


def grow(mask: Mask, n: int = 1, n8: bool = False) -> Mask:
    out = set(mask)
    for _ in range(n):
        out |= halo(out, n8)
    return out


def shrink(mask: Mask, n: int = 1, n8: bool = False) -> Mask:
    out = set(mask)
    for _ in range(n):
        out -= border(out, n8)
    return out


def shift(mask: Iterable[Pixel], dx: int, dy: int) -> Mask:
    return {(x + dx, y + dy) for (x, y) in mask}


def mirror(mask: Iterable[Pixel], axis: float) -> Mask:
    """Miroir gauche-droite autour de la verticale x = axis (axis = 20.0 : entre les pixels 19 et 20)."""
    return {(math.floor(2 * axis - x - 1 + 1e-9), y) for (x, y) in mask}


def bbox(mask: Iterable[Pixel]) -> tuple[int, int, int, int]:
    xs, ys = zip(*mask)
    return min(xs), min(ys), max(xs), max(ys)


def where(mask: Iterable[Pixel], test: Callable[[int, int], bool]) -> Mask:
    """Les pixels du masque qui vérifient test(x, y) (ex. : sous une droite, à gauche d'une courbe)."""
    return {(x, y) for (x, y) in mask if test(x, y)}


def below(path: Sequence[Pixel]) -> Callable[[int, int], bool]:
    """Test « sous ce tracé » à utiliser avec where() (tracé de curve() ou line())."""
    top: dict[int, int] = {}
    for (x, y) in path:
        top[x] = min(top.get(x, y), y)
    return lambda x, y: x in top and y > top[x]


def largest_component(mask: Mask) -> Mask:
    """La plus grande partie d'un seul tenant (voisinage 4) : retire les miettes d'une découpe."""
    left = set(mask)
    best: Mask = set()
    while left:
        start = left.pop()
        part, todo = {start}, [start]
        while todo:
            x, y = todo.pop()
            for dx, dy in N4:
                q = (x + dx, y + dy)
                if q in left:
                    left.discard(q)
                    part.add(q)
                    todo.append(q)
        if len(part) > len(best):
            best = part
    return best


# ============================================================================ lumière et ombrage

def normalize(v: Vec3) -> Vec3:
    n = math.sqrt(sum(a * a for a in v)) or 1.0
    return (v[0] / n, v[1] / n, v[2] / n)


LIGHT: Vec3 = normalize((-0.6, -0.8, 0.7))   # lumière principale : en haut à gauche, vers le spectateur
VIEW: Vec3 = (0.0, 0.0, 1.0)


def dot(a: Vec3, b: Vec3) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


class Form:
    """Une forme en relief : donne la normale (vecteur unitaire, z vers le spectateur) d'un pixel."""

    def normal(self, x: int, y: int) -> Vec3 | None:
        raise NotImplementedError

    def lit(self, x: int, y: int, light: Vec3 = LIGHT) -> float:
        """Éclairement de Lambert, de -1 (dos à la lumière) à 1 (face à elle)."""
        n = self.normal(x, y)
        return -1.0 if n is None else dot(n, light)


class Ellipsoids(Form):
    """Union d'ellipsoïdes (cx, cy, rx, ry) ou (cx, cy, rx, ry, angle), comme une tête de crapaud. `bulge`
    aplatit le relief : 0 = demi-sphère, plus grand = plus plat (Gabriel utilise 0.15)."""

    def __init__(self, ells: Sequence[tuple[float, ...]], bulge: float = 0.15) -> None:
        self.ells = [tuple(e) if len(e) == 5 else (*e, 0.0) for e in ells]
        self.bulge = bulge

    def mask(self) -> Mask:
        out: Mask = set()
        for (cx, cy, rx, ry, a) in self.ells:
            out |= ellipse(cx, cy, rx, ry) if a == 0 else ellipse_rot(cx, cy, rx, ry, a)
        return out

    def normal(self, x: int, y: int) -> Vec3 | None:
        best, best_n = -2.0, None
        for (cx, cy, rx, ry, a) in self.ells:
            ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
            px, py = x + 0.5 - cx, y + 0.5 - cy
            du = (px * ca + py * sa) / rx
            dv = (-px * sa + py * ca) / ry
            d = du * du + dv * dv
            if d <= 1.0:
                nx, ny = du * ca - dv * sa, du * sa + dv * ca          # retour au repère de l'image
                n = normalize((nx, ny, math.sqrt(1.0 - d) + self.bulge))
                v = dot(n, LIGHT)
                if v > best:
                    best, best_n = v, n
        return best_n


class Cylinder(Form):
    """Cylindre d'axe p0 → p1 et de rayon r (bras, hampe, rouleau de tissu) : arrondi en travers seulement."""

    def __init__(self, p0: Point, p1: Point, r: float) -> None:
        self.p0, self.p1, self.r = p0, p1, r
        vx, vy = p1[0] - p0[0], p1[1] - p0[1]
        n = math.hypot(vx, vy) or 1.0
        self.ax, self.ay = vx / n, vy / n

    def normal(self, x: int, y: int) -> Vec3 | None:
        px, py = x + 0.5 - self.p0[0], y + 0.5 - self.p0[1]
        across = px * -self.ay + py * self.ax       # distance signée à l'axe
        s = max(-1.0, min(1.0, across / self.r))
        return normalize((-self.ay * s, self.ax * s, math.sqrt(1.0 - s * s) + 0.1))


class Plane(Form):
    """Facette plate d'orientation fixe (armure anguleuse, pierre taillée) : un seul ton par facette."""

    def __init__(self, nx: float, ny: float, nz: float = 1.0) -> None:
        self.n = normalize((nx, ny, nz))

    def normal(self, x: int, y: int) -> Vec3 | None:
        return self.n


class Relief(Form):
    """Relief tiré d'un masque quelconque : bords arrondis sur `radius` pixels, plat au milieu.
    Bon pour les plaques d'armure, les boucliers, les feuilles. `radius` grand = forme gonflée."""

    def __init__(self, mask: Mask, radius: float = 3.0) -> None:
        self.mask = mask
        dist = distance_inside(mask)
        self.h: dict[Pixel, float] = {}
        for p, d in dist.items():
            t = min(d, radius) / radius
            self.h[p] = radius * math.sqrt(max(0.0, 1.0 - (1.0 - t) ** 2))

    def normal(self, x: int, y: int) -> Vec3 | None:
        if (x, y) not in self.h:
            return None
        h = self.h
        gx = (h.get((x + 1, y), 0.0) - h.get((x - 1, y), 0.0)) / 2
        gy = (h.get((x, y + 1), 0.0) - h.get((x, y - 1), 0.0)) / 2
        return normalize((-gx, -gy, 1.0))


def distance_inside(mask: Mask) -> dict[Pixel, float]:
    """Distance (chanfrein 3-4) de chaque pixel du masque au bord extérieur, en pixels."""
    if not mask:
        return {}
    x0, y0, x1, y1 = bbox(mask)
    big = 1e9
    d: dict[Pixel, float] = {p: (big if p in mask else 0.0) for p in
                             ((x, y) for y in range(y0 - 1, y1 + 2) for x in range(x0 - 1, x1 + 2))}
    fwd = ((-1, 0, 3), (0, -1, 3), (-1, -1, 4), (1, -1, 4))
    bwd = ((1, 0, 3), (0, 1, 3), (1, 1, 4), (-1, 1, 4))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if (x, y) in mask:
                d[(x, y)] = min(d[(x, y)], *(d.get((x + dx, y + dy), 0.0) + w for dx, dy, w in fwd))
    for y in range(y1, y0 - 1, -1):
        for x in range(x1, x0 - 1, -1):
            if (x, y) in mask:
                d[(x, y)] = min(d[(x, y)], *(d.get((x + dx, y + dy), 0.0) + w for dx, dy, w in bwd))
    return {p: d[p] / 3.0 for p in mask}


def specular(n: Vec3 | None, light: Vec3 = LIGHT, power: float = 24.0) -> float:
    """Reflet spéculaire (Blinn-Phong) de 0 à 1 : pour l'éclat du métal poli ou d'un œil."""
    if n is None:
        return 0.0
    h = normalize((light[0] + VIEW[0], light[1] + VIEW[1], light[2] + VIEW[2]))
    return max(0.0, dot(n, h)) ** power


def chrome(n: Vec3 | None) -> float:
    """Métal poli façon « reflet du ciel » : de 0 à 1 selon que la normale regarde le sol ou le ciel, avec
    une ligne d'horizon nette. Donne tout de suite l'aspect de l'acier poli (Oiseaux)."""
    if n is None:
        return 0.0
    ry = 2 * n[2] * n[1]                # composante verticale du reflet de la vue
    rx = 2 * n[2] * n[0]
    sky = -ry - 0.25 * rx               # le ciel est en haut, un peu à gauche
    return max(0.0, min(1.0, 0.5 + 0.9 * sky))


class PointLight:
    """Lumière locale (orbe, feu, magie) : position (x, y), hauteur z au-dessus de l'image, portée."""

    def __init__(self, x: float, y: float, z: float, reach: float) -> None:
        self.x, self.y, self.z, self.reach = x, y, z, reach

    def lit(self, form: Form, x: int, y: int) -> float:
        n = form.normal(x, y)
        if n is None:
            return 0.0
        v = (self.x - x - 0.5, self.y - y - 0.5, self.z)
        dist = math.sqrt(dot(v, v))
        fall = max(0.0, 1.0 - dist / self.reach)
        return max(0.0, dot(n, normalize(v))) * fall


def shade(canvas: Canvas, mask: Mask, form: Form, tones: Sequence[str], thresholds: Sequence[float],
          tag: str | None = None, light: Vec3 = LIGHT) -> None:
    """Remplit le masque en tons de la rampe selon l'éclairement de la forme (seuils sur -1..1)."""
    canvas.fill(mask, lambda x, y: band(form.lit(x, y, light), tones, thresholds), tag)


# ============================================================================ nettoyage

def despeckle(canvas: Canvas, mask: Mask, passes: int = 2, keep: Iterable[str] = ()) -> None:
    """Retire les pixels isolés : un pixel dont aucun voisin direct n'a sa couleur prend la couleur
    majoritaire de ses voisins (si au moins deux voisins la partagent). `keep` : couleurs intouchables."""
    keep = set(keep)
    for _ in range(passes):
        for (x, y) in sorted(mask):
            c = canvas.get(x, y)
            if c is None or c in keep:
                continue
            around = [canvas.get(x + dx, y + dy) for dx, dy in N4]
            if c in around:
                continue
            best = max(dict.fromkeys(around), key=around.count)   # égalité : le premier voisin (N4) gagne
            if best is not None and best not in keep and around.count(best) >= 2:
                canvas.put(x, y, best)


def orphans(canvas: Canvas, mask: Mask | None = None) -> list[Pixel]:
    """Les pixels qui n'ont aucun voisin (même en diagonale) de leur couleur : à vérifier à l'œil."""
    area = mask if mask is not None else canvas.opaque()
    return sorted((x, y) for (x, y) in area if canvas.get(x, y) is not None
                  and all(canvas.get(x + dx, y + dy) != canvas.get(x, y) for dx, dy in N8))


# ============================================================================ fonds

BAYER4 = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))


def gradient_bands(canvas: Canvas, mask: Mask, tones: Sequence[str], y0: int, y1: int,
                   dither: int = 4, tag: str = "fond") -> None:
    """Dégradé vertical en bandes (ciel, eau) de y0 à y1. À chaque changement de ton, un tramage ordonné
    (matrice de Bayer) progressif sur `dither` lignes : 0 = bandes nettes. Réservé aux grands fonds :
    jamais de tramage sur un personnage."""
    n = len(tones)
    step = max(1.0, (y1 - y0) / n)
    for (x, y) in mask:
        t = (y - y0) / step                       # position en « bandes »
        i = max(0, min(n - 1, math.floor(t)))
        c = tones[i]
        if dither and i + 1 < n:
            into = (y - (y0 + (i + 1) * step - dither / 2)) / dither    # 0..1 sur la zone de transition
            if 0 <= into < 1 and BAYER4[y % 4][x % 4] < into * 16:
                c = tones[i + 1]
        elif dither and i == n - 1 and t < n:
            pass
        canvas.put(x, y, c, tag)
