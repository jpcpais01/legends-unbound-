"""Print the three live meshes into the small pieces of fixed artwork.

All views use X along the tang, Y toward the edge and Z out of the flat.
The title page can be shown while the battle renderer is still warming.
A depth buffer, including the back of the basket, is made at build time.
"""
from functools import lru_cache
from math import cos, sin

import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter
from blades import swords, LENGTHS
from goldsmith import palette, chase


@lru_cache(maxsize=1)
def dies():
    parts=[]
    for model in swords():
        rows=np.concatenate(model.triangles)
        unique,index=np.unique(np.round(rows,6),axis=0,return_inverse=True)
        chase(unique,index)
        parts.append(unique[index].reshape(-1,3,10))
    return parts


def compass(angle, pitch, roll):
    x=np.array([cos(angle)*cos(pitch),sin(angle)*cos(pitch),sin(pitch)])
    y=np.array([-sin(angle),cos(angle),0.])
    z=np.cross(x,y)
    return np.array([x,y*cos(roll)+z*sin(roll),z*cos(roll)-y*sin(roll)])


def barycentric(tris, w, h):
    # Rasterise only the small enclosing rectangles. Give ties to the
    # last inlay; the metal directly below a roundel is still present.
    a,b,c=tris.transpose(1,2,0)
    x,y,z=a
    dx,dy,dz=b-a
    ex,ey,ez=c-a
    det=dx*ey-dy*ex
    lo=np.floor(tris[:,:,:2].min(axis=1)).astype(int)
    hi=np.ceil(tris[:,:,:2].max(axis=1)).astype(int)
    stamp=(hi-lo)
    size=stamp[:,0]*stamp[:,1]
    size[np.abs(det)<1.e-9]=0
    base=np.cumsum(size)-size
    tile=np.repeat(np.arange(len(tris)),size)
    cursor=np.arange(len(tile))-base[tile]
    X=lo[tile,0]+cursor%stamp[tile,0]
    Y=lo[tile,1]+cursor//stamp[tile,0]
    fx=X+.5-x[tile]
    fy=Y+.5-y[tile]
    u=(fx*ey[tile]-fy*ex[tile])/det[tile]
    v=(fy*dx[tile]-fx*dy[tile])/det[tile]
    live=(u>=-1.e-7)&(v>=-1.e-7)&(u+v<=1.0000001)&(X>=0)&(Y>=0)&(X<w)&(Y<h)
    zed=z[tile]+u*dz[tile]+v*ez[tile]
    key=X+Y*w
    valid=np.nonzero(live)[0]
    order=valid[np.lexsort((zed[live],key[live]))]
    last=order[np.r_[key[order[1:]]!=key[order[:-1]],True]]
    weight=np.stack([1.-u[last]-v[last],u[last],v[last]],axis=1)
    return X[last],Y[last],tile[last],weight,zed[last]


def print_die(slot, centre, vector, size, scale, fleck, line):
    """Return a shaded transparent impression and the exact point."""
    tri=dies()[slot]
    w,h=size
    vertices=(tri[:,:,:3]@vector)*scale
    vertices[:,:,:2]+=centre
    X,Y,face,blend,Z=barycentric(vertices,w,h)
    data=(tri[face]*blend[:,:,None]).sum(axis=1)
    normal=data[:,3:6]@vector
    normal/=np.maximum(1e-8,np.linalg.norm(normal,axis=1))[:,None]
    normal*=np.where(normal[:,2:]<.0,-1.,1.)
    # Three broad values on the flats. Reserve white for the thin
    # lip facing the sky and a moving glint that follows the fuller.
    left=np.maximum(0,normal@[-.63,-.69,.359])
    lamp=np.maximum(0,normal@[.389,-.58,.73])
    sheen=normal@[-.3,-.245,.922]
    light=.153+.313*left+.21*lamp+.117*(1.-normal[:,2])**2
    light+=.185*np.exp(-((sheen-.83)*23.)**2)
    light+=data[:,8]+.135*np.maximum(.0,normal@[.812,.41,.38])
    spec=np.exp(-((data[:,0]-fleck)/7.47)**2)
    light+=spec*.267
    shade=np.clip(np.floor(light*8.),0,7).astype(int)
    ramps=np.frombuffer(palette(),dtype=np.uint8).reshape(-1,32,8,4)
    paint=np.rint(data[:,7]).astype(int)
    colors=ramps[0,paint,shade,:3].astype(float)
    colors+=np.array([.94,1.,1.])*spec[:,None]*47.
    colors+=np.array([1.,.51,.1])*np.maximum(.0,normal@[.582,.8,.126])[:,None]*24.
    # Ink only the recessed side of overlaps, as on the field. Outline
    # weight is independent of the actual width of the blade.
    depth=np.full((h,w),-1000.)
    depth[Y,X]=Z
    wall=maximum_filter(depth,size=3)[Y,X]-Z
    groove=np.clip((wall-1.42*scale)/(4.1*scale),.0,.69)
    colors*=1.-groove[:,None]
    out=np.zeros((h,w,4),dtype=np.uint8)
    out[maximum_filter(depth,size=2*line+1)>-999]=(9,7,26,255)
    out[Y,X,:3]=np.uint8(np.clip(colors+.5,0,255))
    out[Y,X,3]=255
    return Image.fromarray(out),tuple(np.asarray(centre)+vector[0,:2]*(scale*LENGTHS[slot]))


def seal(slot,s):
    view=compass([-.773,-.846,-.831][slot],[-.131,-.167,-.163][slot],[-.34,.234,-.263][slot])
    scale=[1.046,.979,.997][slot]*s
    grip=np.array([60.,60.])*s-view[0,:2]*[29.,31.,27.][slot]*scale
    return print_die(slot,grip,view,(s*120,s*120),scale,[38.,57.,48.][slot],max(1,s))[0]
