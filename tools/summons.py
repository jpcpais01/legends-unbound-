"""Enamel leaves of the three gates that call reinforcements."""
from math import cos, sin, tau, pi
from random import Random
from PIL import Image,ImageDraw

PANES=(
    ('221637','4d287b','8548d1','d67bdd','f4a8ff','fff6e6'),
    ('2c131e','71202b','df4a11','ff9832','ffd764','fffdd6'),
    ('0c1d38','132c6f','164faa','308de3','5bf5f5','edfff7'))


def brush(which):
    return lambda v,alpha=255: tuple(bytes.fromhex(PANES[which][v]))+(round(alpha),)


def roundel(which):
    # The leaf, the escapement and the hound's three intersecting prisms.
    image=Image.new("RGBA",(192,192))
    d=ImageDraw.Draw(image)
    ink=brush(which)
    def p(a,r):
        return 96+round(cos(a)*r),96+round(sin(a)*r)
    def arc(r,start,end):
        steps=max(8,int((end-start)*r*.91))
        return [p(start+(end-start)*j/steps,r) for j in range(steps+1)]
    count=(6,8,3)[which]
    step=tau/count
    for radius,weight,v,alpha in [(72,9,1,86),(84,1,4,144),(78,2,3,242),(64,1,4,228),
                                   (58,4,2,126),(56,1,5,167),(24,2,3,189),(16,1,4,212)]:
        d.line(arc(radius,0.,tau),ink(v,alpha),weight)
    for i in range(count):
        u=i*step-pi*.5
        a=lambda j,r:p(u+j*step,r)
        d.line(arc(77.,u+.087,u+step*.411),ink(5,234),2)
        d.line(arc(74.,u-.174,u+.174),ink(5,201))
        shape=[a(0,93),a(-.064,77),a(0,61),a(.064,77)]
        d.polygon(shape,ink(1,151),ink(4))
        d.polygon([a(0,87),a(-.025,77),a(0,68),a(.025,77)],ink(5))
        if which==0:
            pts=[a(0,63),a(-.192,54),a(-.203,44),a(0,21),a(.203,44),a(.192,54)]
            d.polygon(pts,ink(2,95),ink(4,238))
            d.line([a(0,24),a(0,63)],ink(4,240),1)
            for s in [-1,1]:
                d.line([a(0,29),a(.32*s,44),a(.34*s,58),a(.24*s,63)],ink(3,221),2)
                d.line([a(0,38),a(.14*s,47)],ink(5,191))
        elif which==1:
            teeth=[a(-.5,35),a(-.14,36),a(-.13,52),a(.13,52),a(.14,36),a(.5,35)]
            d.line(teeth,ink(1,202),8)
            d.line(teeth,ink(4,221),2)
            d.line([a(-.21,32),a(0,23),a(.21,32)],ink(5,195),1)
            d.line([a(0,51),a(0,68)],ink(3,255),3)
        else:
            d.line([a(0,73),a(1,73)],ink(3,208),2)
            d.line([a(-.5,67),a(.5,67)],ink(4,184),1)
            pts=[a(0,77),a(-.13,43),a(0,17),a(.13,43)]
            d.polygon(pts,ink(2,122),ink(5,232))
            d.line([a(0,18),a(0,76)],ink(4,228),1)
    for k in range(48):
        u=k*tau/48
        if k%(48//count):
            d.line([p(u,65),p(u,72 if k%4 else 75)],ink(4 if k%3 else 3),1+(k%4==0))
    return image


def leaf(which):
    # Pointed glass doors, each rooted at (36,172). Rotate their
    # hinges in the floor plane at runtime. Keep the four toes clear.
    im=Image.new("RGBA",(72,180))
    d=ImageDraw.Draw(im)
    c=brush(which)
    r=Random(9723+which)
    def p(x,y):return 36+round(x),172-round(y)
    def path(v,pts,w=1,a=255):
        d.line([p(*q) for q in pts],c(v,a),w,joint="curve")
    def plate(v,pts,a=255,ink=None):
        d.polygon([p(*q) for q in pts],c(v,a),c(ink) if ink else None)
    if which==0:
        edge=[(0,4),(12,27),(25,87),(26,116),(16,149),(0,168)]
        plate(1,edge+[(-x,y) for x,y in edge[::-1]],203)
        for s in (-1,1):
            outline=[(x*s,y) for x,y in edge]
            path(2,outline,6,171)
            path(4,outline,2)
            path(5,outline[2:4],2)
            path(4,[(x*.81,y-4) for x,y in outline],1,217)
            for i in range(5):
                x=(9,14,19,17,10)[i]
                y=(34,55,78,99,123)[i]
                plate(2+i%2,[(0,y-18),(s*x,y),(s*(x-2),y+9),(0,y+3)],164,4)
                path(5,[(0,y-8),(s*(x-1),y+7)],1,138)
            path(3,[(0,28),(s*20,53),(s*25,79),(s*26,66)],2)
            for j in range(4):d.point(p(s*(23+j),95+6*j),c(5))
        plate(1,[(0,70),(-9,92),(0,135),(9,92)],237,5)
        plate(4,[(0,79),(-5,94),(0,120),(5,94)],201)
        path(5,[(0,31),(0,150)])
    elif which==1:
        for s in (-1,1):
            pts=[(0,4),(15*s,18),(14*s,65),(23*s,74),(21*s,106),(13*s,112),(8*s,142),(0,170)]
            plate(1,pts,222,2)
            path(3,pts,3)
            path(5,pts[2:6],1)
            path(4,[(5*s,23),(6*s,73),(15*s,81),(13*s,100),(5*s,109),(0,159)],2)
            path(3,[(13*s,24),(27*s,57),(25*s,116),(16*s,134)],2,229)
            for k in range(3):
                y=27+13*k
                path(5,[(s*14,y),(s*5,y+5)],1)
                plate(2,[(s*22,y+34),(s*31,y+40),(s*22,y+45)],218,4)
        for radius,n in [(20,3),(16,5),(12,4)]:
            d.ellipse((36-radius,82-radius,36+radius,82+radius),fill=c(1,247),outline=c(n),width=2)
        for i in range(8):
            a=i*tau/8
            path(4,[(15*cos(a),90+15*sin(a)),(24*cos(a),90+24*sin(a))],2)
        plate(4,[(-7,90),(0,99),(7,90),(0,81)],252,5)
        path(5,[(0,110),(0,166)],2)
        path(4,[(0,12),(0,68)])
    else:
        p0=(0,6)
        for s in (-1,1):
            plate(2,[p0,(s*24,41),(s*17,130),(0,168)],213,4)
            plate(3,[p0,(s*12,60),(s*13,121),(0,167)],144,5)
            plate(1 if s==1 else 2,[p0,(s*30,75),(s*29,105),(s*17,94)],192,4)
            path(5,[(s*24,58),(s*17,131),(0,166)],1)
            path(3,[(s*9,61),(0,125),(s*17,106)])
        path(5,[(0,34),(0,155)],2,213)
        for i in range(4):
            y=41+20*i
            plate(1,[(0,y),(-7,y+11),(0,y+20),(7,y+11)],255,4)
            path(5,[(0,y+6),(0,y+14)],2)
    for i in range(36):
        y=r.uniform(10,150)
        x=r.choice([-1,1])*r.uniform(4.,22.)*sin(y*.019)
        d.point(p(x,y),c(5,r.randrange(92,223)))
    return im


def paint(atlas):
    for i in range(3):
        atlas['summon%d'%i]=roundel(i)
        atlas['chrysalis%d'%i]=leaf(i)
