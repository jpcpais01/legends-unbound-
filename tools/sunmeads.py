"""The Sunmeads. World-space field painting, wind-driven scenery and navigation."""
import json
from pathlib import Path
from random import Random
from math import sin
import random

import numpy as np
import weathering
import countryside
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
sprites = {}
mills = [(826,325,1.11),(1370,974,1.15),(1860,1740,1.12),(2770,1740,1.16)]
rises = [(805,515),(1680,1380),(2640,990)]
wade_limit = .37
fords = [(1120,656),(1245,1380),(2220,1460),(2300,630)]
exit_at = (3000,320)
pastures = [(320,1250),(1760,286),(3040,1630)]
data = dict(names=['The Sunmeads','Lark Rise','Low Pastures','Flax Ford','Sail Hill',
    'Honey Brook','Wildflower Hill','Longwater','Marigold','Eastmere','Saffron Pass','Aurelis'],
    nodes=[(435,300),rises[0],pastures[0],(1100,1380),(1470,690),pastures[1],
           rises[1],(2220,1460),rises[2],pastures[2],(3000,675),exit_at],
    links=[[a,b,46] for a,b in [(0,1),(1,4),(1,2),(2,3),(3,6),(4,6),(4,5),(6,7),(7,8),(8,9),(8,10),(10,11)]],
    bridges=[],shrines=[],caches=[],exit=exit_at,boss=exit_at,packs=[],props=[])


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
            # Several fans of stems share each root. Shorter sprays on
            # the flanks follow the irregular contour of the tussock.
            fan = round(u/9)*7
            x = 50+fan+ri(-4,3)*.65
            y = 72+sin(i+fan*.26)*3.5+sin(j*3.1)*2.-abs(fan)*.18
            h = ru(12,53 if tall else 32)*(1-.36*abs(u)/31)
            v = u*.43+ru(-6,11)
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
        # Blend the lowest shoots into the painted field. Bake the
        # edge into the atlas once for every level of world detail.
        row,col=np.ogrid[:84,:100]
        toe=75-9*((col-50)/27)**2+2.5*np.sin(col*.47+i*3)
        mask=np.clip((toe-row)/12,0,1)
        alpha=np.asarray(im.getchannel('A'))*mask
        im.putalpha(Image.fromarray(alpha.astype('u1')))
        finish('grass2_'+str(i),50,72)


def buildings():
    hamlet.mill(sprites)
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
    for i in range(4):
        fir(i)


