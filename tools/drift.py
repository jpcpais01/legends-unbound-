"""Litter on the broken flags. The material field is written during paving.
Run directly to paint the loose leaves, crushed grass and little dust wakes.
"""
from math import atan2, cos, sin, tau, pi
from random import Random

import numpy as np
from PIL import Image, ImageDraw
from plan import COURTS, NESTS, ANCHOR, PARENTS, ROOT, W, H

ART=ROOT/'art'


def materials(mask,moss,planks):
    """Four bits for the district, three for moss and one for the planks.

    A bridge takes the colours of the closest actual court. Extend the
    proper palette over each of the small sanctuaries as well.
    """
    size=(W//4,H//4)
    cover=np.asarray(mask.resize(size,Image.Resampling.BOX))>=150
    green=np.asarray(moss.resize(size,Image.Resampling.BOX))
    dx=np.arange(0,W,4,dtype=np.int32)[None,:]+2-ANCHOR[0]
    dy=np.arange(0,H,4,dtype=np.int32)[:,None]+2-ANCHOR[1]
    near=np.full(cover.shape,W+H,np.int32)
    dye=np.zeros_like(green,dtype=np.uint8)
    for i,(u,v,r) in enumerate(COURTS+NESTS):
        room=i if i<len(COURTS) else PARENTS[i-len(COURTS)]
        how=np.abs(dx-u+v)+np.abs(dy*2-u-v)-r
        dye[how<near]=room+1
        near=np.minimum(near,how)
    boards=np.asarray(planks.resize(size,Image.Resampling.BOX))&128
    data=(((green>>1)&112)|boards|dye)*cover
    Image.fromarray(data).save(ART/'soil.png',optimize=True)


# The smallest sprites need one clear shape and a bright ridge.
# Marks, leaves and dust are laid out in 32 x 32 cells.
PIGMENT=[
 ("44283c","944d25","d48b37","fdb253"), # sycamore
 ("401f4b","89399d","d978e1","ffafe5"), # lantern blossom
 ("552b26","a44421","ff9931","ffe19c"), # clinker
 ("26445b","36778b","70b5c5","c1ebed"), # barbule
 ("410d28","941339","e8454d","ff8875"), # crimson roses
 ("263f36","64903d","b8c65c","ecda7d"), # gingko
 ("5a2c46","b44254","ff947d","ffdfbb"), # almond
 ("291c28","76452e","a46c41","ecc085"), # oak splinter
 ("1a3328","466635","87aa4a","cfdb83"), # chewed fern
 ("181328","56506a","948899","c6bdd1"), # loose scree
]


def fallen(species,phi):
    tile=Image.new("RGBA",(32,32))
    d=ImageDraw.Draw(tile)
    s,c=sin(phi),cos(phi)
    def xy(x,y):
        return round(16+x*c-y*s),round(16+.69*(x*s+y*c))
    def path(*p):return [xy(*v) for v in p]
    def join(col,*p):d.line(path(*p),col)
    black,dark,face,tip=('#'+h for h in PIGMENT[species])
    if species==0:
        rim=path((-4,1),(-7,-3),(-3,-2),(-2,-5),(1,-2),(7,-2),
                 (5,0),(7,1),(3,3),(3,5),(0,3),(-4,5))
        d.polygon(rim,dark,black)
        d.polygon(path((-4,1),(-2,-2),(2,-1),(6,-1),(3,0),(3,2)),face)
        join(dark,(-7,1),(-3,1))
        join(tip,(-3,1),(0,0),(3,0))
    elif species in (1,4,6):
        w=3 if species==1 else 4
        d.polygon(path((-5,0),(-2,-2),(1,-w),(4,-3),(5,-1),
                       (3,0),(5,1),(4,3),(1,w),(-2,3)),dark,black)
        d.polygon(path((-4,0),(0,-w),(4,-3),(2,0),(3,2),(0,1)),face)
        join(tip,(0,-w),(3,-3),(4,-2))
        d.point(xy(-1,-1),tip)
    elif species in (2,9):
        scale=1 if species==2 else .65
        def piece(*p):return [xy(x*scale,y*scale) for x,y in p]
        d.polygon(piece((-4,2),(-3,-1),(0,-3),(4,-2),(4,2),(0,4)),black)
        d.polygon(piece((-4,1),(-2,-2),(0,-3),(4,-2),(3,1),(0,2)),dark)
        d.line(piece((-4,0),(0,-2),(2,-1)),face)
        d.point(xy(-1,-1),tip)
    elif species in (3,8):
        d.polygon(path((-6,0),(-3,-3),(3,-3),(9,-1),(4,1),(0,3),(-4,3)),dark,black)
        for k in (-5,-2,1,4):
            join(face,(k,0),(k+1,-2),(k+2,-2))
            join(face,(k,0),(k+2,1))
        join(dark,(-8,-2),(-3,-1))
        join(tip,(-4,0),(3,0),(6,-1))
    elif species==5:
        d.polygon(path((-5,-1),(-2,-3),(1,-6),(3,-6),(5,-2),(3,0),
                       (6,1),(5,4),(2,5),(1,4)),dark,black)
        d.polygon(path((-5,-1),(2,-5),(4,-2),(2,0),(5,2),(2,4)),face)
        join(dark,(-9,-2),(-5,-1),(-2,-1),(2,0))
        join(tip,(-3,-1),(1,-3),(2,-3))
        d.point(xy(4,2),tip)
    elif species==7:
        d.polygon(path((-6,0),(2,-2),(7,-2),(4,0),(5,1),(-9,2)),dark,black)
        join(face,(-6,0),(5,-1))
        join(tip,(-5,0),(-1,0))
    return tile


def track(phi):
    tile=Image.new("RGBA",(32,32))
    d=ImageDraw.Draw(tile)
    s,c=sin(phi),cos(phi)
    def point(x,y):return round(16+x*c-y*s),round(16+.685*(x*s+y*c))
    def path(*p):return [point(*v) for v in p]
    d.polygon(path((-10,-3),(-7,-5),(-4,-4),(-4,4),(-7,5),(-10,3)),(24,18,28,192))
    d.polygon(path((-1,-4),(6,-5),(10,-3),(11,2),(7,5),(-1,4)),(20,18,26,174))
    for k in (-9,-6,2,5,8):
        d.line(path((k,3),(k-1,0),(k,-3)),(52,54,55,97))
    d.line(path((-7,5),(-4,4)),(198,199,160,91))
    d.line(path((2,5),(7,5),(9,4)),(225,219,192,103))
    return tile


def haze(variant,k):
    """Receding puffs. Draw at native pixel density for the mortar dust,
    smaller flecks of grit accelerate outwards and then drop back down."""
    rng=Random(31121+variant)
    U=rng.uniform
    t=k/16.
    item=Image.new("RGBA",(32,32))
    d=ImageDraw.Draw(item)
    for i in range(12):
        start=i*.008
        u=max(0,(t-start)/(1-start))
        angle=U(0,tau)
        reach=U(3,10)
        lift=U(1,6)
        air=1-(1-u)**1.39
        x=16+cos(angle)*reach*air
        y=18+.56*sin(angle)*reach*air-lift*u
        radius=(.126+2.55*u*(1-u))*U(3,7)
        alpha=round((.68+.17*cos(angle))*(1-u)**1.28*255)
        d.ellipse((round(x-radius),round(y-radius*.79),round(x+radius),round(y+radius*.79)),
                  (185,175,176,alpha//2))
        if i%2==0:
            d.arc((round(x-radius),round(y-radius*.8),round(x+radius),round(y+radius*.79)),
                  210,280,(255,246,236,alpha*2//3))
    for i in range(12):
        angle=U(0,tau)
        reach=U(4,15)
        u=1.-(1.-t)**1.5
        x=round(16+cos(angle)*reach*u)
        y=round(16+.48*sin(angle)*reach*u-U(1,8)*sin(t*pi))
        alpha=round((1.-t**1.8)**1.57*218)
        d.point((x,y),(255,241,221,alpha))
        if i%3==1:d.point((x+1,y),(237,226,217,alpha))
    return item


def atlas():
    pieces=Image.new("RGBA",(16*32,15*32))
    for h in range(16):
        phi=tau*h/16
        for row in range(len(PIGMENT)):
            tile=fallen(row,phi)
            pieces.paste(tile,(32*h,32*row))
        pieces.paste(track(atan2(sin(phi)/.685,cos(phi))),(32*h,320))
        for r in range(4):pieces.paste(haze(r,h),(32*h,(11+r)*32))
    pieces.save(ART/'drift.png',optimize=True)


if __name__=="__main__":
    atlas()
