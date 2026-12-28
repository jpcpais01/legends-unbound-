"""The velvet cushion under the fox in the gallery. See vulpine.py for Lumen."""
from math import sin, cos, pi
from PIL import Image,ImageDraw
import atelier as A


def cushion():
    # A shallow velvet hassock with a double seam and a knotted cord.
    image=Image.new("RGBA",(168,80))
    d=ImageDraw.Draw(image)
    edge='#120d21'
    d.ellipse((6,34,161,66),'#0806198c')
    for y,ink in [(12,edge),(10,'#4e2837'),(8,'#281632'),
                  (4,'#42315d'),(2,'#24204c'),(0,'#5d4977')]:
        d.rounded_rectangle((7,13+y,160,52+y),radius=18,fill=ink,outline=edge)
    d.ellipse((5,11,163,61),'#281943',edge)
    for k in range(25):
        x=14+k*6
        y=int(50.+9.*sin(k*pi/24.))
        d.polygon([(x-2,y-9),(x+1,y-10),(x+3,y-1),(x+1,y+1)],'#342357')
        d.line((x,y-9,x+2,y-3,x+1,y),'#4a376c')
        d.point((x+1,y-4),'#765794')
    for y in range(7,-1,-1):
        col=['#836799','#342559','#473369','#33245d','#201446','#201034','#0c0819','#211024'][y]
        d.ellipse((8,9+y,159,47+y),col)
    d.ellipse((11,11,156,46),'#302050','#94667b')
    d.ellipse((13,13,154,44),'#261841','#5f3d71')
    d.ellipse((20,13,147,44),'#160f2f')
    for y,k in [(2,'#170d27'),(1,'#763b48'),(0,'#e1a468')]:
        d.arc((7,8+y,160,50+y),4,177,k,1)
    for j in range(33):
        a=.04+.971*j*pi/32.
        x=round(84+76*cos(a));y=round(29+21*sin(a))
        d.point((x,y),'#fff0bd')
        if j%8==0:
            end=y+(18 if j==0 or j==32 else 15)
            d.line((x,y,x,end),'#573042',3)
            d.line((x,y,x,end-3),'#e8a063')
            d.polygon([(x-4,end),(x+4,end),(x,end-11)],'#ad565e',edge)
            d.line((x,end-7,x-1,end-2),'#fbab68')
            d.ellipse((x-2,y+2,x+2,y+7),'#bd714f',edge)
            d.point((x-1,y+3),'#fffdb5')
    image.save(A.ART/'cushion.png')


if __name__=="__main__":
    cushion()
