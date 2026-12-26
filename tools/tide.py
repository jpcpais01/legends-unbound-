"""The pilgrim rays below the bridges.

The spine, cephalic fins, wing bones and trailing barbs share a three-axis
pose. The leading edge starts the downstroke. The trailing edge follows it.
A tiny, tightly cropped flipbook keeps a whole shoal inexpensive on a phone.
"""
from pathlib import Path
from random import Random
from math import sin,cos,tau,pi,sqrt
import json
from PIL import Image,ImageDraw,ImageFilter
import numpy as np

ART=Path(__file__).resolve().parents[1]/'art'
FRAMES=40
DARK='#080f2b'
INK='#18133d'
INDIGO='#20375f'
AQUA='#57f5ff'
BONE='#e9ffd7'
GILT='#ffc680'
PEARL='#94d5f9'
SEA=['#131437','#181c46','#202552','#212d5d','#273968','#2b487d','#30648b','#4e809f','#66a7be','#98d2db','#e4ffe5']
STAR=['#19224e','#122956','#293464','#233d71','#29477a','#36538d','#3c638f','#5081b6','#68b6d2','#66e4ed','#d9ffff']


def clamp(k):return min(10,max(0,round(k)))


class Animal:
    def __init__(self,u):
        self.t=u*tau
        self.x=368
        self.y=252
        self.out=Image.new("RGBA",(608,518))
        self.d=ImageDraw.Draw(self.out)
        self.r=Random(469)
        self.angle=-.683-.045*sin(self.t)
        self.roll=.08+.054*sin(self.t+.72)

    def p(self,f,w,z):
        y=w*cos(self.roll)-z*sin(self.roll)
        h=w*sin(self.roll)+z*cos(self.roll)+7.*cos(self.t+.006*f)
        v=f*sin(self.angle)+y*cos(self.angle)
        return (round(self.x+f*cos(self.angle)-y*sin(self.angle)),
                round(self.y+.626*v-.779*h))

    def line(self,points,c,w=1):
        self.d.line(points,c,w,joint='curve')

    def spot(self,p,r,c,aspect=.8):
        x,y=p
        d=max(0,round(aspect*r))
        self.d.ellipse((x-r,y-d,x+r,y+d),c)

    def ribbon(self,sign,n):
        def at(u,side=0):
            lag=self.t-u*5.-.54*n
            w=(sin(lag)*23.*u+u*u*48+6)*sign*(.73+.41*n)
            z=28.*sin(4.6*u+self.t+n*.77)*u-6.-8.*u
            width=1.6+(6.6-2*n)*((1.-u)**3+max(0,sin(u*5.2-2.03))*.61)
            return self.p(-52-u*(211+n*36),w+side*width,z+width*.4*side*cos(lag))
        pts=[at(j/43,1) for j in range(44)]+[at(j/43,-1) for j in reversed(range(44))]
        self.d.polygon(pts,SEA[2],DARK)
        for k,c in [(-.86,SEA[6]),(.0,AQUA if n else SEA[7]),(.57,SEA[4])]:
            self.line([at(j/43,k) for j in range(44)],c)
        for j in range(6):
            pos=at(.08+j*.137)
            self.spot(pos,1,BONE)
        p=at(.87)
        self.d.polygon([at(.731),at(.852,2.1),at(.992),at(.865,-2.14)],INDIGO,PEARL if n else SEA[6])
        self.line([at(.772),p,at(.99)],AQUA)
        self.spot(p,1,BONE)

    def wing(self,s):
        def xyz(u,v):
            # u from shoulder to wing tip, v from catch to trailing edge.
            # A broad bowed leading radius gives way to fine trailing rays.
            lag=self.t+1.23-u*1.72-.93*v*(1-u**1.95)
            spread=151.*u*(1.-.112*sin(lag)**2)
            bone=-88.*(u**2.48)+22.*sin(pi*u)
            width=(1.-u)**.72*141.+2
            f=bone+(width*(.36-v))+.68*(1-v)*u*24.
            z=(12.7-18.*v)*sin(pi*v)*(.64+.36*sin(u*2.7))*(1-u*u)
            z+=u**1.48*(73.*sin(lag)+16.)+10*cos(lag-1.)*u*(1.-u)
            y=(20.+spread)*s
            return (f,y,z)
        def at(u,v):return self.p(*xyz(u,v))
        def curve(u1,u2,v1,v2,bend=.0,n=31):
            pts=[]
            for j in range(n+1):
                k=j/n
                pts.append(at(u1+(u2-u1)*k,v1+(v2-v1)*k+sin(pi*k)*bend))
            return pts
        def border(v):
            return curve(0.,1.,v,v)
        patch=border(.0)+list(reversed(border(1.)))
        self.d.polygon(patch,SEA[2],DARK)
        # Fine engraved lines radiate from the muscles of the shoulder,
        # with cyan ocelli in a gradient along the wing.
        steps=37
        for i in range(steps):
            for j in range(22):
                u=i/steps
                v=j/22.
                p=at(u,v)
                q=at((i+1)/steps,v)
                b=at((i+1)/steps,(j+1)/22)
                a=at(u,(j+1)/22)
                back=.7 if s>0 else 0
                height=2.9+2.35*sin(.54+v*1.8)**2+.82*sin(1.3+self.t-u*2.9)-back
                height-=u*1.86+sin(v*4.73+u*5.3)*.86
                if v<.12:height+=2.71
                if v>.79:height+=1.36
                if i%4==0 and v>.32:height+=.6
                self.d.polygon([p,q,b,a],STAR[clamp(height)])
        self.line(patch+[patch[0]],DARK,3)
        for j in range(9):
            u=.093+j*.101
            p=curve(.052+j*.072,u,.13*j/9+.136,.99,-.01,12)
            self.line(p,SEA[3],2)
            p=curve(.048+j*.072,u+.014,.202,.956,.014,14)
            self.line(p,STAR[6 if j%2==0 else 4])
            v=curve(u-.084,u,.94,.94,-.074,9)
            self.line(v,SEA[7])
        for k,c,w in [(.032,PEARL,2),(.065,SEA[3],2),(.082,SEA[8],1),(.105,INDIGO,3),(.132,SEA[5],1),(.908,SEA[9],1),(.96,STAR[7],1)]:
            self.line(curve(0.,.966,k,k,-.01),c,w)
        for j in range(2):
            lo=.051+j*.061
            for n in range(8):
                u=lo+n*.108
                v=.227+.168*j+.182*sin(pi*u)
                if u>.78 and j:continue
                q=at(u,v)
                self.spot(q,4 if j==0 else 2,STAR[2])
                self.spot(q,2 if j==0 else 1,AQUA)
                self.d.point(q,BONE)
        # The underside has a luminous seam and scalloped membrane.
        for j in range(7):
            u=.18+j*.109
            self.line(curve(u,u+.11,.98,.98,-.091,9),STAR[6])
        self.line(curve(.91,1.,.04,.02),SEA[8])
        self.line(curve(.94,1.,.94,.04),SEA[7])
        for i in range(53):
            u=self.r.uniform(.04,.86)
            v=self.r.uniform(.13,.96)
            self.d.point(at(u,v),self.r.choice([SEA[4],STAR[8],STAR[6],PEARL]))
        self.line(curve(.21,.54,.73,.6,-.21),SEA[7])
        for j in range(3):
            u=.19+j*.16
            v=(.725,.482,.601)[j]
            q=at(u,v)
            self.spot(q,3,SEA[3])
            self.spot(q,2,GILT)
            self.d.point(q,BONE)

    def lobe(self,s):
        def at(u,v):
            y=(21+8*sin(4.4*u)+u*7)*s
            z=8*u+8*sin(self.t-u)*u
            w=10.6*(1.-u)**.57+1.
            return self.p(46+54*u,y+s*v*w,z+4.*v*sin(4*u))
        def edge(v):
            return [at(i/24,v) for i in range(25)]
        self.d.polygon(edge(-1)+list(reversed(edge(1))),SEA[5],DARK)
        for r,c in [(-.75,SEA[9]),(-.51,SEA[6]),(.0,SEA[4]),(.63,STAR[8])]:
            self.line(edge(r),c,2)
        self.line(edge(1),INK)
        self.spot(at(.81,0.),2,AQUA)
        self.spot(at(.81,0.),1,BONE)

    def body(self):
        def frame(t,v):
            f=77.-t*180.
            u=(.34+sin(2.44*t+.229))*(1.-t)**.53
            w=u*41.+max(0.,.26-t)*23.
            z=(1.-v*v)*sqrt(max(.0,u))*24.-9.*t*t
            return self.p(f-7*v*v*max(0.,1-t*6),w*v,z)
        def edge(v):
            return [frame(j/30,v) for j in range(31)]
        self.d.polygon(edge(-1)+list(reversed(edge(1))),SEA[4],DARK)
        for i in range(31):
            for j in range(26):
                t=i/31.
                v=(j-13)/13
                e=(i+1)/31.
                z=(j-12)/13
                value=4.8+.41*sin(t*24.-v*2.)-v*3-.8*t-.5*cos(v*5.45)+.81*cos(t*5)
                if t<.08:value+=1.2
                self.d.polygon([frame(t,v),frame(e,v),frame(e,z),frame(t,z)],SEA[clamp(value)])
        for k,c,w in [(-.95,SEA[6],1),(-.83,SEA[3],2),(-.677,SEA[8],2),(-.54,SEA[5],4),(-.17,SEA[6],1),(.95,SEA[2],2),(.82,SEA[5],1)]:
            self.line(edge(k),c,w)
        for j in range(7):
            t=.33+.079*j
            self.line([frame(t,-.91),frame(t+.062,0.),frame(t,.91)],SEA[3],2)
            self.line([frame(t+.02,-.6),frame(t+.084,-.06),frame(t+.02,.63)],STAR[7])
        for s in (-1,1):
            line=[frame(.07,s*.69),frame(.21,s*.34),frame(.32,s*.76),frame(.49,s*.83),frame(.78,s*.86)]
            self.line(line,SEA[2],5)
            self.line(line,SEA[8],2)
            self.line([frame(.29,s*.3),frame(.38,s*.43),frame(.573,s*.23),frame(.67,.0)],GILT)
            for i in range(9):
                p=frame(.38+i*.063,.64*s)
                self.spot(p,max(1,3-i//4),AQUA if i%3==0 else PEARL)
                self.d.point(p,BONE)
        for i in range(17):
            t=i/16
            p=frame(.12+.73*t,sin(i*.94)*.183)
            self.spot(p,2,STAR[9])
        # A soft, arched brow and fine lines across the feeding folds.
        self.line([frame(.016,k/9.) for k in range(-9,10)],SEA[1],3)
        self.line([frame(.026,k/9.) for k in range(-8,9)],SEA[7],2)
        for i in range(2,6):
            self.line([frame(.023*i+.028*v*v,v) for v in [k/9. for k in range(-6,7)]],SEA[4 if i%2 else 6])
        self.lobe(1)
        for s in (-1,1):
            for x in range(3):
                p=frame(.166+x*.028,s*.73)
                q=frame(.25+x*.037,s*.995)
                self.line([p,q],SEA[1],3)
                self.line([p,q],SEA[7])
            p=frame(.142,.915*s)
            self.spot(p,7,DARK)
            self.spot(p,5,SEA[6])
            self.spot(p,4,GILT)
            self.spot(p,2,DARK)
            self.d.point((p[0]+1,p[1]-1),BONE)
        # The dawn star, held in a pale setting down the back.
        for size,col in [(1.,SEA[1]),(.93,'#ba854d'),(.84,PEARL),(.74,SEA[3]),(.42,AQUA),(.21,BONE)]:
            pts=[frame(.339+.171*size*cos(tau*j/8),.46*size*sin(tau*j/8)*(.57 if j%2 else 1.)) for j in range(8)]
            self.d.polygon(pts,col)

    def paint(self):
        self.ribbon(-1,1)
        self.ribbon(1,0)
        self.wing(-1)
        self.lobe(-1)
        self.wing(1)
        self.body()
        # Light bleeds through the skin, but never obliterates a line
        # of the carved silhouette or a cold ridge around the dorsal star.
        data=np.asarray(self.out).copy()
        window=np.where((data[:,:,1]>185)&(data[:,:,2]>195),data[:,:,1],0)
        light=Image.fromarray(window)
        aura=.39*np.asarray(light.filter(ImageFilter.GaussianBlur(2.)))+.73*np.asarray(light.filter(ImageFilter.GaussianBlur(8.)))
        rgb=data[:,:,:3]+aura[:,:,None]*[.26,.74,1.66]
        data[:,:,:3]=np.uint8(rgb.clip(0,255))
        return Image.fromarray(data)


def render():
    art = Image.new("RGBA",(1544,2798))
    data=[]
    x=y=2
    row=0
    for i in range(FRAMES):
        m=Animal(i/FRAMES)
        raw=m.paint()
        a,b,c,d=raw.getbbox()
        assert a>1 and b>1 and c<raw.width-1 and d<raw.height-1
        ratio=.75
        # Snap the dorsal anchor before downsampling. Its position on a
        # single texel remains stable as the bounds grow and contract.
        a,b=a//4*4,b//4*4
        c,d=(c+3)//4*4,(d+3)//4*4
        im=raw.crop((a,b,c,d)).resize((round((c-a)*ratio),round((d-b)*ratio)),Image.Resampling.LANCZOS)
        w,h=im.size
        if x+w>=art.width-2:
            y+=row+4
            x=2
            row=0
        row=max(row,h)
        assert y+h+2<art.height
        art.paste(im,(x,y))
        data.append([x,y,w,h,int((a-m.x)*ratio),int((b-m.y)*ratio)])
        x+=w+4
    art.crop((0,0,art.width,y+row+2)).save(ART/"pilgrims.png")
    (ART/"pilgrims.json").write_text(json.dumps(data,separators=(',',':'))+'\n')


if __name__=="__main__":
    render()
