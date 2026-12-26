"""The Courier at peace. A second hand cups the rising lantern.

One page uses the ordinary armour dyes. The positions of the scarf knot
and the spot between the palms are recorded next to each painted frame.
"""
from math import sin,cos,tau
from PIL import Image,ImageDraw
import json

import hero
from hero import (joint, segment, coattails, hood, cuirass, line, point,
                  pauldron, shoe, limb, circ, v, pulse)
from atelier import ART

TILE=(88,128)
ORIGIN=(37,112)
FACE=-.32


def draw(k):
    page=Image.new("L",TILE)
    hero.d=ImageDraw.Draw(page)
    hero.ORIGIN=ORIGIN
    h=k/32*tau if k<32 else .0
    u=.0 if k<32 else (k-32)/31.
    dip=pulse(u,.0,.169,.366)
    up=pulse(u,.14,.471,.803)
    out=pulse(u,.11,.44,.966)
    watch=pulse(u,.26,.56,1.)
    lead=pulse(u,.0,.4,.92)
    c,s=cos(FACE),sin(FACE)
    def p(i,j,z):return i*c-j*s,.42*(i*s+j*c)-z
    lean=sin(h)*.74+1.54*dip+1.61*out
    breath=sin(h)*1.13-2.52*dip+1.71*up
    hip=p(.0,0.,45.+.26*breath)
    neck=p(lean+1.,0.,70.+breath)
    head=p(lean+3.45-.87*watch,0.,84.+breath+.86*watch)
    swing=h-2.1*out
    coattails(hip,c,s,-.18,swing,.02,.0,False)
    for j in (-1,1):
        boot=(j*6.37,7.36*j,.0)
        base=(.0,5.6*j,45.+.26*breath)
        foot=p(*boot)
        knee=joint(base,(*boot[:2],6.),(1.,.34*j,.03),20.83)
        a=p(*base)
        b=p(*knee)
        segment(a,b,6.69,5.)
        segment(b,v(foot,0,-6),5.41,4.2,True,True)
        shoe(foot,.0,c,s)
        circ(b,5.,34,0)
        line(10,v(b,-3,0),v(b,0,2),v(b,3,0))
        line(15,v(b,-3,-1),v(b,2,-3),v(b,4,0))
        line(16,v(b,1,-3),v(b,3,-2))
        point(v(b,3,1),11)
    x=20.83+lean+12.65*out-1.6*dip
    z=46.91+breath+22.9*up+3.9*out-2.16*dip
    def arm(j):
        shoulder=(lean+1.2,j*10.34,68.54+breath+.5*j)
        wrist=(x-1.25*j,j*(3.52+2.25*up+1.24*lead),z-1.2*j)
        elbow=joint(shoulder,wrist,(-.63,1.22*j,-1.83),18.86)
        a,b,d=map(lambda q:p(*q),[shoulder,elbow,wrist])
        segment(a,b,5.02,4.2)
        limb(b,d,4.38)
        line(10,v(b,-3,-2),v(b,0,2),v(b,4,0))
        pauldron(a,j,s,.23*up)
        if j==1:
            line(0,v(d,0,3),v(d,6,0),w=3)
            line(11,v(d,-2,1.1),v(d,2,1.),v(d,6,-1.))
            point(v(d,5,-1.),13)
    arm(-1)
    coattails(hip,c,s,-.18,swing,.02,.0,True)
    cuirass(hip,neck,FACE+.17)
    arm(1)
    hood(head,FACE+.14+.18*sin(h)*.4,.046+.082*sin(h)+.28*dip-.33*watch,.0)
    knot=v(head,-9*c,8-s*5)
    pinch=p(x+.76,0,z+4.4)
    x,y,r,b=page.getbbox()
    assert min(x,y,TILE[0]-r,TILE[1]-b)>0,(k,page.getbbox())
    return page,[*map(round,(*knot,*pinch))]


def paint():
    sheet=Image.new('L',(TILE[0]*16,TILE[1]*4))
    joints=[]
    for frame in range(64):
        part,key=draw(frame)
        joints.append(key)
        sheet.paste(part,(frame%16*TILE[0],frame//16*TILE[1]))
    sheet.save(ART/'candle.png')
    (ART/'candle.json').write_text(json.dumps(joints,separators=(',',':')))


if __name__=='__main__':paint()
