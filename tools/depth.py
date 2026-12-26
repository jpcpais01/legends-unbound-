"""Fallen sky palaces, lit windows and the cloud reef below Starfall."""
import math
from math import sin,cos,pi,ceil
from random import Random
import numpy as np
from PIL import Image,ImageDraw,ImageFilter


def starsea():
    """Domain-warped, unbroken star clouds. The overscan covers any camera position."""
    w,h=1856,1024
    rng=np.random.default_rng(6259)
    y,x=np.mgrid[:h,:w].astype('f')
    def grain(size):
        a=rng.standard_normal((ceil(h/size),ceil(w/size)),dtype=np.float32)
        return np.asarray(Image.fromarray(a).resize((w,h),Image.Resampling.BICUBIC))
    turbulence=sum(grain(k)*(k/157.)**.53 for k in (3,6,9,21,34,65,123,238))
    wake=sum(grain(k)*(k/150.)**.57 for k in (6,12,25,48,100,188))
    yy=y+37*turbulence
    xx=x+20*wake
    vein=yy-(450+165*np.cos(xx*.0053-.58)+xx*.056)
    arch=(xx*.24+yy)-605
    dust=np.exp(-np.abs(vein/188)**1.39)
    glow=np.exp(-(arch/149)**2)
    fields=grain(101)*.41+grain(29)*.2
    filaments=np.clip(.87+.22*wake+.14*turbulence+fields,.06,2.38)
    reef=np.maximum(0,(np.abs(wake)*.84+.77))*np.exp(-np.abs(vein/66))*filaments
    color=np.array([5,6,22],dtype='f')
    rgb=color+(dust*filaments)[:,:,None]*[13,17,50]
    rgb+=(glow*filaments)[:,:,None]*[14,10,26]
    rgb+=np.maximum(0,wake*.81+fields)[:,:,None]*[2,3.8,8]
    rgb+=reef[:,:,None]*[3,4,6]
    haze=np.exp(-((xx-1520)/325)**2)*np.exp(-((yy-388)/276)**2)
    rgb+=haze[:,:,None]*[2,18,19]
    rgb+=(grain(2)*.74)[:,:,None]
    base=Image.fromarray(np.uint8(rgb.clip(0,255)))
    # Clusters have a handful of bright primaries with small reflected blue halos.
    d=ImageDraw.Draw(base)
    r=Random(5137)
    for i in range(5760):
        u,v=r.randrange(w),r.randrange(h)
        size=r.random()**3
        c=r.choice([(180,194,255),(251,220,254),(191,254,255),(146,151,255)])
        gain=(.085+.54*size)*(.81+.59*dust[v,u])
        l=tuple(min(243,int(a*gain+b)) for a,b in zip(c,rgb[v,u]))
        d.point((u,v),l)
        if size>.96:
            d.line([u,v-1,u,v+1],l)
            d.line([u-1,v,u+1,v],l)
            d.point((u,v),(210,227,255))
        if i%137==0:
            for j in range(18):
                p=round(r.gauss(u,13))
                q=round(r.gauss(v+(p-u)*.3,5))
                d.point((p,q),tuple(round(a*r.uniform(.31,.9)) for a in c))
    base.save('art/sea.png',compress_level=7)


