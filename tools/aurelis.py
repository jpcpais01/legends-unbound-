"""Aurelis. Carve three terraced precincts out of the lagoon.

All coordinates here are in plan pixels, before the game projects them onto
its east and south axes. Roads, landings and navigation share the same plan.
"""
from math import sin, cos, tau, pi
from random import Random
from pathlib import Path
import json

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import label
from basilica import MINSTER_DEPTH, CHAPEL_DEPTH
import sanctuary as s
import weathering
import wilds
from wilds import W, H, OX, OY

MIRRORS = [(765,571), (1720,1519), (2960,1480)]
TREASURE = [(209,1770), (824,1064), (2025,239), (1460,1960), (3230,1910)]
CROSSINGS = [(990,1290,630),(990,1290,1580),(2190,2490,1580),(2190,2490,630)]
REGENT = (2960,695)
GATE = (2960,198)
CAMP = [(854,742),(330,1164),(674,1570),(317,1930),
        (1470,625),(2053,542),(1770,1065),(1510,1470),(2030,1820),
        (2630,1620),(3140,1660),(2820,1130),(3240,957),(2590,475)]
# The central processional route and two lateral walks form two loops.
NODES = [
    ('Pilgrim Quay',(480,293)),('The Portico',(480,630)),
    ('First Light', (765,630)),('Choir Bridge',(1140,630)),
    ('Sun Minster',(1720,630)),('Glasswalk',(1720,1090)),
    ('Vesper Square',(1720,1580)),('King’s Span',(2340,1580)),
    ('Ember Court',(2960,1580)),('The Ascension',(2960,1110)),
    ('Court of Rays',REGENT),('The Inner Sun',GATE),
    ('Rose Orchard',(480,1150)),('Copper Row',(480,1580)),
    ('The Cloister',(1140,1580)),('Ivory Bridge',(2340,630)),
    ('The Scriptorium',TREASURE[0]),('Cistern Steps',TREASURE[1]),
    ('The Reliquary',TREASURE[2]),('Seers’ Garden',TREASURE[3]),
    ('Lion’s Rest',TREASURE[4])]
LINKS = [(i,i+1,92) for i in range(11)] + [
    (1,12,56),(12,13,56),(13,14,56),(14,6,56),(4,15,56),(15,10,56),
    (13,16,38),(12,17,38),(4,18,38),(6,19,38),(8,20,38)]
BUILDINGS = [
    ('chapel',248,336,1.35),('lantern',-76,459,1.55),('lantern',806,191,1.78),
    ('chapel',145,997,1.23),('lantern',815,1436,1.52),('chapel',650,2170,1.35),
    ('minster',1620,416,1.18),('lantern',1218,198,1.45),('lantern',2100,138,1.65),
    ('chapel',1972,1144,1.20),('lantern',1448,1235,1.45),('chapel',1715,2150,1.23),
    ('lantern',2665,217,1.77),('lantern',3270,217,1.77),('chapel',3335,825,1.26),
    ('chapel',3336,1440,1.35),('lantern',2630,865,1.65),('lantern',3380,2050,1.75)]
SIZES = {'minster':(240,MINSTER_DEPTH),'chapel':(118,CHAPEL_DEPTH),'lantern':(55,110)}
BASINS = [(575,975),(1420,891),(2130-86,1295),(3250,1100),(867,1812),(2905,1895)]
ISLANDS = [(-226,990),(1290,2190),(2490,3570)]
START = (480,293)
def offset(p):
    return p[0]+OX,p[1]+OY

def plan():
    return dict(minster=next(p[1:3] for p in BUILDINGS if p[0]=='minster'),names=[n for n,_ in NODES],nodes=[p for _,p in NODES],
                links=LINKS,shrines=MIRRORS,exit=GATE,boss=REGENT,bridges=CROSSINGS,
                caches=TREASURE,packs=CAMP,props=[])

def pack(sprites):
    sheet=Image.new('RGBA',(2048,2048))
    atlas={}
    x=y=4
    bottom=4
    for name in sorted(sprites,key=lambda k:-sprites[k][0].height):
        im,dx,dy=sprites[name]
        if x+im.width>2044:
            y=bottom
            x=4
        bottom=max(bottom,y+im.height+8)
        assert bottom<=2048 and x+im.width<=2044
        sheet.paste(im,(x,y))
        atlas[name]=[x,y,im.width,im.height,dx,dy]
        x+=im.width+8
    sheet.crop((0,0,2048,bottom)).save('art/civic.png')
    return atlas

