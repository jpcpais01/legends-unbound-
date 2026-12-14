"""Chiseled limestone, gilded tracery and weathered vestments on a one-pixel grid."""

from math import cos, pi, sin, tau
from random import Random

import sanctuary as s
from sanctuary import box, gem, oval, path, poly, tone

INK = "090d19"
METAL = ["281923", "573121", "8b5129", "bc7b36", "e1aa50", "ffdb80", "fff3be"]
DAY = ["101422", "282635", "43404a", "595353", "736960", "9e8d75", "c6b691", "e8d4a0", "fff3cd"]
NIGHT = ["090b17", "151525", "242339", "303148", "3d465c", "56627a", "718ba0", "9eb5bf", "dbedf1"]


class Cathedral:
    def __init__(self, dark):
        self.dark = dark
        self.stone = NIGHT if dark else DAY
        self.jewel = ("591d36 b81f43 ff683b ffd993" if dark else "093042 126178 4ce6df d5ffff").split()
        self.rng = Random(235 + dark)

    def course(self, x, y, r, h, metal=False):
        """A stepped octagonal course with a sliver of its upper surface visible."""
        c = METAL if metal else self.stone
        k = max(2, r // 4)
        d = max(1, r // 9)
        poly(
            c[0],
            x - r - 1,
            y - d,
            x + r + 1,
            y - d,
            x + r + 1,
            y + h - d,
            x + r - k,
            y + h + 1,
            x - r + k,
            y + h + 1,
            x - r - 1,
            y + h - d,
        )
        box(x - r + k, y, 2 * (r - k) + 1, h, c[3 if metal else 4])
        for sign in (-1, 1):
            u, v = x + sign * r, x + sign * (r - k)
            poly(c[5 if sign < 0 else 2], u, y - d, v, y, v, y + h - 1, u, y - d + h - 1)
            path(c[6 if sign < 0 else 4], v, y, v, y + h - 1)
        poly(
            c[4 if metal else 6],
            x - r,
            y - d,
            x - r + k,
            y - d * 2,
            x + r - k,
            y - d * 2,
            x + r,
            y - d,
            x + r - k,
            y,
            x - r + k,
            y,
        )
        path(c[-1], x - r, y - d, x - r + k, y, x + r - k, y)
        path(c[3], x + r - k, y, x + r, y - d)
        path(c[1], x - r + k, y + h - 1, x + r - k, y + h - 1)
        for _ in range(r // 3):
            u = x + self.rng.randint(k - r, r - k)
            box(u, y, self.rng.randint(1, 3), self.rng.randint(1, min(3, h)), self.rng.choice(c[2:6]))

    def jewel_cut(self, x, y, r):
        for size, c in [(r + 3, INK), (r + 2, METAL[4]), (r + 1, METAL[1]), (r, self.jewel[0])]:
            gem(x, y, size, size * 1.52, c)
        poly(self.jewel[1], x, y - r * 1.4, x + r - 1, y, x, y + r * 1.4, x - r + 1, y)
        poly(self.jewel[2], x, y - r * 1.35, x, y + r * 0.79, x - r + 1, y)
        path(self.jewel[3], x - r + 2, y, x, y - r * 1.3)

    def finial(self, x, y, w, h):
        c = self.stone
        poly(c[0], x - w, y, x - w, y - h * 0.33, x, y - h, x + w, y - h * 0.33, x + w, y)
        for sign in (-1, 1):
            u = x + sign * (w - 1)
            poly(c[5 if sign < 0 else 2], x, y - h + 3, u, y - h * 0.32, u, y, x, y)
            path(c[7 if sign < 0 else 4], x, y - h + 2, u, y - h * 0.32, u, y)
            for k in range(3):
                a = x + sign * w * (0.83 - k * 0.22)
                b = y - h * (0.42 + 0.14 * k)
                path(c[0], a, b, a + sign * 3, b - 4, w=3)
                path(METAL[4], a, b - 1, a + sign * 3, b - 5)
        for i in range(9, int(h * 0.66), 5):
            r = max(1, int(i * w / (h * 0.67)))
            v = y - h + i
            path(c[1], x - r, v, x, v + 2, x + r, v)
            path(c[6], x - r, v + 1, x, v + 3)
        path(METAL[4], x, y - h + 3, x, y - 1)
        gem(x, y - h + 3, 2, 6, METAL[5])
        self.course(x, y - int(h * 0.28), w + 2, 4, True)
        self.course(x, y - 4, w + 2, 4)

    def shaft(self, x, y, r, h):
        c = self.stone
        box(x - r - 1, y - h, 2 * r + 3, h, INK)
        for i in range(-r, r + 1):
            z = i / r
            flute = (i + r) % 7
            t = 4.5 - 2.7 * z - 2 * z * z + [-2, 1.3, 0.74, 0.1, -0.38, -0.9, -1.7][flute]
            for j in range(0, h, 26):
                shade = int(max(1, min(7, t + self.rng.uniform(-0.6, 0.6))))
                v = y - h + j
                box(x + i, v, 1, min(h - j, 26), c[shade])
                box(x + i, v, 1, 1, c[1])
                box(x + i, v + 1, 1, 1, c[min(8, shade + 1)])
        for j in range(h // 2):
            u = x + self.rng.randint(-r, r)
            v = y - self.rng.randint(1, h)
            box(u, v, self.rng.randint(1, 2), self.rng.randint(1, 4), self.rng.choice(c[1:5]))
        for side in (-1, 1):
            a = x + side * (r - 3)
            path(METAL[1], a, y - h, a, y, w=3)
            path(METAL[5 if side < 0 else 3], a - 1, y - h, a - 1, y)
        for off, w, t, m in [
            (4, r + 15, 6, False),
            (10, r + 11, 6, False),
            (16, r + 7, 5, True),
            (21, r + 5, 6, False),
            (27, r + 3, 4, True),
        ]:
            self.course(x, y - off, w, t, m)
        for sign in (-1, 1):
            a = x + sign * r
            poly(c[1], a + sign * 11, y - 13, a, y - 53, a - sign * 5, y - 14)
            poly(c[4], a + sign * 8, y - 15, a, y - 49, a, y - 15)
            path(c[7 if sign < 0 else 5], a + sign * 8, y - 15, a, y - 50, a - sign * 3, y - 17)
            gem(a, y - 29, 2, 6, METAL[4])
        self.jewel_cut(x, y - 26, 3)
        cap = y - h
        self.course(x, cap + 21, r + 3, 5, True)
        self.course(x, cap + 17, r + 6, 5)
        for i in range(-r, r + 1, 6):
            a = x + i
            poly(c[1], a - 5, cap + 6, a, cap + 21, a + 5, cap + 6)
            poly(c[5], a - 4, cap + 6, a, cap + 18, a + 2, cap + 6)
            path(c[7], a - 3, cap + 6, a, cap + 16)
        self.course(x, cap + 5, r + 10, 5, True)
        self.course(x, cap - 2, r + 14, 8)
        for i in range(-r - 3, r + 4, 7):
            box(x + i, cap, 4, 4, c[1])
            box(x + i, cap, 3, 3, c[6])

    def banner(self, x, y, h):
        cloth = "350e22 5c122a 851633 a52634 cf4538" if self.dark else "170f1d 371524 691829 99202a c93e30"
        cloth = cloth.split()
        for i in range(-19, 20):
            drop = h - abs(i) * 0.67 - self.rng.randint(0, 6) - (16 if i in [-13, -12, 6, 7, 8, 13] else 0)
            shade = 2.1 + 1.3 * sin(i * 0.44) + 0.6 * cos(i * 0.84)
            path(cloth[int(shade)], x + i, y, x + i, y + drop)
            if i % 7 == 0:
                path(cloth[0], x + i, y + drop - 8, x + i, y + drop + 6)
            if abs(i) in (15, 18):
                path(METAL[4], x + i, y, x + i, y + drop - 3)
            if drop > h - 15:
                box(x + i, y + h - abs(i) * 0.67 - 10, 1, 1, METAL[4])
        for sign in (-1, 1):
            for i in range(5):
                a = x + sign * 13
                b = y + 22 + i * 5
                poly(METAL[4], a, b, x, b + 13, x, b + 16, a - sign * 3, b + 7)
                path(METAL[5], a, b, x, b + 13)
        gem(x, y + 38, 5, 29, METAL[2])
        gem(x, y + 36, 3, 24, METAL[5])
        self.jewel_cut(x, y + 35, 3)
        path(INK, x - 27, y, x + 27, y, w=5)
        path(METAL[5], x - 27, y - 1, x + 27, y - 1)
        for j in (-25, -14, 0, 14, 25):
            gem(x + j, y, 3, 4, METAL[4])

    def wings(self, x, y, size):
        c = self.stone
        for sign in (-1, 1):
            for i in range(7):
                reach = (1 - i * 0.067) * size * sign
                a, b = x + reach, y - size * (1.15 - i * 0.205)
                u, v = x + sign * 7, y + i * 2
                poly(INK, u, v, a, b, a - sign * 5, b + size * 0.31, u, v + 9)
                poly(c[4], u, v, a, b + 2, a - sign * 7, b + size * 0.22, u, v + 6)
                path(c[7], u, v, a, b)
                path(METAL[3], u, v + 3, a - sign * 4, b + 8)
                path(c[2], u, v + 6, a - sign * 9, b + size * 0.22)
            path(
                METAL[5],
                x + sign * 5,
                y - 4,
                x + sign * size * 0.61,
                y - size * 0.56,
                x + sign * size,
                y - size * 1.15,
                w=2,
            )

    def effigy(self, x, y):
        # A hooded, winged sentinel stands on the capital.
        c = self.stone
        self.wings(x, y - 48, 46)
        poly(c[0], x - 23, y, x - 13, y - 56, x, y - 78, x + 13, y - 56, x + 23, y)
        for i in range(-4, 5):
            u = x + i * 5
            v = x + i * 2
            poly(c[2], u - 3, y, v, y - 59, u + 5, y)
            path(c[5 if i < 1 else 3], u - 1, y, v, y - 49)
            path(c[7 if i < 1 else 5], u - 2, y, v, y - 43)
        for side in [-1, 1]:
            a = x + side * 20
            poly(c[1], x, y - 61, a, y - 53, a - side * 4, y - 23, x, y - 32)
            poly(c[5], x, y - 60, a, y - 53, a - side * 6, y - 32, x, y - 40)
            path(c[7], x, y - 61, a, y - 53, a - side * 8, y - 39, x, y - 36, w=2)
            path(METAL[4], a, y - 53, x, y - 43)
            oval(x + side * 5, y - 35, 5, 4, c[6])
        poly(c[5], x - 13, y - 54, x - 10, y - 70, x, y - 79, x + 9, y - 71, x + 12, y - 52, x, y - 46)
        poly(INK, x - 8, y - 55, x - 6, y - 65, x, y - 71, x + 6, y - 64, x + 7, y - 56, x, y - 50)
        path(c[8], x - 12, y - 56, x - 9, y - 70, x, y - 79, x + 8, y - 71)
        path(c[7], x - 9, y - 57, x - 6, y - 66, x, y - 71)
        path(self.jewel[2], x - 3, y - 61, x + 2, y - 61)
        path(METAL[3], x, y - 44, x, y - 4, w=4)
        path(METAL[5], x - 1, y - 44, x - 1, y - 4)
        self.jewel_cut(x, y - 38, 4)
        self.course(x, y - 4, 24, 5, True)

    def ruin(self, x, y, style):
        c = self.stone
        h = [89, 166, 210][style]
        self.shaft(x, y, 21, h)
        cap = y - h
        if style == 2:
            self.banner(x, cap + 19, 124)
            self.finial(x, cap - 5, 14, 67)
            for j in [-1, 1]:
                self.finial(x + j * 24, cap - 4, 6, 32)
        elif style == 1:
            self.effigy(x, cap - 6)
        else:
            for i in range(-23, 21, 6):
                top = cap - self.rng.randint(10, 32) + i // 2
                box(x + i, top, 6, cap - top, c[self.rng.randint(2, 5)])
                box(x + i, top, 2, cap - top, c[6])
                poly(c[4], x + i, top, x + i + 6, top + 3, x + i + 10, cap - 1, x + i, cap - 2)
                poly(c[6], x + i, top, x + i + 6, top + 3, x + i + 3, top + 9)
                path(c[8], x + i, top, x + i + 6, top + 3)
            for _ in range(5):
                u = x + self.rng.randint(-18, 20)
                v = cap + self.rng.randint(15, 42)
                path(c[0], u, v, u + 4, v + 6, u - 2, v + 9, u + 1, v + 17)
        moss = (
            ["17232a", "263939", "485644", "938347"] if not self.dark else ["151524", "252331", "44243a", "8f4b51"]
        )
        for _ in range(12):
            u = x + self.rng.choice([-1, 1]) * self.rng.randint(19, 31)
            v = cap + self.rng.randint(-3, 4)
            for j in range(self.rng.randint(9, 53)):
                a = u + int(2 * sin(j * 0.32))
                box(a, v + j, 1, 1, moss[0])
                if self.rng.random() < 0.54:
                    box(a - 1, v + j, self.rng.randint(2, 4), 2, self.rng.choice(moss))

    def rosette(self, x, y, r):
        c = self.stone
        for off, col in [(6, c[0]), (4, c[6]), (2, c[2]), (0, METAL[5]), (-1, INK)]:
            oval(x, y, r + off, r + off, col)

        def radial(a, t):
            return (x + t * cos(a), y + t * sin(a))

        for i in range(12):
            a = i * tau / 12
            u, v = radial(a, r * 0.9)
            p = radial(a - 0.22, r * 0.55)
            q = radial(a + 0.22, r * 0.55)
            poly(self.jewel[1], (x, y), p, (u, v), q)
            poly(self.jewel[2], (x, y), p, (u, v))
            path(METAL[5], p, (u, v), q)
            oval(u, v, 1, 1, self.jewel[3])
        self.jewel_cut(x, y, r // 4)

    def gate(self, x, y):
        c = self.stone
        # Recessed vault, with individual radial blocks and bronze ribs.
        for sign in (-1, 1):

            def arc(j, r, sign=sign):
                t = j / 24
                return (round(x + sign * r * (1 - t * t)), round(y - 165 - t * r * 1.36))

            for r in range(129, 58, -1):
                band = (r - 59) % 17
                shade = [0, 5, 7, 4, 1, 1, 3, 4, 5, 4, 4, 3, 3, 2, 2, 2, 1][band]
                col = c[max(0, shade - (1 if sign < 0 else 0))]
                if r in [63, 80, 81, 114]:
                    col = METAL[5]
                path(col, (x + sign * r, y - 20), *[arc(j, r) for j in range(25)], w=2)
            for j in range(0, 24, 2):
                path(c[0], arc(j, 85), arc(j, 111), w=2)
                path(c[6], arc(j + 0.33, 85), arc(j + 0.33, 111))
                gem(*arc(j + 1, 100), 3, 4, METAL[4])
                path(METAL[4], arc(j, 67), arc(j, 73))
            for j in range(9):
                a, b = arc(3 + j * 2, 125)
                self.finial(a, b, 6, 29 + j * 2)
            u = x + sign * 141
            self.shaft(u, y - 8, 19, 163)
            self.finial(u, y - 177, 17, 93)
            self.banner(u, y - 150, 106)
            self.shaft(x + sign * 96, y, 24, 176)
            self.effigy(x + sign * 96, y - 184)
            for v in range(y - 140, y - 39, 22):
                self.jewel_cut(x + sign * 96, v, 4)
            for j in range(3):
                a = x + sign * (62 + j * 5)
                path(c[6 - j], a, y - 166, a, y - 12)
            self.finial(x + sign * 166, y - 23, 13, 111)
            for j in range(25):
                u = x + sign * (28 + 5 * j)
                v = y - 246 + round(4.2 * j + 26 * sin(j * pi / 24))
                oval(u, v, 4, 5, INK)
                oval(u, v, 3, 4, METAL[3])
                oval(u, v, 2, 3, INK)
                box(u - 2, v - 3, 2, 2, METAL[5])
        self.wings(x, y - 295, 74)
        self.finial(x, y - 314, 14, 73)
        self.rosette(x, y - 283, 29)
        self.jewel_cut(x, y - 237, 7)

    def altar(self, x, y):
        for i in range(4):
            self.course(x, y - 5 - i * 7, 48 - i * 6, 7, i == 2)
        self.shaft(x, y - 22, 13, 57)
        self.wings(x, y - 80, 58)
        self.rosette(x, y - 108, 19)
        for side in [-1, 1]:
            self.finial(x + side * 35, y - 30, 8, 55)

    def chest(self, x, y):
        c = self.stone
        for i in range(27):
            box(x - 28, y - i, 57, 1, tone("794230", 0.84 + 0.23 * sin(i * 0.77) + 0.25 * sin(i * 0.29)))
        for v in (0, -11, -25):
            self.course(x, y + v - 3, 29, 4, True)
        for i in [-24, -15, 0, 15, 24]:
            box(x + i - 2, y - 27, 5, 26, INK)
            box(x + i - 1, y - 26, 3, 25, METAL[3])
            box(x + i - 1, y - 27, 1, 26, METAL[5])
            for j in [-6, -17, -24]:
                oval(x + i, y + j, 1, 1, c[7])
        self.jewel_cut(x, y - 13, 5)

    def weather(self):
        # Break long specular lines into chiselled facets without softening the silhouette.
        pixels = s.im.load()
        bounds = s.im.getbbox()
        x0, y0, x1, y1 = bounds
        for y in range(y0, y1):
            for x in range(x0, x1):
                r, g, b, a = pixels[x, y]
                if a:
                    v = (
                        0.93
                        + 0.12 * sin(x * 0.11 + y * 0.023)
                        + 0.09 * sin(y * 0.19 + sin(x * 0.23))
                        + 0.04 * sin(x * 2.7 + y * 0.75)
                    )
                    if self.rng.random() < 0.07:
                        v *= self.rng.uniform(0.52, 1.32)
                    pixels[x, y] = (*tone((r, g, b), v), a)
        for _ in range((x1 - x0) * (y1 - y0) // 1100):
            x = self.rng.randrange(x0, x1)
            y = self.rng.randrange(y0, y1)
            for i in range(self.rng.randint(3, 14)):
                if not pixels[x, y][3]:
                    break
                pixels[x, y] = (*tone(pixels[x, y][:3], 0.48), 255)
                if pixels[x + 1, y][3]:
                    pixels[x + 1, y] = (*tone(pixels[x + 1, y][:3], 1.27), 255)
                x += self.rng.choice([-1, 1, 1, 1, 0])
                y += self.rng.randint(0, 1)

    def portcullis(self, x, y):
        c = self.stone
        for j in range(-5, 6):
            a = x + j * 12
            top = y - 246 + round(2.9 * j * j)
            box(a - 3, top, 7, y - top, INK)
            box(a - 1, top, 2, y - top, c[4])
            path(c[6], a - 2, top, a - 2, y - 2)
            gem(a, y - 22, 5, 17, METAL[3])
        for off in [30, 110, 161]:
            v = y - off
            box(x - 62, v, 125, 11, c[0])
            box(x - 62, v + 1, 125, 7, c[3])
            path(METAL[4], x - 62, v + 1, x + 62, v + 1)
            path(METAL[2], x - 62, v + 7, x + 62, v + 7)
            for u in range(x - 60, x + 61, 12):
                gem(u, v + 4, 4, 4, INK)
                gem(u, v + 3, 2, 2, METAL[5])
        for sign in [-1, 1]:
            for i in range(23):
                a = x + sign * (i - 11) * 5
                b = y - 96 + i * 3 - 33
                oval(a, b, 5, 4, INK)
                oval(a, b, 4, 3, METAL[3])
                oval(a, b, 3, 2, INK)
                box(a - 2, b - 3, 3, 1, METAL[5])
        self.rosette(x, y - 96, 14)

    def viaduct(self, x, end, y, n):
        c = self.stone
        for i in range(n):
            a, b = [round(x + (end - x) * j / n) for j in (i, i + 1)]
            center = (a + b) // 2

            def point(angle, r, center=center, radius=(b - a) * 0.5):
                return (center + cos(angle) * (radius - r), y + 130 - sin(angle) * (57 - r))

            # Cut through the spandrel before setting the arch stones.
            # The recessed inner course shades the water along the vault.
            opening = [point(j * pi / 34, 18) for j in range(35)]
            s.d.polygon(opening, (0, 0, 0, 0))
            path(c[0], *opening, w=6)
            path(c[2], *opening, w=2)
            for j in range(17):
                t = j * pi / 17
                u = t + pi / 17
                col = tone(c[4], self.rng.uniform(0.68, 1.17))
                poly(col, point(t, 4), point(u, 4), point(u, 18), point(t, 18))
                path(c[1], point(t, 18), point(t, 4), point(u, 4))
                path(c[6], point(t + 0.023, 16), point(t + 0.023, 5))
                path(c[2], point(t, 15), point(u, 15))
                path(c[6], point(t, 17), point(u, 17))
            gem(center, y + 83, 9, 16, c[1])
            gem(center, y + 82, 7, 14, METAL[4])
            gem(center, y + 82, 4, 9, c[1])
            self.jewel_cut(center, y + 81, 2)
            for j in ([a, b] if i == 0 else [b]):
                self.course(j, y + 140, 15, 9)
                self.course(j, y + 127, 12, 13)
                self.course(j, y + 119, 11, 10)
                self.course(j, y + 109, 9, 9, True)
                self.course(j, y + 82, 7, 27)
                self.course(j, y + 79, 10, 5, True)
                for k in range(13):
                    u = j + self.rng.randint(-12, 10)
                    box(u, y + 77, 2, self.rng.randint(1, 21), self.rng.choice(c[:3]))
        for side in (-1, 1):
            v = y + side * 64
            for j in range(0, end - x - 10, 12):
                u = x + j
                box(u, v - 4, 12, 8, c[1])
                path(METAL[3], u, v, u + 6, v - 3, u + 12, v)
                path(METAL[5], u, v, u + 6, v + 3, u + 12, v)
                box(u + 5, v - 1, 2, 2, c[7])
            for dy, col in [(4, c[1]), (5, c[6]), (-5, c[6]), (-6, c[1])]:
                path(col, x, v + dy, end, v + dy)
        for i in range(75):
            a = self.rng.randint(x + 3, end - 12)
            b = y + self.rng.randint(-57, 57)
            for k in range(self.rng.randint(2, 7)):
                dx = self.rng.randint(-3, 6)
                dy = self.rng.randint(-2, 3)
                path(c[6], a, b + 1, a + dx, b + dy + 1)
                path(c[2], a, b, a + dx, b + dy)
                a += dx
                b += dy
        for i in range(1, n):
            j = round(x + (end - x) * i / n)
            for off, col in [(20, c[2]), (18, METAL[4]), (15, c[1]), (12, METAL[3])]:
                gem(j, y, off, off * 0.57, col)
            for i in range(8):
                t = i * tau / 8
                path(METAL[5], j, y, j + cos(t) * 16, y + sin(t) * 9)
            gem(j, y, 9, 5, c[0])
            gem(j, y, 6, 3, self.jewel[2])

    def watchman(self, x, y):
        """Weathered guardians flanking the threshold, with carved sun discs."""
        c = self.stone
        # Sun disc, split into ray-shaped segments with a pierced center.
        top = y - 245
        for r, col in [(49, c[0]), (47, METAL[4]), (45, METAL[1]), (41, METAL[3]), (40, c[0]), (35, c[5])]:
            s.d.ellipse((x - r, top - r, x + r, top + r), outline=s.rgb(col), width=2)
        for j in range(32):
            a = j * tau / 32
            u, v = cos(a), sin(a)
            radius = 74 if j % 4 == 0 else 56
            poly(
                METAL[2],
                x + u * 43 - 2 * v,
                top + v * 43 + 2 * u,
                x + u * radius,
                top + v * radius,
                x + u * 43 + 2 * v,
                top + v * 43 - 2 * u,
            )
            path(METAL[5], x + u * radius, top + v * radius, x + u * 41, top + v * 41)
        # Overlapping, upward-swept carved feathers.
        for side in (-1, 1):
            for i in range(10):
                a = x + side * (111 - i * 4)
                b = y - 289 + i * 17
                u = x + side * 25
                v = y - 154 + i * 6
                poly(INK, u, v, a - side * 11, b + 32, a, b, a - side * 3, b + 49, a - side * 19, b + 81, u, v + 22)
                poly(c[4], u, v, a - side * 14, b + 42, a - side * 2, b + 6, a - side * 9, b + 53, u, v + 16)
                path(c[6], u, v, a - side * 13, b + 39, a, b + 3)
                path(c[2], u, v + 8, a - side * 18, b + 65, a - side * 7, b + 31)
                path(c[5], u, v + 12, a - side * 15, b + 62)
        # Heavy hanging robe. Grooves fan out from the waist to the plinth.
        poly(c[0], x - 62, y - 49, x - 27, y - 194, x + 31, y - 194, x + 61, y - 49)
        for i in range(-7, 8):
            a = x + i * 8
            b = x + i * 3
            u = x + i * 5 + 5 * cos(i)
            poly(c[1], a - 8, y - 48, u - 6, y - 87, b, y - 169, u + 4, y - 87, a + 7, y - 48)
            poly(c[3], a - 6, y - 48, u - 4, y - 87, b, y - 169, u + 1, y - 87, a + 4, y - 48)
            path(c[5 if i < 1 else 4], a - 6, y - 48, u - 4, y - 87, b, y - 164, w=3)
            path(c[6], a - 6, y - 48, u - 5, y - 87, b, y - 140)
        for side in (-1, 1):
            a = x + side * 57
            poly(c[1], x, y - 229, a, y - 207, a + side * 10, y - 140, x, y - 109)
            for i in range(5):
                v = y - 221 + i * 10
                poly(c[4], x, v, a - side * i, v + 14, x, v + 46)
                path(c[6], x, v + 3, a - side * i, v + 14, x, v + 43, w=2)
                path(c[1], a - side * i, v + 19, x, v + 45, w=3)
            poly(
                c[2],
                a - side * 15,
                y - 188,
                a,
                y - 204,
                a + side * 12,
                y - 147,
                x + side * 20,
                y - 106,
                x + side * 11,
                y - 138,
            )
            path(c[5], a, y - 201, a + side * 3, y - 156, x + side * 16, y - 121, w=5)
            path(c[7], a, y - 202, a + side * 4, y - 154, x + side * 15, y - 122)
            # Mantle folds curl around the shoulders. Two linked chains fall
            # from each brooch toward the reliquary held between the hands.
            for j in range(5):
                u = a - side * (4 + j * 4)
                start = y - 188 + j * 5
                end = y - 158 + j * 6
                path(c[1], u, start, u - side * 4, end, u - side * 22, end + 12, w=5)
                path(c[5], u, start, u - side * 6, end, u - side * 22, end + 11, w=2)
                path(c[6], u - side * 1, start, u - side * 7, end)
            for j in range(13):
                u = x + side * (45 - j * 3)
                for k in (0, 1):
                    v = y - 183 + int(35 * sin(j * 0.122)) + k * 11
                    oval(u, v, 3, 3, c[0])
                    oval(u, v, 2, 2, METAL[3])
                    oval(u, v, 1, 1, INK)
                    box(u - 1, v - 2, 2, 1, METAL[5])
            self.rosette(a - side * 8, y - 191, 8)
            for i in range(4):
                u = x + side * (12 + i * 4)
                oval(u, y - 130 - i * 2, 5, 11, c[1])
                oval(u - 1, y - 132 - i * 2, 4, 9, c[5])
                path(c[7], u - 3, y - 138 - i * 2, u - 3, y - 132 - i * 2)
        # The hood is a deep recess, lit on the left and cold at the rim.
        poly(
            c[1],
            x - 42,
            y - 202,
            x - 29,
            y - 246,
            x - 20,
            y - 260,
            x,
            y - 274,
            x + 27,
            y - 254,
            x + 41,
            y - 201,
            x,
            y - 167,
        )
        poly(
            c[5],
            x - 41,
            y - 205,
            x - 22,
            y - 257,
            x,
            y - 274,
            x + 20,
            y - 258,
            x - 8,
            y - 237,
            x - 22,
            y - 213,
            x - 12,
            y - 182,
        )
        poly(c[3], x, y - 269, x + 24, y - 253, x + 38, y - 204, x + 11, y - 183)
        poly(
            INK, x - 18, y - 205, x - 14, y - 239, x + 5, y - 254, x + 20, y - 235, x + 21, y - 206, x + 4, y - 183
        )
        path(c[7], x - 40, y - 204, x - 22, y - 256, x, y - 273, x + 19, y - 260, w=2)
        path(c[8], x - 14, y - 188, x - 22, y - 213, x - 14, y - 240, x + 5, y - 255, x + 21, y - 235)
        path(c[4], x - 29, y - 213, x - 18, y - 242, x, y - 267, w=3)
        path(c[2], x - 15, y - 226, x + 5, y - 222, x + 20, y - 227, w=6)
        for side in (-1, 1):
            path(self.jewel[2], x + 4 + side * 3, y - 222, x + 4 + side * 11, y - 225, w=2)
        # Carved cheek ridges, split veil and a chipped gold seam.
        for side in (-1, 1):
            for j in range(3):
                u = x + side * (22 + j * 6)
                v = y - 241 + j * 12
                path(c[2], u - side * 5, v, u, y - 212, u - side * 11, y - 184 + j * 4, w=5)
                path(
                    c[6 if side < 0 else 4],
                    u - side * 5,
                    v,
                    u - side * 2,
                    y - 213,
                    u - side * 12,
                    y - 185 + j * 4,
                    w=2,
                )
            path(METAL[4], x + 4, y - 255, x + side * 17, y - 237, x + side * 20, y - 210, x + 4, y - 182)
            path(c[3], x + 4 + side * 13, y - 220, x + 4 + side * 7, y - 213, x + 4 + side * 5, y - 202)
            path(c[2], x + 4 + side * 14, y - 210, x + 4, y - 195)
            for i in range(3):
                u = x + 4 + side * (3 + i * 3)
                path(c[2], u, y - 211 + i * 2, u, y - 193 - i * 4)
            for j in range(8):
                box(x + side * 20 - 1, y - 232 + 3 * j, 2, 1, METAL[5])
        gem(x + 4, y - 215, 2, 9, c[3])
        self.jewel_cut(x + 3, y - 252, 4)
        self.rosette(x, y - 147, 14)
        for side in (-1, 1):
            for j in range(5):
                u = x + side * (5 + j * 4)
                v = y - 126 - j * 2
                path(c[0], u + side * 15, v + 14, u, v + 5, u - side * 4, v - 3, w=6)
                path(c[4], u + side * 15, v + 13, u, v + 5, u - side * 4, v - 4, w=4)
                path(c[7], u + side * 6, v + 7, u - 1, v + 4, u - side * 5, v - 3)
            for j in range(10):
                a = x + side * (74 + j * 3)
                b = y - 168 - j * 9
                path(c[5], a, b, a - side * 7, b + 15, a - side * 15, b + 20)
        for i in range(3):
            self.jewel_cut(x, y - 101 + i * 15, 2)

        # Incised base and warm edge where the stone meets the firelight.
        for off, w, h, m in [
            (9, 77, 9, False),
            (19, 71, 10, False),
            (40, 64, 21, False),
            (46, 70, 6, True),
            (55, 68, 9, False),
        ]:
            self.course(x, y - off, w, h, m)
        for j in range(-50, 51, 10):
            gem(x + j, y - 29, 4, 8, c[1])
            gem(x + j - 1, y - 30, 2, 6, METAL[3])
