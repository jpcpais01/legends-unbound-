"""Hand-shaped convection, embers and heat for the bronze vessels.

Generation runs offline. Two different columns of fire share a scalar
texture, interpolated on the phone before lookup in the existing flame ink.
Each new fragment of hot gas inherits the movement at its moment of birth.
"""
from math import sin, cos, pi, tau
from random import Random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

ART=Path(__file__).resolve().parents[1]/'art'
N,W,H=32,128,128
Y=113


def hearth(seat,t):
    # Evaluate at the time the gas occupied each height, so eddies move up
    # the column, break away from the core and drift with the same wind.
    y,x=np.mgrid[:H,:W].astype('f')
    x-=W/2
    z=Y-y
    v=np.maximum(.0,z)
    shift=seat*2.7
    f=t-.033*v
    w=(7.3*np.cos(f*2+shift)+4.*np.sin(f*3+1.36)+2.4*np.sin(f*4+x*.15)+4.*seat-3.)
    gust=w*np.minimum(v*.021,1.)
    a=x-gust
    # Slow contributions shape the rising column. Short eddies split the
    # edges into tongues, leaving a broad readable center on a small screen.
    def twist(x,z):
        return (np.cos(.19*x+.12*z-3.*t+shift)
                +.68*np.sin(.22*x-.17*z+t*4.+.99)
                +.21*np.cos(x*.31+z*.5-t*6.+1.2))
    warp=twist(a,v)
    h=v+3.1*warp
    xw=a+(3.1+v*.035)*twist(a+27.,h+3.)
    islands=np.cos(xw*.2+.2*v-t*5.)
    tongues=np.zeros_like(v)
    # Main, secondary and low tongues, with the largest volume on the
    # rising side of the draft. The center comes to a moving point.
    if seat:
        jets=[(0,20,78,2.4),(-15,14,55,.0),(13,15,51,.7),(-24,10,26,2.4),(19,12,39,4.2)]
    else:
        jets=[(3,19,80,0.),(-12,15,63,3.8),(15,12,48,.5),(-19,13,35,3.5),(21,10,35,1.4)]
    jets.extend([(-26,5.1,43,.5),(28,5.4,42,.8),(-22,4.,58,.88),(19,5.,54,1.9)])
    for i,(center,width,reach,phi) in enumerate(jets):
        m=np.clip(v/reach,0.,1.4)
        head=(.84+.16*np.sin(2*t-m*1.41+phi)+.11*np.cos(4*f+2.8+phi))
        speed=np.minimum(1.,np.maximum(.0,h/(head*reach)))
        u=xw-center*(1.-speed*.52)-5.*np.sin(f*3.+phi+v*.074)
        rise=np.maximum(0.,1.-speed+.053*warp+.054*islands)
        thickness=width*(rise**1.19)+.68
        base=np.clip(1.-(u/thickness)**2,0.,1.)
        hot=(12.54*(1.-.57*speed)+.73*warp)*base**.53
        hot*=np.clip((head*reach-h)*.29,0,1.)
        tongues=np.maximum(tongues,hot)
    # Dark creases reaching into the crown. The lip is ellipsoidal and
    # sits just inside the front of the metalwork.
    air=z+6.6-.00681*x*x+np.sin(.41*x+t*2.)
    hearth=np.exp(-((x/24.)**4+(v/17.)**2))*(10.3+.39*warp)
    warm=np.maximum(np.maximum(tongues,hearth),.67*tongues+.48*hearth)
    dark=x+.46*gust+3.06*np.cos(v*.235+x*.19-3*t)
    trough=np.exp(-((dark-22.+v*.19)/5.)**2)+np.exp(-((dark+21.-v*.29)/3.35)**2)
    warm-=np.maximum(.0,trough)*np.clip(3.-abs(v-12.)*.083,.0,2.7)
    warm+=np.maximum(0.,1.45-v*.083)
    warm-=(1.47*islands+.19)*np.minimum(1.,v*.063)
    warm+=np.sin(.41*x-.51*v+6.*t)*.31+.3*np.sin(.57*x+.025*v+4.*t)
    warm=np.where((tongues<.62)&(hearth<1.),0.,warm)*np.clip(.67*air,0,1.)
    # Small rising flecks detach above the crest. Their lives wrap while
    # completely dark so there is no seam even at the loop point.
    blaze=Image.fromarray(np.uint8(np.rint(np.clip(warm,0.,13.))))
    d=ImageDraw.Draw(blaze)
    r=Random(8820+seat)
    for k in range(25):
        phase=(r.random()+t/tau*(2 if k%4==0 else 1))%1.
        fade=sin(pi*phase)
        side=1 if k%2==0 else -1
        b=r.uniform(.0,6.3)
        z=r.uniform(12.,37.)+phase*r.uniform(43.,68.)
        u=r.uniform(8.,34.)*side+(4.+5.*phase)*cos(b+phase*6.)+phase*(3.*seat-3.)
        p=(round(u+W*.5),round(Y-z))
        if blaze.getpixel(p)>=4:continue
        color=round((11 if k%3 else 13)*fade)
        lean=sin(b+phase*6.)*.92
        d.line([p,(round(p[0]-lean),round(p[1]-2.9*fade))],round(color*.68))
        d.point(p,color)
    return blaze


def build():
    source=Image.new("L",(W*2,H*N))
    for j in range(N):
        for i in range(2):
            fire=hearth(i,tau*j/N)
            x,y,r,b=fire.getbbox()
            assert min(x,y,W-r,H-b)>=1,(x,y,r,b)
            source.paste(fire,(W*i,H*j))
    source.save(ART/'hearth.png',compress_level=8)


if __name__=="__main__":build()
