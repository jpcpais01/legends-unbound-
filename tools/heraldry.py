"""Standards of the Spire. The hooked stave and free cloth are separate
paintings. The silver swallow on the old pennon survives in the crown arms.
"""
from math import sin, cos, pi
from pathlib import Path
from PIL import Image
import numpy as np
import scenery as s
from scenery import gem, oval, poly, line, dot, mix, curve
from metalwork import GOLD, IRONWOOD, shaft, ring, clasp
from sanctum import STORM, SEA, GLASS, IRON

ART=Path(__file__).resolve().parents[1]/'art'
GILT='100d1c 2f1520 713429 955035 bd7b3b db994c f2c065 ffde90 fff9be'.split()
SILVER='121126 281536 5b394e 754d53 91707a b39789 cfbab4 ede4cf fdfff4'.split()
ROSE='150e24 301027 51132e 721431 982338 c83345 ee4c4a f97861'.split()
INK='0b0c1a 171028 291442 391949 562244 753349 a04e50 d07062'.split()


def stave():
    s.start(168,334,'bandstand')
    # Octagonal plinth with a tapered, channelled column and silver returns.
    for y,r,t,k in [(301,42,10,2),(293,39,8,3),(288,35,5,4),(278,34,10,3)]:
        ring(84,y,r,t,k)
    ring(84,276,36,3,4,GOLD)
    ring(84,269,32,7,2)
    ring(84,265,34,4,3,GOLD)
    shaft(84,265,27,153,IRONWOOD,GOLD,STORM)
    for y,r,d,k in [(119,30,7,2),(112,32,5,3),
                     (107,33,7,3),(100,35,6,2),(94,34,4,3),(90,33,7,2)]:
        ring(84,y,r,d,k,IRONWOOD if k==2 else GOLD)
    for sign in (-1,1):
        for i in range(3):
            x=84+sign*(25-i*4)
            gem(x,271,4,9-i,GOLD[4],GOLD[1])
            line([(x,265),(x,271),(x+2,272)],GOLD[6])
    clasp(84,270,6,9,GLASS)
    # A small reliquary with a crown of chased leaves.
    for y,r,t,k in [(84,28,8,2),(76,27,4,4),(72,28,4,2)]:ring(84,y,r,t,k)
    for sign in (-1,1):
        def p(*seq):return [(84+sign*u,v) for u,v in seq]
        poly(p((0,67),(11,73),(29,58),(23,33),(18,50),(5,30)),IRON[2],IRON[0])
        for i in range(3):
            a=13+6*i
            b=65-9*i
            poly(p((i*4,72+i),(a,b),(a+2,b-15),(a+5,b+9),(9,81)),
                 GOLD[3],IRON[0])
            line(p((5,76),(a+1,b+3),(a+2,b-14)),GOLD[6])
            line(p((9,79),(a+4,b+7),(a+2,b-7)),GOLD[5])
        line(p((11,68),(23,78),(35,80),(32,76)),GOLD[2],4)
        line(p((11,67),(23,77),(35,79),(32,75)),GOLD[5])
    gem(84,38,7,34,GOLD[3],IRON[0])
    line([(84,6),(84,38)],GOLD[6])
    gem(84,23,3,6,GOLD[7],None)
    clasp(84,54,10,20,GLASS)
    gem(84,78,6,11,GOLD[4])
    line([(84,71),(85,78),(84,85)],GOLD[7])
    for sign in (-1,1):
        # The weight of the crossbar rests on two forged return arms.
        def p(u,v):return 84+u*sign,v-.18*u*sign
        arm=[p(19,142),p(32,140),p(23,110),p(55,105)]
        for t,k in [(9,0),(7,3),(4,5),(2,2)]:
            line([curve(arm,i/18) for i in range(19)],GOLD[k],t)
        x,y=p(49,113)
        oval(x,y,6,IRONWOOD[3],7,GOLD[0])
        oval(x,y-1,4,None,4,GOLD[6])
        dot(x,y,GOLD[5])
        line([p(49,122),p(50,148)],GOLD[2],3)
        line([p(49,122),p(50,148)],GOLD[5])
        for i in range(4):dot(*p(49,124+i*5),GOLD[7])
        clasp(*p(50,153),3,6,STORM)
    # Ring centres at y = 104 - .18 (x-84), shared by the runtime mesh.
    for dy,k,w in [(0,0,9),(0,3,7),(-1,5,3),(-2,6,1),(2,1,1)]:
        line([(14,116.6+dy),(154,91.4+dy)],GOLD[k],w)
    for sign in (-1,1):
        for t in (52,55,61):
            x,y=84+sign*t,104-sign*.18*t
            oval(x,y,3,IRONWOOD[3],7,IRONWOOD[0])
            line([(x-1,y-5),(x+1,y+4)],GOLD[5])
        x,y=84+sign*69,104-sign*.18*69
        gem(x,y,12,8,GOLD[3])
        line([(x-10,y),(x,y-6),(x+11,y)],GOLD[6])
        gem(x,y,5,4,GOLD[5])
        gem(x,y,3,2,GOLD[7],None)
    s.ivy(57,252,31)
    s.sprout(66,299,.9)
    s.sprout(106,293,.7)
    s.finish(1)


