"""The Sunmeads. World-space field painting, wind-driven scenery and navigation."""
import json
from math import sin, cos, pi
from pathlib import Path
from random import Random
import random

import numpy as np
import weathering
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, label
from scipy.interpolate import CubicSpline
import sanctuary as s
import hamlet
import wilds
from wilds import W, H, OX, OY

rng = Random(6329)
ri, pick, ru = rng.randint, rng.choice, rng.uniform
rgb = lambda h: tuple(bytes.fromhex(h))
ink = '241f30'
gold = 'e09a39'
sun = 'fff6ae'
stone = '413645 61505b 886556 af886b d7b886 f4d79a'.split()
sprites = {}
mills = [(201,473,.94),(1360,964,1.),(1900,1760,.97),(2770,1740,1.02)]
bells = [(805,515),(1680,1380),(2640,990)]
bridges = [(970,1270,656),(2070,2370,1460)]
exit_at = (3000,320)
chests = [(320,1250),(1760,286),(3040,1630)]
data = dict(names=['The Sunmeads','Lark Rise','Low Pastures','Flax Ford','Sail Hill',
    'Honey Brook','Bell Orchard','Longwater','Marigold','Eastmere','Goldgate','Aurelis'],
    nodes=[(435,300),bells[0],chests[0],(1100,1380),(1470,690),chests[1],
           bells[1],(2220,1460),bells[2],chests[2],(3000,675),exit_at],
    links=[[a,b,46] for a,b in [(0,1),(1,4),(1,2),(2,3),(3,6),(4,6),(4,5),(6,7),(7,8),(8,9),(8,10),(10,11)]],
    bridges=bridges,shrines=bells,caches=chests,exit=exit_at,boss=exit_at,packs=[],props=[])


def start(w,h):
    global im,d
    im = Image.new('RGBA',(w,h))
    d = ImageDraw.Draw(im)


def finish(key,x,y):
    b = im.getbbox()
    sprites[key] = (im.crop(b),b[0]-x,b[1]-y)


def poly(c,*pts):
    d.polygon(pts,rgb(c))


def line(c,*pts,w=1):
    d.line(pts,rgb(c),w)


def box(c,x,y,u,v):
    d.rectangle((x,y,u,v),rgb(c))


def oval(c,x,y,w,h):
    d.ellipse((x-w,y-h,x+w,y+h),rgb(c))


def grasses():
    # Oat heads, seed sprays, cornflowers and poppies.
    for i in range(14):
        start(100,84)
        palette = ['544623 887029 b29131 d5ad48 f8d773 fff4ad',
                   '2b482e 52642a 809034 a8b143 d9c85d ffe994',
                   '683a26 984f24 c07629 e79d35 ffc655 ffed94'][i%3].split()
        tall = i<6
        for j in range(92):
            u = ri(-31,31)
            x,y = 50+u,72+ri(-4,3)
            h = ru(12,53 if tall else 32)*(1-.32*abs(u)/31)
            v = u*.27+ru(-6,11)
            tip = (x+v,y-h)
            m = (x+v*.34,y-h*.7)
            k = ri(0,2)
            poly(palette[k],(x-2,y),m,tip,(x+1,y))
            line(palette[k+2],(x,y-h*.24),m,tip)
            if tall and j%4==0:
                a,b=tip
                line(palette[3],tip,(a+3,b-9),w=3)
                line(palette[5],(a-1,b-2),(a+3,b-11))
                line(palette[4],(a,b-4),(a+4,b-8))
            elif i>=9 and j%6==0:
                a,b=tip
                color=['f7471f','fff8cd','849dff','ffb422','fff8cd'][i-9]
                oval('593023',a,b+2,3,2)
                oval(color,a,b,3,2)
                oval('ffd34d',a,b,1,1)
        finish('grass2_'+str(i),50,72)


