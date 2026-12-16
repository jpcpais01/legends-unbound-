"""Starfall Strand. Three wind-carved headlands and the old pilgrim way."""
import json
from math import cos, sin, tau
from pathlib import Path
from random import Random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.interpolate import CubicSpline
from scipy.ndimage import distance_transform_edt, label

from beacon import PRIORY_DEPTH
import sanctuary as s
import weathering
import flagstones
import wilds
from wilds import W, H, OX, OY

START = (480,293)
MARK = (425,685)
PACKS = [(540,1120),(1460,950),(1860,1440),(2930,825)]
SHRINES = [(835,1010),(2590,1410)]
CACHES = [(1910,930),(324,1500),(1700,420)]
BRIDGES = [(940,1240,1000),(2090,2390,1440)]
GATE = (3100,308)
PRIORY = (824,802)
BEACON = (3060,1300)
PRIORY_SCALE = 1.55
BEACON_SCALE = 1.7
BEACON_CENTER = (BEACON[0],BEACON[1]-100*BEACON_SCALE)
NODES = [
    ('Pilgrim’s Beach',START),('Saltwind Rise',MARK),('The Green',PACKS[0]),
    ('Starfall Priory',SHRINES[0]),('Gull Bridge',(1090,1000)),('Coral Reach',PACKS[1]),
    ('Smuggler’s Rest',CACHES[0]),('The Cape',PACKS[2]),('Whitewater',(2240,1440)),
    ('Beacon Hill',SHRINES[1]),('The High Court',PACKS[3]),('Dawn Gate',GATE),
    ('Shell Cove',CACHES[1]),('Sea Glass Point',CACHES[2]),('Poppy Fields',(1510,1470)),
    ('Windward Bay',(3030,1570)),('The Steps',(2650,1000))]
LINKS = [(i,i+1,60) for i in range(11)] + [
    (2,12,29),(5,13,35),(6,13,32),(5,14,42),(14,7,40),(9,15,37),(9,16,40),(16,10,42)]

# Smooth bays separated by narrow limestone promontories. Both banks of a
# crossing are snapped to the actual piers after introducing wave-cut facets.
COASTS = [
    [(400,165),(640,81),(792,111),(966,61),(1109,139),(1146,272),
     (1120,451),(1145,711),(1074,856),(948,1112),(800,1209),(744,1455),(458,1622),
     (340,1738),(182,1643),(75,1425),(204,1264),(130,1000),(243,883),
     (182,700),(260,486),(179,390),(200,220)],
    [(1257,865),(1400,695),(1357,554),(1600,345),(1720,187),(1870,251),
     (1843,486),(1990,603),(2036,880),(2101,1015),(1970,1153),(2076,1302),
     (2104,1516),(1947,1649),(1845,1870),(1552,1764),(1324,1810),(1261,1637),
     (1332,1358),(1243,1226)],
    [(2389,1393),(2447,1218),(2386,1011),(2522,866),(2656,626),(2618,395),
     (2789,161),(2895,184),(3066,35),(3328,82),(3437,324),(3296,528),
     (3430,702),(3333,922),(3305,1072),(3324,1216),(3251,1413),(3318,1678),
     (3073,1815),(2920,1755),(2669,1879),(2540,1658),(2395,1572)]]
BEACHES = [(419,227,377,243),(216,1593,247,194),(1848,1806,341,234),(3160,1696,289,235)]

def offset(p):
    return p[0]+OX,p[1]+OY

def spline(points):
    curve=CubicSpline(np.arange(len(points)),points)
    pts=curve(np.linspace(0,len(points)-1,len(points)*26))
    return [offset((round(u),round(v))) for u,v in pts]

