"""Old growth trees. Tapered splines carry the wood grain through each bend."""

from itertools import pairwise
from math import cos, hypot, sin, tau
from random import Random

import sanctuary as s

CANOPIES = [
    "09181f 112929 163c37 275644 506d3d 909044 c3b959 ffe095",
    "171221 331927 602128 943329 b04b25 de802c fbbb57 ffeb96",
    "07151e 0b252c 14393a 1f514b 366858 618963 91ae78 ffdb97",
    "0b1021 14192d 1b263b 273753 325275 497a93 7fb3be c5e9db",
    "100f23 26152e 43203a 69233a 9c383e b74a45 e07859 ffd695",
]


def spline(points):
    """Catmull-Rom samples with a unit normal and a local radius."""
    points = [points[0], *points, points[-1]]
    for a, b, c, d in zip(points, points[1:], points[2:], points[3:]):
        n = max(3, round(hypot(c[0] - b[0], c[1] - b[1]) / 2.8))
        for i in range(n):
            t = i / n
            coords = []
            tangent = []
            for w, x, y, z in zip(a, b, c, d):
                j = (y - w) * 0.5
                k = w - 2.5 * x + 2 * y - 0.5 * z
                l = 1.5 * (x - y) + 0.5 * (z - w)
                coords.append(x + t * (j + t * (k + t * l)))
                tangent.append(j + t * (2 * k + 3 * t * l))
            u, v = tangent[:2]
            length = max(0.01, hypot(u, v))
            yield (*coords, v / length, -u / length)