def buildings():
    hamlet.mill(sprites)
    hamlet.belfry(sprites)
    # Tensioned linen panels and a tapered spar. Each spar is rotated
    # inside the same oblique plane as the mill's front wall.
    start(244,70)
    poly(ink,(0,49),(234,49),(236,59),(0,65))
    poly('894735',(0,51),(232,51),(233,57),(0,61))
    line('ecad5c',(0,52),(232,52),w=2)
    poly(ink,(47,50),(66,4),(239,1),(234,51))
    poly('c09057',(51,49),(68,6),(237,3),(232,49))
    for j in range(10):
        u=68+17*j
        k=15-j
        t=6-j*.3
        poly('ead29b',(u,t),(u+15,t),(u+15-k,46),(u-k,47))
        poly('ffedb9',(u+2,t+3),(u+12,t+2),(u+10-k,40),(u+2-k,45))
        line('764030',(u,t),(u-k,56),w=2)
        line(sun,(u+1,t),(u-k+1,48))
    for u in [201,214]:
        line('9a2c28',(u,4),(u-7,48),w=6)
        line('de5530',(u-2,4),(u-9,48),w=2)
    for u in [22,30,51,118,226]:
        box(ink,u,51,u+4,58)
        line(gold,(u,52),(u,57))
    finish('sail',2,56)
    start(64,84)
    box(ink,29,1,34,69)
    oval(gold,32,68,6,6)
    for w,c in [(27,ink),(25,'8c4221'),(23,gold),(18,'f2b83d')]:
        poly(c,(32-w,60),(38-w,48),(42-w,22),(32,13),(22+w,22),(26+w,48),(32+w,60))
    poly(sun,(13,52),(18,24),(26,20),(20,47))
    poly('a34722',(40,18),(49,25),(53,52),(41,47))
    for j in [26,44,55,59]:
        w=19 if j<50 else 26
        line('834429',(32-w,j),(32+w,j),w=2)
        line(sun,(32-w,j+1),(38,j+1))
    oval(ink,32,60,24,3)
    # Raised bronze sunburst under a patinated crown.
    for j in [23,48]:
        for u in range(-13,15,4):
            oval('713528',32+u,j,1,1)
            line(sun,(32+u,j),(33+u,j))
    for k in (-1,1):
        line('572735',(32+k*15,23),(32+k*19,46),(32+k*25,56),w=2)
        line('f5b247',(32+k*14,22),(32+k*18,46),(32+k*24,55))
    for w,c in [(8,'713528'),(6,sun),(4,'a64d1d'),(2,sun)]:
        poly(c,(32,35-w),(32+w*.78,35),(32,35+w),(32-w*.78,35))
    oval('502328',32,65,6,6)
    oval('d18c32',31,65,4,4)
    oval(sun,30,64,2,2)
    finish('bell',32,2)
    for i in range(4):
        start(180,282)
        box('443441',85,145,95,269)
        for j in range(33):
            y=227-j*6
            w=(y-16)*.33
            for side in (-1,1):
                u=90+side*w*ru(.65,1.14)
                v=y+ri(12,26)
                poly('12283b',(90,y-56),(u,v),(90,y+11))
                for n in range(27):
                    t=ru(.04,1.)
                    a,b=90+(u-90)*t,y-22+t*(v-y+19)+ri(-6,6)
                    c=pick(['2d5264','4d7687','89abbd','c6d9da'] if i%2 else ['203a3b','305657','49695c','71805a'])
                    poly(c,(a-6,b-7),(a+7,b+2),(a-1,b+ri(1,8)))
        finish('fir'+str(i),90,269)


def pack():
    # A separate atlas so the two earlier regions rebuild unchanged.
    sheet=Image.new('RGBA',(1920,1536))
    table={}
    x=y=h=3
    for name,(img,dx,dy) in sorted(sprites.items(),key=lambda z:-z[1][0].height):
        if x+img.width+3>sheet.width: y+=h+5; x=h=3
        sheet.paste(img,(x,y))
        table[name]=[x,y,img.width,img.height,dx,dy]
        x+=img.width+6
        h=max(h,img.height)
    sheet.crop((0,0,1920,y+h+3)).save('art/harvest.png')
    return table


