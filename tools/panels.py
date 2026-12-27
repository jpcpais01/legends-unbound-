"""Fittings for the map cabinet, pause screen and touch HUD.
Frames have straight middles so they retain one-pixel relief at any length.
"""
import json
from pathlib import Path
from math import hypot, sin, cos, pi, tau
from random import Random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from emblems import painted
from hud import fresh, baked, ring, diamond, tendril, line, poly, ellipse, bevel
from hud import GILT, STEEL, PATINA, WINE, HI, DARK, GOLD

ART=Path(__file__).resolve().parents[1]/'art'
parts={}
SHALE=['090b13','101824','283441','636766','c8c0a3']
AMBER=['130b12','402526','965239','d68f56','ffe1a3']
MINT=['050a16','0a3443','157d81','7bdcae','cdfff1']
FIRES=['190a23','621a39','cd3759','e8964a','fffacd']
MOON=['0d091f','311946','7734ac','ea94f5','fff6ff']
PALE=['15111e','3a3341','765c55','be9e72','fff2cb']


def stash(key,img=None):
    if img is None:img=baked()
    parts[key]=img.convert('RGBA')


def curve(x,y,w,h,top,bot):
    for line_i in range(h):
        c=tuple(round((a*(h-line_i)+b*line_i)/h) for a,b in zip(bytes.fromhex(top),bytes.fromhex(bot)))
        line([(x,y+line_i),(x+w,y+line_i)],c,1.2)


def diamond_glass(x,y,r,theme):
    diamond(x,y,r*.93,r*1.25,GILT)
    diamond(x,y,r*.65,r*.82,theme)
    ellipse(x-.23*r,y-.26*r,.83,.85,theme[4])


def panel(key,trim,shade,center=False):
    # A thin repoussé metal frame. 36 px corners and one flat central span.
    fresh(100,100)
    for k,c in enumerate([DARK,'12121e',trim[2],trim[1],DARK,trim[1],shade[2],DARK]):
        h=10-k*.65
        v=99-k
        p=[(k,k+h),(k+h,k),(v-h,k),(v,k+h),(v,v-h),(v-h,v),(k+h,v),(k,v-h)]
        if center and k==7:poly(p,shade[0])
        else:line([*p,p[0]],c,1.3)
        if k==2:line(p[:3],trim[4],.89)
        if k==6:line(p[4:7],trim[3],.89)
    for sx in (-1,1):
        for sy in (-1,1):
            def at(x,y):return (x if sx>0 else 99-x,y if sy>0 else 99-y)
            def path(v):return [at(*p) for p in v]
            poly(path([(2,25),(2,10),(10,2),(25,2),(10,10)]),trim[1],DARK,1.7)
            line(path([(2,25),(2,10),(10,2),(25,2)]),trim[4 if sy>0 else 3],1.)
            line(path([(18,3),(7,7),(4,18)]),trim[2],1.2)
            line(path([(8,31),(8,18),(18,8),(31,8)]),trim[2],.83)
            for x,y in [(15,5),(5,15),(29,3),(3,29)]:ellipse(*at(x,y),1.2,1.2,trim[4],DARK,.5)
            diamond_glass(*at(10,10),4,shade)
    stash(key)


def button(key,theme,left,right):
    fresh(86,58)
    bevel(1,1,83,55,13,theme)
    p=[(5,14),(14,5),(71,5),(80,14),(80,43),(71,52),(14,52),(5,43)]
    poly(p,left,theme[3],.83)
    curve(12,6,61,46,left,right)
    for s in (-1,1):
        def flip(path):return [(x if s<0 else 85-x,y) for x,y in path]
        poly(flip([(5,13),(14,5),(15,5),(15,51),(14,51),(5,43)]),left)
        line(flip([(3,29),(12,10),(20,6),(26,6)]),theme[3],.65)
        line(flip([(3,29),(12,46),(20,50),(26,50)]),theme[2],.77)
        x=14 if s<0 else 71
        diamond_glass(x,28,5,theme)
        line([(x,13),(x,19)],theme[2],1.)
        line([(x,37),(x,43)],theme[2],1.)
    line([(14,5),(71,5)],theme[3],1)
    line([(14,52),(71,52)],theme[2],1)
    stash(key)


