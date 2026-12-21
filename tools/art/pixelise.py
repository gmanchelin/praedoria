"""Pixeliser une image d'un générateur gratuit (T35) : en tirer du vrai pixel art à sa taille native.

Les générateurs gratuits (Gemini, Firefly, ChatGPT…) font des images « à l'air pixel art » d'environ
1024 pixels : leurs faux pixels sont de gros carrés flous, sur une grille un peu irrégulière, souvent
compressés en JPEG, jamais sur notre palette. PixelLab donnait du vrai pixel art 128×128, que
`reprise.py` (T27) sait reprendre. Ce script fait le chemin entre les deux :

1. retrouve la grille des faux pixels : leur nombre (donné, par exemple 128 de large, ou compté : l'écart
   entre deux bords voisins vaut toujours un nombre entier de cases), puis chaque ligne de la grille,
   posée sur un bord réel (une grille irrégulière, ou qui dérive lentement, est suivie bord à bord) ;
2. lit chaque case en son centre seulement (la médiane de ses pixels du milieu) : jamais une moyenne à
   travers le bord flou de deux cases ;
3. fond les couleurs de bruit (le JPEG, le flou) : les couleurs presque identiques à l'œil deviennent
   une seule, leur moyenne ;
4. au choix, limite le nombre de couleurs ou ramène chaque couleur à la palette ;
5. écrit `docs/art/sources/<nom>_natif.png`. Ensuite, `reprise.py` prend le relais, comme pour PixelLab.

Usage, depuis la racine du projet :
  python tools/art/pixelise.py image_gemini.png --nom grenouille_sentinelle --largeur 128
  python tools/art/pixelise.py image.jpg --nom crapaud --apercu C:/chemin/hors/du/depot
  python tools/art/pixelise.py image.png --nom crapaud --zone 40,40,944,944 --couleurs 48
  python tools/art/pixelise.py --essai --apercu C:/chemin/hors/du/depot
  python tools/art/pixelise.py --references C:/chemin/hors/du/depot

`--essai` prouve la méthode sur les vraies images de PixelLab : il les abîme comme le ferait un
générateur (agrandissement non entier, flou léger, JPEG), les pixelise et compte les pixels retrouvés.
Mode d'emploi complet : tools/art/README.md, « Pixeliser une image d'un générateur gratuit ».
"""
from __future__ import annotations

import argparse
import io
import sys
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from px import PAL  # noqa: E402
from reprise import SOURCES, nearest  # noqa: E402

# La grille
MIN_CELL = 3.0              # plus petite taille de faux pixel cherchée (en pixels de l'image)
MAX_CELL = 48.0             # plus grande
MIN_CELLS_ACROSS = 8        # au moins tant de cases dans la largeur : sinon la mesure n'a pas de sens
PERIOD_STEP = 0.01          # pas de la recherche de la taille des cases
PERIOD_FINE_STEP = 0.001    # pas de l'affinage, sur une grille régulière
REFINE_SPAN = 0.03          # l'affinage cherche à ±3 % de la première mesure
REGULAR_GRID = 0.4          # au-dessus, la grille est régulière (mesuré : 0,5 à 0,8 régulière, sous 0,3 irrégulière)
NO_GRID = 0.15              # en dessous, l'image n'a pas de grille du tout (mesuré : 0,04 à 0,11 sur quatre
                            # images de perchance.org, sans vrais faux pixels ; 0,23 et plus sur les grilles
                            # irrégulières de l'essai) : le compte ne vaut rien
PEAK_RADIUS = 2             # deux bords nets sont à plus de 2 pixels l'un de l'autre (le flou, le JPEG)
PEAK_FLOOR = 0.1            # un bord net dépasse le dixième des bords forts
COUNT_SEARCH = 0.06         # le nombre de cases se cherche à ±6 % de celui que donne la taille mesurée
LINE_COST = 0.1             # une ligne de plus doit trouver un dixième de bord fort (réglé sur 64 grilles
                            # irrégulières abîmées : 63 bien comptées)
HARMONIC_RATIO = 0.85       # une taille double qui fait presque aussi bien l'emporte (les demi-cases
                            # tombent aussi sur chaque bord : seule la plus grande est la vraie)
