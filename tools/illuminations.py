"""Pigmented enamel, gilt tracery and ink maps for the player's field guide."""
import json
from math import sin, cos, pi, tau
from random import Random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

def tint(c):
    return np.array(tuple(bytes.fromhex(c)))

def raster(a):
    return Image.fromarray(np.uint8(np.clip(a,0,255)))

def radial(p,a,r):
    return (p[0]+r*cos(a),p[1]+r*sin(a))

def signet(i):
    # Work in the same 160-unit frame as the copper seal on the action bar.
    glow=['ea5223','3dabe7','478cff','f78c22','7c55fc','379c8d',
          'd11649','f6541c','347bd9','9d3cce','5597ea','e7a235',
          'f49222','24aaaa','844ce2','639331','4e69c6','d94273','cd7139'][i]
    light=['ffdf82','bcffff','bffafa','ffc457','ffd9ff','acfce4',
           'ff9599','ffb84e','98ffff','ffbef9','c4ffff','ffda74',
           'ffe56c','abffff','d19bff','cdf581','a7bdff','ffc8dc','ffdc83'][i]
    rng=Random(i*37)
    y,x=np.mgrid[-80:80,-80:80]
    r=np.hypot(x,y)
    a=np.arctan2(y,x)
    noise=np.random.default_rng(i).uniform(-4,4,r.shape)
    vignette=(1-r/79).clip(0,1)
    rays=np.maximum(0,np.cos(15*a+r*.052))**9
    grain=.085*np.sin(3*a+.084*r)+.043*rays+.036*np.sin(8*a+.034*r)
    field=raster([10,9,21]+(vignette**1.7*.48+grain*vignette)[:,:,None]*tint(glow)+noise[:,:,None])
    field.putalpha(Image.fromarray(np.uint8(r<=54)*255))
    etching=Image.new('RGBA',(160,160))
    d=ImageDraw.Draw(etching)
    p=(80,80)
    hot='#fff9df'
    def line(points,w=3,c=hot):
        d.line(points,'#'+glow,w+6,joint='curve')
        d.line(points,'#'+light,w+3,joint='curve')
        d.line(points,c,w,joint='curve')
    def edge(points):
        d.polygon(points,'#'+light)
        d.polygon([points[0],points[1],points[-1]],hot)
    def star(q,r,n=4):
        pts=[radial(q,j*pi/n,r if j%2==0 else r*.27) for j in range(2*n)]
        d.polygon(pts,'#'+light)
        d.polygon([radial(q,j*pi/n,r*.7 if j%2==0 else r*.12) for j in range(2*n)],hot)
    def arc(radius,start,end,w=2):
        line([radial(p,start+(end-start)*j/34,radius) for j in range(35)],w)
    def bolt(x,y,scale):
        edge([(x+18*scale,y-39*scale),(x-22*scale,y+3*scale),(x-3*scale,y+3*scale),
              (x-13*scale,y+36*scale),(x+18*scale,y-6*scale),(x+1*scale,y-6*scale)])
    if i==0:
        edge([(114,47),(86,100),(85,80),(46,111),(74,74),(58,74)])
        line([(49,80),(62,63),(86,55)])
        line([(80,112),(99,99),(111,75)])
        star((109,50),13)
    elif i in [1,10]:
        if i==1:
            for j in range(6):
                a=j*pi/3-pi/2
                line([p,radial(p,a,41)],2)
                for k in [-1,1]:
                    line([radial(p,a,21),radial(p,a+k*.41,34)],2)
        else:
            for j in [-1,0,1]:
                q=radial((80,108),-pi/2+j*.64,68 if not j else 48)
                edge([q,(q[0]+10,q[1]+22),(80,109),(q[0]-10,q[1]+22)])
            line([(48,103),(80,117),(112,103)])
        star(p,17)
    elif i in [2,8,14]:
        if i==2:
            line([(48,91),(65,67),(74,66)])
            line([(92,96),(108,73)])
        elif i==8:
            for q in [(54,91),(105,65)]:
                star(q,16)
                line([q,p],2)
        else:
            arc(32,-.78,1.3)
            arc(32,2.4,4.4)
            for q in [(45,79),(115,79)]: star(q,9)
        bolt(80,80,1.16)
    elif i in [3,9]:
        for j in range(3):
            a=j*tau/3+.15
            pts=[radial(p,a+t*.16,41-t*1.7) for t in range(15)]
            edge(pts+[radial(p,a+t*.16,41-t*1.7-sin(t*.22)*10) for t in range(14,-1,-1)])
        if i==9:
            arc(13,0,tau)
            d.ellipse((70,70,90,90),'#17132a')
        else: star(p,16)
    elif i in [4,5,11]:
        for j in [-1,0,1]:
            a=-.8+j*(.48 if i==5 else 0)
            q=radial((65,95),a+pi*.5,j*18 if i!=5 else 0)
            end=radial(q,a,60-11*abs(j))
            line([radial(q,a,-16+10*abs(j)),end],2)
            if i==5:
                edge([end,radial(end,a+2.7,20),radial(end,a+pi,13),radial(end,a+3.6,20)])
            else: star(end,15 if not j else 9)
        if i==11: arc(31,1.94,2.84)
    elif i==6:
        edge([radial(p,1.52+j*.132,36) for j in range(26)]+[radial((91,71),1.87+j*.099,31) for j in range(25,-1,-1)])
        star((94,70),20)
    elif i==7:
        for j in [-1,1]:
            line([(80+j*5,107),(80+j*17,91),(80+j*27,94),(80+j*38,79)],3)
            edge([(80+j*7,87),(80+j*26,53),(80+j*22,77)])
        star((80,72),27)
    elif i==12:
        for j in range(12):
            a=j*pi/6
            edge([radial(p,a,44 if not j%3 else 34),radial(p,a-.2,23),radial(p,a+.2,23)])
        arc(18,0,tau)
        star(p,12)
    elif i==13:
        line([(80,46),(56,82),(55,95),(62,106),(80,114),(98,106),(105,95),(104,82),(80,46)])
        line([(68,88),(92,88)],5)
        line([(80,76),(80,100)],5)
    elif i==15:
        for j in [-1,1]:
            line([(80,112),(80+j*23,85),(80+j*27,61)],2)
            for t in (0,1):
                edge([(80+j*(10+14*t),93-t*17),(80+j*(17+22*t),88-t*17),(80+j*(28+10*t),80-t*21)])
        edge([(80,43),(91,65),(80,88),(69,65)])
    elif i==17:
        for j in range(5):
            a=tau*j/5-pi/2
            edge([radial(p,a,8),radial(p,a-.37,29),radial(p,a-.22,42),
                  radial(p,a,38),radial(p,a+.22,42),radial(p,a+.37,29)])
        star(p,13,5)
    elif i==18:
        line([(48,99),(57,90),(62,62),(80,48),(98,62),(103,90),(112,99),(48,99)])
        line([(80,48),(80,40)],4)
        line([(73,69),(68,86)],2)
        for j in (-1,1):
            line([(80+32*j,61),(80+39*j,69),(80+41*j,81)],2)
        star((80,111),11)
    else:
        line([(80,44),(114,60),(105,95),(80,117),(55,95),(46,60),(80,44)])
        star(p,24)
    aura=etching.getchannel('A').filter(ImageFilter.GaussianBlur(8))
    coat=Image.new('RGBA',field.size,'#'+glow)
    coat.putalpha(aura.point(lambda v:min(180,v)))
    field.alpha_composite(coat)
    field.alpha_composite(etching)
    d=ImageDraw.Draw(field)
    for _ in range(20):
        q=radial(p,rng.random()*tau,rng.randint(35,51))
        d.line([q,(q[0]+1,q[1]+1)],'#'+light,rng.choice([1,1,2]))
    for j in range(12):
        d.arc((25,25,135,135),j*30+6,j*30+24,'#'+light,1)
    return field