def shell(name,theme,marked=False):
    # Antique rings carry legibility, not a row of unrelated neon halos.
    fresh(152,152)
    for r,c in [(70,DARK),(67,SHALE[3]),(66,SHALE[1]),(63,'574040'),(62,'ad7d49'),(61,DARK),(59,theme[1])]:
        ellipse(76,76,r,r,c)
    for j in range(56):
        t=tau*j/56
        def at(r,dt=0):return 76+cos(t+dt)*r,76+sin(t+dt)*r
        if j%7==0:
            ellipse(*at(65),1.64,1.64,GOLD,DARK,.62)
        elif j%2==0:
            line([at(64),at(66)],STEEL[3],.92)
        if (j>28 and j<45) or (j>5 and j<15):
            line([at(62),at(62,.127)],GILT[4],1.25)
            line([at(67),at(67,.127)],STEEL[4],1.2)
    for sign in (-1,1):
        if marked:
            def at(p):return [(76+sign*(x-76),76+sign*(y-76)) for x,y in p]
            q=[(8,76),(17,42),(26,31),(37,23),(51,18),(44,25),(41,30),(25,39)]
            poly(at(q),PATINA[2],DARK,3)
            line(at(q[:5]),GILT[4],1.6)
            tendril(at([(17,60),(20,34),(46,17),(14,38)]),3.7,STEEL)
            line(at(q[4:]),PATINA[3],1.5)
            diamond_glass(*at([(28,30)])[0],5,theme)
        xx,yy=76,76+65*sign
        line([(xx-15,yy-sign),(xx-6,yy+sign*3),(xx+6,yy+sign*3),(xx+15,yy-sign)],GILT[3],1.7)
        diamond_glass(xx,yy,7,theme)
    stash(name)


def embellish():
    # Held to the outside edge of a framed plate. Kept off the lettering.
    fresh(158,63)
    for s in (-1,1):
        def f(p):return [(79+s*(x-79),y) for x,y in p]
        for c,r in [(DARK,5),(STEEL[3],2),(GOLD,.75)]:
            line(f([(79,31),(3,31)]),c,r)
        poly(f([(80,47),(70,36),(60,35),(53,30),(66,27),(72,20),(79,16)]),DARK,STEEL[2],2)
        poly(f([(78,38),(53,32),(39,25),(54,26),(64,19),(75,26)]),PATINA[1],DARK,2)
        tendril(f([(71,34),(46,43),(27,9),(20,28),(19,35),(29,32),(26,29)]),3.7,PATINA)
        tendril(f([(69,27),(48,8),(38,27),(49,28),(59,29),(54,20),(52,23)]),3.3,GILT)
        poly(f([(78,47),(64,36),(56,35),(69,34),(77,24)]),GILT[2],DARK)
        for x,y in [(39,29),(12,31)]:
            diamond(*f([(x,y)])[0],3.1,4.7,GILT)
    diamond(79,30,16,24,STEEL)
    diamond(79,30,12,19,GILT)
    diamond(79,30,8.5,14.,MINT)
    stash('crest')
    fresh(148,27)
    for s in (-1,1):
        for j,c in [(0,'634139'),(1,'ac8553')]:
            line([(74,12+j),(74+s*70,12+j)],c,.93)
        line([(74,18),(74+s*8,15),(74+s*19,12),(74+s*37,12)],'af7b4f',1.)
        for x in (11,29):diamond(74+x*s,12,3,4,GILT)
    diamond_glass(74,12,7,MINT)
    stash('ornament')


