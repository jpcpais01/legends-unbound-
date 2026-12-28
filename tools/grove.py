"""The living heart of the Broken Stair. Rotten heartwood and quartz sap."""
from math import cos, sin, pi
from atelier import off, mid, line, dot, poly, band, MOSS, LEAF, VIOLET, PLUM


def cluster(F,p,r,drape=False):
    for j in range(4):
        x=(j-1.6)*r*.47
        q=off(p,x,sin(x)*2)
        if drape:
            l=8+F.r.uniform(2,20)
            line(MOSS[1],q,off(q,-3,l*.41),off(q,0,l),w=3)
            line(MOSS[4],off(q,-1,0),off(q,-4,l*.39),off(q,1,l+3))
            for z in range(3,int(l),6):
                a=off(q,-3,z)
                dot(LEAF[4],a,2.4,1.3,LEAF[2])
        dot(MOSS[1],q,r*.48,4)
        dot(MOSS[3],off(q,-1,-2),r*.48,3)
        dot(MOSS[5],off(q,-3,-4),r*.31,2)
        dot(MOSS[6],off(q,-4,-5))
    for j in range(7):
        a=off(p,F.r.uniform(-r,r),F.r.uniform(-4,2))
        b=off(a,F.r.uniform(-3,4),-F.r.randint(4,9))
        d=band(a,b)
        poly(LEAF[F.r.randint(3,5)],a,d(.35,-2),b,d(.55,1))
        dot(MOSS[6],mid(a,b,.8))


def bud(p,size):
    for i in [3,0,1,2]:
        angle=pi*.5*i+.22
        b=off(p,size*cos(angle),size*sin(angle)*.78)
        dot(PLUM[5],b,size*.63,size*.59,PLUM[1])
        dot(VIOLET[6],off(b,0,-1),size*.29)
    dot(VIOLET[7],p,size*.38)
