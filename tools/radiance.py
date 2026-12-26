"""Game-scale blade, spell and spoil textures for the Shattered Spire.
No animation is imported. Width, trajectory, light, and reveal are driven
by game.gd and the measured pose on the frame of contact.
"""
from pathlib import Path
import json
from random import Random
from math import sin,cos,pi,tau,atan2,hypot,sqrt
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
import scenery as s
import impact
import portents
import spines
from scenery import gem,crystal,poly,oval,line,dot,glow,ink
from sanctum import BRASS,BRONZE,GLASS,SEA,SUN,STORM
from botany import lily,TIDE

rng=Random(601854)
R=rng.randint
U=rng.uniform
C=rng.choice
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'art'
sprites={}
MOON=['0d0a21','26113f','431f7e','7532b9','a24dff','da77ff','ffcfff','fffefa']
MINT=['0e1321','102051','0d3883','1c59cd','1d96ef','27dff7','90fffe','fffff8']
FIRE=['180b1b','45111f','831730','c82d2c','ed5628','ff8532','ffc171','fffbd4']


def sprite(key,im=None):
    if im is None:im=s.im
    sprites[key]=im.convert("RGBA")


def rgb(code):
    return tuple(bytes.fromhex(code))


def grad(keys):
    return np.array([rgb(i) for i in keys],dtype='f')


def slash():
    # The brightest bands stay in the last third of the cut. Fibres break
    # away from the back into tiny filaments and a drifting spectral edge.
    w,h=384,96
    y,x=np.mgrid[:h,:w].astype('f')
    u=x/(w-1)
    v=y/(h-1)
    rng=np.random.default_rng(39)
    ribbons=Image.new("RGBA",(w,h*4))
    for j in range(4):
        cols=[
            ['160c55','274eee','0964cd','25dcff','c2fffa','fffcde','ffb140','ff5366','e433f6','4025b7','202868'],
            ['211358','482df3','633cff','bc78ff','fcf4ff','dcffff','36f8f6','4295fd','995bff','c827f7','5a1481'],
            ['6d182e','ac2236','ff4824','ffa432','fff9a4','ffffee','ffd48e','ff7546','eb386a','f041b8','712768'],
            ['1c094b','661368','762888','eb3297','ffd4ff','fff6ff','ed6bff','b741ff','a032f2','5226d6','273385']
        ][j]
        knots=[0.,.13,.205,.28,.369,.41,.448,.502,.581,.698,1.]
        alpha=[.0,.22,.52,.86,.98,1.,1.,.96,.79,.41,.0]
        wave=v+.023*np.sin(9.*u+v*5.)*(1-u)**1.5
        a=np.interp(wave,knots,alpha)
        col=np.stack([np.interp(wave,knots,color) for color in grad(cols).T],axis=-1)
        streaks=.84+np.sin(17.*v+u*1.1)*.07+np.sin(85.*v-.3*u)*.08
        a*=np.where(wave>.28,1.,streaks)
        a*=np.clip(u*3.1,0.,1.)**.86*(1-(1-u)**4)
        for t,k in [(.084,7),(.16,8),(.614,7),(.773,3),(.890,3)]:
            p=t+.124*(1-u)**2*sin(k)+.012*np.sin(11*u+7*t)
            q=np.minimum(1,np.maximum(.0,1.3-abs(v-p)*82))
            col=col*(1-q[:,:,None])+q[:,:,None]*grad(cols)[k]
            a=np.maximum(a,q*.85*np.minimum(1,u*7)*np.minimum(1,(1-u)*7))
        if j<3:
            # Fray the back of the cut into streams. The front stays
            # solid and narrow, so the steel reads through the flare.
            wake=(1.-u)**1.39
            comb=.24+.76*np.clip(.7+np.sin(73.*v+3.1*u+4*j)*.6+
                np.cos(41.*v+u*5.7+j)*.5+np.sin(144.*v+2.*u)*.5,.0,1.)
            a*=1.-wake+comb*wake
            pocket=np.clip(.87-np.abs(wave-.425)*13.,.0,1.)*np.clip(1.-u*1.6,.0,1.)
            a*=1.-pocket*.87
            for line_index in range(10):
                inner=line_index%2==0
                t0=rng.uniform(.012,.206)
                t1=rng.uniform(.51,.98)
                phase=(u-t0)/(t1-t0)
                gate=(np.maximum(.0,np.sin(phase*pi))*((phase>=0.)&(phase<=1.)))**.68
                reach=(.46 if inner else -.278)*rng.uniform(.62,1.11)
                peak=.394+reach*(1.-u*.7)+.033*np.sin(7.7*u+line_index)*wake
                d=np.maximum(.0,rng.uniform(1.25,2.38)*gate-np.abs(v-peak)*89.)
                ramp=np.minimum(1.,d)
                index=[3,8,2,7,9,3,7,8,3,4][line_index]
                accent=grad(cols)[index]
                col=col*(1.-ramp[:,:,None])+ramp[:,:,None]*accent
                a=np.maximum(a,ramp*gate*.93)
        col+=rng.uniform(-1.3,1.3,(h,w))[:,:,None]
        rgba=np.dstack((col,255*np.clip(a,0,1)))
        ribbons.paste(Image.fromarray(np.uint8(rgba.clip(0,255))),(0,h*j))
    ribbons.save(OUT/'arcs.png',optimize=True)


