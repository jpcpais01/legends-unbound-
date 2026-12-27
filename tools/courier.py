"""An original keyframe portrait of the Night Courier on the broken terrace.

Pose the hips, shoulders, head, elbow and sword in the same little action.
The long silk train has its own articulated spine at runtime. All sizes
below are in pixels of the painted frontispiece, relative to the west stair.
"""
from math import sin,cos,pi,tau,atan2,hypot
from pathlib import Path
from random import Random
import json
import zstandard as zstd
import edgework
from vestments import LOOMS, RIBBONS, flight
from hero import colors as BLADE_INK
from PIL import Image,ImageDraw
import numpy as np
from nocturne import Ink, NIGHT, GOLD, PALE, DARK, ROCK, BRICK, TRIM, AUBURN, CYAN, ICE, ART, LEFT, TOP
from forecourt import BRASS

SKY='acfff8'
PEARL='fffae5'
O='090718'
IN='140d22'
DUSK=['0b081c','151027','211330','352145','563263','885492','c391c6','f2ceec']
GILT=['170e23','3e1a2a','613032','904640','c8774d','ffab67','ffdc92','fff8c9']
PURPLE=['0c0927','19113e','241750','40206c','68369c','9955ce','cd8bff','f9e3ff']
SILK=['11091f','28102c','4f1536','80234b','bf2e6a','fa4973','ffa98e','ffe2b1']
IRON=['0a0a1c','16132e','26223e','40405e','666791','9b99b6','e6cae3','fff5cc']
AZURE=['08122e','132251','1d3e84','286ab1','38bfd6','65ede8','aeffff','ffffff']
HIDE=['120a1d','281123','482332','6d373e','9b5452','cd8061','f2ae72','fff2b0']

FRAMES=32
BOX=(23,72,291,332)
BODY=(23,82,184,329)
TANG=(99,140,284,318)


def dyes(slot):
    """The same silks in the close portrait and on the playing field."""
    global PURPLE, SILK, AZURE, IRON, DUSK
    if not slot:return
    fabric=LOOMS[slot-1].split()
    PURPLE=[fabric[1],fabric[2]]+fabric[18:24]
    IRON=fabric[:3]+fabric[14:18]+[fabric[13]]
    DUSK=fabric[:8]
    SILK=[fabric[1],fabric[2],fabric[8],fabric[9]]+fabric[30:33]+[fabric[13]]
    AZURE=[fabric[1],fabric[3],fabric[29]]+fabric[25:29]+[fabric[17]]


def offset(a,x,y):
    return (a[0]+x,a[1]+y)


def points(a,b):
    angle=atan2(b[1]-a[1],b[0]-a[0])
    c,s=cos(angle),sin(angle)
    return lambda x,y:(a[0]+x*c-y*s,a[1]+x*s+y*c)


def cut(q,pal,p,w,h):
    x,y=p
    q.diamond(x,y,w+1,h+1,O)
    q.diamond(x,y,w,h,pal[3],pal[5])
    if w>=3:
        q.shape(pal[1],(x,y-h+1),(x-w+1,y),(x,y+h-1))
        q.line(pal[6],(x+1,y-h+1),(x+w-1,y),(x,y+h-1))
    q.dot(pal[7],x,y-1)


def clasp(q,at,w,h):
    x,y=at
    q.diamond(x,y,w+3,h+4,IN,GILT[4])
    q.line(GILT[6],(x-w-2,y),(x,y-h-3),(x+w+2,y))
    cut(q,AZURE,at,w,h)
    q.dot(SKY,x,y-h-4)


def iron_band(q,a,b,w,shade,base):
    f=points(a,b)
    span=hypot(a[0]-b[0],a[1]-b[1])
    q.shape(base[1],f(-1,0),f(.12*span,-w),f(.85*span,-w*.82),f(span+1,0),
            f(.82*span,w*.79),f(.13*span,w),edge=O)
    q.shape(base[3],f(1,0),f(.13*span,-w+1),f(.6*span,-w*.67),f(span-1,-1),
            f(.42*span,-.5),f(.21*span,w*.64))
    q.shape(base[2],f(.29*span,1),f(.88*span,-w*.7),f(span-2,-1),
            f(.83*span,w*.6),f(.36*span,w*.81))
    for j in range(3):
        x1=span*(.16+.2*j)
        q.line(base[1],f(x1,w*.68),f(x1+w,-w*.49))
        q.line(base[4],f(x1+2,w*.12),f(x1+w+1,-w*.58))
    if shade>0:
        q.line(base[5],f(.17*span,-w+1),f(.51*span,-w*.86))
        q.line(GILT[4],f(4,w*.35),f(.45*span,w*.89),f(.7*span,w*.61))
        q.dot(GILT[6],*f(.45*span,w*.81))


