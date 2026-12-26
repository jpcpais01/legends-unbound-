"""Cut stones and glass for the six districts.

The girdle, crown and pavilion all turn in three dimensions. The view and
the light remain fixed as different facets approach the player.
"""
from pathlib import Path
from math import cos,sin,pi,tau
from PIL import Image
import scenery as s
from scenery import gem, line, dot, oval, poly, glow, ink, pt
from sanctum import BRASS, BRONZE, GLASS, SEA, SUN
from botany import HEATHER

OUT=Path(__file__).resolve().parents[1]/'art'
GEM=['100f22','231133','471e66','7735b0','a140ea','ce63ff','f192ff','ffdaef']
MOON=['1b0e2d','230d37','371564','50288e','7850e6','b080ff','e2c6ff','fff7ff']
ROYAL=['130d28','280f2c','54122a','95154f','ce2242','f45652','ffb970','ffebbc']
PALETTE=[GEM,HEATHER,MOON,SUN,SEA,ROYAL]
DARK='090819'
LIGHT='fff6cf'


def jewel(kind,t):
    s.start(96,104,'stone')
    col=PALETTE[kind]
    # The purple, unmounted crystal is the common currency. The five
    # guardian jewels have a distinct cut, chased goldwork and an eye.
    sides=[5,5,7,6,6,8][kind]
    radius=[14,17,16,19,17,18][kind]
    high=[28,33,38,33,34,32][kind]
    teardrop=kind==1
    x,y=48,51
    wire=BRASS if kind in (3,5) else BRONZE
    def point(a,r,z):
        return pt(x+cos(a)*r, y+sin(a)*r*.42-z)
    def draw_face(pts,n,tilt,refraction):
        while n>pi:n-=tau
        value=max(1,min(6,round(3.2+tilt+1.6*cos(n-1.54)+1.*sin(n+.71)+1.2*cos(n*2-2.81))))
        # A small secondary face, tilted toward the light.
        spark=.5+.5*cos(n-2.19)
        border=col[max(1,value-2)]
        poly(pts,col[value],border)
        a,b,c=pts[:3]
        mid=s.morph(a,b,.44+.29*cos(n))
        split=s.morph(a,c,.4)
        gain=1 if refraction==0 else -2
        poly([s.morph(a,mid,.33),s.morph(c,mid,.72),split],col[max(1,min(7,value+gain))],None)
        if value>3:
            line([split,s.morph(c,mid,.61)],col[value-1])
        if spark>.8:line([a,b],col[min(7,value+1)])
        if spark>.92 and tilt>0:line([s.morph(a,b,.07),s.morph(a,b,.66)],LIGHT)
    # Back half of the mount, visible between the points of the gem.
    if kind:
        for i in range(-1,2):
            u=t+i*pi/3
            angle=u+.75
            for sign in (-1,1):
                off=sign*(25+4*cos(angle))
                reach=sign*(21+6*sin(angle))
                h=-2-23*(1 if i==1 else 0)
                c=wire[5] if i!=0 else wire[6]
                if kind==1:
                    a=(x+off*.9,y+h+4)
                    b=(x+off*.84,y-10)
                    s.tube([(x,y+21),a,(x+off*1.14,y-19),b],(3.5,.4),HEATHER)
                    if i==0:gem(*a,3,6,col[5])
                elif kind==2:
                    a=(x+reach*.9,y-22+i*16)
                    line([(x,y+27),a],wire[0],5)
                    line([(x,y+27),a],c,2)
                    gem(*a,4,8,col[6],wire[3])
                    dot(*a,LIGHT)
                elif kind==3:
                    a=(x+sign*(25+5*(i==0)),y+18*i+sign*3*cos(angle))
                    poly([(x+7*sign,y+18*i-10),a,(x+6*sign,y+16*i+13)],wire[3],DARK,3)
                    line([(x+10*sign,y+18*i-7),a],c,2)
                elif kind==4:
                    a=(x+off,y-12+i*11)
                    poly([(x+10*sign,y+18+i*5),a,(a[0]-sign*4,a[1]+13)],SEA[3],DARK,2)
                    line([(x+10*sign,y+18+i*5),a],SEA[6],2)
                else:
                    a=(x+sign*(24+3*i),y-23+14*i)
                    poly([(x+10*sign,y+7+6*i),a,(a[0]-4*sign,a[1]+19),(x+10*sign,y+13+8*i)],wire[3],DARK,2)
                    line([(x+10*sign,y+7+6*i),a],c)
                    dot(*a,LIGHT)
    sections=[]
    for j in range(sides):
        angle=t+j*tau/sides
        sections.append([point(angle,.0,high),point(angle,radius*.78,12 if teardrop else 6),
                         point(angle+.13,radius,-4 if teardrop else -6),
                         point(angle,.0,-high+2)])
    outline=[pt(x,y-high),min(sections,key=lambda q:q[1][0])[1],min(sections,key=lambda q:q[2][0])[2],
             pt(x,y+high-2),max(sections,key=lambda q:q[2][0])[2],max(sections,key=lambda q:q[1][0])[1]]
    poly(outline,col[2],DARK,5)
    for j in range(sides):
        angle=(t+(j+.5)*tau/sides)%tau
        if sin(angle)<-.07:continue
        one,two=sections[j],sections[(j+1)%sides]
        draw_face([one[2],two[2],one[3]],angle,-1.,1)
        draw_face([one[1],two[1],two[2],one[2]],angle,0.,0)
        draw_face([one[0],one[1],two[1]],angle,2.,0)
    line(outline[:3],col[6],2)
    line([outline[5],outline[0]],col[7])
    line([outline[3],outline[4]],col[4])
    if kind:
        # Gilded, hinged jaws and a tiny independent cabochon.
        for sign in (-1,1):
            a=point(t+sign*.8,radius*.26,1)
            b=(x+radius*sign,y-4)
            c=(x+sign*(radius+3),y-14)
            d=(x+sign*(radius-2),y+9)
            tip=(x+sign*2,y+26)
            for w,k in [(5,0),(3,4),(1,7)]:
                line([a,b,c],wire[k],w)
                line([d,tip],wire[k],w)
            gem(*d,3,5,LIGHT,wire[2])
        for r,h,c in [(8,13,DARK),(7,11,wire[5]),(5,9,col[2]),(3,6,col[6])]:gem(*a,r,h,c,None)
        gem(*a,1,3,LIGHT,None)
        gem(x,y+high-3,4,7,wire[5])
        dot(x,y+high-5,LIGHT)
        if kind==5:
            for j in (-1,0,1):
                a=(x+j*12,y-36+5*abs(j))
                poly([(x+j*6-7,y-23),a,(x+j*6+7,y-23)],wire[4])
                gem(*a,3,6,wire[7])
    u=sin(t+.6)*7
    line([(x+u-2,y-13),(x+u+2,y-5)],LIGHT,2)
    dot(x+u+2,y-4,'ffcccc')
    glow(x,y,17,col[4],.13)
    return s.im