def medals():
    # A strip of indigo damask, cut at a slant. Light only catches
    # the gold thread at the two stitched edges.
    y,x=np.ogrid[:84,:353]
    q=np.abs(y-42)
    weave=(np.cos(x*.17+y*.31)+np.cos(x*.17-y*.31))**3
    grain=np.cos(x*pi*.78+y*.97)*1.3
    ink=np.empty((84,353,4),np.uint8)
    shade=(.48+np.sin(x*.027)*.34)*(1.-q/32.)
    for j,(dark,lit) in enumerate(((8,21),(8,12),(21,26))):
        ink[:,:,j]=np.clip(dark+lit*shade+weave*.31+grain,0,255)
    ink[:,:,3]=(np.clip((33.-q)*.32,0.,1.)*np.clip((x-19.)*.049,0.,1.)*
                np.clip((351.-x-q*.46)*.034,0.,1.)*236)
    cloth=Image.fromarray(ink)
    fresh(353,84)
    for s in (-1,1):
        a,b=(GILT[2],PALE[4]) if s<0 else (STEEL[3],GILT[3])
        def flank(x,y):return x,42+s*y
        trail=[flank(x,y) for x,y in [(47,32),(69,32),(78,29),(290,29),(305,26),(328,26)]]
        line(trail,DARK,3.8)
        line(trail,a,1.9)
        line(trail[:4],b,.86)
        tip=[flank(x,y) for x,y in [(282,29),(294,29),(310,32),(317,32)]]
        line(tip,a,.9)
        for k,r in [(70,3.7),(295,2.1),(321,2.3)]:
            diamond(k,42+s*(31 if k<317 else 26),r,r*.71,GILT)
    cloth.alpha_composite(baked())
    stash('rising',cloth)
    # A courier's compass. Leave a dark centre for its faceted star.
    fresh(86,86)
    for j in range(8):
        a=j*tau/8
        def spoke(u,q):
            return 43+u*cos(a)-q*sin(a),43+u*sin(a)+q*cos(a)
        length=40 if j%2==0 else 34
        poly([spoke(21,-8),spoke(length-9,-3),spoke(length,0),spoke(length-11,4),spoke(21,8)],GILT[2],DARK,3)
        poly([spoke(23,-5),spoke(length,0),spoke(29,0)],GILT[4])
        line([spoke(26,3),spoke(length,0)],GILT[3])
    ring(43,43,21)
    for i,c in enumerate(('221429','29162a','351b2a','41212b','612a24','793824')):
        ellipse(43,43,19-i*2.7,19-i*2.7,c)
    for i in range(8):
        d=tau*(i+.5)/8.
        dot_col=MINT if i%2==0 else AMBER
        diamond_glass(43+26*cos(d),43+26*sin(d),2.6,dot_col)
    stash('compass')
    fresh(46,46)
    for j in range(8):
        angle=tau*j/8
        def ray(u,t):
            return 23+cos(angle)*u-sin(angle)*t,23+sin(angle)*u+cos(angle)*t
        r=21 if j%2==0 else 11
        poly([ray(0,0),ray(5,4),ray(r,0),ray(5,-4)],AMBER[3],AMBER[2],1.2)
        poly([ray(0,0),ray(5,-4),ray(r,0)],'fff7c0')
    diamond(23,23,6.,7.,GILT)
    diamond(23,23,4.,5.,MINT)
    stash("northstar")
    fresh(64,29)
    p=[(4,4),(60,4),(63,12),(53,25),(11,25),(1,12)]
    poly(p,(9,7,23,208))
    line(p[2:],STEEL[2],2.)
    line(p[2:],GILT[3],.66)
    line([p[0],p[1]],GILT[1],1.)
    for i in [3,61]:diamond(i,12,2.1,3.7,AMBER)
    stash('timer')