def boots(q,waist):
    x,y=waist
    for side in (-1,1):
        rear=side<0
        knee=(80,259) if rear else (148,246)
        ankle=(70,306) if rear else (151,286)
        u,v=knee
        a,b=ankle
        upper=(x+side*13,y+1)
        iron_band(q,upper,offset(knee,0,6),17 if rear else 16,1,DUSK)
        t=points(upper,knee)
        for k in (21,27):
            q.line(O,t(k,-13),t(k+6,3),t(k+5,14),w=4)
            q.line(HIDE[4],t(k,-12),t(k+6,3),t(k+5,14))
            q.line(HIDE[3],t(k+1,-12),t(k+7,3),t(k+6,14))
            q.dot(GILT[6],*t(k+5,-6))
        iron_band(q,offset(knee,0,-1),ankle,11,1,HIDE)

        q.shape(IRON[1],(a-8,b-8),(a+7,b-8),(a+12,b+3),
                (a+24,b+10),(a+26,b+15),(a+5,b+17),(a-5,b+16),
                (a-11,b+13),(a-12,b+3),edge=O)
        q.shape(HIDE[2],(a-7,b-8),(a+7,b-7),(a+6,b+1),(a+17,b+9),(a+11,b+10),
                (a,b+5),(a-6,b+1))
        q.shape(IRON[2],(a+7,b+5),(a+11,b+4),(a+23,b+11),(a+24,b+13),(a+12,b+13))
        q.shape(IRON[2],(a-7,b-9),(a+1,b-8),(a+5,b+4),(a-5,b+8),(a-9,b+5))
        q.line(HIDE[5],(a-5,b-3),(a+7,b-5),(a+10,b-1))
        q.line(GILT[5],(a-6,b-4),(a+6,b-7))
        q.line(IRON[4],(a-8,b+3),(a-4,b+5),(a+6,b+4),(a+8,b))
        q.line(IRON[5],(a+7,b+7),(a+10,b+10),(a+20,b+13))
        q.line(HIDE[4],(a-10,b+8),(a-4,b+10),(a-4,b+12))
        q.dot(GILT[7],a+6,b-4)
        q.line(IRON[4],(a+6,b+3),(a+11,b+4),(a+22,b+10))
        q.line(GILT[3],(a-9,b+10),(a+1,b+12),(a+8,b+12),(a+21,b+14))
        q.line(O,(a-11,b+15),(a+4,b+17),(a+21,b+16))
        q.line(GILT[5],(a+5,b+11),(a+6,b+7),(a+12,b+6))
        q.dot(GILT[6],a+22,b+10)
        # A low heel and the four articulate plates of the sabaton.
        q.shape(HIDE[1],(a-10,b+10),(a-4,b+12),(a+6,b+13),(a+5,b+17),(a-9,b+16),edge=O)
        q.line(HIDE[4],(a-10,b+12),(a-6,b+14),(a+3,b+15))
        q.line(IRON[1],(a+6,b+14),(a+22,b+13),(a+25,b+14),(a+22,b+16),(a+5,b+16))
        q.dot(GILT[5],a-6,b+12)
        q.shape(IRON[2],(a-3,b+5),(a+6,b+2),(a+19,b+7),(a+26,b+12),(a+24,b+14),
                (a+10,b+13),(a+5,b+10),(a-3,b+9),edge=O)
        for j in range(3,-1,-1):
            t=(a+16-j*4,b+9-j*1.6)
            q.line(IRON[1],offset(t,5,-1),offset(t,1,-1),offset(t,-2,2),offset(t,-2,4),w=3)
            q.line(IRON[4],offset(t,5,-2),offset(t,1,-2),offset(t,-2,1),offset(t,-3,3))
            q.line(IRON[5],offset(t,4,-2),offset(t,1,-2))
            q.dot(GILT[5],*offset(t,0,1))
        q.line(GILT[4],(a+4,b+10),(a+10,b+12),(a+24,b+13),(a+26,b+12))
        q.line(IRON[4],(a+21,b+8),(a+25,b+11))
        q.dot(PEARL,a+21,b+8)
        q.line(HIDE[4],(a-8,b+3),(a-5,b+7),(a-5,b+10))
        q.line(GILT[5],(a-7,b+8),(a-3,b+9))
        blade=points(knee,ankle)
        span=hypot(a-u,b-v)
        q.shape(IRON[2],blade(5,-11),blade(8,10),blade(27,8),blade(span-3,2),
                blade(span-6,-6),blade(17,-9),edge=O)
        q.shape(IRON[3],blade(7,-10),blade(19,-8),blade(span-5,-5),blade(span-11,-1),
                blade(15,1))
        q.line(IRON[5],blade(13,-9),blade(span-10,-6),blade(span-6,-4))
        q.line(DUSK[4],blade(9,8),blade(span-13,6),blade(span-7,1))
        q.line(DUSK[1],blade(16,3),blade(span-12,5))
        q.line(GILT[3],blade(18,-7),blade(span-13,2),blade(span-18,5))
        q.line(GILT[5],blade(19,-6),blade(span-12,1),blade(span-15,4))
        q.line(IRON[6],blade(17,-8),blade(20,-8))
        cut(q,IRON,blade(span*.58,-1),2,3)
        for i in [3,0]:
            q.line(IRON[1],blade(14+i,7),blade(17+i,0),blade(14+i,-8))
            q.line(IRON[4],blade(13+i,6),blade(16+i,0),blade(13+i,-8))
        for v1 in [8,span-8]:
            q.line(GILT[3],blade(v1,-9),blade(v1+3,-2),blade(v1+1,8),w=3)
            q.line(GILT[6],blade(v1,-8),blade(v1+3,-2),blade(v1+1,6))
            q.line(O,blade(v1+2,-8),blade(v1+5,-2),blade(v1+3,7))
        q.shape(IRON[3],(u-11,v-6),(u+6,v-10),(u+13,v-2),(u+8,v+9),(u-7,v+5),edge=O)
        q.shape(IRON[2],(u-8,v-1),(u+4,v-4),(u+9,v+6),(u-6,v+3))
        q.line(IRON[5],(u-7,v-5),(u+5,v-8),(u+12,v-2),(u+9,v+4))
        q.line(GILT[4],(u-8,v+2),(u+6,v+6),(u+10,v))
        q.line(IRON[4],(u-5,v-2),(u+6,v-4),(u+10,v))
        cut(q,GILT,(u+5,v-2),2,4)
        if not rear:q.dot(PEARL,u+11,v-3)
    # The rear boot is closest to the light of the fungi.
    q.line('965065',(61,309),(63,301),(66,285))


def skirt(q,waist,t):
    # Three stitched leaves below the belt. The tails overlap with
    # a phase lag, letting the wind pick up one hem before the next.
    x,y=waist
    for i in [2,0,1]:
        turn=cos(t*2-.69*i)
        a=x+18*(i-1)
        b=a-20+12*(i-1)+6.*sin(t-.72*i)
        u=y+37+10*(i%2)+turn*4
        q.shape(PURPLE[1],(a-13,y-12),(a+9,y-7),(a+11,y+17),
                (b+11,u-7),(b+4,u-4),(b-9,u+6),(b-5,u-3),
                (b-15,u-2),(b-9,u-13),(a-14,y+11),edge=O)
        q.shape(PURPLE[2+i%2],(a-13,y-7),(a+1,y+1),(a-5,y+21),(b-8,u-5),
                (b-10,u-4),(b-5,u-14),(a-12,y+13))
        q.line(DUSK[5],(a-12,y+2),(a-12,y+13),(b-7,u-12),(b-11,u-3))
        q.line(PURPLE[3],(a+6,y+5),(a+5,y+22),(b+5,u-12),(b-4,u))
        q.line(GILT[3+i%2],(b-10,u-6),(b-1,u-4),(b+8,u-10),(a+9,y+19))
        q.line(GILT[5],(b-8,u-8),(b-3,u-6),(b+4,u-11))
        q.dot(GILT[6],b-3,u-6)
        q.line(PURPLE[3],(a-4,y),(a-2,y+12),(b-10,u-1))
        q.line(PURPLE[4],(a-1,y+5),(a-1,y+10),(b-4,u-11))
        q.line(PURPLE[2],(a+7,y+3),(a+7,y+14),(b+4,u-11))
        for j in [3,7,10]:
            q.dot(GILT[4],b-3+j,u-7-j*.6)
        if i==1:
            cut(q,GILT,(b+2,u-16),3,5)
            q.line(GILT[4],(b+1,u-22),(a+2,y+22))


