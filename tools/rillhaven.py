"""Rillhaven, the cider road between the three arms of the River Rill."""
import json
from pathlib import Path
from random import Random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import label

from wilds import W, H, OX, OY, crossing, anchor_banks, bank_depth, lamp_field
from basilica import CHAPEL_DEPTH
from beacon import PRIORY_DEPTH
from strand import blend, blur, distance, mix, offset
import sanctuary
import weathering
import countryside
import flagstones

START = (480, 293)
BRIDGES = [(735, 1035, 1730), (1592, 1892, 300), (2530, 2854, 1680)]
PACKS = [(210, 729), (520, 1138), (1345, 1665), (1165, 792),
         (2150, 315), (2050, 1200), (3060, 1675), (2900, 1130)]
SHRINES = [(290, 1640), (2290, 1680)]
CACHES = [(675, 699), (153, 1305), (1510, 120), (2420, 1100), (3320, 1950)]
BOSS = (3090, 562)
GATE = (3090, 265)
NODES = [
    ('Cider Green', START), ('Bramble Lane', PACKS[0]), ('Orchard Cross', PACKS[1]),
    ('Shrine of Rain', SHRINES[0]), ('Willow Bridge', (885, 1730)),
    ('The Granary', PACKS[2]), ('Foxglove Hill', (1510, 1220)),
    ('Bellfoundry', PACKS[3]), ('Copper Steps', (1340, 300)),
    ('Chime Bridge', (1742, 300)), ('High Pasture', PACKS[4]),
    ('The Long Acre', (2410, 747)), ('Reed Market', PACKS[5]),
    ('Shrine of Springs', SHRINES[1]), ('Abbey Bridge', (2692, 1680)),
    ('The Cloister', PACKS[6]), ('Water Abbey', PACKS[7]),
    ('Chapter Court', BOSS), ('Dawn Gate', GATE),
    ('Redapple Row', CACHES[0]), ('Badger Bank', CACHES[1]),
    ('The Belfry', CACHES[2]), ('Heron Pool', CACHES[3]), ('Monks’ Landing', CACHES[4])]
LINKS = [(i, i+1, 62) for i in range(18)] + [(i, j, 32) for i, j in
         [(1, 19), (2, 20), (8, 21), (12, 22), (15, 23)]]

# East and west limits of the four shelves at each bend. A narrow reach
# above a crossing opens out into a pool below it.
SHELVES = [
    [(0, 115, 800), (320, 72, 651), (750, -105, 824), (1210, -35, 735),
     (1580, 10, 657), (1730, 44, 735), (2100, 168, 590)],
    [(0, 990, 1682), (300, 1030, 1592), (750, 944, 1490), (1110, 1130, 1745),
     (1510, 902, 1600), (1730, 1035, 1597), (2100, 1110, 1460)],
    [(0, 1940, 2380), (300, 1892, 2420), (735, 1990, 2600),
     (1190, 1820, 2550), (1680, 2000, 2530), (2100, 2080, 2480)],
    [(0, 2710, 3440), (575, 2710, 3635), (870, 2670, 3640),
     (1160, 2660, 3620), (1510, 2745, 3630), (1680, 2854, 3550), (1990, 3040, 3495)]]
SAMPLE = np.s_[8::16, 8::16]


def geography():
    from scipy.interpolate import PchipInterpolator
    rng = np.random.default_rng(1160)
    y, x = np.ogrid[-OY:H-OY, -OX:W-OX]
    x, y = x.astype('f'), y.astype('f')
    edge = np.full((H, W), -W, 'f')
    for shelf in SHELVES:
        v, a, b = np.array(shelf).T
        def curve(bank):
            return PchipInterpolator(v, bank)(np.clip(y, v[0], v[-1])).astype('f')
        side = np.minimum(x-curve(a), curve(b)-x)
        end = np.minimum(y+135, 2160-y)
        edge = np.maximum(edge, np.minimum(np.minimum(side, end), (side+end-142)*.71))
    edge += blur(rng, 102)*94 + blur(rng, 33)*37 + blur(rng, 9)*13 + blur(rng, 3)*4
    for a, b, v in BRIDGES:
        bank = np.maximum(a-x, x-b)
        snap = blend((230-abs(v-y))/98)*blend((175-bank)/130)
        edge += (bank-edge)*snap
    return edge