def tonic(t):
    s.start(96,104,'tonic')
    x=48
    oval(x,60,22,'221629',23,ink,4)
    oval(x,60,20,'65294a',21,'b8867a')
    oval(x,59,17,'351331',20,'e4c695')
    # Ruby liquid, with a rotating meniscus, bubbles and glass.
    points=[(x+17*cos(a),59+18*sin(a)) for a in [i*pi/40 for i in range(41)]]
    dy=3*sin(t)
    upper=[(x-17+34*i/21,58+dy*(i/10.5-1)-3*sin(i*pi/21)) for i in range(22)]
    poly(points+upper,'b4153d','6e1839')
    line(upper,'ffa577',2)
    oval(46,66,12,'df2040',8)
    oval(46,66,9,'ff4850',5)
    oval(44,65,6,'ff844e',4)
    for i in range(3):
        q=(.23+i*.41+t/tau)%1.
        a=(46+cos(t+i*4.1)*9,66-11*q)
        oval(*a,1+.69*q,'ffca9b')
    poly([(37,46),(40,22),(55,22),(59,46)],'734a4d',ink,2)
    poly([(42,46),(44,22),(54,22),(55,46)],'473040',None)
    line([(45,45),(45,32)],'f8b37c',2)
    for k in (0,1):
        a,b=34+5*k,28+12*k
        for off,w,c in [(0,6,ink),(0,4,BRONZE[4]),(-1,2,BRONZE[6])]:
            line([(a,b+off),(96-a,b+off)],c,w)
    poly([(42,25),(40,17),(56,17),(54,25)],'a96437',ink)
    oval(x,17,9,'a56b3b',4,ink,2)
    oval(x,16,6,'d59247',2)
    line([(44,16),(49,14)],'ffe292',2)
    for side in (-1,1):
        # A very small stopper chain and a broad plated rim hold the glass.
        q=[(x,y) for x,y in [(48,79),(48+side*13,78),(48+side*19,71),(48+side*22,59),(48+side*18,53)]]
        for k,w in [(0,6),(4,4),(6,2)]:line(q,BRASS[k],w)
    gem(48,76,6,11,BRASS[4])
    gem(48,74,4,8,BRASS[6],None)
    gem(48,74,2,4,GLASS[3],None)
    oval(37,52,4,'fff5ca',3)
    line([(32,54),(35,49),(39,47)],'f2d8af',2)
    line([(61,63),(63,56)],'ffba91',2)
    glow(45,63,12,'fb153b',.37)
    return s.im


if __name__=="__main__":
    atlas=Image.new("RGBA",(1920,728))
    for k in range(7):
        for j in range(20):
            angle=tau*j/20
            cel=jewel(k,angle) if k<6 else tonic(angle)
            atlas.paste(cel,(96*j,104*k))
    atlas.save(OUT/'jewels.png',optimize=True)