def torso(q,waist,shoulder,t):
    x,y=waist
    u,v=shoulder
    q.shape(IN,(x-23,y),(x-28,y-27),(u-30,v-3),(u+25,v-9),
            (u+26,v+17),(x+18,y-5),(x+20,y+10),edge=O)
    # Lapped plates with a ridge offset toward the far shoulder.
    for i in range(5):
        h=y-14-i*11
        w=19+i*2
        k=x-4+i*.7
        q.shape(IRON[2],(x-w,h-11),(x+w,h-11),(x+w-1,h),(k,h+8),
                (x-w+2,h),edge=O)
        q.shape(DUSK[3],(x-w+3,h-10),(k,h-3),(k,h+4),(x-w+4,h-2))
        q.shape(IRON[3],(x+w-3,h-9),(k+1,h-2),(k,h+6),(x+w-2,h-1))
        q.line(IRON[4],(x-w+2,h-5),(k,h+3),(x+w-3,h-6))
        q.line(IRON[1],(x-w,h-9),(k,h-3),(x+w,h-9))
        q.line(IRON[5],(k+6,h+4),(x+w-4,h-2))
        if i==2:q.line(GILT[5],(x-w+3,h-2),(k,h+6),(x+w-1,h+1))
        for side in [-1,1]:
            q.dot(GILT[5],x+side*(w-5),h-3)
    q.shape(IRON[2],(u-28,v-3),(u-15,v-9),(u+8,v-10),(u+14,v-1),
          (u+7,v+19),(u-10,v+23),(u-24,v+16),edge=IN)
    q.shape(PURPLE[2],(u-25,v-4),(u-13,v-12),(u+7,v-9),(u+11,v),
          (u+4,v+11),(u-13,v+20),(u-23,v+13))
    q.line(PURPLE[4],(u-25,v-3),(u-16,v-1),(u+7,v-5))
    q.line(PURPLE[3],(u-21,v+1),(u-14,v+4),(u+11,v-2),w=2)
    q.line(PURPLE[3],(u-19,v+9),(u-9,v+6),(u,v+8),(u+6,v+1))
    q.line(PURPLE[5],(u-23,v+12),(u-12,v+18),(u+9,v+5))
    q.line(IRON[4],(u-27,v+14),(u-13,v+22),(u+9,v+10))
    q.line(HIDE[4],(u-26,v-4),(u-26,v+13),(u-17,v+20))
    # The eight-rayed post star. The two shorter arms trail into a
    # pair of feathered gold wings, echoed in the clasp on the satchel.
    cx,cy=u-11,v+6
    q.shape(PURPLE[1],(cx-10,cy-5),(cx-1,cy-3),(cx+10,cy-5),
            (cx+6,cy+4),(cx,cy+9),(cx-8,cy+4))
    for side in (-1,1):
        for j in range(3):
            end=10-j*2
            q.line(GILT[2],(cx+side*2,cy+j*2),(cx+side*end,cy-4+j*3),w=2)
            q.line(GILT[4+j%2],(cx+side*2,cy+j*2),(cx+side*end,cy-4+j*3))
            q.dot(GILT[6],cx+side*(end-1),cy-4+j*3)
    q.diamond(cx,cy,4,8,GILT[3],IN)
    q.star((cx,cy),4,GILT[6])
    q.diamond(cx,cy,2,4,AZURE[4],GILT[5])
    q.line(AZURE[6],(cx,cy-2),(cx,cy+1))
    q.dot(PEARL,cx,cy-1)
    for i in range(-1,2):
        q.dot(GILT[5],cx+i*5,cy+9-abs(i)*2)
    # A warm pulse returns along the edge of the far plates.
    q.line(GILT[3],(x-22,y-9),(x-24,y-25),(x-27,y-35))
    # The courier's pack and sealed messages sit against the back.
    q.line(O,(u+17,v-5),(x-15,y-4),w=10)
    q.line(HIDE[3],(u+17,v-5),(x-15,y-4),w=7)
    q.line(GILT[4],(u+14,v-5),(x-18,y-4))
    q.line(HIDE[5],(u+19,v-4),(x-12,y-3))
    for j in range(6):
        q.dot(GILT[6],x-9+j*4,y-15-j*6)
    clasp(q,(x+4,y-30),3,4)
    q.shape(SILK[3],(x-21,y-14),(x+3,y-10),(x+20,y-16),
            (x+24,y+2),(x,y+8),(x-23,y+2),edge=IN)
    q.line(SILK[5],(x-20,y-13),(x+3,y-10),(x+21,y-15))
    q.line(SILK[4],(x-17,y-11),(x+2,y-8),(x+15,y-11))
    q.line(HIDE[1],(x-23,y-4),(x-4,y),(x+25,y-7),w=11)
    q.line(HIDE[4],(x-22,y-4),(x-5,y),(x+24,y-7),w=7)
    for h in [-2,1]:
        q.line(HIDE[2],(x-20,y-4+h),(x-5,y+h),(x+23,y-7+h))
    q.line(GILT[5],(x-19,y-7),(x-3,y-4),(x+19,y-10))
    q.shape(HIDE[1],(x-29,y-8),(x-10,y-4),(x-11,y+12),(x-23,y+11),(x-32,y+4),edge=O)
    q.shape(HIDE[3],(x-28,y-6),(x-12,y-3),(x-18,y+4),(x-29,y+2),edge=HIDE[5])
    q.line(HIDE[3],(x-30,y+1),(x-28,y+5),(x-20,y+9),(x-13,y+8))
    q.line(HIDE[4],(x-29,y+2),(x-25,y+4),(x-16,y+5),(x-11,y+1))
    for k in range(5):
        q.dot(HIDE[5],x-26+k*3,y+6+k*.55)
        q.dot(GILT[6],x-27+k*3,y-5+k*.46)
    q.line(HIDE[2],(x-14,y-6),(x-16,y-1),(x-14,y+3),(x-15,y+9),w=2)
    cut(q,GILT,(x-21,y+2),3,4)
    q.dot(SILK[5],x-21,y+2)
    clasp(q,(x+12,y-4),3,4)
    for i in range(5):
        q.dot(GILT[6],x-7+3*i,y-2-i*.54)


