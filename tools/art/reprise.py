"""Reprendre une image générée (PixelLab, T27) pour la mettre aux règles de Praedoria.

Une image générée est déjà du pixel art, mais elle a ses propres couleurs, souvent en double (deux
rouges qui ne diffèrent que d'une unité), et parfois un cadre. La reprise :

1. lit l'image d'origine, gardée dans docs/art/sources/ (jamais modifiée), et n'en garde que la zone
   utile ; un cadre irrégulier qui mord sur cette zone est retrouvé depuis le bord de l'image et
   repeint avec ses voisins de l'intérieur ;
2. fond les couleurs presque identiques (`TWIN_TOLERANCE`) dans la plus fréquente ;
3. donne à chaque couleur la plus proche de la palette (distance perçue, OKLab) ;
4. recadre à la taille voulue, sans jamais réduire : une illustration, un portrait ou une vignette est
   un morceau de l'image à son échelle d'origine ;
5. si l'image a encore trop de couleurs, fond d'abord les plus proches : aucune couleur d'origine ne
   finit loin de la sienne (un roseau vert ne vire pas à l'orange).

Le script de la carte (tools/art/cartes/<id>.py ou portraits/<id>.py) choisit ses cadrages et peut
retoucher des pixels à la main après la reprise. Mode d'emploi : tools/art/README.md.
"""
from __future__ import annotations

from collections import Counter
from itertools import permutations

from PIL import Image

from px import PAL, ROOT, Canvas, Mask, N4

SOURCES = ROOT / "docs" / "art" / "sources"
TWIN_TOLERANCE = 2                     # écart maximal par canal entre deux couleurs « jumelles »
DISTINCT_LIMIT = 5.0                   # écart perçu accepté pour garder deux couleurs d'origine distinctes
FRAME_DEPTH = 8                        # épaisseur maximale d'un cadre, depuis le bord de l'image
OUTLINE_LIGHTNESS = 0.32               # clarté OKLab sous laquelle un pixel compte comme contour (T36)
# Des couleurs ajoutées à la palette pour une seule image : une reprise ne les reçoit que si elle les
# demande (`Source(..., reserved=...)`). Sans cela, elles deviendraient les plus proches de tons d'images
# déjà livrées, qui changeraient en silence (les trois blancs menthe des œufs de la Grappe prenaient les
# reflets de l'eau, des peaux et des plumes de 30 images). Les tons « Œuf » vont à la Grappe et au Têtard.
RESERVED: frozenset[str] = frozenset({"Œuf 1", "Œuf 2", "Œuf 3"})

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

    def __init__(self, file_name: str, content: Box, frame: RGB | None = None,
                 reserved: tuple[str, ...] = ()) -> None:
        """`content` : la zone utile de l'image, x, y, largeur, hauteur. `frame` : la couleur de son
        cadre, si le cadre mord par endroits sur la zone utile. `reserved` : les couleurs de `RESERVED`
        que cette image peut recevoir."""
        image = Image.open(SOURCES / file_name).convert("RGB")
        x0, y0, w, h = content
        self.w, self.h = w, h
        pixels = image.load()
        full = [[pixels[x, y] for x in range(image.width)] for y in range(image.height)]
        if frame is not None:
            _erase_frame(full, frame)
        raw = [[full[y0 + y][x0 + x] for x in range(w)] for y in range(h)]
        self.rgb = self._merge_twins(raw)
        self.names = self._assign(self.colors(), [n for n in PAL.rgb if n not in RESERVED or n in reserved])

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
    def _assign(counts: Counter[RGB], candidates: list[str]) -> dict[RGB, str]:
        """Chaque couleur d'origine reçoit la plus proche de la palette (parmi `candidates`). Deux
        couleurs d'origine ne partagent une couleur de palette que si aucune autre n'est assez proche
        (`DISTINCT_LIMIT`) : sinon deux tons d'un dégradé se fondraient. Les plus fréquentes choisissent
        d'abord."""
        names: dict[RGB, str] = {}
        taken: set[str] = set()
        for color, _ in counts.most_common():
            best = nearest(color, candidates)
            if best in taken:
                free = [n for n in candidates if n not in taken]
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

    def outlined_mask(self, box: Box, outline_lightness: float = OUTLINE_LIGHTNESS) -> Mask:
        """Le sujet cerné par son contour (T36), quand le fond a les couleurs du sujet (une grenouille
        verte dans un marais vert) : dans la zone `box`, le fond part des bords de la zone et passe par
        tout pixel plus clair que le contour (clarté OKLab sous `outline_lightness`) ; le sujet est ce
        qu'il n'atteint pas, d'un seul tenant : les traits sombres du décor (branches, roseaux), que le
        fond ne traverse pas non plus, forment des morceaux à part, écartés. Un trou d'un pixel dans le
        contour laisse fuir le fond : vérifier la silhouette dans les aperçus."""
        bx, by, bw, bh = box
        if bx < 0 or by < 0 or bx + bw > self.w or by + bh > self.h:
            raise ValueError(f"zone {box} hors de l'image ({self.w}×{self.h})")
        dark = {c for c in self.colors() if oklab(c)[0] < outline_lightness}
        inside = {(x, y) for y in range(by, by + bh) for x in range(bx, bx + bw)}
        edges = ([(x, y) for x in range(bx, bx + bw) for y in (by, by + bh - 1)]
                 + [(x, y) for y in range(by, by + bh) for x in (bx, bx + bw - 1)])
        reached: Mask = set()
        todo = [p for p in edges if self.rgb[p[1]][p[0]] not in dark]
        while todo:
            x, y = todo.pop()
            if (x, y) in reached:
                continue
            reached.add((x, y))
            for dx, dy in N4:
                n = (x + dx, y + dy)
                if n in inside and n not in reached and self.rgb[n[1]][n[0]] not in dark:
                    todo.append(n)
        return _largest_piece(inside - reached)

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

