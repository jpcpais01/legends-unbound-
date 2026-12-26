"""An illuminated cutting edge, a moon swallow and a piece of the night sky.

All drawing is in integer pixels. The wing of the swallow is a small
articulated fan with independent primaries and a flexing wrist. The broad
sun blade and the comet have travelling knots of pigment along their edges.
"""
from math import cos, sin, tau, pi
from random import Random

from PIL import Image, ImageDraw

import pigment

# Twenty-four frames of each cast, sixteen headings and phases of flight.
PAGE=(1280,2584)
FERROUS="311637 641a39 ac1e2b f44426 ff7524 ffaa2d ffe479 fffad2 fffff6 f44770"
GLACIAL="11183c 27246a 2739bd 3785f5 4cddfa 81ffef c9ffff fffffc ffc07a ffef9a"
COMET="160e35 3a155d 5520ac 9739dd e34de4 ff86bc ffe083 fff8ac fffff4 6698ff"


class Box:
    def __init__(self,w,h,ink):
        self.art=Image.new("RGBA",(w,h))
        self.inks=[tuple(bytes.fromhex(c)) for c in ink.split()]
        self.pen=ImageDraw.Draw(self.art)
    @staticmethod
    def pts(path):
        return [(round(x),round(y)) for x,y in path]
    def face(self,k,*path,a=255):
        self.pen.polygon(self.pts(path),self.inks[k]+(a,))
    def line(self,k,*path,w=1,a=255):
        self.pen.line(self.pts(path),self.inks[k]+(a,),width=w)
    def star(self,p,r,k=8):
        x,y=p
        self.face(k,(x,y-r),(x+1,y-1),(x+r*.86,y),(x+1,y+1),(x,y+r),(x-1,y+1),(x-r*.86,y),(x-1,y-1))


def scythe(frame):
    b=Box(160,216,FERROUS)
    v=frame/24
    f=tau*v
    r=Random(1379)

    def crest(u,s=0):
        return 132.-61.*u*u-s,108.+94.*u
    # Ragged silk on the concave side of the arc, material moving from
    # the centre to the horns. Leave roughly a third as open negative space.
    for side in (-1,1):
        for j in range(19):
            u=(r.random()+v)%1
            L=r.uniform(49,103)*(.32+.68*sin(pi*u)**.72)
            h=r.uniform(2,7)*sin(pi*u)**.5
            top=[]
            low=[]
            for n in range(19):
                t=n/18.
                x,y=crest(u*side,L*t)
                y+=side*(t*t*9*(1.-u*u)+6.*sin(t*(4+j%3)+j+f)*t)
                width=h*(1.-t)**1.25
                top.append((x,y-width))
                low.append((x,y+width))
            b.face([2,3,9,4,3][j%5],*top,*low[::-1],a=[70,100,154,197][j%4])
            if j%2:b.line(5,*top[:12],a=154)
    for k,start,w,opacity in [(2,-6.,27,154),(3,-3.,23,197),(4,-2.,17,255),(5,.0,14,255),(6,2.,10,255),(7,3.,5,255),(8,4.,2.,255)]:
        outer=[]
        inner=[]
        for i in range(-73,74):
            u=i/73
            power=1.-u**2
            y=start*power
            z=w*power*(1.+.118*sin(f*2+14*u)+.054*cos(f*3.-21.*u))
            outer.append(crest(u,y))
            inner.append(crest(u,y+z))
        b.face(k,*outer,*inner[::-1],a=opacity)
    # Echoes, feathering and the fine edge of the forge.
    for j in range(5):
        phase=f+j*1.25
        for sign in (-1,1):
            t=(.23*j+v)%1
            pts=[]
            for n in range(19):
                u=(t+.16*n/18)%1.05
                if u<t or u>1.:break
                pts.append(crest(sign*u,(28.+j*3)*(1.-u*u)+4*sin(phase+u*5.)))
            if len(pts)>1:b.line(6 if j%2 else 4,*pts,a=197)
    for j in range(37):
        u=(v+r.random())%1
        g=r.uniform(-.91,.91)
        x,y=crest(g,u*r.uniform(47.,109.))
        y+=sin(j+4.*u)*6.
        b.line([4,5,7][j%3],(x,y),(x+2+10.*sin(pi*u),y-6.*g),a=197)
        if j%9==0 and .17<u<.79:b.star((x,y),4,7)
    for sign in [-1,1]:
        t=(v+.22*sign)%1
        b.star(crest(sign*t,4.),3.+4.*sin(pi*t))
        # A small golden hook in each trailing tip.
        b.line(6,crest(sign*.906,6.),crest(sign,2.),crest(sign*1.024,14.))
    return b.art


