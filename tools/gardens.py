"""Bioluminescent understory and exposed geodes for the four gardens."""
from math import sin,cos,tau,pi,sqrt
import scenery as s
from scenery import (oval,tube,disc,wheel,ivy,line,dot,gem,block,poly,shift,morph,
                     curve,stone,glow,links,pipe,ink,crystal,sprout,fungus)


def earth(x,y,w):
    for i in range(24):
        u,v=s.R.uniform(-w,w),s.R.uniform(-11,1)
        oval(x+u,y+v,s.R.uniform(3,10),s.R.choice(['242536','252433','282429','24322c']),
             s.R.uniform(1,5),ink)
    for i in range(16):
        u,v=s.R.uniform(-w,w),s.R.uniform(-10,1)
        dot(x+u,y+v,s.R.choice(['385038','57474b','63424b']))
    for i in [-.84,-.53,.1,.79]:
        sprout(x+w*i,y-s.R.randint(0,7),s.R.uniform(.59,1.14))


def spill():
    s.start(169,200,'spill')
    earth(84,189,48)
    fungus(110,178,42,99,15,top=.55,tilt=.152)
    fungus(79,180,51,133,-23,top=.787,tilt=-.209)
    fungus(55,181,31,76,-21,top=.71,tilt=.15)
    fungus(110,192,19,33,-7,top=.81)
    fungus(127,187,13,35,6)
    for k in range(9):
        x=s.R.randint(35,128)
        y=s.R.randint(187,193)
        sprout(x,y,s.R.uniform(.6,.81))
    for k in range(4):
        x=s.R.randint(89,139)
        y=s.R.randint(185,196)
        fungus(x,y,6,12+k*3,3,True)
    glow(57,38,61,'ff9842',.083)
    s.finish(3)
    s.start(120,166,'kopje')
    earth(60,153,42)
    tube([(63,51),(92,138),(21,117),(56,159)],(7,18))
    side=[(63,112,37,77,-14,-.34),(56,117,42,33,19,.14),
          (59,128,26,47,-25,-.2),(59,155,25,36,25,.22),(42,151,17,29,-16,-.13)]
    for x,y,r,h,lean,tilt in side:
        fungus(x,y,r,h,lean,top=.564,tilt=tilt)
    for k in range(5):sprout(s.R.randint(25,94),s.R.randint(151,159),s.R.uniform(.6,.93))
    s.finish(3)
    s.start(106,82,'carpet')
    earth(48,72,37)
    for x,y,r,h,l in [(68,71,22,47,9),(43,75,28,47,-9),(55,74,14,24,-3),(22,74,9,13,0)]:
        fungus(x,y,r,h,l,top=.612)
    for x,y,z in [(36,76,.88),(75,75,.68),(93,70,.73)]:
        sprout(x,y,z)
    s.finish(3)


MOSS=['0f1221','23213b','24364c','2e5354','36816e','4ca17f','80d495']
BELLS=['0c1826','123448','144e5a','167e79','18a990','48eed1','a0ffe0','e6fffb']


