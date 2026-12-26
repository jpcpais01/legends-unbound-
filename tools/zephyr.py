"""Two illuminated wakes at game scale. Each frame has a transparent lip.

The animated wake opens at the shoulder and breaks into scraps of sky.
The game stretches the long axis from the last push to the actual position
of the feet. A shortened dodge can't leave a tail through a column.
"""
import math
from random import Random

import numpy as np
from PIL import Image

import pigment

W,H,N=256,112,26
DYE=[
    '260f66 4b26be 474ef7 1486fa 04dffa 82fbff dffffe fffdd4 ffa47b fc56e3 b76eff',
    '71123f 9c2269 f63d49 ff672b f99a24 ffd877 fffd99 fffff5 8afeff 26befd f0808e'
]
LEVELS=np.array([0,8,19,32,49,71,100,132,169,210,255])
Y,X=np.mgrid[:H,:W].astype('f')
Y-=H*.5
T=(X-28.)/203.


def clamp(v):
    return np.clip(v,.0,1.)


def ease(v):
    v=clamp(v)
    return v*v*(3.-2.*v)


def frame(k,colors):
    rng=Random(13981)
    u=k/(N-1)
    lift=ease(u*5.7+.13)
    release=ease((u-.39)/.56)
    belt=np.zeros_like(Y)
    hue=np.zeros_like(Y,dtype=int)

    def dye(mask,slot):
        hue[mask>belt]=slot
        np.maximum(mask,belt,out=belt)

    def filament(y,width,intensity,slot):
        d=np.abs(Y-y)
        dye(intensity*clamp(width+.59-d),slot)

    # Offset the bands from one another like a double helix. The near
    # edge leads the light by a fraction of a turn. Sparkles detach and
    # preserve the same paths even after the body clears the stone.
    end=.64+.5*lift-.13*release
    start=-.1+.92*release
    window=ease((T-start)*2.)*(1.-ease((T-end+.34)*3.))
    travel=lift*window*(1.-release)
    tip=clamp(.17+T*1.1)
    dive=math.sin(math.pi*u*1.22)
    crest=np.sin(T*3.86+u*5.5+.81)
    root=2.7*crest-4.1*(1.-tip)*dive
    fade=np.maximum(.0,1.-np.abs(Y-root)/37.)**2
    dye(fade*travel*.62,0)
    dye(np.exp(-((Y-root)*.116)**2)*travel*.73,1)
    for i in [2,0,1]:
        a=T*(3.52+.33*i)+.85-4.9*u+2.35*i
        sine=np.sin(a)
        y=root+sine*(5.+i*5.1+14.*release)*(1.36-.98*tip)
        weight=travel*(.51+.49*(.5+.5*np.cos(a+.46)))
        luminous=weight**.67
        width=(1.68 if i==0 else .92)*luminous
        line=[4,9,2][i]
        filament(y,5.9+width,luminous*.38,line)
        filament(y,1.8+width,luminous*.79,line)
        filament(y-.69,width+.6,luminous,[5,10,3][i])
        filament(y-.89,width*.55,luminous**.69,[6,7,5][i])
    # Isolated short threads, in pairs beside the broad stream.
    for i in range(12):
        side=-1. if i%2 else 1.
        t0=rng.uniform(-.13,.53)+.28*u
        t1=t0+rng.uniform(.16,.62)
        phase=clamp((T-t0)/(t1-t0))
        w=clamp(np.sin(phase*math.pi))**.45
        y=root+side*(4.+rng.uniform(4.,24.)*(1.38-.98*tip)+19.*release)
        y+=rng.uniform(3.,7.)*np.sin(T*3.21+u*5.+i)
        filament(y,1.24*w*travel+.25,w*lift*(1.-release),[5,3,9,8,10,2][i%6])
    for i in range(59):
        moment=rng.uniform(-.05,.47)
        t=(u-moment)/rng.uniform(.32,.68)
        initial=rng.uniform(21.,194.)
        slide=rng.uniform(-24.,47.)
        side=rng.choice((-1,1))
        h=rng.uniform(.0,21.)
        velocity=rng.uniform(1.,23.)
        radius=rng.uniform(.56,1.68)
        if not .0<t<1.:continue
        pulse=math.sin(math.pi*t)
        px=initial+slide*t+22.*moment
        py=side*(h+velocity*t)+3.3*math.sin(5.3*t+i)
        dx=X-px
        dy=Y-py
        d=np.abs(dx)+np.abs(dy)
        bright=pulse*lift*(1.-ease((u-.776)/.25))
        if i%9==0:
            dye(bright*.49*np.exp(-d*d*.022),9)
            dye(bright*clamp(1.31-np.minimum(np.abs(dx),np.abs(dy))*1.18)*clamp(1.-d*.118),6)
        dye(bright*clamp(radius*pulse+.94-d),[4,10,8,7,6][i%5])
    belt*=ease((X-2.)*.13)*ease((W-2.-X)*.12)*ease((H*.5-2.-np.abs(Y))*.19)
    opacity=LEVELS[np.searchsorted(LEVELS[:-1]*.5+LEVELS[1:]*.5,belt*255.)]
    rgb=colors[hue]
    rgb[opacity==0]=0
    return np.dstack((rgb,opacity)).astype('uint8')


def build():
    atlas=Image.new("RGBA",(W*2,H*N))
    for j,set_of_inks in enumerate(DYE):
        colors=np.array([list(bytes.fromhex(c)) for c in set_of_inks.split()],dtype='uint8')
        for k in range(N):
            atlas.paste(Image.fromarray(frame(k,colors)),(W*j,k*H))
    pigment.publish(atlas,'zephyr')


if __name__=='__main__':build()