def swallow(heading,frame):
    b=Box(80,76,GLACIAL)
    t=tau*frame/16
    u=heading*pi/8.
    # Turn at the hips, with a supple division between arm and hand
    # through the upstroke. Fold the long tips slightly on the return.
    arm=1.13*cos(t)-.05
    wrist=1.11*cos(t-.78)-.11
    primary=1.34*cos(t-1.11)-.05
    tail=.22*cos(t+.69)
    center=2.4*sin(t)

    def q(x,y,z):
        return (40.+x*cos(u)-y*sin(u),38.+(x*sin(u)+y*cos(u))*.665-z*.91+center*.91)
    def wing(side):
        far=side*cos(u)<.0
        bend=side*.09*sin(t-.76)
        shoulder=(4.,side*2.,1.)
        elbow=(6.3,side*(3.+7.*cos(arm)),1.+7.*sin(arm))
        hand=(3.+cos(wrist+bend)*4.7,elbow[1]+side*8.6*cos(wrist),elbow[2]+8.6*sin(wrist))
        s,e,h=q(*shoulder),q(*elbow),q(*hand)
        root=q(-5.,side*1.,.0)
        edge=q(-6.,elbow[1],elbow[2]*.63)
        b.face(2,root,s,e,h,edge)
        b.face(3 if far else 4,s,e,h,root)
        b.line(5 if far else 7,s,e,h,w=2)
        for i in range(8,-1,-1):
            v=i/8
            A=primary-.24*v+bend
            L=(15.-7.*v)*(.92+.08*cos(t+1.))
            start=tuple(hand[j]+(elbow[j]-hand[j])*v for j in range(3))
            # The near and far fans use opposite depth order, but the
            # upright feathers share the colder upper-edge light.
            a=q(*start)
            tip=q(start[0]-L*(.53+.67*v)-2*v,start[1]+side*L*cos(A),start[2]+L*sin(A)-v)
            c=q(start[0]-L*(.31+.46*v)-3.,start[1]+side*L*.51*cos(A),start[2]+L*.51*sin(A)-1.)
            heel=q(start[0]-4.,start[1],start[2])
            b.face((1 if far else 2) if i%2 else 3,a,tip,c,heel)
            b.line(4 if far else 5,a,tip)
            if i<4:b.line(5 if far else 7,(a[0]*.37+tip[0]*.63,a[1]*.37+tip[1]*.63),tip)
        b.line(6,s,e,h)
    rear=-1 if cos(u)>0 else 1
    wing(rear)
    for sign in [-1,1]:
        root=q(-3.,.0,1.)
        streamer=q(-32.,sign*(10.+3.*sin(t)),tail*28.)
        kink=q(-16.,sign*6.,1.+tail*8.)
        b.face(2,root,kink,streamer,q(-13.,sign,1.+tail*5.))
        b.line(4,root,kink,streamer)
        b.line(7,root,q(-14.,sign*4.,1.+tail*12.))
    verts=[q(13.,0.,1.),q(7.,4.,.0),q(-2.,4.,-.7),q(-14.,.0,1.),q(-2.,-4.,-.7),q(8.,-3.,1.)]
    b.face(3,*verts)
    b.line(2,q(10.,0.,1.),q(-9.,0.,1.),w=5)
    b.line(6,q(-11.,.0,1.),q(9.,0.,2.),w=2)
    b.line(8,q(11.,.0,2.),q(18.,.0,2.),w=2)
    b.line(7,q(6.,0.,2.),q(11.,0.,2.),w=5)
    eye=q(10.,-rear*2.,3.)
    b.line(0,eye,(eye[0]+1,eye[1]),w=2)
    wing(-rear)
    b.star(q(-1.,.0,3.),4,9)
    return b.art


def meteor(frame):
    b=Box(160,240,COMET)
    v=frame/24
    f=tau*v
    r=Random(311)
    # A true falling-star shape. A pair of swept wings spiral about
    # the long axis, separated by a nearly white sliver of crystal.
    def place(x,y):return (80.+x,218.-y)
    for j in range(19):
        h=r.uniform(141.,211.)
        slope=r.uniform(-.25,.25)
        start=r.uniform(-19.,19.)
        flank=r.choice([-1,1])
        speed=r.randint(1,3)
        upper=[]
        lower=[]
        for i in range(34):
            t=i/33.
            center=start*(1.-t)+slope*t*h+flank*(7.+t*9)*sin(t*12.-f*speed+j)*t
            radius=sin(pi*(t**.63))**1.55*(7.6 if j%3 else 13.)
            upper.append(place(center+radius,t*h))
            lower.append(place(center-radius,t*h))
        b.face([1,2,3,4,9][j%5],*upper,*lower[::-1],a=[70,100,154,197][j%4])
        if j%4==0:b.line(4,*upper[7:18],w=2,a=197)
    for j in range(39):
        t=(v+r.random())%1
        g=r.uniform(-57.,57.)
        x=(.71+.29*t)*g+sin(t*7.+j)*4.
        y=189.*t+6
        b.line([4,3,5,7,9][j%5],place(x,y),place(x,y+14.*sin(t*pi)),w=1+j%2,a=197)
        if j%7==0 and .17<t<.89:b.star(place(x,y),3.7)
    for r0,k,offset in [(23,3,0),(19,4,6),(15,5,12),(9,6,17),(5,7,22)]:
        path=[]
        for side in (-1,1):
            for i in range(31):
                t=(i if side<0 else 30-i)/30.
                x=r0*side*(1.-t)**1.17*(1.+.21*sin(t*16.-2.*f))
                path.append(place(x,(161.-offset)*t+12))
        b.face(k,*path)
    b.line(8,place(0,0),place(0,124),w=2)
    for j in range(2):
        for i in range(23):
            n=i/23.
            a=tau*(v*2-n+j*.5)
            if cos(a)<.0:continue
            u=sin(a)*26.*(1.1-.66*n)
            t=n+1./23
            w=sin(a-tau/23)*26.*(1.1-.66*t)
            b.line(6 if j==0 else 9,place(u,19.+132.*n),place(w,19.+132.*t),w=3)
    for width,k in [(19,1),(17,6),(15,4),(12,2),(9,3)]:
        vertices=[place(width*sin(f+i*tau/6),10.+width*cos(f+i*tau/6)) for i in range(6)]
        b.face(k,*vertices)
    for i in range(6):
        a=f+i*tau/6
        b.line(5,place(6.*sin(a),10.+6.*cos(a)),place(16.*sin(a),10.+16.*cos(a)),w=2)
    b.star(place(0,10),14,8)
    b.star(place(0,10),7,6)
    b.star(place(0,10),5,7)
    return b.art


