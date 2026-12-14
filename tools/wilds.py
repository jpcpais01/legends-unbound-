"""Projected terrain, depth and navigation fields, plus the moving scenery atlas."""

import json
import random as R
from math import cos, sin, tau

import numpy as np
import sanctuary as s
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt

W, H = 4096, 2688
OX, OY = 416, 336
U = R.uniform
rand = R.randint
pick = R.choice
sprites = {}


def begin():
    s.im = Image.new("RGBA", (420, 440))
    s.d = ImageDraw.Draw(s.im)


def save(key):
    b = s.im.getbbox()
    sprites[key] = (s.im.crop(b), b[0] - 210, b[1] - 400)


def oak(k):
    colors = [
        "102831 16362e 25523b 467438 769636 aabb43 d4ce55 ffe696",
        "231f2b 482329 832823 ad3620 cf531d eb8424 f6b82c ffff95",
        "172432 1b3433 22524b 39725a 5b9353 8dac4e afcf66 e1eea1",
        "101328 17203a 202e4c 294362 356075 56939a 83b8be afebe0",
        "16142b 311934 502044 722549 a13649 ca5457 e88678 eec7af",
    ][k % 5].split()
    begin()

    # Forked boughs, braided roots and old split bark.
    def stem(x, y, u, v, r):
        for dx, col, fac in [
            (0, "171b20", 1.14),
            (0, "49342a", 1.0),
            (0.18, "2b2023", 0.62),
            (-0.21, "775039", 0.39),
            (-0.31, "c18b53", 0.08),
        ]:
            s.path(col, (x + r * dx, y), (u + r * dx, v), w=max(1, int(r * fac)))
        for _ in range(int(r * 0.46)):
            q = U(-0.5, 0.5) * r
            t = U(0.12, 0.77)
            px = x + (u - x) * t + q
            py = y + (v - y) * t
            s.path(
                pick(["2a2221", "52382e", "836346"]),
                px,
                py,
                px + (u - x) * 0.18,
                py + (v - y) * 0.18,
            )

    for i in range(13):
        r = rand(23, 66)
        stem(210, 383, 210 + cos(i * 2.4) * r, 397 + sin(i * 2.4) * 13, rand(5, 14))
    tops = []

    def fork(x, y, a, r, w, n):
        u, v = x + sin(a) * r, y - cos(a) * r
        stem(x, y, u, v, w)
        if n > 0:
            for j in [-1, 1]:
                fork(
                    u,
                    v,
                    a * 0.71 + j * U(0.31, 1.02),
                    r * U(0.68, 0.87),
                    w * 0.61,
                    n - 1,
                )
        else:
            tops.append((u, v))

    fork(210, 393, U(-0.13, 0.13), 92, 35, 4)
    for j in [-1, 1]:
        fork(210, 343, j * 1.0, 67, 17, 3)
    for x, y in sorted(tops, key=lambda p: p[1]):
        for j in range(6):
            a = U(0, tau)
            xx = np.clip(x + cos(a) * U(0, 49), 52, 365)
            yy = np.clip(y + sin(a) * U(0, 38), 64, 291)
            r = rand(20, 50)
            s.oval(xx, yy, r * 0.92, r * 0.63, colors[0])
            bias = U(1.7, 3.8) + (211 - yy) * 0.012
            # Individual clusters of leaves face the key light.
            for _ in range(int(r * 3.4)):
                a = U(0, tau)
                t = U(0.02, 1.18) ** 0.66
                u, v = cos(a) * t, sin(a) * t
                px, py = xx + u * r, yy + v * r * 0.72
                z = int(max(0, min(6, bias - 1.6 * v - 1.15 * u + U(-1, 1))))
                s.oval(px, py, rand(2, 7), rand(1, 4), colors[max(0, z - 1)])
                for _ in range(3):
                    bx, by = px + rand(-6, 6), py + rand(-4, 1)
                    s.path(colors[z], bx - 1, by, bx + rand(1, 5), by - 1, w=rand(1, 3))
                    if rand(0, 2) == 0:
                        s.box(bx, by - 2, 2, 1, colors[z + 1])
    save(f"oak{k}")


