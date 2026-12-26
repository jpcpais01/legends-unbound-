"""The four thresholds, painted in two elevations and a free moving seal.

The two leaves and floating key always meet at the centre of the passage.
Their pivots sit on the same half-pixel slope as the walkable viaducts.
"""
from math import cos, sin, tau, pi

import scenery as s
from scenery import block, gem, crystal, oval, tube, line, dot, ink, glow, poly, pt
from sanctum import BRASS, BRONZE, IRON, GLASS, SUN, SEA
from botany import leaf, HEATHER, FERN, JADE, ORCHID

NAME = ["luna", "ember", "dew", "king"]
COLOR = [ORCHID, SUN, SEA, GLASS]
METAL = [IRON, BRASS, BRONZE, BRONZE]
PEARL = ["ffe7f9", "fffac2", "eaffff", "ffedd3"]
WINE = ["181324", "281a3c", "453259", "67436f", "8a5a87", "e396cf", "f7cee0"]
BLACKTHORN = ["0c111e", "181621", "2e1d29", "4e2630", "783b38", "a35f48", "eea361"]


def plate(x, y, w, h, metal=BRONZE):
    pts = [(x-w,y), (x,y-h), (x+w,y), (x,y+h)]
    poly(pts,metal[1],ink,2)
    line(pts[:3],metal[5])
    line(pts[2:]+[pts[0]],metal[3])
    line([(x-w+2,y),(x,y-h+3),(x+w-2,y)],metal[4])


def rosette(x,y,r,petals,pal,angle=0):
    for i in range(petals):
        a=angle+i*tau/petals
        leaf(x,y,r*cos(a),r*sin(a),r*.27,pal,5-i%2)
    oval(x,y,r*.33,pal[4],e=pal[0])
    oval(x,y,r*.23,pal[6])
    dot(x,y-1,pal[7])


