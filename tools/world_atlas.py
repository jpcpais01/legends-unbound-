"""A continuous miniature landscape. Coordinates are relative to the opening view."""
from pathlib import Path
from random import Random
from math import sin, cos, tau
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, map_coordinates
from scipy.interpolate import CubicSpline

rng = Random(783)
ri = rng.randint
pick = rng.choice
field_rng = np.random.default_rng(1281)
W,H = 1920,1080
X,Y = 480,270
y,x = np.mgrid[-Y:H-Y,-X:W-X].astype('f')

def noise(scale, stretch=1):
    grid = field_rng.standard_normal((int(H/scale)+4,int(W/scale/stretch)+4)).astype('f')
    return map_coordinates(grid, [(y+Y)/scale+1,(x+X)/scale/stretch+1], order=3)

def shift(points):
    return [(u+X,v+Y) for u,v in points]

def curve(points):
    lengths = np.linalg.norm(np.diff(points,axis=0),axis=1)
    t = np.r_[0,np.cumsum(lengths)]
    return list(map(tuple,CubicSpline(t,points,bc_type='natural')(np.arange(0,t[-1]+.5,1.))))

def rgb(c):
    return np.array(tuple(bytes.fromhex(c)),dtype='f')

def mix(a,b,t):
    return a+(b-a)*t.clip(0,1)[:,:,None]

# Headlands and skerries along the southern shelf. Rivers widen into the sea.
land = Image.new("L",(W,H))
mask = ImageDraw.Draw(land)
mask.polygon(shift([(-490,-310),(1450,-310),(1450,820),(1120,820),(1140,572),
 (997,484),(852,417),(739,435),(629,390),(568,444),(466,419),(436,382),
 (333,402),(284,336),(158,353),(130,295),(112,278),(162,251),(212,268),
 (245,250),(201,216),(117,217),(97,179),(146,151),(99,108),(53,123),(-70,69),
 (-33,-1),(-106,-46),(-268,17),(-500,-109)]),255)
mask.polygon(shift([(-487,405),(-322,359),(-154,559),(28,539),(166,706),(321,717),
 (423,598),(706,665),(838,572),(1098,731),(1133,825),(-487,825)]),255)
for u,v,r in [(102,337,16),(40,279,11),(90,237,8),(388,445,21),(750,479,23),
              (286,387,11),(23,166,19),(11,209,9),(-96,215,34),(143,457,22),
              (-233,120,56),(570,575,35),(950,570,43),(318,622,50)]:
    mask.ellipse((u+X-r,v+Y-r*.7,u+X+r,v+Y+r*.7),255)
for points,w in [
    ([(411,-300),(434,24),(401,119),(435,158),(401,211),(414,261),(385,304),(402,393),(428,462)],15),
    ([(408,136),(484,131),(524,167),(526,239),(564,270),(539,327),(568,380),(560,465)],14),
    ([(542,324),(493,318),(434,337),(397,328)],12),
    ([(780,-300),(747,-6),(819,84),(856,173),(822,214),(859,262),(865,323),(812,370),(854,465)],12),
    ([(240,228),(253,306),(264,381)],10),
    ([(1277,-295),(1080,110),(1130,265),(1039,413),(995,571)],25),
    ([(-400,749),(-282,583),(-109,710),(234,669)],30)]:
    mask.line(shift(curve(points)),0,w)
for u,v,r,q in [(833,191,51,28),(363,19,51,37),(1094,155,90,54),(403,394,19,23)]:
    mask.ellipse((u+X-r,v+Y-q,u+X+r,v+Y+q),0)
