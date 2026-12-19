"""Portrait pixel art 64x64 : crapaud général (3/4 face vers la droite, chibi)."""
from PIL import Image
import math
import sys

W = H = 64
PAL = {
    'ol': (20, 20, 26),
    's0': (36, 46, 36),
    's1': (62, 76, 58),
    's2': (90, 106, 82),
    's3': (120, 136, 106),
    's4': (150, 164, 130),
    's5': (182, 192, 156),
    't1': (138, 140, 110),
    't2': (174, 174, 138),
    't3': (204, 200, 164),
    'e0': (110, 66, 20),
    'e1': (204, 146, 44),
    'e2': (244, 206, 100),
    'wh': (250, 250, 244),
    'h1': (30, 31, 42),
    'h2': (48, 50, 66),
    'h3': (78, 82, 104),
    'g0': (122, 80, 24),
    'g1': (204, 150, 48),
    'g2': (250, 220, 118),
    'r0': (102, 24, 30),
    'r1': (166, 40, 44),
    'r2': (212, 82, 70),
    'n0': (14, 20, 42),
    'n1': (28, 42, 84),
    'n2': (44, 66, 122),
    'n3': (70, 98, 160),
    'w1': (160, 162, 170),
    'w2': (224, 226, 230),
}

img = [[None] * W for _ in range(H)]
reg = [[None] * W for _ in range(H)]

DOWN = {'s5': 's4', 's4': 's3', 's3': 's2', 's2': 's1', 's1': 's0', 's0': 's0',
        't3': 't2', 't2': 't1', 't1': 's2'}
UP = {'s0': 's1', 's1': 's2', 's2': 's3', 's3': 's4', 's4': 's5', 's5': 's5',
      't1': 't2', 't2': 't3', 't3': 't3'}


def ellipse(cx, cy, rx, ry):
    out = set()
    for y in range(H):
        for x in range(W):
            dx = (x + 0.5 - cx) / rx
            dy = (y + 0.5 - cy) / ry
            if dx * dx + dy * dy <= 1.0:
                out.add((x, y))
    return out


def polygon(pts):
    out = set()
    n = len(pts)
    for y in range(H):
        for x in range(W):
            px, py = x + 0.5, y + 0.5
            inside = False
            j = n - 1
            for i in range(n):
                xi, yi = pts[i]
                xj, yj = pts[j]
                if (yi > py) != (yj > py):
                    xint = xi + (py - yi) * (xj - xi) / (yj - yi)
                    if px < xint:
                        inside = not inside
                j = i
            if inside:
                out.add((x, y))
    return out


def border(mask):
    return {(x, y) for (x, y) in mask
            if any((x + dx, y + dy) not in mask and y + dy < H for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))}


def put(x, y, c, r=None):
    if 0 <= x < W and 0 <= y < H:
        img[y][x] = c
        if r is not None:
            reg[y][x] = r


def get(x, y):
    if 0 <= x < W and 0 <= y < H:
        return img[y][x]
    return None


def norm(v):
    l = math.sqrt(sum(a * a for a in v))
    return tuple(a / l for a in v)


LIGHT = norm((-0.6, -0.8, 0.7))


def lambert(x, y, ells):
    best = -1.0
    for (cx, cy, rx, ry) in ells:
        dx = (x + 0.5 - cx) / rx
        dy = (y + 0.5 - cy) / ry
        d = dx * dx + dy * dy
        if d <= 1.0:
            n = norm((dx, dy, math.sqrt(1.0 - d) + 0.15))
            best = max(best, n[0] * LIGHT[0] + n[1] * LIGHT[1] + n[2] * LIGHT[2])
    return best


def band(v, ramp, th):
    for t, c in zip(th, ramp):
        if v < t:
            return c
    return ramp[-1]


