"""Seal, veil and small luminous accents used on the islands."""
import numpy as np
from math import sin,cos,pi,tau
from PIL import Image,ImageDraw
import scenery as s
from scenery import gem,oval,line,poly,ink,glow,crystal,tube,pt
from sanctum import BRONZE,STORM,SEA
from botany import leaf


def hedge():
    s.start(248,219,'binding')
    thorn=['100e1a','251935','352244','56275d','7b426c','a85b8a','d898ab']
    for i in range(7):
        pts=[]
        a=s.R.uniform(.0,6.28)
        for j in range(13):
            x=22+17*j
            y=59+x*.5+sin(a+.94*j)*22+i*5
            pts.append((x,y))
        if i%2==1:pts.reverse()
        tube(pts,(s.R.uniform(4.5,9),1.25),thorn)
        for j in range(13):
            x,y=pts[j]
            if j%2==1:
                leaf(x,y,s.R.uniform(-16,17),s.R.uniform(-19,-8),4.6,thorn,4)
            if j%3!=1:
                side=(-1)**j
                poly([(x+5,y+4),(x+side*7,y-14),(x-4,y)],thorn[2])
                line([(x-4,y),(x+side*7,y-14)],thorn[5])
    for i in (0,1):
        x=24+i*198
        y=82+i*98
        s.block(x,y+21,22,17,21,'424353')
        s.block(x,y+6,23,6,23,'56505b')
        crystal(x,y+1,x+4-i*8,y-41,9,STORM)
    for i in range(7):
        x=44+i*26
        y=59+x*.5
        xx=x+s.R.randint(-11,11)
        crystal(x,y,xx,y-s.R.randint(16,34),6,s.AMETHYST)
        gem(xx+3,y-45,1.3,3,'b787fe',None)
    gem(124,113,24,39,BRONZE[4],ink)
    gem(124,113,18,33,'31193f',BRONZE[6])
    gem(124,113,9,22,'ad3e8d')
    gem(124,113,6,14,'ff86db',None)
    gem(124,113,2,9,'fff6ff',None)
    glow(124,113,43,'ea38fb',.42)
    s.finish(1.4)


def veil():
    w,h=192,275
    y,x=np.mgrid[:h,:w]
    dx=(x-96)/96
    dy=(y-148)/165
    m=np.hypot(dx,dy)
    t=np.arctan2(dy,dx)
    r=np.random.default_rng(313)
    col=np.array([9.,4.,38.])+np.exp(-m[:,:,None]**2*4)*[21,27,42]
    for j in range(5):
        d=(m-.29-.12*j+.12*np.sin(t*3-1.6*j+3*m)+.05*np.cos(5*t+j))**2
        fade=np.exp(-d*57)
        col+=fade[:,:,None]*([28,14,55] if j%2==0 else [9,20,46])
        col+=(np.exp(-d*2520)*r.uniform(.12,.44,size=(h,w)))[:,:,None]*[47,23,131]
    col+=np.maximum(0,(m-.66)**3)[:,:,None]*[521,181,696]
    col+=np.exp(-(m**2)*13)[:,:,None]*[17,24,84]
    a=np.where((y>103)|((x-96)**2+(y-103)**2<=96**2),255,0)
    im=Image.fromarray(np.uint8(col.clip(0,255)))
    im.putalpha(Image.fromarray(np.uint8(a)))
    d=ImageDraw.Draw(im)
    for i in range(510):
        u,v=r.integers(2,w-2),r.integers(3,h-3)
        if a[v,u]==255:
            d.point((u,v),(167,168,240))
            if i%15==1:d.line([u,v-1,u,v+2],(201,249,255))
    im.save('art/decor_veil.png')


def border():
    y,x=np.mgrid[-192:192,-320:320]
    u,v=x/320.,y/192.
    t=np.clip((np.hypot(u*.84,v*.82)-.57)*1.58,0.,1.)
    im=Image.new('RGBA',(640,384),'#060627')
    im.putalpha(Image.fromarray(np.uint8(t**1.87*140)))
    im.save('art/frame.png')


def moth():
    s.start(432,216,'wings')
    for j,pal in enumerate([SEA,STORM,BRONZE]):
        for i in range(6):
            aa=i*tau/6
            f=(cos(aa)+1)*.5
            x,y=36+i*72,36+j*72
            for sign in (-1,1):
                def p(a,b):
                    return x+sign*(a*(1-f*.78)+abs(b)*.18),y+b-a*f*.63
                def shape(points,c,edge=ink):poly([p(*a) for a in points],pal[c],edge)
                shape([(0,-2),(24,1),(20,13),(14,14),(12,26),(8,12),(0,3)],3)
                shape([(2,0),(19,5),(16,11),(10,9)],5,None)
                shape([(0,2),(4,-11),(13,-14),(26,-13),(21,-9),(23,-4),(18,1),(7,5)],4)
                shape([(2,1),(10,-10),(21,-11),(15,-4)],6,None)
                line([p(4,-11),p(13,-14),p(24,-13)],pal[7],2)
                for k in (0,1,2):
                    oval(*p(15+k*2,-2-k*3),1,pal[7])
                line([(x,y-3),p(6,-14)],pal[6])
            gem(x,y,2,7,pal[7],pal[1])
    s.im.save('art/wings.png')


if __name__=="__main__":
    hedge()
    veil()
    border()
    moth()