def lancet():
    # A miniature triptych. Light caught by each leaded panel graduates
    # towards a warm horizon, leaving a quiet centre behind the knight.
    rng=Random(76)
    im=Image.new('RGBA',(196,312))
    d=ImageDraw.Draw(im)
    for x,w,y in [(31,29,60),(165,29,60),(98,64,5)]:
        def curve(s,k,h):
            return [(x+s*(w-k)*(1-(j/28)**2),y+h+(1-j/28)*w*1.42) for j in range(29)]
        for k,c in enumerate(['161724','644635','cca466','5c3a2a','212330','a38356','382c29','0e121f']):
            pts=[(x-w+k,297)]+curve(-1,k,k)+curve(1,k,k)[::-1]+[(x+w-k,297)]
            d.polygon(pts,'#'+c)
        for j in range(50,484,12):
            for u in range(-w+9,w-8,3):
                top=int(y+8+w*1.42*(1-(1-abs(u)/(w-8))**.5))
                v=j+int(u*.54)
                if v<top or v>283: continue
                q=rng.randrange(10)
                lum=(1-abs(180-v)/220)*(.72+q*.044)
                rgb=np.array([35,62,81]) if v<198 else np.array([59,51,59])
                d.line([(x+u,v),(x+u,v+10)],tuple((rgb*lum).astype(int)),3)
        for s in [-1,1]:
            for j in (0,4,7):
                a=x+s*(w-j)
                d.line([(a,y+w*1.42),(a,288)],['#a37d52','#594735'][s==1],2)
            for v in [y+w*1.42,267,279]:
                a=x+s*(w-4)
                d.rectangle((a-5,v-4,a+5,v+4),'#402f2b','#927147')
                d.line([(a-6,v-3),(a+6,v-3)],'#d6b677')
    for radius,c in [(71,'8c6544'),(68,'574639'),(53,'8b704e'),(34,'715136')]:
        d.ellipse((98-radius,137-radius,98+radius,137+radius),outline='#'+c)
    for j in range(32):
        a=j*tau/32
        d.line([radial((98,137),a,39),radial((98,137),a,79 if not j%4 else 59)],'#a68251')
    for y,c in enumerate(['c4975a','604d42','27232b','56443c','202126']):
        d.line([(4,285+y*2),(192,285+y*2)],'#'+c,2)
    return im