def blur(rng,scale,sy=None):
    raw=rng.random((H//(sy or scale),W//scale),dtype=np.float32)-.5
    return np.asarray(Image.fromarray(raw).resize((W,H),Image.Resampling.BICUBIC))

def blend(t):
    a=np.clip(t,0.,1.)
    return a*a*(3.-2.*a)

def distance(mask):
    return np.asarray(Image.fromarray((4*distance_transform_edt(mask)).astype('f')).resize((W,H),Image.Resampling.BILINEAR))

def geography():
    rng=np.random.default_rng(433)
    y,x=np.ogrid[-OY:H-OY,-OX:W-OX]
    x,y=x.astype('f'),y.astype('f')
    mask=Image.new('L',(W,H))
    brush=ImageDraw.Draw(mask)
    for coast in COASTS:
        brush.polygon(spline(coast+[coast[0]]),255)
    land=np.asarray(mask.resize((W//4,H//4)))>127
    edge=distance(land)-distance(~land)
    edge+=blur(rng,53)*46+blur(rng,19)*18+blur(rng,8)*8+blur(rng,3)*3
    for a,b,v in BRIDGES:
        bank=np.maximum(a-x,x-b)
        snap=blend((175-abs(v-y))/76)*blend((128-bank)/95)
        edge+=(bank-edge)*snap
    cliff=np.ones_like(edge)
    for u,v,w,h in BEACHES:
        cliff=np.minimum(cliff,blend((((x-u)/w)**2+((y-v)/h)**2-.74)*1.3))
    return edge,cliff

def layout(edge,cliff):
    props=[]
    data=dict(names=[n for n,p in NODES],nodes=[p for n,p in NODES],links=LINKS,
              bridges=BRIDGES,shrines=SHRINES,caches=CACHES,packs=PACKS,
              exit=GATE,boss=PACKS[-1],props=props)
    y,x=np.ogrid[8-OY:H-OY:16,8-OX:W-OX:16]
    bank=edge[8::16,8::16]
    shallows=cliff[8::16,8::16]<.06
    cells=np.where(bank>11,1,np.where(shallows&(bank>-27),2,0))
    def place(key,u,v,z=1.,radius=0):
        props.append((key,u,v,round(z,3)))
        if radius: cells[(x-u)**2+(y-v)**2<radius**2]=0
    for a,b,v in BRIDGES:
        cells[(x>=a-30)&(x<=b+30)&(abs(y-v)<=54)]=1
        for u in (a-22,b+22):
            place('pillar0_2',u,v-91,.77,24)
            place('fire0',u,v+90,.92,18)
    for p in SHRINES: place('altar0',*p)
    for p in CACHES: place('chest0',*p)
    place('gate0',*GATE)
    cells[(abs(x-GATE[0])<198)&(y<GATE[1]-12)]=0
    for sign in (-1,1):
        place('watchman0',GATE[0]+187*sign,455,.84,46)
        place('pillar0_0',GATE[0]+128*sign,386,.74,26)
    place('priory',*PRIORY,PRIORY_SCALE)
    place('beacon',*BEACON,BEACON_SCALE)
    cells[(abs(x-PRIORY[0])<160*PRIORY_SCALE+10)&(y>PRIORY[1]-PRIORY_DEPTH*PRIORY_SCALE-10)&(y<PRIORY[1]+12)]=0
    cells[(x-BEACON_CENTER[0])**2+(y-BEACON_CENTER[1])**2<(107*BEACON_SCALE)**2]=0
    zones,_=label(cells>0)
    def zone(p):
        i,j=offset(p)
        return zones[j//16,i//16]
    main=zone(START)
    assert main>0
    for name,p in NODES: assert zone(p)==main,(name,p)
    cells[zones!=main]=0
    data['grid']=[''.join(map(str,row)) for row in cells]
    return data

def save(data,atlas):
    Path('art/strand.json').write_text(json.dumps(dict(atlas=atlas,region=data),separators=(',',':')))


def mix(a,b,t):
    def col(c):
        return np.frombuffer(bytes.fromhex(c),'u1').astype('f') if isinstance(c,str) else c
    return col(a)+(col(b)-col(a))*t[...,None]

def terrain(edge,cliff):
    rng=np.random.default_rng(8419)
    y,x=np.ogrid[-OY:H-OY,-OX:W-OX]
    x,y=x.astype('f'),y.astype('f')
    cloud=blur(rng,185)
    roll=blur(rng,54)
    grit=blur(rng,3)
    patch=blur(rng,14)
    # A scalloped tideline: thin white surf gathers around the wave-cut
    # rocks while a jade reef shelf softens the transition into blue water.
    land=edge>0
    drop=wilds.bank_depth(land)
    height=np.int16((84+roll*51+patch*22+grit*5)*cliff)
    wilds.anchor_banks(height,BRIDGES)
    wall=(~land)&(drop<=height)
    water=~(land|wall)
    shore=distance((~water)[::4,::4]==0)
    reef=blend((roll+.32*patch+.46*cloud-.04)*3)
    depth=blend((shore+14+16*patch+21*roll)/(109+reef*124))
    sea=mix('bde5ba','26bdb4',blend(depth*3.1))
    sea=mix(sea,mix('0d375a','185f78',reef),blend((depth-.18)*1.25))
    sea*= (1+.16*patch+.12*cloud+.19*blur(rng,16,5)+.07*grit)[...,None]
    lace=shore+grit*7+patch*13+roll*9
    foam=blend((10-lace)/8)*.86+blend((3-abs(lace-22))/3)*blend(patch+.45)*.55
    foam+=blend((5-abs(lace-44))/4)*blend(roll+.32)*.45
    sea=mix(sea,'eefce0',foam)
    alpha=np.where(water,236-174*depth,255).astype('u1')
    # Chamfered chalk courses, broken seams and shelves of wet amber
    # rock. The top and toe both follow projected terrain elevation.
    j,i=np.nonzero(wall)
    d=drop[j,i]
    t=d/np.maximum(1,height[j,i])
    r,p,g=roll[j,i],patch[j,i],grit[j,i]
    slab=i+j*.8125
    split=(slab+7*r+3*p+g*1.5)%29
    fault=(d+r*17+p*6+g*3)%17
    sun=.86-.53*t+.38*r+.36*p+.15*g
    sun+=.16*(d<4)-.33*((d>=4)&(d<9))-.15*(split<3)+.09*(split>25)
    sun+=(fault<3)*.14-(fault>15)*.24
    # Keep a continuous chalk face. Skylight reaches the shadowed
    # joints and the sea bounces cool light up the wet lower ledges.
    wet=blend((t-.58+.09*p+.025*g)/.41)
    palette=np.array([list(bytes.fromhex(c)) for c in
        '415c61 516865 67736a 827d68 9a865f ad8c60 c19e71 d4b37e e5c788 f2dcac fff4ca'.split()])
    chalk=palette[np.clip((sun*10).astype(int),0,10)]
    bounce=blend(.48+.58*r+.39*p+.25*g+.18*(fault<3)-.23*(split<3))
    ledge=mix('33565c','7eb9a3',bounce)
    rock=chalk+(ledge-chalk)*(.69*wet[:,None])
    # Thin broken lines of foam at the foot of the wall, with a soft
    # contact shadow on the water instead of a uniform dark band.
    lip=blend((3.5+g*3-(height[j,i]-d))/3)*blend(.48+p*1.6+r)
    sea[j,i]=rock+(np.array([198,239,210])-rock)*(.62*lip[:,None])
    shadow=water&(height>14)
    sea[shadow]*=(1.-.32*blend((height[shadow]+22-drop[shadow])/21))[:,None]
    del shore,foam,depth,reef,lace,drop,height,j,i
    # A serpentine route leads from the tide pools to the priory, then
    # climbs out of the open fields, between the beacon and the sea.
    route=Image.new('L',(W,H))
    brush=ImageDraw.Draw(route)
    brush.line(spline([START,(476,466),MARK,(382,894),PACKS[0],(820,1044),(940,1000),
                       (1240,1000),PACKS[1],(1700,894),CACHES[0],(1822,1180),PACKS[2],
                       (2090,1440),(2390,1440),(2628,1420),(2649,1146),(2650,1000),
                       PACKS[3],(3100,544),GATE]),255,4)
    for trail in [[PACKS[0],(505,1361),CACHES[1]],[PACKS[1],(1483,663),CACHES[2],CACHES[0]],
                  [PACKS[1],(1530,1264),(1510,1470),PACKS[2]],[(2631,1421),(2841,1510),(3030,1570)],
                  [PRIORY,(786,920),SHRINES[0]],[(2655,1273),(2815,1356),(3005,1368),BEACON]]:
        brush.line(spline(trail),255,4)
    road=distance(np.asarray(route.resize((W//4,H//4)))<78)
    track=blend((66-road+roll*24+patch*25+grit*10)/35)
    court=blend((238-np.hypot(x-2930,y-825)+patch*16)/59)
    for (u,v),z in [(PRIORY,PRIORY_SCALE),(BEACON,BEACON_SCALE),(GATE,1.),(SHRINES[0],1.),(SHRINES[1],1.)]:
        court=np.maximum(court,blend((184*z-np.hypot(x-u,y-v)+roll*32)/40))
    meadow=blend(.43+.61*cloud+.69*roll+.29*patch+.12*grit)
    field=mix('385d42','a7ae4b',meadow)
    field=mix(field,'d3ac55',blend((meadow-.68)*2.8))
    # Sand and wet shell bands stretch above high tide. Isolated tufts
    # and a broken edge of limestone anchor dunes to the crowns above.
    dune=blend((edge-177+201*cliff+roll*67+patch*34+grit*19)/52)
    # A thin band of saturated sand darkens below the wash. Farther up
    # the beach the wind sorts shell dust into broken, shallow ripples.
    wash=edge+patch*11+grit*6+roll*12
    shell=mix('a57753','efd9a5',blend((wash-4)/51))
    crest=wash*.235+roll*4+patch*.8
    drift=blend(.16+roll+.62*cloud+.35*patch)
    shell*= (1.+.085*np.sin(crest)*blend((72-edge)/38)
             +.076*drift*np.cos(y*.44+x*.133+roll*5+patch*1.52))[...,None]
    shell=mix(shell,'fff3cc',.43*blend((4-abs(wash-30))/3)*blend(.48+roll+patch))
    field=mix(shell,field,dune)
    paving=np.maximum(court,track)*blend((cliff*1.2+edge*.0017-.3)*2.6)
    # A packed gravel shoulder stays visible where the road crumbles.
    gravel=mix('97754e','e0b87f',blend(.5+roll+patch*.6))
    dry=blend((edge+cliff*48+roll*33+patch*21+grit*6-18)/64)
    field=mix(field,gravel,paving*dry)
    cobble=blend((paving+.34*roll+.29*patch+.15*grit-.38)*2.2)
    del gravel, shell, wash, crest, drift, meadow
    # Wind drives sand across exposed paving. The beachward courses
    # disappear first, then isolated pockets of soil cover the next row.
    cobble*=dry
    field=flagstones.surface(x,y,field,cobble,'strand')
    field*=(1.+.137*roll+.14*patch+.075*grit)[...,None]
    sea[land]=field[land]
    # Use the same cell centres as navigation. Omit the limestone paving
    # and keep the exposed lip of the beach clear of the water.
    sample=np.s_[8::16,8::16]
    sand=(dune[sample]<.52)&(paving[sample]<.32)&(edge[sample]>11)
    im=Image.fromarray(np.uint8(np.clip(sea,0,255)))
    flagstones.verge(im,cobble,land,'strand',dune)
    tide_pool_deposits(im,edge,dune,alpha)
    return im,alpha,road,dune,cloud,court,sand


def scenery(data,edge,road,dune,court):
    # Protect the clearing radii as well as a projected view of each
    # encounter from the approach. A cypress may lean over a road, but
    # the upper branches must not swallow a marker or a duel.
    rng=Random(17015)
    ri,ru,pick=rng.randint,rng.uniform,rng.choice
    keep=[(*p,183) for p in PACKS]+[(*p,106) for p in CACHES+SHRINES+[START,MARK,GATE]]
    keep.extend([(PRIORY[0],PRIORY[1]-PRIORY_DEPTH*.5*PRIORY_SCALE,265*PRIORY_SCALE),
                 (*BEACON_CENTER,132*BEACON_SCALE)])
    keep.extend((u,v,55) for key,u,v,z in data["props"] if key.startswith(("pillar","fire","watchman")))
    y,x=np.ogrid[8-OY:H-OY:16,8-OX:W-OX:16]
    cells=np.array([list(row) for row in data['grid']],dtype='u1')
    def prop(key,u,v,z=1.,radius=0):
        data['props'].append((key,u,v,round(z,3)))
        if radius: cells[(x-u)**2+(y-v)**2<radius**2]=0
    # Skiffs moored in the lee of each promontory.
    for u,v,key,z in [(381,59,'skiff2',.94),(1022,-52,'skiff',1.08),
                      (1429,1943,'skiff2',1.),(2251,752,'skiff',.93),
                      (3573,1444,'skiff2',1.08),(614,1831,'skiff',.94)]:
        prop(key,u,v,z)
    for _ in range(3100):
        u,v=ri(68,3450),ri(25,1900)
        i,j=offset((u,v))
        if edge[j,i]<32 or dune[j,i]<.34 or road[j,i]<102 or court[j,i]>.25: continue
        if edge[j,i]>152 and ri(0,5): continue
        key=pick(['cypress','cypress2','cypress2','oak0','oak5','oak7','rock0_1','rock0_3'])
        z=ru(.82,1.14) if key.startswith('cypress') else ru(.61,.89)
        r=round((40 if key.startswith('cypress') else 77)*z)
        if any(a-120<u<b+120 and abs(v-h)<185 for a,b,h in BRIDGES): continue
        if any((u-a)**2+(v-b)**2<(r+w+21)**2 for a,b,w in keep): continue
        if any(abs(u-a+.8125*(v-b))<r+42 and -65<.75*(v-b)-.625*(u-a)<227
               for a,b in PACKS+CACHES+SHRINES+[START,MARK,GATE]): continue
        if any(abs(u-a+.8125*(v-b))<241 and 0<.75*(v-b)-.625*(u-a)<710
               for a,b in (START,(466,390),(452,489),(439,587),MARK,PRIORY,BEACON)): continue
        keep.append((u,v,r))
        # Leave Gull Bridge, the gate and Coral Reach in view, without
        # drawing another random site in the cleared ground.
        if (u,v) in [(1323,1624),(732,1300),(1313,1220)]: continue
        if (u,v) in [(1503,1609),(1424,1701),(2469,943),(2725,522),(1648,1227)]:
            z=.43 if key.startswith('cypress') else .41
            r=round((40 if key.startswith('cypress') else 77)*z)
        prop(key,u,v,z,round(.54*r))
    for _ in range(1900):
        u,v=ri(65,3450),ri(48,1900)
        variant=pick([1,1,2,3,5,6])
        for n in range(ri(3,8)):
            a,b=u+ri(-58,58),v+ri(-31,31)
            i,j=offset((a,b))
            if edge[j,i]<6 or road[j,i]<82 or dune[j,i]<.42 or court[j,i]>.18: continue
            if any((a-c)**2+(b-d)**2<142**2 for c,d in PACKS): continue
            if abs(a-PRIORY[0])<179*PRIORY_SCALE and PRIORY[1]-(PRIORY_DEPTH+18)*PRIORY_SCALE<b<PRIORY[1]+15: continue
            if (a-BEACON_CENTER[0])**2+(b-BEACON_CENTER[1])**2<(112*BEACON_SCALE)**2: continue
            prop('grass0_'+str(variant if ri(0,2) else ri(0,7)),a,b,ru(.61,1.04))
    zones,_=label(cells>0)
    def zone(p):
        i,j=offset(p)
        return zones[j//16,i//16]
    main=zone(START)
    for name,p in NODES: assert zone(p)==main and main,(name,p)
    cells[zones!=main]=0
    data['grid']=[''.join(map(str,row)) for row in cells]

def tide_pool_deposits(im, edge, dune, alpha):
    """Traces of the last high tide, from the waterline to the dune foot."""
    pen=ImageDraw.Draw(im,'RGBA')
    rng=Random(513)
    ri,pick=rng.randint,rng.choice
    rock=['#765544','#b26c4f','#b09b74','#726962','#a48b6b']
    for _ in range(24500):
        x,y=ri(8,W-9),ri(8,H-9)
        d=edge[y,x]
        if d<5 or d>220 or dune[y,x]>.65 or alpha[y,x]!=255: continue
        band=abs(d-34+12*sin(.023*x+.016*y))
        if band>14 and ri(0,3): continue
        for n in range(ri(1,5)):
            i,j=x+ri(-16,16),y+ri(-10,10)
            if edge[j,i]<2 or dune[j,i]>.7: continue
            w=ri(1,5)
            pen.ellipse((i-w,j-1,i+w,j+3),'#77432c61')
            if n==0 and not ri(0,4):
                # Scallop ribs flare from a dark hinge, picked out in pearl.
                turn=rng.uniform(0,tau)
                def rib(u,v):
                    return (i+round(u*cos(turn)-v*sin(turn)),j+round(v*cos(turn)+u*sin(turn)))
                pen.polygon([rib(0,3),rib(-5,-3),rib(-3,-5),rib(2,-6),rib(5,-3)],
                            pick(['#e4a576','#f0c593','#efac94']),'#9c644a')
                for t in [-3,0,3]: pen.line((rib(0,1),rib(t,-4+abs(t)//2)),'#ffedc8')
                pen.point(rib(0,2),'#99553f')
            else:
                pen.polygon([(i-w,j),(i-w+2,j-2),(i+w,j),(i+w-2,j+2)],pick(rock)+'8c')
                pen.line([(i-w,j),(i-w+2,j-2),(i+1,j-1)],'#fff0bdc9')
        if band<9 and not ri(0,7):
            # Salt-bleached twigs stranded roughly along the waterline.
            dx=float(edge[y+4,x]-edge[y-4,x])
            dy=float(edge[y,x-4]-edge[y,x+4])
            pts=[(x+round(t*dx)+ri(-2,2),y+round(t*dy)+ri(-2,2)) for t in (-1.6,-.4,.7,1.3)]
            pen.line(pts,'#6e4134a1',4)
            pen.line([(u,v-1) for u,v in pts],'#d09a67',2)
            pen.line(pts[1:3],'#ffe4a3')


def waymark(im, point):
    # A small section of older marine mosaic survives at a road junction.
    # Triple leaves of sea glass are set into a warm limestone roundel.
    pen=ImageDraw.Draw(im,'RGBA')
    i,j=offset(point)
    def radial(r,n):
        return round(i+r*cos(tau*n/24)),round(j+r*sin(tau*n/24))
    for k in range(24):
        a,b=k+.035,k+.965
        outer=[radial(49,a),radial(49,b),radial(36,b),radial(36,a)]
        pen.polygon(outer,['#baa487','#c2ad92','#d1bda0','#cdbb9c'][k%4],'#675749')
        pen.line(outer[:2],'#eed3a5')
        pen.line(outer[2:],'#f2dfb6')
        if k not in (2,7,8,17,18):
            pen.polygon([radial(39,a),radial(46,k+.5),radial(39,b)],'#5a7770')
    for radius,color,width in [(36,'#59463b',3),(34,'#c49864',2),(31,'#286266b6',4),(27,'#f3d09e',2)]:
        pen.ellipse((i-radius,j-radius,i+radius,j+radius),outline=color,width=width)
    for k in range(0,24,3):
        q=radial(26 if k%6==0 else 17,k)
        pen.polygon([q,radial(8,k-1.6),(i,j)],'#f4d293','#866342')
        pen.polygon([q,radial(8,k+1.6),(i,j)],'#689692','#4c5a54')
    pen.ellipse((i-6,j-6,i+6,j+6),'#e3b678','#664c37',2)
    pen.ellipse((i-2,j-2,i+2,j+2),'#34666a')


def inlay(im):
    waymark(im,PACKS[2])
    # The compass repeated in the priory glass and the old chapter seal.
    pen=ImageDraw.Draw(im,'RGBA')
    iron,verdigris,brass,gold='#302d31','#185058','#b5864c','#ffe1a0'
    for point,r in [(PACKS[-1],119),(SHRINES[0],68),(SHRINES[1],68),(GATE,71)]:
        i,j=offset(point)
        def radial(k,n):
            return round(i+r*k*cos(tau*n/32)),round(j+r*k*sin(tau*n/32))
        for ratio,width,hue in [(1,3,iron),(.98,2,gold),(.93,9,verdigris),(.92,1,brass),
                                (.83,3,iron),(.82,2,gold),(.74,1,brass)]:
            v=round(r*ratio)
            pen.ellipse((i-v,j-v,i+v,j+v),outline=hue,width=width)
        for n in range(32):
            pen.line((radial(.83,n),radial(.94,n)),gold)
            if n%4: continue
            tip=radial(.81 if n%8==0 else .58,n)
            a,b=radial(.27,n-2),radial(.27,n+2)
            center=radial(.14,n)
            pen.polygon([a,tip,center],gold,brass)
            pen.polygon([b,tip,center],verdigris,iron)
        pen.polygon([radial(.19,k) for k in range(0,32,4)],brass,iron)
        pen.polygon([radial(.13,k) for k in range(0,32,8)],verdigris,gold)

    # Fragments of the High Court compass, half buried by the tide.
    rng=Random(58)
    i,j=offset(START)
    def sun(r,n):
        return round(i+r*cos(tau*n/48)),round(j+r*sin(tau*n/48))
    for n in range(48):
        if n in [2,3,7,8,9,10,11,15,16,29,30,31,32,33,40]: continue
        r=rng.randint(106,111)
        q=[sun(r-16,n),sun(r,n),sun(r,n+.91),sun(r-16,n+.94)]
        pen.polygon(q,'#92755e87','#9b6b497f')
        pen.line(q[:3],'#fff4c790',2)
        pen.line([sun(86,n),sun(86,n+1)],'#865132ab',2)
        if n%6==0:
            pen.polygon([sun(81,n),sun(48,n-1),sun(41,n)],'#46716aae')
            pen.polygon([sun(81,n),sun(48,n+1),sun(41,n)],'#9b632da5')
    for _ in range(115):
        n=rng.uniform(0,48)
        x,y=sun(rng.choice([rng.randrange(87,119),rng.randrange(136,210)]),n)
        r=rng.choice([1,2,2,3,5])
        pen.ellipse((x-r,y-r,x+r,y+r),'#9e785ea3')
        pen.line((x-r,y,x,y-r,x+r,y-r+1),'#fff6c4df',2)

def flecks(im,edge,alpha,road,dune,court):
    # Shells and glints in damp sand, broken stems in the dry dunes,
    # shoals of dark stones and little submerged jade reefs.
    rng=Random(233)
    ri,pick=rng.randint,rng.choice
    brush=ImageDraw.Draw(im,'RGBA')
    for _ in range(107000):
        i,j=ri(2,W-2),ri(2,H-2)
        if alpha[j,i]<255:
            if alpha[j,i]<95: continue
            w=ri(2,9)
            brush.ellipse((i-w,j-w//2,i+w,j+w//2),pick(['#07465147','#09495343','#38756136']))
            brush.line([(i-w,j),(i-w//2,j-w//2),(i+w//2,j-w//2)],'#c0ffe460')
        elif edge[j,i]>0:
            if dune[j,i]<.43 or road[j,i]<69 or court[j,i]>.25:
                # Sand and stone have their own surface marks.
                continue
            # Keep the low mat under the upright, moving dune grass.
            lean=ri(-4,5)
            for _ in range(ri(1,3)):
                a,b=i+ri(-8,8),j+ri(-4,4)
                tip=(a+lean+ri(-2,2),b-ri(3,8))
                brush.line([(a,b),tip],'#18322153',3)
                brush.line([(a+2,b),(tip[0]+1,tip[1])],pick(['#d5d86076','#b1ca6865','#e3c36d5f']))
    for _ in range(2050):
        u,v=ri(100,3430),ri(100,1900)
        i,j=offset((u,v))
        if edge[j,i]<38 or dune[j,i]<.63 or road[j,i]<81 or court[j,i]>.08: continue
        petal=pick(['#ec3422','#c72521','#dc3720','#f4e1b5','#a893ed'])
        for _ in range(ri(5,16)):
            a,b=i+ri(-28,28),j+ri(-13,13)
            if edge[b,a]<12 or dune[b,a]<.35 or road[b,a]<64: continue
            brush.ellipse((a-5,b+1,a+4,b+5),'#28332375')
            brush.line([(a-1,b+6),(a,b)],'#465330',2)
            brush.polygon([(a-1,b+5),(a-6,b+1),(a-2,b+2)],'#708140')
            radius=ri(1,3)
            brush.ellipse((a-radius,b-1,a+radius,b+radius),'#682e2a')
            brush.ellipse((a-radius,b-radius,a,b),petal)
            brush.ellipse((a-1,b-1,a+radius,b+radius-1),petal)
            brush.line((a-1,b-radius,a,b-radius),'#ffe3bdad')
            brush.point((a,b),'#ffd972')


def finish(im,alpha,cloud,data,sprites):
    s.im=im
    for a,b,v in BRIDGES: wilds.crossing(a,b,v,False,alpha)
    weathering.footings(im,alpha==255,data['props'],BRIDGES,(OX,OY),False)
    shade=Image.new('L',(W,H))
    glow=Image.new('L',(W,H))
    shadow=ImageDraw.Draw(shade)
    spots=ImageDraw.Draw(glow)
    for key,u,v,z in data['props']:
        i,j=offset((u,v))
        if key.startswith('skiff'):
            shadow.ellipse((i-104*z,j-19*z,i+104*z,j+25*z),119)
            continue
        if key.startswith('grass'):
            shadow.ellipse((i-27*z,j-7*z,i+30*z,j+7*z),67)
            continue
        if key.startswith('fire'):
            spots.ellipse((i-81,j-81,i+81,j+81),204)
        if key=='priory':
            shadow.rectangle((i-161*z,j-PRIORY_DEPTH*z,i+161*z,j+11*z),178)
        if key=='beacon':
            shadow.ellipse((i-100*z,j-202*z,i+100*z,j+10*z),177)
        r={'gate0':134,'altar0':57,'watchman0':59,'chest0':31,'fire0':19}.get(key,33)*z
        shadow.ellipse((i-r,j-r*.43,i+r,j+r*.45),180)
    sm=shade.filter(ImageFilter.GaussianBlur(6))
    hot=glow.filter(ImageFilter.GaussianBlur(36))
    light=1.035+.233*cloud-.003*np.asarray(sm,dtype='f')
    out=Image.fromarray(np.uint8(np.clip(np.asarray(im)*light[...,None],0,255)))
    out.putalpha(Image.fromarray(alpha))
    out.save('art/strand.png')
    wilds.lamp_field("strand",hot)


def pack(sprites):
    sheet=Image.new('RGBA',(2048,2048))
    atlas={}
    x=y=bottom=4
    for name in sorted(sprites,key=lambda k:-sprites[k][0].height):
        im,dx,dy=sprites[name]
        if x+im.width>2044: x,y=4,bottom
        bottom=max(bottom,y+im.height+8)
        assert bottom<=2048 and x+im.width<=2044
        sheet.paste(im,(x,y))
        atlas[name]=[x,y,im.width,im.height,int(dx),int(dy)]
        x+=im.width+8
    sheet.crop((0,0,2048,bottom)).save('art/headland.png')
    return atlas

if __name__=='__main__':
    from beacon import buildings
    sprites=buildings()
    atlas=pack(sprites)
    edge,cliff=geography()
    data=layout(edge,cliff)
    im,alpha,road,dune,cloud,court,sand=terrain(edge,cliff)
    scenery(data,edge,road,dune,court)
    for key,*_ in data['props']:
        assert key in sprites or key.startswith(('gate','chest','watchman','pillar','fire','altar','grass','oak','rock')),key
    cells=np.array([list(row) for row in data['grid']])
    data['surface']=[''.join(row) for row in np.where(sand&(cells=='1'),'s','.')]
    save(data,atlas)
    inlay(im)
    flecks(im,edge,alpha,road,dune,court)
    finish(im,alpha,cloud,data,sprites)
    print('Starfall Strand:',len(data['props']),'landmarks and grass clumps')