def ruin(seed,name):
    """Three remote districts on the far side of the void, painted in depth layers."""
    rng=Random(seed)
    R=rng.randint
    U=rng.uniform
    C=rng.choice
    width,height=950,690
    im=Image.new('RGBA',(width,height))
    d=ImageDraw.Draw(im)
    def line(p,c,w=1):d.line([(round(a),round(b)) for a,b in p],c,w)
    def poly(p,c):d.polygon([(round(a),round(b)) for a,b in p],c)
    def dot(x,y,c):d.point((round(x),round(y)),c)
    def disk(x,y,r,c):d.ellipse((round(x-r),round(y-r),round(x+r),round(y+r)),c)
    def tint(color,strength):
        return tuple(max(0,min(255,int(c+strength))) for c in color)
    def windows(x,y,w,h,body,shade):
        n=max(1,int(w/7))
        for i in range(n):
            x0=x+(i+.5)*w/n
            yy=y+abs(x-x0)*.21
            hot=R(0,10)==1
            color=shade if not hot else C([light,(128,130,177),(137,119,145)])
            line([(x0,yy),(x0,yy-h)],color,2 if n>1 else 1)
            if hot:dot(x0,yy-h*.75,(164,152,189))
    def tower(x,y,w,t,tone):
        body=tint(tone,R(-3,4))
        mid=tint(body,6)
        shade=tint(body,-5)
        r=w*.56
        p=y-t
        poly([(x-r,y),(x-r,p),(x+r,p),(x+r,y),(x,y+.32*w)],shade)
        poly([(x-r,y),(x-r,p),(x,p+r*.41),(x,y+.32*w)],body)
        for k in range(3):
            off=p+4+k*(t-8)/3
            line([(x-r-2,off),(x,off+r*.27),(x+r+2,off)],mid,3)
            line([(x-r-2,off+2),(x,off+2+r*.27),(x+r+2,off+2)],shade,2)
            windows(x-r+2,off+t*.24,w*.42,t*.15,body,shade)
        q=p-R(round(w*.85),round(w*2.7))
        for sign in (-1,1):
            poly([(x,p+5),(x,q),(x+sign*(r+1),p)],mid if sign<0 else shade)
            line([(x+sign*r,p),(x,q)],tint(body,11))
            line([(x+sign*(r+1),p+6),(x+sign*(r+1),p-9)],body,2)
            if w>20:line([(x+sign*(r+1),p-10),(x+sign*(r+1),p-20)],mid)
        line([(x,q),(x,q-11)],body,2)
        disk(x,q-12,1,light if not R(0,4) else mid)
    def foundation(x,y,w,h,tone):
        a=x-w//2
        while a<x+w*.5:
            b=min(x+w*.5,a+R(3,max(9,w//9)))
            offset=abs(a-x)/w
            end=y+h*(1.-offset*1.41)*U(.68,1.14)
            color=tint(tone,R(-8,1))
            poly([(a,y-h*.09),(a,end-h*.07),(a+(b-a)*.64,end),(b,end-h*.15),(b,y-h*.09)],color)
            line([(a,y),(a,end-h*.17)],tint(color,6))
            if R(0,2)==0:
                line([(a,end),(a-R(-2,3),end+R(9,53))],tint(tone,-3))
            a=b
        for j in range(12):
            xx=x+R(-w//2,w//2)
            yy=y+h*U(.67,1.10)
            r=U(1,4)
            poly([(xx-r,yy-r),(xx+r,yy-2*r),(xx,yy+1.6*r)],tone)
        poly([(x-w*.5,y),(x,y+w*.13),(x+w*.5,y),(x,y-w*.15)],tint(tone,6))
        for j in range(2):
            line([(x-w*.5,y+j*6),(x,y+w*.13+j*6),(x+w*.5,y+j*6)],tint(tone,-5),3)
    def span(a,b,base,slope,count,tone):
        for j in range(count):
            length=(b-a)/count
            l=a+j*length
            top=base+slope*(l-a)
            for x1 in range(ceil(length)):
                q=(x1/length-.5)*2
                t=top+x1*slope
                h=(.21+.76*(1-(max(0,1-q*q*1.34))**.56))*length
                line([(l+x1,t),(l+x1,t+h)],tone if abs(q)<.95 else tint(tone,-7),2)
            line([(l,top),(l+length,top+length*slope)],tint(tone,7),2)
            tower(l,top,9,13,tone)
    light=(137,144,167)
    for i in range(8):
        x=R(108,845)
        y=R(250,434)
        w=R(31,90)
        c=(35,37,77)
        foundation(x,y,w,R(49,104),c)
        for j in range(3):tower(x+R(-19,16),y,R(6,16),R(22,87),c)
    light=(145,116,119)
    X,Y=[(351,344),(544,383),(414,376)][seed%3]
    for sign in (-1,1):
        x=X+sign*R(223,302)
        y=Y+(x-X)*(.25 if seed%2 else -.24)
        span(X,x,Y,(y-Y)/(x-X),4,(20,22,47)) if sign>0 else span(x,X,y,(y-Y)/(x-X),4,(20,22,47))
        foundation(x,y,106,138,(20,21,46))
        tower(x,y,35,111,(19,23,48))
        tower(x-33,y+10,18,48,(20,22,41))
    main=(11,15,35)
    foundation(X,Y,260,184,main)
    for i in range(23):
        x=X+R(-108,108)
        h=R(26,146)
        tower(x,Y-R(-13,15),R(9,29),h,main)
    tower(X,Y+11,49,183,main)
    for sign in (-1,1):
        tower(X+sign*34,Y+9,22,150,main)
        tower(X+sign*64,Y+23,28,82,main)
    # Downward atmospheric fade. Exactly transparent on all four sides.
    data=np.asarray(im).copy()
    y,x=np.mgrid[:height,:width]
    a=np.minimum(np.minimum(x,width-1-x)/53,np.minimum(y,height-1-y)/68)
    bottom=np.clip((height-y)/260,.0,1.)
    data[:,:,3]=np.uint8(data[:,:,3]*np.clip(a,0,1)*bottom)
    data[:,:,:3]=np.uint8(data[:,:,:3]+(1-bottom[:,:,None])*[12,11,22])
    Image.fromarray(data).save('art/'+name+'.png',optimize=True)


if __name__=="__main__":
    starsea()
    for i in range(3):
        ruin(72+i,'deep'+str(i))
