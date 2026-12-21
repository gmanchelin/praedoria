"""Reprendre une image générée (PixelLab, T27) pour la mettre aux règles de Praedoria.

Une image générée est déjà du pixel art, mais elle a ses propres couleurs, souvent en double (deux
rouges qui ne diffèrent que d'une unité), et parfois un cadre. La reprise :

1. lit l'image d'origine, gardée dans docs/art/sources/ (jamais modifiée), et n'en garde que la zone
   utile (sans le cadre) ;
2. fond les couleurs presque identiques (`TWIN_TOLERANCE`) dans la plus fréquente ;
3. donne à chaque couleur la plus proche de la palette (distance perçue, OKLab) ;
4. recadre à la taille voulue, sans jamais réduire : une illustration, un portrait ou une vignette est
   un morceau de l'image à son échelle d'origine ;
5. si l'image a encore trop de couleurs, fond les plus rares dans leur plus proche voisine.

Le script de la carte (tools/art/cartes/<id>.py ou portraits/<id>.py) choisit ses cadrages et peut
retoucher des pixels à la main après la reprise. Mode d'emploi : tools/art/README.md.
"""
from __future__ import annotations

from collections import Counter
from PIL import Image

from px import PAL, ROOT, Canvas, Mask, N4

SOURCES = ROOT / "docs" / "art" / "sources"
TWIN_TOLERANCE = 2                     # écart maximal par canal entre deux couleurs « jumelles »
DISTINCT_LIMIT = 5.0                   # écart perçu accepté pour garder deux couleurs d'origine distinctes

RGB = tuple[int, int, int]
Box = tuple[int, int, int, int]        # x, y, largeur, hauteur


# ============================================================================ couleurs perçues

def _linear(c: int) -> float:
    v = c / 255
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def oklab(rgb: RGB) -> tuple[float, float, float]:
    """La couleur dans l'espace OKLab, où la distance suit l'écart perçu."""
    r, g, b = (_linear(v) for v in rgb)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def distance(a: RGB, b: RGB) -> float:
    """Écart perçu entre deux couleurs (×100 : moins de 2, on ne le voit pas ; plus de 5, si)."""
    la, lb = oklab(a), oklab(b)
    return 100 * sum((x - y) ** 2 for x, y in zip(la, lb)) ** 0.5


def nearest(rgb: RGB, names: list[str] | None = None) -> str:
    """Le nom de la couleur de la palette la plus proche (parmi `names`, toute la palette par défaut)."""
    candidates = names if names is not None else list(PAL.rgb)
    return min(candidates, key=lambda name: distance(rgb, PAL[name]))


# ============================================================================ l'image d'origine

