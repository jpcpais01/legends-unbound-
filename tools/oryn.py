"""Oryn’s profile, pigments, ray membranes and woven tails.

Navigator and Skate share this shape. Store the star chart exactly
in the palette next to the sculpt's own metals.
"""
from math import sin, cos, pi
import numpy as np
from random import Random
from PIL import Image, ImageDraw
import atelier as a
from atelier import BRASS, INK, ART, palette

SEA=palette('1c153c 211c4a 2b2f6d 2e5189 437aa8 7ec4dc d4fefb')
DEEP=palette('120e28 171038 201b4a 372c6f 4d4a90 7571bc a8c3f6')
CELESTIAL=palette('1a1654 292974 3542a6 416bd9 389aef 59f8ff e9ffff')
MOON=palette('261934 43345a 6b5378 837898 b49bac e7d1c8 fffede')
CORAL=palette('3b1538 661342 98284b df3955 ff8760 ffd580 fff5cb')
PEARL=palette('2b1f48 423566 675786 8278b5 a5a5d4 c1e5f7 e8f8ff')
IRON=palette('19132a 241632 3d2541 5e3a58 755a67 a77d77 edc29a')


def color(pal,k):
    return np.array([list(bytes.fromhex(c)) for c in pal],np.uint8)[np.rint(k).astype(np.int32).clip(0,7)]


def silhouette(f):
    # Nose is blunt and flat. The widest section arches behind the eyes.
    t=np.clip((77.-f)/193.,0.,1.)
    tip=np.minimum(1.,np.sqrt(t*10.6))
    taper=np.minimum(1.,4.7*np.sqrt(1.-t))
    w=(8.+29.*(1.-t)**1.39+18.*np.sin(np.pi*t**.79))*tip*taper
    z=(5.+20.*(1.-t)+9.*np.sin(np.pi*t**.74))*tip*taper
    h=-8.+14.*np.sin(np.pi*(t+.016))**2-6.*t
    return w,z,h


def streamers(out):
    """The two banner-like fins carry different navigation marks.
    The ray turns on a metre of slack. Paint on the strip itself so
    the marks stay registered when the ribbon twists and straightens."""
    for side in range(2):
        ink=Image.new('RGBA',(234,27))
        d=ImageDraw.Draw(ink)
        def p(*numbers):
            return [(x,y+13) for x,y in zip(numbers[::2],numbers[1::2])]
        def path(col,w,*numbers):
            d.line(p(*numbers),fill='#'+col,width=w)
        def fill(col,*numbers):
            d.polygon(p(*numbers),fill='#'+col)
        upper=p(0,-10, 21,-9, 48,-7, 91,-5, 144,-4, 176,-3, 194,-4,
                202,-8, 209,-11, 222,-5, 233,-1)
        lower=[(x,26-y) for x,y in upper[::-1]]
        rim=upper+lower
        d.polygon(rim,fill='#'+DEEP[1])
        d.line(rim,fill='#'+INK,width=1)
        path(SEA[3],2,0,-8,43,-5,123,-3,175,-2,195,-2)
        path(DEEP[4],2,0,8,42,5,123,3,179,2,195,2)
        path(PEARL[5],1,0,-8,54,-5,82,-4,122,-4,165,-3,187,-3)
        path(CELESTIAL[4],1,0,8,46,5,87,4,125,4,169,3)
        path(CELESTIAL[4],4,0,0,199,0)
        path(CELESTIAL[5],2,0,0,201,0)
        path(CELESTIAL[6],1,0,0,201,0)
        for i in range(7):
            x=22+26*i+side*7
            t=-1 if (i+side)%2 else 1
            r=5-int(i*.461)
            fill(DEEP[1],x-8,0,x,-r,x+9,0,x,r)
            fill(CELESTIAL[4],x-7,0,x,-r+1,x+6,0,x,r-1)
            path(PEARL[6],1,x-5,0,x,-t*(r-1),x+6,0)
            path(PEARL[7],3,x-1,0,x+1,0)
            path(CELESTIAL[6],1,x-13,0,x-10,0)
        for sign in (-1,1):
            t=sign if side else -sign
            path(CELESTIAL[5],2,192,0,210,9*t,231,0)
            path(PEARL[6] if t<0 else SEA[6],1,194,0,210,8*t,231,0)
            path(CELESTIAL[3],1,197,0,210,6*t,226,0)
            path(PEARL[7],1,207,8*t,209,9*t,215,7*t)
        fill(DEEP[1],197,0,210,-6,226,0,210,6)
        fill(BRASS[3],198,0,210,-5,224,0,210,5)
        fill(BRASS[6],203,0,210,-4,220,0,210,4)
        hand=CORAL if side else CELESTIAL
        fill(hand[4],204,0,210,-3,218,0,210,3)
        path(hand[6],3,208,0,213,0)
        path(PEARL[7],1,205,0,216,0)
        path(PEARL[7],1,210,-3,210,2)
        path(BRASS[6],1,229,0,233,0)
        out.paste(ink,(4+side*242,245))