def spaulder(q,p,side):
    x,y=p
    f=lambda i,j:(x+i*side,y+j)
    # Three independent steps to the lower arm, trimmed in warm gold.
    for i in reversed(range(3)):
        v=i*6
        w=16.+2*i
        q.shape(IRON[1],f(-w*.8,-6+v),f(w*.43,-10+v),f(w,-3+v),
                f(w+2,6+v),f(-5,12+v),f(-12,7+v),edge=O)
        q.line(GILT[4 if i<2 else 3],f(-12,5+v),f(-4,10+v),f(w+1,5+v))
        q.line(IRON[3],f(-10,4+v),f(-2,6+v),f(w,3+v))
        q.line(GILT[6],f(12,6+v),f(w+2,5+v))
    q.shape(IRON[3],f(-14,-10),f(-4,-15),f(13,-11),f(20,1),f(11,7),f(-3,12),f(-16,3),edge=O)
    q.shape(IRON[2],f(-14,-8),f(5,-4),f(15,2),f(-3,10),f(-14,1))
    q.shape(IRON[5],f(-9,-12),f(-4,-14),f(13,-10),f(16,-4),f(5,-7))
    q.line(IRON[6],f(-6,-13),f(12,-10),f(17,-5))
    q.line(GILT[4],f(-14,-7),f(-9,2),f(-3,8),f(10,4),f(19,1))
    q.line(GILT[6],f(-13,-3),f(-4,9),f(10,5))
    q.line(SKY,f(8,-11),f(13,-9),f(19,0))
    clasp(q,f(1,-2),4,5)
    for j in (-1,1):
        q.line(IRON[4],f(7*j,0),f(11*j,-6),f(9*j,-7))
        q.dot(GILT[6],*f(10*j,-5))
    q.dot(PEARL,*f(1,-6))

def hood(q,p,t):
    x,y=p
    def a(i,j):
        return x+.89*i+j*.011*sin(t),y+.92*j-i*.022*sin(t)
    # A slit of hard blue under the forward lip. One hollow cheek and
    # a tapering gorget carry enough form to turn the head in profile.
    q.shape(IN,a(-7,-16),a(14,-15),a(18,-7),a(19,1),a(21,5),a(20,7),
            a(19,15),a(16,18),a(5,16),a(1,21),a(-12,14),edge=O)
    q.shape(IRON[1],a(11,-8),a(17,-4),a(19,2),a(17,5),a(8,3))
    q.shape(IRON[3],a(8,8),a(20,4),a(22,6),a(18,16),a(11,12))
    q.shape(IRON[2],a(19,7),a(18,14),a(13,10))
    q.line(IRON[5],a(6,7),a(13,5),a(20,4),a(22,6),a(20,9))
    q.line(GILT[4],a(8,11),a(12,13),a(18,16))
    q.line(GILT[6],a(18,16),a(20,8),a(22,7))
    q.line(AZURE[4],a(10,-1),a(13,1),a(17,-2))
    q.line(SKY,a(12,0),a(16,-1))
    q.dot(PEARL,*a(15,-1))
    q.shine(a(15,-1),'1cc7fb',4.8,.57)
    q.dot(SKY,*a(16,-1))
    # A double fold catches the rim of the moon around the upper hood.
    q.shape(PURPLE[1],a(-24,17),a(-19,1),a(-21,-10),a(-19,-18),
            a(-27,-24),a(-9,-25),a(5,-23),a(15,-18),a(21,-10),a(22,-6),
            a(9,-2),a(6,6),a(8,8),a(1,16),a(-8,23),edge=O)
    q.shape(PURPLE[2],a(-24,-23),a(-9,-24),a(4,-22),a(15,-17),
            a(20,-8),a(8,-5),a(3,5),a(6,8),a(-2,17),a(-16,13),a(-12,2),
            a(-18,-5),a(-15,-16))
    q.shape(PURPLE[3],a(-22,-23),a(-10,-24),a(4,-22),a(13,-18),a(15,-10),
            a(6,-8),a(-3,-8),a(-12,-12))
    q.shape(PURPLE[4],a(-10,-21),a(1,-22),a(11,-17),a(15,-11),
            a(7,-14),a(2,-13),a(3,-16))
    q.shape(PURPLE[3],a(-13,15),a(-16,4),a(-14,-4),a(-6,4),a(-2,11),a(-7,16))
    q.shape(PURPLE[1],a(-11,-9),a(1,-6),a(-7,-3),a(-12,-4))
    q.line(PURPLE[5],a(-26,-23),a(-9,-25),a(8,-22),a(15,-18))
    # A gust lifts the two folds above the ear a beat after the head.
    lift=1.44*sin(2*t-.46)
    q.shape(PURPLE[3],a(-17,-18),a(-11,-17+lift),a(-5,-13+lift),a(5,-11),a(-9,-12))
    q.line(PURPLE[4],a(-21,-22),a(-11,-18+lift),a(-1,-14+lift))
    q.line(PURPLE[1],a(-11,-10),a(-6,-9),a(6,-8))
    q.line(PURPLE[5],a(-15,-23),a(-9,-22),a(5,-20))
    q.line(SKY,a(0,-24),a(9,-21),a(14,-18),a(20,-11),a(21,-7))
    q.line(PURPLE[5],a(3,-20),a(8,-18),a(10,-15))
    q.line(PURPLE[4],a(-21,15),a(-17,5),a(-17,0))
    q.line(SILK[3],a(-20,-14),a(-20,-11),a(-18,-6))
    q.line(PURPLE[5],a(-4,-7),a(7,-7),a(13,-8))
    q.line(GILT[2],a(7,11),a(3,6),a(6,-4),a(15,-7),a(21,-7),w=3)
    q.line(GILT[5],a(6,10),a(2,6),a(6,-4),a(12,-7),a(21,-7))
    q.line(GILT[7],a(6,-3),a(10,-6),a(18,-7))
    q.line(GILT[6],a(17,-9),a(21,-8),a(23,-5))
    for j in range(3):
        q.dot(GILT[4+j%2],*a(6-j,9-j*3))
    q.line(BRASS[3],a(-15,-2),a(-10,-5),a(-4,-3),a(4,-4))
    q.line(BRASS[5],a(-9,-5),a(-3,-3),a(2,-4))
    q.line(PURPLE[4],a(-16,5),a(-9,3),a(-5,7))
    cut(q,GILT,a(-3,-1),4,5)
    cut(q,AZURE,a(-3,-1),2,3)
    q.line(GILT[5],a(-5,4),a(-7,7),a(-5,12))
    q.line(GILT[3],a(-18,-20),a(-11,-19),a(-7,-13),a(-2,-11),a(-3,-3))
    q.dot(GILT[6],*a(-6,-13))
    # Wrapped collar. Keep the end of the silk attached at this knot.
    knot=a(-17,14)
    q.shape(PURPLE[1],a(-25,13),a(-15,8),a(2,11),a(14,15),a(20,14),a(16,25),
            a(5,26),a(-13,20),a(-23,22),edge=O)
    q.shape(PURPLE[3],a(-21,14),a(-14,9),a(0,12),a(14,17),a(-3,15),a(-19,18))
    q.line(PURPLE[5],a(-22,13),a(-14,9),a(0,12))
    q.line(PURPLE[4],a(-21,19),a(-11,15),a(10,21),a(18,18))
    q.line(AZURE[5],a(-24,13),a(-13,9),a(-7,11))
    q.line(GILT[4],a(-12,18),a(8,25),a(13,24))
    q.dot(SKY,*a(17,17))
    cut(q,AZURE,knot,3,4)
    q.shine(knot,'03cafa',9,.44)
    return knot