def ornaments():
    sheet=Image.new('RGBA',(800,960))
    for j in range(19):
        sheet.paste(signet(j),(160*(j%5),160*(j//5)))
    sheet.paste(lancet(),(0,640))
    sheet.save('art/enamel.png')


def atlas():
    from scipy.ndimage import distance_transform_edt, gaussian_filter, label
    maps=json.loads(Path('art/wilds.json').read_text())['regions']
    maps.append(json.loads(Path('art/sunmeads.json').read_text())['region'])
    maps.append(json.loads(Path('art/aurelis.json').read_text())['region'])
    for name in ('strand','rillhaven'):
        maps.append(json.loads(Path('art/'+name+'.json').read_text())['region'])
    # Atlas pages share an exact mapping with chart_point(). Bake the fine
    # coastline and hachures once instead of uploading the grid at startup.
    book=Image.new('RGB',(1280,3360))
    y,x=np.mgrid[-420:420,-640:640]
    a=(x-.8125*y/.75)*.75/(.208*1.2578125)+1632
    b=(y+.625*x)/(.208*1.2578125)+1008
    for k,data in enumerate(maps):
        rng=Random(311+k)
        r=rng.randint
        grid=np.array([list(row) for row in data['grid']])
        u=((a+416)//16).astype(int).clip(0,255)
        v=((b+336)//16).astype(int).clip(0,167)
        city = k==3
        limits=(a>=-126)&(a<=3460)&(b>=-88)&(b<2165) if city else (a>=0)&(a<=3360)&(b>=-50)&(b<2010)
        land=(grid[v,u]=='1')&limits
        land=gaussian_filter(land.astype('f'),2.3)>.46
        # Small navigation exclusions are rocks or buildings, not lakes.
        pools,_=label(~land)
        sizes=np.bincount(pools.ravel())
        land|=sizes[pools]<3400
        height=distance_transform_edt(land)-distance_transform_edt(~land)
        jitter=np.random.default_rng(42).normal(0,1,x.shape)
        grain=gaussian_filter(jitter,4)*38+gaussian_filter(jitter,1)*18+3*jitter
        ink=tint(['102732','181a2a','142d38','123a44','103843','163e41'][k])
        parchment=tint(['b2966b','958699','c69d60','c9ab7f','e2be86','e6ba76'][k])
        ocean=ink+np.exp(-abs(height[:,:,None])/46.)*[23,40,44]+grain[:,:,None]*.33
        for n in [8,15,28]:
            ocean[abs(height+n)<.62]+=np.array([17,28,29])*(1.3-n/33)
        ground=parchment+grain[:,:,None]
        ground-=np.exp(-abs(height[:,:,None])/20.)*np.array([57,52,37])
        if k==2: ground[(a>2610)&(b<663)]+=[21,12,-9]
        rgb=np.where(land[:,:,None],ground,ocean)
        rgb[(height<0)&(height>-5)]*=.34
        relief=np.roll(height,7,axis=0)
        rgb[(height<0)&(relief>0)]=tint('543f33')
        rgb[(height<0)&(relief>=1)&(relief<2)]=tint('987252')
        rgb[(height>0)&(height<=2.1)]=tint('e7cb8f')
        rgb *= (1-.52*np.clip((np.hypot(x*.75,y)-368)/103.,0,1))[:,:,None]
        canvas=raster(rgb)
        d=ImageDraw.Draw(canvas,'RGBA')
        def pt(p):
            x,y=p[0]-1632,p[1]-1008
            return round(640+.208*(x+.8125*y)),round(420+.208*(y*.75-x*.625))
        for _ in range(2600):
            i,j=r(8,1272),r(15,817)
            if height[j,i]<-36: d.line((i,j,i+r(2,12),j),(160,209,221,r(8,39)))
        if city or k>=4:
            # Scribes mark the skyline on the same ink plate as the canals.
            for key,u,v,z in data['props']:
                i,j=pt((u,v))
                if key=='basin':
                    d.ellipse((i-6,j-4,i+6,j+4),'#305356','#fce39d')
                if key.startswith('cider'): key='cottage'
                if key=='lantern1': key='lantern'
                if key not in ('cottage','minster','chapel','lantern','beacon','priory'): continue
                count=3 if key in ('minster','priory') else 1
                for n in range(count):
                    x0=i+12*n-6*(count-1)
                    h=17 if count==1 else 28+(n%2)*9
                    d.rectangle((x0-6,j-h+7,x0+6,j+3),'#e2bc73','#432e29',2)
                    d.polygon([(x0-7,j-h+7),(x0,j-h-5),(x0+7,j-h+7)],'#28525a','#392c32')
                    d.line((x0,j-h+13,x0,j-1),'#522c2a',3)
        for key,u,v,z in data['props']:
            if not key.startswith(('fir','oak','rock','mill')): continue
            i,j=pt((u,v))
            if i<9 or i>=1271 or j<22 or j>=829 or height[j,i]<3: continue
            ink=(42,29,35,162)
            if key=='mill':
                d.rectangle((i-6,j-15,i+6,j),fill='#e8ca85',outline=ink,width=2)
                d.polygon([(i-9,j-14),(i,j-22),(i+9,j-14)],ink)
                for s in [-1,1]: d.line((i-9,j-12-s*9,i+9,j-12+s*9),ink,2)
            elif key.startswith('rock'):
                d.line([(i-6,j),(i,j-8),(i+6,j)],ink,2)
                d.line([(i,j-8),(i-1,j),(i+5,j)],ink,2)
            elif r(0,4):
                d.line((i,j,i,j-12),ink,2)
                for h in range(3):
                    w=h+2
                    d.line([(i-w,j-9+3*h),(i,j-14+3*h),(i+w,j-9+3*h)],ink,2)
        for start,end,_ in data['links']:
            l,h=pt(data['nodes'][start]),pt(data['nodes'][end])
            d.line([l,h],(68,45,38,158),4)
            d.line([l,h],(248,208,135,176),2)
        if k>=4:
            canvas.save('art/strand_chart.png' if k==4 else 'art/rillhaven_chart.png')
        else:
            book.paste(canvas,(0,k*840))
    book.save('art/charts.png')

def controls():
    """Cache concentric HUD strokes at 2x. Keep glyphs and cooldowns live."""
    sheet = Image.new('RGBA',(960,720))
    ivory, ink, gold, honey = 'f6ead1','101216','dbb578','ffda91'
    y,x=(np.mgrid[:240,:240]+.5)/2-60
    r=np.hypot(x,y)
    def plate(index,radius,fill,rim,width=1,under=0,marks=0,knob=0):
        target=Image.new('RGBA',(240,240))
        def layer(dist,color,alpha):
            shape=Image.new('RGBA',target.size,'#'+color)
            shape.putalpha(raster(np.clip(.5-dist,0,1)*255*alpha+.5))
            target.alpha_composite(shape)
        if fill: layer(r-radius,ink,fill)
        if under: layer(abs(r-radius)-under/2,ink,.68)
        layer(abs(r-radius)-width/2,*rim)
        if marks:
            d=np.minimum(abs(abs(x)-radius)+abs(y),abs(x)+abs(abs(y)-radius))
            layer(d-marks,ivory if index<2 else gold,1)
        if knob: layer(r-12,ivory,knob)
        sheet.paste(target,(index%4*240,index//4*240))
    plate(0,40,.23,(ivory,.83),under=2.6,marks=3)
    plate(1,56,.23,(ivory,.83),under=2.6,marks=3)
    plate(2,16,.50,(ivory,.93),2,knob=.46)
    plate(3,16,.50,(ivory,.93),2,knob=.63)
    plate(4,19,.78,(gold,.70))
    plate(5,15,1.,(gold,1.),marks=1.7)
    for i,radius in enumerate((35,26)):
        plate(6+i,radius,.67,(gold,.86),under=3)
        plate(8+i,radius,.90,(honey,1.),2,under=3)
    sheet.save('art/controls.png')

def clerestory():
    """World-space skylight, openings and river bounce, at eight units per texel."""
    from scipy.ndimage import gaussian_filter
    # In plan coordinates. Broad pools frame clearings. Only a few have a
    # narrow aperture casting visible light through dust or woodland mist.
    clearings = [
        [(410,646,220,1),(546,1550,180,0),(1180,1660,210,0),(1560,328,255,1),
         (1950,1420,175,0),(2830,1030,260,1),(2810,286,220,0)],
        [(472,308,175,1),(443,1453,128,0),(1180,990,120,0),(1590,480,124,0),
         (1610,1650,172,1),(2720,447,159,1),(2960,1540,218,0)],
        [],
        [(480,290,215,0),(770,615,248,1),(1710,600,230,0),(1710,1540,250,0),
         (2940,1520,250,0),(2960,700,252,1),(2020,255,163,0),(540,1460,164,0)],
        [(485,295,226,0),(534,1148,181,0),(842,1034,216,1),(1465,926,152,0),
         (2280,1430,180,0),(2915,843,240,1),(3080,375,206,0)],
        [(475,310,193,1),(255,1060,195,0),(290,1640,162,0),(1165,792,191,1),
         (2150,315,198,0),(2110,1200,165,0),(2290,1680,165,0),
         (3090,562,221,1),(3270,1255,174,0)]]
    yy,xx=np.mgrid[:336,:512]*8+4
    x,y=xx-416,yy-336
    atlas=Image.new("RGB",(512,336*6))
    for k,name in enumerate(('reach','vault','sunmeads','aurelis','strand','rillhaven')):
        rng=np.random.default_rng(4118+k)
        def noise(sigma):
            a=gaussian_filter(rng.standard_normal(x.shape),sigma)
            return a/a.std()
        clouds=noise(23)*.59+noise(10)*.29+noise(4)*.12
        gaps=noise(3)*.65+noise(1)*.35
        base=[.28,.116,.61,.41,.39,.45][k]
        cover=base+clouds*[.21,.058,.19,.15,.19,.16][k]
        beam=np.zeros_like(cover)
        for cx,cy,r,aperture in clearings[k]:
            # Align apertures with the cast direction in tools/wilds.py.
            u=(x-cx)+.8125*(y-cy)
            v=(y-cy)*.75-(x-cx)*.625
            along=(.38*u+1.38*v)/1.431
            across=(1.38*u-.38*v)/1.431
            d=(across/r)**2+(along/(r*1.25))**2
            window=np.clip(1.-d+gaps*.12,0.,1.)
            window=window*window*(3.-2.*window)
            cover=np.maximum(cover,(.82 if k==1 else .89)*window)
            if aperture:
                # A tall lancet and a much narrower return through the jamb.
                lane=np.exp(-((across+.07*r)/(.20*r))**2)
                lane+=.65*np.exp(-((across-.29*r)/(.068*r))**2)
                beam=np.maximum(beam,lane*np.clip(1.-d*.58,0.,1.)**2)
        if k==0: cover+=.092*gaps
        if k==1: cover=np.maximum(cover,.053)
        # Diffuse turquoise light near water is strongest on the bank.
        with Image.open('art/'+name+'.png') as terrain:
            water=1.-np.asarray(terrain.getchannel('A').resize((512,336),Image.Resampling.BOX))/255.
        bounce=np.minimum(1.,gaussian_filter(water,11)*1.8)
        atlas.paste(raster(255*np.stack((np.clip(cover,.045,.94),beam,bounce),axis=2)),(0,336*k))
    atlas.save('art/clerestory.png')

if __name__=='__main__':
    clerestory()
    controls()
    ornaments()
    atlas()