def paint(mask, shade, outer, inner=None, r=None):
    """Remplit le masque puis trace son contour (sel-out : outer contre le vide, inner sinon)."""
    edge = border(mask)
    snapshot = {(x, y): get(x, y) for (x, y) in edge}
    for (x, y) in mask:
        put(x, y, shade(x, y) if callable(shade) else shade, r)
    for (x, y) in edge:
        touches_void = any(get(x + dx, y + dy) is None and (x + dx, y + dy) not in mask
                           for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if touches_void or inner is None:
            put(x, y, outer, r)
        else:
            put(x, y, inner, r)



def sprite(ox, oy, rows, keys, r=None):
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch in keys:
                put(ox + i, oy + j, keys[ch], r)


# ---------------------------------------------------------------- corps (habit)
BODY_ELL = [(24, 58, 34, 14)]
body = polygon([(3, 64), (4, 59), (7, 55), (13, 51.5), (22, 49.5), (44, 49.5), (53, 51.5),
                (58, 55), (61, 59), (62, 64)])
paint(body, lambda x, y: band(lambert(x, y, BODY_ELL), ['n1', 'n2', 'n3'], [0.3, 0.72]), 'n0', r='body')

# gilet blanc dans l'ouverture de l'habit
vest = polygon([(38, 50), (46, 50), (44.6, 64), (40.4, 64)])
for (x, y) in vest:
    put(x, y, 'w1' if (x + 1, y) not in vest else 'w2', 'vest')
for y in range(50, 64):
    row = [x for (x, yy) in vest if yy == y]
    if row:
        put(min(row) - 1, y, 'n0')
        put(max(row) + 1, y, 'n0')
for by in (56, 60):
    put(42, by, 'g1')
    put(42, by - 1, 'g2')
    put(43, by, 'g0')

# col montant rouge, brodé d'or
collar = polygon([(10, 49), (12, 44), (18, 44), (44, 44), (50, 41.5), (55, 42.5), (56.5, 47.5),
                  (54.5, 51.5), (46, 53.5), (37, 52.5), (26, 53.5), (13, 52.5)])
paint(collar, lambda x, y: band(lambert(x, y, [(30, 52, 26, 9)]), ['r0', 'r1', 'r2'], [0.25, 0.88]), 'r0', 'r0',
      r='collar')
for (x, y) in collar:
    if (x, y + 1) not in collar and (x, y - 1) in collar and x % 2 == 0:
        put(x, y - 1, 'g1')

# épaulettes à franges
ep_near = ellipse(13.5, 51.5, 7.5, 2.8)
paint(ep_near, lambda x, y: 'g2' if y < 51 else 'g1', 'g0', 'g0', r='ep')
for x in range(6, 18):
    for y in range(53, 57 + (1 if x % 3 == 0 else 0) + (1 if 8 <= x <= 13 else 0)):
        put(x, y, 'g1' if x % 2 == 0 else 'g0', 'ep')
ep_far = ellipse(56, 52.3, 4.5, 2.3)
paint(ep_far, lambda x, y: 'g2' if y < 52 and x < 56 else 'g1', 'g0', 'g0', r='ep')
for x in range(53, 61):
    for y in range(54, 57 + (1 if x % 3 == 1 else 0)):
        put(x, y, 'g1' if x % 2 == 1 else 'g0', 'ep')

# décoration (ruban + étoile)
sprite(26, 56, [
    ".rR.",
    ".Rr.",
    "..G.",
    ".GYG",
    "..g.",
], {'r': 'r0', 'R': 'r2', 'G': 'g1', 'Y': 'wh', 'g': 'g0'})

# ---------------------------------------------------------------- tête
HEAD_ELL = [(32, 24, 23, 7), (33, 31, 22.5, 14.5), (47.5, 33.5, 10.5, 9), (30, 39.5, 17.5, 8.5), (16, 30.5, 8, 9.5)]
head = set()
for e in HEAD_ELL:
    head |= ellipse(*e)
head = {(x, y) for (x, y) in head if y >= 14}

MOUTH = [(10, 40), (13, 38.2), (18, 37), (26, 36.3), (36, 36.1), (46, 35.9), (52, 35.3), (58, 34.6)]


def mouth_y(x):
    for (x0, y0), (x1, y1) in zip(MOUTH, MOUTH[1:]):
        if x0 <= x <= x1:
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0)
    return None


def head_shade(x, y):
    v = lambert(x, y, HEAD_ELL)
    my = mouth_y(x)
    if my is not None and y > round(my):
        return band(v, ['t1', 't2', 't3'], [0.3, 0.6])
    return band(v, ['s1', 's2', 's3', 's4', 's5'], [0.1, 0.38, 0.66, 0.9])


paint(head, head_shade, 's0', 's0', r='head')


