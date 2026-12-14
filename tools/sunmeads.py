"""The Sunmeads. World-space field painting, wind-driven scenery and navigation."""
import json
from math import sin, cos, pi
from pathlib import Path
from random import Random
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, label
from scipy.interpolate import CubicSpline
import sanctuary as s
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
bells = [(805,515),(1680,1380),(2640,990)]
bridges = [(970,1270,656),(2070,2370,1460)]
exit_at = (3000,320)
chests = [(320,1250),(1760,286),(3040,1630)]
data = dict(names=['The Sunmeads','Lark Rise','Low Pastures','Flax Ford','Sail Hill',
    'Honey Brook','Bell Orchard','Longwater','Marigold','Eastmere','Rimegate','Frostmarch'],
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


def trim(x,y,w):
    for j,c in enumerate([ink,'fff0b0','d9a64c','73422d','302234','b17944',ink]):
        box(c,x-w,y+j,x+w,y+j)


def wall(x,y,w,h):
    box(ink,x-w-1,y,x+w+1,y+h)
    for u in range(-w,w+1):
        k = round(2.5+1.8*cos((u/w+.42)*2.67))
        line(stone[max(0,k)],(x+u,y),(x+u,y+h))
    for j in range(y+6,y+h,9):
        line('836048',(x-w,j),(x+w,j))
        for u in range(x-w+ri(3,18),x+w,20):
            line('936d57',(u,j),(u,j-7))
    for _ in range(h*w//13):
        u,v=ri(x-w,x+w),ri(y,y+h)
        line(pick(stone[1:4]),(u,v),(u+ri(1,3),v))


def roof(x,y,w,h):
    poly(ink,(x,y-h-5),(x+w+3,y),(x,y+9),(x-w-3,y))
    for side in (-1,1):
        for j in range(h,0,-6):
            v=x+side*w*(1-j/h)
            t=x+side*w*(1-(j-6)/h)
            poly('376071' if side<0 else '243349',(x,y-j),(v,y-j),(t,y-j+6),(x,y-j+11))
            line('73a9a0' if side<0 else '42566b',(x,y-j+8),(t,y-j+6))
        line(gold,(x,y-h),(x+side*w,y),w=2)
        line(sun,(x,y-h),(x+side*w,y-2))
    line(gold,(x,y-h-22),(x,y+8),w=3)
    line(sun,(x-1,y-h-21),(x-1,y+7))
    oval(gold,x,y-h-7,5,5)
    oval(sun,x-2,y-h-9,2,2)


def buildings():
    start(212,294)
    x=106
    wall(x,102,62,171)
    for j in range(5): trim(x,265+5*j,64+j*3)
    for a in range(-2,3):
        u=x+a*24
        box('34212a',u-4,212,u+4,231)
        box('ffbd4f',u-3,214,u+1,223)
        line(ink,(u-4,218),(u+4,218))
        line(ink,(u,212),(u,230))
    for j in [102,177,200,234,258]: trim(x,j,65)
    for u in [x-57,x-32,x-6,x+22,x+53]:
        line('452538',(u,180),(u,208),w=5)
        line('714132',(u,202),(u+17,182),w=3)
    for j in range(13):
        u=x-72+j*12
        box('412326',u-1,143,u+2,172)
        line('efaf69',(u,143),(u,171))
    for j in [140,163,171]: trim(x,j,76)
    box(ink,x-14,244,x+14,266)
    oval(ink,x,244,14,9)
    for u in range(x-11,x+12,3): box('88422b',u,244,u+1,265)
    trim(x,106,82)
    roof(x,105,82,82)
    # Deep eaves, masonry returns and the shadow from the timber gallery.
    for j,w,h in [(113,62,11),(178,62,14),(207,62,5),(241,62,4)]:
        for i in range(-w,w+1):
            for v in range(j,j+int(h*(1+.34*i/w))):
                c=im.getpixel((x+i,v))
                im.putpixel((x+i,v),tuple(int(a*b) for a,b in zip(c,[.57,.58,.68]))+(c[3],))
    for k in (-1,1):
        for j in range(8):
            u=x+55*k
            box('61404a',u-4,212+6*j,u+4,216+6*j)
            box('c78a52',u-4,212+6*j,u+2,215+6*j)
        line('e9a23c',(x+15*k,246),(x+15*k,264),w=2)
    for j in [248,259]:
        line(ink,(x-11,j),(x+10,j),w=2)
        for u in [-9,9]: oval(gold,x+u,j,1,1)
    finish('mill',x,282)
    # One canvas sail. Its local origin is the axle.
    start(162,48)
    poly('4b2330',(0,30),(148,28),(151,35),(0,36))
    poly('d19c50',(0,30),(148,28),(150,31),(0,32))
    poly(ink,(41,34),(51,3),(152,1),(149,34))
    poly('e8c68a',(44,30),(52,5),(150,3),(147,29))
    for u in range(53,150,12):
        line('945533',(u,4),(u-5,34),w=2)
        line(sun,(u+1,5),(u-4,28))
    for j in (0,1):
        line('a63320',(130+j*7,4),(125+j*7,29),w=4)
    line(sun,(50,5),(149,3),w=2)
    finish('sail',2,33)

    start(160,248)
    x=80
    for u in (42,118):
        wall(u,99,10,131)
        for v in [106,120,194,214,222]: trim(u,v,14)
        line(gold,(u,134),(u,192),w=4)
        line(sun,(u-1,134),(u-1,192))
        roof(u,108,16,40)
    for j in range(3): trim(x,226+5*j,54+j*5)
    wall(x,90,35,22)
    for j in (85,106,116): trim(x,j,42)
    roof(x,85,42,60)
    for k in (-1,1):
        u=x+55*k
        poly('6c1328',(u-6,121),(u+7,121),(u+7,188),(u,177),(u-6,193))
        box('c32d22',u-3,123,u+3,177)
        poly(sun,(u,132),(u+5,147),(u,156),(u-5,147))
        line(gold,(u-7,121),(u+9,121),w=3)
    for r,c in [(14,ink),(12,gold),(10,'204355'),(6,'48d9df'),(3,sun)]: oval(c,x,98,r,r)
    finish('belfry',80,240)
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
    sheet=Image.new('RGBA',(1920,1024))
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
    frost=blend((700-y+np.sin(x*.021)*26+roll*87+field*160+patch*24)/300)*blend((x-2410)/355)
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
    soil=blend(.53+field*1.1+roll*.62+patch*.24+sunbreak*.46)
    soil=blend(soil+np.sin((x+y*1.46)*.005)*.21)
    # Olive, straw and copper in broad bands with a green fringe at the water.
    tones=mix(color('466438'),color('ba962e'),blend(soil*1.6))
    tones=mix(tones,color('d78132'),blend((soil-.61)*2.3))
    tones=mix(tones,color('537743'),blend((130-dist+roll*88)/85)*.85)
    tones=mix(tones,color('9dbbc6'),frost)
    tones=mix(tones,mix(color('cda563'),color('a29da4'),frost),path)
    tones*= (1.-.24*blend((6-rut)/4.)*path+.18*roll+.24*patch+.15*grain)[:,:,None]
    bank=mix(color('dab979'),color('897250'),blend((-dist+14+grain*22)*.039))
    tones=mix(bank,tones,grassland)
    coast=mix(color('9cd9aa'),color('239c95'),blend(depth*2.7))
    coast=mix(coast,color('154567'),blend((depth-.29)*1.5))
    coast*=(1.+.21*patch+.11*roll+.095*grain+.08*noise(17,5))[:,:,None]
    tones=mix(tones,coast,water)
    # Contours at the edges of the traversable meadow.
    border=np.minimum(np.minimum(x-66,3325-x),np.minimum(y-42,1960-y)*1.36)+roll*34+field*95
    tones*= (.7+.3*blend((border+160)/160))[:,:,None]
    alpha=np.where(water,235.-174*depth,255).astype('uint8')
    grid=np.where(dist>5,1,np.where(depth<.175,2,0))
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
        if water[j,i]:
            if depth[j,i]>.48: continue
            r=ri(1,7)
            k=ru(.54,1.3)
            brush.ellipse((i-r,j-r//2,i+r,j+r//2),tuple(np.minimum(255,c*k).astype(int)))
            brush.line((i-r,j,i,j-r//2),tuple(np.minimum(255,c*(k+.23)).astype(int)))
        elif path[j,i]>.45 or dist[j,i]<10 or frost[j,i]>.6:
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
                src=sprites[key][0].getchannel('A')
                w,h=src.size
                mask=src.transpose(Image.Transpose.FLIP_TOP_BOTTOM).transform(
                    (w+int(.38*h),int(.38*h)),Image.Transform.AFFINE,(1,-1,0,0,1/.38,0))
                mask=mask.resize(tuple(round(dim*z) for dim in mask.size))
                shade.paste(121,(i-round(w*z/2),j),mask)
            if key.startswith(('mill','oak','fir','rock')):
                region=np.s_[j-radius:j+radius,i-radius:i+radius]
                dy,dx=np.ogrid[-radius:radius,-radius:radius]
                grid[region][dx**2+(dy*1.5)**2<(radius*.77)**2]=0
    # Footprints are blocked, the freely hanging bells can be reached from either side.
    for u,v in bells: place('belfry',u,v,1,57)
    for u,v in chests: place('chest0',u,v,1,40)
    for u,v,z in [(430,126,.81),(1405,568,1.),(1960,1648,.83),(2730,1750,.78)]: place('mill',u,v,z,round(77*z))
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
        if abs(u-3000)<92: continue
        v=round(np.interp(u,*zip(*ridge)))
        place('rock0_'+str(ri(0,4)),u,v,1.35,0)
        if ri(0,3): place('fir1',u,v-18,ru(.69,1.1))
        reserved.append((u,v,62))
    for v in range(20,643,57):
        place('fir3',2620,v,ru(.6,1.16))
    place('gate0',3000,650,1,103)
    for i in (-1,1):
        for j in (0,1): place('pillar0_2',3000+i*(127+j*21),365+185*j,.87,34)
        place('fire0',3000+i*83,410,1,24)
        place('watchman0',3000+i*114,167,.84,52)
    # Keep meadows open, concentrate shade around the edges and orchard.
    for _ in range(2350):
        u,v=ri(-264,3516),ri(-174,2220)
        i,j=u+OX,v+OY
        snow=frost[j,i]>.35
        if dist[j,i]<14 or road[j,i]<106 or side[j,i]<62: continue
        if not snow and border[j,i]>32 and field[j,i]>-.26 and ri(0,13): continue
        z=ru(.53,1.02)
        tree=ri(0,4)>0
        r=round((73 if tree else 44)*z)
        if any((u-a)**2+(v-b)**2<(r+c+27)**2 for a,b,c in reserved+bounds): continue
        if tree:
            key='fir'+str(pick([1,3])) if snow else 'oak'+str(pick([0,1,2,5,6,7]))
        else:
            key='rock0_'+str(ri(0,4))
        place(key,u,v,z,r)
    for _ in range(1240):
        u,v=ri(-95,3420),ri(-72,2080)
        i,j=u+OX,v+OY
        if dist[j,i]<-4 or frost[j,i]>.55 or path[j,i]>.55: continue
        color_id=1 if dist[j,i]<82 or soil[j,i]<.39 else (0 if soil[j,i]<.74 else 2)
        flowers=ri(9,13) if ri(0,4)==1 else None
        for n in range(ri(4,10)):
            a=u+ri(-79,79)
            b=v+ri(-35,35)
            i,j=a+OX,b+OY
            if dist[j,i]<-4 or path[j,i]>.56 or frost[j,i]>.61: continue
            variant=flowers if flowers and ri(0,3) else color_id+pick([0,3,6])
            place('grass2_'+str(variant),a,b,ru(.63,1.16))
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