def sill(slot, side):
    # Local x=0 sits over the centre join. The half towards the camera
    # has the larger Y datum. Do not reverse a painted leaf to obtain it.
    name=NAME[slot]+("west" if side<0 else "east")
    s.start(148,176,name)
    slope=-.5 if slot==0 else .5
    metal=METAL[slot]
    color=COLOR[slot]
    def p(i,z):
        x=(i-55)*side
        return pt(x+74,123+slope*x-z)
    def bar(points,size,col=metal):
        for dy,w,c in [(0,size+2,ink),(0,size,col[2]),(-1,max(1,size-3),col[3]),
                       (-size*.32,2,col[4]),(-size*.4,1,col[5])]:
            line([(x,y+dy) for x,y in points],c,w)
    # The low lip, then an open silhouette unique to each destination.
    if slot in [1,3]:
        bar([p(0,6),p(98,6)],9)
        bar([p(0,14),p(96,14)],5)
        for j in range(7):
            x=8+13*j
            if slot==1:
                h=round(34+19*cos(j*pi/5.5)**2+15*(j%3==0))
                # Organ pipes with flared collars, mica pinholes and
                # brass registers. A narrow thread of orange shows inside.
                bar([p(x,9),p(x,h)],8,BRASS)
                a,b=p(x,h)
                for z,w in [(0,6),(4,5),(h-15,4)]:
                    line([(a-w,b+z),(a+w,b+z)],ink,5)
                    line([(a-w,b+z),(a+w,b+z)],BRASS[4],3)
                    line([(a-w,b+z-1),(a+w,b+z-1)],BRASS[6])
                oval(a,b-2,5,BRASS[1],2,BRASS[5])
                line([p(x,20),p(x,h-9)],color[4],2)
                if h>41:line([p(x,27),p(x,h-9)],color[6])
                if j%2==1:
                    plate(a,b+11,5,9)
                    gem(a,b+11,2,5,color[5],None)
            else:
                h=round(41+27*sin(j*.91+1.23)**2)
                bar([p(x,8),p(x,h-6)],6,IRON)
                a,b=p(x,h)
                crystal(a,b+8,a+(2 if j%2==1 else -1),b-14,6,GLASS)
                plate(a,b+13,5,6,BRONZE)
                dot(a,b+13,GLASS[6])
        bar([p(j,31-12*sin(pi*j/96)) for j in range(0,98,2)],6)
        for j in range(5):
            x,y=p(10+19*j,31-12*sin(pi*(10+19*j)/96))
            gem(x,y,4,7,metal[4])
            gem(x,y,2,4,color[5],None)
            dot(x,y-1,PEARL[slot])
    # Thorn twines around a left or right-handed scroll. The garden
    # stays airy and hazy jade. The vault is denser, with dried briars.
    if slot!=1:
        bark=[WINE,IRON,JADE,BLACKTHORN][slot]
        n=6 if slot==0 else 5 if slot==2 else 3
        for j in range(n):
            angle=.5+3.03*j+side*.4
            z0=14+6*j if slot!=3 else 15+8*j
            if slot==2:z0=16+4*j
            path=[p(104-9*k,z0+sin(angle+k*.67)*15+max(0,k-8)*3) for k in range(13)]
            tube(path,(s.R.uniform(4.5,8),1.3),bark)
            for k in range(1,11,2):
                at=p(104-9*k,z0+sin(angle+k*.67)*9)
                up=s.R.randint(9,24)
                dx=s.R.randint(-12,10)
                if slot==2:
                    leaf(*at,dx*1.6,-up,6,JADE if j%2 else FERN,4)
                elif slot==0:
                    leaf(*at,dx*.8,-up,4,WINE,4)
                else:
                    x,y=at
                    poly([(x+5,y+5),(x+dx,y-up),(x-3,y)],bark[2])
                    line([(x-3,y),(x+dx,y-up)],bark[4])
        if slot==2:
            for j in range(13):
                k=5+j*7
                z=23+int(sin(.44+j*.69)*12)
                x,y=p(k,z)
                dx=-side*s.R.randrange(6,23)
                h=s.R.randint(10,26)
                leaf(x,y,dx,-h,s.R.randint(4,8),JADE if j%2 else FERN,5)
                if j in [1,5,6,9,10]:
                    rosette(x,y-h+4,s.R.randint(6,9),6,HEATHER if j in [6,10] else SEA,j)
            for k in (3,37,44,74):
                a,b=p(k,14)
                tube([(a,b),(a+7,b+2),(a+6,b+18),(a+1,b+21)],(1.7,.3),FERN)
        if slot==0:
            for j in range(5):
                x,y=p(5+18*j,35+11*sin(.3+j*.9))
                top=y-s.R.randint(11,30)
                crystal(x,y,x+side*4,top,5,s.AMETHYST)
                if j%2:
                    gem(x+side*2,top-5,1.5,3.8,PEARL[slot],None)
    else:
        s.pipe([p(101,38),p(71,61),p(30,13),p(7,50)],4,BRASS)
    # End fittings remain mechanically distinct from the gate leaf.
    x,y=p(97,-5)
    block(x,y,15,10,15,'423c48',side,1)
    block(x,y-9,11,19,11,metal[2],side,1)
    block(x,y-28,14,6,14,metal[4],side,1)
    for sx in (-7,0,7):
        line([(x+sx,y-13),(x+sx,y-30)],metal[4],2)
        line([(x+sx-1,y-14),(x+sx-1,y-26)],metal[5])
    plate(x,y-20,6,10)
    gem(x,y-20,3,6,color[5],None)
    gem(x,y-21,1,3,color[7],None)
    if slot==2:
        for j in range(-2,3):
            leaf(x,y-35,j*9,-34+10*abs(j),6,JADE if j%2 else SEA,5)
        rosette(x,y-48,9,7,HEATHER)
    else:
        crystal(x,y-37,x,y-79 if slot==3 else y-67,10,
                [s.AMETHYST,s.AMBER,SEA,GLASS][slot])
        for k in (-1,1):
            leaf(x+k*3,y-35,k*12,-20,4,metal,4)
        line([(x-10,y-37),(x,y-34),(x+10,y-37)],BRONZE[5],2)
    dot(x,y-56,PEARL[slot])
    glow(x,y-51,18,color[4],.31)
    s.finish(1.15)