def goldgate(im,shade):
    """The cart tracks end on a limestone stair. Brass and verdigris
    pavement continues from the stair to a rose in the city forecourt."""
    # Do not consume any draws from the placement stream.
    rng=Random(28683)
    r,pick=rng.randint,rng.choice
    cx=OX+exit_at[0]
    paint=ImageDraw.Draw(im,'RGBA')
    shadow=ImageDraw.Draw(shade)
    iron='#2d2b37'
    bronze='#664632'
    brass='#c19352'
    glint='#f2d68c'
    jade='#1d5656'
    stone=['#72625a','#867260','#94806e','#827365','#9f8871','#7e7169']

    def slab(x,y,w,h,base):
        nick=r(1,5)
        border=[(x,y+nick),(x+nick,y),(x+w-4,y),(x+w,y+2),(x+w-1,y+h-3),
                (x+w-4,y+h),(x+1,y+h)]
        paint.polygon(border,base,outline='#493e3a')
        paint.line([(x+1,y+h-1),(x+1,y+nick),(x+nick,y+1),(x+w-5,y+1)],'#dfbd859a')
        paint.line([(x+3,y+h-1),(x+w-4,y+h-1),(x+w-2,y+2)],'#4a3e4374',2)
        for _ in range(w//2):
            u,v=x+r(3,w-7),y+r(2,h-2)
            paint.line((u,v,u+r(1,4),v+r(-1,1)),pick(['#f8eab436','#241c291e','#4e34382a']))
        if r(0,5)==0:
            u=x+r(4,w-8)
            path=[(u,y),(u-3,y+4),(u+3,y+6),(u+5,y+h-2)]
            paint.line([(a+1,b) for a,b in path],'#f4cc8c67')
            paint.line(path,'#3c313878')

    # Worn-in stones in the ochre cart track, thickening towards the gate.
    for j in range(10):
        y=738+22*j
        center=cx-int((j+1)**1.39*6.8)
        for n in range(-4,4):
            if r(0,10)<j+abs(n): continue
            u=center+n*26+r(-6,4)
            slab(u,y+OY+r(-3,4),r(19,30),r(14,22),pick(stone[2:]))
    for j in range(41):
        y=OY+650-j*24
        half=181+int(35*cos(j*.32))
        for n in range(-6,6):
            u=38*n+19*(j%2)
            if abs(u+19)>half+r(-24,22): continue
            slab(cx+u,y-24,38,24,pick(stone))

    # Polished copper edges with strips of green inlaid stone. Intermittent
    # rhombi form the same motif seen on the enameled pillars.
    for side in (-1,1):
        for band in [69,147]:
            x=cx+side*band
            for n in range(25):
                y=OY+650-n*40
                paint.rectangle((x-7,y-40,x+7,y),iron)
                paint.rectangle((x-4,y-39,x+5,y-1),pick([jade,'#194444','#285c5c']))
                for off,c in [(-6,brass),(-5,glint),(4,bronze),(6,brass)]:
                    paint.line((x+off,y-39,x+off,y-1),c)
                points=[(x,y-33),(x+7,y-20),(x,y-7),(x-7,y-20)]
                paint.polygon(points,bronze,glint)
                paint.polygon([(x,y-27),(x+3,y-20),(x,y-13),(x-3,y-20)],brass)
    # Fan of shallow steps, with a bright chamfer and an occluded riser.
    for j in range(7):
        y=OY+650+13*j
        half=171-6*j
        paint.rectangle((cx-half,y,cx+half,y+12),iron)
        for i in range(-5,5):
            x1,x2=[cx+round(half*k/5) for k in (i,i+1)]
            paint.rectangle((x1+1,y,x2,y+9),pick(stone[1:]))
            paint.line((x1+1,y+1,x2-1,y+1),'#d0b188')
            paint.line((x1+1,y+8,x2-1,y+8),'#ecd5a0')
            paint.line((x1+2,y+10,x2-1,y+10),bronze)
        for side in (-1,1):
            x=cx+side*round(half*.73)
            paint.rectangle((x-6,y,x+6,y+9),jade,brass)
            paint.line((x-4,y+1,x+4,y+1),glint)

    # A stained-glass rose translated into alternating limestone and
    # glazed tesserae. The facets share points along every spoke.
    cy=OY+exit_at[1]
    def radial(radius,i):
        t=i*pi/16
        return round(cx+radius*cos(t)),round(cy+radius*sin(t))
    def ring(radius,c,width=1):
        paint.ellipse((cx-radius,cy-radius,cx+radius,cy+radius),outline=c,width=width)
    for radius,c,width in [(106,iron,4),(105,brass,2),(99,iron,14),(98,glint,2),
                           (95,jade,9),(87,brass,2),(82,bronze,2),(78,iron,3),(76,glint,1)]:
        ring(radius,c,width)
    for i in range(32):
        paint.line([radial(85,i),radial(99,i)],iron,2)
        paint.line([radial(86,i+.14),radial(98,i+.14)],brass)
        paint.polygon([radial(95,i+.5),radial(91,i+.7),radial(87,i+.5),radial(91,i+.3)],brass)
    for i in range(0,32,2):
        peak=radial(75 if i%4==0 else 57,i)
        tip=radial(47,i)
        a,b=[radial(29,i+v) for v in (-1.35,1.35)]
        paint.polygon([peak,a,radial(11,i),b],iron,bronze)
        paint.polygon([peak,a,tip],glint)
        paint.polygon([peak,b,tip],brass)
        paint.polygon([tip,b,radial(15,i),a],pick([jade,'#1d474e','#316b69']),brass)
    for radius,c,width in [(22,iron,5),(21,brass,2),(17,glint,1),(14,jade,13),(10,iron,2)]:
        ring(radius,c,width)
    paint.polygon([radial(10,i) for i in (0,8,16,24)],brass,glint)

    # Fallen leaves collect along the edge of the road and in broken
    # joints. Reserve the middle where feet have swept them aside.
    for _ in range(420):
        y=r(-290,956)
        half=139 if y<740 else 84
        u=r(half,408)*pick([-1,1])-int(max(0,y-733)*.48)
        if r(0,8)==0: u=int(u*.29)
        for n in range(r(6,23)):
            a=cx+u+r(-18,18)
            b=OY+y+r(-12,12)
            dx,dy=r(1,6),r(-4,4)
            paint.line((a,b+1,a+dx,b+dy+1),'#291a205e',3)
            paint.line((a,b,a+dx,b+dy),pick(['#6e2923','#bf4726','#a85a20','#df7b26','#b38932']),2)
            paint.line((a,b-1,a+dx//2,b+dy//2-1),'#ffbc5778')
    # Long afternoon shadows of the two arcades and gatehouse.
    for sign in (-1,1):
        for x,y,h,w in [(127,365,252,31),(148,550,252,31),(114,167,297,43),(119,650,218,49)]:
            x,y=cx+sign*x,OY+y
            shadow.polygon([(x-w,y+8),(x+w,y+8),(x+w*2//3,y+h//2),(x-w*2//3,y+h//2)],99)
            shadow.polygon([(x-w,y+9),(x+w,y+9),(x+w,y-11),(x-w,y-11)],173)


def landscape():
    random.seed(1201)
    rng2=np.random.default_rng(35890)
    y,x=np.ogrid[-OY:H-OY,-OX:W-OX]
    y=y.astype('f')
    x=x.astype('f')
    def noise(u,v=None):
        small=rng2.random((H//(v or u),W//u),dtype='f')
        return np.asarray(Image.fromarray(small).resize((W,H),Image.Resampling.BICUBIC))-.5
    def blend(a):
        return np.clip(a,0.,1.)
    def mix(a,b,t):
        return a+(b-a)*t[:,:,None]
    def color(h):
        return np.array(rgb(h),dtype='f')

    grain=noise(5,3)
    patch=noise(30,18)
    field=noise(260,145)
    sunbreak=noise(540,370)
    roll=noise(92,46)
    autumn=blend((700-y+np.sin(x*.021)*26+roll*87+field*160+patch*24)/300)*blend((x-2410)/355)
    # Both channels run north to south, narrowing to gravel fords.
    def river(center,level,ford,phase):
        wave=136*np.sin(y*.005+phase)+68*np.sin(y*.009+phase)
        upright=blend((abs(y-level)-145)/204)
        meander=center+wave*upright*upright*(3.-2.*upright)
        crossing=blend((abs(y-ford)-39)/72)
        width=(136+upright*(21*np.sin(y*.012)+14))* (.47+.53*crossing)
        return abs(x-meander)-width, crossing
    a,low1=river(1120,656,1380,.4)
    b,low2=river(2220,1460,630,3.8)
    dist=np.minimum(a,b)+roll*32+patch*14+grain*6
    ford=np.where(a<b,low1,low2)
    for u,v,h in bridges: wilds.channel(dist,grain,patch,u,v,h)
    water=dist<0
    depth=blend(-dist/121.)*(.14+.86*ford)
    grassland=blend((dist-6+roll*44+grain*8)/48.)
    # Softly worn twin wheel tracks follow a spline, with smaller side trails.
    def trail(points):
        mask=Image.new('L',(W,H))
        curve=CubicSpline(np.arange(len(points)),points)
        pts=curve(np.linspace(0,len(points)-1,400))+[OX,OY]
        ImageDraw.Draw(mask).line([tuple(row) for row in pts],255,2)
        return distance_transform_edt(np.asarray(mask)==0).astype('f')
    road=trail([(42,162),(480,293),(644,516),(799,573),(970,656),(1270,656),(1520,725),
                (1570,986),(1510,1220),(1680,1438),(1920,1510),(2070,1460),(2370,1460),
                (2540,1290),(2640,1048),(2830,940),(3000,665),(3000,320),(3030,-94)])
    side=np.minimum(trail([(594,449),(338,741),(320,1250),(724,1366),(1170,1380),(1515,1237),
        (1830,850),(2080,640),(2470,632),(2855,926)]),
        trail([(477,303),(657,205),(1050,139),(1760,286),(1887,686),(2310,1192),(3040,1630)]))
    rut=abs(road+patch*5+grain*2-19)
    path=np.maximum(blend((48+patch*20+roll*30+grain*20-road)/30),
                    blend((25+patch*18+grain*10-side)/24)*.76)
    for u,v in bells+chests+[exit_at]:
        path=np.maximum(path,blend((92+patch*19-np.hypot((x-u)*.74,y-v))/27))
    for u,v,z in mills:
        path=np.maximum(path,blend((154*z+roll*22-np.hypot(x-u+48,y-v))/34)*.89)
    soil=blend(.53+field*1.1+roll*.62+patch*.24+sunbreak*.46)
    soil=blend(soil+np.sin((x+y*1.46)*.005)*.21)
    # Olive, straw and copper in broad bands with a green fringe at the water.
    tones=mix(color('466438'),color('ba962e'),blend(soil*1.6))
    tones=mix(tones,color('d78132'),blend((soil-.61)*2.3))
    tones=mix(tones,color('537743'),blend((130-dist+roll*88)/85)*.85)
    burnish=mix(color('8c5526'),color('a73b1c'),blend(soil+patch*.85))
    burnish=mix(burnish,color('d99424'),blend(roll+field+.29))
    tones=mix(tones,burnish,autumn)
    tones=mix(tones,mix(color('cda563'),color('ad8556'),autumn),path)
    tones*= (1.-.24*blend((6-rut)/4.)*path+.18*roll+.24*patch+.15*grain)[:,:,None]
    bank=mix(color('dab979'),color('897250'),blend((-dist+14+grain*22)*.039))
    tones=mix(bank,tones,grassland)
    coast=mix(color('9cd9aa'),color('239c95'),blend(depth*2.7))
    coast=mix(coast,color('154567'),blend((depth-.29)*1.5))
    coast*=(1.+.21*patch+.11*roll+.095*grain+.08*noise(17,5))[:,:,None]
    tones=mix(tones,coast,water)
    # Cut past the turf into strata of sunlit limestone. The channels
    # have a vertical near face under the far bank, tapering to zero
    # at both gravel crossings so the wading path stays at water level.
    drop=wilds.bank_depth(~water)
    height=np.int16((35+roll*26+patch*11)*ford**2)
    wilds.anchor_banks(height,bridges)
    cliff=water & (drop<=height)
    j,i=np.nonzero(cliff)
    d=drop[j,i]
    t=d/height[j,i]
    ledge=(d+patch[j,i]*17+grain[j,i]*6)%15
    vein=(i+j*.8125+roll[j,i]*46+d*.17+patch[j,i]*7)%27
    luma=.8-.57*t+.47*patch[j,i]+.26*grain[j,i]+.21*roll[j,i]
    luma+=(ledge<2)*.19-(ledge>13)*.32-(vein<2)*.26+(vein<4)*.08
    luma+=.19*(d<4)-.21*((d>=4)&(d<9))
    lut=np.array([rgb(c) for c in '102632 20383c 354445 4c5350 756554 948064 b89d74 e1b87c ffdd90'.split()])
    tones[j,i]=lut[np.clip((luma*9).astype(int),0,8)]
    toe=water & ~cliff & (height>8) & (drop<height+27)
    tones[toe]*=np.clip(.39+.026*(drop-height)[toe],.4,1.)[:,None]
    # Contours at the edges of the traversable meadow.
    border=np.minimum(np.minimum(x-66,3325-x),np.minimum(y-42,1960-y)*1.36)+roll*34+field*95
    tones*= (.7+.3*blend((border+160)/160))[:,:,None]
    alpha=np.where(water,235.-174*depth,255).astype('uint8')
    grid=np.where(dist>5,1,np.where(depth<.175,2,0))
    alpha[cliff]=255
    alpha[toe & (drop<height+4+grain*5)]=232
    grid[cliff]=0
    grid[border<0]=0
    for u,v,h in bridges:
        grid[h+OY-97:h+OY+105,u+OX:v+OX]=0
        grid[h+OY-52:h+OY+53,u+OX-24:v+OX+24]=1
    # Short directional brushstrokes form an understorey even in trampled fields.
    base=np.uint8(np.clip(tones,0,255))
    s.palette(False)
    s.im=Image.fromarray(base)
    s.d=brush=ImageDraw.Draw(s.im)
    for _ in range(188000):
        i,j=ri(0,W-1),ri(0,H-1)
        c=base[j,i]
        if cliff[j,i]: continue
        if water[j,i]:
            if depth[j,i]>.48: continue
            r=ri(1,7)
            k=ru(.54,1.3)
            brush.ellipse((i-r,j-r//2,i+r,j+r//2),tuple(np.minimum(255,c*k).astype(int)))
            brush.line((i-r,j,i,j-r//2),tuple(np.minimum(255,c*(k+.23)).astype(int)))
        elif path[j,i]>.45 or dist[j,i]<10 or autumn[j,i]>.6:
            v=ri(1,5)
            brush.line((i,j,i+v,j+1),tuple(np.minimum(255,c*ru(.57,1.3)).astype(int)),ri(1,2))
        else:
            dx=ri(-2,7)
            h=ri(3,10)
            shade=tuple(np.minimum(255,c*ru(.57,.98)).astype(int))
            light=tuple(np.minimum(255,c*ru(1.09,1.4)+[6,6,9]).astype(int))
            for z in range(4):
                a0=i+ri(-6,6)
                b0=j+ri(-4,4)
                brush.line((a0,b0,a0+dx,b0-h),shade,2)
                brush.line((a0+1,b0-2,a0+dx+2,b0-h-ri(0,4)),light)
            if patch[j,i]>.15 and ri(0,8)==0:
                brush.ellipse((i,j-4,i+3,j-2),rgb(pick(['ff4926','ffefba','fff19d'])))
    s.stone,s.shade='b49271','402c36'
    for u,v,h in bridges: wilds.crossing(u,v,h,False,alpha)

    shade=Image.new('L',(W,H))
    shadow=ImageDraw.Draw(shade)
    reserved=[]
    def place(key,u,v,z=1.,radius=0):
        i,j=u+OX,v+OY
        data['props'].append((key,u,v,round(z,3)))
        if key.startswith('grass'):
            shadow.ellipse((i-24*z,j-6*z,i+27*z,j+7*z),64)
            return
        if radius:
            reserved.append((u,v,radius))
            shadow.ellipse((i-radius,j-radius*.36,i+radius,j+radius*.36),192)
            shadow.ellipse((i+2,j-radius*.3,i+radius*2.4,j+radius*.9),108)
            if key in ['belfry','mill']:
                # Project the building's silhouette along the same vector as the hero.
                src,dx,dy=sprites[key]
                mask,_,ofs=wilds.cast_shadow(src,z,dx,dy)
                shade.paste(145,(i+int(ofs[0]),j+int(ofs[1])),mask)
            if key.startswith(('mill','oak','fir','rock')):
                region=np.s_[j-radius:j+radius,i-radius:i+radius]
                dy,dx=np.ogrid[-radius:radius,-radius:radius]
                if key=='mill':
                    grid[region][np.maximum(abs(dx),abs(dy))<104*z]=0
                else:
                    grid[region][dx**2+(dy*1.5)**2<(radius*.77)**2]=0
    # Footprints are blocked, the freely hanging bells can be reached from either side.
    for u,v in bells: place('belfry',u,v,1,57)
    for u,v in chests: place('chest0',u,v,1,40)
    for u,v,z in mills:
        assert dist[v+OY,u+OX]>130, (u,v,dist[v+OY,u+OX])
        place('mill',u,v,z,round(151*z))
    for u,v,h in bridges:
        for i in (u-18,v+18):
            place('pillar0_0',i,h-69,.9,35)
    # A rim of outcrops and firs funnels the last part of the trail through
    # a single pass. The runtime opens its five navigation cells at the third bell.
    ridge=[(2592,643),(2750,735),(2880,690),(3000,650),(3110,676),(3350,574)]
    rim=np.interp(x,*zip(*ridge))
    grid[(x>=2592)&(y<=rim)&((abs(y-rim)<45)|(x<2660))]=0
    grid[(abs(x-3000)<42)&(abs(y-650)<105)]=1
    for u in range(2592,3440,49):
        if abs(u-3000)<210: continue
        v=round(np.interp(u,*zip(*ridge)))
        place('rock0_'+str(ri(0,4)),u,v,1.35,0)
        if ri(0,3): place('oak1' if u in (2690,3180) else 'fir0',u,v-66,ru(.69,1.1))
        reserved.append((u,v,62))
    for v in range(20,544,67):
        place('oak6' if v%4==0 else 'fir2',2620,v,ru(.6,1.16))
    place('gate0',3000,650,1,103)
    for i in (-1,1):
        for j in (0,1): place('pillar0_2',3000+i*(127+j*21),365+185*j,.87,34)
        place('fire0',3000+i*83,410,1,24)
        place('watchman0',3000+i*114,167,.84,52)
    # Keep meadows open, concentrate shade around the edges and orchard.
    for _ in range(2350):
        u,v=ri(-264,3516),ri(-174,2220)
        i,j=u+OX,v+OY
        grove=autumn[j,i]>.35
        if dist[j,i]<14 or road[j,i]<106 or side[j,i]<62: continue
        if not grove and border[j,i]>32 and field[j,i]>-.26 and ri(0,13): continue
        z=ru(.53,1.02)
        tree=ri(0,4)>0
        r=round((73 if tree else 44)*z)
        if any((u-a)**2+(v-b)**2<(r+c+27)**2 for a,b,c in reserved+bounds): continue
        if tree:
            key=pick(['oak1','fir2']) if grove else 'oak'+str(pick([0,1,2,5,6,7]))
        else:
            key='rock0_'+str(ri(0,4))
        place(key,u,v,z,r)
    for _ in range(1240):
        u,v=ri(-95,3420),ri(-72,2080)
        i,j=u+OX,v+OY
        if dist[j,i]<-4 or autumn[j,i]>.55 or path[j,i]>.55: continue
        color_id=1 if dist[j,i]<82 or soil[j,i]<.39 else (0 if soil[j,i]<.74 else 2)
        flowers=ri(9,13) if ri(0,4)==1 else None
        for n in range(ri(4,10)):
            a=u+ri(-79,79)
            b=v+ri(-35,35)
            i,j=a+OX,b+OY
            if dist[j,i]<-4 or path[j,i]>.56 or autumn[j,i]>.61: continue
            if any(max(abs(a-m),abs(b-n))<114*z for m,n,z in mills): continue
            variant=flowers if flowers and ri(0,3) else color_id+pick([0,3,6])
            z=ru(.63,1.16)
            # Let grain crowd the broken grassy margins, never the swept
            # steps, threshold or gold bands of the new processional way.
            if b<770 and abs(a-3000)<(151 if b<665 else 121): continue
            place('grass2_'+str(variant),a,b,z)
    goldgate(s.im,shade)
    weathering.footings(s.im,~water,data["props"],bridges,(OX,OY),False)
    sm=shade.filter(ImageFilter.GaussianBlur(6))
    coverage=np.asarray(sm,dtype='f')/255.
    light=1.03+.29*sunbreak+.15*field+.1*roll+.06*grain-.73*coverage
    c=np.asarray(s.im)*light[:,:,None]
    out=Image.fromarray(np.uint8(np.clip(c,0,255)))
    out.putalpha(Image.fromarray(alpha))
    out.save('art/sunmeads.png')
    height=sm.point(lambda v:v*.54)
    warm=Image.new('L',(W,H))
    for i in (-1,1): ImageDraw.Draw(warm).ellipse((OX+3000+i*83-52,OY+339,OX+3000+i*83+52,OY+453),181)
    Image.merge('RGB',(sm,height,warm.filter(ImageFilter.GaussianBlur(36)))).resize((W//4,H//4),Image.Resampling.BOX).save('art/sunmeads_light.png')
    cells=grid[8::16,8::16]
    zones,_=label(cells>0)
    def zone(pt): return zones[(pt[1]+OY)//16,(pt[0]+OX)//16]
    start=zone((480,293))
    assert start
    for goal in bells+chests+[exit_at,(3000,650)]+[(u,v+39) for u,v in bells]:
        assert zone(goal)==start,goal
    cells[zones!=start]=0
    data['grid']=[''.join(map(str,row)) for row in cells]
    print('Sunmeads',len(data['props']),'objects',np.count_nonzero(cells),'walkable cells',flush=True)


bounds=[(480,293,120),(*exit_at,115)]
if __name__=='__main__':
    grasses()
    buildings()
    atlas=pack()
    landscape()
    Path('art/sunmeads.json').write_text(json.dumps(dict(atlas=atlas,region=data),separators=(',',':')))