def despeckle(mask):
    for _ in range(2):
        for (x, y) in sorted(mask):
            c = get(x, y)
            if c in ('s0', None):
                continue
            n = [get(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
            if c not in n:
                best = max(set(n), key=n.count)
                if best not in ('s0', None) and n.count(best) >= 2:
                    put(x, y, best)


despeckle(head - border(head))

# dessous du goitre plus sombre (rebond de lumière absent)
for (x, y) in head:
    if (x, y + 1) in head and (x, y + 2) not in head and get(x, y) in ('t2', 't3'):
        put(x, y, 't1')

# bouche : trait sombre, lèvre inférieure claire
for x in range(10, 58):
    yy = round(mouth_y(x))
    if (x, yy) in head and get(x, yy) != 's0':
        put(x, yy, 's0')
        if (x, yy + 1) in head and get(x, yy + 1) != 's0':
            put(x, yy + 1, UP[get(x, yy + 1)])

# plis du goitre
for (x, y) in [(20, 42), (21, 43), (22, 43), (23, 43), (24, 43), (25, 43), (26, 42),
               (30, 44), (31, 45), (32, 45), (33, 45), (34, 45), (35, 45), (36, 44)]:
    if get(x, y) in ('t1', 't2', 't3'):
        put(x, y, 't1' if get(x, y) != 't1' else 's2')

# glande parotoïde derrière l'oeil proche
paro = ellipse(14.5, 28, 5.5, 3.3)
for (x, y) in paro:
    v = lambert(x, y, [(14.5, 27.5, 5.5, 3.3)])
    put(x, y, band(v, ['s2', 's3', 's4'], [0.35, 0.75]))
for (x, y) in border(paro):
    if y >= 29:
        put(x, y, 's2')

# narines
put(51, 29, 's0'); put(52, 29, 's0'); put(52, 28, 's1'); put(55, 30, 's0')

# pustules : point clair en haut à gauche, ombre en bas à droite
WARTS = [(20, 34), (24, 32), (12, 34), (34, 32), (31, 29), (37, 30), (16, 24), (11, 25), (41, 33),
         (16, 36), (28, 33), (50, 32), (54, 33), (9, 29), (19, 31), (39, 34)]
for (x, y) in WARTS:
    c = get(x, y)
    if c and c[0] == 's' and c != 's0':
        put(x, y, UP[c])
        put(x + 1, y, c)
        put(x, y + 1, DOWN[c])
        put(x + 1, y + 1, DOWN[DOWN[c]])


# ---------------------------------------------------------------- yeux
IRIS_RIM = 'e0' if '--softeye' in sys.argv else 'ol'
def eye(bump, iris, lid_y, pupil, glint):
    bm = ellipse(*bump)
    skin = lambda x, y: band(lambert(x, y, [bump]), ['s2', 's3', 's4', 's5'], [0.3, 0.6, 0.85])
    for (x, y) in bm:
        put(x, y, skin(x, y), 'eye')
    for (x, y) in border(bm):
        put(x, y, 's0' if y + 0.5 >= bump[1] - 1 else DOWN[skin(x, y)], 'eye')
    im = ellipse(*iris)
    ie = border(im)
    for (x, y) in im:
        if y < lid_y:
            put(x, y, DOWN[skin(x, y)])          # paupière lourde
        elif y == lid_y:
            put(x, y, 'ol')                     # bord de paupière
        elif (x, y) in ie:
            put(x, y, IRIS_RIM)                 # contour de l'iris
        elif y == lid_y + 1:
            put(x, y, 'e0')                     # ombre de la paupière sur l'iris
        elif y >= iris[1] + iris[3] - 2.5:
            put(x, y, 'e2')                     # bas de l'iris éclairé
        else:
            put(x, y, 'e1')
    for (x, y) in pupil:
        put(x, y, 'ol')
    for (x, y) in glint:
        put(x, y, 'wh')


eye((25.5, 25.5, 7.2, 8), (26.5, 26.3, 5.2, 5.3), 23,
    [(25, 26), (26, 26), (27, 26), (28, 26), (29, 26), (25, 27), (26, 27), (27, 27), (28, 27), (29, 27)],
    [(23, 25), (24, 25), (23, 26)])
eye((46, 25.5, 5.4, 7.6), (47, 26.3, 3.6, 5.3), 23,
    [(47, 26), (48, 26), (49, 26), (47, 27), (48, 27), (49, 27)],
    [(45, 25)])

# poches sous les yeux
for (x, y) in [(20, 34), (21, 35), (22, 35), (23, 35), (24, 35), (25, 35), (26, 35), (27, 35), (28, 35),
               (29, 34), (43, 34), (44, 35), (45, 35), (46, 35), (47, 35), (48, 34)]:
    c = get(x, y)
    if c and c[0] == 's' and c != 's0':
        put(x, y, DOWN[c])
# rides entre les yeux
for (x, y) in [(35, 23), (36, 24), (36, 25), (37, 26), (38, 23), (38, 24), (39, 25)]:
    c = get(x, y)
    if c and c[0] == 's' and c != 's0':
        put(x, y, DOWN[c])

# ---------------------------------------------------------------- bicorne
HAT = [(2, 18), (5, 13), (10, 8.5), (17, 4.5), (25, 2.2), (34, 1.6), (42, 2.6), (49, 5.2),
       (55, 9), (60, 14.5), (61.5, 17), (56, 17), (49, 18.5), (41, 20), (32, 20.6),
       (22, 20.6), (14, 20.2), (7, 19.4)]
hat = polygon(HAT)
hat_edge = border(hat)
hat_bottom = {(x, y) for (x, y) in hat_edge if (x, y + 1) not in hat}
hat_top = hat_edge - hat_bottom
GOLD_TRIM = '--trim' in sys.argv
trim = set()
if GOLD_TRIM:
    trim = {(x, y) for (x, y) in hat - hat_edge
            if any((x + dx, y + dy) in hat_top for dx, dy in ((0, -1), (1, 0), (-1, 0)))
            and (x, y + 1) not in hat_bottom}


def hat_shade(x, y):
    if (x, y) in trim:
        return 'g1' if x < 40 else 'g0'
    depth = 0
    while (x, y - depth - 1) in hat and depth < 8:
        depth += 1
    off = 1 if GOLD_TRIM else 0
    if depth == 1 + off and x < 34:
        return 'h3'
    if depth <= 2 + off:
        return 'h2'
    below = 0
    while (x, y + below + 1) in hat and below < 8:
        below += 1
    if below <= 1:
        return 'h2'
    return 'h1'


paint(hat, hat_shade, 'ol', 'ol', r='hat')

# ombre portée du chapeau sur le visage
for y in range(H - 1, 0, -1):
    for x in range(W):
        if reg[y][x] in ('head', 'eye') and reg[y - 1][x] == 'hat':
            c = get(x, y)
            if c in DOWN and c != 's0':
                put(x, y, DOWN[DOWN[c]])

# cocarde + ganse dorée
coc = ellipse(46.5, 12.5, 3.6, 3.6)
paint(coc, lambda x, y: 'r2' if (x + y) < 57 else 'r1', 'r0', 'r0', r='hat')
for y in range(4 if not GOLD_TRIM else 5, 11):
    put(46, y, 'g1')
    put(47, y, 'g0')
put(46, 12, 'g2'); put(47, 12, 'g1'); put(46, 13, 'g1'); put(47, 13, 'g0')

# ---------------------------------------------------------------- poils blancs
BROW_NEAR = (15, 16, [
    "W.................",
    "wWW.W.............",
    ".wWWWWW.W.........",
    "..wWWWWWWWW.......",
    "...wwWWWWWWWWW....",
    ".....wwwWWWWWWWW..",
    "........wwwwwWWWW.",
])
BROW_FAR = (41, 17, [
    "...........W.",
    "........W.WWW",
    "......WWWWWw.",
    "...WWWWWWWw..",
    "WWWWWWwwww...",
    "wwwww........",
])
for (ox, oy, rows) in (BROW_NEAR, BROW_FAR):
    sprite(ox, oy, rows, {'W': 'w2', 'w': 'w1'}, 'brow')
# ombre des sourcils sur la peau
for y in range(H - 1, 0, -1):
    for x in range(W):
        if reg[y - 1][x] == 'brow' and reg[y][x] in ('head', 'eye') and get(x, y)[0] == 's':
            put(x, y, 's0' if get(x, y) in ('s1', 's2') else DOWN[DOWN[get(x, y)]])

# mèche qui dépasse du chapeau, derrière la tête
sprite(9, 20, [
    "wWWWw",
    ".wWWw",
    ".W.w.",
    ".w...",
], {'W': 'w2', 'w': 'w1'}, 'hair')

# barbiche : quelques poils sous le menton
for i, cx in enumerate([42, 44, 46]):
    bottom = max(y for (x, y) in head if x == cx)
    put(cx, bottom, 'w1', 'hair')
    for k in range(1, 3 + (i == 1)):
        put(cx + (k == 3) * (1 if i == 2 else 0), bottom + k, 'w2' if k < 3 else 'w1', 'hair')

# contour sombre des poils là où ils touchent le vide
for y in range(H):
    for x in range(W):
        if reg[y][x] in ('brow', 'hair'):
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= x + dx < W and 0 <= y + dy < H and img[y + dy][x + dx] is None:
                    put(x + dx, y + dy, 's0')

# ---------------------------------------------------------------- export
out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
used = set()
for y in range(H):
    for x in range(W):
        c = img[y][x]
        if c is not None:
            out.putpixel((x, y), PAL[c] + (255,))
            used.add(c)
dest = sys.argv[1]
out.save(dest)
print('couleurs utilisées :', len(used))

# aperçu x8 sur damier
S = 8
prev = Image.new('RGBA', (W * S, H * S))
for y in range(H * S):
    for x in range(W * S):
        prev.putpixel((x, y), (200, 200, 200, 255) if ((x // 16 + y // 16) % 2) else (235, 235, 235, 255))
big = out.resize((W * S, H * S), Image.NEAREST)
prev.alpha_composite(big)
prev.save(dest.replace('.png', '_preview.png'))