def health():
    fresh(360,124)
    for x,y,z in [(92,43,229),(92,66,199),(92,89,159)]:
        h=8 if y==89 else 19
        box=[(x,y),(x+z-5,y),(x+z+3,y+h*.5),(x+z-5,y+h),(x,y+h)]
        poly(box,'180f22',DARK,8)
        line(box,GILT[2],3)
        line(box[:3],PALE[4],1.)
        line(box[2:],PATINA[3],1.)
        diamond_glass(x+z+2,y+h*.5,5,GILT)
    # Reserve the lower arc for a readable level medallion.
    ring(66,57,44)
    ellipse(66,57,44,44,'190e25')
    stash('health')
    fresh(139,122)
    tendril([(46,101),(12,90),(4,31),(29,23),(46,16),(40,35),(35,28)],5.4,PATINA)
    tendril([(57,107),(15,95),(7,46),(21,54),(27,59),(13,72),(19,76)],4,WINE)
    tendril([(31,76),(2,72),(8,102),(18,89)],4.,STEEL)
    tendril([(22,54),(21,39),(62,8),(38,10),(23,11),(36,20),(33,16)],4.4,PATINA)
    tendril([(61,102),(31,103),(31,71),(40,79),(45,83),(33,93),(28,84)],3.8,STEEL)
    tendril([(70,101),(99,111),(102,88),(91,96)],3.,PATINA)
    for x,y in [(32,25),(39,92),(15,58),(112,83)]:
        diamond_glass(x,y,4.5,WINE)
    diamond(67,100,17,17,STEEL)
    diamond(67,100,14,14,GILT)
    diamond(67,100,13,13,SHALE)
    ellipse(67,100,10.5,10.5,'100c19')
    stash('briar')


def vitals():
    # A quiet, eleven-pixel inlay over the rank and file. Broken
    # terminals read even when the scenery is throwing the same hue.
    ink='#0b0815'
    for mode,name in enumerate(('life','watch','split')):
        im=Image.new("RGBA",(68,16))
        d=ImageDraw.Draw(im)
        d.rectangle((6,2,61,13),(9,6,16,182))
        d.rectangle((5,3,62,12),ink)
        d.line([(6,4),(61,4)],'#6a5751' if mode!=1 else '#438197')
        d.line([(8,4),(28,4)],'#b9976e' if mode!=1 else '#a7e8f1')
        d.line([(54,4),(58,4)],'#978465')
        d.line([(6,11),(61,11)],'#453239')
        d.rectangle((8,5,59,10),'#27141f')
        for side in (-1,1):
            def q(x,y):return (x if side<0 else 67-x,y)
            d.polygon([q(1,7),q(7,1),q(7,14)],ink)
            d.line([q(3,7),q(6,4),q(6,11),q(4,9)],'#96775b')
            d.line([q(3,7),q(5,5)],'#f5cd91')
            d.point(q(5,8),'#d78d69')
            if mode==1:
                d.polygon([q(0,7),q(5,0),q(9,7),q(5,15)],ink)
                d.polygon([q(1,7),q(5,2),q(8,7),q(5,13)],'#317794')
                d.line([q(1,7),q(5,2),q(8,7)],'#92e2ee')
                d.line([q(5,4),q(5,10)],'#80caff',2)
                d.line([q(2,7),q(7,7)],'#a9fafd')
                d.line([q(5,5),q(5,8)],'#f2ffea')
            if mode==2:
                d.line([q(4,7),q(7,3)],'#d6fff1')
                d.line([q(3,9),q(6,12)],'#32ccdc')
                d.line([q(2,5),q(5,2)],'#77dcff')
        stash('foe_'+name,im)
    im=Image.new('RGBA',(52,6))
    d=ImageDraw.Draw(im)
    for y,c in enumerate(('6a132e','eb7566','ce323b','b42231','95172d','6b1229')):
        d.line([(0,y),(51,y)],'#'+c)
    d.line([(1,1),(13,1)],'#ff9d72')
    d.line([(0,2),(4,2)],'#df514b')
    d.line([(38,1),(42,1)],'#ff906f')
    d.line([(46,1),(51,1)],'#de5c52')
    stash('foe_blood',im)



