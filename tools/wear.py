"""Final painted accents on the flags. All are generated from the floor
field at build time, including the little raised shoots in the green joints.
"""
from random import Random
from math import sin, cos, pi, tau
from PIL import ImageDraw

from plan import COURTS, NESTS, ANCHOR


def colour(base,bias):
    return tuple(max(3,min(241,round(x+bias))) for x in base[:3])


def paint(surface):
    d=ImageDraw.Draw(surface)
    rng=Random(60124)
    U,R,C=rng.uniform,rng.randint,rng.choice
    def mark(x,y):
        if x<4 or y<6 or x>=surface.width-6 or y>=surface.height-7:return
        c=surface.getpixel((x,y))
        if not c[3]:return
        return c[:3]

    def crack(x,y,c,length):
        sign=C((-1,1))
        v=C((-1,1))
        p=(x,y)
        for k in range(length):
            if k%5==4:sign*=-1
            q=(p[0]+R(-3,6)*sign,p[1]+R(1,4)*v)
            if not mark(*q):break
            d.line([p,q],colour(c,-R(22,37)))
            if k%3==0:
                d.line([(p[0],p[1]+1),(q[0],q[1]+1)],colour(c,12))
            if k%4==1:
                b=(p[0]+R(-8,8),p[1]+R(-7,7))
                d.line([p,b],colour(c,-R(11,28)))
                d.point((b[0]+1,b[1]),colour(c,-31))
            p=q

    def tuft(x,y,c,depth):
        shadow=colour(c,-22)
        d.line([(x-depth//3,y+1),(x+depth,y+2)],shadow,2)
        for n in range(R(4,8)):
            a=U(-1.36,1.18)
            h=depth*U(.43,1.27)
            dx=.85*h*sin(a)
            dy=h*cos(a)
            k=(x+R(-2,2),y+R(-1,1))
            p=(x+dx*.38-1,y-dy*.61)
            v=(x+dx-(1.4 if a<0 else -.76),y-dy)
            d.line([k,p,v],shadow,2)
            d.line([(k[0],k[1]-1),p,v],colour(c,R(7,22)))
            if n%2==0:d.point(v,colour(c,35))

    def patch(x,y,c,palette):
        # A low rosette covers the wet joints. A few chips interrupt
        # the edge and catch one highlight along the high side.
        r=R(5,15)
        for k in range(r*2):
            u,v=x+R(-r,r),y+R(-r//2,r//2)
            z=mark(u,v)
            if not z:continue
            base=colour(c,R(-13,13))
            h=R(1,3)
            d.line([(u-h,v),(u+h,v+1)],colour(base,-14),2)
            d.line([(u-h,v),(u+h,v-1)],base,2)
            if k%3==0:
                d.line([(u-h,v-1),(u,v-1)],colour(base,14))
            if k%17==0:
                chip=C(palette)
                d.polygon([(u-2,v),(u,v-2),(u+3,v),(u,v)],chip)
                d.point((u,v),colour(chip,29))
        if R(0,4)>1:
            tuft(x,y,c,R(4,9))

    petals=[[(148,97,48),(117,119,63)],[(141,69,154),(177,115,174)],
            [(140,71,35),(164,99,49)],[(86,136,135),(147,139,92)],
            [(158,34,72),(105,35,51)],[(189,123,53),(166,106,38)],
            [(222,139,145),(244,135,174)],[(114,161,205),(145,114,195)]]
    mosses=[(48,62,38),(46,46,74),(78,45,34),(32,64,59),(58,38,53),(37,70,43),(32,76,71),(39,44,58)]
    for j,(u,v,r) in enumerate(COURTS+NESTS):
        index=j if j<len(COURTS) else [1,2,5][j-len(COURTS)]
        cx=ANCHOR[0]+u-v
        cy=ANCHOR[1]+(u+v)*.5
        for _ in range(round(1620*(r/319)**2)):
            du,dv=U(-r,r),U(-r,r)
            at=max(abs(du),abs(dv))/r
            if at<.48 and index!=5:continue
            x,y=round(cx+du-dv),round(cy+(du+dv)*.5)
            c=mark(x,y)
            if c is None:continue
            base=mosses[index]
            delta=sum((p-q)**2 for p,q in zip(c,base))
            if delta<740:
                b=colour(base,R(-5,11))
                if R(0,5)==1:patch(x,y,b,petals[index])
                elif R(0,3)==1:tuft(x,y,b,R(3,10))
                else:
                    for _ in range(4):
                        m,n=x+R(-4,4),y+R(-2,3)
                        d.line([(m,n),(m+2,n-1)],colour(b,R(-6,19)))
            elif R(1,180)==1:
                crack(x,y,c,R(4,9))
        # Elliptical sprays of small petals suggest a breeze and avoid a
        # uniform field of coloured noise.
        for k in range(R(3,8)):
            origin=U(.3,1.)*r
            angle=U(0,tau)
            xx=cx+origin*1.14*cos(angle)
            yy=cy+origin*.57*sin(angle)
            for _ in range(R(6,17)):
                x=round(rng.gauss(xx,24))
                y=round(rng.gauss(yy,7)+.39*(x-xx))
                c=mark(x,y)
                if c is None:continue
                tone=colour(C(petals[index]),R(-31,11))
                d.line([(x-2,y+2),(x+2,y+1)],colour(c,-23),2)
                d.line([(x-2,y+1),(x+1,y-1)],tone,2)
                d.point((x-1,y),colour(tone,34))