def lanes():
    from strand import spline
    route = Image.new('L', (W, H))
    pen = ImageDraw.Draw(route)
    # Parallel wheel ruts continue straight across the abutments.
    path = [START, (425, 480), PACKS[0], (345, 932), PACKS[1], (440, 1385),
            SHRINES[0], (535, 1740), (735, 1730), (885, 1730), (1035, 1730),
            (1190, 1720), PACKS[2], (1510, 1220), PACKS[3], (1195, 510),
            (1340, 300), (1592, 300), (1742, 300), (1892, 300), PACKS[4],
            (2335, 498), (2410, 747), (2240, 921), PACKS[5], SHRINES[1],
            (2530, 1680), (2692, 1680), (2854, 1680), PACKS[6], PACKS[7],
            (2960, 772), BOSS, GATE]
    pen.line(spline(path), 255, 4)
    main = distance(np.asarray(route)[::4, ::4] == 0)
    route.paste(0, (0, 0, W, H))
    for (a, b, _), bend in zip(LINKS[18:], [(400, 664), (345, 1220),
                                            (1442, 235), (2250, 1160), (3288, 1770)]):
        pen.line(spline([NODES[a][1], bend, NODES[b][1]]), 255, 5)
    spur = distance(np.asarray(route)[::4, ::4] == 0)
    return main, np.minimum(main, spur+20)


def river(edge, roll, patch, grit):
    land = edge > 0
    depth = bank_depth(land)
    height = np.int16(46 + roll*50 + patch*25 + grit*7)
    anchor_banks(height, BRIDGES)
    wall = (~land) & (depth <= height)
    water = ~(land | wall)
    shore = distance(water[::4, ::4])
    t = blend((shore + 20*patch + 13*roll)/121)
    stream = mix('ace4aa', '2db7a5', blend(3.2*t))
    stream = mix(stream, '0a4768', blend((t-.18)*1.25))
    stream *= (1+.24*roll+.13*patch+.09*grit)[..., None]
    foam = shore + 11*patch + 6*grit
    stream = mix(stream, 'faffda', .83*blend((9-foam)/7)+.42*blend((4-abs(foam-19))/3))
    alpha = np.where(water, 236-173*t, 255).astype('u1')
    # Irregular limestone strata running down to the water. Displace
    # joints along the columns of the projected cliff face.
    j, i = np.nonzero(wall)
    r, p, g = roll[j, i], patch[j, i], grit[j, i]
    d = depth[j, i]
    seam = (d + 13*r + 7*p + 2*g) % 16
    column = (i+j*.8125+11*r+3*p+g) % 36
    sun = .76 - .62*d/np.maximum(height[j, i], 1) + .43*r + .42*p + .13*g
    sun += .21*(d < 4) + .12*(seam < 3) - .21*(seam > 14) - .23*(column < 4)
    stone = mix('252337', '886557', blend(sun*1.6))
    stream[j, i] = mix(stone, 'f8cc85', blend((sun-.46)*2))
    return np.uint8(np.clip(stream, 0, 255)), alpha


