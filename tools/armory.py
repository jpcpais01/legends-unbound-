"""Small solid models for the actor atlas, in width, height, depth order.

Spin about the long axis, then incline toward the camera. The complete
surface is rasterized at each orientation, including the hidden side.
"""
from math import cos, sin, tau, radians
import numpy as np
from PIL import Image, ImageFilter

ROLLS = 64
PITCH = 16
TILTS = range(-5, 6)
IRON, STEEL, GOLD, ICE, RED, AMETHYST, LEATHER, BONE = range(8)


class Model:
    def __init__(self):
        self.faces = []
        self.paint = []

    def facet(self, material, a, b, c, bias=0):
        self.faces.append((a, b, c))
        self.paint.append((material, bias))

    def strip(self, rings, material, bias=0):
        for lo, hi in zip(rings, rings[1:]):
            for i in range(len(lo)):
                self.facet(material, lo[i-1], lo[i], hi[i], bias)
                self.facet(material, hi[i], hi[i-1], lo[i-1], bias)
        for end in (rings[0], rings[-1]):
            for i in range(2, len(end)):
                self.facet(material, end[0], end[i-1], end[i], bias)

    def lathe(self, material, profile, n=10, bias=0):
        rings = [[(r*cos(tau*i/n), y, r*sin(tau*i/n)) for i in range(n)]
                 for y, r in profile]
        self.strip(rings, material, bias)

    def stone(self, material, x, y, z, w, h, d, bias=0, n=6):
        rings = [[(x+w*r*cos(tau*i/n), y+h*u, z+d*r*sin(tau*i/n)) for i in range(n)]
                 for u, r in [(-1, 0), (-.12, 1), (.32, .85), (1, 0)]]
        self.strip(rings, material, bias)

    def ridge(self, material, path, bias=0):
        # A diamond section follows the centreline. The edges converge
        # on the end point and the two bevels meet along a raised spine.
        rings = []
        for i, (x, y, z, w, d) in enumerate(path):
            a, b = path[max(0, i-1)], path[min(i+1, len(path)-1)]
            dx, dy = b[0]-a[0], b[1]-a[1]
            scale = w/max(.01, (dx*dx+dy*dy)**.5)
            rings.append([(x+dy*scale, y-dx*scale, z), (x, y, z+d),
                          (x-dy*scale, y+dx*scale, z), (x, y, z-d)])
        self.strip(rings, material, bias)

    def wings(self, material, path, bias=0, z=0):
        for side in (-1, 1):
            self.ridge(material, [(side*x, y, z, w, d) for x, y, w, d in path], bias)

    def seal(self, y, color, radius=5):
        # Different reliefs on the two faces, joined by a gilt collar.
        self.lathe(GOLD, [(y-3, 3), (y, radius), (y+3, 3)], 8)
        self.stone(GOLD, 0, y, 3.2, radius, radius+1, 2.8)
        self.stone(color, 0, y, 5.3, radius*.64, radius*.85, 2.1, 1)
        self.stone(IRON, 0, y, -3.4, radius*.85, radius, 2.6)
        for x in (-1.6, 1.6):
            self.stone(GOLD, x, y, -5.2, 1.25, 2.6, 1.3, 1)


