"""Ankle-deep tidal garden above the void. All static colour and submerged
masonry are baked here. Only the wet area can receive ripples and moving
light in tidepool.gdshader. Values are world pixels around Bellwater."""
from math import sin, cos, pi, tau
from random import Random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt,gaussian_filter
from plan import ANCHOR, COURTS, ROOT

ART=ROOT/'art'
U,V,_=COURTS[6]
X=U-V+ANCHOR[0]
Y=(U+V)//2+ANCHOR[1]
LEFT,TOP=-512,-192
WIDTH,HEIGHT=1088,544

def age(a):
    return np.clip(a,0.,1.)


def strata(w,h,n,rng):
    # Coherent clusters, with a bias for horizontal reflections.
    raw=rng.random(((h+n-1)//n,(w+n*2-1)//(n*2)),dtype=np.float32)-.5
    return np.array(Image.fromarray(raw).resize((w,h),Image.Resampling.BICUBIC))


def paint(terrain):
    rng=np.random.default_rng(1083)
    x0=X+LEFT
    y0=Y+TOP
    region=(x0,y0,x0+WIDTH,y0+HEIGHT)
    bed=np.array(terrain.crop(region)).astype('f')
    y,x=np.mgrid[TOP:TOP+HEIGHT,LEFT:LEFT+WIDTH].astype('f')
    def hollow(cx,cy,w,h,slope=0):
        return w*(1.-np.hypot((x-cx)/w,(y-cy-(x-cx)*slope)/h))
    # Three lobes of a flooded cloister meet under the belvedere.
    shapes=[(-305,50,157,72,-.09),(-193,76,142,86,-.05),
            (-109,113,139,92,.16),(16,129,130,94,.12),
            (144,57,137,156,.21),(250,75,151,108,.14),
            (356,132,121,121,.15),(227,174,136,68,.08),
            (314,230,99,67,.23),(295,62,165,73,.3),
            (-150,-23,98,63,.11),(-200,13,113,67,.21)]
    depth=np.maximum.reduce([hollow(*v) for v in shapes])
    # A rill pours over the far side of the island. Its cut follows
    # the 1:2 projection of the masonry without dripping over the ramp.
    lip=461.5-.5*x
    sheet=age((y-217)/28.)*age((157-np.abs(x-357))/47.)
    river=64+np.minimum(y-219,0)*2-np.abs(x-356-9*np.sin((y-255)*.035)*age((lip-y)*.024))
    high=strata(WIDTH,HEIGHT,23,rng)
    var=strata(WIDTH,HEIGHT,8,rng)
    grain=strata(WIDTH,HEIGHT,2,rng)
    jitter=(33.*high+22.*var+10.*grain)*(1.-sheet)
    depth+=jitter
    # The inlet winds inside the stone retaining wall. A dry band
    # follows both sides of the raised coping, also at the inner corner.
    barrier=np.hypot(np.maximum(0.,357.-x),1.53*(y-.5*x+64.))-47.-high*11.
    depth=np.minimum(depth,barrier)
    depth=np.minimum(depth,hollow(5,48,489,191,.06)+np.maximum(0,x-163.)*.72+17*var)
    depth=np.maximum(depth,river)
    # Leave the steps and the central seal a little above the waterline.
    depth=np.minimum(depth,np.hypot(x,2*y)-132.+7*high)
    for dx,dy,w in [(-300,-5,104),(0,-134,106),(290,0,97)]:
        depth=np.minimum(depth,np.hypot(x-dx,(y-dy)*2.34)-w+4*high)
    # A two pixel break just under the coping is reserved for foam.
    dist=distance_transform_edt(bed[:,:,3]>0.)
    safe=np.where(sheet>.7,(lip-y)*2,(dist-14)*1.6)
    depth=np.minimum(depth,safe)
    mask=age(.5+depth*.53)*(bed[:,:,3]>0)
    ambience=np.floor((high*.63+var*.32+grain*.16)*10)*.10
    c=bed[:,:,:3]
    # Submerged pavers are displaced in small plateaus, as if seen
    # between waves. Tone falls off towards the deep seams.
    yt,xt=np.mgrid[:HEIGHT,:WIDTH]
    jac=np.round(7*var+12*grain).astype(int)
    mirror=c[(yt+jac//4).clip(0,HEIGHT-1),(xt+jac).clip(0,WIDTH-1)]
    shallows=age(1.-depth*.035)
    deep=age((depth+ambience*26.)*.011)
    blue=np.array([10.,70.,81.]) + np.maximum(-.6,ambience[:,:,None])*[20.,51.,65.]
    blue+=np.sin(2.4+high[:,:,None]*3.+.007*x[:,:,None])*[5.,4.,11.]
    blue-=deep[:,:,None]*[12.,46.,26.]
    sand=mirror*(.32+.48*shallows[:,:,None])
    aqueous=blue+sand*np.array([.78,.91,.86])
    # Thin crystalline seams and broken reflections near the outer lip.
    cut=age((11.-depth+6.*grain)*.23)*age(depth*.25)
    wake=age((6.2-depth+grain*5.)*.53)*age(depth*.8)
    shoal=age(.31+1.6*high+.7*var)
    foam=(.35+.56*var+grain*.61)*cut+wake*.75
    aqueous+=((.18+shoal)*foam)[:,:,None]*[51,81,73]
    aqueous+=(shallows**1.5*shoal)[:,:,None]*[7,22,18]
    # The deeper lip in the stone darkens only the inland side of
    # the cut. Where the quay is worn, dry paving shows through.
    aqueous*=1.-(age((8.-depth)*.125)*(1.-shoal)*.31)[:,:,None]
    # The reflected bells do not reflect the metallic outline of their
    # frame twice. Colour pools beneath each sound bow.
    for cx,cy,lamp in [(-300,16,[118,37,156]),(0,-110,[147,55,43]),(290,22,[13,132,94])]:
        l=age(1.-np.hypot((x+29*var+17*grain-cx)/54,(y-cy)/138.))
        non=np.maximum(0,(grain+.11+var*.4))
        aqueous+=(l*non)[:,:,None]*lamp
    energy=np.round((.34+.42*age(-ambience))*4.)/4.
    tongue=age((119.-np.abs(x-356))/54.)*age((y-204.)/21.)*age((127.-(lip-y))*.023)
    tide=age((18.5-(lip-y))*.09)*tongue
    aqueous+=((1.+grain+var)*tide)[:,:,None]*[48,85,81]
    wet=age((depth+23.)*.05)*(1.-mask)
    c*=1.-wet[:,:,None]*np.array([.38,.22,.11])
    # Sunken leaves collect at bends, away from the readable path.
    c[:]=c*(1.-mask[:,:,None])+aqueous*mask[:,:,None]
    bed[:,:,:3]=c
    section=Image.fromarray(np.uint8(bed.clip(0,255)))
    d=ImageDraw.Draw(section)
    R=Random(6204)
    for _ in range(5800):
        i=R.randrange(6,WIDTH-6)
        j=R.randrange(4,HEIGHT-4)
        if not -6<depth[j,i]<55 or mask[j,i]<.8:continue
        color=tuple(min(244,int(n)+R.randint(15,47)) for n in bed[j,i,:3])
        d.line((i,j,i+R.randint(1,5),j),color)
    terrain.paste(section,(x0,y0))
    field=np.stack((mask,mask*energy,mask*age((69.+depth)*.01)),axis=2)
    Image.fromarray(np.uint8(field*255.)).save(ART/"shallows.png",optimize=True)


def currents():
    # Seamless structured caustics from crossed surface normals. The
    # time-dependent phase is a pair of linearly filtered UV offsets.
    w=256
    y,x=np.mgrid[:w,:w].astype('f')*(tau/w)
    r=Random(4081)
    val=[]
    for _ in range(3):
        a,b,c=np.zeros((3,w,w),'f')
        for k in range(34):
            t=r.random()*tau
            f=r.uniform(5,11)
            u=round(cos(t)*f)
            v=round(sin(t)*f)
            wave=np.sin(u*x+v*y+r.uniform(0,tau))
            a+=wave*u*u*.00096
            b+=wave*v*v*.00096
            c+=wave*u*v*.00096
        field=np.abs((1.-2*a)*(1.-2*b)-4*c*c)
        light=(.27/(field+.095))**1.5
        val.append(gaussian_filter((light.clip(0,1.)),.82,mode="wrap"))
    Image.fromarray(np.uint8(np.dstack(val)*255)).save(ART/"sunlace.png")


def cascade():
    # A narrowing ribbon falls into a fine cold spray. R = bulk flow,
    # G = specular trail density, B = turbulent mist off the lower edge.
    h,w=412,180
    rng=np.random.default_rng(117)
    y,x=np.mgrid[:h,:w].astype('f')
    depth=y-44+.50*(x-90)
    t=age(depth/310.)
    cloud=strata(w,h,12,rng)
    raw=rng.random((64,82),dtype='f')
    skein=np.array(Image.fromarray(raw).resize((w,h),Image.Resampling.BICUBIC))
    threads=rng.random((1,w),dtype='f')
    shift=np.rint(3*cloud+2*np.sin(t*7+x*.012)).astype(int)
    strands=threads[0,(x+shift).astype(int).clip(0,w-1)]
    center=90+26*t+3*np.sin(t*14)
    reach=(58-28*t)+7*cloud
    inside=age((reach-np.abs(x-center))*.51)
    mass=age(1.-t**1.36+(strands-.54)*.98*t)
    gloss=age((.75*strands+.23*skein-.4)*1.59)
    edge=age((depth+11)*.097)
    energy=edge*inside*mass*age((1-t)*3.1)
    spray=age((reach+16-np.abs(x-center))*.043)*age(depth/60)*age((1-t)*2.7)*age(.6+cloud)
    pixels=np.stack((energy,energy*gloss,spray),axis=-1)
    Image.fromarray(np.uint8(pixels*255)).save(ART/"overflow.png",optimize=True)


if __name__=="__main__":
    currents()
    cascade()

