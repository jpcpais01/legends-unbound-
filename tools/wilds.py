"""Projected terrain, depth and navigation fields, plus the moving scenery atlas."""

import json
import random as R
from math import sin

import ancients
import numpy as np
import sanctuary as s
from cathedral import Cathedral
import weathering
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


def make_props():
    s.palette(False)
    R.seed(366)
    for i in range(10):
        begin()
        ancients.oak(i)
        save(f"oak{i}")
    for dark in [0, 1]:
        s.palette(bool(dark))
        masonry = Cathedral(dark)
        x, y = 210, 400
        for i in range(8):
            begin()
            greens = (
                "0d162a 172c41 244156 38667a 5a8996 97bdc0"
                if dark
                else [
                    "112327 1f352e 365038 546a38 93924a c9b364",
                    "1d2921 413d23 705828 9c6d29 c89e43 ffda87",
                    "0e2429 1c4138 30543f 437353 72924c b8ba74",
                ][i % 3]
            ).split()
            for j in range(55):
                u = rand(-23, 23)
                h = rand(12, 32) * (1 - 0.32 * abs(u) / 23)
                # Groups of shoots share a heel. The gaps, low runners and
                # tall spikes move together, with an irregular soil line.
                jitter = rand(-3, 2)
                dx = U(-4, 8)
                k = rand(0, 2)
                if dark:
                    # In the vault the roots follow the east paving joint.
                    heel = round(u / 10) * 4
                    a = x + heel + jitter * .47
                    b = y - heel * .625 + jitter * .36
                    h *= .63 + .12 * sin(i * 3.2 + heel)
                    dx += u * .22
                else:
                    heel = round(u / 9) * 8
                    a = x + heel + jitter * 1.24
                    b = y + sin(i + heel * .34) * 3.3 + jitter * .73 - abs(heel) * .17
                    h *= .86 + .15 * sin(heel * .75 + i)
                    dx += u * .43
                # Shorter blades on the flanks, with a few bright tips.
                if j % 3 == 1:
                    h *= .55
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
                if i % 3 == 1 and j % 9 == 0:
                    s.path(greens[5], a + dx, b - h, a + dx + 2, b - h - 5, w=2)
                if i % 4 == 2 and j % 6 == 0:
                    s.oval(
                        a + dx,
                        b - h,
                        2,
                        1,
                        pick(
                            ["ffedc9", "9f1f22", "efa23c"]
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
            masonry.ruin(x, y, i)
            masonry.weather()
            save(f"pillar{dark}_{i}")
        begin()
        s.brazier(x, y)
        for side in (-1, 1):
            masonry.finial(x + side * 16, y - 20, 4, 26)
        masonry.jewel_cut(x, y - 14, 3)
        save(f"fire{dark}")
        for key, draw in [
            ("watchman", masonry.watchman),
            ("gate", masonry.gate),
            ("bars", masonry.portcullis),
            ("altar", masonry.altar),
            ("chest", masonry.chest),
        ]:
            begin()
            draw(x, y)
            masonry.weather()
            save(f"{key}{dark}")
    table = {}
    atlas = Image.new("RGBA", (1920, 2048))
    x0 = y0 = h = 2
    for key, (img, dx, dy) in sorted(
        sprites.items(), key=lambda item: -item[1][0].height
    ):
        # Mesh props only need the original silhouette bounds for culling
        # and ground contact. Do not upload a second copy of their art.
        if not key.startswith(("grass", "bars")):
            table[key] = [0, 0, *img.size, dx, dy]
            continue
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
        "bridges": [(906, 1206, 325), (1340, 1640, 1680), (2124, 2448, 1050)],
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
            (926, 1246, 302),
            (646, 902, 918),
            (1018, 1308, 1617),
            (1622, 1942, 987),
            (1940, 2530, 1611),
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


def bank_depth(land):
    # Cast parallel rays down the screen, retaining the closest overhang.
    # A southward step of one plan pixel descends 1.2578125 on screen.
    yy = np.arange(H,dtype=np.int16)[:,None]
    xx = np.arange(W,dtype=np.int16)[None,:]
    shear = np.rint(yy*.8125).astype(np.int16)
    upright = land[yy,(xx-shear)%W]
    last = np.maximum.accumulate(np.where(upright,yy,np.int16(-400)),axis=0)
    return yy-last[yy,(xx+shear)%W]


def anchor_banks(height,bridges):
    # Match the 108-pixel foundations, then slope back down to the
    # natural shore. Height is measured along the inverse projection.
    for start,end,y in bridges:
        v,u=np.ogrid[-275:321,-128:end-start+129]
        patch=height[y+OY-275:y+OY+321,start+OX-128:end+OX+129]
        t=np.clip((281-abs(v-43))/124,0,1)*np.clip((min(end-start,480)+210-abs(2*u-end+start))/126,0,1)
        patch[:]=patch+(86-patch)*t*t*(3-2*t)


def channel(dist, grain, patches, start, end, y):
    # Fit the banks to the abutments. Blend back into the existing contours
    # upstream and downstream, leaving the river open behind the entire span.
    y += OY
    x = start + OX
    width = end - start
    area = np.s_[y - 230 : y + 251, x - 96 : x + width + 97]
    v, u = np.ogrid[-230:251, -96 : width + 97]
    bend = np.clip((abs(v) - 74) / 85, 0, 1)
    bank = 10 - 57*bend - np.minimum(u, width - u) + (12 + bend * 29) * patches[area] + 6 * grain[area]
    along = np.clip(np.minimum(v + 230, 250 - v) / 85, 0, 1)
    across = np.clip((np.minimum(u, width - u) + 96) / 72, 0, 1)
    blend = along * across
    dist[area] += (bank - dist[area]) * blend * blend * (3 - 2 * blend)


def bridge(width, dark):
    # Draw on a transparent layer so water and depth survive inside the arches.
    x, end, y = 16, width + 16, 80
    n = round(width / 150)
    s.im = Image.new("RGBA", (width + 33, 232))
    s.d = ImageDraw.Draw(s.im)
    for row in range(7):
        for u in range(x, end, 28):
            s.box(u, y + 60 + row * 10, min(28, end - u), 10,
                  s.tone(s.shade, U(0.67, 1.08)))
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
    Cathedral(dark).viaduct(x, end, y, n)
    return s.im


def crossing(start, end, y, dark, alpha):
    # The bridge is a separate model. Bake only the penumbra cast down the
    # channel. No opaque part of the arch is duplicated in the river texture.
    x,y=start+OX,y+OY
    width=end-start
    v,u=np.ogrid[-115:226,-85:width+56]
    shadow=np.clip((117-abs(v-37))/43,0,1)*np.clip(np.minimum(u+57,width+26-u)/29,0,1)
    region = np.s_[y-115:y+226,x-85:x+width+56]
    shadow*=np.where(alpha[region]<255,99,36)
    s.im.paste((7,13,28),(x-85,y-115,x+width+56,y+226),Image.fromarray(np.uint8(shadow)))
    assert np.all(alpha[y+80:y+150,x+width//2-24:x+width//2+24]<255)


def lamp_field(name, glow):
    # The final shadows pass needs every region, mesh and facade. Keep
    # emissive coverage in blue so that pass can also run independently.
    size = (W//4, H//4)
    blank = Image.new("L", size)
    lamps = glow.resize(size, Image.Resampling.BOX) if glow else blank
    Image.merge("RGB", (blank, blank, lamps)).save("art/"+name+"_light.png")


def split_joint(x, y, scale):
    """Expose dirt between slabs, with chips and hairline fractures."""
    rng = R.Random(y * W + x)
    length = round(11 * scale)
    for side in (-1, 1):
        a = x + side * length
        end = a + side * rng.randint(4, 13)
        s.path("171927", x, y, a, y, end, y + rng.choice([-1, 1]), w=4)
        if rng.randrange(3):
            bend = rng.choice([-1, 1])
            crack = [(a, y), (a + side * 4, y + bend * 4),
                     (a + side * 3, y + bend * 7), (end, y + bend * rng.randint(9, 17))]
            s.path("595c72", *((u + 1, v) for u, v in crack))
            s.path("171927", *crack)
        for _ in range(rng.randint(3, 7)):
            u, v = a + rng.randint(-7, 7), y + rng.randint(-6, 6)
            r = rng.randint(1, 3)
            s.poly("202232", u-r, v, u, v-r, u+r, v+1, u, v+2)
            s.path("58586a", u-r, v, u, v-r, u+r, v)


def landscape(dark, data):
    from scipy.ndimage import label

    s.palette(dark)
    s.pave()
    s.stone = "414554" if dark else "897e69"
    s.shade = "161826" if dark else "2c292b"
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
    for span in data["bridges"]:
        channel(dist, grain, patches, *span)
    land = dist > 0
    # Extrude ledges in projection. Low beaches at the other banks allow wading.
    height = np.int16(np.clip(68 + cloud * 74, 32, 104))
    drop = bank_depth(land)
    anchor_banks(height,data["bridges"])
    cliff = (drop <= height) & ~land
    depth = np.clip(-dist / 166 + patches * 0.13 + grain * 0.04, 0, 1)
    # Reflected sky in the current between the piers.
    for start, end, y in data["bridges"]:
        v = np.arange(-140, 271)[:, None]
        depth[y+OY-140:y+OY+271, start+OX:end+OX] *= 1 - .52 * np.exp(-((v - 146) / 68)**2)


    def ramp(v, colors):
        lut = np.array([s.rgb(c) for c in colors.split()])
        return lut[np.int32(np.clip(v, 0, 0.999) * len(lut))].astype("f")

    sea = ramp(
        depth,
        "416577 294758 213549 192c43 14233b 111d33 0e162a 0b1222 080f1c"
        if dark
        else "95b7a0 499589 317874 236263 1b5058 173c4c 143044 10263a 0a192d",
    )
    soil = ramp(
        0.55 + cloud * 0.49 + patches * 0.38 + grain * 0.24 + rough * 0.13,
        "141822 1c2030 232938 283344 303b4a 3a4756 435363 485663 545c68"
        if dark
        else "101e2b 182f30 203a33 304637 3a5036 4c5b39 69703a 867e41 a58c4c",
    )
    color = np.where(land[:, :, None], soil, sea)
    del sea, soil
    seam = noise(19)[::7].repeat(7, axis=0)[:H]
    # Vertical fracture planes and horizontal shelves under the lip of the bank.
    fissure = noise(7)[::39].repeat(39, axis=0)[:H]
    ledge = np.mod(drop + grain * 6 + patches * 14, 19)
    seam += fissure * 0.62 + (ledge < 2) * 0.24 - (ledge > 16) * 0.36
    rock = ramp(
        0.61 - drop * 0.005 + seam * 0.5 + rough * 0.11 + grain * 0.14,
        "0b1423 122035 1a293a 273348 354057 425067 586980"
        if dark
        else "0e1e2b 172a34 25383c 364643 495649 63654b 827952",
    )
    color[cliff] = rock[cliff]
    toe = (~land) & ~cliff & (drop<=height+24)
    color[toe] *= np.clip(.51+.022*(drop-height)[toe],.48,1.)[:,None]
    del rock, fissure, ledge
    color[(drop < 6) & cliff] *= 1.48
    color[(abs(dist) < 3) & land] *= 1.31
    alpha = np.uint8(np.where(land | cliff, 255, 244 - np.floor(depth * 28) * 8))
    alpha[toe & (drop<height+4+grain*5)] = 231
    # Tile the spine of each path, then erode it back into grass at the edges.
    road = path + grain * 15 + patches * 68 + rough * 6
    track = (road < 90) & land
    color[track] = s.rgb("373344" if dark else "6a563e")
    s.im = Image.fromarray(np.uint8(color))
    s.d = ImageDraw.Draw(s.im)
    del color
    # Lay flagstones on the two plan axes. Each course has a narrow
    # bevel and a darker return that catches the light on the rising road.
    for j,y in enumerate(range(20,H-20,29)):
        for x in range(34+27*(j%2),W-31,55):
            if (road[y,x]>(104 if dark else 64) and (not dark or rand(0,4))) or dist[y,x]<20:
                continue
            u,v=x-27,y-14
            c=s.tone(s.stone,U(.79,1.08))
            s.box(u,v,55,29,s.shade)
            s.poly(c,u+3,v+1,u+53,v+1,u+53,v+25,u+50,v+27,u+1,v+27,u+1,v+3)
            s.path(s.tone(c,1.37),u+1,v+25,u+1,v+3,u+4,v+1,u+49,v+1)
            s.path(s.tone(c,.73),u+5,v+27,u+50,v+27,u+53,v+25,u+53,v+5)
            if rand(0,3)==0:
                s.path(s.tone(c,.66),u+18,v,u+24,v+7,u+22,v+10,u+30,v+17)
    # Small chipped facets and fractured corners rather than solid floor diamonds.
    wear = R.Random(727 + dark)
    for i in range(67000):
        x, y = wear.randrange(W), wear.randrange(H)
        if road[y, x] > 95 or dist[y, x] < 16:
            continue
        color = s.im.getpixel((x, y))
        r = wear.randint(2, 8)
        shade = s.tone(color, wear.uniform(0.53, 0.87))
        s.path(s.tone(color, 1.25), x, y + 1, x + r, y - r * 0.46 + 1)
        s.path(shade, x, y, x + r, y - r * 0.46)
        if i % 5 == 0:
            s.poly(shade, x, y, x + r, y - r * 0.46, x + 2, y - 2)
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
                    ["daac6b", "bd5a35", "e6ce9d", "962834"]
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
    carvings = []
    for x, y in data["shrines"] + [data["boss"], (480, 293)]:
        r = 115 if x == 480 else 246 if (x, y) == data["boss"] else 164
        carvings.append((x, y, r))
        size = (r * 2, int(r * 1.91))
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
        tree = key.startswith("oak")
        r = int(min(80, sprites[key][0].width * scale * 0.54))
        if key.startswith(("pillar", "rock", "oak")):
            a = int(
                (23 if tree else 26 if key.startswith("pillar") else min(39, r * 0.75))
                * scale
            )
            grid[y - 14 : y + 14, x - a : x + a] = 0

    for x, end, y in data["bridges"]:
        crossing(x, end, y, dark, alpha)
        a, b = point((x, y))
        grid[b - 79 : b + 79, a : a + end - x] = 0
        grid[b - 58 : b + 59, a : a + end - x] = 1
        for u in (x + 7, end - 7):
            add(f"pillar{dark}_2", u, y - 70, 0.72)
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
    a, b = point((x, y))
    grid[b - 31 : b - 9, a - 174 : a + 175] = 0
    # Inlaid stone steps draw the central path up to the gate.
    for j in range(5, -1, -1):
        radius = 156 + j * 10
        v = b + j * 9
        s.poly(
            s.shade,
            a - radius,
            v - 12,
            a + radius,
            v - 12,
            a + radius,
            v - 4,
            a + radius - 26,
            v + 8,
            a - radius + 26,
            v + 8,
            a - radius,
            v - 4,
        )
        s.poly(
            s.tone(s.stone, 1.0 - j * 0.037),
            a - radius,
            v - 12,
            a + radius,
            v - 12,
            a + radius,
            v - 9,
            a + radius - 26,
            v + 3,
            a - radius + 26,
            v + 3,
            a - radius,
            v - 9,
        )
        s.path(
            s.light,
            a - radius,
            v - 9,
            a - radius + 26,
            v + 3,
            a + radius - 26,
            v + 3,
            a + radius,
            v - 9,
        )
        for side in (-1, 1):
            for i in range(3):
                u = a + side * (36 + i * 39 + j * 4)
                s.path(s.shade, u, v + 5, u, v + 3, u - side * 4, v - 5)
                s.path(s.bronze, u + 1, v + 2, u - side * 4 + 1, v - 5)
        s.gem(a, v, 17, 4, s.bronze)
        s.gem(a, v, 11, 3, s.gilt)
        s.gem(a, v, 7, 2, s.accent)
    for sign in [-1, 1]:
        add(f"fire{dark}", x + sign * 107, y + 21)
        a, b = point((x + sign * 95, y))
        grid[b - 17 : b + 17, a - 25 : a + 25] = 0
    for x, y, k in [
        (117, 271, 1),
        (355, 117, 2),
        (665, 140, 0),
        (52 if dark else -29, 377, 0),
        (72, 507, 2),
        (173, 548, 2),
    ]:
        # Step down from the tall western grove to two younger trees
        # below the arrival mosaic, leaving the knight and potion clear.
        scale = {507: .65, 548: .34}.get(y, .87)
        add("oak" + str(k + 3 if dark and k < 2 else 8 if dark else k), x, y, scale)
    add(f"pillar{dark}_2", 293, 206)
    add(f"pillar{dark}_0", 252, 294)
    add(f"fire{dark}", 364, 234)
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
            path[b - 134, a + 109] < 158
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
        z = round(U(0.64, 1.07), 2)
        # Reserve a clear apron for the arch without shifting other placements.
        gx, gy = data["exit"]
        over_span = any(
            a - (420 if tree else 215) < x < b + (160 if tree else 54)
            and 0 < y - j < (425 if tree else 315 if key.startswith("pillar") else 150)
            for a, b, j in data["bridges"]
        )
        # Keep projected columns clear of each lid and the prize above it.
        covers_cache = key.startswith("pillar") and any(
            abs(x-u+.8125*(y-v)) < 100 and 0 < .75*(y-v)-.625*(x-u) < 280*z+45
            for u, v in data["caches"]
        )
        if over_span or covers_cache or (abs(x - gx) < 397 and -165 < y - gy < (537 if tree else 385)):
            occupied.append((x, y))
            continue
        # Projected sightlines at Fern Hollow, Lion's Rest, Glassmere
        # and Highwatch. The original spacing remains reserved for each.
        if tree and not dark:
            z = {(137, 1340): .43, (1378, 1242): .38, (1079, 1569): .58,
                 (2496, 1774): .58, (2289, 387): .58}.get((x, y), z)
        add(key, x, y, z)
    for sign in (-1, 1):
        x, y = data["exit"]
        x += sign * 283
        y += 66
        add(f"watchman{dark}", x, y)
        add(f"fire{dark}", x + sign * 88, y + 20)
        a, b = point((x, y))
        grid[b - 18 : b + 8, a - 61 : a + 62] = 0
    # Break a crowded standard before casting shadows, so the floor and
    # actors receive the same silhouette. Preserve paired bridge standards.
    standard = f"pillar{dark}_2"
    crests = [(x,y) for key,x,y,_ in props if key == standard]

    def crowded(x, y, scale):
        for left, right, mid in data["bridges"]:
            if min(abs(x-left), abs(x-right)) < 24 and abs(y-mid+80) < 14:
                return False
        for u, v in crests:
            if 0 < .75*(y-v)-.625*(x-u) < 235 and abs(x-u+.8125*(y-v)) < 71:
                return True
        height = -sprites[standard][2] * scale
        return scale > .8 and any(
            70 < .75*(y-v)-.625*(x-u) < height+20 and abs(x-u+.8125*(y-v)) < 78
            for u, v, *_ in nodes
        )

    for i, (key, x, y, scale) in enumerate(props):
        if key == standard and crowded(x, y, scale):
            key = f"pillar{dark}_0"
            props[i] = (key, x, y, scale)
        x += OX
        y += OY
        sprite, dx, dy = sprites[key]
        r = int(min(80, sprite.width * scale * 0.54))
        sh.ellipse((x - r, y - r // 4, x + r, y + r // 4), 175)
        if key.startswith(("fire", "altar")):
            gl.ellipse((x - 76, y - 49, x + 76, y + 49), 210)
    rooted = set()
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
                and not any(a - 32 < u < b + 32 and 45 < v - j < 185 for a, b, j in data["bridges"])
                and all(
                    (u - p) ** 2 + (v - q) ** 2 > 107**2
                    for p, q in data["shrines"] + [data["boss"], (480, 293)]
                )
            ):
                key = f"grass{dark}_{rand(0, 7)}"
                z = round(U(0.71, 1.21), 2)
                gx, gy = data["exit"]
                if dark:
                    # Match the 29px courses laid above, including the
                    # offset of the ground image relative to the map.
                    v = 6 + 29 * round((v + OY - 6) / 29) - OY
                    if (u, v) in rooted:
                        continue
                    if dist[v + OY, u + OX] < 21 or grid[v + OY, u + OX] != 1:
                        continue
                    if any(a-52 < u < b+52 and abs(v-j) < 121 for a,b,j in data["bridges"]):
                        continue
                if any((u-x0)**2 + (v-y0)**2 < (r+26)**2 for x0,y0,r in carvings):
                    continue
                if abs(u - gx) > 193 or abs(v - gy) > 95:
                    a0, b0 = point((u, v))
                    if dark:
                        rooted.add((u, v))
                        split_joint(a0, b0, z)
                    w = round((14 if dark else 21) * z)
                    if shade.getpixel((a0, b0)) < 82:
                        sh.ellipse((a0-w, b0-5, a0+w, b0+6), 82)
                    add(key, u, v, z)
    # Windrows of fallen copper leaves and sharp slivers of masonry at old roots.
    debris = R.Random(3661 + dark)
    for key, u, v, z in props:
        if not key.startswith(("pillar", "oak", "watchman", "gate")):
            continue
        for j in range(70):
            a = u + OX + int(debris.gauss(0, 51))
            b = v + OY + int(debris.gauss(1, 20))
            if not land[b, a]:
                continue
            w = debris.randint(3, 10)
            col = (
                debris.choice(["8e402b", "d07b37", "b23c28", "88552d"])
                if key.startswith("oak") and not dark
                else s.stone
            )
            s.path("171927", a, b, a + w, b - 2, w=3)
            s.poly(
                s.tone(col, 0.72),
                a,
                b - 1,
                a + w * 0.3,
                b - w * 0.6,
                a + w,
                b - 3,
                a + w * 0.4,
                b - 1,
            )
            s.path(
                s.tone(col, 1.3), a, b - 2, a + w * 0.3, b - w * 0.6, a + w - 1, b - 4
            )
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
    # Two houses at quiet edges of the Dawnwild. The western doorway
    # faces down the bank, while the eastern door faces Sunspire.
    if not dark:
        for key, u, v, scale in [('cider1',158,142,1.14), ('cider0',1904,402,1.18)]:
            x, y = u+OX, v+OY
            half = round(76*scale)
            w = half+9
            assert np.all(land[y-half:y+half, x-half:x+half])
            grid[y-w:y+w+1, x-w:x+w+1] = 0
            west = key == 'cider0'
            dx, dy = (-1,0) if west else (0,1)
            porch = (u+dx*(half+42), v+dy*(half+42))
            goals.append(porch)
            props[:] = [(k,a,b,z) for k,a,b,z in props
                        if not (k.startswith('grass') and ((abs(a-u)<w+12 and abs(b-v)<w+12)
                        or (a-porch[0])**2+(b-porch[1])**2<58**2))]
            props.append((key,u,v,scale))
            sh.rounded_rectangle((x-half-6,y-half-6,x+half+6,y+half+6),radius=10,fill=124)
            # Uneven stepstones lead to the lamplit sill.
            for j in range(3):
                for i in (-1,0,1):
                    a = x+dx*(half+7+j*15)+dy*(i*21+2*(j%2))
                    b = y+dy*(half+7+j*15)+dx*(i*21+2*(j%2))
                    iw, ih = (7,10) if west else (10,7)
                    s.d.rounded_rectangle((a-iw,b-ih,a+iw,b+ih),radius=2,fill='#554538')
                    s.d.rounded_rectangle((a-iw+1,b-ih+1,a+iw-1,b+ih-2),radius=2,fill=('#968573','#867564','#9e8c77')[(i-j)%3])
                    s.d.line((a-iw+2,b-ih+1,a+iw-2,b-ih+1),fill='#cdb995')
            a,b = porch[0]+OX,porch[1]+OY
            gl.ellipse((a-52,b-52,a+52,b+52),fill=70)
    weathering.footings(s.im,land,props,data["bridges"],(OX,OY),dark)
    c = np.array(s.im, dtype="f")
    illumination = 1 + cloud * 0.53 + grain * 0.12 + patches * 0.18 + rough * 0.085
    illumination -= np.asarray(shade.filter(ImageFilter.GaussianBlur(3))) * 0.00338
    c *= illumination[:, :, None]
    glow = light.filter(ImageFilter.GaussianBlur(44))
    lamp_field(["reach", "vault"][dark], glow)
    c += np.asarray(glow)[:, :, None] * np.array(
        [0.87, 0.35, 0.055], dtype="f"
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