raw = np.asarray(land)>0
depth = (distance_transform_edt(raw)-distance_transform_edt(~raw)).astype('f')
broad = noise(68)
relief = broad*6+noise(24)*4+noise(8)*1.6+noise(2)*.6
depth += relief*np.clip(abs(depth)/18,.28,1)
waves = noise(3,3)
sea = mix(rgb('142742'),rgb('206085'),(depth+140+relief*2+waves*2)/114)
sea = mix(sea,rgb('35bcb6'),(depth+31+waves*2)/30)
sea = mix(sea,rgb('b1efcf'),(depth+6+waves)/6)
sea[np.abs(depth+4+waves)<.55] = rgb('d0ffe5')
sea[np.abs(depth+14+waves)<.45] *= 1.13
grass = noise(27)*.42+noise(6)*.14+noise(1)*.055+noise(95)*.32
wild = ((x-536+relief*2)/156).clip(0,1)
base = mix(rgb('4d8259'),rgb('d0c661'),grass+.55-wild*.35)
base = mix(base,rgb('e3b65e'),(x-240)/92*(600-x)/260*.4+grass*.16)
base = mix(base,rgb('23665c'),wild*.36)
base = mix(base,rgb('66a14e'),grass*.41)
beach = ((260-x)/45).clip(0,1)
base = mix(rgb('476649'),base,(depth-2)/4)
base = mix(base,rgb('ffe59d'),(2+beach*10-depth+waves*.45)/3)
base[depth<1.6] = rgb('9a7145')
base[depth<.8] = rgb('543d39')
art = Image.fromarray(np.uint8(np.where((depth>0)[:,:,None],base,sea).clip(0,255)))
d = ImageDraw.Draw(art)

def line(points,c,w=1):
    d.line(shift(points),'#'+c,w,joint='curve')

def oval(u,v,r,s,c):
    d.ellipse((u+X-r,v+Y-s,u+X+r,v+Y+s),'#'+c)

def poly(points,c,edge=None):
    d.polygon(shift(points),'#'+c,'#'+edge if edge else None)

def rect(u,v,r,s,c):
    d.rectangle((u+X,v+Y,u+X+(r-1),v+Y+(s-1)),'#'+c)

for _ in range(25000):
    u,v = ri(2,W-3),ri(2,H-3)
    z = depth[v,u]
    a,b = u-X,v-Y
    if z<-7 and waves[v,u]>.25:
        rect(a,b,ri(1,7),1,pick(['def7d7','81e2d6','5ab0bf']) if z>-32 else pick(['377795','2b7894','4794a4']))
    if z>7:
        c = pick(['68974d','fff292','8ca54e','58844f']) if a<590 else pick(['418054','69a658','bfd56e'])
        rect(a,b,ri(1,3),1,c)
        if ri(0,4)==0: rect(a-3,b+1,2,1,c)

# Furrows in the cider valley.
for u,v,r,s in [(308,193,35,27),(351,180,27,42),(333,225,44,21),(427,283,29,25),
                 (462,280,40,26),(466,348,47,37),(423,351,36,23),(572,211,37,27),
                 (286,313,22,17),(254,185,39,28),(562,144,31,24)]:
    light,dark = pick([('ffcf63','c98c43'),('d2c554','899638'),('c2d96c','799040')])
    poly([(u,v),(u+r,v-4),(u+r-9,v+s-4),(u-9,v+s)],light,'7f7636')
    for i in range(3,r-1,4):
        t = v-4*i/r
        line([(u+i,t),(u+i-9,t+s-1)],dark,2)

routes = [
 [(176,289),(212,313),(234,299),(269,295),(306,267),(345,278),(367,250),(415,247),(449,226),(478,221)],
 [(478,221),(515,214),(566,194),(609,209),(611,239),(658,266),(694,244),(722,261),(737,295),(763,301)],
 [(173,294),(215,278),(250,252),(240,221),(206,201),(171,178)],
 [(303,268),(287,231),(315,169),(362,139),(376,94)],
 [(350,275),(346,337),(371,348)],[(477,223),(493,273),(526,299),(516,355),(539,406)],
 [(590,195),(614,145),(669,120),(750,125),(778,94)],
 [(654,265),(629,308),(658,343),(720,342),(758,302)],
 [(758,298),(783,254),(768,212),(794,166),(768,129)],
 [(765,303),(807,307),(880,314),(927,281),(1002,300),(1054,184)]]