def blade(q,hand,t):
    # Blade and hilt share one tangent. Light on the fuller changes as
    # the wrist rolls through a measured four second breath.
    angle=.764+.048*sin(t-.76)+.016*sin(2*t+.45)
    at=points(hand,offset(hand,cos(angle),sin(angle)))
    q.line(NIGHT,at(-28,0),at(22,0),w=8)
    q.line(GILT[4],at(-23,0),at(17,0),w=5)
    q.line(HIDE[2],at(-23,0),at(17,0),w=3)
    for i in range(-23,18,4):
        q.line(GILT[4],at(i,2),at(i+2,-2))
    q.shape(BRASS[3],at(-22,-5),at(-32,0),at(-22,5),at(-18,0),edge=O)
    q.line(GILT[6],at(-24,4),at(-31,0),at(-22,-4))
    cut(q,AZURE,at(-25,0),2,3)
    fir=at(138,0)
    q.shape(NIGHT,at(8,0),at(18,-10),at(40,-8),at(88,-7),at(124,-4),
            fir,at(121,5),at(41,9),at(20,11))
    q.shape(IRON[2],at(18,-8),at(46,-6),at(113,-4),at(136,0),at(122,3),at(22,8))
    q.shape(PURPLE[5],at(19,-4),at(52,-5),at(119,-3),fir,at(80,-1),at(48,1))
    q.shape(AZURE[4],at(24,7),at(59,0),at(124,-1),fir,at(85,5))
    q.shape(SKY,at(24,7),at(65,1),at(120,1),fir,at(79,5))
    q.line(IRON[6],at(22,-8),at(48,-6),at(113,-4),fir)
    q.line(PEARL,at(18,-7),at(51,-6))
    q.line(AZURE[7],at(24,8),at(95,5),at(121,4),fir)
    q.line(AZURE[2],at(22,2),at(40,0),at(97,-1),at(120,-1))
    q.line(AZURE[6],at(32,-3),at(39,0),at(83,0))
    # Small script confined to the wider, darker end of the blade.
    for j in range(10):
        u=42+j*5
        q.dot('fff8b7',*at(u,-3))
        if j%2:
            q.dot('f6e2fc',*at(u+1,-2))
            q.dot('fcd4ee',*at(u+2,-3))
    for j in (-1,1):
        q.shape(GILT[3],at(12,0),at(8,j*14),at(16,j*25),at(22,j*27),
                at(18,j*17),at(26,j*7),at(25,0),edge=O)
        q.shape(GILT[5],at(12,j*8),at(11,j*13),at(20,j*25),
                at(15,j*14),at(20,j*7))
        q.line(GILT[7],at(8,j*12),at(15,j*22),at(21,j*26))
        q.line(GILT[6],at(20,j*25),at(16,j*17),at(24,j*7),at(33,j*3))
        q.line(GILT[2],at(17,j*15),at(14,j*13),at(20,j*8))
        q.line(BRASS[4],at(11,j*4),at(16,j*9),at(20,j*4))
        q.dot(PEARL,*at(19,j*24))
    cut(q,GILT,at(17,0),8,9)
    cut(q,AZURE,at(17,0),5,6)
    q.shine(at(17,0),'4089fd',10,.48)
    return fir


def rim(q,hand):
    # Rather than halo the entire outline, leave the shadow side in
    # ink. Cold light catches the bent wrist, then the upper planes.
    x,y,r,b=BOX
    box=x+LEFT,y+TOP,r+LEFT,b+TOP
    tile=np.array(q.img.crop(box))
    ink=tile[:,:,3]>0
    Y,X=np.mgrid[y:b,x:r]
    c=tile[:,:,:3].astype('f')
    right=(~np.roll(ink,-1,axis=1))&ink
    above=(~np.roll(ink,1,axis=0))&ink
    back=(~np.roll(ink,2,axis=1))&ink
    left=np.where(Y>210.,1.26,.62)*back
    shine=np.clip((X-72)*.021+.17,0,1.3)
    cool=right*.89+above*.51
    cool*=shine*(.5+.5*np.cos(X*.63+Y*.29)**2)
    low=np.exp(-((X-113)**2+(Y-167)**2)/2200.)
    c+=cool[...,None]*np.array([49.,156.,167.])
    c+=left[...,None]*np.array([70.,25.,32.])
    c+=(ink*low)[...,None]*[3.,5.,12.]
    c+=np.exp(-((X-hand[0]-17)**2+(Y-hand[1]-19)**2)/400.)[...,None]*[12.,46.,74.]
    tile[:,:,:3]=np.uint8(np.where(ink[...,None],c.clip(0,255),0))
    q.img.paste(Image.fromarray(tile),box[:2])


