"""Directional relief for the individually drawn surfaces of the Spire.

The paintings have binary coverage. Pack two signed facet slopes into the
otherwise unused alpha byte. Zero stays transparent. One aligned, nearest
sample now gives the original colour, coverage and direction of the bevel.
"""
from pathlib import Path
import json

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
import dressing
from scipy.ndimage import maximum_filter

ART = Path(__file__).resolve().parents[1] / "art"
WIDTH = 1888


def plane(name):
    with Image.open(ART / ("decor_" + name + ".png")) as tex:
        paint = np.asarray(tex.convert("RGBA")).copy()
    mask = paint[:, :, 3] != 0
    assert np.all(paint[mask, 3] == 255), name
    # Warp the bevel around the outside first. Two levels inside the
    # silhouette separate small rivets from the planes of roofs and gems.
    ridge = np.minimum(8., distance_transform_edt(mask)).astype("f")
    tint = np.max(paint[:, :, :3], axis=2).astype("f") * mask
    relief = gaussian_filter(ridge, 1.02) * 1.34
    relief += gaussian_filter(tint, .93) * .022
    relief += gaussian_filter(tint, 3.4) * .039
    relief += gaussian_filter(tint, 13.7) * .047
    dy, dx = np.gradient(relief)
    k = -7. / np.sqrt(1. + dx*dx + dy*dy)
    code = np.rint(dx*k) + 7 + 15*(np.rint(dy*k) + 7)
    assert 0 <= code.min() and code.max() <= 224
    paint[:, :, 3] = np.where(mask, code + 1, 0)
    return Image.fromarray(paint)


def radiant(name, image):
    """Trace light around the emitting parts. A fifth-scale soft footprint
    lets nearby shadows stay dark and avoids a full-scene blur pass."""
    src = np.asarray(image).astype('f')
    mask = src[..., 3] > 0
    dye = src[..., :3] * mask[..., None]
    h, w = mask.shape
    scale = 5
    border = 22
    # Match the real light anchors authored on each elevation. This
    # protects grey stonework and other non-emitting highlights.
    yy, xx = np.mgrid[0:h, 0:w].astype('f')
    lamps = np.zeros((h, w), 'f')
    for u, v, color, size, gain in dressing.LIGHTS.get(name, []):
        distance = np.hypot(xx-u-w*.5, yy-v-h)
        lamps = np.maximum(lamps, np.exp(-2.*(distance/size)**2) * min(1., gain*1.41))
    # Smooth bands of pigment pick up a tight pool of light. For very
    # fine pinpricks, expand the emitting tip by a single texel first.
    high = np.max(dye, axis=2)
    radiant = (np.clip((high-126.)/130., 0., 1.)**1.8 * lamps)[..., None] * dye
    spread = .77*radiant+.23*maximum_filter(radiant, (3,3,1))
    sh, sw = (h+scale-1)//scale, (w+scale-1)//scale
    field = np.zeros((sh*scale, sw*scale, 3), 'f')
    field[:h, :w] = spread
    low = field.reshape(sh,scale,sw,scale,3).mean(axis=(1,3))
    low = np.pad(low, ((border,border),(border,border),(0,0)))
    occupied = np.zeros((sh*scale, sw*scale), 'f')
    occupied[:h, :w] = mask * np.clip(high/196., 0, 1)
    occupied = occupied.reshape(sh,scale,sw,scale).mean(axis=(1,3))
    occupied = np.pad(occupied, ((border,border),(border,border)))
    occupied = gaussian_filter(occupied, .68)
    pool = sum(gaussian_filter(low, (radius, radius, 0), mode='constant') * v
               for radius, v in [(1.3, .48), (3.4, .58), (8.3, .79)])
    gain = dict(lanternvine=1.22, tinder=1.2, trumpets=1.29,
                shroom=1.6, spill=1.5, kopje=1.45, cap=1.5, carpet=1.2,
                reactor=.47, moon=.76, choir=.77, orrery=.62, kiln=.91,
                rose=.78, candle=.9, waterlily=.78, amber=.57, flint=.56, spinel=.47)
    # Retain enamel, the tips of the gills and the lines between glass
    # panes. Light spills mostly *beside* an already bright surface.
    pool *= .72*gain.get(name, 1.)*(1.-.84*occupied[..., None])
    if name in ['shroom','spill','lanternvine','tinder','trumpets','kopje','cap','carpet']:
        pool *= [1., 1.18, .52]
    elif name in ['purple','bud','geode','moon','foxglove','perch','glasshouse']:
        pool *= [.64, .46, .97]
    elif name in ['lamp','mint','orrery','perch_tide','bells','fan','waterlily','meridian']:
        pool *= [.41, .83, 1.]
    elif name in ['kiln','choir','flint','spinel','reactor','candle','amber','perch_sun','stoker']:
        pool *= [.99, .87, .39]
    img = Image.fromarray(np.uint8(np.clip(pool, 0, 255)))
    # Trim to emitting texels, leaving a black gutter for linear sampling.
    rect = img.getbbox()
    if not rect:
        return None, None
    x,y,r,b = rect
    x=max(0,x-1)
    y=max(0,y-1)
    return img.crop((x,y,r+1,b+1)), [(x-border)*scale-w*.5, (y-border)*scale-h]