def make_props():
    s.palette(False)
    R.seed(366)
    for i in range(10):
        oak(i)
    for dark in [0, 1]:
        s.palette(bool(dark))
        x, y = 210, 400
        for i in range(8):
            begin()
            greens = (
                "142837 234854 39676b 529699 6bb1ac 9dd0cc"
                if dark
                else [
                    "25381d 465925 627a29 86a438 aab743 d1d364",
                    "35391a 565f1b 867920 b7992e dbbb51 ffe290",
                    "163732 30582e 487438 67a549 9abd4c ccdc83",
                ][i % 3]
            ).split()
            for j in range(55):
                u = rand(-23, 23)
                h = rand(12, 32) * (1 - 0.32 * abs(u) / 23)
                a = x + u
                b = y + rand(-3, 2)
                dx = U(-4, 8) + u * 0.28
                k = rand(0, 2)
                s.poly(
                    greens[k],
                    a - 2,
                    b,
                    a + dx * 0.32,
                    b - h * 0.65,
                    a + dx,
                    b - h,
                    a + 2,
                    b,
                )
                s.path(
                    greens[k + 2], a, b - 4, a + dx * 0.34, b - h * 0.65, a + dx, b - h
                )
                s.path(greens[k + 3], a + dx * 0.55, b - h * 0.77, a + dx, b - h)
                if i % 3 == 1 and j % 5 == 0:
                    s.path(greens[5], a + dx, b - h, a + dx + 2, b - h - 5, w=2)
                if i % 4 == 2 and j % 6 == 0:
                    s.oval(
                        a + dx,
                        b - h,
                        2,
                        1,
                        pick(
                            ["ffeebb", "e9a1cb", "ffa133"]
                            if not dark
                            else ["70e8fc", "b690ed"]
                        ),
                    )
            save(f"grass{dark}_{i}")
        for i in range(5):
            begin()
            for j in range(8):
                xx = x + rand(-32, 31)
                yy = y + rand(-9, 6)
                w = rand(12, 31)
                h = rand(11, 38)
                c = s.tone(s.stone, U(0.68, 1.03))
                s.poly(
                    s.shade,
                    xx - w,
                    yy,
                    xx - w * 0.72,
                    yy - h,
                    xx + w * 0.73,
                    yy - h,
                    xx + w,
                    yy - 5,
                    xx + 4,
                    yy + 6,
                )
                s.poly(
                    s.tone(c, 0.72),
                    xx - w,
                    yy - 3,
                    xx - w * 0.72,
                    yy - h,
                    xx + w * 0.63,
                    yy - h,
                    xx + 4,
                    yy + 4,
                )
                s.poly(
                    c,
                    xx - w * 0.8,
                    yy - h + 4,
                    xx - w * 0.4,
                    yy - h - 4,
                    xx + w * 0.71,
                    yy - h,
                    xx,
                    yy - h * 0.6,
                )
                s.path(
                    s.light,
                    xx - w * 0.76,
                    yy - h + 4,
                    xx - w * 0.4,
                    yy - h - 4,
                    xx + w * 0.68,
                    yy - h,
                )
                for _ in range(12):
                    s.box(
                        xx + rand(-8, 8),
                        yy - h + rand(-2, 4),
                        rand(1, 4),
                        2,
                        pick(s.grasses),
                    )
            save(f"rock{dark}_{i}")
        for i in range(3):
            begin()
            height = [83, 161, 212][i]
            s.column(x, y, 19, height)
            if i == 2:
                s.flag(x, y - height + 6, 21, 107)
            for _ in range(92):
                a = x + rand(-29, 24)
                b = y - height + rand(-2, 8)
                s.box(a, b, rand(2, 5), 2, pick(s.grasses))
                if rand(0, 5) == 0:
                    for m in range(rand(7, 29)):
                        s.box(
                            a + int(sin(m * 0.32) * 2),
                            b + m * 2,
                            rand(2, 5),
                            2,
                            pick(s.grasses),
                        )
            save(f"pillar{dark}_{i}")
        begin()
        s.brazier(x, y)
        save(f"fire{dark}")
        begin()
        for r in range(5):
            s.block(x - 41 + r * 5, y - r * 7 - 7, 82 - r * 10, 8, s.stone)
        s.column(x, y - 30, 14, 55)
        for side in [-1, 1]:
            for j in range(5):
                s.poly(
                    s.bronze,
                    x + side * 7,
                    y - 79,
                    x + side * (42 - 6 * j),
                    y - 109 - j * 4,
                    x + side * 15,
                    y - 89 + j * 2,
                )
                s.path(
                    s.gilt,
                    x + side * 9,
                    y - 83,
                    x + side * (42 - 6 * j),
                    y - 109 - j * 4,
                )
        save(f"altar{dark}")
        begin()
        for i in [-1, 1]:
            s.column(x + 95 * i, y, 22, 214)
            s.flag(x + i * 104, y - 187, 19, 108)
        s.arch(x, y, 88, 316)
        for i in range(-2, 3):
            xx = x + i * 42
            yy = y - 291 + abs(i) * 28
            s.gem(xx, yy, 12, 39, s.shade)
            s.gem(xx, yy, 8, 35, s.stone)
            s.gem(xx, yy, 3, 23, s.gilt)
        save(f"gate{dark}")
        begin()
        for yy in [y - 10, y - 21]:
            s.block(x - 27, yy, 54, 11, "674129")
        for a in [-23, 0, 23]:
            s.block(x + a - 3, y - 23, 6, 24, s.bronze)
            s.box(x + a - 3, y - 23, 2, 23, s.gilt)
        s.gem(x, y - 11, 6, 8, s.gilt)
        save(f"chest{dark}")
    table = {}
    atlas = Image.new("RGBA", (1920, 2048))
    x0 = y0 = h = 2
    for key, (img, dx, dy) in sorted(
        sprites.items(), key=lambda item: -item[1][0].height
    ):
        if x0 + img.width + 2 > atlas.width:
            x0 = 2
            y0 += h + 4
            h = 0
        atlas.paste(img, (x0, y0))
        table[key] = [x0, y0, *img.size, dx, dy]
        h = max(h, img.height)
        x0 += img.width + 4
    assert y0 + h + 2 <= atlas.height
    atlas.crop((0, 0, 1920, y0 + h + 2)).save("art/grove.png")
    return table