def leader():
    fresh(422,50)
    for y,h,ty in [(11,14,STEEL),(29,6,PATINA)]:
        bevel(28,y-4,365,h+8,7,ty)
        poly([(32,y),(388,y),(388,y+h),(32,y+h)],'200f1c' if y==11 else '0e1120')
    for s in (-1,1):
        def q(p):return [(211+s*(x-211),y) for x,y in p]
        poly(q([(37,9),(28,6),(24,17),(10,21),(37,35),(50,34),(41,30)]),'443d39',DARK,3.)
        line(q([(37,9),(28,6),(24,17),(10,21)]),GOLD,1.4)
        line(q([(12,21),(37,34),(48,34)]),GILT[3],1.2)
        line(q([(14,20),(28,26),(43,27)]),PALE[4],.9)
        tendril(q([(28,22),(11,6),(20,4),(24,8),(28,13),(12,19),(6,12)]),3.,GILT)
        for x,y,r in [(28,19,8),(11,19,3.8),(42,35,3.6)]:
            diamond_glass(*q([(x,y)])[0],r,WINE)
    stash('boss')
    # A tapered fall of blue-black silk under the chisel work. Strong enough
    # to read the next move in front of white fire and a glowing mooring.
    # Feather both ends, keeping the center and the character behind it
    # visible. The little brass stops hold a pair of moving timing needles.
    fresh(342,34)
    for sign in (-1,1):
        def tip(x,y):return 171+x*sign,y
        line([tip(162,4),tip(162,12),tip(156,17),tip(141,17)],DARK,3.8)
        line([tip(162,5),tip(162,13),tip(156,17),tip(145,17)],GILT[2],1.65)
        line([tip(161,9),tip(161,12),tip(156,16),tip(145,16)],GILT[4],.75)
        diamond_glass(*tip(155,17),4.8,STEEL)
    ink=baked()
    y,x=np.ogrid[:34,:342]
    flank=np.clip((162-abs(x-171))*.023,0,1)
    center=np.clip((17.3-abs(y-15.))*0.147,0,1)
    cloth=np.empty((34,342,4),np.uint8)
    cloth[:,:,:3]=(9,7,23)
    cloth[:,:,3]=np.rint(flank*center*(205+12*np.cos(x*.023)))
    plate=Image.fromarray(cloth)
    plate.alpha_composite(ink)
    stash('canticle',plate)
    # The long dark wash behind the name is just a raised strip of ink.
    # It goes nearly transparent at the sides of the metalwork.
    y,x=np.ogrid[:44,:422]
    length=np.clip((204-abs(x-211))*.018,0,1)
    shade=np.clip((22-abs(y-23))*.068,0,1)
    cloth=np.empty((44,422,4),np.uint8)
    cloth[:,:,:3]=(5,5,17)
    cloth[:,:,3]=np.rint(length*shade*156)
    stash('heading',Image.fromarray(cloth))
    fresh(74,74)
    ellipse(37,37,33,33,DARK)
    for rad,c,th in [(31,STEEL[3],2.),(29,SHALE[2],3.),(26,GILT[3],1.),(24,SHALE[2],1.)]:
        ellipse(37,37,rad,rad,None,c,th)
    for i in [0,1]:
        x=30+i*14
        poly([(x-2,24),(x+3,24),(x+3,50),(x-2,50)],GOLD,DARK,1.)
        line([(x-2,50),(x-2,24),(x+2,24)],HI,1.7)
    for s in [-1,1]:diamond(37,37+s*29,3.6,4.1,GILT)
    stash("pause")


