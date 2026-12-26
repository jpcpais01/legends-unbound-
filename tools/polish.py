"""Light on worn stone. Burnish the trafficked faces, then paint short
broken reflections directly below the apertures, crystals and braziers.
The same sheen field is used by the moving sword and spell lights.
"""
from functools import lru_cache

from PIL import Image
import numpy as np
from scipy.ndimage import gaussian_filter
from plan import ANCHOR
from dressing import layout, BASES, ART, LIGHTS


@lru_cache(maxsize=None)
def fall(name):
    with Image.open(ART / ("decor_"+name+".png")) as tex:
        layer=np.array(tex).astype("f")
    tint=layer[..., :3]
    a=layer[..., 3]/255.
    h,w=a.shape
    yy,xx=np.mgrid[0:h, 0:w].astype("f")
    # Retain highlights from the actual source rather than a repeating
    # radial gradient. The underside of the glazed organ has many slits.
    lamps=np.zeros_like(a)
    for u,v,_,radius,gain in LIGHTS[name]:
        fx=(xx-w*.5-u)/radius
        fy=(yy-h-v)/radius
        lamps=np.maximum(lamps,np.exp(-1.75*(fx*fx+fy*fy))*min(1.25,gain*1.41))
    peaks=np.clip((tint.max(axis=2)-116.)/107.,0.,1.)**1.8
    alpha=lamps*peaks*a
    return np.uint8(np.clip(tint*alpha[...,None],0,255))


def bind(terrain,noise):
    w,h=terrain.size
    coat=Image.new("L",terrain.size)
    # The upper and lower quartiles share the same coherent grain. In
    # crevices and under vegetation it dies out almost entirely.
    large=noise(w,h,54,826)
    fine=noise(w,h,7,827)
    shade=noise(w,h,2,828)
    for y in range(0,h,128):
        span=np.s_[y:y+128,:]
        region=(0,y,w,y+128)
        crop=terrain.crop(region)
        c=np.array(crop).astype("f")
        rgb=c[:,:,:3]
        lum=rgb@np.array([.3,.55,.15],"f")
        plant=np.clip((rgb[:,:,1]-rgb[:,:,0]-6.)/13.,0.,1.)
        tooth=.44*large[span]+.38*fine[span]+.18*shade[span]
        glaze=np.clip((tooth-.38)*2.77,.0,1.)
        pores=np.clip((lum-29)/52.,0.,1.)
        strength=(.23+.77*glaze)*pores*(1.-plant*.92)*(c[:,:,3]>0)
        coat.paste(Image.fromarray(np.uint8(255*strength)),region)
        # A cool grazing light picks up short flights of steps on the
        # polished slate. Keep the centre stages quiet under the actors.
        high=np.clip((strength-.5)*2.,.0,1.)
        rgb+=high[...,None]*np.array([6,9,16],'f')
        grain=(shade[span]-.5)*4.+(fine[span]-.51)*5.
        rgb+=grain[...,None]
        terrain.paste(Image.fromarray(np.uint8(np.clip(c,0,255))),region)
    del large, fine, shade
    for i,dx,dy,k,z,flip in layout():
        if k not in LIGHTS:continue
        x=round(ANCHOR[0]+dx)
        y=round(ANCHOR[1]+dy-z*BASES.get(k,(0,0,9))[2]*.74)
        source=fall(k)
        depth=.304 if k in ('lamp','reactor','crown','brazier','moon','chapel','choir') else .226
        h0,w0=source.shape[:2]
        pw,ph=round(w0*z),max(9,round(h0*z*depth))
        reflect=Image.fromarray(source[::-1,::-1 if flip else 1])
        block=np.array(reflect.resize((pw,ph),Image.Resampling.BOX)).astype("f")
        block=gaussian_filter(block,(1.04,3.8,0))
        fog=gaussian_filter(block,(4.3,8.2,0))
        yy,xx=np.mgrid[:ph,:pw]
        # Disturb the image along narrow horizontal bands of stone.
        rng=np.random.default_rng((x*1543+y*2017) % (1<<32))
        sw=rng.uniform(-1,1,(ph,1))
        offset=np.rint((sw+.53*np.cos(yy*.34+xx*.032))*7.23).astype("i")
        wash=block[yy,np.clip(xx+offset,0,pw-1)]*.79+fog*.53
        wash*= (.64+.47*sw[...,None])
        region=(x-pw//2,y,x-pw//2+pw,y+ph)
        c=np.array(terrain.crop(region))
        mask=np.asarray(coat.crop(region)).astype("f")/255.
        power=.53 if k in ('shroom','spill','lanternvine','lamp','brazier') else .41
        c[:,:,:3]=np.uint8(np.clip(c[:,:,:3]+wash*mask[...,None]*power,0,255))
        terrain.paste(Image.fromarray(c),region)
    return coat.resize((w//4,h//4), Image.Resampling.BOX)