def limit_colors(canvas: Canvas, max_colors: int, keep: tuple[str, ...] = ()) -> float:
    """Ramène l'image à `max_colors` couleurs en fondant, à chaque pas, la couleur qui change le moins :
    le coût d'une fusion est le plus grand écart entre une couleur d'origine du groupe fondu et la
    couleur qui le remplace. Chaque couleur d'origine va donc droit à sa couleur finale, sans dériver de
    fusion en fusion. Les couleurs de `keep` restent. Rend le plus grand écart subi (OKLab ×100)."""
    counts = Counter(canvas.get(x, y) for y in range(canvas.h) for x in range(canvas.w))
    counts.pop(None, None)
    members: dict[str, list[str]] = {c: [c] for c in counts}
    worst = 0.0
    while len(members) > max_colors:
        def cost(pair: tuple[str, str]) -> tuple[float, int]:
            lost, kept = pair
            return max(distance(PAL[m], PAL[kept]) for m in members[lost]), counts[lost]
        lost, kept = min((p for p in permutations(members, 2) if p[0] not in keep), key=cost)
        worst = max(worst, cost((lost, kept))[0])
        members[kept] += members.pop(lost)
        counts[kept] += counts.pop(lost)
    final = {m: kept for kept, group in members.items() for m in group}
    for y in range(canvas.h):
        for x in range(canvas.w):
            color = canvas.get(x, y)
            if color is not None:
                canvas.put(x, y, final[color])
    return worst


def _largest_piece(mask: Mask) -> Mask:
    """Le plus grand morceau d'un seul tenant (voisins par les côtés) d'un masque."""
    left, largest = set(mask), set()
    while left:
        todo = [left.pop()]
        piece = set(todo)
        while todo:
            x, y = todo.pop()
            for dx, dy in N4:
                n = (x + dx, y + dy)
                if n in left:
                    left.remove(n)
                    piece.add(n)
                    todo.append(n)
        if len(piece) > len(largest):
            largest = piece
    return largest


def _erase_frame(pixels: list[list[RGB]], frame: RGB) -> None:
    """Repeint le cadre : les pixels de sa couleur reliés au bord de l'image, à `FRAME_DEPTH` pixels
    du bord au plus (une ombre de la même couleur, plus loin, appartient à l'image), prennent la couleur
    du premier pixel hors du cadre, sur la même ligne, vers le milieu de l'image."""
    h, w = len(pixels), len(pixels[0])

    def is_frame(x: int, y: int) -> bool:
        near_edge = min(x, y, w - 1 - x, h - 1 - y) < FRAME_DEPTH
        return near_edge and max(abs(a - b) for a, b in zip(pixels[y][x], frame)) <= TWIN_TOLERANCE

    edges = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    found: Mask = set()
    todo = [p for p in edges if is_frame(*p)]
    while todo:
        x, y = todo.pop()
        if (x, y) in found:
            continue
        found.add((x, y))
        for dx, dy in N4:
            nx, ny = x + dx, y + dy
            if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in found and is_frame(nx, ny):
                todo.append((nx, ny))
    for (x, y) in found:
        step = 1 if x < w // 2 else -1
        nx = x
        while 0 <= nx < w and (nx, y) in found:
            nx += step
        if 0 <= nx < w:
            pixels[y][x] = pixels[y][nx]