def windrose():
    """The open inner disk leaves the action visible through the stick."""
    fresh(184,184)
    def pt(r,theta):
        return 92+cos(theta)*r,92+sin(theta)*r
    ellipse(92,92,76,76,(8,13,31,74))
    for r,c,w in [(76,DARK,4.7),(76,STEEL[3],2.65),(76,GILT[2],1.6),(72,(232,190,126,125),.76),
                  (59,(209,225,230,54),.83),(24,(209,225,230,41),.66)]:
        ellipse(92,92,r,r,None,c,w)
    for i in range(16):
        t=tau*i/16
        sign=1 if i%4==0 else .7 if i%2==0 else .36
        def arc(r,start,end):return [pt(r,t+u) for u in np.linspace(start,end,18)]
        line(arc(76,.015,.37),GILT[4 if i in (0,1,7,8,9,10,11,14,15) else 3],1.)
        line(arc(81,.085,.31),SHALE[0],1.6)
        line(arc(81,.085,.31),GILT[3],.8)
        line([pt(68,t),pt(72,t)],HI,1.3)
        line([pt(25,t),pt(56,t)],(203,191,174,49),.8)
        if i%2:
            ellipse(*pt(76,t),1.81,1.81,HI,DARK,.83)
            continue
        tip=pt(76+10*sign,t)
        foot=pt(76-13*sign,t)
        left=pt(76,t-.073*sign)
        right=pt(76,t+.073*sign)
        poly([foot,right,tip,left],GILT[1],DARK,3.8)
        poly([foot,right,tip,left],PATINA[2],GILT[3],1.3)
        poly([foot,pt(76,t),tip,left],GILT[3])
        line([foot,left,tip],HI,1.2)
        ellipse(*pt(76,t),1.58,1.58,MINT[4],DARK,.65)
    stash('wind')
    fresh(84,84)
    for r,c in [(37,(5,5,12,168)),(34,DARK),(32,GILT[4]),(31,GILT[2]),
                (29,STEEL[1]),(27,PATINA[3]),(25,DARK)]:
        ellipse(42,42,r,r,c)
    for r in range(24,0,-1):
        tint=tuple(round(a+(b-a)*r/24.) for a,b in zip((56,100,124),(21,26,47)))
        ellipse(42,42+(24-r)*.27,r,r,tint)
    for j in range(8):
        t=j*pi/4.
        def at(r,dt=0):
            return 42+r*cos(t+dt),42+r*sin(t+dt)
        r=21.7 if j%2==0 else 13.8
        poly([at(7,-.39),at(r),at(7,.39),at(0)],DARK,DARK,2.4)
        poly([at(7,-.39),at(r),at(0)],HI if j%2==0 else GILT[3])
        poly([at(7,.39),at(r),at(0)],GILT[3] if j%2==0 else GILT[2])
        if j%2:ellipse(*at(29),1.47,1.47,HI,DARK,.6)
    diamond_glass(42,42,7,MINT)
    line([(19,34),(23,26),(30,21),(37,19)],'efffff',1.)
    ellipse(22,28,2.1,1.74,'f7ffff')
    stash('helm')
    # The leading edge of the stick sits outside the thumb pad.
    fresh(48,64)
    for s in (-1,1):
        p=[(7,32+29*s),(20,32+14*s),(22,32+5*s),(41,32),(25,32+12*s)]
        poly(p,AMBER[2],DARK,3.3)
        poly(p,GILT[3],AMBER[2],1.)
        poly([p[1],p[2],p[3]],GILT[4])
        line(p[:4],HI,1.4)
    poly([(10,32),(18,26),(36,32),(18,38)],GILT[4],DARK,2.1)
    poly([(15,32),(19,29),(30,32),(19,35)],MINT[3])
    stash('needle')



