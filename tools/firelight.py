"""An animated curtain of fire wrapped around the Cinder Warden's hammer.
Each filament keeps its length, leans into the slipstream and splits at
the crest. Horizontal and time phases both tile at the ends of the strip.
"""
from pathlib import Path
from math import sin, cos, pi, tau
from random import Random
import numpy as np
from PIL import Image,ImageDraw

ROOT=Path(__file__).resolve().parents[1]
W,H,COUNT=1440,82,21
BASE=69
PALETTE=[
    ('110b23',0),('6d1538',45),('a41a31',79),('bf1225',117),('c72a18',172),
    ('ec3415',207),('ff5711',225),('ff8129',245),('ffa73d',255),
    ('ffcd56',255),('ffdd80',255),('ffed9d',255),('fff5c3',255),('fffde7',255)
]
LUT=np.array([list(bytes.fromhex(c))+[alpha] for c,alpha in PALETTE],dtype='uint8')


def tongues(r,n):
    for i in range(n):
        pos=(i+r.random()*.9)*W/n
        angle=pos*tau/W
        reach=r.uniform(12.,52.)*(.79+.18*cos(9.*angle)+.1*sin(17.*angle))
        speed=r.randint(1,2)
        yield pos,reach,r.uniform(6.,19.),r.random()*tau,speed,r.uniform(.36,1.)


def field(j):
    frame=Image.new('L',(W,H))
    d=ImageDraw.Draw(frame)
    t=tau*j/COUNT
    y=(BASE-np.arange(H)[:,None])
    x=tau*np.arange(W)[None,:]/W
    hot=abs(y+1-1.6*np.cos(31*x+t*2)-.5*np.sin(71*x+t))
    brightness=1./(1.+((hot*.096)**1.85))
    # A pulsing, broken ribbon of light at ground level.
    bed=(13.*brightness**2.+.75*np.cos(23*x+t)+.56*np.cos(61*x-t*2)-.36)
    bed*=np.exp(-.071*np.maximum(0,hot-15))
    rising=np.zeros((H,W),dtype='f')
    for origin,h0,w,phi,speed,lean in tongues(Random(7371),166):
        v=phi+speed*t
        z=h0*(.85+.22*sin(v-1.1)+.26*sin(v*2)+.052*cos(phi-t))
        center=origin+sin(v)*3+sin(t+origin*3)*1.6
        band=round(2.6*w+17)
        left=round(center)-band
        col=np.arange(left,left+2*band)
        u=np.minimum(1.,np.maximum(.0,y/z))
        r=(1-u)**.68
        sway=u*lean*(9+14.*np.sin(v+u*5.)-7*np.cos(v*2+u*11.))
        slope=abs(col-center-sway)
        column=np.clip(r-slope/(w+.6),0.,1.24)
        air=1.-np.exp(-.1*(y+4).clip(0,100))
        base=12.35*(.71+.27*lean)*column**.54*(1-u*.36)
        flame=np.where(y>0,base,0)*air
        core=(56.*np.maximum(0.,column-.525)**2)*np.minimum(.82,10.*air)
        value=np.where(y>0,np.minimum(13.,flame+core),0)
        rising[:,col%W]=np.maximum(rising[:,col%W],value)
        # Embers detach from the tongue and drift in the same gust.
        if speed==2:
            age=(.211+phi/tau+j/COUNT)%1.
            xx=center+9*lean+4*sin(3*age+t)+8.*age
            yy=BASE-12-age*(36+.31*h0)
            gain=sin(pi*age)
            d.line([(round(xx)%W,round(yy)),(round(xx)%W,round(yy+3.*gain))],round(10.*gain))
            d.point((round(xx+5.)%W,round(yy-9.)),round(8*gain))
    heat=np.maximum(bed,rising+np.maximum(0,bed-7)*.4)
    lick=.87*np.sin(x*213.-t*3.+1.18*y)*np.cos(21.*x+y*.6)
    heat=np.where(heat>.7,heat+lick,.0)
    heat=np.maximum(heat,np.asarray(frame))
    heat=np.minimum(heat,np.minimum(14.,1.13*(y+11).clip(0,H)))
    return Image.fromarray(np.uint8(np.rint(np.clip(heat,0,13))))


def main():
    strip=Image.new('L',(W,H*COUNT))
    for j in range(COUNT):strip.paste(field(j),(0,j*H))
    strip.save(ROOT/'art/embers.png',compress_level=8)
    Image.fromarray(LUT[None,:,:]).save(ROOT/'art/fire_ink.png')


if __name__=="__main__":main()
