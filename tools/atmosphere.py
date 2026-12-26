"""Seal, veil and small luminous accents used on the islands."""
import numpy as np
from math import cos,tau
from PIL import Image,ImageDraw
import scenery as s
from scenery import gem,oval,line,poly,ink
from sanctum import BRONZE,STORM,SEA
from locks import thresholds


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
    thresholds()
    veil()
    border()
    moth()