def signet():
    """A warm seal with a raised swallow struck from the Courier's die."""
    fresh(144,144)
    ruby=['2b0d27','5f152d','932339','d4343c','f15a40','ffa760','ffdc95']

    def at(r,t):
        return 72+r*cos(t),72+r*sin(t)

    def wax(t):
        return 61+1.93*sin(3*t)+1.4*cos(6*t+.7)+1.8*cos(9*t)+1.37*sin(14*t)

    for yoff,inset,tone in [(5.,-1.,DARK),(4.,.0,ruby[1]),(2.,.0,ruby[2]),(.0,.0,ruby[4]),
                             (.0,1.9,ruby[3]),(.0,4.2,ruby[2]),(.0,7.6,ruby[3])]:
        path=[at(wax(t)-inset,t) for t in np.linspace(0,tau,220)]
        poly([(x,y+yoff) for x,y in path],tone)
    for t0,t1,i in [(2.61,4.91,4),(3.36,3.54,6),(4.13,4.68,5),(.1,2.4,1),
                    (4.72,4.82,6),(2.83,2.93,6),(5.47,5.84,5),(.24,.74,2)]:
        line([at(wax(t)-1.2,t) for t in np.linspace(t0,t1,68)],ruby[i],1.7)
    for x,y,r,h in [(19,23,2,2),(133,101,2,2),(119,115,3.4,3.4),(113,14,2.,2.2)]:
        ellipse(x,y+1.3,r,h,ruby[0])
        ellipse(x,y,r,h,ruby[3])
        ellipse(x-.6,y-.76,.93,.8,ruby[5])
    for r,du,dv,c in [(54,1,1,ruby[5]),(54,0,0,ruby[0]),(52,0,0,ruby[4]),(50,0,0,ruby[1]),
                      (49,0,0,ruby[3]),(47,0,0,ruby[2]),(44,0,0,ruby[4]),(43,0,0,ruby[0]),
                      (42,0,0,ruby[1]),(39,1,2,ruby[2])]:
        ellipse(72+du,72+dv,r,r,c)
    for i in range(24):
        t=tau*i/24
        a,b=at(46.4,t)
        if i%6==0:
            diamond(a,b,3.6,4.8,GILT)
        else:
            line([at(46,t-.083),at(46,t+.067)],ruby[1],1.2)
            line([at(47,t-.074),at(47,t+.048)],ruby[5],.83)
            ellipse(a,b,1.3,1.3,ruby[5])
    # Thin gilt set into the warm wax. Forked tail, angled paper wings.
    for side in (-1,1):
        def wing(xy):
            return [(72+side*x,72+y) for x,y in xy]
        outline=wing([(2,-6),(20,-13),(37,-24),(30,-5),(18,4),(5,5),
                      (19,29),(0,14),(-6,4)])
        poly([(x+1,y+2) for x,y in outline],ruby[0],ruby[0],2.3)
        poly(outline,GILT[2],ruby[0],1.2)
        poly(wing([(0,-3),(20,-13),(37,-24),(19,-1)]),GOLD)
        poly(wing([(0,2),(2,-6),(37,-24),(19,-10)]),HI)
        poly(wing([(1,4),(18,-1),(37,-24),(27,-6)]),AMBER[3])
        poly(wing([(1,4),(18,4),(30,-5),(14,1)]),GILT[2])
        poly(wing([(1,9),(3,3),(19,29)]),GILT[4])
        line(wing([(19,29),(0,14),(0,11)]),GOLD,1.2)
        line(wing([(5,-5),(21,-13),(37,-24),(30,-5)]),GILT[4],1.4)
    poly([(71,88),(63,70),(70,55),(84,57),(77,60),(81,72)],GOLD,ruby[0],1.)
    poly([(71,88),(64,70),(70,55),(73,59),(70,68)],HI)
    poly([(71,88),(73,70),(77,62),(80,72)],GILT[2])
    ellipse(73,58,.93,.93,ruby[0])
    diamond_glass(72,73,4.75,MINT)
    diamond(72,43,3.2,6.,GILT)
    stash('signet')



def make():
    panel('edge',PALE,SHALE)
    panel('gilt',GILT,MINT)
    panel('folio',GILT,STEEL,True)
    button('button',STEEL,'282239','150f22')
    button('primary',GILT,'452737','241424')
    button('focus',MINT,'114046','111836')
    button('danger',WINE,'48132a','240f25')
    for i,t in enumerate((GILT,AMBER,MOON,FIRES,WINE)):
        shell('rim'+str(i),t,i==0)
    for i in range(10):
        emblem=painted(i)
        size=emblem.size[0]
        mask=Image.new("L",(size,size))
        ImageDraw.Draw(mask).ellipse((0,0,size-1,size-1),255)
        emblem.putalpha(mask)
        stash('glass'+str(i),emblem)
    embellish()
    health()
    leader()
    vitals()
    medals()
    windrose()
    signet()
    pack()


def pack():
    img=Image.new('RGBA',(1024,2048))
    boxes={}
    x=y=2
    height=0
    for name,p in sorted(parts.items(),key=lambda z:-z[1].height):
        if x+p.width+2>img.width:
            x=2
            y+=height+4
            height=0
        assert y+p.height+2<img.height
        img.paste(p,(x,y))
        boxes[name]=[x,y,p.width,p.height]
        x+=p.width+4
        height=max(height,p.height)
    img.crop((0,0,img.width,y+height+2)).save(ART/'panels.png',optimize=True)
    (ART/'panels.json').write_text(json.dumps(boxes,indent=1))


if __name__=='__main__':
    make()
