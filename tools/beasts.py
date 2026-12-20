"""Draw the three inhabitants of the Spire. Every tile is centered on its joint."""
from pathlib import Path
from math import hypot,sin,cos
from random import Random
from PIL import Image,ImageDraw

ROOT=Path(__file__).resolve().parents[1]
rng=Random(72)
S=176
atlas=Image.new("RGBA",(S*9,S*7))
ink='100e1e'
skin=[ink,'211931','392549','503557','745275','a8829b','ecc899']
plate=[ink,'1b1933','302847','474163','6b6280','9b90a3','d3c9b9']
bark=['0e101c','1e1a2a','322837','46394c','665260','907a70','c8af82']
wood=['10101b','1a1b29','273038','404543','626754','97916a','c8be84']
green=['111421','192832','2b3d39','395442','567548','8d9f51','b9c965']
violet=[ink,'2e1748','58237a','833cb0','bc61e2','f799ff','ffe3ff']
pink=['270e26','48142f','842247','e25061','ff8763','ffca67','ffefbd']
def col(c):return '#'+c if isinstance(c,str) else c
def xy(p):return tuple(round(x+S//2) for x in p)
def line(c,*pts,w=1):
    pen.line(list(map(xy,pts)),col(c),width=w,joint='curve')
def poly(c,*pts,edge=None):
    pen.polygon(list(map(xy,pts)),col(c),outline=col(edge) if edge else None)
def dot(c,x,y,r=1,h=None,edge=None):
    h=r if h==None else h
    pen.ellipse([xy((x-r,y-h)),xy((x+r,y+h))],col(c),outline=col(edge) if edge else None)
def start(k,i):
    global img,pen,slot
    slot=(i*S,k*S)
    img=Image.new("RGBA",(S,S))
    pen=ImageDraw.Draw(img)
def save():
    l,t,r,b=img.getbbox()
    assert min(l,t,S-r,S-b)>1,(slot,l,t,r,b)
    atlas.paste(img,slot)
def rock(p,x,y,w,h,lean=0):
    pts=[(x-w,y),(x-w*.54,y-h*.7),(x+lean,y-h),(x+w*.82,y-h*.42),(x+w,y+h*.34),(x+w*.18,y+h),(x-w*.74,y+h*.53)]
    poly(p[2],*pts,edge=p[0])
    a=(x-.36*w,y-.07*h);b=(x+.46*w,y+.23*h)
    poly(p[3],pts[0],pts[1],pts[2],pts[3],b,a)
    poly(p[4],pts[0],pts[1],pts[2],a)
    poly(p[1],pts[4],pts[5],pts[6],(x,y+.55*h))
    line(p[5],pts[0],pts[1],pts[2])
    line(p[0],*pts,pts[0])
    line(p[5],(x-w*.7,y-h*.12),(x-w*.46,y-h*.53),(x+lean,y-h*.78))
def gem(p,x,y,dx,dy,w):
    n=hypot(dx,dy)
    def g(s,t):return (x+s*dx+t*w*(-dy/n),y+s*dy+t*w*dx/n)
    a,b,c,d,e,f=[g(*a) for a in [(0,-.7),(.7,-1),(1,.19),(.73,1),(.03,.61),(.74,-.08)]]
    poly(p[3],a,b,c,d,e)
    poly(p[2],d,e,g(0,-.05),f)
    poly(p[4],a,b,f,g(0,-.05))
    poly(p[5],b,c,f)
    poly(p[4],c,d,f)
    line(p[0],a,b,c,d,e,a,w=2 if w>5 else 1)
    line(p[6],g(.27,-.63),g(.68,-.8),g(.94,.1))
    line(p[5],g(.16,-.16),f,g(.91,.18))
def limb(p,*nodes,grain=False):
    # Tapered cross sections. Roots use chipped ridges and splitting grain.
    def side(k):
        a=[]
        for i,(x,y,r) in enumerate(nodes):
            u,v,_=nodes[max(0,i-1)];m,n,_=nodes[min(i+1,len(nodes)-1)]
            d=hypot(m-u,n-v) or 1
            a.append((x+(v-n)*r*k/d,y+(m-u)*r*k/d))
        return a
    poly(p[1],*side(1),*side(-1)[::-1])
    for a,b,q in [(-.82,.81,2),(-.39,.86,3),(.25,.78,4),(.47,.58,5)]:
        poly(p[q],*side(a),*side(b)[::-1])
    line(p[0],*side(1));line(p[0],*side(-1))
    if grain:
        for i in range(len(nodes)-1):
            for a,c in [(-.58,p[1]),(-.39,p[3]),(.03,p[2]),(.69,p[5])]:
                x,y=side(a)[i]
                X,Y=side(a+rng.uniform(-.24,.23))[i+1]
                line(c,(x,y),((x+X)/2+rng.randint(-1,1),(y+Y)/2+rng.randint(-1,1)),(X,Y))
def claw(x,y,dx,dy,r,p=plate):
    limb(p,(x,y,r),(x+dx*.6,y+dy*.39,r*.66),(x+dx,y+dy,0))
    line('eed7bd',(x+dx*.6,y+dy*.39),(x+dx*.91,y+dy*.85))
def eye(x,y,p,size=5):
    poly(ink,(x-size-2,y-2),(x+size+2,y-5),(x+size,y+3),(x-size,y+4))
    line(p[3],(x-size,y),(x,y+1),(x+size,y-3),w=5)
    line(p[4],(x-size,y),(x,y+1),(x+size,y-3),w=3)
    line(p[6],(x-size+1,y),(x,y+1),(x+size-1,y-2))
    dot('fffdde',x,y,1,1)
def moss(x,y,r):
    for i in range(10):
        u=x+r*rng.uniform(-1,1);v=y+.4*r*rng.uniform(-1,1)
        if i%4==0:line(green[2],(u,v),(u-1,v+6),(u,v+12))
        dot(green[2],u,v,3,2);dot(green[4],u-1,v-1,2,1);dot(green[5],u-2,v-2,.6,.6)
    for i in range(4):
        u=x+rng.uniform(-r,r)
        limb(green,(u,y,2),(u+rng.uniform(-5,5),y-rng.randint(5,12),0))
def paw(x,y):
    for j in range(3):
        a=x+j*4;b=y-j%2
        dot(skin[3],a,b,4,3,ink)
        claw(a-2,b,-5,2,1.8)
def hound():
    start(0,0)
    limb(skin,(-23,-2,8),(-12,-2,18),(1,0,15),(15,0,10),(25,1,13),(32,1,5))
    for i in range(4):
        x=15-i*7
        rock(plate,x,-4,9,10+i,1)
        line(skin[1],(x-1,1),(x-2,7),(x-5,10),w=3)
        line(skin[4],(x-2,1),(x-3,6))
    for i in range(3):gem(violet,-12+i*11,-5,6,-9-i%2*4,4)
    save()
    start(0,1)
    rock(plate,1,-1,16,15,1)
    limb(skin,(4,3,7),(-8,7,9),(-22,7,5))
    poly(ink,(-25,7),(-17,11),(-4,7),(-10,14),(-21,13))
    for x in [-20,-16,-11]:
        poly('f8d7b6',(x,8),(x+2,8),(x+1,12))
    dot(ink,-22,5,4,3)
    line(plate[5],(-24,4),(-21,3))
    for j in range(3):limb(plate,(3+j*2,-8+j*4,4),(12+j*4,-14+j*6,4),(19+j*3,-19+j*7,0))
    gem(plate,-8,-7,4,-18,6)
    limb(plate,(-16,1,2),(-11,-6,5),(0,-9,4),(7,-11,0))
    eye(-8,1,pink,4)
    line(skin[5],(-4,6),(4,1),(12,2))
    save()
    start(0,2)
    limb(skin,(3,-6,6),(0,1,10),(-9,12,7),(-6,18,4))
    rock(plate,0,0,10,9);rock(skin,-8,14,6,6)
    gem(violet,3,-4,7,-11,4)
    save()
    start(0,3)
    limb(skin,(0,0,5),(11,5,4),(10,8,4),(3,17,3),(-1,18,3))
    claw(11,5,6,-6,2)
    paw(-4,17)
    save()
    start(0,4)
    rock(plate,1,-3,10,11)
    limb(skin,(0,-3,7),(-1,6,7),(6,13,4))
    gem(violet,2,-3,9,-9,4)
    save()
    start(0,5)
    limb(skin,(0,0,5),(-5,9,6),(-14,19,3))
    rock(plate,-4,5,5,6)
    paw(-18,18)
    save()
    start(0,6)
    limb(skin,(0,0,5),(12,-4,4),(19,-1,3),(29,-6,3),(32,-14,2),(30,-20,0))
    gem(violet,26,-5,9,-8,3)
    save()
    start(0,7)
    for x,y,dx,dy,w in [(-14,4,-3,-23,6),(2,0,15,-26,7),(13,3,19,-14,5),(-10,2,7,-35,8),(0,3,6,-20,6),(7,4,16,-11,5),(-16,6,5,-12,4)]:
        gem(violet,x,y,dx,dy,w)
    save()
    start(0,8)
    limb(skin,(0,0,4),(-10,5,3),(-18,2,1))
    line('f08d95',(-5,1),(-11,3),(-18,1))
    save()
def imp():
    start(1,0)
    limb(skin,(-8,-12,8),(-4,-6,14),(1,2,11),(5,11,8),(8,19,11))
    rock(skin,-1,-4,11,10)
    for j in range(4):
        line(skin[1],(-7+j*2,3+j*3),(-3+j*2,5+j*3),(5+j,1+j*3),w=2)
        line(skin[4],(-5+j*2,2+j*3),(-3+j*2,3+j*3),(5+j,j*3))
    for j in range(5):gem(plate,6+j*2,j*5-12,14-j,-9+j,4)
    gem(pink,-6,-2,3,-9,3)
    save()
    start(1,1)
    rock(skin,0,0,13,15)
    for j in range(4):
        limb(plate,(-3+j*2,-10+j*3,5),(7+j*3,-15+j*4,4),(15+j*3,-17+j*4,1))
    limb(plate,(-8,-7,5),(-9,-16,3),(-15,-22,1))
    limb(plate,(0,-7,5),(3,-20,4),(0,-26,0))
    limb(skin,(1,1,5),(13,-3,4),(19,-7,0))
    poly(ink,(-15,3),(-12,10),(-8,16),(2,7))
    poly('a63d66',(-12,8),(-8,13),(-4,9))
    for j in range(3):
        x=-12+j*3
        poly('fbe4cd',(x,6),(x+2,6),(x+1,9+j%2))
    eye(-8,0,pink)
    line(plate[5],(-13,-3),(-8,-4),(-2,-6))
    line(pink[4],(-13,10),(-10,14),(-8,14))
    save()
    start(1,2)
    limb(skin,(1,-2,7),(-4,3,8),(-12,9,6),(-15,14,4))
    rock(skin,-14,12,5,5)
    save()
    start(1,3)
    limb(skin,(0,0,5),(6,9,6),(11,12,4),(7,20,3),(3,22,4))
    claw(10,11,6,-7,3)
    paw(0,22)
    save()
    start(1,4)
    limb(skin,(0,-3,7),(3,5,7),(8,16,5),(11,17,3))
    rock(plate,0,-1,10,10)
    for j in range(3):gem(plate,-2+j*4,-3+j*3,6+j*4,-16+j*4,4)
    save()
    start(1,5)
    limb(skin,(0,0,5),(-8,5,6),(-20,8,3),(-25,10,5))
    rock(plate,-6,2,6,5)
    claw(-5,3,-3,-10,3)
    for i in range(3):
        limb(skin,(-21,10+i,2),(-29-i*2,7+i*4,2),(-36,4+i*6,1))
        claw(-35,4+i*6,-3,-6,1.6)
    claw(-23,7,-2,-7,2)
    save()
    start(1,6)
    limb(skin,(0,0,5),(12,9,4),(24,17,3),(38,16,3),(44,9,2),(42,3,1),(37,2,1))
    for i in range(3):
        gem(plate,36+i*3,11-i*4,5+i*2,-6-i*2,3)
    save()
    start(1,7)
    for j in range(3):gem(plate,-6+j*6,0,7+j*3,-19+j*3,4)
    save()
    start(1,8)
    for x in range(-26,27):
        for y in range(-26,27):
            d=hypot(x,y*1.25)
            if d<25:
                pen.point(xy((x,y)),(255,255,255,round(250*(1-d/25)**3)))
    save()
def boss():
    start(2,0)
    # Twisted trunk, ancient cambium exposed inside.
    limb(bark,(2,-22,27),(0,-11,32),(2,8,24),(3,21,19),(5,30,18),(3,40,9),grain=True)
    for i in range(-3,4):
        x=i*6
        limb(wood if i%2 else bark,(x-6,-23,6),(x+3,-2,7),(x-2,17,5),(x+8,29,4),(x+2,46+rng.randint(-3,4),0),grain=True)
    for i in range(3):
        y=i*8
        limb(wood,(-27+i*3,y-14,4),(-23,y-6,5),(-12,y,3),(-7,y-1,0),grain=True)
        limb(wood,(28-i*3,y-17,6),(20,y-8,5),(11,y,3),(1,y+1,0),grain=True)
    rock(violet,-4,4,8,15,2)
    gem(violet,-7,14,4,-21,5)
    line('ffccf8',(-4,-2),(-5,5),(-8,9),w=2)
    for j in range(3):
        line(violet[4],(-5,8),(-7+j*3,15),(-4+j*4,20),(-8+j*4,29))
    for j in range(4):gem(wood,12+j*4,9-j*8,18-j*5,-17+j*2,4)
    moss(11,25,6)
    save()
    start(2,1)
    # Deep hollows behind the broken face plates.
    poly(ink,(-19,-16),(7,-23),(20,-6),(11,11),(-6,25),(-17,11),(-23,-4))
    rock(bark,-3,-9,21,17)
    for i in range(-3,4):
        u=i*5
        limb(bark,(u,-8,4),(u-4,9,3),(u-8,19+rng.randint(-3,6),0),grain=True)
    for i in range(3):
        limb(wood,(8+i*4,-18+i*5,5),(12+i*4,-3+i*5,5),(4+i*4,6+i*5,4),(-1+i*3,17+i*3,0),grain=True)
    poly(ink,(-23,-5),(-16,0),(-9,-2),(-5,1),(10,-7),(4,7),(-10,14),(-19,9))
    eye(-17,2,violet,3);eye(-4,3,violet,6)
    limb(wood,(-9,-12,4),(-12,1,3),(-15,8,2),(-11,11,0),grain=True)
    limb(wood,(-8,-3,3),(-3,-8,6),(6,-10,5),(14,-19,0),grain=True)
    limb(wood,(-12,-4,3),(-21,-7,3),(-26,-13,0))
    line(violet[4],(-16,11),(-11,14),(-2,10))
    line("c3afa2",(-18,-5),(-12,-2))
    line("c3afa2",(-8,-2),(-2,-5),(2,-5))
    for i in range(4):
        x=i*4-15
        limb(bark,(x,13,2),(x-2,16+i%2,1),(x-3,23-i,0))
    gem(violet,-10,-6,2,-13,4)
    save()
    start(2,2)
    limb(wood,(0,-6,11),(-10,8,13),(-13,15,10),(-13,22,6),grain=True)
    for i in range(-1,2):
        limb(bark,(i*6,-3,5),(i*6-6,8,4),(i*5-17,16,2),(i*4-10,23,0),grain=True)
    rock(wood,-15,17,8,7)
    moss(-11,8,7)
    save()
    start(2,3)
    limb(bark,(0,-6,7),(0,3,10),(-1,14,10),(-4,18,14),(-8,21,9),grain=True)
    for j in range(5):
        x=j*4-9
        limb(wood,(x,1,4),(x-2,9,4),(x-8,17,4),(x-17+j*2,20+j%3,2),(x-18+j*2,22,0),grain=True)
    for j in range(3):
        x=j*5+1
        limb(bark,(x,6,3),(x,16,3),(x+6,21,2),(x+8,23,0),grain=True)
    moss(5,6,6)
    save()
    start(2,4)
    limb(bark,(-2,-5,13),(3,0,15),(13,14,12),(17,28,8),grain=True)
    for i in range(-2,3):
        x=i*5
        limb(wood,(x,-3,4),(x+2,9,5),(x+12,16,4),(x+15,31,0),grain=True)
    for i in range(4):
        limb(wood,(2+i*4,4+i*2,4),(15+i*3,-8+i*3,3),(21+i*4,-19+i*3,0),grain=True)
    rock(wood,1,-1,14,11)
    moss(1,-8,13);moss(14,1,9)
    save()
    start(2,5)
    limb(wood,(0,-7,10),(0,3,13),(-1,15,14),(-9,33,12),(-16,40,9),grain=True)
    for i in range(-2,3):
        x=i*5
        limb(bark if i%2 else wood,(x,1,4),(x+1,14,4),(x-6,24,5),(x-7,35,3),(x-15,44,0),grain=True)
    for j in range(3):
        limb(wood,(5,26-j*6,5),(17,24-j*6,3),(19+j*3,15-j*6,1),(25+j*3,10-j*7,0),grain=True)
    for j in range(4):
        x=j*6-24
        limb(wood,(x+4,34,4),(x-6,41+j*2,4),(x-9,48+j*2,3),(x-7,54+j*2,2),(x-3,57+j*2,0),grain=True)
        line('baa784',(x-9,48+j*2),(x-8,52+j*2),(x-4,56+j*2))
    limb(wood,(-22,29,5),(-34,30,3),(-39,38,2),(-35,40,0))
    moss(-3,7,10)
    moss(10,11,6)
    gem(violet,-9,29,7,-17,4)
    save()
    start(2,6)
    # The far crown.
    limb(wood,(3,6,8),(-7,-12,7),(-10,-27,4),(-22,-34,3),(-26,-49,2),(-21,-57,0),grain=True)
    limb(wood,(-11,-22,4),(-23,-28,3),(-34,-26,2),(-44,-36,0),grain=True)
    limb(wood,(-23,-33,2),(-36,-44,2),(-47,-43,0))
    limb(wood,(-8,-17,3),(-2,-29,2),(-6,-43,0))
    limb(wood,(-12,-24,2),(-17,-44,1),(-13,-49,0))
    moss(-21,-27,6)
    save()
    start(2,7)
    limb(wood,(-5,3,10),(3,-6,9),(7,-24,6),(20,-31,5),(22,-44,4),(16,-57,2),(23,-66,0),grain=True)
    limb(wood,(9,-21,6),(19,-24,5),(32,-20,3),(42,-27,2),(51,-26,0),grain=True)
    limb(wood,(21,-42,4),(31,-45,2),(37,-58,0),grain=True)
    limb(wood,(34,-23,2),(38,-37,2),(43,-40,0))
    limb(wood,(6,-17,4),(0,-28,3),(4,-41,2),(0,-50,0),grain=True)
    limb(wood,(-4,-4,5),(-9,-16,3),(-9,-27,1),(-15,-35,0))
    limb(wood,(9,-7,4),(29,-12,3),(36,-9,0),grain=True)
    moss(17,-26,10);moss(6,-6,12);moss(25,-12,7)
    gem(violet,4,-8,7,-24,5)
    save()
    start(2,8)
    for x in range(-20,25,7):
        gem(green,x,4,round(x*.8),-rng.randint(12,21),5)
    moss(0,0,18)
    save()

def regalia():
    """The guardians share joints, with separate masks, antlers, armor and weapons."""
    gold=[ink,'33202a','643634','8b4d2c','cd843b','f9c764','fff3bb']
    sea=[ink,'151f35','1b3648','2d6671','44aeab','91efe0','e6ffec']
    steel=[ink,'171329','262747','443855','756074','b79588','ffe5b6']
    for k,jewel in enumerate([violet,gold,sea,pink],3):
        gilt=gold if k in [4,6] else plate
        def wheel(x,y,r):
            for a,c in [(1,ink),(.92,gilt[4]),(.8,gilt[1]),(.67,steel[4]),(.57,ink),(.46,jewel[3]),(.22,jewel[6])]:
                dot(c,x,y,r*a*.88,r*a)
            for i in range(10):
                u=i*.628
                dot(gilt[6],x+cos(u)*r*.75,y+sin(u)*r*.84,.51)
        for j in range(9):
            start(k,j)
            if j not in [1,6,7,8]:
                img.paste(atlas.crop((j*S,S*2,(j+1)*S,S*3)))
            if j==0:
                for i in range(3,-1,-1):
                    y=-9+9*i
                    poly(steel[2],(-26+i*2,y-9),(-10,y-4),(28-i*2,y-10),(15,y+4),(-6,y+14),(-21,y+6),edge=ink)
                    for shade,d in [(1,2),(4,1),(6,0)]:
                        line(gilt[shade],(-25+i*2,y-8+d),(-8,y+7+d),(26-i*2,y-8+d))
                wheel(-7,-1,14)
            if j==1:
                rock(steel,-1,0,23,24,1)
                for side in (-1,1):
                    limb(gilt,(-5+17*side,-6,4),(-5+19*side,-10,5),(-5+22*side,-21,3),(-5+21*side,-27,0))
                    poly(steel[3],(-6,-19),(-6+17*side,-14),(-6+21*side,-1),(-6+13*side,13),(-6+side*6,22),(-6,13),edge=ink)
                    poly(ink,(-6,2),(-6+side*17,-7),(-6+side*13,5),(-6+side*5,12))
                    line(gilt[5],(-6,0),(-6+side*14,-6),(-6+side*20,-8))
                    line(jewel[4],(-6+3*side,4),(-6+side*13,-2),w=3)
                    line(jewel[6],(-6+4*side,4),(-6+side*11,0))
                    line(ink,(-6+side*12,6),(-6+side*7,19))
                    line(gilt[4],(-6+side*14,4),(-6+side*8,18))
                gem(gilt,-6,0,-1,24,4)
                gem(jewel,-6,-2,1,-17,6)
                wheel(12,1,7)
            if j in [2,3]:
                if k==6:
                    x=-10 if j==2 else 1
                    rock(steel,x,5,12,12)
                    wheel(x,5,7)
            if j==4:
                for i in (0,1,2):
                    gem(jewel,4+6*i,-2+5*i,-1+9*i,-26+i*5,6)
                rock(steel,4,0,18,16)
                wheel(4,1,11)
            if j==5:
                for i in range(3):
                    rock(steel,-i*3,2+i*9,13,9)
                    line(gilt[5],(-12-i*3,i*9+2),(-1-i*3,i*9+9),(11-i*3,i*9+3))
                gem(jewel,-11,28,8,-24,5)
                for i in range(3):
                    claw(-25+6*i,45+2*i,-5,14,4,gilt)
            if j in [6,7]:
                s=-1 if j==6 else 1
                if k==3:
                    for m in (-1,0,1):
                        limb(wood,(0,1,7),(s*16,-15,4),(s*(25+m*10),-30,4),(s*(21+m*14),-49,1),(s*(26+m*13),-54,0))
                        for y in range(2):
                            gem(violet,s*(17+7*m),-20-y*8,s*(m*9+6),-10,4)
                elif k==4:
                    for i in range(4):
                        gem(gold,s*7,-4,s*(3+11*i),-53+i*10,8)
                elif k==5:
                    for i in range(4):
                        gem(plate,s*(11+i*6),-5-i*2,-s*12,-21-i*4,5)
                        gem(sea,s*11,-2,s*(9+6*i),-16-i*11,5)
                else:
                    for u,c in [(20,ink),(15,gold[4]),(13,ink),(9,steel[3]),(3,gold[5])]:
                        line(c,(s*3,-1),(s*17,-10),(s*28,-31),(s*27,-46),(s*21,-54),w=u)
                    for i in range(4):
                        gem(gold,s*26,-16-i*8,s*(20-4*i),-11,4)
                    wheel(s*24,-22,9)
                    gem(pink,s*21,-44,-s*7,-19,7)
                    gem(gold,s*11,-9,-s*6,-31,5)
            if j==8:
                for i in [-2,2,-1,1,0]:
                    x=i*7
                    gem(gilt,x,4,i*6,-27+5*abs(i),6)
                    gem(jewel,x,-4,i*4,-12+4*abs(i),3)
            save()

if __name__=="__main__":
    hound()
    imp()
    boss()
    regalia()
    atlas.save(ROOT/"art/beasts.png",optimize=True)