def feather(pal,base,shoulder,tip,ridge,lit=1):
    """Fold a metal thread over the shaft of a single feather."""
    poly([base,shoulder,tip,ridge],pal[3+lit],pal[0])
    mid=curve([shoulder,tip],.61)
    q=curve([base,tip],.72)
    poly([base,shoulder,mid,q],pal[5+lit],None)
    line([base,q,tip],pal[7])
    line([tip,ridge],pal[5])
    dot(*mid,pal[8])


def emblem(torn):
    x=48
    pal=SILVER if torn else GILT
    # Needlework, following the shape of the winged helmet.
    for sign in (-1,1):
        def p(a,b):return x+sign*a,b
        def seq(*xy):return [p(*pt) for pt in xy]
        line(seq((0,20),(16,44),(23,51),(33,49)),pal[3])
        line(seq((0,24),(12,44),(22,55),(34,54)),pal[4])
        line(seq((31,81),(25,105),(3,126)),pal[3])
        for a,b,r,h in [(13,48,1.3,3.),(23,41,2.,5.),(18,34,1.,2.),(13,110,1.5,4.)]:
            gem(*p(a,b),r,h,pal[6],None)
        poly(seq((1,95),(7,69),(21,63),(32,55),(29,87),(8,100)),pal[2],pal[1])
        for i in range(4):
            q=14-3*i
            z=67+7*i
            feather(pal,p(q-6,z+12),p(q,z-1),
                    p(31-i*1.6,z-18+i*5),p(q+7,z+5),1-i%2)
        feather(pal,p(0,115),p(11,97),p(26,91),p(14,106),0)
        if torn:
            line(seq((1,106),(9,117),(10,137)),pal[6])
            line(seq((1,110),(6,119),(9,126)),pal[3])
        else:
            line(seq((2,108),(0,118),(8,126),(3,140)),pal[5])
        gem(*p(22,99),1.2,3,pal[6],None)
    # An opening in the crown on one, an ice-blue drop on the other.
    if not torn:
        for i in range(-2,3):
            y=44+abs(i)*5
            gem(48+i*4,y,2,12-abs(i),GILT[5],GILT[1])
            dot(47+i*4,y-8,GILT[8])
        oval(48,58,8,GILT[3],3,GILT[1])
        line([(41,57),(48,59),(55,57)],GILT[7])
        gem(48,49,3,10,GILT[7],None)
    clasp(48,81 if not torn else 79,8,20,GLASS if not torn else SEA)
    gem(48,89,3,12,pal[5],pal[1])
    gem(48,87,1,7,pal[8],None)
    for t,r in [(102,1.),(107,1.8),(114,1.)]:
        gem(48,t,r,2,pal[6],None)



def hem(u,torn):
    if not torn:
        return 138+39*(1-abs(u))**1.15
    # Raised fork, one long tongue and several short needles of silk.
    depth=177-49*(1.-abs(u))**1.95
    for base,r,loss in [(-.97,.11,16),(-.74,.08,7),(-.61,.09,14),
                        (-.47,.038,8),(-.33,.16,8),(.24,.02,6),(.48,.12,19),
                        (.8,.076,15),(.89,.071,27),(.98,.064,31)]:
        depth-=max(0.,1.-abs((u-base)/r))*loss
    return depth+2.*sin(u*51.)+sin(u*30.)