# Coordinates are in the same projected world units as battle.gd.
REGIONS = [
    {
        "nodes": [
            (398, 318, 549, 350),
            (464, 900, 326, 350),
            (470, 1482, 422, 348),
            (1030, 1694, 359, 237),
            (1600, 338, 432, 302),
            (1512, 771, 251, 264),
            (1700, 1080, 472, 310),
            (2084, 1645, 450, 359),
            (2300, 524, 275, 239),
            (2890, 1050, 498, 414),
            (3050, 1583, 309, 237),
            (2801, 266, 285, 204),
        ],
        "links": [
            (0, 1, 223),
            (1, 2, 150),
            (2, 3, 176),
            (4, 5, 170),
            (5, 6, 146),
            (6, 7, 179),
            (4, 8, 129),
            (8, 6, 107),
            (9, 10, 117),
            (8, 11, 101),
            (11, 9, 92),
        ],
        "bridges": [(764, 1360, 325), (1230, 1820, 1680), (2000, 2580, 1050)],
        "shrines": [(1648, 295), (2100, 1635)],
        "boss": (2890, 1050),
        "exit": (2890, 803),
        "caches": [(190, 1530), (2760, 197), (3152, 1610)],
        "packs": [
            (770, 325),
            (466, 743),
            (370, 1315),
            (1020, 1690),
            (1370, 343),
            (1612, 312),
            (1530, 764),
            (1750, 1100),
            (2078, 1622),
            (2260, 530),
            (2816, 280),
            (2630, 1038),
            (3010, 1550),
        ],
        "names": [
            "Dawnwild",
            "Fern Hollow",
            "The Barrows",
            "Amber Ford",
            "Sunspire",
            "Ivy Stair",
            "Lion's Rest",
            "Emberfall",
            "Crownwood",
            "Briar Court",
            "Glassmere",
            "Highwatch",
        ],
    },
    {
        "nodes": [
            (478, 317, 478, 284),
            (430, 845, 251, 266),
            (547, 1464, 484, 374),
            (1263, 993, 395, 267),
            (1562, 289, 343, 234),
            (1620, 1657, 357, 253),
            (2220, 987, 304, 378),
            (2710, 403, 412, 307),
            (2975, 1549, 481, 386),
            (3060, 914, 277, 187),
            (904, 1813, 190, 154),
            (2021, 194, 180, 167),
        ],
        "links": [
            (0, 1, 148),
            (1, 2, 112),
            (3, 4, 126),
            (3, 5, 123),
            (4, 11, 121),
            (6, 7, 135),
            (6, 8, 117),
            (7, 9, 131),
            (9, 8, 104),
            (2, 10, 108),
        ],
        "bridges": [
            (783, 1380, 302),
            (519, 1108, 918),
            (854, 1445, 1617),
            (1480, 2020, 987),
            (1806, 2691, 1611),
        ],
        "shrines": [(555, 1417), (2700, 412)],
        "boss": (2960, 1544),
        "exit": (2960, 1325),
        "caches": [(899, 1816), (2020, 201), (1240, 970)],
        "packs": [
            (743, 305),
            (420, 827),
            (534, 1430),
            (309, 1498),
            (1330, 987),
            (1560, 291),
            (1635, 1642),
            (2012, 233),
            (2190, 912),
            (2650, 430),
            (2889, 500),
            (3050, 908),
            (2690, 1565),
            (2360, 1625),
        ],
        "names": [
            "Nightfall",
            "Iron Steps",
            "Choir of Ash",
            "Crossing",
            "Saint's Rest",
            "Silent Halls",
            "Deep Nave",
            "Moon Chapel",
            "Hollow Court",
            "Vigil",
            "The Reliquary",
            "The Belfry",
        ],
    },
]