def terrain(edge, main, road):
    rng = np.random.default_rng(480)
    cloud, roll, patch, grit = (blur(rng, k) for k in (208, 55, 14, 3))
    rgb, alpha = river(edge, roll, patch, grit)
    y, x = np.ogrid[-OY:H-OY, -OX:W-OX]
    x, y = x.astype('f'), y.astype('f')
    # Terraced fields following the ridges above the green riverbank.
    grain = y + 24*np.sin(x*.012) + 35*cloud + 7*roll + 2*patch
    crop = blend((edge-50)/61)*blend((road-76)/35)*blend(.48+1.6*cloud+.5*roll)
    grass = mix('285c48', 'a4b64d', blend(.43+.62*cloud+.72*roll+.34*patch+.11*grit))
    terrace = grain % 107
    wheat = mix('79973e', 'eab344', blend(.44+roll+.72*patch+.3*grit))
    wheat *= (1+.08*np.sin(grain*.48)-.32*(terrace < 7)+.15*(terrace > 103))[..., None]
    grass = mix(grass, wheat, crop)
    verge = blend((edge+12*patch+4*grit)/28)
    grass = mix(mix('f1ce88', '608342', verge), grass, verge)
    court = np.zeros_like(road)
    for (u, v), radius in [(BOSS, 242), (GATE, 182), (PACKS[3], 182), (PACKS[7], 166),
                           (START, 101), (SHRINES[0], 109), (SHRINES[1], 109)]:
        court = np.maximum(court, blend((radius+roll*23-np.hypot(x-u, y-v))/36))
    path = blend((78-road+roll*31+patch*22+grit*11)/42)
    # Worn earth extends out past the threshold on the door side.
    for building in BUILDINGS:
        if not building[0].startswith('cider'):
            continue
        i, j = offset(entrance(*building, 29))
        patch_area = np.s_[j-90:j+90, i-90:i+90]
        dy, dx = np.ogrid[-90:90, -90:90]
        yard = blend((78+patch[patch_area]*17-np.hypot(dx, dy))/39)
        path[patch_area] = np.maximum(path[patch_area], yard)
    soil = mix('c28650', 'f1cc86', blend(.49+.44*roll+.42*patch+.18*grit))
    countryside.cartway(soil, main, 26, roll, patch, grit)
    field = mix(grass, soil, path)
    del soil, grass, wheat
    # Broken limestone paving around the abbey and pilgrim courts.
    district = blend((x-2770)/145)
    paved = blend((np.maximum(court, path*(.38+.53*district))+.55*roll+.45*patch+.2*grit-.58)*3)
    field = flagstones.surface(x, y, field, paved, "rillhaven")
    field *= (1+.14*roll+.11*patch+.075*grit)[..., None]
    land = edge > 0
    rgb[land] = np.uint8(np.clip(field[land], 0, 255))
    surface = np.where(paved[SAMPLE] > .48, 'p', np.where(path[SAMPLE] > .45, 'e', '.'))
    im = Image.fromarray(rgb)
    countryside.margins(im, edge, alpha, np.maximum(path, court), patch)
    countryside.orchard(im, edge, road, court)
    return im, alpha, cloud, court, surface


def cottages():
    """Half-timbered cider houses. Vary storeys, ivy and roof patina."""
    from hamlet import Building, INK, OAK, EDGE, GOLD
    sprites = {}
    atlas = {}
    sheet = Image.new('RGBA', (1024, 540))
    for k in range(3):
        house = Building(k)
        house.masonry(76, 0, 115)
        house.course(79, 10, 10, '886456', slab=False)
        for side in range(2):
            f = house.face(side, 76)
            if side == (0 if k == 0 else 1):
                house.opening(f, 0, 5, 73, 26, True)
            else:
                for u in (-37, 37):
                    house.opening(f, u, 30, 43, 13)
            house.garden(f, 58-112*side, 106, 71)
        house.eaves(76, 110)
        house.course(81, 118, 13, OAK)
        top = 120 if k == 1 else 215
        if k != 1:
            for side in range(2):
                f = house.face(side, 76)
                house.fill(['edcf95', '977464'][side],
                           [f(-76, 118), f(76, 118), f(76, top), f(-76, top)])
                for _ in range(120):
                    u = house.rng.randint(-74, 69)
                    y = house.rng.randint(120, top-3)
                    house.stroke(['ddbb86', '85665c'][side], [f(u,y),f(u+4,y)])
                for sign in (-1, 1):
                    for left, right in [(72, 72), (72, 26), (26, 26)]:
                        for c, width in [(INK, 9), (OAK, 6), (EDGE, 2)]:
                            house.stroke(c, [f(left*sign, 118), f(right*sign, top)], width)
                house.opening(f, 0, 135, 32, 12)
                house.garden(f, 0, 132, 47)
            house.eaves(76, top)
        height = [130, 125, 150][k]
        house.roof(84, top, height)
        house.put('cider'+str(k), sprites)
    for k, (name, (sprite, dx, dy)) in enumerate(sprites.items()):
        x = 4+338*k
        assert sprite.width < 334 and sprite.height < 532
        sheet.paste(sprite, (x, 4))
        atlas[name] = [x, 4, sprite.width, sprite.height, dx, dy]
    sheet.save('art/rillhouses.png')
    return atlas, sprites