class Source:
    """Une image générée, sans son cadre, ses couleurs jumelles fondues, ramenée à la palette."""

    def __init__(self, file_name: str, content: Box) -> None:
        """`content` : la zone utile de l'image (sans le cadre), x, y, largeur, hauteur."""
        image = Image.open(SOURCES / file_name).convert("RGB")
        x0, y0, w, h = content
        self.w, self.h = w, h
        pixels = image.load()
        raw = [[pixels[x0 + x, y0 + y] for x in range(w)] for y in range(h)]
        self.rgb = self._merge_twins(raw)
        self.names = self._assign(self.colors())

    def colors(self) -> Counter[RGB]:
        return Counter(c for row in self.rgb for c in row)

    @staticmethod
    def _merge_twins(raw: list[list[RGB]]) -> list[list[RGB]]:
        counts = Counter(c for row in raw for c in row)
        keep: list[RGB] = []
        twin_of: dict[RGB, RGB] = {}
        for color, _ in counts.most_common():
            match = next((k for k in keep if max(abs(a - b) for a, b in zip(color, k)) <= TWIN_TOLERANCE), None)
            if match is None:
                keep.append(color)
                twin_of[color] = color
            else:
                twin_of[color] = match
        return [[twin_of[c] for c in row] for row in raw]

    @staticmethod
    def _assign(counts: Counter[RGB]) -> dict[RGB, str]:
        """Chaque couleur d'origine reçoit la plus proche de la palette. Deux couleurs d'origine ne
        partagent une couleur de palette que si aucune autre n'est assez proche (`DISTINCT_LIMIT`) :
        sinon deux tons d'un dégradé se fondraient. Les plus fréquentes choisissent d'abord."""
        names: dict[RGB, str] = {}
        taken: set[str] = set()
        for color, _ in counts.most_common():
            best = nearest(color)
            if best in taken:
                free = [n for n in PAL.rgb if n not in taken]
                alternative = nearest(color, free)
                if distance(color, PAL[alternative]) <= DISTINCT_LIMIT:
                    best = alternative
            names[color] = best
            taken.add(best)
        return names

    def subject_mask(self, background: list[Box], keep: frozenset[tuple[int, int]] = frozenset()) -> Mask:
        """Le sujet : tout ce que le fond n'atteint pas. Le fond part des bords de l'image et ne passe que
        par les couleurs vues dans les zones `background` (du fond pur, choisies à l'œil). `keep` : des
        pixels du sujet aux couleurs du fond (un roseau vert devant la brume verte)."""
        passable = {self.rgb[y][x] for (bx, by, bw, bh) in background
                    for y in range(by, by + bh) for x in range(bx, bx + bw)}
        edges = ([(x, 0) for x in range(self.w)] + [(x, self.h - 1) for x in range(self.w)]
                 + [(0, y) for y in range(self.h)] + [(self.w - 1, y) for y in range(self.h)])
        reached: Mask = set()
        todo = [p for p in edges if p not in keep and self.rgb[p[1]][p[0]] in passable]
        while todo:
            x, y = todo.pop()
            if (x, y) in reached:
                continue
            reached.add((x, y))
            for dx, dy in N4:
                nx, ny = x + dx, y + dy
                if (0 <= nx < self.w and 0 <= ny < self.h and (nx, ny) not in reached
                        and (nx, ny) not in keep and self.rgb[ny][nx] in passable):
                    todo.append((nx, ny))
        return {(x, y) for y in range(self.h) for x in range(self.w)} - reached

    def crop(self, box: Box, subject: Mask = frozenset(), cut_out: bool = False) -> Canvas:
        """Un morceau de l'image, à son échelle, en couleurs de la palette. `subject` (en coordonnées de
        l'image) devient le sujet du morceau (pour sa silhouette) ; `cut_out` rend le reste transparent."""
        x0, y0, w, h = box
        if x0 < 0 or y0 < 0 or x0 + w > self.w or y0 + h > self.h:
            raise ValueError(f"cadrage {box} hors de l'image ({self.w}×{self.h})")
        canvas = Canvas(w, h)
        for y in range(h):
            for x in range(w):
                inside = (x0 + x, y0 + y) in subject
                canvas.put(x, y, None if cut_out and not inside else self.names[self.rgb[y0 + y][x0 + x]])
                if inside:
                    canvas.subject.add((x, y))
        return canvas

    def report(self) -> list[tuple[RGB, int, str, float]]:
        """Chaque couleur d'origine, son nombre de pixels, sa couleur de palette et l'écart perçu."""
        return [(c, n, self.names[c], distance(c, PAL[self.names[c]])) for c, n in self.colors().most_common()]


# ============================================================================ après la reprise

def limit_colors(canvas: Canvas, max_colors: int, keep: tuple[str, ...] = ()) -> None:
    """Fond la couleur la plus rare dans sa plus proche voisine, jusqu'à `max_colors` couleurs.
    Les couleurs de `keep` ne disparaissent jamais (un contour, l'or d'un détail)."""
    while True:
        counts = Counter(canvas.get(x, y) for y in range(canvas.h) for x in range(canvas.w))
        counts.pop(None, None)
        if len(counts) <= max_colors:
            return
        rare = min((c for c in counts if c not in keep), key=lambda c: counts[c])
        target = nearest(PAL[rare], [c for c in counts if c != rare])
        for y in range(canvas.h):
            for x in range(canvas.w):
                if canvas.get(x, y) == rare:
                    canvas.put(x, y, target)
