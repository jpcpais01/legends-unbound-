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
import summons
import hunt
from scenery import gem,crystal,poly,oval,line,dot,glow,ink
from sanctum import SEA,SUN
from botany import begin,lily,TIDE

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


# The reward inks beside the original Night Courier. Each loom has
# separate colours for the opening stroke, backhand, finish and counter.
TRAILS = [
    [
        "052855 164781 02928c 53f9dd d9ffff ffffdd ffd67c f06c5b ff9651 20b9b1 193b68",
        "136182 209195 48bf9d 82f9d1 fefbd3 f5fff8 61fff2 279fdf 475be9 8971ee 2f2871",
        "4b173c 993450 ee6857 ffbb66 fff1a6 fffff1 c5ffe9 57ffc8 2faab8 4076ca 1d236a",
        "133d56 23b3a7 1de8c8 80fff7 ddffff fffdfb fff8ab ffaa53 fa6868 83e5cd 326197",
    ],[
        "100f70 322895 376be0 8cb8fc e5f3ff ffffff ffdc7c 56f6ff 20ceff 486af4 1a4165",
        "28247c 5355ef 317efe 64baff c4faff ffffff d3e7ed ffe893 ffbb68 a096ec 41339c",
        "443749 b47539 e09550 ffd76c fffbca ffffff 8fddfb 43baff 527add a442d7 391c6c",
        "140f52 3946cd 9b91ff aebaff fbefff ffffff e6fffc 49ffff 2e99fd 133a87 081f4d",
    ],[
        "581537 883554 de4238 ff9748 fffca7 fff7df ffe08c ff5558 ea425a e93895 4b204a",
        "510c44 8f2f81 d85a84 ff7d98 ffe4bb ffffeb ffe77d ffaa5e fb7234 d54a29 46213a",
        "55111b bd3228 ff5121 fead2f ffff99 fffff5 ffdf6d ff7247 d43c52 9c306b 461436",
        "601456 ab2669 e54751 ffa540 ffe79e fffff8 ffc8ff ff80ed ff6f9c c1225a 510e2f",
    ],[
        "540c48 8d2b63 c0438a ff9368 fff1b6 fffff6 ffffd4 ffcc7e eb8b7b c65473 432140",
        "551663 91348a b76de6 eea1ff ffe0ff ffffff fff7c1 e9cd75 f69b6b c85c56 543148",
        "721643 b24263 fc7474 fdc961 fffac6 ffffff fff6ce ffb54b ff7751 e04e69 481c61",
        "521e64 c42e73 f65499 ff9982 fff2b2 fffff1 ffeaa7 ffcf65 fb9f7e b469d4 603475",
    ],[
        "351c38 943447 e9423b ff7848 ffd6ab fffff3 fffae1 91eee3 44c2ba 187d95 192649",
        "0c3444 125c6e 1b9c9b 50e4d1 ccfbf4 fffff9 fff8dd ffa96b ff6945 c42532 62112e",
        "4b1022 b72136 ef3430 ff6539 ffac59 fffded fff8d8 ffd874 59e6c6 16838d 1e4a5b",
        "39172a a41a30 e32c34 ff5134 ffb580 fffff7 fffffa effce9 6af8cd 1fb5ad 155568",
    ]
]


def thread(ink,j,u,v,wake,col,a,palette,rng):
    # Hold the leading edge and the spine. Only the free end of the
    # ribbon expresses the cloth, so contact reads the same at speed.
    for k in range(3):
        at=.13+k*.24
        if ink==1:  # paired wakes
            path=at+.08*np.sin(u*11.+k*3.+j)+wake*np.sin(23.*u+k*1.6)*.084
        elif ink==2:  # branching lightning
            n=16+k*6
            noise=rng.uniform(-.116,.116,n)
            path=at+np.interp(u,np.linspace(.0,1.,n),noise)*(1.12-.71*u)
        elif ink==3:  # tapered tongues
            path=at+.19*abs(np.sin(8.*u+k))*wake-.026*np.cos(31.*u+j)*wake
        elif ink==5:  # wing folds, then the narrow tip of a bill
            fold=np.minimum(abs(u-.44-k*.126)*2.6,.39)
            path=at+(.133+fold*.61)*wake*(1 if k!=1 else -1)+.022*np.sin(u*11+j)
        else:  # rose-window cusps
            path=at+.114*abs(np.sin(21.*u+.9*k))*wake+.051*np.cos(7.*u+j)
        q=np.maximum(0,(1.-np.abs(v-path)*(59 if ink==2 else 43)))
        q*=np.clip(u*9.,0.,1.)*np.clip((1.-u)*1.46,0.,1.)
        accent=palette[[3,6,7][k] if ink!=2 else [6,4,3][k]]
        col=col*(1.-q[...,None])+accent*q[...,None]
        a=np.maximum(a,q*.87)
    return col,a


def slash():
    for k in range(len(TRAILS)+1):weave(k)


def weave(ink,write=True):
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
            ['0c055a','2368f7','05bed0','3cfff0','cafff1','fffce2','ffe8ad','ffb753','97f9db','3d93ce','052368']
        ][j]
        if ink:cols=TRAILS[ink-1][j].split()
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
        if j==3:
            # A slit of sky between the bronze and the turquoise tracks.
            fracture=.558+.102*(1-u)**1.56-.036*np.sin(7.*u)
            a*=1.-np.clip(1.-np.abs(v-fracture)*28.,.0,1.)*.95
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
        if ink:col,a=thread(ink,j,u,v,(1.-u)**1.39,col,a,grad(cols),rng)
        col+=rng.uniform(-1.3,1.3,(h,w))[:,:,None]
        rgba=np.dstack((col,255*np.clip(a,0,1)))
        ribbons.paste(Image.fromarray(np.uint8(rgba.clip(0,255))),(0,h*j))
    if write:ribbons.save(OUT/('arcs.png' if not ink else f'arcs{ink}.png'),optimize=True)
    return ribbons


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
    begin(108,105,"lotus")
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
    summons.paint(sprites)
    hunt.paint(sprites)
    impact.paint(sprites)
    pack()