MIN_GAP = 0.5               # une case fait de la moitié…
MAX_GAP = 1.5               # …à une fois et demie la taille moyenne
GAP_PENALTY = 2.0           # coût d'une case plus large ou plus étroite que la moyenne
EDGE_PERCENTILE = 95        # les bords forts valent 1 après normalisation

# La lecture des cases
CENTER_MARGIN = 0.34        # on ne lit que le tiers du milieu de la case (ses bords sont flous)

# Les couleurs
MERGE_DISTANCE = 2.0        # deux couleurs plus proches que cela (OKLab ×100) n'en font qu'une : à
                            # moins de 2, on ne voit pas la différence (reprise.py). Mesuré par l'essai :
                            # à 3, deux vrais tons voisins se fondent déjà ; reprise.py fond le reste

# L'essai
ESSAI_SCALE = 7.7           # agrandissement non entier : des cases de 7 et de 8 pixels
ESSAI_BLUR = 1.0            # rayon du flou gaussien
ESSAI_QUALITY = 75          # qualité JPEG
ESSAI_SAME = 3.0            # un pixel est retrouvé si son écart perçu à l'original est sous ce seuil
ESSAI_TARGET = 0.95         # part des pixels à retrouver
ESSAI_HARD = (5.3, 1.4, 55)  # un second essai, plus dur (agrandissement, flou, JPEG), non exigé
ESSAI_JITTER = 2            # un troisième, non exigé : des cases de 6 à 10 pixels, au hasard
ESSAI_SEED = 1              # le hasard de l'essai, pour qu'il se rejoue à l'identique
TORITA = "torita_pixellab.png"
SENTINELLE_GRID = "*sentinelle*variantes*.png"   # la planche des variantes de la Sentinelle
PREVIEW_ZOOM = 4            # agrandissement des aperçus (au plus proche voisin)
REFERENCE_ZOOM = 8          # agrandissement des images de référence données au générateur (1024 px)

Box = tuple[int, int, int, int]        # x, y, largeur, hauteur


# ============================================================================ couleurs perçues

def oklab_array(rgb: np.ndarray) -> np.ndarray:
    """Les couleurs (…, 3) en 0-255, dans l'espace OKLab ×100 (même mesure que reprise.distance)."""
    v = rgb.astype(np.float64) / 255
    lin = np.where(v <= 0.04045, v / 12.92, ((v + 0.055) / 1.055) ** 2.4)
    m1 = np.array([[0.4122214708, 0.5363325363, 0.0514459929],
                   [0.2119034982, 0.6806995451, 0.1073969566],
                   [0.0883024619, 0.2817188376, 0.6299787005]])
    m2 = np.array([[0.2104542553, 0.7936177850, -0.0040720468],
                   [1.9779984951, -2.4285922050, 0.4505937099],
                   [0.0259040371, 0.7827717662, -0.8086757660]])
    lms = np.cbrt(lin @ m1.T)
    return 100 * (lms @ m2.T)


# ============================================================================ la grille

def edge_profile(image: np.ndarray, axis: int) -> np.ndarray:
    """La force des bords à chaque position de la grille le long d'un axe (1 : les colonnes, 0 : les
    lignes). `profile[i]` : l'écart entre les pixels i-1 et i, sommé sur toute la hauteur (ou largeur) ;
    `profile[0]` et `profile[n]` (les bords de l'image) valent 0."""
    diff = np.abs(np.diff(image.astype(np.float64), axis=axis)).sum(axis=2)
    line = diff.sum(axis=1 - axis)
    return np.concatenate(([0.0], line, [0.0]))