def lightmap(images):
    sheet = Image.new("RGB", (926, 2048))
    seq = {}
    boxes = {}
    for name in sorted(images):
        tex, origin = radiant(name, images[name])
        if tex is not None:
            seq[name] = tex, origin
    x,y,high = 2,2,0
    for name, (tex,origin) in sorted(seq.items(),key=lambda e:-e[1][0].height):
        w,h = tex.size
        if x+w+2>sheet.width:
            x,y,high = 2,y+high+3,0
        assert y+h+2 < sheet.height
        sheet.paste(tex,(x,y))
        boxes[name] = [x,y,w,h]+origin
        x+=w+3
        high=max(high,h)
    sheet.crop((0,0,sheet.width,y+high+2)).save(ART/"lit.png",optimize=True)
    (ART / "lit.json").write_text(json.dumps(boxes, indent=1) + "\n")


def render():
    from locks import NAME
    names = {prop[3] for prop in dressing.layout()} | {"binding", "door", "veil"}
    # Still views use the resting composites from heraldry.py. Only the
    # actual shared post and its two independent silks are needed in play.
    names.difference_update({"standard","battleflag"})
    names.update({"bandstand","wingsilk","regalia"})
    names.update(k+str(j) for k in ("voice","clapper") for j in range(3))
    names.update(k+"seal" for k in NAME[1:])
    names.update(k+side for k in NAME for side in ["west","east"])
    images = {k: plane(k) for k in sorted(names)}
    lightmap(images)
    canvas = Image.new("RGBA", (WIDTH, 4096))
    boxes = {}
    skyline = np.zeros(WIDTH, "i")
    for name in sorted(images, key=lambda n: -images[n].height):
        texture = images[name]
        w, h = texture.size
        # A low skyline leaves large contiguous blocks for future
        # building variants without privileging a particular level order.
        edges = [0] + list(np.flatnonzero(np.diff(skyline) < 0)+1)
        tops = [(int(max(skyline[x:x+w+4])), int(x)) for x in edges if x+w+4 <= WIDTH]
        y, x = min(tops)
        assert y+h+4 < canvas.height
        canvas.paste(texture, (x+2, y+2))
        boxes[name] = [x+2, y+2, w, h]
        skyline[x:x+w+4] = y+h+4
    height = int(max(skyline))
    canvas.crop((0, 0, WIDTH, height)).save(ART / "relief.png", optimize=True)
    (ART / "relief.json").write_text(json.dumps(boxes, indent=1) + "\n")
    print(len(boxes), "materials in", WIDTH, "x", height)


if __name__ == "__main__":
    render()