def layout(data):
    rng=Random(31183)
    y,x=np.ogrid[-OY:H-OY,-OX:W-OX]
    # Signed distance to the ashlar rim. Cut the corners of each island
    # and break the long faces into bays between the two bridge landings.
    edge=np.full((H,W),-W,dtype=np.int16)
    for left,right in ISLANDS:
        dx=np.minimum(x-left,right-x)
        # Broad northern shoulders carry the two towers flanking Sun Minster.
        if left==1290:
            dx=dx+np.clip(470-y,0,225)
        dy=np.minimum(y+170,2250-y)
        side=dx-np.where((abs(y-1100)<192)|(y<270)|(y>1880),39,0)
        edge=np.maximum(edge,np.minimum(np.minimum(side,dy),(dx+dy-193)*.7071).astype('i2'))
    # The choir occupies its own chamfered headland at the north quay.
    dx,dy=362-abs(x-1620),np.minimum(y+324,180-y)
    edge=np.maximum(edge,np.minimum(np.minimum(dx,dy),(dx+dy-58)*.7071).astype('i2'))
    cells=edge[8::16,8::16]>23
    yy,xx=y[8::16],x[:,8::16]
    keep=[(*p,92) for p in MIRRORS+TREASURE+CAMP+[START,GATE]]+[(*REGENT,294)]
    def prop(key,u,v,z=1.,radius=0):
        data['props'].append((key,u,v,round(z,3)))
        keep.append((u,v,max(28,radius)))
        if radius: cells[(xx-u)**2+(yy-v)**2<radius**2]=False
    for a,b,h in CROSSINGS:
        cells[(xx>=a-34)&(xx<=b+34)&(abs(yy-h)<=54)]=True
        for u in [a-31,b+31]:
            prop('pillar0_0',u,h-92,.78,27)
            prop('lamp',u,h+91,.87,13)
    for key,u,v,z in BUILDINGS:
        w,d=[round(z*k) for k in SIZES[key]]
        cells[(abs(xx-u)<w+12)&(yy>v-d-9)&(yy<v+9)]=False
        i,j=offset((u,v))
        assert edge[j-d:j,i-w:i+w].min()>0,(key,u,v)
        prop(key,u,v,z)
        keep.append((u,v-d//2,max(w,d//2)+28))
    for p in MIRRORS: prop('mirror',*p)
    for p in TREASURE: prop('chest0',*p)
    for p in BASINS: prop('basin',*p,1.,76)
    prop('gate0',*GATE)
    cells[(abs(xx-GATE[0])<207)&(yy<GATE[1]-14)]=False
    for sign in (-1,1):
        prop('watchman0',2960+sign*184,308,.98,55)
        prop('fire0',2960+sign*122,385,1.,17)
        # Leave an uninterrupted sightline from the reliquary to the
        # east walk. A matching pair on the entrance axis would put the
        # eastern halo directly around the chest in projected space.
        prop('watchman0',1361 if sign<0 else 2075,497 if sign<0 else 414,.94,54)
        prop('fire0',1620+sign*154,510,1.,18)
        for v in [914,1050]:
            prop('pillar0_2',2960+sign*181,v,.93,34)
            prop('lamp',2960+sign*136,v+41,.93,12)
        for v in [811,1179,1375]:
            prop('lamp',1720+sign*(98 if v==811 else 131),v,.93,13)
        prop('lamp',480+sign*129,466,.93,12)
    # Taller trees frame public squares. Keep paths and sightlines clear.
    lanes=Image.new('L',(W,H))
    pen=ImageDraw.Draw(lanes)
    for a,b,w in LINKS:
        pen.line([offset(NODES[a][1]),offset(NODES[b][1])],255,w*2+78)
    # Reserve the original planting sites while choosing the street
    # trees. Rebuild the walkable beds once the whole avenue is laid out.
    paving=cells.copy()
    avenue=[]
    sites=[]
    for _ in range(1500):
        u,v=rng.randint(-112,3430),rng.randint(-60,2130)
        i,j=offset((u,v))
        if edge[j,i]<38 or lanes.getpixel((i,j)) or not cells[j//16,i//16]: continue
        if any(a-150<u<b+150 and abs(v-h)<210 for a,b,h in CROSSINGS): continue
        if edge[j,i]>124 and rng.random()<.77: continue
        if any(abs(u-a+.8125*(v-b))<193 and 0<.75*(v-b)-.625*(u-a)<490
               for _,a,b,_ in BUILDINGS): continue
        z=rng.uniform(.56,1.05)
        if any((u-a)**2+(v-b)**2<(103*z+r)**2 for a,b,r in keep): continue
        kind='oak'+str(rng.choice([0,5,6,7,2,1]))
        # Keep the fountain's front and the walk up to its lip visible.
        if any(abs(u-x+.8125*(v-y))<82 and 0<.75*(v-y)-.625*(u-x)<230*z+68
               for x,y in BASINS): continue
        # Do not place the crown across the cache or the rising reward.
        if any(abs(u-x+.8125*(v-y))<140 and 0<.75*(v-y)-.625*(u-x)<320*z+55
               for x,y in TREASURE): continue
        radius=round(46*z)
        keep.append((u,v,max(28,radius)))
        cells[(xx-u)**2+(yy-v)**2<radius**2]=False
        # Clear the crossings and the approach to each of the mirrors.
        # The lower tier of orchard trees leaves a view over the square.
        cleared=(u,v) in [(253,1330),(2815,1742),(2570,1816),(636,799),
                          (137,2064),(2734,1849)]
        sites.append((u,v,cleared))
        if cleared: continue
        z={(-62,1820):.43,(-68,2083):.43,(2049,1987):.34,(2593,1249):.30,
           (210,1541):.38,(2727,1429):.34,(2593,2003):.43,(361,1534):.30,
           (5,1487):.58,(1998,2117):.43,(257,1425):.34,(-32,1961):.30}.get((u,v),z)
        avenue.append((kind,u,v,z))
    cells=paving
    for kind,u,v,z in avenue:
        prop(kind,u,v,z,round(46*z))
    zones,_=label(cells)
    def zone(p):
        i,j=offset(p)
        return zones[j//16,i//16]
    start=zone(START)
    assert start
    for p in MIRRORS+CAMP+TREASURE+[GATE,REGENT]+[p for _,p in NODES]+[(u-25,v+31) for u,v in MIRRORS]:
        assert zone(p)==start,p
    for key,u,v,z in BUILDINGS:
        assert zone((u,v+36))==start,(key,u,v)
    cells &= zones==start
    data['grid']=[''.join(map(str,row)) for row in cells.astype(int)]
    print('Aurelis:',cells.sum(),'connected cells,',len(data['props']),'landmarks',flush=True)
    return edge,sites


def wheel(pen,p,r,petals=12,solar=True):
    """Sun compass of brass and cloisonné, inset into circular stone courses."""
    def point(a,t):
        return round(p[0]+t*r*cos(a)),round(p[1]+t*r*sin(a))
    for f,c in [(1.025,'56444a'),(1.01,'edcea2'),(1.,'483942'),(.984,'716064'),
                (.969,'cda97a'),(.955,'463847'),(.937,'2a4850'),(.868,'baa16d'),
                (.855,'f5da99'),(.838,'463744'),(.816,'857169'),(.79,'b7a283')]:
        size=round(r*f)
        pen.ellipse((*np.subtract(p,size),*np.add(p,size)),'#'+c)
    step=tau/petals
    for i in range(petals):
        a=i*step
        pen.line([point(a,.79),point(a,.865)],'#57443e',2)
        for k in range(4):
            q=a+k*step/4
            pen.line([point(q,.881),point(q,.925)],'#ecca82',2 if k==0 else 1)
        for sign,c in [(1,'f2d89e'),(-1,'725655')]:
            pen.line([point(a,.765),point(a+step*sign*.5,.515),point(a+step*sign,.765)],'#'+c,3)
        pen.polygon([point(a,.777),point(a-step*.47,.42),point(a,.27),point(a+step*.47,.42)],'#76503b','#412e30')
        pen.polygon([point(a,.737),point(a-step*.36,.42),point(a,.30),point(a+step*.36,.42)],'#284558' if solar else '#8b3c36','#fac76b')
        # Faceted glass leaves and small gold quatrefoils set between the rays.
        pen.polygon([point(a,.702),point(a-step*.28,.43),point(a,.38)],'#417982' if solar else '#c75932')
        pen.line([point(a,.39),point(a,.656)],'#a5c3a9' if solar else '#f2994e',max(1,r//55))
        mid=a+step*.5
        bud=max(1,round(r*.017))
        for da,t in [(0,.69),(0,.75),(-.072,.72),(.072,.72)]:
            i,j=point(mid+step*da,t)
            pen.ellipse((i-bud,j-bud,i+bud,j+bud),'#f8da88','#866043')
        if r>90:
            for f,c in [(.041,'#573d39'),(.033,'#f9d487'),(.021,'#37646b' if solar else '#ad5332')]:
                b=round(r*f)
                i,j=point(a,.902)
                pen.polygon([(i-b,j),(i,j-b),(i+b,j),(i,j+b)],c)
            pen.point((i-1,j-1),'#fff9cf')
        pen.line([point(a+.5*step,.53),point(a+.5*step,.76)],'#edd997',2)
    for f,c in [(.41,'604640'),(.39,'ffe6aa'),(.37,'c79b5a'),(.34,'3e3341'),(.32,'1d3943')]:
        size=round(f*r)
        pen.ellipse((*np.subtract(p,size),*np.add(p,size)),'#'+c)
    for i in range(8):
        a=i*tau/8
        for k in range(1,4):
            b=a+k*tau/32
            pen.line([point(b,.13),point(b,.29 if k==2 else .25)],'#427078',max(1,r//62))
        pen.line([point(a+pi/8,.166),point(a+pi/8,.26)],'#dfaf58',max(1,r//80))
    for i in range(8):
        a=i*tau/8
        tip=point(a,.45 if i%2==0 else .30)
        for s,col in [(-1,'#ffecaa'),(1,'#be7a33')]:
            pen.polygon([p,point(a+s*.68,.105),tip],col)
    for f,c in [(.087,'#573d39'),(.073,'#ffd583'),(.055,'#a94b26'),(.033,'#ffb646')]:
        b=round(r*f)
        pen.ellipse((*np.subtract(p,b),*np.add(p,b)),c)
    pen.line([point(pi*1.25,.04),p],'#fff4bf',max(1,r//70))

# Solid fills below mark the stones to be cut after joining all road segments.
COURT='#9d887c'
WALK='#645559'
AVENUE='#cfb997'

def avenues(im):
    pen=ImageDraw.Draw(im)
    # Draw the entire procession as one stroke per inlay. Separate
    # segments cut the outer fillets short at each right-angle turn.
    bands=[(0,'594743'),(2,'e6cb9e'),(6,'534340'),(8,'796461'),
           (13,'f2cb8c'),(15,'4e4442'),(17,AVENUE[1:])]
    for a,b,w in reversed(LINKS):
        if w==92: continue
        path=[offset(NODES[i][1]) for i in (a,b)]
        if b==18: path.insert(1,offset((1989,500)))
        for inset,ink in bands[:2]+[(5,'534340'),(7,'a98767'),(9,WALK[1:])]:
            pen.line(path,'#'+ink,2*(w-inset),joint='curve')
    path=[offset(START)]+[offset(NODES[b][1]) for a,b,w in LINKS if w==92]
    for inset,ink in bands:
        pen.line(path,'#'+ink,2*(92-inset),joint='curve')
    marble=tuple(bytes.fromhex(bands[3][1]))
    for p,q in zip(path,path[1:]):
        dist=int(np.hypot(q[0]-p[0],q[1]-p[1]))
        ux,uy=(q[0]-p[0])//dist,(q[1]-p[1])//dist
        for sign in (-1,1):
            for t in range(22,dist,46):
                i=p[0]+t*ux-sign*uy*82
                j=p[1]+t*uy+sign*ux*82
                # The inside corner has already turned into the next road.
                if im.getpixel((i,j))!=marble: continue
                pen.polygon([(i-6,j),(i,j-6),(i+6,j),(i,j+6)],'#266267','#f6cc73')
                pen.line((i-2,j-1,i,j-3),'#89cdaa')
                for d in (-16,-10,10,16):
                    a,b=i+ux*d,j+uy*d
                    pen.rectangle((a-1,b-1,a+1,b+1),'#d9aa67')
    # Bond the stone around crossing approaches and recess the centre into
    # a well-worn strip of dark blue marble with a brass guilloche.
    for u,v,h in CROSSINGS:
        for i,side in ((u,-1),(v,1)):
            a,b=offset((i,h))
            for j in range(6):
                x=a+side*11*j
                pen.line((x,b-60,x,b+60),'#50404a',3)
                pen.line((x+1,b-60,x+1,b+60),'#f5d399')
            for sign in (-1,1):
                y=b+sign*64
                pen.line((a,y,a+side*71,y),'#51404a',9)
                pen.line((a,y,a+side*71,y),'#cd9c59',5)
                for k in range(6):
                    x=a+side*(4+12*k)
                    pen.polygon([(x-6,y),(x,y-4),(x+6,y),(x,y+4)],'#264154','#f7d888')
    for key,u,v,z in BUILDINGS+[('chapel',*GATE,1.3)]:
        w=int(SIZES[key][0]*z*.87)
        x,y=offset((u,v))
        n=8 if key=='minster' else 5
        for k in range(n,0,-1):
            j=y+k*11
            pen.rectangle((x-w-5*k,j-12,x+w+5*k,j),'#bfa488','#5b4545')
            pen.line((x-w-5*k,j-9,x+w+5*k,j-9),'#f8deae',2)
            for i in range(x-w+21*(k%2),x+w+5*k,44):
                pen.line((i,j-10,i,j),'#867266')
            pen.line((x-w-5*k,j-2,x+w+5*k,j-2),'#796158',2)
    for p,r in [(START,114),(REGENT,273),((1720,630),121),((480,1580),113),
                ((480,630),68)]+[(p,128) for p in MIRRORS]+[(p,106) for p in BASINS]:
        wheel(pen,offset(p),r,16 if r>200 else 12,p not in BASINS)

def paving(im,blocks,grainy,veins,grit,beds):
    """Cut the flagstones around the brass work. Keep the planting map intact
    for grass placement, but let low ground cover spread along the joints."""
    color=np.array(im,dtype='f')
    # Work in strips to bound the number of temporary fields in memory.
    for j in range(0,H,192):
        area=np.s_[j:j+192,:]
        y,x=np.ogrid[j:j+192,:W]
        rgb=color[area]
        def fill(hex_color):
            return np.all(rgb==tuple(bytes.fromhex(hex_color[1:])),axis=2)
        court,walk,avenue=map(fill,(COURT,WALK,AVENUE))
        stone=court|walk|avenue
        g,v,f=grainy[area],veins[area],grit[area]
        block=blocks[area].astype('f')-128
        # The ivory and porphyry paths have clipped corners with small
        # contrasting tesserae. Stagger the larger slabs around them.
        dx=(x+(y//38%2)*32)%64
        dy=y%38
        side=np.where(court,np.minimum(dx,64-dx),np.abs(x%40-20))
        end=np.where(court,np.minimum(dy,38-dy),np.abs(y%40-20))
        corner=side+end
        joint=np.minimum(side,end)
        rim=np.where(court,2,np.where(avenue,7,5))
        cut=np.minimum(joint,corner-rim)
        flaw=np.maximum(0,(v+f*.68-.26)*5).astype('i2')
        bevel=cut-np.where(court,flaw,flaw//2)
        lit=np.where(court,np.where(side<end,dx<32,dy<19),
                     np.where(side<end,x%40>20,y%40>20))
        # Calcite bands split and fade across individual stones.
        strata=g*.54+v*.39+f*.12+np.where(court,block*.042,0)
        vein=abs(strata+.16)
        patina=(g*14+v*11+f*7).round()
        shade=patina+np.where(court,block,np.where((x+20)//40%2==(y+20)//40%2,3,-4))
        shade+=np.where(vein<.019,15,np.where(vein<.055,6,0))
        shade-=np.where((strata<-.25)&(v<0),7,0)
        shade-=np.maximum(0,5-cut)*2.1
        shade+=np.where(bevel==1,np.where(lit,37,-12),0)
        shade+=np.where(bevel==2,np.where(lit,9,-3),0)
        shade-=np.where(bevel<=0,np.where(court,39,np.where(walk,25,48)),0)
        rgb+=np.where(stone,shade,patina*.66)[:,:,None]
        inlay=(walk|avenue)&(corner<rim)
        rgb[inlay]=[115,79,59]
        rgb[inlay&(corner==rim-1)]=[225,183,111]
        rgb[inlay&(corner<rim-2)]=[65,94,93]
        rgb[inlay&(corner<rim-3)&(y%40<=20)]=[90,128,118]
        rgb[inlay&(corner==0)]=[250,219,147]
        # Moss darkens the seams first, with patches creeping over the faces.
        moss=beds[area]+v*.22+f*.15+np.clip((7-joint)/22,0,.32)
        cover=np.clip((moss-.39)*4,0,1)*np.clip(beds[area]*6,0,1)
        turf=(g*31+v*37+f*26).round()
        plant=np.array([75,98,58],dtype='f')+turf[:,:,None]
        plant[moss<.58]*=.72
        rgb+=(plant-rgb)*cover[:,:,None]
    return color


def parterres(pen,beds,edge,grainy):
    """Trailing leaves along the garden margins and small drifts of roses."""
    rng=Random(471)
    ri=rng.randint
    # More shoots on the edges, especially where the stones have split.
    for y in range(7,H-7,7):
        for x in range(7,W-7,7):
            i,j=x+ri(-3,3),y+ri(-3,3)
            if beds[j,i]<.04 or edge[j,i]<34: continue
            fringe=beds[j,i]<.89
            if not fringe and ri(0,4)!=0: continue
            if fringe:
                i+=ri(-8,8)
                j+=ri(-8,8)
            warm=grainy[j,i]>0
            tones=('#434f29','#748433','#9da73f','#d3c15d') if warm else ('#203f32','#38633e','#6d9045','#aeb85b')
            # Fan out from a pocket of shade. One side of each folded blade
            # catches the light along the ridge.
            pen.ellipse((i-6,j-4,i+7,j+5),'#161d2190')
            for n in range(ri(4,8)):
                a=tau*rng.random()
                d=ri(4,11)
                u,v=round(d*cos(a)),round(d*sin(a))
                tip=(i+u,j+v)
                m,k=i+u//2,j+v//2
                h,w=round(2*sin(a)),round(2*cos(a))
                pen.polygon([(i,j),(m+h,k-w),tip,(m-h,k+w)],tones[0])
                pen.polygon([(i,j),(m-h,k+w),tip],tones[ri(1,2)])
                pen.line([(m,k),tip],tones[ri(2,3)])
            if abs(grainy[j,i])<.24 or ri(0,3): continue
            rose=('#75273b','#d84443','#ff9a76') if warm else ('#8d653d','#f3c565','#fff3c0')
            for n in range(ri(1,3)):
                u,v=i+ri(-4,4),j+ri(-5,3)
                pen.ellipse((u-3,v-3,u+3,v+3),rose[0])
                pen.line((u-2,v,u+2,v),rose[1],3)
                pen.line((u,v-2,u,v+2),rose[1],3)
                pen.line((u-1,v-2,u+1,v-2),rose[2])
                pen.point((u,v),'#fff594')


def terrain(data,edge,art,sites):
    rng=Random(17091)
    ri=rng.randint
    noise=np.random.default_rng(42)
    def grain(step):
        src=noise.random((H//step,W//step),dtype='f')
        return np.asarray(Image.fromarray(src).resize((W,H),Image.Resampling.BICUBIC))-.5
    y,x=np.ogrid[-OY:H-OY,-OX:W-OX]
    clouds,grainy,veins,grit=map(grain,[213,51,13,3])
    # Small courtyards in the side aisles break up the warm stone palette.
    garden=Image.new('L',(W,H))
    brush=ImageDraw.Draw(garden)
    for u,v,rx,ry in [(211,647,136,188),(739,1190,177,200),(173,1388,166,168),
                      (662,1930,223,160),(1429,1070,98,265),(1960,1203,190,154),
                      (1821,1842,284,180),(2604,838,134,191),(3242,1415,111,225),
                      (2839,1879,243,173),(2004,170,145,98)]:
        i,j=offset((u,v))
        brush.rounded_rectangle((i-rx,j-ry,i+rx,j+ry),58,255)
    # Tuck foliage around stone rims and stairs, never through the bowls.
    for u,v in BASINS:
        i,j=offset((u,v))
        brush.ellipse((i-101,j-101,i+101,j+101),0)
    for u,v in MIRRORS+TREASURE:
        i,j=offset((u,v))
        r=125 if (u,v) in MIRRORS else 44
        brush.ellipse((i-r,j-r,i+r,j+r),0)
    for key,u,v,z in BUILDINGS:
        i,j=offset((u,v))
        w,h=[round(b*z) for b in SIZES[key]]
        brush.rectangle((i-w,j-h,i+w,j+55),0)
    beds=np.asarray(garden.filter(ImageFilter.GaussianBlur(14)))+grainy*68+veins*19
    beds=np.clip((beds-75)/97,0.,1.)
    land=edge>0
    im=Image.new('RGB',(W,H),COURT)
    blocks=Image.new('L',(W,H))
    pen=ImageDraw.Draw(blocks)
    for j in range(0,H,38):
        for i in range(-32 if j%76 else 0,W,64):
            pen.rectangle((i,j,i+63,j+37),128+ri(-12,10))
    avenues(im)
    color=paving(im,np.asarray(blocks),grainy,veins,grit,beds)
    # Two bands of ashlar coping with alternating joint faces.
    for a,b,c in [(0,3,'49373a'),(3,6,'f9d999'),(6,23,'b89b7b'),(23,25,'4b3b40'),
                  (25,29,'debc91'),(29,31,'6f5852')]:
        color[(edge>a)&(edge<=b)]=tuple(bytes.fromhex(c))
    color[(edge>0)&(edge<30)&((x%59<2)|(y%61<2))]*=.65
    depth=np.clip((-edge+8*grainy+5*veins)/184.,0,1)
    alpha=np.where(land,255,217-142*depth).astype('uint8')
    # Ease the lagoon colour around right-angle turns in the quay without
    # changing the depth read by the water shader.
    wash=Image.fromarray(np.uint8(depth*255)).filter(ImageFilter.GaussianBlur(24))
    j,i=np.nonzero(~land)
    tint=np.asarray(wash)[j,i].astype('f')/255
    water=np.array([43,159,153],dtype='f')+tint[:,None]*np.array([-26,-103,-82],dtype='f')
    water*=(1+grainy[j,i]*.12+clouds[j,i]*.19+veins[j,i]*.18+grit[j,i]*.08)[:,None]
    # Broken reflections parallel to the screen horizon.
    wave=np.sin(i*.32-j*.38+grainy[j,i]*11+veins[j,i]*4)
    ripple=np.where(wave>.82,6,np.where(wave<-.8,-4,0))
    ripple+=np.where((wave>.955)&(veins[j,i]>.18),17,0)
    color[j,i]=water+ripple[:,None]*[.63,1,1]
    del water,depth,tint,wash,wave,ripple
    # Glazed limestone picks up a cool tint near the water.
    j,i=np.nonzero((edge>5)&(edge<24))
    gleam=veins[j,i]*23+grit[j,i]*11+grainy[j,i]*19
    color[j,i]+=gleam[:,None]
    color[j,i]-=np.clip(12-edge[j,i],0,6)[:,None]*[5,3,1]
    drop=wilds.bank_depth(land)
    height=np.full((H,W),62,dtype='i2')
    wilds.anchor_banks(height,CROSSINGS)
    wall=(~land)&(drop<=height)
    j,i=np.nonzero(wall)
    d=drop[j,i]
    # Horizontal courses and keystones follow screen vertical at the quays.
    foot=(i+.8125*j).astype(int)
    course=(d-7)%14
    joint=(foot+((d-7)//14%2)*19)%38
    light=.98-.55*d/height[j,i]+.19*veins[j,i]+.12*grit[j,i]
    light+=(d<4)*.37-(d<10)*.22-(course<2)*.28-(joint<2)*.19+(course==2)*.12+(joint==2)*.066
    color[j,i]=[2,11,22]+light[:,None]*[129,103,87]
    # Water stains wick up the masonry in irregular patches.
    damp=np.clip((d-height[j,i]+12+veins[j,i]*15+grit[j,i]*7)/14,0,1)
    color[j,i]+=damp[:,None]*[-24,4,10]
    alpha[wall]=255
    toe=(~land)&(~wall)&(drop<height+37)
    color[toe]*=np.clip(.44+(drop-height)[toe]*.016,.36,1)[:,None]
    base=np.uint8(np.clip(color,0,255))
    del color
    s.im=Image.fromarray(base)
    pen=ImageDraw.Draw(s.im,'RGBA')
    for a,b,h in CROSSINGS: wilds.crossing(a,b,h,False,alpha)
    for _ in range(28000):
        i,j=ri(5,W-6),ri(5,H-6)
        if not land[j,i]: continue
        if ri(0,8)==0:
            pen.line([(i,j),(i+3,j-4),(i+3,j-7),(i+9,j-13)],(36,26,38,53))
        else:
            pen.line((i,j,i+ri(1,6),j-1),rng.choice([(253,224,175,60),(54,31,34,68)]),ri(1,2))
    parterres(pen,beds,edge,grainy)
    # Stone curbs sunk into the paving around the roots. Use a separate
    # seed so the joints and fallen leaves cannot shift the window light.
    for key,u,v,z in data['props']:
        if not key.startswith('oak'): continue
        i,j=offset((u,v))
        r=int(min(69*z,edge[j,i]-5))
        scatter=Random(i+W*j)
        for k,c in [(0,'#504251'),(2,'#d7b78c'),(5,'#8a7562'),(8,'#3a343b'),(11,'#484035')]:
            d=r-k
            pen.ellipse((i-d,j-d,i+d,j+d),c)
        for n in range(16):
            a=tau*n/16
            pen.line([(i+cos(a)*d,j+sin(a)*d) for d in (r-8,r)],'#554337',2)
        for n in range(144):
            a=scatter.random()*tau
            d=(r-9)*scatter.random()**.5
            px,py=i+d*cos(a),j+d*sin(a)
            c=scatter.choice(['#392d33','#686132','#787238','#98964b','#d39949'])
            pen.line((px,py,px+scatter.randint(1,4),py-2),c,scatter.randint(1,3))
    # Contact, cast shadows and warm spill are separate fields sampled again
    # at actor height. Stained glass colors land in the shadow of each nave.
    shade=Image.new('L',(W,H))
    lamps=Image.new('L',(W,H))
    glass=Image.new('RGB',(W,H))
    shadow=ImageDraw.Draw(shade)
    spots=ImageDraw.Draw(lamps)
    pools=ImageDraw.Draw(glass)
    for key,u,v,z in data['props']:
        i,j=offset((u,v))
        if key in ['lamp','fire0','mirror']:
            spots.ellipse((i-60,j-63,i+60,j+65),158)
        radius=round(z*(SIZES[key][0] if key in SIZES else 72 if key=='basin' else
                 36 if key.startswith(('oak','watchman','pillar','mirror')) else 18))
        if key in SIZES:
            shadow.rectangle((i-radius,j-SIZES[key][1]*z,i+radius,j+22*z),155)
            for a in range(-radius,radius,7):
                if ri(0,3)==0: weathering.growth(pen,i+a,j+ri(3,18),rng,False,ri(3,9))
        if key in ['minster','chapel']:
            # A foreshortened rose, cast on the steps by leaded panes.
            rr=(119 if key=='minster' else 63)*z
            def pane(a,r):
                return (i+rr*(cos(a)*r-.23*sin(a)*r),j+rr*(1.12+.78*sin(a)*r))
            for k in range(16):
                a=tau*k/16
                pools.polygon([pane(a,.08),pane(a-.155,.72),pane(a,1),pane(a+.155,.72)],
                              ['#0f7ec2','#e55625','#16509a','#ed9d31'][k%4])
                pools.line([pane(a-.14,.68),pane(a,.51),pane(a+.14,.68)],'#110e25',4)
                pools.line([pane(a,.65),pane(a,.85)],'#ffed95' if k%2 else '#4adbe2',5)
                pools.line([pane(a,.94),pane(a+pi/16,.86),pane(a+pi/8,.94)],'#eea34b',4)
            pools.ellipse((i-11,j+rr*1.12-11,i+11,j+rr*1.12+11),'#fffcae')
        shadow.ellipse((i-radius,j-radius*.54,i+radius,j+radius*.54),172)
    # Draw only around living trees, but sample every site in order so
    # pruning one avenue doesn't change grass in the other precincts.
    for u,v,cleared in sites:
        i,j=offset((u,v))
        for _ in range(163):
            a,b=i+ri(-97,95),j+ri(-98,95)
            if land[b,a]:
                tip=a+ri(1,4)
                tone=rng.choice(['#f29a4aaa','#b6421d90','#f8c46b90'])
                if not cleared: pen.line((a,b,tip,b-2),tone,2)
    for _ in range(3800):
        i,j=ri(4,W-5),ri(4,H-5)
        if beds[j,i]<.64 or edge[j,i]<35: continue
        for _ in range(5):
            a,b=i+ri(-48,48),j+ri(-39,39)
            if beds[b,a]<.18 or edge[b,a]<20: continue
            data['props'].append(('grass0_'+str(ri(0,7)),a-OX,b-OY,round(rng.uniform(.52,1.1),3)))
            shadow.ellipse((a-17,b-4,a+19,b+6),61)
    weathering.footings(s.im,land,data['props'],CROSSINGS,(OX,OY),False)
    sm=shade.filter(ImageFilter.GaussianBlur(7))
    warmth=lamps.filter(ImageFilter.GaussianBlur(37))
    light=1+.245*clouds+.065*grainy-.0031*np.asarray(sm,dtype='f')
    out=np.asarray(s.im)*light[:,:,None]
    out+=np.asarray(glass.filter(ImageFilter.GaussianBlur(3)))*.57
    out+=np.asarray(warmth,dtype='f')[:,:,None]*[.24,.104,.03]
    # Group nearly identical lit tones, keeping the depth channel lossless.
    final=Image.fromarray(np.uint8(np.clip(out,0,255)) & 254)
    final.putalpha(Image.fromarray(alpha))
    final.save('art/aurelis.png')
    wilds.lamp_field("aurelis",warmth)

if __name__=='__main__':
    from basilica import buildings
    from heliostat import ornaments
    data=plan()
    edge,sites=layout(data)
    sprites=buildings()|ornaments()
    atlas=pack(sprites)
    terrain(data,edge,sprites,sites)
    Path('art/aurelis.json').write_text(json.dumps(dict(atlas=atlas,region=data),separators=(',',':')))