def sparkler(j,pal):
    w=192
    im=Image.new("RGBA",(w,w))
    d=ImageDraw.Draw(im)
    size=96
    def p(a,r):return round(size+cos(a)*r),round(size+sin(a)*r)
    for i in range(21):
        a=U(0,tau)
        if i%4==0:a=pi*i/8+U(-.23,.23)
        length=U(15,86) if i%3==1 else U(19,47)
        offset=U(.027,.129)
        rnd=U(.17,.4)
        d.polygon([p(a-.12,0),p(a-offset,rnd*length),p(a,length),p(a+offset*.7,.42*length)],rgb(pal[4 if i%2 else 5])+(R(169,240),))
        d.polygon([p(a-.12,0),p(a-offset*.59,rnd*length),p(a,.81*length),p(a+offset*.33,.5*length)],rgb(pal[6])+(251,))
        if i%4==2:
            d.line([p(a+.06,length+6),p(a+.066,length+R(8,19))],rgb(pal[7]),1)
    for k in range(4):
        a=k*pi*.5+pi*.09
        length=74+18*(k%2)
        d.polygon([p(a,0),p(a-.21,20),p(a,length),p(a+.18,26)],rgb(pal[5])+(213,))
        d.polygon([p(a,0),p(a-.11,23),p(a,.85*length),p(a+.073,24)],rgb(pal[7])+(254,))
    for i in range(13):
        a=tau*i/13.
        d.polygon([p(a-.4,6),p(a,U(16,35)),p(a+.39,9)],(255,255,235))
    d.ellipse((87,87,105,105),(255,255,251))
    sprite('clash'+str(j),im)


def sigil(name,pal,n,rays=False,points=False):
    size=480
    im=Image.new("RGBA",(size,size))
    d=ImageDraw.Draw(im)
    cx=cy=size//2
    def col(k,a=255):return rgb(pal[k])+(a,)
    def p(t,r):return round(cx+cos(t)*r),round(cy+sin(t)*r)
    def circle(r,i,g,w):
        d.ellipse((cx-r,cy-r,cx+r,cy+r),outline=col(i,g),width=w)
    # A pierced metal screen at the radius of the actual attack.
    for r,g,k in [(217,51,3),(214,54,4),(207,22,4),(198,20,3),(163,27,4),(157,24,4),(117,13,3)]:
        d.ellipse((cx-r,cy-r,cx+r,cy+r),fill=col(k,g))
    for r,i,g,w in [(222,1,195,6),(220,5,219,3),(217,6,232,2),(212,1,147,2),(208,5,172,3),(198,4,125,2)]:
        circle(r,i,g,w)
    if rays:
        for r,i,g,w in [(178,5,160,1),(141,5,180,4),(132,6,190,2),(110,4,160,2),(68,6,210,3),(52,5,196,2),(28,5,187,1)]:
            circle(r,i,g,w)
    for j in range(n):
        t=tau*j/n
        u=pi/n
        for sign in (-1,1):
            d.line([p(t+sign*u*.25,199),p(t+sign*u*.53,206),p(t+sign*u*.77,197)],col(5,198),3)
            d.line([p(t+sign*u*.78,217),p(t+sign*u,207)],col(6,231),2)
            if rays:
                d.line([p(t+sign*u*.22,146),p(t+sign*u,186),p(t+sign*u*.74,148)],col(5,168),2)
                d.line([p(t,45),p(t+sign*u*.52,100),p(t,191)],col(6,184),2)
                d.line([p(t+u,152),p(t+u,184)],col(5,225),3)
        lengths=234 if points else 227
        q=p(t,159 if points else 179)
        high=[p(t-.15*u,207),p(t,lengths),p(t+.15*u,207),q]
        d.polygon(high,fill=col(3,217),outline=col(7,251),width=2)
        d.polygon([high[0],high[1],q],fill=col(5,225))
        d.line([p(t,195),p(t,212)],col(7),4)
        if rays:
            a,b,c0,e=p(t,171),p(t-.36*u,88),p(t,34),p(t+.36*u,88)
            d.polygon([a,b,c0,e],fill=col(4,123),outline=col(6,195),width=2)
            d.polygon([a,b,c0],fill=col(6,160))
            d.line([p(t+u,68),p(t+u,122)],col(5,193),2)
        elif points:
            d.line([p(t,87),p(t,152)],col(5,144),3)
        elif j%2==0:
            d.line([p(t-u*1.39,168),p(t,126),p(t+u*1.39,168)],col(5,141),3)
        for k in range(1,6):
            a=t+k*u/3
            d.line([p(a,211),p(a,215)],col(6,188),1)
    sprite(name,im)


