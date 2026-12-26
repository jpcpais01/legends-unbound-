"""Small painted set pieces, some with exposed moving works.
The kiln's glowing door and two exhausts are anchored in dressing.LIGHTS.
"""
import math
from math import sin,cos,tau,pi,sqrt
import scenery as s
from scenery import (oval,tube,disc,wheel,ivy,line,dot,gem,block,poly,shift,morph,
                     curve,stone,glow,links,pipe,ink,crystal,sprout,fungus)

BRONZE=['13101d','271d28','453130','674130','866039','ad834c','e0b475','fff3bc']
SLATE=['10131e','1e1b28','2b2c37','363744','515460','6f717b','858589','b2a689']
FIRE=['150e1c','311523','572027','983123','d44817','fb8527','ffd25d','fff8b7']


def drum(x,y,w,h,top=None,paint=SLATE,cap=-1):
    """Distorted cylinder in the same projection as the dungeon walls."""
    top=top or w
    def p(i,v):
        r=w*(1.-v)+top*v
        return x+r*cos(i),y-h*v+.385*r*sin(i)
    for i in range(24):
        a,b=i*pi/24,(i+1)*pi/24
        val=int(2+.75*cos(2*a+.1)+1.85*math.exp(-((a-2.1)*1.5)**2))
        poly([p(a,0),p(a,1),p(b,1),p(b,0)],paint[max(1,val)],None)
    for a in [0,pi]:
        line([p(a,0),p(a,1)],paint[0],2)
    for v,color in [(0,0),(.9,5)]:
        line([p(i*pi/38,v) for i in range(39)],paint[color],2)
    if cap>=0:
        oval(x,y-h,top,paint[cap],top*.385,paint[0])
    return p


def band(x,y,r,width=8,mat=BRONZE):
    p=drum(x,y,r,width,r,mat,3)
    for j in range(1,12):
        at=j*pi/12
        if width>5:
            u,v=p(at,.48)
            oval(u,v,1.3,mat[1],1.2)
            dot(u,v-1,mat[6])
    line([p(k*.05,.95) for k in range(32,54)],mat[6])


def chimney(x,y,r,h,high):
    loc=drum(x,y,r,h,.78*r,SLATE,1)
    for i in range(8):
        at=(i+.45)*pi/8
        line([loc(at,.03),loc(at,.97)],ink,3)
        line([loc(at-.055,.04),loc(at-.055,.96)],'70645a')
        line([loc(at-.12,.53),loc(at-.12,.78)],FIRE[3],2)
    for j in range(112):
        u,v=loc(s.R.uniform(.08,3.01),s.R.uniform(.14,.86))
        line([(u,v),(u,v+s.R.randint(1,6))],s.R.choice(['352935','35262b','21202d','464249']))
    for t in [.0,.25,.49,.83,.88]:
        band(x,y-t*h,r*(1.12-.2*t),8,BRONZE)
    drum(x,y-h*.91,r*.95,.09*h,r*1.14,BRONZE,3)
    band(x,y-h,r*1.24,6,SLATE)
    for shift0,colour in [(1.05,1),(.93,3),(.72,4),(.45,6)]:
        oval(x,y-h-6,r*shift0,FIRE[colour],r*.39*shift0)
    for i in range(6):
        u=x+r*cos(pi*i/5)
        v=y-h-5+r*.4*sin(pi*i/5)
        poly([(u-4,v),(u,v-14),(u+4,v),(u,v+8)],BRONZE[4],ink)
        dot(u-1,v-3,BRONZE[6])
    if high:
        for i in range(3):
            disc(x-5+i*12,y-h*.65+6+i*1.7,6,.24,.75,True)
    glow(x,y-h,r*1.01,'ed4215',.43)