paths = Image.new('L',(W,H))
for i,points in enumerate(routes):
    pts = shift(curve(points))
    for w,c in [(10,'967039'),(7,'e9b65b'),(4,'ffe497')]:
        d.line(pts,'#'+c,w if i<2 else max(1,w//2))
    ImageDraw.Draw(paths).line(pts,1,18 if i<2 else 11)
for u,v in [(252,296),(408,248),(526,210),(517,320),(861,312)]:
    for j in range(-14,15):
        t = v+j*j//65
        rect(u+j,t-5,1,13,'392d30')
        rect(u+j,t-4,1,9,'ecb560' if j%3 else '9f6039')
        rect(u+j,t-5,1,1,'fff8c4')
        if j%6==0:
            for a in [-6,5]:
                rect(u+j,t+a-2,2,5,'704237')
                rect(u+j,t+a-2,2,1,'ffe599')

def peak(u,v,h):
    r = h*.78
    top = u+ri(-h//7,h//7),v-h
    p,q = top
    foot = u-r,v
    end = u+r,v
    outline = [foot,(u-r*.53,v-h*.43),(p-h*.19,q+h*.28),top,(p+h*.16,q+h*.22),
               (u+r*.61,v-h*.36),end,(u+r*.26,v-3),(u,v+4),(u-r*.37,v-3)]
    oval(u+r*.27,v-1,r*.97,h*.16,'426253')
    poly(outline,'887665','32374b')
    ridge = [(p,q),(p-h*.05,q+h*.36),(u+h*.07,v-h*.55),(u,v-h*.36),(u+h*.17,v-5)]
    poly(ridge+outline[6:7]+outline[5:3:-1],'41465c')
    for k in range(11):
        t = .25+k*.057
        a,b = p+(u-p)*t,q+t*h
        e = pick([-1,1])
        a += .4*h*t*e
        poly([(a,b),(a+e*r*.36,v-2),(a+e*r*.1,v-8)],
             pick(['665f5a','d59d68','d8b27f']) if e<0 else pick(['64687a','32374b','4a5066']))
    poly([top,(p-.08*h,q+.36*h),(u-h*.35,v-h*.42),(p-.13*h,q+.41*h),
          (p-h*.1,q+.59*h),(p+h*.05,q+.29*h)],'feefc5')
    poly([top,(p+h*.27,q+h*.4),(p+.09*h,q+.3*h),(p+h*.13,q+h*.5),(p,q+h*.28)],'b3cde0')
    line(outline[:7],'383746')
    line([(p-1,q+2),(p-.16*h,q+.24*h),(p-.3*h,q+.39*h)],'fff1cc',2)
    for k in range(8):
        a,b = u+ri(-int(r),int(r)),v+ri(-5,5)
        oval(a,b,ri(2,5),ri(1,3),pick(['758657','64624d','9d9562']))

stands = []
for u,v,r,s,n,h in [(235,79,159,55,26,67),(328,133,61,23,9,38),(637,64,174,42,26,74),
                    (944,166,61,117,15,66),(585,372,31,27,6,40),(1210,362,157,198,49,99),
                    (-110,-86,277,113,60,101),(1000,711,230,127,42,97),(-122,664,188,119,38,103),
                    (590,-154,301,72,48,100)]:
    for _ in range(n):
        a = rng.random()*tau
        t = rng.random()**.5
        i,j = int(u+r*t*cos(a)),int(v+s*t*sin(a))
        if -X<i<W-X and -Y<j<H-Y and depth[j+Y,i+X]>6:
            stands.append((j,i,int(h*(1-.45*t)*rng.uniform(.7,1.26))))
for v,u,h in sorted(stands):
    peak(u,v,h)

# Broadleaf and conifer woods, with clearings along the pilgrimage road.
def tree(u,v,r,tone,pine):
    dark,mid,light,tip = tone
    oval(u+2,v,r+1,r//2,'384d39')
    rect(u-1,v-r,2,r+1,'45312d')
    if pine:
        for i in range(3):
            a = r-i
            b = v-2-i*r*.65
            poly([(u-a,b),(u,b-r*1.6),(u+a,b),(u,b+1)],dark,'233d37')
            poly([(u-a+1,b-1),(u,b-r*1.6),(u+1,b-r*.73),(u-2,b-2)],mid)
            line([(u-a+1,b-1),(u,b-r*1.6)],light)
        rect(u,b-r*1.6,1,2,tip)
    else:
        for a,b,w in [(0,0,r),(-r//2,-r//3,r*.6),(r//2,-r//2,r*.66),(0,-r*.8,r*.62)]:
            j = v-r+b-2
            oval(u+a,j,w,w,dark)
            oval(u+a-1,j-1,w*.8,w*.74,mid)
            oval(u+a-2,j-2,w*.48,w*.42,light)
            rect(u+a-2,j-w*.64,2,1,tip)
        for _ in range(r):
            rect(u+ri(-r+1,r-1),v-r+ri(-r,0),2,1,pick([light,mid,tip]))

green = ['183e39','306344','81ac46','cee269']
blue = ['132f36','1e5348','4a9367','91bd73']
red = ['672d32','a74031','f17932','ffcd55']
gold = ['673a2c','bc6228','eba333','fff291']
lime = ['344a2b','5b8329','a8be35','f9e660']
woods = noise(31)*.72+noise(9)*.26+wild*1.1
blocked = np.asarray(paths)
groves = []
for v in range(-Y+8,H-Y-6,6):
    for u in range(-X+8,W-X-7,8):
        a,b = u+ri(-3,3),v+ri(-2,2)
        i,j = b+Y,a+X
        if depth[i,j]<6 or blocked[i,j] or woods[i,j]<rng.uniform(-.45,1.97): continue
        if 11<b<106 and 77<a<938 and ri(0,5): continue
        if any(((a-p)/r)**2+((b-q)/s)**2<1 for p,q,r,s in [(176,284,37,30),(473,213,60,43),(758,303,57,38)]): continue
        tone = pick([blue,green,blue,blue,green,gold]) if a>594 else pick([green,lime,green,gold,red])
        groves.append((b,a,ri(4,8),tone,ri(0,3)<(3 if a>602 or a<257 else 1)))
for v,u,r,tone,pine in sorted(groves):
    tree(u,v,r,tone,pine)

# Stonework is lit from the west. Warm tile and cold slate identify the regions.
ink = '292333'
tile = ['6f282b','b84029','ef6934','ffb451']
slate = ['272238','414168','536594','83afc8']
copper = ['1e3943','226069','379d94','83d0ba']
def wall(u,v,w,h):
    rect(u-1,v-h-1,w+2,h+2,ink)
    rect(u,v-h,w,h,'bc8c61')
    rect(u,v-h,w*2//3,h,'f6d395')
    rect(u,v-h,2,h,'fff1bd')
    rect(u+w*2//3,v-h,1,h,'97624f')
    rect(u+w-2,v-h,2,h,'71504c')
    rect(u,v-h,w,2,'8b5442')
    for _ in range(w*h//22):
        rect(u+ri(0,w-2),v-ri(1,h-2),2,1,pick(['c29a73','e3bb84','ae7554']))
    rect(u,v-2,w,2,'91664a')
    rect(u,v-3,w,1,'ffdc8a')

def pennant(u,v):
    rect(u,v-13,1,14,ink)
    poly([(u+1,v-12),(u+6,v-13),(u+13,v-12),(u+18,v-14),(u+14,v-9),
          (u+16,v-8),(u+9,v-7),(u+5,v-8),(u+1,v-7)],'c72928','691f29')
    line([(u+1,v-12),(u+6,v-13),(u+13,v-12),(u+18,v-14)],'ffae40')
    rect(u+3,v-11,2,2,'ffd868')
    rect(u,v-14,2,2,'ffed96')

def arch(u,v,r,h):
    oval(u,v-h,r+1,r+1,'fff4bf')
    rect(u-r-1,v-h,2*r+3,h,'ffe49a')
    oval(u,v-h,r,r,ink)
    rect(u-r,v-h,2*r+1,h,ink)
    rect(u-r+1,v-h+1,2*r-1,h-2,'ae5c32')
    rect(u-r+1,v-h+1,1,h-2,'ffd765')

def tower(u,v,r,h,roof,flag=False):
    wall(u-r,v,2*r+1,h)
    q = v-h
    for j in range(q+6,v-6,9):
        for i in [-r//2, r//2]:
            arch(u+i,j+3,1,4)
        rect(u-r-1,j+4,2*r+3,1,'764b43')
        rect(u-r-1,j+5,2*r+3,1,'ffe59c')
    p = q-r*2-6
    poly([(u-r-3,q+2),(u-r//2,q-r),(u,p),(u+r//2,q-r),(u+r+3,q+2)],roof[0],ink)
    poly([(u-r-1,q+1),(u,p+2),(u+2,q)],roof[2])
    line([(u-r-1,q),(u-r//2,q-r),(u,p+2)],roof[3])
    for j in range(p+7,q,4):
        k = int((j-p)*.33)
        line([(u-k,j),(u+k,j)],roof[1])
    rect(u-r-2,q,2*r+5,1,roof[3])
    rect(u-1,p-2,2,3,'ffdf7b')
    if flag: pennant(u,p)

def house(u,v,r,roof=tile):
    oval(u+4,v,r+2,4,'514232')
    wall(u-r,v,r*2,r+2)
    arch(u-3,v-1,1,5)
    rect(u+2,v-r,2,3,'583038')
    q = v-r-3
    rect(u+2,q-r-3,3,7,ink)
    rect(u+2,q-r-3,2,5,'ceb079')
    poly([(u-r-3,q+2),(u-r+2,q-r),(u+r-2,q-r),(u+r+3,q+2)],roof[1],ink)
    for j in range(0,r,2):
        rect(u-r+2-j//2,q-r+j,r*2-3+j,1,roof[2])
    line([(u-r-2,q+1),(u-r+2,q-r),(u+r-2,q-r)],roof[3])
    poly([(u+r-2,q-r),(u+r+2,q+1),(u+r-4,q+1)],roof[0])

for u,v,r in [(226,295,5),(242,238,6),(171,179,8),(189,189,6),(161,189,6),(311,263,7),
              (329,271,6),(350,246,8),(327,195,7),(363,208,6),(370,179,7),(443,263,6),
              (463,265,7),(438,338,7),(458,352,6),(501,298,8),(493,313,5),(547,204,7),
              (583,225,7),(567,235,5),(581,243,7),(700,248,5),(672,261,5),(881,298,7)]:
    house(u,v,r,slate if u>610 else tile)
tower(371,172,5,21,tile)
tower(172,174,4,22,slate)
# Starfall lighthouse with a copper gallery and a tiled keeper's cottage.
oval(180,293,26,7,'755436')
house(188,291,9)
wall(165,294,17,47)
for j in range(2):
    q = 258+j*18
    rect(165,q,17,6,'92262c')
    rect(165,q,11,6,'e34c2d')
    rect(165,q,2,6,'ffa852')
    arch(170,q-1,1,4)
arch(173,294,3,6)
tower(173,252,6,15,tile,True)
for j in [233,246,251]:
    rect(162,j,23,4,ink)
    rect(162,j,23,2,'be7c43')
    rect(162,j,14,1,'fff5a0')
rect(167,237,13,9,'ffac29')
rect(169,237,8,8,'ffffbf')
for i in [166,171,176,179]:
    rect(i,236,1,10,'7c3e30')
for i in range(8):
    line([(174+int(cos(i*tau/8)*10),240+int(sin(i*tau/8)*6)),
          (174+int(cos(i*tau/8)*17),240+int(sin(i*tau/8)*10))],'fff39b')

def fortress(u,v,roof,cathedral):
    oval(u+5,v,44,10,'4f4938')
    tower(u,v-8,8,53,roof,True)
    for sign in [-1,1]:
        tower(u+19*sign,v-9,6,41 if cathedral else 34,roof)
    wall(u-28,v-3,57,20)
    poly([(u-32,v-22),(u-21,v-37),(u+21,v-37),(u+32,v-22)],roof[1],ink)
    for i in range(-19,22,4):
        line([(u+i,v-36),(u+i*1.3,v-23)],roof[2])
    line([(u-30,v-23),(u-21,v-37),(u+21,v-37)],roof[3])
    for i in [-21,-16,16,21]:
        arch(u+i,v-9,1,8)
    for i in [-29,29]:
        tower(u+i,v,5,26,roof)
    if not cathedral:
        # The old curtain wall is broken by ivy below the black gate.
        for i in [-30,30]:
            tower(u+i,v,7,37,roof,True)
        wall(u-26,v+3,53,18)
        for i in range(-23,25,5):
            wall(u+i,v-14,3,5)
            rect(u+i,v-19,4,1,'fff1be')
            rect(u+i+1,v-9,1,4,ink)
        wall(u-11,v+5,23,31)
        for i in [-10,-4,2,8]:
            wall(u+i,v-26,3,5)
        arch(u,v+5,7,12)
        for i in range(-5,6,2):
            rect(u+i,v-10,1,15,'3c2b3a')
        for s in [-1,1]:
            for i in range(7):
                tree(u+s*ri(21,36),v+ri(0,8),ri(3,5),pick([blue,green]),False)
        return
    wall(u-11,v+3,23,31)
    poly([(u-14,v-27),(u,v-46),(u+14,v-27)],'e8bb7e',ink)
    line([(u-14,v-29),(u,v-48),(u+14,v-29)],roof[0],4)
    line([(u-14,v-30),(u,v-49),(u+14,v-30)],roof[3])
    arch(u,v+3,5,10)
    oval(u,v-22,6,6,ink)
    oval(u,v-22,4,4,'428fa9')
    for i in range(8):
        line([(u,v-22),(u+int(5*cos(i*tau/8)),v-22+int(5*sin(i*tau/8)))],'ffe58b')


fortress(473,214,copper,True)
fortress(761,297,slate,False)
fortress(-211,636,tile,True)
fortress(1088,-81,slate,False)
fortress(1241,395,slate,False)
for u,v in [(638,323),(766,208)]:
    for s in [-1,1]:
        wall(u+s*7-2,v,5,12)
    poly([(u-14,v-11),(u,v-22),(u+14,v-11)],'e4bd70',ink)
    oval(u,v-12,3,4,'fff67e')
    oval(u,v-12,1,2,'fffde1')

def cutter(u,v):
    oval(u,v+1,18,3,'133856')
    line([(u-7,v+5),(u+7,v+5),(u+15,v+3)],'85cdd0')
    poly([(u-17,v-5),(u-11,v+1),(u+10,v+1),(u+18,v-6)],'984130',ink)
    rect(u-1,v-28,2,24,ink)
    poly([(u-1,v-26),(u-14,v-9),(u-5,v-7),(u-1,v-7)],'fff7d0','bb894d')
    poly([(u+2,v-24),(u+3,v-8),(u+15,v-10),(u+8,v-16)],'ffcf76','c58151')
    line([(u+2,v-24),(u+3,v-8),(u+14,v-10)],'fff5c3')
    rect(u,v-29,9,3,'ef482c')
for u,v in [(58,320),(227,421),(642,448),(-158,311),(926,535)]:
    cutter(u,v)

# Layered banks of luminous mist. Let the forms of other continents show
# through, most clearly at the edge where the known road disappears.
cloud = noise(54,1.4)*.64+noise(24,1.55)*.34+noise(11,1.3)*.14+noise(4)*.055
distance = np.minimum.reduce([np.hypot((x-209)/231,(y-260)/201),
                              np.hypot((x-462)/302,(y-248)/236),
                              np.hypot((x-744)/224,(y-253)/219)])
fog = np.clip((distance-.77+cloud*.109)*2.65,0,1)
fog = fog**2*(3-2*fog)
edge = np.clip((cloud-np.roll(cloud,(3,1),(0,1)))*-2.,0,1)
mist = mix(rgb('17253d'),rgb('4e6885'),cloud*.29+.49)
mist = mix(mist,rgb('bbcfd2'),edge*.43+np.clip(cloud,0,1)*.07)
mist = mix(mist,rgb('b5dbd2'),.42*(1-fog))
paint = mix(np.asarray(art,dtype='f'),mist,fog*(.79+.1*cloud))
art = Image.fromarray(np.uint8(paint.clip(0,255))).quantize(256,dither=Image.Dither.NONE)
art.save(Path('art/world_atlas.png'),optimize=True)