def membrane():
    """Two hand-drawn constellations, stretched over the flight muscles.
    This is the flat skin before posing. A small guard band catches the
    soft edge of the projection when the last fin turns away."""
    size=242
    out=Image.new("RGBA",(size*2,size+34))
    for j in (0,1):
        sea,deep=SEA,DEEP
        v,u=np.mgrid[0:234,0:234]/233.
        m=(u+.127*v*v+.061*np.sin(v*3.1))**1.05
        tide=np.sin(m*47.+1.1*u)
        curl=np.cos(27.*m+4.*np.sin(v*2.7))
        k=4.23-.63*u-.82*v+.46*tide+.28*curl+.74*np.cos(u*6.-v*2.)
        lit=color(SEA,k)
        def band(mask,pal,values):
            nonlocal lit
            lit=np.where(mask[...,None],color(pal,values),lit)
        trim=.248+.172*u+.035*np.sin(u*19)
        band(v>trim,DEEP,k-.37)
        band((v-trim>.021)&(v-trim<.071),CELESTIAL,k+.12)
        band((v-trim>.046)&(v-trim<.052),PEARL,k+1.94)
        band((v-trim<.162)&(v-trim>.14),SEA,k)
        band(v>.73-.133*np.cos(u*7.9),SEA,k)
        band(v>.867,CELESTIAL,k+.57)
        band(v>.924,MOON,k+1.93)
        band((v>.949)&(v<.971),DEEP,k-.14)
        band(v>.983,DEEP,2.)
        band((v>.04)&(v<.19),PEARL,k+.28)
        band(v<.085,sea,k+1.)
        band(v<.052,CELESTIAL,k+1.7)
        band(v<.019,sea,1.)
        band(v<.008,DEEP,1.)
        band((v>.019)&(v<.032),CELESTIAL,7.)
        band((v>.1)&(v<.117),PEARL,6.)
        band((v>.195)&(v<.208),sea,k-2.7)
        arc=m*9+v*.63+.071*np.sin(u*4.4)
        band((arc%1<.044)&(v>.49)&(v<.82),SEA,k+.56)
        band((arc%1>.924)&(v>.46)&(v<.86),DEEP,k-1.1)
        band((arc%1>.7)&(arc%1<.8)&(v>.65)&(v<.854),PEARL,k+.62)
        # A scale-shaped row of photophores along the wing joint.
        im=Image.fromarray(lit)
        d=ImageDraw.Draw(im)
        def q(i,v):return round(i*233),round(v*233)
        def c(h):return '#'+h
        def pin(t,y,w,h,paint):
            d.ellipse((q(t-w,y-h),q(t+w,y+h)),c(paint))
        def lens(x,y,r,shade=CELESTIAL):
            for f,pal,k in [(1.3,DEEP,1),(1.,shade,4),(.77,shade,5),(.42,shade,6)]:
                pin(x,y,f*r,f*r*1.35,pal[k])
            pin(x-.003,y-.004,.19*r,.36*r,shade[7])
        def plot(a,b,d1,e,d2,col,w):
            d.line([q(a,b),q(d1,e),q(d2[0],d2[1])],c(col),w)
        random=Random(73+j*47)
        for i in range(193):
            x=random.uniform(.04,.97)
            y=random.uniform(.28,.95)
            w=random.choice([.0011,.0017,.0021,.0029])
            pin(x,y,w,w*1.32,random.choice([PEARL[5],PEARL[6],CELESTIAL[4],CELESTIAL[5]]))
        # One wing carries a little crescent of seven stars. The other
        # echoes it as a long ocean wave, joined by hairline filaments.
        if j:chain=[(.04,.36),(.12,.45),(.19,.62),(.31,.59),(.39,.71),(.467,.58),(.6,.64),(.68,.69),(.78,.52),(.93,.68)]
        else:chain=[(.05,.4),(.14,.55),(.223,.49),(.284,.69),(.417,.72),(.49,.65),(.58,.68),(.68,.57),(.77,.54),(.87,.64)]
        d.line([q(x,y) for x,y in chain],c(DEEP[1]),4)
        d.line([q(x,y) for x,y in chain],c(SEA[5]),2)
        d.line([q(x,y) for x,y in chain],c(PEARL[5]),1)
        for i,(x,y) in enumerate(chain):
            r=.026 if i in (3,6,8) else .0141
            if (i+j)%3==0:
                for k in range(4):
                    d.line([q(x,y),q(x+r*2.27*cos(k*pi/2.),y+r*2.97*sin(k*pi/2.))],c(PEARL[6]),2)
            lens(x,y,r,BRASS if (i+j)%5==0 else CELESTIAL)
        for i in range(11):
            x=.08+.0787*i
            y=.238+.142*x+.033*sin(x*18.)
            lens(x,y,.017+.009*sin(x*8.34))
        for i in range(6):
            x=.032+i*.149
            path=[q(x+.086*t*t,.208*t) for t in (i/20. for i in range(21))]
            d.line(path,c(PEARL[4]),2)
            d.line(path,c(SEA[4]),1)
        for i in range(14):
            x=.04+i*.065
            y=.773-.08*sin(x*4.9)
            pin(x,y,.0091,.021,SEA[5])
            pin(x,y,.0041,.014,CELESTIAL[7])
        out.paste(im,(4+j*size,4))
    streamers(out)
    return out


def inlay(publish=False):
    """The animal's ink row reserves 96 empty slots. Store the exact
    star chart there, with no more samplers in the canvas shader."""
    sheet=membrane()
    raw=np.frombuffer(sheet.tobytes(),dtype='<u4')
    inks,slots=np.unique(raw,return_inverse=True)
    assert inks[0]==0 and len(inks)<=96
    assert inks[slots].tobytes()==sheet.tobytes()
    if publish:
        claim=Image.fromarray(slots.reshape(sheet.height,sheet.width).astype('uint8'))
        claim.save(ART/'starfins.png',compress_level=8)
    return inks.tobytes()


if __name__=="__main__":
    inlay(True)