def silk(torn):
    # Stitches and devices are drawn flat. Ink darkens on troughs of the
    # weave, then the banner is hung at the angle of the real crossbar.
    k='wingsilk' if torn else 'regalia'
    s.start(96,198,k)
    shade=INK if torn else ROSE
    for i in range(-40,41):
        x=i+48
        y=round(hem(i/40.,torn))
        t=abs(i)
        c=mix(shade[3],shade[4],.54+.34*cos(i*pi/40.))
        if t==40:c=GILT[0]
        if t in (39,35):c=GILT[6]
        if t in (38,34):c=GILT[4]
        if t in (32,36):c=GILT[2]
        line([(x,13),(x,y)],c)
        v=round(174.-47*(1-abs(i/40.))**1.7 if torn else y-4)
        line([(x,y-1),(x,y)],shade[2])
        for d,j in [(-9,3),(-8,2),(-7,4),(-4,6),(-3,4),(-2,3),(1,5),(2,6)]:
            if v+d<y:dot(x,v+d,GILT[j])
        for j in range(3):
            t=round(19+j*3+.053*(i%20-10)**2)
            line([(x,t),(x,t+1)],GILT[[4,2,5][j]])
    for dx in (-38,38):
        x=48+dx
        for y in range(33,130,13):
            gem(x+(-1 if dx>0 else 1),y,1.5,3,GILT[6],GILT[2])
            dot(x,y,GILT[7])
    for dx in (-30,-15,0,15,30):
        x=48+dx
        gem(x,20,3,7,GILT[3],GILT[0])
        dot(x,17,GILT[7])
    if not torn:
        for i in (-1,1):
            line([(48,139),(48+19*i,116),(48+24*i,119),(48+20*i,124)],GILT[4])
            line([(48,159),(48+24*i,132),(48+24*i,128)],GILT[4])
            line([(48,155),(48+19*i,132)],GILT[3])
            gem(48+26*i,121,2,6,GILT[5],None)
        clasp(48,142,4,8,GLASS)
        line([(48,172),(48,192)],GILT[2],4)
        line([(48,175),(48,192)],GILT[5],2)
        gem(48,180,4,6,GILT[5])
        for j in range(-3,4):
            line([(48,184),(48+j,194-abs(j))],GILT[3+j%3])
    else:
        for sign in (-1,1):
            x=48+sign*24
            line([(x+7*sign,106),(x+6*sign,118),(x-4*sign,132)],SILVER[4])
            gem(x,119,2,6,GILT[5],None)
            gem(x,119,1,3,GILT[7],None)
            dot(x,130,GILT[6])
    emblem(torn)
    # The upper row starts directly over the supporting staff.
    for i in range(5):
        x=12+i*18
        for j in [-1,1]:
            line([(x+j*2,8),(x+3*j,12),(x+3*j,17),(x,21)],GILT[1],3)
            line([(x+j*2,8),(x+2*j,10),(x+2*j,14),(x,19)],GILT[5+j])
            dot(x,8,GILT[6])
        line([(x-2,8),(x+2,8)],GILT[0])
        gem(x,18,3,3,GILT[5])
        dot(x-1,18,GILT[7])
    # Quilted lighting flows over the emblems too.
    data=np.asarray(s.im).copy()
    y,x=np.indices(data.shape[:2])
    t=(x-12)*.349+np.sin(.18+x*.03+y*.051)*y*.0027
    z=.84+.211*np.sin(t)+.071*np.sin(2*t-.07)+.066*np.sin(t*.49)
    if torn:z*=.95+.1*np.sin(.052*y)
    shadows=1.-.41*np.exp(-((y-14)*.23)**2)
    gain=z*shadows
    dye=data[:,:,:3]*gain[:,:,None]
    edge=.12*np.sin(t-.36)**10*(.41+.38*np.sin(y*.62))
    dye+=np.array([101,52,82])*edge[:,:,None]
    data[:,:,:3]=np.uint8(np.clip(dye,0,255))
    s.im=Image.fromarray(data)
    s.finish(1)
    # A resting composite supplies the chart, ground shadow and field guide.
    model=Image.open(ART/'decor_bandstand.png').convert('RGBA')
    cloth=Image.open(ART/('decor_'+k+'.png')).convert('RGBA')
    warped=cloth.transform(model.size,Image.Transform.AFFINE,
                            (1,0,-36,.18,1,-96-84*.18),Image.Resampling.NEAREST)
    model.alpha_composite(warped)
    model.save(ART/('decor_battleflag.png' if torn else 'decor_standard.png'),optimize=True)


def standards():
    stave()
    silk(False)
    silk(True)


if __name__=='__main__':
    standards()
