"""Bake the directional shadow field after terrain, facades and relief meshes.

Red is coverage, green the highest blocker on that ray times coverage,
blue lamp irradiance. Only contact shadows are painted into the ground.
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ART = Path('art')
MAPS = ('reach', 'vault', 'sunmeads', 'aurelis', 'strand', 'rillhaven')
PLANE = np.array([[1., .8125], [-.625, .75]])
INVERSE = np.linalg.inv(PLANE)
SUN = np.array([.38, .38])
ORIGIN = np.array([-416, -336])
START = np.array([480, 293])
RAY = INVERSE @ SUN
MAX_HEIGHT = 1275.
# Same wall sections as facets.gd. Front coordinate is depth along south.
WALLS = {
    'minster': (205,-590,0), 'chapel': (94,-340,0), 'priory': (145,-408,0),
    'lantern': (50,-99,0), 'cider': (76,-76,76), 'mill': (98,-98,98),
    'beacon': (100,-200,0), 'mirror': (36,-32,32), 'lamp': (16,-16,16),
    'basin': (65,-65,65), 'skiff': (109,-27,27)
}


def meshes():
    with (ART/'relief.meshbin').open('rb') as f:
        def word():
            return int.from_bytes(f.read(4), 'little')

        for _ in range(word()):
            key = f.read(word()).decode('ascii')
            n = word()
            pos = np.frombuffer(f.read(n*8), '<f4').reshape(-1, 2)
            uv = np.frombuffer(f.read(n*8), '<f4').reshape(-1, 2)
            attr = np.frombuffer(f.read(n*4), 'u1').reshape(-1, 4)
            yield key, (pos, uv, attr)


def arrange(props, night):
    """Match Grove.arrange before projection, including the broken columns."""
    used = {}
    guards = [(x,y) for key,x,y,_ in props if key.startswith('watchman')]
    for key, x, y, z in props:
        kind = key.rstrip('0123456789_')
        if kind == 'grass':
            continue
        if kind == 'watchman' and any(v == y and u < x for u,v in guards):
            key += '_1'
        if kind == 'rock' or (kind == 'pillar' and not key.endswith('_2')):
            if kind == 'rock':
                variants = [f'rock{int(night)}_{i}' for i in range(5)]
            else:
                variants = [key] + [key+f'_{i}' for i in range(1,3 if key.endswith('_1') else 4)]
            p = PLANE @ (np.array([x,y])-START) + START
            def spacing(k):
                return min((float(np.sum((p-q)**2)) for q in used.get(k, [])), default=np.inf)
            key = max(variants, key=spacing)
            used.setdefault(key, []).append(p)
        yield key, np.array([x,y]), z


def smooth(a, b, x):
    u = np.clip((x-a)/(b-a), 0., 1.)
    return u*u*(3.-2.*u)


def tree(key, point, scale, pos, depth, kind, city):
    # Neutral wind pose in the same five profiles as actors.gdshader.
    x, y = pos.copy().T
    lift = np.maximum(-y, 0)
    needle = not key.startswith('oak')
    rise = scale*((2.45 if needle else 2.05)+.44*(1.-smooth(.48,1.,scale)))
    spread = scale*(2.18 if needle else 2.)
    foot = PLANE @ (point-START)+START
    profile = 0 if needle else round(foot @ [48,112]) % 5
    crown = smooth(34, 225 if needle else 300, lift)
    reach = smooth(22,136,lift)
    depth *= smooth(22,48,lift)
    if profile == 1:
        x *= .84-.35*crown
        y -= 28*crown
        depth *= .63
    elif profile == 2:
        y += reach*(47*np.minimum(1,abs(x)*.0053)+14*crown)
    elif profile == 3:
        x += 19*crown
        y += 65*crown
    elif profile == 4:
        x = x*(.52+.22*crown)-37*crown
        y -= reach*18
        depth *= .78
    wood = kind == 5
    if city:
        x[wood] *= (1./np.sqrt(1.+(x[wood]/39.)**2))*(1.-smooth(10,66,lift[wood]))+smooth(10,66,lift[wood])
    t = smooth(0,38 if needle else 88,lift[wood])
    x[wood] *= t+(1.-t)*(.5 if city else .62)
    y[wood] *= .58+.42*t
    # Depth is relative to the neutral silhouette. A nearer bough has
    # to be higher to arrive at the same pixel as one behind the trunk.
    floor = np.column_stack((x*spread,depth*.5*spread))
    return floor @ INVERSE.T, floor[:,1]-y*rise


def raster(field, xy, height, uv, alpha):
    """Resolve textured mesh triangles in light space with a height buffer.

    Batch by total bounding area so that large trees need no full-map scratch
    image and thousands of tiny leaves can share one vectorized raster pass.
    """
    ix = np.arange(len(xy)).reshape(-1,4)[:,[0,1,2,0,2,3]].reshape(-1,3)
    pts = xy[ix]
    lo = np.maximum(np.floor(pts.min(1)).astype(int), 0)
    hi = np.minimum(np.ceil(pts.max(1)).astype(int), field.shape[::-1])
    extent = np.maximum(0,hi-lo)
    area = extent.prod(1)
    stops = np.cumsum(area)
    p,q,r = pts.transpose(1,2,0)
    bx,by = q-p
    cx,cy = r-p
    det = bx*cy-by*cx
    inv = np.divide(1.,det,out=np.zeros_like(det),where=abs(det)>1.e-6)
    first = start = 0
    while first < len(ix):
        last = max(first+1, np.searchsorted(stops, start+240000, side='right'))
        ids = np.repeat(np.arange(first,last), area[first:last])
        start = stops[last-1]
        first = last
        if not len(ids):
            continue
        k = np.arange(-len(ids),0)+start-stops[ids]+area[ids]
        x = lo[ids,0]+k%extent[ids,0]
        y = lo[ids,1]+k//extent[ids,0]
        dx = x+.5-p[0,ids]
        dy = y+.5-p[1,ids]
        b = (dx*cy[ids]-dy*cx[ids])*inv[ids]
        c = (dy*bx[ids]-dx*by[ids])*inv[ids]
        keep = (b>=0)&(c>=0)&(b+c<=1)&(inv[ids]!=0)
        tri = ix[ids[keep]]
        weights = np.stack((1-b[keep]-c[keep],b[keep],c[keep]),axis=1)
        u,v = np.einsum('ij,ijk->ik',weights,uv[tri]).astype(int).T
        solid = alpha[v,u]>84
        h = np.einsum('ij,ij->i',weights,height[tri])
        np.maximum.at(field,(y[keep][solid],x[keep][solid]),h[solid])


def facade(field, origin, scale, section, alpha, rect):
    # Repeat the 16 x 32 subdivision from Facets.build. Rasterize the
    # projected faces rather than point samples, which leave stripes
    # across enlarged walls and gaps where a roof meets its tower.
    left, top, w, h, dx, dy = rect
    cols, rows = (w+15)//16, (h+31)//32
    grid = np.arange((cols+1)*(rows+1)).reshape(cols+1,rows+1)
    quads = (grid[:-1,:-1,None]+np.array([0,rows+1,rows+2,1])).ravel()
    x, y = np.meshgrid(np.linspace(0,w,cols+1),np.linspace(0,h,rows+1),indexing='ij')
    x, y = x.ravel()[quads], y.ravel()[quads]
    uv = np.column_stack((x+left,y+top))
    x += dx
    y += dy
    width, rear, front = WALLS[section]
    s = PLANE[0,1]
    if section in ('beacon','basin'):
        centre = (rear+front)*.5
        d = x-s*centre
        z = centre+(s*d+np.sqrt(np.maximum(0,(1+s*s)*width*width-d*d)))/(1+s*s)
    else:
        z = np.clip((x+width)/s,rear,front)
    u = x-s*z
    height = np.maximum(0.,-.625*u+.75*z-y)*scale
    floor = np.column_stack((u,z))*scale
    raster(field,origin+floor+height[:,None]*RAY,height,uv,alpha)


def bake():
    wilds = json.loads((ART/'wilds.json').read_text())
    regions, atlas = wilds['regions'], wilds['atlas']
    for name in MAPS[2:]:
        data = json.loads((ART/(name+'.json')).read_text())
        regions.append(data['region'])
        atlas.update(data['atlas'])
    library = dict(meshes())
    sheets = {name:np.asarray(Image.open(ART/(name+'.png')).getchannel('A'))
              for name in ('relief','civic','headland','rillhouses','harvest')}
    for name,region in zip(MAPS,regions):
        path = ART/(name+'_light.png')
        lamps = Image.open(path).getchannel('B')
        field = np.zeros((2688,4096),'f')
        for key,point,scale in arrange(region['props'],name=='vault'):
            section = key.rstrip('0123456789_')
            origin = point-ORIGIN
            if section in WALLS:
                sheet = ('rillhouses' if section=='cider' else 'harvest' if section=='mill'
                         else 'headland' if section in ('beacon','priory','skiff') else 'civic')
                facade(field,origin,scale,section,sheets[sheet],atlas[key])
                continue
            pos,uv,colors = library[key]
            depth = colors[:,0].astype('f')-128.
            kind = colors[:,2]>>5
            if section in ('oak','fir','cypress'):
                floor,height = tree(key,point,scale,pos,depth,kind,name=='aurelis')
            else:
                floor = np.column_stack((pos[:,0],depth))*scale
                height = -pos[:,1]*scale
            alpha = sheets['relief']
            raster(field,origin+floor+height[:,None]*RAY,height,uv*alpha.shape[::-1],alpha)

        # Filter height premultiplied by coverage. Overlapping casters
        # never compound their darkness or overwrite a higher obstruction.
        def pack(channel):
            im = Image.fromarray(np.uint8(np.clip(channel,0,255)))
            return im.filter(ImageFilter.GaussianBlur(1.35)).resize(lamps.size,Image.Resampling.BOX)
        coverage = pack((field>0)*255)
        blocker = pack(field*(255./MAX_HEIGHT))
        Image.merge('RGB',(coverage,blocker,lamps)).save(path)
        print(name, 'tallest blocker', round(float(field.max())),flush=True)


if __name__ == '__main__':
    bake()