def oak(k, split=None, foliage=None):
    tips = []
    rng = Random(513 + k)
    rand, choose, U = rng.randint, rng.choice, rng.uniform
    night = k % 5 >= 3
    leaves = CANOPIES[k % 5].split()
    wood = (
        "090e1b 101324 211d2b 332c3d 463948 695661 92817b b9a390 ffe0b0"
        if night
        else "0b1019 181722 2c2127 442d27 66422e 8b5933 b88147 e6b76b ffe5aa"
    ).split()
    lean = choose([-1, 1]) * U(0.6, 1.0)
    bare = k in (7, 9)

    def limb(points):
        # Split the cross section into ridges with wandering edges. The outer
        # ridge picks up skylight and the inner gaps stay in occlusion.
        cross = list(spline(points))
        width = points[0][2]
        n = max(3, round(width * 0.54))
        phase = U(0, tau)
        bias = [choose([0, 0, -1, 1]) for _ in range(n)]
        rows = []
        for i, (x, y, r, u, v) in enumerate(cross):
            r = max(0.56, r) * (1 + 0.045 * sin(i * 0.91 + phase) + 0.027 * sin(i * 2.9))
            row = []
            for j in range(n + 1):
                f = 2 * j / n - 1
                f += (1 - abs(f)) * (0.15 * sin(i * 0.13 + phase) + 0.52 / n * sin(j * 3.1 + i * 0.36 + phase))
                row.append((round(x + r * u * f), round(y + r * v * f)))
            rows.append(row)
        for i, (a, b) in enumerate(pairwise(rows)):
            u, v = cross[i][-2:]
            light = -(u * 0.85 + v * 0.54)
            for j in range(n):
                f = (2 * j + 1) / n - 1
                val = 2.35 + light * f * 2.75 + bias[j] + 0.61 * sin(i * 0.25 + j * 5.7 + phase)
                tone = max(0, min(6, int(val)))
                s.poly(wood[tone], a[j], a[j + 1], b[j + 1], b[j])
                if width > 5:
                    s.path(wood[max(0, tone - 2)], a[j], b[j])
                    if tone >= 3 and rand(0, 4) != 0:
                        s.path(wood[min(7, tone + 1)], a[j + 1], b[j + 1])
            for j in [0, -1]:
                rim = (j == 0) == (light < 0)
                c = 6 if rim and abs(light) > 0.45 and sin(i * 0.18 + phase) > 0.15 else 0
                s.path(wood[c], a[j], b[j])
        for _ in range(int(width * 0.9)):
            if len(rows) < 7:
                continue
            i = rand(1, len(rows) - 5)
            j = rand(1, n - 1)
            s.path(choose([wood[0], wood[1], wood[4]]), *(r[j] for r in rows[i : i + rand(3, 9)]))

    foreground = False

    def tuft(x, y, r, bias):
        if foliage is not None:
            foliage(x-210, y-400, r, bias, foreground)
        s.oval(x, y, r * 0.79, r * 0.50, leaves[0])
        for _ in range(int(r * 3.5)):
            a = U(0, tau)
            t = U(0.01, 1.08) ** 0.63
            u, v = cos(a) * t, sin(a) * t
            px, py = x + r * u, y + r * v * 0.68
            z = int(max(0, min(6, bias - 1.6 * v - 1.23 * u + U(-1, 1))))
            s.oval(px, py, rand(1, 6), rand(1, 3), leaves[max(0, z - 1)])
            for j in range(4):
                bx, by = px + rand(-6, 6), py + rand(-5, 1)
                s.path(leaves[z], bx - 1, by, bx + rand(1, 5), by - 1, w=rand(1, 2))
                if rand(0, 2) == 0:
                    s.box(bx, by - 2, 2, 1, leaves[z + 1])

    # The distant crown sits behind the open tracery of the branches.
    for i in range(24 if not bare else 6):
        x = rand(59, 359)
        y = rand(97, 199) + abs(x - 210) * 0.33
        tuft(x, y, rand(29, 46), U(0.65, 2.1))

    # Relief builds the distant leaves separately. Consume the same
    # brush strokes above so the forks keep their exact seeded shape.
    if foliage is not None:
        s.im.paste((0, 0, 0, 0), (0, 0, *s.im.size))

    def shoot(x, y, angle, length, r, level):
        pts = [(x, y, r)]
        for t in [0.32, 0.58, 0.81, 1.0]:
            angle += U(-0.46, 0.46)
            angle = max(-1.88, min(1.88, angle))
            x += sin(angle) * length * 0.25 * min(1, (205 - abs(210 - x)) * 0.017)
            y -= cos(angle) * length * 0.25 * min(1, (y - 6) * 0.014)
            pts.append((x, y, r * (1 - 0.83 * t)))
        limb(pts)
        if foliage is not None and level==0 and 24<x<396 and 42<y<267:
            tips.append((x-210,y-400))
        if level:
            for j in [1, 3, 4]:
                a, b, w = pts[j]
                shoot(
                    a,
                    b,
                    angle * 0.66 + choose([-1, 1]) * U(0.38, 1.16),
                    length * U(0.34, 0.66),
                    max(1.1, w * 0.69),
                    level - 1,
                )
        elif rand(0, 4) == 0:
            s.path(wood[4], x, y, x + sin(angle) * 8, y - cos(angle) * 11, x + sin(angle) * 6 + 5, y - 14)

    for i in range(8):
        a = i * 0.79 + U(-0.19, 0.19)
        limb(
            [
                (210, 371, 13),
                (210 + cos(a) * 21, 390, 10),
                (210 + cos(a) * 52, 393 + sin(a) * 14, 5),
                (210 + cos(a) * 87, 400 + sin(a) * 17, 0.35),
            ]
        )
    for side in [-1, 1]:
        reach = rand(128, 168)
        elbow = rand(237, 289)
        high = rand(140, 224)
        shoot(210 + side * 69, elbow, side * 0.3, 97, 8, 2)
        shoot(210 + side * reach, high, side * 0.78, 60, 5, 2)
        limb(
            [
                (210, 320, 19),
                (210 + side * 37, elbow + 27, 15),
                (210 + side * 75, elbow, 11),
                (210 + side * (reach - 42), elbow - 11, 9),
                (210 + side * reach, high, 4),
                (211 + side * reach, high - 30, 0.3),
            ]
        )
        shoot(210 + side * 112, elbow - 10, side * 1.32, 61, 5, 2)
    for i in range(6):
        shoot(211 + lean * 27, 237, (-1.25 + i * 0.49), rand(97, 151), rand(9, 18), 3)
    limb(
        [
            (210, 398, 41),
            (210 - lean * 11, 367, 28),
            (210 - lean * 17, 324, 20),
            (210 + lean * 4, 275, 25),
            (210 + lean * 26, 234, 23),
            (210 + lean * 14, 183, 17),
            (210 + lean * 35, 109, 6),
            (211, 65, 0.4),
        ]
    )
    for side in [-1, 1]:
        limb(
            [
                (210 - lean * 12 + side * 15, 357, 12),
                (210 - lean * 10 + side * 20, 328, 12),
                (210 + side * 45, 297, 7),
                (210 + side * 77, 246, 3),
                (210 + side * 78, 218, 0.5),
            ]
        )
        for j in range(3):
            u = side * U(42, 83)
            limb(
                [
                    (210 - lean * 10 + side * (17 - j * 6), 345 + j * 11, 12),
                    (210 + u * 0.36, 381, 10),
                    (210 + u * 0.67, 392 + j * 6, 7),
                    (210 + u, 394 + j * 8, 3),
                    (210 + u * 1.35, 400 + j * 9, 0.3),
                ]
            )
    # Knots, moss, split wood and trailing lichens.
    for x, y, r in [(210 - lean * 15, 322, 7), (209 + lean * 6, 278, 10), (212 - lean * 19, 365, 4)]:
        for j, c in [(2, 1), (1, 5), (0, 2), (-2, 4), (-3, 0)]:
            s.oval(x + j * 0.5, y - j, r + j, (r + j) * 1.6, wood[c])
        s.path(wood[0], x, y, x + 2, y - 14, x - 2, y - 27)
    for i in range(48):
        x = rand(117, 299)
        y = rand(260, 412)
        if s.im.getpixel((x, y))[3]:
            for j in range(rand(5, 18)):
                s.box(x + rand(-5, 4), y + rand(-3, 3), rand(1, 4), rand(1, 2), leaves[rand(1, 4)])
    for i in range(25):
        x = rand(31, 384)
        for y in range(289, 125, -1):
            if s.im.getpixel((x, y))[3]:
                for j in range(rand(12, 61)):
                    u = x + 2 * sin(j * 0.17)
                    s.box(u, y + j, 1, 1, wood[1])
                    if not rand(0, 3):
                        s.box(u + rand(-2, 1), y + j, 2, 3, leaves[rand(1, 4)])
                break

    # Broken, asymmetric outer crown with gaps exposing the upper forks.
    if split is not None: split()
    foreground = True
    for i in range(12 if bare else 43):
        x = rand(53, 368)
        y = rand(62, 183) + abs(x - 210) * 0.34
        if abs(x - 210) < 59 and y > 147:
            continue
        for j in range(3):
            xx = max(49, min(370, x + rand(-24, 24)))
            yy = y + rand(-16, 18)
            tuft(xx, yy, rand(15, 35) if bare else rand(24, 43), U(1.6, 3.8) + (160 - yy) * 0.012)
    return tips