def model(item):
    m = Model()
    k, rare = item % 6, item >= 6
    tail = -36 if k in (2, 4) else -13
    end = [13, 14, 50, 51, 60, 9][k]
    if k == 5:
        tail = -9
    m.lathe(LEATHER, [(tail, 2.25), (end, 2.25)], bias=1)
    for y in range(-8, 10, 3):
        m.lathe(GOLD if y in (-8, 7) else LEATHER,
                [(y-.65, 2.3), (y, 2.95), (y+.7, 2.3)], 8, 1)
    if k != 5:
        m.stone(GOLD, 0, tail, 0, 3.9, 4.5, 3.9)
        m.stone(RED if rare else ICE, 0, tail, 3, 2, 2.7, 1.2, 1)
    if k in (2, 3, 4):
        m.lathe(IRON if not rare else ICE, [(10, 2.55), (end, 2.15)])
        for y in [12, end-13, end-9, end-4] + ([-28, -24, -13] if tail < -20 else []):
            m.lathe(GOLD, [(y-1, 2.2), (y, 3.35), (y+1, 2.2)], 8, 1)
        # One bright rail winds round the dark stem.
        for j in range(2):
            line = []
            for t in range(16):
                a = j*tau/2+t*.22
                line.append((2.5*cos(a), 12+(end-20)*t/15, 2.5*sin(a), .62, .55))
            m.ridge(ICE if rare else GOLD, line, 1)
    if item in (0, 1, 2):
        tip = [71, 74, 84][k]
        w = [5.1, 7.4, 6.6][k]
        # Silver bevels, a dark inset, a fuller's ridge and an engraved back.
        m.ridge(STEEL, [(0, end, 0, w*.8, 1.7), (0, end+7, 0, w, 2.15),
                        (0, tip-15, 0, w*.82, 1.7), (0, tip, 0, 0, 0)], 1)
        m.wings(STEEL, [(w*.85, end, .62, .5), (w, end+7, .74, .55),
                        (w*.82, tip-15, .66, .55), (0, tip, 0, 0)], 3)
        m.ridge(IRON, [(0, end+1, 1.5, w*.54, .7), (0, tip-14, 1.3, w*.46, .6),
                       (0, tip-3, .4, 0, 0)])
        m.ridge(GOLD if k==0 else ICE, [(0, end+2, 2.32, .95, .4),
                                         (0, tip-10, 1.8, .45, .2)], 1)
        for y in range(end+10, tip-12, 9):
            if k==1:
                m.stone(ICE, 0, y, 2.45, 3.2, 4, .9, 1)
            m.wings(GOLD, [(0, y, 1, .45), (w*.67, y+4, .3, .25)], 1, -1.65)
        size = 10 if k==2 else 16
        m.wings(GOLD, [(0, end, 3.4, 3.2), (size*.74, end+2, 2.1, 1.9),
                       (size, end+8, 0, 0)], 1)
        m.seal(end, ICE, 4.9)
    elif item == 12:
        # Leaf-shaped silver with a blush enamel spine, a swept basket
        # and a five-petalled blossom in relief on both sides.
        m.ridge(STEEL, [(0,13,0,3,1.8),(-2,32,0,5,2),(0,52,0,6,2.5),(4,63,0,4,2),(9,71,0,0,0)],1)
        m.ridge(STEEL, [(-4,19,0,.8,.75),(-7,32,0,.9,.8),(-6,52,0,1,.95),(1,65,0,1,.8),(9,71,0,0,0)],3)
        m.ridge(GOLD, [(0,-11,0,1,1),(-13,-3,0,2,1.8),(-15,10,0,3,2),(0,14,0,3,2),(14,20,0,0,0)],1)
        for s in (-1,1):
            m.ridge(RED, [(0,17,s*1.7,2,1),(-2,32,s*1.9,1,1),(0,52,s*2.35,1.7,1),(6,66,s*.9,0,0)],2)
            for j in range(5):
                a=j*tau/5
                m.stone(BONE, 5*sin(a),14+5*cos(a),s*3,3.1,3.4,1.75,2)
            m.stone(RED,0,14,s*4,3.8,4,3,2)
    elif item == 13:
        # A pair of flaring bell mouths flank a tall cloister window.
        m.lathe(LEATHER, [(10,2.9),(56,3.1)], bias=1)
        for y in (13,24,35,46,51):
            m.lathe(GOLD,[(y-1,3),(y,4.4),(y+1,3)],8,1)
        for s in (-1,1):
            for material,profile in [(LEATHER,[(0,7),(9,8),(16,11),(20,13)]),
                                     (GOLD,[(12,9),(14,11),(15,10)]),
                                     (GOLD,[(18,12),(21,14),(23,13)])]:
                m.strip([[(s*x,60+r*cos(tau*j/12),r*.64*sin(tau*j/12)) for j in range(12)]
                         for x,r in profile],material,1)
            # A raised rosette also reads when the flat strikes face the viewer.
            for x,r,material in ((23.25,10,IRON),(23.55,8,ICE),(23.85,4,GOLD)):
                m.strip([[(s*u,60+r*cos(tau*j/8),r*.64*sin(tau*j/8)) for j in range(8)]
                         for u in (x-.5,x)],material,1)
            for j in range(4):
                a=tau*j/4
                m.stone(STEEL,s*24,60+7*cos(a),4.4*sin(a),.8,2,1.3,2)
            m.stone(IRON,0,60,s*5,10,14,3)
            m.stone(GOLD,0,60,s*7,8,13,2.5,1)
            m.stone(ICE,0,60,s*9,5,10,2,2,4)
        m.lathe(GOLD,[(68,3),(71,4),(74,0)],6,1)
    elif item == 6:
        m.wings(AMETHYST, [(0, 12, 3, 3), (15, 14, 3, 2), (13, 26, 0, 0)], 1)
        m.wings(IRON, [(0, 13, 4, 2.5), (7, 32, 4.4, 2), (8, 55, 3, 1.6), (0, 73, 0, 0)])
        m.wings(AMETHYST, [(1, 15, 2, 1), (10, 39, 1.6, 1), (9, 56, 1.5, 1), (0, 73, 0, 0)], 2, 1.1)
        m.wings(STEEL, [(3, 18, 1, 1), (9, 49, 1, 1), (0, 73, 0, 0)], 1, -1.4)
        for y in (28, 41, 54):
            m.stone(RED, 0, y, 0, 2.6, 4, 2.6, 2)
        m.seal(14, RED)
    elif item == 7:
        m.ridge(IRON, [(0, 12, 0, 6, 2), (0, 23, 0, 9, 3), (0, 60, 0, 6, 2), (0, 77, 0, 0, 0)])
        for y in range(20, 62, 10):
            m.wings(RED, [(4, y, 3, 2), (11, y+2, 2, 1.6), (6, y+13, 0, 0)], 1)
            m.stone(GOLD, 0, y, -2.6, 2.3, 3.8, 1.2, 1)
        m.ridge(RED, [(0, 14, 2.8, 3, 1), (0, 54, 2.6, 2, 1), (0, 73, .8, 0, 0)], 2)
        m.wings(GOLD, [(0, 13, 4, 3), (13, 18, 3, 2), (19, 9, 0, 0)], 1)
        m.seal(14, RED)
    elif item == 8:
        m.wings(STEEL, [(0, 41, 4, 3), (10, 52, 4, 2), (13, 70, 0, 0)], 1)
        m.wings(ICE, [(0, 48, 4, 3), (5, 60, 4, 2), (0, 84, 0, 0)], 2)
        m.wings(GOLD, [(0, 64, 1.6, 1), (7, 54, 1.5, 1), (12, 66, 0, 0)], 1, 2)
        m.seal(45, ICE)
    elif k == 3:
        if rare:
            m.wings(AMETHYST, [(0, 51, 5, 4), (15, 54, 6, 3), (21, 40, 4, 2), (12, 28, 0, 0)], 1)
            m.wings(STEEL, [(22, 38, 0, 0), (19, 54, 4, 2), (7, 72, 0, 0)], 1)
            m.wings(GOLD, [(0, 49, 2, 1), (15, 52, 1, 1), (20, 39, 0, 0)], 1, 3)
            m.stone(AMETHYST, 0, 68, 0, 4, 6, 4, 2)
            m.seal(51, AMETHYST, 8)
        else:
            # Flared cheeks taper from the central boss to a honed crescent.
            for s in (-1, 1):
                rings = []
                for x, low, high, d in [(0, 46, 59, 4), (13, 41, 62, 3),
                                         (18, 31, 68, 2), (22, 48, 57, .6)]:
                    rings.append([(s*x, low, 0), (s*x, low+5, d), (s*x, high-5, d),
                                  (s*x, high, 0), (s*x, high-5, -d), (s*x, low+5, -d)])
                m.strip(rings, IRON)
            m.wings(STEEL, [(18, 31, 0, 0), (22, 46, 2, 1), (22, 55, 2, 1), (18, 68, 0, 0)], 2)
            m.wings(GOLD, [(0, 54, 2, 1), (14, 58, 1.4, 1), (16, 43, 0, 0)], 1, 3.7)
            m.stone(IRON, 0, 61, 0, 4, 15, 4, 1)
            m.seal(51, RED, 6)
    elif k == 4:
        if rare:
            for j in range(10):
                a = j*tau/10
                m.ridge(ICE, [(0, 62, 0, 3, 3), (10*sin(a), 62+10*cos(a), (-1)**j*5, 4, 3),
                              (20*sin(a), 62+20*cos(a), 0, 0, 0)], 1)
            m.stone(STEEL, 0, 62, 0, 9, 10, 9)
            m.stone(ICE, 0, 62, 6, 7, 8, 6, 1)
            m.stone(AMETHYST, 0, 62, -6, 6, 7, 5, 1)
        else:
            for j in range(4):
                a = j*tau/4
                m.ridge(GOLD, [(0, 46, 0, 3, 3), (12*cos(a), 64, 12*sin(a), 2.2, 2.2),
                               (8*cos(a), 80, 8*sin(a), 0, 0)], 1)
            m.stone(AMETHYST, 0, 65, 0, 9, 13, 9, 0, 8)
            m.stone(STEEL, 0, 65, 8, 3.4, 5, 2, 1)
    else:
        for s in (-1, 1):
            m.ridge(GOLD, [(0, 5*s, 0, 3, 2), (-2, 19*s, 0, 4, 3),
                           (-13, 34*s, 0, 2, 1.6), (-18, 45*s, 0, 1, 1)], 1)
            m.ridge(STEEL, [(-3, 8*s, 0, 2, 2), (4, 20*s, 0, 2, 1.6),
                            (-12, 34*s, 0, 0, 0)], 1)
            m.stone(GOLD, -18, 45*s, 0, 2, 2, 2, 1)
            if rare:
                for j in range(3):
                    m.ridge(STEEL, [(-2, (10+5*j)*s, 0, 3, 2),
                                    (9-j, (16+6*j)*s, 1, 2, 1),
                                    (12-2*j, (27+6*j)*s, 0, 0, 0)], 1)
                m.ridge(RED, [(-14, 33*s, 0, 2, 2), (-6, 42*s, 0, 1.8, 1),
                              (-18, 45*s, 0, 0, 0)], 1)
            m.seal(19*s, RED if rare else ICE, 4)
    return m