def corona():
    # A glass crown with an open centre. The quick outward pulse has
    # already struck anything inside the band. Leave that ground clear
    # for incoming attack tells and pool the heat on the moving edge.
    y,x=np.mgrid[-240:240,-240:240].astype('f')
    a=np.arctan2(y,x)
    r=np.hypot(x,y)
    def pulse(k):
        return np.maximum(0, .5+.5*np.cos(a*k))
    def fog(d,w):
        return np.exp(-((r-d)/w)**2)
    spokes=pulse(12)**2
    drag=198+8*np.sin(12*a)
    ray=162+42*(1.-spokes)+4*np.sin(a*24)
    w=(1.3*fog(218,2.4)+.79*fog(213,6)+.48*fog(drag,2.2)
       +.6*fog(ray,2.6)+.8*fog(197,19)*spokes+.38*fog(224,10))
    colors=np.array([[110,30,8,0],[221,74,14,30],[255,144,36,110],
                     [255,208,109,214],[255,254,214,254]])
    t=[0.,.17,.54,1.,1.62]
    canvas=np.stack([np.interp(w,t,col) for col in colors.T],axis=-1).astype('uint8')
    im=Image.fromarray(canvas)
    d=ImageDraw.Draw(im)
    def p(t,r):
        return round(240+cos(t)*r),round(240+sin(t)*r)
    warm=(255,200,99,235)
    pearl=(255,251,222,248)
    for i in range(12):
        t=i*tau/12
        a,b,c,e=p(t,231),p(t-.037,211),p(t,171),p(t+.037,211)
        d.polygon([a,b,c,e],(221,75,22,203),outline=pearl,width=2)
        d.polygon([a,b,c],fill=warm)
        d.line([p(t,186),p(t,219)],pearl,3)
        for sig in [-1,1]:
            d.line([p(t+sig*.035,222),p(t+sig*.14,207),p(t+sig*.24,216)],warm,2)
            d.line([p(t+sig*.082,194),p(t+sig*.19,206)],pearl,2)
            d.line([p(t+sig*.148,215),p(t+sig*.148,224)],pearl,2)
        # A few drifting, tapered glints separate the medallions.
        for j in range(1,6):
            a=t+j*pi/36
            l=7 if j==3 else 4
            d.line([p(a,224),p(a,224+l)],pearl if j%2 else warm,2)
    sprite('corona',im)



def streak(n,pal):
    s.start(192,96,'beam')
    for j in range(14):
        y=48+R(-10,10)
        yr=y+R(-5,5)
        x=R(5,105)
        line([(x,yr),(129,y),(180,48)],pal[R(2,5)],R(1,2))
    poly([(3,49),(137,32),(181,48),(139,66)],pal[2],None)
    poly([(9,49),(137,40),(181,48),(136,58)],pal[4],None)
    poly([(44,49),(139,44),(178,48),(139,52)],pal[7],None)
    for sign in (-1,1):
        poly([(153,48),(113,48+26*sign),(151,48+16*sign),(172,48)],pal[4])
        line([(117,48+25*sign),(163,48+10*sign)],pal[6],2)
        gem(135,48+22*sign,2,4,pal[6],None)
    crystal(122,48,189,48,12,pal)
    glow(143,48,34,pal[5],.49)
    im=s.im.copy()
    a=np.asarray(im).copy()
    a[:,:,3]=np.uint8(a[:,:,3]*np.clip(np.arange(192)[None,:]/130.,0,1))
    sprite("missile"+str(n),Image.fromarray(a))