# Buildings face into the clearings. A high roof goes on the far side of
# a vista, so the hero and the approach to a chest stay in view.
BUILDINGS = [
    ('cider0', 330, 74, 1.24), ('cider1', 560, 50, 1.20),
    ('cider2', 235, 335, 1.24), ('cider1', 615, 920, 1.18),
    ('cider2', 1265, 1440, 1.28), ('cider0', 1285, 1200, 1.18),
    ('lantern1', 1386, 704, 1.36), ('lantern1', 1224, 107, 1.38),
    ('cider0', 2200, 710, 1.24), ('cider1', 2312, 1378, 1.20),
    ('chapel', 3415, 820, 1.12), ('priory', 3320, 1540, 1.51),
    ('lantern1', 2815, 485, 1.36)]
FOOT = {'chapel': (118, -CHAPEL_DEPTH, 0), 'lantern': (55, -110, 0),
        'priory': (160, -PRIORY_DEPTH, 0), 'cider': (76, -76, 76)}


def entrance(key, u, v, z, step=0):
    if key == 'cider0':
        return u-round(76*z)-step, v
    if key.startswith('cider'):
        return u, v+round(76*z)+step
    return u, v+step


def layout(edge, road, court, surface):
    props = []
    rng = Random(9544)
    ri, pick, ru = rng.randint, rng.choice, rng.uniform
    y, x = np.ogrid[8-OY:H-OY:16, 8-OX:W-OX:16]
    cells = edge[SAMPLE] > 15
    keep = [(*p, 163) for p in PACKS] + [(*p, 91) for p in CACHES+SHRINES+[START, GATE]]
    keep.append((*BOSS, 220))
    doors = [entrance(*building) for building in BUILDINGS]
    sightlines = doors + [(BOSS[0]+dx, BOSS[1]) for dx in (-185, 0, 185)]

    def prop(key, u, v, z=1., radius=0):
        props.append((key, u, v, round(z, 3)))
        if radius:
            cells[(x-u)**2+(y-v)**2 < radius**2] = False
            keep.append((u, v, radius+13))

    for a, b, v in BRIDGES:
        deck = (x >= a-32) & (x <= b+32) & (abs(y-v) <= 54)
        cells[deck] = True
        surface[deck] = 'p'
        for u in (a-27, b+27):
            prop('pillar0_2', u, v-91, .78, 26)
            prop('fire0', u, v+90, .95, 17)
    for p in SHRINES:
        prop('altar0', *p)
    for p in CACHES:
        prop('chest0', *p)
    prop('gate0', *GATE)
    cells[(abs(x-GATE[0]) < 198) & (y < GATE[1]-12)] = False
    for sign in (-1, 1):
        prop('watchman0', GATE[0]+221*sign, 330, .93, 52)
        prop('fire0', GATE[0]+132*sign, 347, 1., 18)
        prop('pillar0_0', 1165+182*sign, 774, .8, 28)
        prop('fire0', 1165+147*sign, 729, .92, 18)
    for key, u, v, z in BUILDINGS:
        w, a, b = [round(s*z) for s in FOOT[key.rstrip('012')]]
        prop(key, u, v, z)
        i, j = offset((u, v))
        assert edge[j+a:j+b, i-w:i+w].min() > 0, (key, u, v)
        keep.append((*entrance(key, u, v, z, 45), 52))
        keep.append((u, v+(a+b)//2, max(w, (b-a)//2)+15))
        cells[(abs(x-u) < w+9) & (y > v+a-9) & (y < v+b+9)] = False
    for i, (u, v) in enumerate([(845, 412), (938, 1207), (1650, 824),
                                (1724, 1505), (2600, 443), (2670, 1930)]):
        prop('skiff2' if i % 2 else 'skiff', u, v, .77)
    # The trees on the west bank are planted in pairs along the old
    # orchard rows. Further uphill, tall cypresses replace the squat apples.
    rows = [(u+ri(-7, 7), v+ri(-7, 7)) for v in range(33, 2025, 149)
            for u in range(30, 780, 156)]
    # Keep grass out of the full planting footprint even on young or
    # thinned rows, so local pruning never shifts the other meadows.
    grass_cells = cells.copy()
    for n in range(4400):
        orchard = n < len(rows)
        u, v = rows[n] if orchard else (ri(-80, 3520), ri(-80, 2080))
        i, j = offset((u, v))
        if edge[j, i] < 29 or road[j, i] < 103 or court[j, i] > .25:
            continue
        if any(a-130 < u < b+130 and abs(v-h) < 169 for a, b, h in BRIDGES):
            continue
        key = 'oak'+str(ri(0, 4))
        z, radius = ru(.46, .6), 53
        if not orchard:
            key = pick(['cypress', 'cypress2', 'oak6', 'oak5', 'rock0_1', 'rock0_3'])
            z = ru(.78, 1.24) if key.startswith('cypress') else ru(.6, .89)
            radius = round((95 if key.startswith('oak') else 44)*z)
        if any((u-a)**2+(v-b)**2 < (radius+r+18)**2 for a, b, r in keep):
            continue
        # Leave a clear view of the doors beneath the full-grown crowns.
        if not key.startswith('rock') and any(
                abs(u-a+.8125*(v-b)) < radius*4+52 and 0 < .75*(v-b)-.625*(u-a) < 750*z+125
                for a, b in sightlines):
            continue
        if not key.startswith('rock') and any(
                abs(u-a+.8125*(v-b)) < radius*1.65+48 and -53 < .75*(v-b)-.625*(u-a) < 297
                for a, b in PACKS+CACHES+SHRINES+[START, BOSS, GATE]):
            continue
        # Willow Bridge and the western shrine sit behind the orchard
        # in projection. Leave gaps here, preserving the row spacing.
        grass_cells[(x-u)**2+(y-v)**2 < round(radius*.56)**2] = False
        if (u, v) in [(636, 1922), (37, 1665), (495, 1973)]:
            keep.append((u, v, radius))
            continue
        growth = {(28, 1083): .43, (186, 1069): .38, (183, 1516): .38,
                  (1276, 2053): .38, (1418, 1954): .49, (2381, 1969): .58,
                  (1430, 465): .48, (2257, 1984): .58}.get((u, v), z)
        prop(key, u, v, growth, round(radius*.56*growth/z))
        keep[-1] = (u, v, radius)
    for _ in range(2120):
        u, v = ri(-121, 3520), ri(-81, 2140)
        kind = pick([0, 1, 1, 2, 3, 5, 7])
        for n in range(ri(3, 8)):
            a, b = u+ri(-59, 59), v+ri(-33, 33)
            i, j = offset((a, b))
            if edge[j, i] < 9 or road[j, i] < 73 or court[j, i] > .15:
                continue
            if surface[j//16, i//16] == 'e':
                continue
            if any((a-c)**2+(b-d)**2 < 125**2 for c, d in PACKS):
                continue
            if not grass_cells[j//16, i//16]:
                continue
            prop('grass0_'+str(kind if ri(0, 2) else ri(0, 7)), a, b, ru(.65, 1.08))

    zones, _ = label(cells)
    def zone(p):
        i, j = offset(p)
        return zones[j//16, i//16]
    main = zone(START)
    for name, p in NODES:
        assert zone(p) == main and main, (name, p)
    for building in BUILDINGS:
        for step in (24, 64):
            assert zone(entrance(*building, step)) == main, building
    cells = zones == main
    return dict(names=[n for n, p in NODES], nodes=[p for n, p in NODES], links=LINKS,
                bridges=BRIDGES, shrines=SHRINES, caches=CACHES, packs=PACKS,
                exit=GATE, boss=BOSS, props=props,
                surface=[''.join(row) for row in np.where(cells, surface, np.where(surface == 'w', 'w', '.'))],
                grid=[''.join(map(str, row)) for row in cells.astype('u1')])


def mosaics(im):
    from math import tau, cos, sin
    pen = ImageDraw.Draw(im, 'RGBA')
    for p, r in [(SHRINES[0], 76), (SHRINES[1], 76), (PACKS[3], 117), (BOSS, 154), (START, 77)]:
        i, j = offset(p)
        def radial(k, a):
            return round(i+r*k*cos(a*tau/48)), round(j+r*k*sin(a*tau/48))
        # A bed of radial limestone keeps wheel ruts and meadow grass
        # outside the emblem. Small tesserae throw a bevel toward the rim.
        rng = Random(107*i+j)
        pen.ellipse((i-r-3,j-r-3,i+r+3,j+r+3),'#55422e98')
        for q in range(24):
            for band in range(3):
                start, end = band*.29, (band+1)*.29
                angle = 2*q+band%2
                arc = [radial(start, angle),radial(end, angle),
                       radial(end, angle+2),radial(start, angle+2)]
                pen.polygon(arc,rng.choice(['#ccb496','#d5ba95','#d4c3a6','#ceb395']),'#a68b70')
                pen.line(arc[1:3],'#eddbad')
        for a in range(48):
            pen.polygon([radial(.87, a), radial(1, a), radial(1, a+1), radial(.87, a+1)],
                        ['#255556ca', '#c07a3bc5'][a % 2], '#463636cc')
            pen.line((radial(.86, a), radial(.86, a+1)), '#ffedada9', 2)
            if a % 6:
                continue
            # Copper and green glass leaves around a central rosette.
            for sign, color in [(1, '#ad4d2cca'), (-1, '#2e6866df')]:
                pen.polygon([radial(.1, a), radial(.47, a+2*sign), radial(.84, a)],
                            color, '#493737c8')
                pen.line([radial(.1, a), radial(.84, a)], '#ffd575c6', 2)
        d = round(r*.14)
        pen.ellipse((i-d, j-d, i+d, j+d), '#835135df', '#ffde8a', 2)
        pen.ellipse((i-d+3,j-d+3,i+d-3,j+d-3),'#316764','#462f2b')
        for a in range(0,48,3):
            pen.line((radial(.93,a),radial(.99,a+.4)),'#f1d49188')
        for _ in range(r):
            u,v = radial(rng.uniform(.19,1.),rng.uniform(0,48))
            pen.line((u,v,u+2,v+1),rng.choice(['#66392862','#fbecc876']))


def finish(im, alpha, cloud, data, sprites):
    sanctuary.im = im
    for a, b, v in BRIDGES:
        crossing(a, b, v, False, alpha)
    weathering.footings(im, alpha == 255, data['props'], BRIDGES, (OX, OY), False)
    shade = Image.new('L', (W, H))
    glow = Image.new('L', (W, H))
    shadow = ImageDraw.Draw(shade)
    spots = ImageDraw.Draw(glow)
    for key, u, v, z in data['props']:
        i, j = offset((u, v))
        kind = key.rstrip('0123456789_')
        if kind == 'grass':
            shadow.ellipse((i-24*z, j-5*z, i+26*z, j+7*z), 61)
            continue
        if kind in FOOT:
            w, rear, front = FOOT[kind]
            shadow.rectangle((i-w*z, j+rear*z, i+w*z, j+front*z), 175)
            continue
        if kind == 'fire':
            spots.ellipse((i-81, j-81, i+81, j+81), 204)
        r = {'gate': 134, 'altar': 57, 'watchman': 59, 'chest': 31,
             'fire': 19, 'skiff': 95}.get(kind, 33)*z
        shadow.ellipse((i-r, j-r*.43, i+r, j+r*.45), 167)
    sm = shade.filter(ImageFilter.GaussianBlur(6))
    hot = glow.filter(ImageFilter.GaussianBlur(36))
    light = 1.016+.197*cloud-.003*np.asarray(sm, dtype='f')
    out = Image.fromarray(np.uint8(np.clip(np.asarray(im)*light[..., None], 0, 255)))
    out.putalpha(Image.fromarray(alpha))
    out.save('art/rillhaven.png')
    lamp_field("rillhaven",hot)


if __name__ == '__main__':
    from beacon import buildings
    from basilica import chapel, lantern
    atlas, sprites = cottages()
    sprites.update(buildings())
    sprites.update(chapel=chapel(), lantern1=lantern(True))
    edge = geography()
    main, road = lanes()
    im, alpha, cloud, court, surface = terrain(edge, main, road)
    surface[alpha[SAMPLE] < 255] = 'w'
    data = layout(edge, road, court, surface)
    Path('art/rillhaven.json').write_text(json.dumps(dict(atlas=atlas, region=data), separators=(',', ':')))
    mosaics(im)
    finish(im, alpha, cloud, data, sprites)
    print('Rillhaven:', len(data['props']), 'landmarks and grass clumps')