def render(mesh, roll, pitch, ramps):
    # Rotate physical vertices and facet normals, then orthographically
    # project. Store height in unshortened units so the live pose can
    # interpolate length continuously without moving the wrist socket.
    r, p = tau*roll/ROLLS, radians(pitch*PITCH)
    turn = np.array([[cos(r), 0, sin(r)], [0, 1, 0], [-sin(r), 0, cos(r)]])
    lean = np.array([[1, 0, 0], [0, -cos(p), sin(p)], [0, sin(p), cos(p)]])
    v = np.asarray(mesh.faces) @ (lean @ turn).T
    normals = np.cross(v[:, 1]-v[:, 0], v[:, 2]-v[:, 0])
    normals *= np.sign(normals[:, 2:])/np.maximum(1.e-9, np.linalg.norm(normals, axis=1)[:, None])
    diffuse = normals @ [-.74, -.51, .49]
    shine = np.maximum(0., normals @ [-.48, -.28, .83])**12
    material, bias = np.asarray(mesh.paint).T
    shade = np.clip(np.rint(2.1 + 1.88*diffuse + 1.35*shine + .78*bias), 1, 6).astype(int)
    shade = np.where((material==LEATHER) | (material==IRON), np.minimum(4, shade), shade)
    colors = 1+material*7+shade
    # For nearly end-on views preserve cross-section thickness. Only undo
    # the foreshortening down to 60 degrees, then store a shortened sprite.
    stretch = max(.5, cos(p))
    v[:, :, 1] /= stretch
    v[:, :, :2] = 2*(v[:, :, :2]+[40, 100])+.5
    a, b, c = v.transpose(1, 0, 2)
    u, w = b-a, c-a
    det = u[:, 0]*w[:, 1]-u[:, 1]*w[:, 0]
    lo = np.ceil(v[:, :, :2].min(axis=1)).astype(int)
    dims = np.maximum(0, np.floor(v[:, :, :2].max(axis=1)).astype(int)+1-lo)
    area = np.where(abs(det)>1.e-8, dims[:, 0]*dims[:, 1], 0)
    # Rasterize all triangle bounding boxes as one vector of sample points.
    f = np.repeat(np.arange(len(v)), area)
    i = np.arange(len(f))-(np.cumsum(area)-area)[f]
    x = lo[f, 0]+i%dims[f, 0]
    y = lo[f, 1]+i//dims[f, 0]
    dx, dy = x-a[f, 0], y-a[f, 1]
    s = (dx*w[f, 1]-dy*w[f, 0])/det[f]
    t = (dy*u[f, 0]-dx*u[f, 1])/det[f]
    inside = (s>=-1.e-7) & (t>=-1.e-7) & (s+t<=1.0000001)
    z = a[f, 2]+s*u[f, 2]+t*w[f, 2]
    # The upper bits hold depth, the low byte is the winning palette entry.
    depth = np.zeros((360, 160), dtype=np.int32)
    value = np.rint((z+120)*4096).astype(np.int32)*256+colors[f]
    np.maximum.at(depth, (y[inside], x[inside]), value[inside])
    samples = (depth & 255).reshape(180, 2, 80, 2)
    # Pick a covered subsample, preserving fine ridges and isolated gems.
    pixels = samples[:, 0, :, 0].copy()
    for j, k in [(1, 1), (0, 1), (1, 0)]:
        pixels = np.where(pixels, pixels, samples[:, j, :, k])
    mask = Image.fromarray((pixels>0).astype(np.uint8))
    outline = np.asarray(mask.filter(ImageFilter.MaxFilter(3)))
    rgba = ramps[np.where(pixels, pixels, outline)]
    return Image.fromarray(rgba), [[round(-18*cos(r), 4), round((h*cos(p)+18*sin(r)*sin(p))/stretch, 4)]
                                  for h in (-45, 45)]


def palette(*ramps):
    return np.array([[0, 0, 0, 0]] + [[*bytes.fromhex(c[1:]), 255]
                    for ramp in ramps for c in ramp], dtype=np.uint8)
