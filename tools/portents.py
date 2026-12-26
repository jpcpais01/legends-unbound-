"""Painted warnings for the Spire. Ground textures use a unit-width disc
or a lane along +X and are projected using the collision geometry at runtime.
"""
from math import sin,cos,pi,tau
from PIL import Image,ImageDraw
from random import Random


def color(code,opacity=255):
    return (*bytes.fromhex(code),round(max(0,min(255,opacity))))


def lane():
    im=Image.new("RGBA",(380,112))
    pen=ImageDraw.Draw(im)
    for k in range(48):
        opacity=25+25*k/48+63*(k/48)**10
        for sign in (-1,1):
            y=56+k*sign
            pen.line((6,y,374,y),color("fd431d",opacity))
    for sign in (-1,1):
        for size,w,hue,gain in ((48,5,"350f26",123),(47,2,"e64741",231),
                                (47,1,"ffad73",249),(43,1,"fa775d",168),
                                (38,1,"ff5956",99)):
            y=56+sign*size
            pen.line((3,y,377,y),color(hue,gain),w)
        for i in range(11):
            x=22+33*i
            def p(u,v):return x+u,56+sign*(48-v)
            pen.line([p(-17,5),p(-12,5),p(0,9),p(11,5),p(16,5)],color("fe9b6f",177))
            pen.polygon([p(0,2),p(-6,6),p(0,12),p(6,6)],color("8c291f",154),color("ff7651",237))
            pen.line([p(-3,6),p(0,9),p(3,6)],color("fed690",227))
            pen.line([p(0,4),p(0,7)],color("fff9e0",230))
            pen.line([p(-14,1),p(-8,1)],color("fff9de",196))
    # Three tapered arrowheads are visible even against the organ's light.
    for j in range(3):
        x=91+87*j
        p=lambda u,v:(x+u,56+v)
        outline=[p(-39,29),p(-20,5),p(-59,0),p(-20,-5),p(-39,-29),p(16,0)]
        pen.polygon(outline,color("af2c36",120),color("ff664a",201),2)
        pen.line([p(-34,-26),p(13,0),p(-31,23)],color("ffcd88",223))
        pen.line([p(-27,-20),p(6,0),p(-25,20)],color("ff8456",220),2)
        pen.line([p(-52,0),p(-4,0)],color("ff9176",167))
    return im


def sweep():
    im=Image.new("RGBA",(448,448))
    d=ImageDraw.Draw(im)
    def p(a,r):return 224+round(r*cos(a)),224+round(r*sin(a))
    angle=1.68
    def arc(radius):return [p(angle*(j/96-1),radius) for j in range(193)]
    for i in range(196):
        q=i/195.
        d.line(arc(12+i),color("fa4127",28+29*q+57*q**6),2)
    for i,w,hue,gain in ((205,6,"340d1e",142),(207,3,"fa5044",252),
                         (207,1,"ffdd95",246),(202,1,"ff7768",201),
                         (195,2,"ee4041",182),(173,1,"ee4334",147),(48,1,"ff7456",113)):
        d.line(arc(i),color(hue,gain),w)
    for sign in (-1,1):
        a=sign*angle
        d.line([p(a,16),p(a,206)],color("ff6e55",211),2)
        d.line([p(a*.98,19),p(a*.98,196)],color("ffd293",148))
    for j in range(-9,10):
        a=j*angle/9.72
        high=j%3==0
        d.line([p(a-.076,198),p(a,175),p(a+.076,198)],color("ff9f72",198),1)
        d.polygon([p(a-.025,193),p(a,206),p(a+.025,193),p(a,171 if high else 184)],
                  color("e54836",193),color("ffcc80",233))
        d.line([p(a,197),p(a,188)],color("fffcee",246),2)
        if high:
            d.line([p(a,157),p(a,121)],color("e85941",141))
            d.line([p(a-.024,147),p(a,163),p(a+.024,147)],color("ff7460",221),2)
    return im


def fracture():
    rng=Random(70839)
    im=Image.new("RGBA",(260,260))
    d=ImageDraw.Draw(im)
    def branch(a,x,y,length,degree):
        pos=[(x,y)]
        for step in range(6):
            r=length*rng.uniform(.09,.2)
            psi=a+rng.uniform(-.57,.57)
            x+=cos(psi)*r
            y+=sin(psi)*r
            pos.append((round(x),round(y)))
            if degree>0 and step==2:
                branch(psi+.71,round(x),round(y),length*.48,degree-1)
        for n in range(5,0,-1):
            thick=round(.69+degree*1.83*(1-n/6.))
            q,r=pos[n-1],pos[n]
            d.line((q,r),color("240d25",236),thick+2)
            d.line((q,r),color("ff7237",252),thick)
            d.line((q,r),color("ffefb0",235),max(1,thick-1))
    for j in range(11):
        a=j*tau/11+rng.uniform(-.125,.125)
        r=rng.randint(10,21)
        branch(a,round(130+cos(a)*r),round(130+sin(a)*r),rng.randint(74,108),2)
    return im


def line_of_fire():
    im=Image.new("RGBA",(372,42))
    d=ImageDraw.Draw(im)
    for i in range(367):
        u=i/366.
        w=(1.-u)**.84
        a=min(1.,(1.-u)*3.3)
        d.line((i+3,21-12*w,i+3,21+12*w),color("ff334d",55*a))
        d.line((i+3,21-3*w,i+3,21+3*w),color("ff8658",168*a))
        d.point((i+3,21),color("ffda9d",232*a))
    for i in range(3):
        x=96*i+42
        d.line([(x,8),(x+18,21),(x,34)],color("ed5141",224),3)
        d.line([(x,8),(x+19,21),(x,34)],color("fff0be",207))
    return im


def fragments():
    im=Image.new("RGBA",(98,98))
    d=ImageDraw.Draw(im)
    p=[(7,42),(56,21),(87,26),(76,51),(34,80),(18,72)]
    d.polygon(p,color("24568b",233),color("96effe",235),3)
    d.polygon((p[0],p[1],(44,55),p[5]),color("45bae0",214))
    d.polygon((p[1],p[2],(44,55)),color("92edfe",240))
    d.line(((15,42),(55,23),(84,27)),color("fdfdf5"),4)
    d.line(((24,67),(48,49),(77,36)),color("c0f9f9",219),2)
    return im


def paint(sprites):
    sprites.update(lane=lane(),sweep=sweep(),fracture=fracture(),salvo=line_of_fire(),
                   glass=fragments())