def pose(t):
    q=Ink()
    weight=sin(t)
    bend=cos(2*t+.14)
    x=111+1.6*weight
    hips=(x,202.+.71*bend)
    shoulders=(x+1.4+sin(t-.62),145-2.23*weight)
    head=offset(shoulders,3.8+.77*bend,-33+.72*sin(2*t+.41))
    left=offset(shoulders,-22,-2.)
    right=offset(shoulders,21,3.)
    joint=offset(right,4.+cos(t),26.+weight)
    glove=offset(joint,18.+1.2*sin(t-.43),24.+1.62*weight)
    boots(q,hips)
    skirt(q,hips,t)
    # Rear hand, a loosely closed fist against the belt.
    iron_band(q,left,(79,182),11,.0,DUSK)
    iron_band(q,(79,176),(80,202),8,1,HIDE)
    q.disc(HIDE[1],(79,205),7,8,True)
    q.line(GILT[3],(73,201),(77,207),(82,205))
    spaulder(q,left,-1)
    torso(q,hips,shoulders,t)
    knot=hood(q,head,t)
    iron_band(q,right,joint,11,1,DUSK)
    spaulder(q,right,1)
    iron_band(q,joint,glove,9,1,HIDE)
    f=points(joint,glove)
    q.shape(IRON[2],f(-4,-8),f(16,-9),f(22,-6),f(29,-5),f(24,6),
            f(9,8),f(2,10),f(5,2),edge=O)
    q.shape(IRON[4],f(-1,-7),f(19,-5),f(17,-1),f(5,2))
    q.line(IRON[6],f(-2,-7),f(16,-7),f(21,-6))
    q.line(GILT[5],f(4,8),f(18,3),f(25,-3))
    q.line(GILT[6],f(26,-6),f(25,-1),f(25,5))
    q.line(GILT[4],f(16,-7),f(14,-1),f(9,3))
    cut(q,GILT,f(9,-3),2,3)
    rim(q,glove)
    return q,(knot,glove)


class Enamel:
    """Draw the actual swept basket and the ship's anchor guard at cover scale."""
    DENSITY=2
    def __init__(self,q,p,slot):
        self.q,self.p=q,p
        self.inks=BLADE_INK[:]
        self.inks[25:30]=[
            ['227078','32cad4','a2f9ec','e8fff4','183853'],
            ['2842a4','4d89ec','81e4ff','e6ffff','172b63']][slot-1]

    def project(self,p):
        x,y=self.p
        return x+(p[0]-x)*1.76,y+(p[1]-y)*1.76

    def frame(self,p,t):
        return points(p,offset(p,cos(t),sin(t)))

    def poly(self,ink,*pts,b=None):
        self.q.shape(self.inks[ink],*map(self.project,pts),edge=self.inks[b] if b!=None else None)

    def point(self,p,ink):
        self.q.dot(self.inks[ink],*self.project(p))

    def line(self,ink,*pts,w=1):
        self.q.line(self.inks[ink],*map(self.project,pts),w=1 if w==1 else round(1.76*w))


def inlay(q,pen,glove,angle,slot):
    """The small facets that disappear on a live blade read at title scale."""
    convert=pen.frame(glove,angle)
    def f(x,y):
        return pen.project(convert(x,y))
    def gem(x,y,n,r):
        q.shape(GILT[2],f(x-n,y),f(x,y-r),f(x+n,y),f(x,y+r),edge=O)
        q.line(GILT[6],f(x-n+.7,y),f(x,y-r+.5),f(x+n-.5,y))
        q.line(GILT[4],f(x+n-.5,y),f(x,y+r-.5),f(x-n+.5,y))
        k=n-1.6
        j=r-1.6
        dark,mid,bright=[pen.inks[i] for i in [29,25,26]]
        q.shape(mid,f(x-k,y),f(x,y-j),f(x+k,y),f(x,y+j),edge=dark)
        q.shape(bright,f(x-k+.9,y),f(x,y-j+.6),f(x+k-1,y),f(x,y+.9))
        q.line(pen.inks[27],f(x-k+.6,y),f(x,y-j+.7),f(x+k-1.1,y-.5))
        q.line(pen.inks[28],f(x-1,y),f(x+1.3,y))
        if n>6:
            # Facets of a step cut crystal. A dark face reflects the wrist.
            q.shape(dark,f(x+.4,y+.7),f(x+k-1,y),f(x+.35,y+j-1),f(x-1.6,y+1.6))
            q.shape(pen.inks[26],f(x-1.1,y-.9),f(x+.5,y-j+.6),f(x+2,y-.5),f(x+.4,y+1.))
            q.line(pen.inks[27],f(x-k+1,y),f(x-1.5,y+1.6),f(x-.6,y+j-1.))
            q.line(pen.inks[28],f(x-1.4,y),f(x,y-1.75),f(x+1.6,y-.24))
            q.dot(PEARL,*f(x+1.1,y+j-1.))
        q.dot(PEARL,*f(x-.5,y-.9))
    if slot==1:
        gem(-15,0,4.7,4.2)
        q.line(GILT[3],f(-12,5),f(-10,8.5),f(-5,10),f(1,9),f(5,5))
        q.line(GILT[6],f(-9,8.6),f(-5,10),f(-2,10))
        for i,k in [(-9,8.2),(-5,10),(-1,9.1),(2,8.2)]:
            q.dot(GILT[7],*f(i,k))
            q.dot(GILT[2],*f(i+.6,k+.5))
        for j in [-1,1]:
            q.line(GILT[3],f(6,5*j),f(9,8*j),f(13,10*j),f(18,11*j))
            q.line(GILT[6],f(6,5.6*j),f(8,7.9*j),f(12,9.9*j))
            q.line(pen.inks[27],f(9,6.6*j),f(12.5,7.4*j))
            q.dot(PEARL,*f(15,10.8*j))
            q.line(GILT[5],f(12,3*j),f(17,2.1*j),f(23,1.9*j))
        gem(11,0,7.3,4.9)
        q.line(pen.inks[29],f(18,0),f(31,-.1),f(44,-.16))
        for i in (21,26,31,36):
            q.dot(PEARL,*f(i,0))
            q.dot(pen.inks[26],*f(i+.6,0))
    else:
        gem(-22,0,4.9,5.2)
        for j in (-1,1):
            q.line(GILT[3],f(12,6*j),f(7,11*j),f(3,14*j),f(0,15*j))
            q.line(GILT[6],f(11,5.5*j),f(6.7,10*j),f(4,13*j))
            q.line(GILT[2],f(5,5*j),f(9,7*j),f(13,7*j),f(18,3*j))
            q.line(GILT[5],f(7,4*j),f(12,6*j),f(18,3*j))
            q.line(GILT[7],f(11,6*j),f(13,6*j))
            q.dot(PEARL,*f(5,12*j))
            q.dot(PEARL,*f(3,14*j))
        gem(11,0,7.6,6.8)
        q.line(GILT[6],f(-2,-13),f(.5,-14),f(3,-14))
        q.line(GILT[4],f(14,-6),f(18,-5),f(20,-3))
        q.line(GILT[5],f(13,6),f(18,5),f(20,3))
        q.line(IRON[5],f(24,5),f(35,5),f(50,5.5),f(60,4),f(67,2.7))
        q.line(IRON[2],f(22,4),f(35,4),f(50,4.5),f(62,2.5))
        q.line(IRON[3],f(27,-5),f(44,-5),f(54,-7),f(63,-6),f(72,-5))
        q.line(GILT[4],f(54,-7),f(56,-9),f(61,-6.5))
        q.dot(GILT[7],*f(56,-9))
        for i in (23,28,33,38,43,48):
            q.line(GILT[4],f(i,-4),f(i+1,-5),f(i+2,-4))
            q.dot(GILT[6],*f(i+1,-5))
            q.dot(pen.inks[27],*f(i+1,5.3))
        q.line(pen.inks[26],f(17,.7),f(28,-1.3),f(36,.4),f(50,-1.6),f(44,-.12),f(57,.55))
        q.line(pen.inks[27],f(28,-1.3),f(36,.4),f(44,-.93))
        q.line(pen.inks[28],f(48,-1.4),f(44,-.12))
        q.line(pen.inks[29],f(61,5),f(67,3),f(76,.5))
        q.line(pen.inks[27],f(26,7),f(38,9),f(49,9.5))
        for i in [46,59]:
            q.line(pen.inks[27],f(i,7),f(i+6,10),f(i+7,9))