def fountain():
    w=256
    h=388
    y,x=np.mgrid[:h,:w]
    height=1-y/h
    X=(x-128)/128.
    sharp=np.exp(-(np.abs(X)*8.8))*np.exp(-height**2*8)
    corona=np.exp(-(X*3.2)**2)*(1-height)**2*.56+sharp*.54
    col=np.array([255,126,37],dtype='f')+sharp[:,:,None]*[0,117,127]
    rgba=np.dstack((col,np.minimum(1,corona)*255))
    flare=Image.fromarray(np.uint8(rgba.clip(0,255)))
    im=Image.new('RGBA',(w,h))
    d=ImageDraw.Draw(im)
    for j in range(70):
        x1=R(35,220)
        l=U(.12,.98)*(1-abs(x1-128)/197)
        top=round(h*(1-l))
        x2=(x1-128)*U(1.,1.43)+128
        x3=(x1+x2)*.5
        wid=R(1,5)
        t=top+(h-top)*U(.3,.9)
        off=R(-2,3)
        d.polygon([(x1,h),(x3-wid,t),(x2+off,top),(x3+wid,t)],rgb(SUN[C([5,6,7])])+(R(48,182),))
    im=Image.alpha_composite(flare,im)
    sprite("ray",im)


def plunder():
    for k in range(8):
        s.start(64,78,"shard")
        angle=tau*k/8
        w=8+4*(.5+.5*cos(angle*2))
        corners=[(32,8),(32-w,33),(32,64),(32+w,34)]
        mid=(32+sin(angle)*w*.73,36-7*cos(angle))
        poly(corners,MOON[4],ink,4)
        for i in range(4):
            q=[corners[i],corners[(i+1)%4],mid]
            poly(q,MOON[max(2,min(6,round(4+cos((i-1)*pi/2-angle)*1.77)))],MOON[2])
        line([corners[1],corners[0],corners[3]],MOON[6],2)
        line([corners[0],mid,corners[2]],MOON[6])
        gem(*mid,2,5,'fffaf8',None)
        line([(30,14),(32,9),(33,14)],'ffffff')
        glow(*mid,13,'db67ff',.26)
        sprite("gem"+str(k))
    s.start(64,78,"flask")
    oval(32,48,17,'391c36',17,ink,3)
    oval(32,48,15,'8b193a',14,'d49568')
    oval(32,50,12,'dc1633',11)
    oval(34,53,9,'fc3940',6)
    line([(19,44),(42,42),(46,44)],'f85b93',2)
    poly([(23,41),(24,24),(40,24),(41,41)],'aa5c67',ink)
    poly([(26,32),(27,21),(37,21),(38,32)],'cd8440',ink)
    oval(32,22,5,'e4b272',2,ink)
    for i in range(2):
        line([(23,29+4*i),(41,29+4*i)],ink,5)
        line([(23,29+4*i),(41,29+4*i)],BRONZE[4],3)
        line([(23,28+4*i),(41,28+4*i)],BRONZE[6])
    line([(16,45),(21,59),(32,65),(44,59),(48,45)],ink,5)
    line([(16,45),(21,59),(32,65),(44,59),(48,45)],BRASS[5],2)
    gem(32,56,4,9,BRASS[4])
    gem(32,56,2,6,'fffcb7',None)
    oval(23,43,3,'fff3cc',2)
    dot(21,46,'ffffff')
    sprite("flask")
    s.start(108,105,"lotus")
    for j in range(10):
        theta=tau*j/10
        x,y=54+cos(theta)*32,74+sin(theta)*12
        poly([(54,72),(x-7,y+6),(x+8,y),(54,62)],SEA[j%3+2])
        line([(54,68),(x+5,y+1)],SEA[5])
    lily(54,73,34,TIDE,0,.32)
    gem(54,50,5,14,'ffffdd',None)
    glow(54,53,23,'78f6ff',.57)
    sprite("lotus")


def pack():
    img=Image.new("RGBA",(1536,2048))
    boxes={}
    x=y=2
    height=0
    for name,p in sorted(sprites.items(),key=lambda z:-z[1].height):
        if x+p.width+2>img.width:
            x=2
            y+=height+4
            height=0
        assert y+p.height+2<img.height
        img.paste(p,(x,y))
        boxes[name]=[x,y,p.width,p.height]
        x+=p.width+4
        height=max(height,p.height)
    img.crop((0,0,img.width,y+height+2)).save(OUT/'spells.png',optimize=True)
    (OUT/'spells.json').write_text(json.dumps(boxes,indent=1))


if __name__=="__main__":
    slash()
    corona()
    sigil("halo",SUN,12,True)
    sigil("glyph",FIRE,8)
    sigil("field",FIRE,5,False,True)
    sigil("lotus_seal",SEA,7,True)
    for i,pal in enumerate((FIRE,MINT,SUN,MOON,SEA)):
        streak(i,pal)
        sparkler(i,pal)
    fountain()
    plunder()
    portents.paint(sprites)
    spines.paint(sprites)
    impact.paint(sprites)
    pack()