def edge_peaks(profile: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Les bords nets le long d'un axe : les maxima du profil, au-dessus du bruit, à plus de
    `PEAK_RADIUS` pixels l'un de l'autre. Rend leurs positions et leurs forces."""
    weights = np.clip(profile - np.median(profile), 0, None)
    floor = PEAK_FLOOR * np.percentile(weights, EDGE_PERCENTILE)
    positions: list[int] = []
    strengths: list[float] = []
    for i in range(1, len(weights) - 1):
        window = weights[max(0, i - PEAK_RADIUS):i + PEAK_RADIUS + 1]
        if weights[i] > floor and weights[i] == window.max() and (not positions or i - positions[-1] > PEAK_RADIUS):
            positions.append(i)
            strengths.append(float(weights[i]))
    return np.array(positions, dtype=np.float64), np.array(strengths)


def detect_period(profile: np.ndarray) -> float:
    """La taille des cases, d'après l'écart entre deux bords nets voisins : il vaut toujours un nombre
    entier de cases. Mesurer ces écarts, et non la position des bords, suit une grille qui dérive."""
    positions, strengths = edge_peaks(profile)
    if len(positions) < MIN_CELLS_ACROSS:
        raise ValueError("trop peu de bords dans l'image : impossible de retrouver la grille")
    gaps = np.diff(positions)
    weights = np.minimum(strengths[1:], strengths[:-1])
    high = min(MAX_CELL, len(profile) / MIN_CELLS_ACROSS)
    periods = np.arange(MIN_CELL, high, PERIOD_STEP)
    ratio = gaps[None, :] / periods[:, None]
    # Un écart de moins d'une demi-case est impossible sur la vraie grille : il compte contre elle.
    agreement = np.where(ratio < MIN_GAP, -1.0, np.cos(2 * np.pi * ratio))
    scores = (agreement @ weights) / weights.sum()
    best = scores.max()
    # Une demi-case, un tiers de case… tombent aussi sur chaque bord : parmi les maxima presque aussi
    # bons que le meilleur, le plus grand est la vraie taille.
    peaks = [i for i in range(1, len(scores) - 1)
             if scores[i] >= scores[i - 1] and scores[i] >= scores[i + 1] and scores[i] >= HARMONIC_RATIO * best]
    return float(periods[max(peaks) if peaks else int(scores.argmax())])


def regular_period(profile: np.ndarray, guess: float) -> tuple[float, float]:
    """Affine la taille des cases autour de `guess` en supposant la grille régulière : la taille où les
    bords tombent tous à la même phase. Rend la taille et la régularité de la grille (0 à 1 : 1 si chaque
    bord tombe exactement sur la grille)."""
    weights = np.clip(profile - np.median(profile), 0, None)
    positions = np.arange(len(weights), dtype=np.float64)
    periods = np.arange(guess * (1 - REFINE_SPAN), guess * (1 + REFINE_SPAN), PERIOD_FINE_STEP)
    phases = np.exp(2j * np.pi * positions[None, :] / periods[:, None])
    scores = np.abs(phases @ weights) / weights.sum()
    best = int(scores.argmax())
    return float(periods[best]), float(scores[best])


def count_cells(profile: np.ndarray) -> tuple[int, float]:
    """Le nombre de cases sur un axe, et la régularité de la grille. Une grille régulière se compte
    d'après sa taille affinée ; une grille irrégulière, en essayant les nombres voisins."""
    length = len(profile) - 1
    coarse = detect_period(profile)
    period, regularity = regular_period(profile, coarse)
    if regularity >= REGULAR_GRID:
        return max(1, round(length / period)), regularity
    return best_count(profile, length / coarse), regularity


def best_count(profile: np.ndarray, guess: float) -> int:
    """Le nombre de cases sur un axe, autour de `guess` : celui dont la grille tombe le mieux sur les
    bords, chaque ligne de plus coûtant `LINE_COST` (une ligne en trop ne trouve que du bruit)."""
    low = max(1, int(np.floor(guess * (1 - COUNT_SEARCH))))
    high = max(low, int(np.ceil(guess * (1 + COUNT_SEARCH))))
    return max(range(low, high + 1), key=lambda n: grid_value(profile, snap_lines(profile, n)) - LINE_COST * n)


def grid_value(profile: np.ndarray, lines: list[int]) -> float:
    """Ce que vaut une grille : la force des bords sous ses lignes, moins l'irrégularité de ses cases."""
    length = len(profile) - 1
    period = length / (len(lines) - 1)
    score = _normalised(profile)
    gaps = np.diff(np.array(lines, dtype=np.float64))
    return float(score[lines].sum() - GAP_PENALTY * (((gaps - period) / period) ** 2).sum())


def _normalised(profile: np.ndarray) -> np.ndarray:
    """Le profil des bords, les bords forts valant 1, les bords de l'image 0."""
    length = len(profile) - 1
    strong = np.percentile(profile[1:-1], EDGE_PERCENTILE) if length > 1 else 1.0
    score = profile / (strong if strong > 0 else 1.0)
    score[0] = score[length] = 0.0
    return score


def snap_lines(profile: np.ndarray, count: int) -> list[int]:
    """Les `count` + 1 lignes de la grille sur un axe, de 0 à la longueur : chaque ligne tombe sur un
    bord réel, et les cases restent de taille voisine (programmation dynamique). Une grille irrégulière
    ou qui dérive lentement est suivie bord à bord ; une zone sans bord (des cases de même couleur) se
    partage en cases égales."""
    length = len(profile) - 1
    period = length / count
    score = _normalised(profile)
    shortest = max(1, int(np.floor(period * MIN_GAP)))
    longest = int(np.ceil(period * MAX_GAP))
    impossible = -1e18
    best = np.full(length + 1, impossible)
    best[0] = 0.0
    steps: list[np.ndarray] = []
    for k in range(1, count + 1):
        # La première et la dernière case peuvent être coupées par le bord de l'image.
        low = 1 if k in (1, count) else shortest
        here = np.full(length + 1, impossible)
        step = np.zeros(length + 1, dtype=np.int64)
        for gap in range(low, longest + 1):
            if gap > length:
                break
            candidate = np.full(length + 1, impossible)
            candidate[gap:] = best[:length + 1 - gap] - GAP_PENALTY * ((gap - period) / period) ** 2
            better = candidate > here
            here[better] = candidate[better]
            step[better] = gap
        best = here + score
        steps.append(step)
    if best[length] <= impossible / 2:
        raise ValueError(f"impossible de poser {count} cases sur {length} pixels")
    lines = [length]
    for k in range(count, 0, -1):
        lines.append(lines[-1] - int(steps[k - 1][lines[-1]]))
    return lines[::-1]


@dataclass
class Grid:
    """Les lignes de la grille des faux pixels, en pixels de l'image, bords compris."""
    columns: list[int]
    rows: list[int]
    period: tuple[float, float]
    regularity: tuple[float, float]
    counted: bool = False       # vrai si le nombre de cases a été compté sur un axe au moins, et non donné

    @property
    def size(self) -> tuple[int, int]:
        return len(self.columns) - 1, len(self.rows) - 1

    @property
    def found(self) -> bool:
        """Faux si le nombre de cases a été compté sur une image sans grille : il ne vaut alors rien."""
        return not self.counted or min(self.regularity) >= NO_GRID


def find_grid(image: np.ndarray, width: int | None = None, height: int | None = None) -> Grid:
    """La grille des faux pixels, qui couvre toute l'image. `width`, `height` : le nombre de cases voulu
    dans la largeur et la hauteur. Si un seul des deux est donné, les cases sont carrées. Sinon, la
    taille des cases est mesurée, puis le nombre de cases choisi autour."""
    h, w = image.shape[:2]
    col_profile, row_profile = edge_profile(image, 1), edge_profile(image, 0)
    regularity = [1.0, 1.0]
    counted = width is None and height is None
    if height is None and width is not None:
        height = max(1, round(h * width / w))
    if width is None and height is not None:
        width = max(1, round(w * height / h))
    if height is None:
        height, regularity[1] = count_cells(row_profile)
    if width is None:
        width, regularity[0] = count_cells(col_profile)
    columns, rows = snap_lines(col_profile, width), snap_lines(row_profile, height)
    return Grid(columns, rows, (w / width, h / height), (regularity[0], regularity[1]), counted)


# ============================================================================ la lecture des cases

def sample_cells(image: np.ndarray, grid: Grid) -> np.ndarray:
    """La couleur de chaque case : la médiane, canal par canal, de ses pixels du milieu."""
    cols, rows = grid.size
    out = np.zeros((rows, cols, 3), dtype=np.uint8)
    for j in range(rows):
        y0, y1 = _inner(grid.rows[j], grid.rows[j + 1])
        for i in range(cols):
            x0, x1 = _inner(grid.columns[i], grid.columns[i + 1])
            block = image[y0:y1, x0:x1].reshape(-1, 3)
            out[j, i] = np.round(np.median(block, axis=0)).astype(np.uint8)
    return out


def _inner(start: int, end: int) -> tuple[int, int]:
    margin = int((end - start) * CENTER_MARGIN)
    if end - start - 2 * margin < 1:
        margin = 0
    return start + margin, max(start + margin + 1, end - margin)


# ============================================================================ les couleurs

def merge_noise(pixels: np.ndarray, threshold: float = MERGE_DISTANCE) -> np.ndarray:
    """Fond les couleurs presque identiques : les plus fréquentes d'abord deviennent des meneuses, chaque
    autre couleur rejoint la meneuse la plus proche à moins de `threshold` (OKLab ×100) ; chaque groupe
    prend la moyenne de ses pixels."""
    flat = pixels.reshape(-1, 3)
    colors, inverse, counts = np.unique(flat, axis=0, return_inverse=True, return_counts=True)
    inverse = inverse.reshape(-1)
    lab = oklab_array(colors)
    order = np.argsort(-counts, kind="stable")
    leader_of = np.full(len(colors), -1)
    leaders: list[int] = []
    for idx in order:
        if leaders:
            d = np.linalg.norm(lab[leaders] - lab[idx], axis=1)
            nearest_leader = int(d.argmin())
            if d[nearest_leader] < threshold:
                leader_of[idx] = leaders[nearest_leader]
                continue
        leaders.append(int(idx))
        leader_of[idx] = idx
    merged = colors.copy()
    for lead in leaders:
        members = leader_of == lead
        weights = counts[members][:, None]
        merged[members] = np.round((colors[members] * weights).sum(axis=0) / weights.sum()).astype(np.uint8)
    return merged[inverse].reshape(pixels.shape)


def limit_colors(pixels: np.ndarray, max_colors: int) -> np.ndarray:
    """Ramène l'image à `max_colors` couleurs en fondant, à chaque pas, les deux couleurs les plus proches
    (la nouvelle est leur moyenne, pondérée par leurs pixels)."""
    flat = pixels.reshape(-1, 3)
    colors, inverse, counts = np.unique(flat, axis=0, return_inverse=True, return_counts=True)
    inverse = inverse.reshape(-1)
    groups = [[i] for i in range(len(colors))]
    rgb = colors.astype(np.float64)
    weight = counts.astype(np.float64)
    while len(groups) > max_colors:
        lab = oklab_array(np.round(rgb))
        d = np.linalg.norm(lab[:, None] - lab[None, :], axis=2)
        np.fill_diagonal(d, np.inf)
        a, b = np.unravel_index(int(d.argmin()), d.shape)
        a, b = min(a, b), max(a, b)
        rgb[a] = (rgb[a] * weight[a] + rgb[b] * weight[b]) / (weight[a] + weight[b])
        weight[a] += weight[b]
        groups[a] += groups.pop(b)
        rgb = np.delete(rgb, b, axis=0)
        weight = np.delete(weight, b)
    final = np.zeros_like(colors)
    for g, members in enumerate(groups):
        final[members] = np.round(rgb[g]).astype(np.uint8)
    return final[inverse].reshape(pixels.shape)


def snap_to_palette(pixels: np.ndarray) -> np.ndarray:
    """Chaque couleur devient la plus proche de la palette de Praedoria (distance perçue, reprise.py)."""
    flat = pixels.reshape(-1, 3)
    colors, inverse = np.unique(flat, axis=0, return_inverse=True)
    snapped = np.array([PAL[nearest((int(r), int(g), int(b)))] for r, g, b in colors], dtype=np.uint8)
    return snapped[inverse.reshape(-1)].reshape(pixels.shape)


# ============================================================================ le tout

@dataclass
class Result:
    pixels: np.ndarray
    grid: Grid

    def image(self) -> Image.Image:
        return Image.fromarray(self.pixels, "RGB")

    def colors(self) -> int:
        return len(np.unique(self.pixels.reshape(-1, 3), axis=0))


def pixelise(image: Image.Image, width: int | None = None, zone: Box | None = None,
             merge: float = MERGE_DISTANCE, max_colors: int | None = None, palette: bool = False,
             height: int | None = None) -> Result:
    """Une image d'un générateur, ramenée à son pixel art natif."""
    rgb = image.convert("RGBA")
    flat = Image.new("RGBA", rgb.size, (255, 255, 255, 255))
    flat.alpha_composite(rgb)
    if zone is not None:
        x, y, w, h = zone
        flat = flat.crop((x, y, x + w, y + h))
    array = np.asarray(flat.convert("RGB"))
    grid = find_grid(array, width, height)
    pixels = sample_cells(array, grid)
    if merge > 0:
        pixels = merge_noise(pixels, merge)
    if max_colors is not None:
        pixels = limit_colors(pixels, max_colors)
    if palette:
        pixels = snap_to_palette(pixels)
    return Result(pixels, grid)


def zoom(image: Image.Image, factor: int = PREVIEW_ZOOM) -> Image.Image:
    return image.resize((image.width * factor, image.height * factor), Image.Resampling.NEAREST)


# ============================================================================ l'essai

@dataclass
class Damage:
    """Ce qu'un générateur gratuit fait d'une image : de faux pixels de taille moyenne `scale` (non
    entière), réguliers ou de taille irrégulière (`jitter` : chaque case fait de `scale` - `jitter` à
    `scale` + `jitter` pixels, au hasard), un flou gaussien et une compression JPEG."""
    label: str
    scale: float
    blur: float
    quality: int
    jitter: int = 0
    required: bool = True


ESSAI_DAMAGES = [
    Damage("principal", ESSAI_SCALE, ESSAI_BLUR, ESSAI_QUALITY),
    Damage("plus dur", *ESSAI_HARD, required=False),
    Damage("irrégulier", ESSAI_SCALE, ESSAI_BLUR, ESSAI_QUALITY, jitter=ESSAI_JITTER, required=False),
]


def degrade(original: Image.Image, damage: Damage, seed: int = ESSAI_SEED) -> Image.Image:
    """L'image abîmée comme par un générateur (voir `Damage`)."""
    source = np.asarray(original.convert("RGB"))
    rng = np.random.default_rng(seed)

    def edges(count: int) -> np.ndarray:
        regular = np.round(np.arange(count + 1) * damage.scale).astype(np.int64)
        if damage.jitter == 0:
            return regular
        widths = np.round(damage.scale + rng.uniform(-damage.jitter, damage.jitter, count)).astype(np.int64)
        return np.concatenate(([0], np.cumsum(np.maximum(widths, 1))))

    xs, ys = edges(source.shape[1]), edges(source.shape[0])
    columns = np.repeat(np.arange(source.shape[1]), np.diff(xs))
    rows = np.repeat(np.arange(source.shape[0]), np.diff(ys))
    big = Image.fromarray(source[rows][:, columns], "RGB")
    if damage.blur > 0:
        big = big.filter(ImageFilter.GaussianBlur(damage.blur))
    buffer = io.BytesIO()
    big.save(buffer, "JPEG", quality=damage.quality)
    buffer.seek(0)
    return Image.open(buffer).convert("RGB")


def recovered_share(original: Image.Image, recovered: np.ndarray) -> tuple[float, float] | None:
    """La part des pixels retrouvés : à l'œil (écart perçu sous `ESSAI_SAME`), et à la même couleur de
    palette une fois l'un et l'autre ramenés à la palette. None si la grille retrouvée n'a pas la taille
    de l'original."""
    source = np.asarray(original.convert("RGB"))
    if source.shape != recovered.shape:
        return None
    gap = np.linalg.norm(oklab_array(source) - oklab_array(recovered), axis=2)
    same_palette = (snap_to_palette(source) == snap_to_palette(recovered)).all(axis=2)
    return float((gap < ESSAI_SAME).mean()), float(same_palette.mean())


def essai_sources() -> list[tuple[str, Image.Image]]:
    """Les vraies images de PixelLab : Torita, et la variante choisie de la Sentinelle (en bas à gauche
    de sa planche), si sa planche est dans docs/art/sources/."""
    found = [("torita", Image.open(SOURCES / TORITA).convert("RGB"))]
    grids = sorted(SOURCES.glob(SENTINELLE_GRID))
    if grids:
        grid = Image.open(grids[0]).convert("RGB")
        half_w, half_h = grid.width // 2, grid.height // 2
        found.append(("sentinelle", grid.crop((0, half_h, half_w, grid.height))))
    return found


def essai(preview_dir: Path | None) -> bool:
    """Abîme chaque vraie image, la pixelise (le nombre de pixels donné, puis la grille mesurée) et compte
    les pixels retrouvés. Vrai si chaque essai exigé atteint `ESSAI_TARGET` dans les deux modes."""
    ok = True
    sources = essai_sources()
    if len(sources) < 2:
        print(f"(pas de planche de la Sentinelle dans {SOURCES} : essai sur Torita seul)")
    for name, original in sources:
        for damage in ESSAI_DAMAGES:
            damaged = degrade(original, damage)
            for mode, size in (("taille donnée", (original.width, original.height)), ("grille mesurée", None)):
                width, height = size if size is not None else (None, None)
                result = pixelise(damaged, width=width, height=height)
                cols, rows = result.grid.size
                share = recovered_share(original, result.pixels)
                passed = share is not None and share[0] >= ESSAI_TARGET
                if damage.required:
                    ok = ok and passed
                found = ("taille différente de l'original" if share is None else
                         f"retrouvés à l'œil {share[0]:6.1%}, même couleur de palette {share[1]:6.1%}")
                verdict = ("" if passed else "  ÉCHEC") if damage.required else "  (pour information)"
                print(f"{name:10} {damage.label:10} ×{damage.scale}{'±' + str(damage.jitter) if damage.jitter else ''}"
                      f" flou {damage.blur} JPEG {damage.quality:3} | {mode:14} : {cols}×{rows}, "
                      f"régularité {min(result.grid.regularity):.2f}, {result.colors():3} couleurs | {found}{verdict}")
                if preview_dir is not None:
                    stem = f"{name}_{damage.label.replace(' ', '_')}_{'donnee' if size else 'mesuree'}"
                    _write_essai_preview(preview_dir, stem, original, damaged, result)
    return ok


def _write_essai_preview(folder: Path, stem: str, original: Image.Image, damaged: Image.Image,
                         result: Result) -> None:
    """L'original ×4, l'image abîmée (ramenée à la même taille), le résultat ×4, et les pixels manqués
    en rouge sur l'original éteint."""
    folder.mkdir(parents=True, exist_ok=True)
    side = original.width * PREVIEW_ZOOM
    tiles = [zoom(original), damaged.resize((side, side), Image.Resampling.LANCZOS)]
    recovered = result.image()
    if recovered.size == original.size:
        tiles.append(zoom(recovered))
        source = np.asarray(original.convert("RGB"))
        gap = np.linalg.norm(oklab_array(source) - oklab_array(result.pixels), axis=2)
        misses = (source // 3 + 60).astype(np.uint8)
        misses[gap >= ESSAI_SAME] = (230, 30, 30)
        tiles.append(zoom(Image.fromarray(misses, "RGB")))
    sheet = Image.new("RGB", (len(tiles) * (side + 8) - 8, side), (19, 17, 37))
    for i, tile in enumerate(tiles):
        sheet.paste(tile.resize((side, side), Image.Resampling.NEAREST), (i * (side + 8), 0))
    sheet.save(folder / f"essai_{stem}.png")
    damaged.save(folder / f"essai_{stem}_abimee.jpg", quality=95)


# ============================================================================ les références

def write_references(folder: Path) -> None:
    """Torita et la Sentinelle agrandies au plus proche voisin : un générateur voit alors de gros pixels
    nets, et non une vignette floue de 128 pixels."""
    folder.mkdir(parents=True, exist_ok=True)
    for name, image in essai_sources():
        out = folder / f"reference_{name}_x{REFERENCE_ZOOM}.png"
        zoom(image, REFERENCE_ZOOM).save(out)
        print(out)


# ============================================================================ la ligne de commande

def _positive(text: str) -> int:
    value = int(text)
    if value < 1:
        raise argparse.ArgumentTypeError("nombre attendu : 1 ou plus")
    return value


def _box(text: str) -> Box:
    parts = [int(v) for v in text.split(",")]
    if len(parts) != 4:
        raise argparse.ArgumentTypeError("zone attendue : x,y,largeur,hauteur")
    return parts[0], parts[1], parts[2], parts[3]


def main() -> int:
    parser = argparse.ArgumentParser(description="Pixeliser une image d'un générateur gratuit (T35).")
    parser.add_argument("image", nargs="?", type=Path, help="l'image du générateur (PNG de préférence)")
    parser.add_argument("--nom", help="écrit docs/art/sources/<nom>_natif.png (l'id de la carte)")
    parser.add_argument("--largeur", type=_positive, help="le nombre de pixels voulus dans la largeur "
                        "(par exemple 128) ; sinon la taille des faux pixels est mesurée")
    parser.add_argument("--hauteur", type=_positive, help="le nombre de pixels voulus dans la hauteur "
                        "(par défaut, des pixels carrés ; seule, elle fixe aussi la largeur)")
    parser.add_argument("--zone", type=_box, help="x,y,largeur,hauteur : la partie de l'image en pixel "
                        "art, sans marge ni cadre ajouté par le générateur")
    parser.add_argument("--fusion", type=float, default=MERGE_DISTANCE,
                        help=f"écart perçu sous lequel deux couleurs se fondent (défaut {MERGE_DISTANCE})")
    parser.add_argument("--couleurs", type=_positive, help="nombre de couleurs au plus")
    parser.add_argument("--palette", action="store_true", help="ramène chaque couleur à la palette "
                        "(sinon reprise.py s'en charge, et peut mesurer l'écart de chaque couleur)")
    parser.add_argument("--apercu", type=Path, help="dossier des aperçus, HORS du dépôt")
    parser.add_argument("--essai", action="store_true", help="vérifie la méthode sur les images de PixelLab")
    parser.add_argument("--references", type=Path, help="écrit dans ce dossier (HORS du dépôt) Torita et la "
                        f"Sentinelle agrandies ×{REFERENCE_ZOOM}, à donner au générateur comme images de style")
    args = parser.parse_args()

    if args.references is not None:
        write_references(args.references)
        return 0
    if args.essai:
        return 0 if essai(args.apercu) else 1
    if args.image is None or args.nom is None:
        parser.error("donner l'image et --nom (ou --essai)")
    try:
        result = pixelise(Image.open(args.image), args.largeur, args.zone, args.fusion, args.couleurs,
                          args.palette, args.hauteur)
    except ValueError as error:
        print(f"Échec : {error}. Donner --largeur (128 pour une carte) si l'image n'a pas de faux pixels nets.")
        return 1
    cols, rows = result.grid.size
    if not result.grid.found:
        print(f"Échec : pas de grille de faux pixels dans cette image (régularité "
              f"{result.grid.regularity[0]:.2f} / {result.grid.regularity[1]:.2f}, il faut {NO_GRID} au moins) : "
              f"les {cols}×{rows} cases comptées ne valent rien, rien n'est écrit. L'image a seulement l'air "
              "pixel art : donner --largeur 128 (chaque case est alors lue en son centre) et --couleurs 48.")
        return 1
    out = SOURCES / f"{args.nom}_natif.png"
    result.image().save(out)
    grid_note = (f"régularité de la grille {result.grid.regularity[0]:.2f} / {result.grid.regularity[1]:.2f}"
                 if result.grid.counted else "nombre de cases donné")
    print(f"{out.relative_to(SOURCES.parents[2])} : {cols}×{rows} pixels, {result.colors()} couleurs, "
          f"cases de {result.grid.period[0]:.2f}×{result.grid.period[1]:.2f} px ({grid_note})")
    if min(result.grid.regularity) < REGULAR_GRID:
        print("Grille irrégulière : vérifier l'aperçu (une ligne ou une colonne de trop ou de moins se voit "
              "à un trait doublé ou mangé), ou donner --largeur et --hauteur.")
    if args.apercu is not None:
        args.apercu.mkdir(parents=True, exist_ok=True)
        zoom(result.image()).save(args.apercu / f"{args.nom}_natif_x{PREVIEW_ZOOM}.png")
        print(f"aperçu : {args.apercu / f'{args.nom}_natif_x{PREVIEW_ZOOM}.png'}")
    return 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