def sheet():
    img=Image.new("RGBA",PAGE)
    for i in range(24):
        img.paste(scythe(i),(160*(i%8),216*(i//8)))
        img.paste(meteor(i),(160*(i%8),1864+240*(i//8)))
    for i in range(16):
        for j in range(16):img.paste(swallow(i,j),(80*i,648+j*76))
    for w,h,xs,ys,top in [(160,216,8,3,0),(80,76,16,16,648),(160,240,8,3,1864)]:
        for i in range(xs):
            for j in range(ys):
                x,y=i*w,top+j*h
                left,up,right,down=img.crop((x,y,x+w,y+h)).getbbox()
                assert min(left,up,w-right,h-down)>1
    return img


def scar():
    # The sextant contracts onto the actual point of impact. The last
    # two frames share a jagged set of cracks, hot above scorched stone.
    maps=[Box(258,258,COMET) for i in range(4)]
    def at(angle,r):
        return 129.+r*cos(angle),129.+r*sin(angle)
    pen=maps[0]
    for j in range(6):
        a,b=j*pi/3,(j+1)*pi/3
        m=(a+b)*.5
        for radius,k in [(108,5),(113,3),(117,7)]:
            p=[at(a+.041+i*(b-a-.082)/20,radius) for i in range(21)]
            pen.line(k,*p,w=2 if k==3 else 1)
        pen.line(4,at(a,108),at(m,91),at(b,108))
        pen.star(at(a,114),8,6)
        pen.star(at(a,114),4,8)
        pen.line(9,at(a-.07,107),at(a,96),at(a+.07,107))
        for i in range(1,6):
            w=a+i*pi/18
            pen.line(5,at(w,104),at(w,96 if i==3 else 101),a=182)
        arm=maps[1]
        arm.face(3,at(a,81),at(a-.35,29),at(a,39),at(a+.35,29),a=188)
        arm.line(5,at(a-.35,29),at(a,81),at(a+.35,29))
        arm.line(6,at(a,48),at(a,81),w=2)
        arm.line(9,at(a,39),at(b,39),w=3)
        arm.line(8,at(a+.36,26),at(m,35),at(b-.36,26))
        arm.star(at(a,81),5)
        arm.star(at(a,18),4,6)
    maps[1].star((129,129),14,8)
    rng=Random(71811)
    for i in range(16):
        a=tau*(i+rng.random()*.49)/16
        end=rng.uniform(66.,115.)
        prev=(129,129)
        for j in range(1,9):
            b=a+rng.uniform(-.135,.135)
            r=end*j/8
            now=at(b,r)
            maps[2].line(0,prev,now,w=max(2,8-j))
            maps[3].line([7,6,6,6,5,4,3,9][j-1],prev,now,w=max(1,6-j))
            if j in (3,6):
                tip=at(a+.24,r*1.14)
                maps[2].line(0,prev,tip,w=3)
                maps[3].line(5,prev,tip)
            if j in (3,4,6):
                p=at(a+.10,r)
                maps[2].face(0,p,(p[0]+4,p[1]+1),(p[0]+2,p[1]+5))
                maps[3].line(5,p,(p[0]+4,p[1]+1))
            prev=now
    sheet=Image.new("RGBA",(516,516))
    for j,im in enumerate(maps):
        sheet.paste(im.art,(258*(j%2),258*(j//2)))
    sheet.save(pigment.ART/"starstone.png",compress_level=8)


if __name__=="__main__":
    scar()
    pigment.publish(sheet(),"canticle")