def fir(i):
    from math import cos, sin, tau

    start(180,282)
    bark='0d111d 211923 36232b 573328 845033 b97740 e4ac59'.split()
    needles=('0a1422 102333 13323c 1a4447 265858 407263 649167 94af6e d4d982 fff2ac',
             '0b1621 0f262c 163734 234b37 376139 547a3c 809642 a8b54c e6d473 fff2a3')[i%2].split()
    detail=Random(1276+i)
    jitter=detail.randint
    # Long fluted trunk and exposed roots.
    lean=(-5,4,2,-3)[i]
    for dx in range(9,-10,-1):
        k=max(0,3-dx//5+jitter(-1,1))
        line(bark[k],(90+lean,16),(90+dx*.7,211),(90+dx,259),
             (90+dx*2,266+jitter(-2,2)),w=2)
        for _ in range(6):
            y=jitter(223,259)
            line(bark[max(0,k-jitter(1,3))],(90+dx,y),(90+dx+1,y+jitter(2,8)))

    # Six boughs in a whorl, laid down back to front. Keep the same
    # 66 stems and 27 sprays per stem on the meadow's random stream.
    for tier in range(11):
        f=1-tier/10
        x=90+lean*(1-f)
        y=16+f*185
        phase=detail.uniform(0,tau)
        angles=[phase+j*tau/6+detail.uniform(-.17,.17) for j in range(6)]
        for angle in sorted(angles,key=sin):
            across,front=cos(angle),sin(angle)
            reach=(2+65*f)*ru(.65,1.14)
            drop=ri(12,26)+f*(5+front*18)
            def stem(t):
                return x+across*t*reach,y+t*drop+28*t*(1-t)
            line(bark[1],*(stem(t/5) for t in range(6)),w=3)
            # Hanging fans overlap along the arch. The upper, outward
            # needles catch skylight while the lower tips stay in shadow.
            sprays=[]
            for _ in range(27):
                t=ru(.04,1.)
                h=ri(-6,6)
                light=pick([-.75,-.25,0,.5])
                length=ri(1,8)
                sprays.append((t,h,light,length))
            for t,h,light,length in sorted(sprays):
                a,b=stem(t)
                scale=.13+.80*f+.18*(1-t)
                a+=front*h*1.6*scale
                b+=across*h*scale
                dx=(across*(6+length)+front*h)*scale
                dy=(length+5-10*t*t)*scale
                k=int(2.1+2.7*t-1.6*across+light-1.15*f-.16*h*across)
                k=max(1,min(7,k))
                for j in range(6,-6,-1):
                    u=a+dx+j*scale*.72+jitter(-2,2)
                    v=b+dy+(j+jitter(-3,3))*scale
                    tone=max(0,k-j//3-1)
                    line(needles[tone],(a,b),(u,v),w=2)
                    line(needles[tone+1],(u-3,v+1),(u+jitter(0,3),v-jitter(1,4)))
    # A narrow leader rises above the last whorl.
    x=90+lean
    for y in range(24,5,-1):
        for side in (-1,1):
            u=x+side*jitter(1,1+y//4)
            k=jitter(3,5)-side
            line(needles[k],(x,y+3),(u,y-jitter(1,4)),w=2)
            line(needles[k+1],(x,y+1),(u,y-3))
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


def meadow_edges(im,dist,road,side,path,autumn):
    # Mark the track through the high country with sunlit scree and
    # windblown leaves. Keep the two wheel ruts clear all the way through.
    rng=Random(69273)
    r,pick=rng.randint,rng.choice
    paint=ImageDraw.Draw(im,'RGBA')
    for _ in range(460):
        i,j=OX+r(2580,3390),OY+r(-170,865)
        if autumn[j,i]<.22 or road[j,i]<27: continue
        for n in range(r(8,19)):
            a,b=i+r(-20,20),j+r(-14,14)
            dx,dy=r(1,6),r(-4,4)
            paint.line((a,b+1,a+dx,b+dy+1),'#291a205e',3)
            paint.line((a,b,a+dx,b+dy),pick(['#6e2923','#bf4726','#a85a20','#df7b26','#b38932']),2)
            paint.line((a,b-1,a+dx//2,b+dy//2-1),'#ffbc5778')
    for _ in range(920):
        i,j=OX+r(2860,3110),OY+r(62,790)
        if not 31<road[j,i]<75: continue
        w=r(3,10)
        v=r(-2,1)
        paint.line((i,j+1,i+w,j+1+v),'#30212879',3)
        paint.line((i,j,i+w,j+v),pick(['#957053','#b48a54','#bda575']),2)
        paint.line((i,j-1,i+w//2,j-1+v),'#ffdf95ca')
    # Irregular ribbons of poppies, oxeye daisies and cornflowers.
    # Large quiet swathes of wheat separate each drift of colour.
    for _ in range(1150):
        i,j=OX+r(-90,3520),OY+r(-30,2120)
        if dist[j,i]<24 or path[j,i]>.26 or autumn[j,i]>.55: continue
        if min(road[j,i],side[j,i])>143 and r(0,6): continue
        petal=pick(['#dc3621','#ea4a28','#f8eabd','#faf4d6','#8094ec'])
        for n in range(r(12,44)):
            a=i+r(-51,51)
            b=j+r(-16,16)+(a-i)//5
            if path[b,a]>.37 or dist[b,a]<12: continue
            h=r(3,9)
            countryside.blossom(paint,a,b,h,petal)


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
        # A broader gravel bar carries the cart road. The side trail
        # crosses a narrower shoal on the next bend of the same stream.
        bend=blend(abs(y-level)/340)
        meander=center+wave*bend*bend*(3.-2.*bend)
        main=blend((abs(y-level)-56)/100)
        side=blend((abs(y-ford)-39)/72)
        width=(136+bend*(21*np.sin(y*.012)+14))*np.minimum(.62+.38*main,.47+.53*side)
        return abs(x-meander)-width, np.minimum(main,side)
    a,low1=river(1120,656,1380,.4)
    b,low2=river(2220,1460,630,3.8)
    dist=np.minimum(a,b)+roll*32+patch*14+grain*6
    ford=np.where(a<b,low1,low2)
    water=dist<0
    depth=blend(-dist/121.)*(.32+.68*ford)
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
    path=np.maximum(blend((48+patch*20+roll*30+grain*20-road)/30),
                    blend((25+patch*18+grain*10-side)/24)*.76)
    # Foot traffic has kept the understorey short on the rises and at
    # junctions for decades. Retain the original tree and rock scatter
    # beyond these clearings, even where the tracks have faded away.
    cropped=path
    for u,v in rises+pastures+[exit_at]:
        cropped=np.maximum(cropped,blend((92+patch*19-np.hypot((x-u)*.74,y-v))/27))
    # The pass narrows between two granite shoulders, then fans out
    # into the bright, well-worn trail towards Aurelis.
    path=np.maximum(path,blend((65+patch*22+grain*17-road)/38)*autumn)
    for u,v,z in mills:
        clearing=blend((158*z+roll*22-np.hypot(x-u,y-v-48))/34)*.89
        path=np.maximum(path,clearing)
        cropped=np.maximum(cropped,clearing)
    soil=blend(.53+field*1.1+roll*.62+patch*.24+sunbreak*.46)
    soil=blend(soil+np.sin((x+y*1.46)*.005)*.21)
    # Olive, straw and copper in broad bands with a green fringe at the water.
    tones=mix(color('466438'),color('ba962e'),blend(soil*1.6))
    tones=mix(tones,color('d78132'),blend((soil-.61)*2.3))
    tones=mix(tones,color('537743'),blend((130-dist+roll*88)/85)*.85)
    burnish=mix(color('8c5526'),color('a73b1c'),blend(soil+patch*.85))
    burnish=mix(burnish,color('d99424'),blend(roll+field+.29))
    tones=mix(tones,burnish,autumn)
    earth=mix(color('dcb373'),color('bb8958'),autumn)
    countryside.cartway(earth,road,19,roll,patch,grain)
    worn=path*path*(3-2*path)
    tones=mix(tones,earth,worn)
    tones*= (1.+.17*roll+.185*patch+.09*grain)[:,:,None]
    bank=mix(color('dab979'),color('897250'),blend((-dist+14+grain*22)*.039))
    bank=mix(bank,earth,worn*.74)
    del earth,worn
    tones=mix(bank,tones,grassland)
    coast=mix(color('9cd9aa'),color('239c95'),blend(depth*2.7))
    coast=mix(coast,color('154567'),blend((depth-.29)*1.5))
    coast*=(1.+.21*patch+.11*roll+.095*grain+.08*noise(17,5))[:,:,None]
    tones=mix(tones,coast,water)
    # Sandy approaches slope into the water on both banks. Let the
    # wheel ruts show faintly through the gravel as they enter a ford.
    silt=blend((35+roll*20+grain*14+dist)/40)*path*water
    tones=mix(tones,bank,.48*silt)
    # Contours at the edges of the traversable meadow.
    border=np.minimum(np.minimum(x-66,3325-x),np.minimum(y-42,1960-y)*1.36)+roll*34+field*95
    tones*= (.7+.3*blend((border+160)/160))[:,:,None]
    alpha=np.where(water,235.-174*depth,255).astype('uint8')
    grid=np.where(water,np.where(depth<wade_limit,2,0),1)
    grid[border<0]=0
    # Short directional brushstrokes form an understorey even in trampled fields.
    base=np.uint8(np.clip(tones,0,255))
    s.palette(False)
    s.im=Image.fromarray(base)
    s.d=brush=ImageDraw.Draw(s.im)
    # This stream also places scenery. Vary only the paint, keeping
    # every draw from ri, ru and pick in the original order.
    for _ in range(188000):
        i,j=ri(0,W-1),ri(0,H-1)
        c=base[j,i]
        if water[j,i]:
            if depth[j,i]>.48: continue
            r=ri(1,7)
            k=ru(.54,1.3)
            if patch[j,i]<-.08:
                brush.line((i-r,j-r//2,i+r,j+r//2),tuple(np.minimum(255,c*(.64+.4*k)).astype(int)),2)
        elif cropped[j,i]>.45 or dist[j,i]<10 or autumn[j,i]>.6:
            v=ri(1,5)
            brush.line((i,j,i+v,j+1),tuple(np.minimum(255,c*ru(.78,1.19)).astype(int)),ri(1,2))
        else:
            dx=ri(-2,7)
            h=ri(3,10)
            shade=tuple(np.minimum(255,c*ru(.71,.96)).astype(int))
            light=tuple(np.minimum(255,c*ru(1.04,1.27)+[5,5,6]).astype(int))
            for z in range(4):
                a0=i+ri(-6,6)
                b0=j+ri(-4,4)
                tip=(a0+dx+2,b0-h-ri(0,4))
                if patch[j,i]+.55*roll[j,i]>-.22 and path[j,i]<.57:
                    brush.polygon([(a0-2,b0),(a0+dx,b0-h),(a0+1,b0)],shade)
                    brush.line((a0,b0-2,*tip),light)
            if patch[j,i]>.15 and ri(0,8)==0:
                brush.ellipse((i,j-4,i+3,j-2),rgb(pick(['ff4926','ffefba','fff19d'])))

    shade=Image.new('L',(W,H))
    shadow=ImageDraw.Draw(shade)
    # Keep the named overlooks, branch trails and old save points clear.
    reserved=[(*p,57) for p in rises]+[(*p,40) for p in pastures]
    reserved.extend((u+offset,v,58) for u,v in fords for offset in (-126,126))
    def place(key,u,v,z=1.,radius=0):
        i,j=u+OX,v+OY
        # Keep the original reservation in the orchard scatter. Select
        # younger specimens on the near lip of the pass and along the
        # fords, where the crown projects onto the walkable causeway.
        spacing=radius
        if key.startswith(('oak','fir')) and not key.startswith('fire'):
            z={(2690,634):.38,(2739,663):.49,(2788,656):.38,(2868,638):.49,
               (2820,655):.43,(2863,1301):.58,(2747,508):.30,
               (1727,679):.58,(928,1764):.49,(1313,1810):.43,(99,1294):.38,
               (583,1448):.58,(-18,1504):.30,(1622,510):.34,(1419,1917):.58,
               (107,1639):.34,(1598,1622):.30,(890,1587):.38,(332,1505):.49,
               (-139,1658):.49,(-91,578):.58,(54,493):.46}.get((u,v),z)
            if radius: radius=round(73*z)
        data['props'].append((key,u,v,round(z,3)))
        if key.startswith('grass'):
            shadow.ellipse((i-24*z,j-6*z,i+27*z,j+7*z),64)
            return
        if not radius and key.startswith(('fir','rock','oak')):
            shadow.ellipse((i-39*z,j-10*z,i+47*z,j+12*z),146)
        if radius:
            reserved.append((u,v,spacing))
            shadow.ellipse((i-radius,j-radius*.36,i+radius,j+radius*.36),192)
            if key.startswith(('mill','oak','fir','rock')):
                region=np.s_[j-radius:j+radius,i-radius:i+radius]
                dy,dx=np.ogrid[-radius:radius,-radius:radius]
                if key=='mill':
                    grid[region][np.maximum(abs(dx),abs(dy))<104*z]=0
                else:
                    grid[region][dx**2+(dy*1.5)**2<(radius*.77)**2]=0
    doors=[]
    for u,v,z in mills:
        r=round(104*z)
        assert np.all(grid[v+OY-r:v+OY+r,u+OX-r:u+OX+r]==1), (u,v)
        doors.append((u,v+r))
        place('mill',u,v,z,round(151*z))
    # Stone shoulders frame the open track through Saffron Pass.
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
    for i in (-1,1):
        for k,r in enumerate((88,132,180)):
            u=3000+i*r
            v=round(np.interp(u,*zip(*ridge)))-16
            place('rock0_'+str(k+1),u,v,.82+k*.22)
            if k: place('fir'+str(1 if i<0 else 3),u,v-40,.60+k*.12)
    reserved.append((3000,650,103))
    for sign in (-1,1):
        reserved.extend([(3000+sign*127,365,34),(3000+sign*148,550,34),
                         (3000+sign*83,410,24),(3000+sign*114,167,52)])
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
        # A tree lower on the hill can completely hide a mill doorway.
        if tree and any(abs(u-a+.8125*(v-b)) < 380*z+60 and
                        0 < .75*(v-b)-.625*(u-a) < 750*z+125
                        for a,b in doors): continue
        if tree:
            key=pick(['oak1','fir2']) if grove else 'oak'+str(pick([0,1,2,5,6,7]))
            # Keep the first bend and the top of Saffron Pass clear.
            if (u,v) in [(187,555),(3085,814)]:
                reserved.append((u,v,r))
                continue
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
            if b<770 and abs(a-3000)<57: continue
            place('grass2_'+str(variant),a,b,z)
    countryside.margins(s.im,dist,alpha,path,patch,harvest=True)
    meadow_edges(s.im,dist,road,side,path,autumn)
    weathering.footings(s.im,~water,data["props"],data["bridges"],(OX,OY),False)
    sm=shade.filter(ImageFilter.GaussianBlur(6))
    coverage=np.asarray(sm,dtype='f')/255.
    light=1.03+.29*sunbreak+.15*field+.1*roll+.06*grain-.73*coverage
    c=np.asarray(s.im)*light[:,:,None]
    out=Image.fromarray(np.uint8(np.clip(c,0,255)))
    out.putalpha(Image.fromarray(alpha))
    out.save('art/sunmeads.png')
    wilds.lamp_field("sunmeads",None)
    cells=grid[8::16,8::16]
    zones,_=label(cells>0)
    def zone(pt): return zones[(pt[1]+OY)//16,(pt[0]+OX)//16]
    start=zone((480,293))
    assert start
    for u,v in doors:
        for step in (24,64):
            assert zone((u,v+step))==start, (u,v)
    for goal in rises+pastures+[exit_at,(3000,650),(3000,438)]+[(u,v+39) for u,v in rises]:
        assert zone(goal)==start,goal
    for u,v in fords:
        assert cells[(v+OY)//16,(u+OX)//16]==2 and zone((u,v))==start
        assert np.all(cells[(v+OY)//16,(u+OX-160)//16:(u+OX+160)//16]>0)
    cells[zones!=start]=0
    # Sample the painted riverbed at navigation cell centres. Saturate
    # beyond the wading limit to keep interpolation smooth at the edge.
    levels=np.ceil(blend(depth[8::16,8::16]/wade_limit)*9).astype('uint8')
    data['depth']=[''.join(map(str,row)) for row in levels]
    data['grid']=[''.join(map(str,row)) for row in cells]
    # Sand at the river and packed earth on the wheel tracks and trails.
    ground=np.where(grassland[8::16,8::16]<.5,'s',np.where(path[8::16,8::16]>.35,'d','.'))
    data['surface']=[''.join(row) for row in np.where(cells==1,ground,'.')]
    print('Sunmeads',len(data['props']),'objects',np.count_nonzero(cells),'walkable cells',flush=True)


bounds=[(480,293,120),(*exit_at,115)]
if __name__=='__main__':
    grasses()
    buildings()
    atlas=pack()
    landscape()
    Path('art/sunmeads.json').write_text(json.dumps(dict(atlas=atlas,region=data),separators=(',',':')))
