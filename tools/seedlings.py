"""Falling bracts, fern tips and luminous spores, viewed edge-on in flight."""
from pathlib import Path
from math import sin,cos,tau
from PIL import Image,ImageDraw

ROOT=Path(__file__).resolve().parents[1]
# Midrib, underside, upper surface, wet edge, filament
INK=[
    ['1e402e','194542','348263','88bd69','bcf495'],
    ['183043','153645','247162','47aca4','a5eccb'],
    ['5f1c44','b32952','ef5b70','ffac80','fff8cd'],
    ['54246e','7b3d9d','be6de0','ecaaff','fffde3'],
    ['18465e','1e878d','53cbba','aaffdf','ffffd8'],
    ['7e2828','a34328','f48532','ffb85a','fffbb4'],
    ['854431','ea783d','ffbe6c','fffbad','ffffe3'],
    ['0c5960','3bbc9e','78ffd5','dbffb4','ffffee'],
    ['422a80','8655af','bf80db','f9abff','fff8d2']]


def floret(d,slot,k):
    shade=['#'+v for v in INK[slot]]
    # Turn around the long axis. What falls is a curled petal with
    # a vein on its back. Neither view is a reflected front.
    u=k*tau/24.
    rot=.138+u if slot<6 else 2.*u
    c,s=cos(rot),sin(rot)
    a,b=cos(2*u),sin(2*u)
    def point(x,y,z=0):
        v=x*a-z*b
        t=y+.29*(b*x+a*z)
        return round(k*24+12+c*v-s*t),round(slot*24+12+s*v+c*t)
    def line(col,*points):
        d.line([point(*p) for p in points],shade[col])
    def fill(col,*points):
        d.polygon([point(*p) for p in points],shade[col])
    if slot<2:
        for i in range(-2,3):
            y=i*2.7
            t=4.7-.41*i*i
            for sign in (-1,1):
                q=(t*sign,y-3,1.15+.23*i)
                fill(2 if a>0 else 1,(0,y-1),q,(.7*sign,y+2))
                line(3 if a>0 else 2,(0,y+.6),q)
        line(1 if a<0 else 4,(0,8),(0,-5),(.1,-8,2))
    elif slot<6:
        fill(1 if a<0 else 0,(0,7),(-5,0,1.1),(-4,-5,3.),(-1,-6,4.),(1,-5,4.),(5,-6,1.),(4,-1,1.2))
        fill(2 if a>0 else 1,(0,6),(-4,0,1.),(-4,-4,2.),(-1,-5,4.),(1,-4,4.),(4,-5,1.),(3,-1,1.))
        line(4 if a>0 else 3,(-5,0,1.1),(-4,-5,3.),(-1,-6,4.),(1,-5,4.))
        line(3 if a>0 else 2,(0,5),(-1,0),(0,-3,1.))
        d.point(point(0,6),shade[4])
    else:
        line(2,(-1,-3,1),(0,0),(.1,2))
        line(3,(-3,4),(.1,2),(3,4,1))
        fill(2,(0,-5),(-2,-2),(0,1),(2,-2))
        line(4,(0,-4),(-1,-2),(0,-1))


if __name__=="__main__":
    page=Image.new("RGBA",(576,len(INK)*24))
    d=ImageDraw.Draw(page)
    for i in range(len(INK)):
        for k in range(24):floret(d,i,k)
    page.save(ROOT/"art/seedlings.png",optimize=True)