def bells():
    def fronds(x,y,k):
        for j in range(7):
            a=s.R.uniform(-1.3,1.3)
            q=s.R.uniform(14,32)*k
            dx,dy=q*sin(a),-q*cos(a)
            points=[(x,y),(x+dx*.5,y+dy*.82),(x+dx,y+dy)]
            mid=curve(points,.55)
            poly([points[0],(mid[0]-3,mid[1]),points[-1],(mid[0]+3,mid[1])],
                 s.R.choice(MOSS[2:4]),MOSS[0])
            line([points[0],mid,points[-1]],MOSS[4])
            dot(*points[-1],MOSS[6])
    def pendant(x,y,dx,h,r):
        controls=[(x,y),(x+dx*.18,y-h*1.12),(x+dx,y-h-r),(x+dx,y-h)]
        tube(controls,(max(1.7,r*.24),1.2),MOSS)
        u,v=controls[-1]
        for j in range(3):
            a,b=curve(controls,s.R.uniform(.29,.64))
            side=(-1)**j
            poly([(a,b),(a+side*7,b-1),(a+side*10,b-6),(a+side*4,b-7)],MOSS[3],MOSS[1])
            line([(a,b),(a+side*6,b-4)],MOSS[5])
        oval(u,v+r*1.84,.93*r,'199471',r*.31,ink)
        for side in (-1,0,1):
            line([(u+side*.4*r,v+r*1.7),(u+side*.44*r,v+r*(2.5-.25*side))],BELLS[4])
            oval(u+side*.44*r,v+r*(2.5-.25*side),1.39,BELLS[6],2)
        for k in range(1,6):
            w=r*(1.-k*.126)
            pt=[(u-w*.24,v),(u-w*.69,v+r*.47),(u-w*.76,v+r*1.05),
                (u-w,v+r*(1.84-.04*k)),(u,v+r*(1.47-.08*k)),
                (u+w,v+r*(1.71-.06*k)),(u+w*.61,v+r*.84),(u+w*.48,v+r*.3)]
            poly(pt,BELLS[k],ink if k==1 else None)
        line([(u-2,v+r*.39),(u-w*.64,v+r*1.11)],BELLS[6])
        dot(u-1,v+r*.43,BELLS[7])
        glow(u,v+r,r*1.6,'14e5c4',.16)
    s.start(111,107,'bells')
    earth(57,99,38)
    for dx,h,r in [(-31,56,9),(-5,94,12),(24,75,10),(41,47,7),(-42,39,7),(-9,55,7),(14,43,6)]:
        pendant(57,98,dx,h,r)
    for i in range(5):fronds(s.R.randint(18,86),s.R.randint(93,100),s.R.uniform(.4,.96))
    s.finish(3)
    s.start(106,83,'fan')
    earth(50,74,29)
    for j in range(13):
        y=s.R.randint(68,77)
        x=s.R.randint(31,72)
        a=(x-52)*.042+s.R.uniform(-.31,.31)
        dx=32*sin(a)
        h=s.R.uniform(31,61)*cos(a)
        path=[(x,y),(x+dx*.33,y-h*.7),(x+dx,y-h)]
        tube(path,(3.,1.32),MOSS)
        u,v=path[-1]
        for k in range(3):
            if k>0:u,v=curve(path,.83-k*.14)
            w=5.1-1.11*k
            u-=6.1*k*(-1)**j
            if k!=0:line([curve(path,.77-k*.16),(u,v)],MOSS[4],2)
            oval(u,v,w,BELLS[3],1.28*w,ink)
            oval(u-.5,v-1,.64*w,BELLS[5],.88*w)
            oval(u-1,v-1,.37*w,BELLS[6],w*.4)
    for _ in range(7):fronds(s.R.randint(21,83),s.R.randint(71,79),s.R.uniform(.35,.76))
    glow(51,34,32,'20ffdb',.14)
    s.finish(3)


def geodes():
    for form,X in enumerate(['bud','geode','spinel','flint']):
        s.start(115,105,X)
        earth(58,94,37)
        palette=(s.AMETHYST if form<2 else s.AMBER)
        for i in range(17):
            x=s.R.randint(29,88)
            y=s.R.randint(78,95)
            u=s.R.randint(3,8)
            poly([(x+u,y),(x+u*.36,y-u*.74),(x-u*.43,y-u*.87),(x-u,y),(x,y+u*.63)],
                 s.R.choice(palette[:3]),ink)
            line([(x-u*.43,y-u*.87),(x+u*.36,y-u*.74),(x+u*.68,y-u*.45)],palette[3])
        data=[
            [(33,28,7),(82,46,8),(60,35,9),(50,6,14),(15,68,6),(72,32,8),(68,58,8)],
            [(14,43,9),(76,51,8),(36,19,14),(103,36,10),(81,7,17),(54,41,9),(44,67,6),(72,59,9)],
            [(34,36,9),(87,12,16),(55,5,14),(14,56,6),(76,39,13),(89,58,7),(37,60,8)],
            [(93,58,7),(59,39,12),(29,19,13),(89,34,11),(18,58,12),(62,62,7)],
        ][form]
        for i,(tx,ty,w) in enumerate(data):
            x=58+(tx-58)*.44+s.R.uniform(-4,4)
            y=84+s.R.uniform(-6,4)
            crystal(x,y,tx,ty,w,palette,-1 if i<2 else 0)
        for k in range(6):
            x=s.R.randint(33,89)
            y=s.R.randint(88,97)
            crystal(x,y,x+s.R.uniform(-8,8),y-s.R.uniform(10,21),4.3,palette,-1)
        for x,y in [(92,93),(19,93),(33,90),(72,102)]:
            sprout(x,y,s.R.uniform(.43,.88))
        glow(54,58,36,'b556f6' if form<2 else 'ff9540',.096)
        s.finish(3)


if __name__=='__main__':
    spill()
    bells()
    geodes()