def bridge(x, end, y, dark):
    # Stone viaduct with recessed arches on its south elevation.
    x += OX
    end += OX
    y += OY
    n = round((end - x) / 124)
    for i in range(n):
        a, b = [round(x + (end - x) * j / n) for j in (i, i + 1)]
        for row in range(7):
            for j in range(5):
                s.box(
                    a + j * 28,
                    y + 59 + row * 10,
                    28,
                    10,
                    s.tone(s.shade, U(0.67, 1.08)),
                )
        for r, c in [
            (0, s.bronze),
            (2, s.light),
            (4, s.stone),
            (9, s.shade),
            (12, "101724"),
        ]:
            s.d.pieslice(
                (a + 9 + r, y + 76 + r, b - 9 - r, y + 191 - r), 180, 360, s.rgb(c)
            )
    for j in [-1, 1]:
        t = y + j * 71
        s.box(x, t - 6, end - x, 13, s.shade)
        for u in range(x, end - 30, 31):
            s.block(u, t - 7, 30, 10, s.stone)
        s.path(s.gilt, x, t, end, t)
    s.box(x, y - 64, end - x, 127, s.shade)
    for u in range(x, end, 42):
        for j in range(6):
            s.block(
                u, y - 64 + j * 21, min(41, end - u), 20, s.tone(s.stone, U(0.83, 1.09))
            )
        if (u - x) % 168 == 0 and end - u > 38:
            s.gem(u + 20, y - 1, 15, 9, s.shade)
            s.gem(u + 20, y - 1, 12, 7, s.bronze)
            s.gem(u + 20, y - 1, 9, 5, s.gilt)
            s.gem(u + 20, y - 1, 7, 4, s.accent)