def kiln():
    s.start(303,337,'kiln')
    # Two hot flues, a squat copper still and an exposed return line.
    for i in range(4):
        block(148,334-i*9,134-i*3,11,127-i*5,['32313a','4c4652','272535','534237'][i])
    block(146,302,112,59,103,'392e33')
    pipe([(204,203),(287,227),(289,94),(238,74)],14,BRONZE)
    pipe([(217,219),(298,230),(292,114),(246,108)],8,s.COPPER)
    chimney(230,213,27,146,False)
    chimney(163,210,32,175,True)
    for i in range(4):
        x=52+i*18
        chimney(x,240-i*3,12,95+i*15,False)
    links((42,145),(132,69),42,26)
    links((105,106),(214,83),49,24)
    pipe([(42,236),(2,232),(24,166),(55,167)],9)
    pipe([(27,219),(22,248),(93,260),(91,205),(127,188)],12,BRONZE)
    pipe([(209,237),(290,270),(276,189),(243,177)],10)
    # Flared stave vault, alternating pale ceramic, blackened iron and
    # carved gold spandrels round a narrow arched furnace mouth.
    drum(158,255,86,37,96,SLATE,3)
    band(158,250,101,12)
    band(158,232,99,5,SLATE)
    profile=drum(158,216,93,76,48,BRONZE,3)
    for i in range(14):
        a,b=i*pi/14,(i+1)*pi/14
        poly([profile(a,.02),profile(a,.98),profile(b,.98),profile(b,.02)],
             ['302d36','39363f','352f39','49404a'][i%4],ink)
        line([profile(a,.0),profile(a,1.)],'805139',3)
        line([profile(a+.014,.21),profile(a+.014,.86)],'eaba74')
        x,y=profile((a+b)*.5,.5)
        gem(x,y,3,7,'be7133')
        dot(x,y,'ffb95a')
    band(158,148,63,12)
    band(158,135,53,7,SLATE)
    oval(158,128,45,'170f1d',16,ink)
    for i in range(5):
        x=158+(i-2)*14
        crystal(x,130+cos(i)*4,x+(i-2)*11,53+abs(i-2)*21+s.R.randint(0,20),
                14-1.6*abs(i-2),s.AMBER,int(i%3==0)-1)
    for i in range(10):
        x=158+52*cos(i*pi/9)
        y=127+19*sin(i*pi/9)
        poly([(x-6,y+5),(x,y-13),(x+6,y+4)],BRONZE[3],ink)
        dot(x,y-8,BRONZE[6])
    for side in (-1,1):
        x=141+side*76
        block(x,277-side*12,32,53,31,'373241')
        for h in (1,9,47):
            block(x,277-side*12-h,34,8,33,'845335')
        wheel(x,226-side*12,25,.15*side,.86,False)
        pipe([(x+7*side,247-side*12),(x+65*side,255),(x+46*side,193),(x+14*side,165)],7,BRONZE)
    def mask(x,y,r,h,fill):
        pts=[(x-r,y),(x-r,y-h*.46),(x-r*.79,y-h*.705),(x-r*.51,y-h*.84),
             (x,y-h),(x+r*.49,y-h*.84),(x+r*.81,y-h*.72),(x+r,y-h*.53),(x+r,y)]
        poly([(u,v+.17*(u-x)) for u,v in pts],fill,ink)
    for j,(k,c) in enumerate([(0,'201524'),(3,'846342'),(6,'38303a'),(9,'72412b'),
                              (11,'dcb069'),(13,'29111d'),(17,'af341c'),(22,'fd7629'),(27,'ffd56e')]):
        mask(133,290-k*.21,47-k,108-2*k,c)
    for j in range(26):
        x=s.R.randint(109,158)
        y=281+(x-133)*.17
        v=s.R.randint(8,41)
        poly([(x-7,y),(x-4,y-v*.36),(x,y-v),(x+3,y-v*.45),(x+7,y)],s.R.choice(FIRE[5:]),None)
    for i in range(-3,4):
        x=133+i*9
        y=286+9*i*.17
        line([(x,y),(x,y-72+11*abs(i))],ink,5)
        line([(x-1,y),(x-1,y-70+11*abs(i))],'823623')
    for t in [-.42,.09,.46,1.3]:
        x=132+39*sin(t)
        y=188+48*(1.-cos(t))+.17*(x-133)
        gem(x,y,5,8,BRONZE[4])
        dot(x,y-2,BRONZE[7])
    links((67,254),(97,206),27,14)
    links((176,207),(236,248),12,16)
    for j in range(3):
        block(136,316-j*9,40+j*4,11,39+j*3,['37333b','393540','583533'][j])
    # Thick pouring lip. Slag catches the white light from the aperture.
    for i,c in enumerate(["18101a","b87438","412423","28121e","992819","ff821f","ffca56"]):
        w=[36,34,32,28,26,23,19][i]
        poly([(136-w,281),(136,281-w*.41),(136+w,281),(136,281+w*.41)],c,None)
    poly([(126,289),(137,286),(154,287),(144,298),(139,295),(132,307),(133,294)],"821e16","22111a")
    line([(133,286),(147,288),(140,296),(137,293),(134,303)],"ff8824",3)
    line([(135,286),(145,288),(140,295)],"ffe766",2)
    for i in range(31):
        x=s.R.randint(112,164)
        y=s.R.randint(286,301)-abs(x-136)*.43
        oval(x,y,s.R.uniform(.46,2.4),s.R.choice(FIRE[:5]),1.2)
    for _ in range(37):
        x=s.R.randint(105,166)
        y=s.R.randint(295,309)-abs(x-135)*.35
        line([(x,y),(x+2,y)],s.R.choice(FIRE[2:6]))
    for x,y in [(47,285),(79,295),(194,293),(156,320),(88,272),(238,276),(264,258)]:
        ivy(x,y-9,15)
        sprout(x,y,.58)
    glow(132,247,60,'ff5912',.32)
    glow(137,282,22,'ffac29',.14)
    glow(155,102,50,'ff901c',.16)
    s.finish(4)


if __name__=="__main__":
    kiln()