def grip(glove,t,slot):
    q=Ink()
    if slot:
        angle=.764+.048*sin(t-.76)+.016*sin(2*t+.45)
        angle+=-.084 if slot==1 else .043
        n=edgework.LENGTHS[slot]
        pen=Enamel(q,glove,slot)
        end=offset(glove,n*cos(angle),n*sin(angle))
        tip=pen.project(end)
        (edgework.reed if slot==1 else edgework.keel)(pen,glove,end,.36*sin(t-.54),False)
        inlay(q,pen,glove,angle,slot)
        q.shine(pen.project(pen.frame(glove,angle)(11,0)),
                '3effde' if slot==1 else '53adfa',6,.22)
    else:tip=blade(q,glove,t)
    q.disc(HIDE[1],glove,10,10,True)
    hand=points(glove,tip)
    q.shape(IRON[2],hand(-4,-7),hand(6,-6),hand(5,4),hand(-7,2),edge=O)
    q.line(IRON[5],hand(-3,-7),hand(5,-6),hand(6,-4))
    for i in range(4):
        x1=-5+i*3
        q.line(O,hand(x1,3),hand(x1+1,7),w=3)
        q.line(HIDE[4],hand(x1,3),hand(x1+1,7))
        q.dot(GILT[6],*hand(x1,1))
    q.line(IRON[4],hand(-4,-5),hand(2,-4),hand(5,-1))
    q.line(GILT[4],hand(-4,-7),hand(-7,-3),hand(-4,1),hand(5,1))
    q.line(IRON[6],hand(5,-6),hand(7,-3),hand(7,1))
    q.line(SKY,hand(3,-7),hand(6,-6))
    # The thumb locks around the core of the hilt. Each finger curls
    # against the opposite edge instead of lying flat on the pommel.
    q.shape(HIDE[2],hand(-8,1),hand(-7,-3),hand(-1,-1),hand(2,2),hand(-2,3),edge=O)
    q.line(HIDE[5],hand(-6,-2),hand(-2,-1),hand(0,1))
    for j in range(4):
        i=-5+3*j
        q.line(IRON[4],hand(i,3),hand(i+1,4))
        q.line(HIDE[3],hand(i+1,6),hand(i+1,7))
        q.dot(GILT[6],*hand(i,2))
    q.line(GILT[4],hand(-4,7),hand(1,8),hand(5,7))
    rim(q,glove)
    return q,tip