def heart(slot):
    # The seals float free from their leaves as the court awakens.
    s.start(108,112,'binding' if slot==0 else NAME[slot]+'seal')
    color=COLOR[slot]
    x,y=54,56
    def rim(angle,r):
        return pt(x+.83*r*cos(angle),y+r*sin(angle))
    if slot in [0,1]:
        for j in range(12):
            a=pi*.5+j*tau/12
            r=41-(j%2)*6
            if slot==0:
                gem(*rim(a,r),3 if j%3==0 else 2,6 if j%3==0 else 3,color[5])
            else:
                poly([rim(a-.17,26),rim(a,r+6),rim(a+.17,26)],BRASS[4])
                poly([rim(a-.17,30),rim(a,r+5),rim(a,30)],BRASS[6],None)
        for r,i in [(31,0),(29,5),(27,2),(25,4),(24,1)]:
            oval(x,y,r*.84,BRONZE[i],r)
        for j in range(12):
            a=j*tau/12
            dot(*rim(a,28),BRONZE[7])
        if slot==0:
            # Crescent of open silver with an amethyst over the gap.
            for x0,y0,r,c in [(0,0,20,'6524ad'),(-1,-1,19,'cb8af6'),
                (-1,-2,18,'f4deff'),(5,-5,16,'392362'),(6,-6,16,'231933')]:
                oval(x+x0,y+y0,r*.82,c,r)
            gem(x+5,y-3,8,15,color[4],color[5])
            gem(x+5,y-3,5,11,color[6],None)
            gem(x+5,y-3,2,7,color[7],None)
            line([(x-5,y-3),(x+15,y-3)],color[6])
        else:
            for j in range(8):
                a=tau*j/8
                for c,p in [(BRASS[4],0),(BRASS[6],1)]:
                    poly([rim(a,22),rim(a+(.29 if p else -.29),10),rim(a,3)],c,None)
            for k,c in [(12,1),(10,4),(8,5),(6,6),(4,7)]:oval(x,y,k*.83,color[c],k)
            gem(x,y,3,16,PEARL[slot],None)
    if slot==2:
        for i in range(2):
            for j in range(7):
                a=j*tau/7-pi/2+i*.47
                r=36-i*11
                leaf(x,y,.99*r*cos(a),r*sin(a),10,JADE if not i else SEA,4+i)
        for k in [-1,1]:
            tube([(x+k*9,y+8),(x+k*38,y-4),(x+k*44,y-23),(x+k*41,y-33)],(3,.5),BRONZE)
            for i in range(3):
                leaf(x+k*32,y-i*5-5,k*(12-i*5),-9-i*3,3.8,JADE,5)
        for k in [-2,-1,0,1,2]:
            leaf(x,y+21,k*12,-60+17*abs(k),9,SEA if k else JADE,5)
        for sign in (-1,1):
            leaf(x,y+22,sign*27,-20,7,BRONZE,5)
            leaf(x,y+19,sign*18,-21,6,SEA,5)
        gem(x,y-3,9,21,'216660',BRONZE[6])
        gem(x,y-4,7,17,SEA[5],None)
        gem(x,y-5,4,13,PEARL[2],None)
    if slot==3:
        for k in (-1,1):
            for i in range(4):
                points=[(x+k*(6+i*2),y+18-i*6),(x+k*(36+4*i),y-6-i*11),
                        (x+k*(32+4*i),y+8-i*10),(x+k*(9+i*2),y+24-i*6)]
                poly(points,BRONZE[3])
                line(points[0:2],BRONZE[6],2)
                line(points[1:3],GLASS[3])
        plate(x,y+3,18,44)
        for k in [-1,1]:
            leaf(x,y-6,k*24,-33,8,BRONZE,5)
            leaf(x,y+11,k*22,-24,7,BRONZE,4)
        plate(x,y-2,14,30)
        gem(x,y,10,26,GLASS[3],None)
        gem(x,y-2,8,21,GLASS[4],None)
        gem(x,y-2,6,15,GLASS[5],None)
        gem(x,y-2,3,10,PEARL[3],None)
        gem(x,y-37,5,10,GLASS[5])
        gem(x,y-38,3,7,GLASS[7],None)
    glow(x,y,26,color[5],.26)
    s.finish(.89)


def thresholds():
    for i in range(4):
        for k in [-1,1]:sill(i,k)
        heart(i)


if __name__=="__main__":
    thresholds()