def landscape(dark, data):
    from scipy.ndimage import label

    s.palette(dark)
    s.pave()
    medallion = s.im.crop((410, 147, 910, 437))
    rng = np.random.default_rng(42 + dark)

    def noise(scale):
        return (
            np.asarray(
                Image.fromarray(
                    rng.random((H // scale, W // scale), dtype=np.float32)
                ).resize((W, H), Image.Resampling.BICUBIC)
            )
            - 0.5
        )

    def mask():
        return Image.new("L", (W, H))

    def point(p):
        return (p[0] + OX, p[1] + OY)

    ground = mask()
    roads = mask()
    d = ImageDraw.Draw(ground)
    trail = ImageDraw.Draw(roads)
    nodes = data["nodes"]
    for x, y, a, b in nodes:
        x += OX
        y += OY
        bounds = (x - a, y - b, x + a, y + b)
        if dark:
            d.rounded_rectangle(bounds, 85, 255)
        else:
            d.ellipse(bounds, 255)
    for i, j, r in data["links"]:
        p, q = point(nodes[i]), point(nodes[j])
        d.line([p, q], 255, 2 * r)
        trail.line([p, q], 255, 5)
    for x, end, y in data["bridges"]:
        for u in [x, end]:
            p = min(nodes, key=lambda n: (u - n[0]) ** 2 + (y - n[1]) ** 2)
            d.line([point(p), point((u, y))], 255, 185)
            trail.line([point(p), point((u, y))], 255, 5)
        trail.line([point((x, y)), point((end, y))], 255, 5)
    print("Sculpting", data["names"][0], flush=True)
    land = np.asarray(ground) > 0
    dist = distance_transform_edt(land).astype("f") - distance_transform_edt(
        ~land
    ).astype("f")
    path = distance_transform_edt(np.asarray(roads) == 0).astype("f")
    cloud = noise(175)
    grain = noise(6)
    patches = noise(39)
    rough = noise(2)
    dist += (patches * 52 + grain * 15 + rough * 5 + cloud * 64) * (
        0.22 if dark else 1.0
    )
    land = dist > 0
    # Extrude ledges in projection. Low beaches at the other banks allow wading.
    height = np.int16(np.clip(68 + cloud * 74, 32, 104))
    yy = np.arange(H)[:, None]
    last = np.maximum.accumulate(np.where(land, np.int16(yy), -400), axis=0)
    drop = np.int16(yy) - last
    cliff = (drop <= height) & ~land
    depth = np.clip(-dist / 166 + patches * 0.13 + grain * 0.04, 0, 1)

    def ramp(v, colors):
        lut = np.array([s.rgb(c) for c in colors.split()])
        return lut[np.int32(np.clip(v, 0, 0.999) * len(lut))].astype("f")

    sea = ramp(
        depth,
        "409998 327581 275c73 204964 1c3959 182e4a 142740 101e38 0c192e"
        if dark
        else "a0d8b6 68c3aa 48aa9d 338f90 247884 216479 1b566f 174964 173e58",
    )
    soil = ramp(
        0.55 + cloud * 0.49 + patches * 0.38 + grain * 0.24 + rough * 0.13,
        "141822 1c2030 232938 283344 303b4a 3a4756 435363 485663 545c68"
        if dark
        else "172f33 203f38 2a4b39 3e603d 506f3e 648240 819543 9ba24e b7ae59",
    )
    color = np.where(land[:, :, None], soil, sea)
    del sea, soil
    seam = noise(19)[::7].repeat(7, axis=0)[:H]
    rock = ramp(
        0.61 - drop * 0.005 + seam * 0.5 + rough * 0.11 + grain * 0.14,
        "0b1423 122035 1a293a 273348 354057 425067 586980"
        if dark
        else "0e1e2b 172a34 25383c 364643 495649 63654b 827952",
    )
    color[cliff] = rock[cliff]
    del rock
    color[(drop < 6) & cliff] *= 1.48
    color[(abs(dist) < 3) & land] *= 1.31
    alpha = np.uint8(np.where(land | cliff, 255, 244 - np.floor(depth * 28) * 8))
    # Tile the spine of each path, then erode it back into grass at the edges.
    road = path + grain * 15 + patches * 68 + rough * 6
    track = (road < 90) & land
    color[track] = s.rgb("373344" if dark else "92764d")
    s.im = Image.fromarray(np.uint8(color))
    s.d = ImageDraw.Draw(s.im)
    del color
    for j, y in enumerate(range(0, H, 16)):
        for x in range(28 * (j % 2), W, 56):
            if (
                road[y, x] > (104 if dark else 60) and (not dark or rand(0, 4))
            ) or dist[y, x] < 16:
                continue
            u, v = x + rand(-2, 2), y + rand(-1, 1)
            c = s.tone(s.stone, U(0.81, 1.08))
            s.gem(u, v + 2, 28, 16, s.shade)
            s.gem(u, v, 27, 15, c)
            s.path(s.tone(c, 1.28), u - 24, v, u, v - 14, u + 22, v - 2)
            if rand(0, 3) == 0:
                s.path(
                    s.tone(c, 0.68),
                    u + 16,
                    v - 8,
                    u + 6,
                    v - 3,
                    u + 10,
                    v,
                    u + 2,
                    v + 6,
                )
    for i in range(145000):
        x, y = rand(0, W - 1), rand(0, H - 1)
        if not land[y, x]:
            if depth[y, x] < 0.69 and not cliff[y, x] and not i % 3:
                r = rand(2, 9)
                c = s.im.getpixel((x, y))
                s.oval(x, y, r, r // 2, s.tone(c, 0.73))
                s.oval(x - 1, y - 2, r - 1, r // 2, s.tone(c, 1.14))
            continue
        c = s.im.getpixel((x, y))
        if road[y, x] < 69 or (dark and rand(0, 3)):
            s.box(x, y, rand(1, 7), rand(1, 2), s.tone(c, U(0.62, 1.42)))
        else:
            petals = (
                pick(
                    ["fee7ac", "ef9d4b", "efe5da", "c09bd2"]
                    if not dark
                    else ["c86667", "9cd6e7"]
                )
                if rand(0, 21) == 0
                else None
            )
            for j in range(rand(2, 6)):
                u = x + rand(-7, 7)
                v = y + rand(-4, 4)
                a = u + rand(-2, 4)
                b = v - rand(2, 9)
                s.path(s.tone(c, U(0.52, 1.51)), u, v, a, b)
                if petals:
                    s.box(a, b, 3, 2, petals)
                    s.box(a, b, 1, 1, "fffddb")
    for x, y in data["shrines"] + [data["boss"], (480, 293)]:
        r = 115 if x == 480 else 246 if (x, y) == data["boss"] else 164
        size = (r * 2, int(r * 1.16))
        cut = Image.new("L", size)
        ImageDraw.Draw(cut).ellipse((0, 0, size[0] - 1, size[1] - 1), 255)
        s.im.paste(
            medallion.resize(size, Image.Resampling.NEAREST),
            (x + OX - r, y + OY - size[1] // 2),
            cut,
        )
    grid = np.uint8(land)
    grid[(~land) & (~cliff) & (dist > -39) & (drop > height + 6)] = 2
    grid[land & (dist < 10) & (np.roll(cliff, -11, axis=0))] = 0
    props = []
    shade = mask()
    light = mask()
    sh = ImageDraw.Draw(shade)
    gl = ImageDraw.Draw(light)
    occupied = []

    def add(key, x, y, scale=1.0):
        x = int(x)
        y = int(y)
        props.append((key, x, y, scale))
        if key.startswith("grass"):
            return
        occupied.append((x, y))
        x += OX
        y += OY
        sprite, dx, dy = sprites[key]
        h = -dy * scale
        tree = key.startswith("oak")
        # Shadows project away from the high light at the top left.
        ax = int(h * 0.41)
        if tree or key.startswith("pillar"):
            silhouette = sprite.getchannel("A").resize(
                (int(sprite.width * scale * 0.9), int(h * 0.38))
            )
            silhouette = silhouette.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
            silhouette = silhouette.transform(
                (silhouette.width + ax, silhouette.height),
                Image.Transform.AFFINE,
                (1, -1, 0, 0, 1, 0),
            )
            shade.paste(
                122,
                (
                    x + int(dx * scale * 0.9),
                    y,
                    x + int(dx * scale * 0.9) + silhouette.width,
                    y + silhouette.height,
                ),
                silhouette,
            )
        r = int(min(80, sprite.width * scale * 0.54))
        sh.ellipse((x - r, y - r // 4, x + r, y + r // 4), 175)
        if key.startswith(("fire", "altar")):
            gl.ellipse((x - 76, y - 49, x + 76, y + 49), 210)
        if key.startswith(("pillar", "rock", "oak")):
            a = int((23 if tree else min(39, r * 0.75)) * scale)
            grid[y - 14 : y + 14, x - a : x + a] = 0

    for x, end, y in data["bridges"]:
        bridge(x, end, y, dark)
        a, b = point((x, y))
        grid[b - 79 : b + 79, a : a + end - x] = 0
        grid[b - 58 : b + 59, a : a + end - x] = 1
        alpha[b - 78 : b + 130, a : a + end - x] = 255
        # Extend the arch reflections down into the river. They occupy the
        # refracted water layer, so crests pass across them in the game.
        span = end - x
        for row in range(94):
            v = b + 129 + row
            dx = round(3 * sin(row * 0.57) + 4 * sin(0.31 * row))
            source = s.im.crop((a, v - 2 * row - 1, a + span, v - 2 * row))
            opacity = np.where(
                alpha[v, a + dx : a + span + dx] < 255, 186 * (1 - row / 94) ** 1.4, 0
            )
            s.im.paste(source, (a + dx, v), Image.fromarray(np.uint8(opacity[None, :])))
        for u in (x + 38, end - 36):
            add(f"pillar{dark}_2", u, y - 70, 0.88)
            add(f"fire{dark}", u, y + 71)
    for x, y in data["shrines"]:
        add(f"altar{dark}", x, y)
        for sign in (-1, 1):
            add(f"pillar{dark}_1", x + sign * 142, y - 69)
            add(f"fire{dark}", x + sign * 121, y + 57)
    for x, y in data["caches"]:
        add(f"chest{dark}", x, y)
    x, y = data["exit"]
    add(f"gate{dark}", x, y)
    for sign in [-1, 1]:
        add(f"fire{dark}", x + sign * 107, y + 21)
        a, b = point((x + sign * 95, y))
        grid[b - 17 : b + 17, a - 25 : a + 25] = 0
    for x, y, k in [
        (158, 234, 1),
        (342, 122, 2),
        (660, 99, 0),
        (34, 367, 0),
        (107, 516, 2),
        (144, 700, 2),
    ]:
        add("oak" + str(k + 3 if dark and k < 2 else 8 if dark else k), x, y, 0.87)
    add(f"pillar{dark}_2", 293, 206)
    add(f"pillar{dark}_0", 264, 258)
    add(f"fire{dark}", 326, 222)
    goals = (
        data["packs"] + data["shrines"] + data["caches"] + [data["boss"], data["exit"]]
    )
    for i in range(7300):
        x, y = rand(-176, 3500), rand(-100, 2170)
        a, b = point((x, y))
        if (x < 900 and y < 555) or dist[b, a] < 21 or path[b, a] < 108:
            continue
        if any((u - x) ** 2 + (v - y) ** 2 < 105**2 for u, v in goals):
            continue
        tree = i < 1250
        # Keep the projected crowns off the roads and combat circles.
        if tree and (
            path[b - 155, a] < 158
            or any(
                abs(u - x) < 229 and -55 < y - v < 416 for u, v in goals + [(480, 293)]
            )
        ):
            continue
        clearance = 245 if tree else 113
        if any(
            abs(u - x) < clearance and abs(v - y) < clearance * 0.72
            for u, v in occupied
        ):
            continue
        if tree:
            key = "oak" + str(pick([3, 8, 4, 9] if dark else [0, 5, 1, 2, 7]))
        elif i < 2350:
            key = f"pillar{dark}_{rand(0, 2)}"
        else:
            key = f"rock{dark}_{rand(0, 4)}"
        add(key, x, y, round(U(0.64, 1.07), 2))
    for i in range(1280 if not dark else 580):
        x, y = rand(-156, 3500), rand(-92, 2110)
        if i < 6:
            x, y = rand(596, 684), rand(246, 413)
        a, b = point((x, y))
        if dist[b, a] < 15 or (i >= 6 and road[b, a] < 95):
            continue
        for j in range(rand(4, 11)):
            u = x + rand(-50, 50)
            v = y + rand(-22, 22)
            if (
                dist[v + OY, u + OX] > 1
                and (i < 6 or path[v + OY, u + OX] > 74)
                and all(
                    (u - p) ** 2 + (v - q) ** 2 > 107**2
                    for p, q in data["shrines"] + [data["boss"], (480, 293)]
                )
            ):
                add(f"grass{dark}_{rand(0, 7)}", u, v, round(U(0.71, 1.21), 2))
    # Fractured outcrops and lily pads give the river a readable surface.
    for i in range(1200):
        x = rand(140, W - 141)
        y = rand(95, H - 109)
        if alpha[y, x] >= 202 or min(drop[y, x], -dist[y, x]) < 49:
            continue
        if any(
            a + OX - 80 < x < b + OX + 80 and abs(y - j - OY) < 187
            for a, b, j in data["bridges"]
        ):
            continue
        if i % 4 == 0:
            for j in range(3):
                u = x + rand(-23, 23)
                v = y + rand(-8, 8)
                r = rand(8, 28)
                s.oval(u, v + 5, r + 6, r // 3, "16344a")
                s.poly(
                    "142735",
                    u - r,
                    v,
                    u - r * 0.5,
                    v - r * 0.82,
                    u + r * 0.6,
                    v - r * 0.64,
                    u + r,
                    v - 1,
                    u,
                    v + 5,
                )
                s.poly(
                    "344553",
                    u - r,
                    v,
                    u - r * 0.5,
                    v - r * 0.82,
                    u + r * 0.6,
                    v - r * 0.64,
                    u + 1,
                    v + 2,
                )
                s.poly(
                    "526055" if not dark else "495774",
                    u - r * 0.67,
                    v - r * 0.58,
                    u - r * 0.5,
                    v - r * 0.82,
                    u + r * 0.6,
                    v - r * 0.64,
                    u,
                    v - r * 0.33,
                )
                s.path("71a1a1", u - r * 0.56, v - r * 0.8, u + r * 0.54, v - r * 0.66)
                s.path("aeddd8", u - r, v + 1, u, v + 6, u + r, v)
                alpha[v - r : v + 4, u - r : u + r] = 255
        elif alpha[y, x] > 132 and not dark:
            for j in range(6):
                u = x + rand(-29, 29)
                v = y + rand(-13, 13)
                r = rand(4, 11)
                s.oval(u, v + 2, r, r // 2, "194641")
                s.oval(u, v, r, r // 2, pick(["54733b", "739639", "79ad5c"]))
                s.path("b2c05d", u - r + 2, v - 2, u, v - r // 2)
                if j == 2:
                    s.oval(u, v - 3, 4, 3, "ffd3c6")
                    s.box(u, v - 4, 2, 2, "ffb420")
    c = np.array(s.im, dtype="f")
    illumination = 1 + cloud * 0.43 + grain * 0.12 + patches * 0.18 + rough * 0.085
    illumination -= np.asarray(shade.filter(ImageFilter.GaussianBlur(3))) * 0.00285
    c *= illumination[:, :, None]
    c += np.asarray(light.filter(ImageFilter.GaussianBlur(44)))[:, :, None] * np.array(
        [0.59, 0.26, 0.055], dtype="f"
    )
    out = Image.fromarray(np.uint8(np.clip(c, 0, 255)))
    out.putalpha(Image.fromarray(alpha))
    out.save("art/" + ["reach", "vault"][dark] + ".png")
    cells = grid[8::16, 8::16]
    zones, _ = label(cells > 0)

    def zone(x, y):
        return zones[(y + OY) // 16, (x + OX) // 16]

    start = zone(480, 293)
    assert start
    for p in goals:
        assert zone(*p) == start, (dark, p, zone(*p), start)
    cells[zones != start] = 0
    print(len(props), "objects", np.count_nonzero(cells), "walkable cells", flush=True)
    data.update(grid=["".join(map(str, row)) for row in cells], props=props)


if __name__ == "__main__":
    atlas = make_props()
    for i, region in enumerate(REGIONS):
        landscape(i, region)
    with open("art/wilds.json", "w") as f:
        json.dump({"atlas": atlas, "regions": REGIONS}, f, separators=(",", ":"))