def embroider(draw,slot):
    """Continue the recovered bolt's story across the long windward end."""
    def stitch(points,c,w=1):
        draw.line(points,fill='#'+c,width=w,joint='curve')
    def glint(x,y):
        stitch([(x-2,y),(x+2,y)],'ffebae')
        stitch([(x,y-3),(x,y+3)],'fff1bc')
        draw.point((x,y),'#ffffff')
    if slot==5:flight(draw,True)
    if slot==1:
        for thread in [0,5,11]:
            stitch([(x,30+thread+9*sin(.057*x+.4)) for x in range(75,324)],'74d3aa')
        for x,y in [(86,36),(159,25),(262,32)]:
            p=[(x-18,y),(x-10,y-5),(x,y-4),(x+6,y-2),(x+14,y-6),
               (x+11,y),(x+16,y+5),(x+5,y+2),(x-8,y+5)]
            draw.polygon(p,'#e19145','#703247')
            stitch([(x-15,y),(x-10,y-3),(x-4,y-2),(x,y+1),(x+6,y)],'ffefac',2)
            draw.point((x-11,y),'#502545')
            glint(x-24,y-6)
    if slot==2:
        rng=Random(1704)
        for j in [-1,1]:
            p=[(x,round(31+j*(4+cos((x-81)*.062)*8)+rng.uniform(-5,5))) for x in range(39,350,13)]
            stitch(p,'445dba',5)
            stitch(p,'8ae4fa',2)
            stitch(p,'c1fbff')
            for x,y in p[1::6]:glint(x,y)
    if slot==3:
        stitch([(x,31+cos((x-93)*.054)*10) for x in range(41,333)],'f8ad5a')
        for x,y in [(88,37),(162,22),(219,38)]:
            for j in (-1,1):
                draw.polygon([(x,y),(x+j*17,y-11),(x+j*14,y-1),(x+j*7,y+1),
                              (x+j*10,y+6),(x+j*3,y+9)],'#ff9d39','#ae3531')
                stitch([(x+j,y+1),(x+j*8,y-2),(x+j*12,y-7)],'ffe988',2)
                stitch([(x+2*j,y+2),(x+7*j,y+6)],'ffbf6a')
                draw.point((x+10*j,y-2),'#fcc771')
            glint(x,y)
    if slot==4:
        stitch([(22,31),(334,31)],'ffe595')
        for x in range(30,320,16):
            for j in (-1,1):
                stitch([(x,31),(x+9,31+j*9),(x+26,31+j*16)],'ff9d6c',4)
                stitch([(x,31),(x+9,31+j*9),(x+26,31+j*16)],'ffd894')
        for x in range(74,325,72):
            draw.polygon([(x-14,31),(x,19),(x+14,31),(x,43)],'#832c58','#ffeca2')
            draw.polygon([(x-8,31),(x,22),(x+8,31),(x,40)],'#ac4272','#c17164')
            glint(x,31)



def train(slot):
    # A silk selvage full of the night sky, cut to a trailing fork.
    r=Random(1703)
    h,w=62,388
    y,x=np.mgrid[:h,:w].astype('f')
    u=x/(w-1)
    v=2.*y/(h-1)-1.
    end=(1.-u)*w
    wave=(v+.22*np.cos(u*11+4*v))
    k=.54+.5*np.cos(wave*5+u*7)
    ridge=np.exp(-((v+.04+.16*np.cos(u*6))/.48)**2)
    gradient=np.array([list(bytes.fromhex(c)) for c in ['b6ffff','06c3ff','3d56bb','312787','69267b','291748']])
    if slot:
        gradient=np.array([list(bytes.fromhex(c)) for c in RIBBONS[slot-1]])
        stops=[0.,.07,.21,.38,.55,.8,1.]
    else:stops=[0.,.12,.33,.54,.79,1.]
    colors=np.stack([np.interp(u,stops,k) for k in gradient.T],axis=-1)
    flare=np.exp(-((u-.16)/.18)**2)*(.51+.49*k)
    ink=colors*(.41+.38*k+.43*ridge)[...,None]+(flare[...,None])*[15,46,87]
    neb=.33+.39*np.sin(u*19+v*5)*np.cos(u*28-v*6)
    ink+=(neb*ridge*u)[...,None]*[65,12,109]
    selvedge=(abs(v)>.91)|(abs(abs(v)-.77)<.024)
    edge=(u>.245)&selvedge
    ink[edge]=np.array([153.,83.,187.])*(.6+.61*k[edge,None])
    if slot:
        ink[edge]=gradient[1]*(.42+.47*k[edge,None])
        if slot in (3,4):ink[...,2]*=.84
        if slot==5:
            tone=(np.clip(1.-abs(u-.257)*8.,.0,1.)*.58*(~edge))[...,None]
            ink=ink*(1.-tone)+tone*np.array([3.,90.,87.])
    ink[abs(v)>.967]=[20,8,46]
    alpha=np.where(end>34*np.exp(-(v*.97-.18)**2/.25),255,0)
    tex=Image.fromarray(np.uint8(np.dstack([ink,alpha]).clip(0,255)))
    draw=ImageDraw.Draw(tex)
    for i in range(302):
        px=r.randrange(8,w-15)
        py=r.randrange(5,h-5)
        if alpha[py,px]==0:continue
        color=r.choice(['#f394ff','#92eaff','#ffd7a3','#ffffff','#b789fe'])
        draw.point((px,py),color)
        if i%23==1:
            draw.line((px,py-2,px,py+2),color)
            draw.line((px-1,py,px+1,py),'#ffffff')
    if slot:embroider(draw,slot)
    return tex


def sheet(box):
    x,y,r,b=box
    return Image.new("RGBA",((r-x+2)*8,(b-y+2)*4))


def draw(atlas,box,q,j):
    x,y,r,b=box
    w,h=r-x,b-y
    tile=q.img.crop((x+LEFT,y+TOP,r+LEFT,b+TOP))
    bounds=tile.getbbox()
    assert bounds[0]>0 and bounds[2]<w and bounds[1]>0 and bounds[3]<h,(j,bounds,box)
    atlas.alpha_composite(tile,(1+(w+2)*(j%8),1+(h+2)*(j//8)))


def main(output=ART):
    # Keep one selected outfit and blade resident. Each part can be
    # read independently. The cover never loads the field's animations.
    arms=[sheet(TANG) for _ in range(3)]
    frames=[]
    threads=[]
    cloaks=[]
    for slot in range(len(LOOMS)+1):
        dyes(slot)
        coat=sheet(BODY)
        for j in range(FRAMES):
            t=tau*j/FRAMES
            q,(knot,glove)=pose(t)
            draw(coat,BODY,q,j)
            if slot:continue
            anchors=[knot,glove]
            for i,atlas in enumerate(arms):
                hand,tip=grip(glove,t,i)
                draw(atlas,TANG,hand,j)
                anchors.append(tip)
            frames.append([[round(x,2),round(y,2)] for x,y in anchors])
        cloaks.append(coat)
        threads.append(train(slot))
    book=dict(poses=frames,body=BODY,grip=TANG)
    enc=zstd.ZstdCompressor(level=16)
    with (output/'terrace.folio').open('wb') as f:
        for name,group in [('coats',cloaks),('hilts',arms),('trains',threads)]:
            book[name]=[]
            for page in group:
                buf=enc.compress(page.tobytes())
                book[name].append([f.tell(),len(buf),*page.size])
                f.write(buf)
    (output/'watch.json').write_text(json.dumps(book,separators=(',',':'))+'\n')


if __name__=="__main__":main()
