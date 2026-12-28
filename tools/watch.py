"""Raised steel for the royal watch and the Hollow King.

All fittings are constructed around the same 23 joints used by watch.gd.
The regent's sun, the grip under the shield, the reverse of the blade and
the inner face of the mantle remain visible as the character turns.
"""
from pathlib import Path
from math import sin,cos,tau,pi
import numpy as np
from goldsmith import (Model, INK, UNDER, KID, BRONZE, GILT, DAMASK, PLATE, LINING,
    VELVET, GLASS, GEM, FROST, IRON, VIOLET, AZURE, SKY, OPAL, NIGHT, COPPER,
    MOON, BLUE, FLAME, LIGHT,
    ellipse, unit, along, store)
from raiment import hoop, stone, cord, plume
from blades import forge, bezel


def thorn(m,mat,p,tip,radius,light=.0,bend=(0,0,0),slim=.77):
    # A hammered leaf, with a central crease and an off-axis tip.
    p,q=np.asarray(p,float),np.asarray(tip,float)
    mid=.72*p+.28*q+np.array(bend)
    a,b=along(p,q)
    a*=radius
    b*=radius*slim
    xy=lambda c,r:ellipse(c,a*r,b*r,4)
    m.shell(mat,[xy(p,.67),xy(mid,1.)],light,caps=False,smooth=False)
    m.fan(mat,xy(mid,1.),light+.043,q)


def wheel(m,k,p,axis,r,span,h,w,n=12,light=.0):
    a=unit(np.array(axis))
    side,up=along((0,0,0),a)
    m.shell(k,[ellipse(p+a*d,side*(r+v),up*(span+v),n)
        for d,v in [(-h,-w),(-h,w),(h,w),(h,-w),(-h,-w)]],light,smooth=True)


def steel_grip(m,r,begin,end,metal):
    m.layer=1
    m.lathe([metal,KID,BRONZE,KID,metal],[(begin-1,r+.2),(begin,r+.71),(begin+1,r),
        (end-2,r),(end-1,r+.62),(end,r+.43)],n=9)
    # A genuine helix. The two sides of the wrap meet on the far edge.
    n=int((end-begin)/5*7)
    a=np.linspace(0.,(end-begin)/5*tau,n)
    path=[(begin+5*u/tau,(r+.15)*cos(u),(r+.15)*sin(u)) for u in a]
    cord(m,metal,path,.655,.105,4)


def greatsword(m):
    m.bone=0
    steel_grip(m,3.54,-21.,22.,BRONZE)
    m.lathe([INK,OPAL,COPPER,OPAL],[( -36,.28),(-28,6.9),(-24,5.3),(-22,3.4),(-20,4.2)],n=6,smooth=False)
    for sign in (-1,1):
        bezel(m,(-28,0),5.65,4.56,2.4,6.62,SKY,OPAL,sign)
    m.layer=3
    for side in (-1,1):
        for plane in (-1,1):
            cord(m,OPAL,[(24.6,6*side,plane*5.7),(25,12*side,plane*4.),
                        (25,23*side,plane*4.32),(33.,31*side,plane*3.18),
                        (42.,32*side,plane*1.83)],.93,.229,n=4)
        arc=[(25,side*y,z) for y,z in [(0,0),(11,.16),(23,.5)]]
        arc.extend([(33.,31*side,.0),(43.,32*side,.0),(47.,29*side,.0)])
        m.tube([COPPER,OPAL,OPAL,COPPER,OPAL],arc,[7,4.8,5.3,3.4,2.,.28],
               [5.4,4.,4.,3.2,1.8,.21],n=7,light=.059,smooth=False)
        thorn(m,OPAL,(29,9*side,.0),(53,18.6*side,.0),4.8,.085,(0,1.85*side,0))
        for sign in (-1,1):
            bezel(m,(25,22*side),6.21,5.04,1.,4.7,SKY,OPAL,sign)
    for sign in (-1,1):
        bezel(m,(25,0),15.3,11.4,1.13,6.6,NIGHT,OPAL,sign,6)
        bezel(m,(25,0),11.3,6.52,5.1,8.5,SKY,OPAL,sign)
    # Two cutting edges. Five individual red glass sockets on the outer
    # face, a star and one continuous thread on the reverse fuller.
    profile=[(0,.053),(.054,.153),(.209,.728),(.29,.85),(.36,.79),
             (.5,.61),(.64,.79),(.71,.85),(.815,.712),(.952,.16),(1.,.04)]
    at,line=forge(m,[(24,-11,11,3.43),(38,-12.1,12.1,4.2),(46,-14.5,14.5,4.06),
                    (52,-10.7,10.7,3.9),(109,-9.6,9.6,3.33),(124,-5,5,2.15),
                    (136,-.13,.13,.18)],profile,
                    [(FROST,.27),(MOON,.14),IRON,AZURE,NIGHT,NIGHT,
                     VIOLET,(IRON,.085),(SKY,.13),(FROST,.34)],IRON)
    for j in range(5):bezel(m,(50.+13.86*j,0),7.3,3.15,1.79,3.51,SKY,AZURE,1)
    line(SKY,[(36,.5),(60,.5),(66,.31),(71,.5),(127,.5)],.74,-1,.21)
    line(OPAL,[(50,.64),(57,.66),(66,.76),(72,.61),(82,.60)],.6,-1,.11)
    bezel(m,(65,0),9.2,4.4,2.68,4.6,SKY,OPAL,-1)


def spear(m):
    m.bone=0
    m.layer=1
    m.lathe([OPAL,KID,COPPER,KID,COPPER],[
        (-48,.11),(-39,5.56),(-36,3.48),(-35,3.24),(69,3.06),(77,4.82)],n=9)
    steel_grip(m,3.43,-12.,16.,IRON)
    for x in (-34,-29,20,52,61,67):
        m.lathe([IRON,MOON,IRON],[(x-2.,3.2),(x-1.1,4.52),(x+1,4.53),(x+2.22,3.2)],n=7)
    cord(m,OPAL,[(-35,3.124,.0),(68,3.124,.0)],.624,.20,4)
    cord(m,OPAL,[(-35,-3.124,.0),(68,-3.124,.0)],.624,.20,4)
    m.layer=3
    for s in (-1,1):
        m.tube([COPPER,OPAL,OPAL],[(69.,.0,.0),(73.,8.42*s,.0),
            (81.,12.45*s,.0),(89.1,12.86*s,.0)],[4.4,3.48,2.92,.17],n=5,light=.083,smooth=False)
        bezel(m,(73.,.0),9.12,6.8,1.,5.73,SKY,OPAL,s)
    forge(m,[(74.,-4.9,4.9,3.6),(88.,-10.4,10.4,4.8),
             (113.,-4.6,4.6,2.73),(126.,-.16,.16,.217)],
             [(0.,.04),(.092,.21),(.39,.92),(.5,1.14),(.61,.92),(.92,.13),(1.,.04)],
             [(FROST,.28),IRON,(SKY,.16),BLUE,(MOON,.13),(FROST,.24)],MOON)
    for side in [-1,1]:
        thorn(m,SKY,(79,.0,2.66*side),(111,.0,3.18*side),3.22,.19,(0,0,1.*side))


def buckler(m):
    # A dished, eight-lobed star. Palm circles a real grip along +Z
    # behind the boss. The matte back has leather bindings and rivets.
    m.bone=1
    m.layer=11
    count=32
    a=np.arange(count)*tau/count
    def rim(x,r):
        fluke=1.+.139*np.abs(np.sin(a))**7+.073*np.abs(np.cos(a))**9
        return np.stack([np.full_like(a,x),35*r*np.cos(a)*fluke,37*r*np.sin(a)*fluke],axis=-1)
    # A thin raised lip carries a gilt trace through each boss.
    m.shell([UNDER,GILT,UNDER],[rim(5.1,.97),rim(6.6,.962),rim(6.22,.91),rim(4.4,.899)],.087)
    m.shell([UNDER,FLAME,BRONZE],[rim(3.9,.867),rim(6.64,.868),rim(6.93,.829),rim(5.1,.806)],.158)
    cells=[rim(-2.,.11),rim(-3.1,.69),rim(-4.81,.86),rim(-6.,.94),rim(-4.4,1.),
           rim(2.4,1.),rim(4.64,.94),rim(5.1,.82),rim(10.21,.66),rim(13.1,.18)]
    m.shell([UNDER,PLATE,UNDER,GILT,PLATE,GILT,GILT,UNDER,PLATE],cells,.034,caps=True)
    for j in range(8):
        s,t=cos(j*pi/4),sin(j*pi/4)
        scale=1.+.139*abs(t)**7+.073*abs(s)**9
        for d in (-1,1):
            pos=(4*d,32.*s*scale,35.*t*scale)
            m.oval(FLAME,pos,(4.,3.,3.),.19,n=5,sides=3)
        p=np.array((0,35.*s,37.*t))*scale
        q=np.array((0,-t,s))
        w=2.64 if j%2 else 7.79
        trail=np.array([p*r+np.array([x,.0,.0]) for x,r in [(13.,.11),(14.,.47),(10.,.79),(5.,.97)]])
        half=[w*.65,w,.34*w,.02]
        plume(m,FLAME if j%2 else GLASS,[[v-q*d,v+[3.,0,0],v+q*d] for v,d in zip(trail,half)],.09)
        if j%2==0:
            for d in [-1.,1.]:
                cord(m,GILT,trail+q*(np.array(half)*d)[:,None],1.26,.08)
            cord(m,UNDER,[(-3,4*s,4*t),(-6,19.*s,19.*t),(-6.,30.*s,32.*t)],1.86,.13)
    m.layer=10
    m.lathe([UNDER,GILT,UNDER,FLAME],[(12.,13.2,15.),(16.9,14.4,16.7),(18.,14.1,16.4),
           (18.,12.5,15.),(19.,11.1,13.2)],n=8,smooth=False)
    stone(m,(19.3,0,0),(1,0,0),13.,10.9,GEM,GILT,height=4.)
    m.layer=11
    path=[(-3.3,0,-18.),(-13.,0,-14.),(-13.,0,14.),(-3.3,0,18.)]
    m.tube([BRONZE,KID,BRONZE],path,[4.,3.4,3.4,4.],n=7)
    for s in [-1,1]:
        m.tube([BRONZE,KID,BRONZE],[(-3.,-17*s,-13.),(-6.,-17*s,.0),
              (-5.,-17*s,11.),(-3.,-17*s,16.)],3.7,2.31,n=5)



def visor(m,king):
    m.bone=4
    m.layer=6
    m.shell([UNDER,PLATE,PLATE,GILT,PLATE,PLATE],[
        hoop(-19,10.,11.),hoop(-12,14,14),hoop(3,14,16),hoop(13,14,15),
        hoop(14,13.4,14),hoop(20,8,10),hoop(21.,2,4)],caps=True)
    for s in (-1,1):
        # The cheek wing roots in a bevel that continues round the occiput.
        n=np.array([.56,s*.83,0])
        verts=[(6.,13*s,10.),(13.,10.*s,8.),(13.,11.*s,-6.),
               (9.,11.*s,-17.),(-3.,17*s,-12.),(-9.,15.*s,10.)]
        m.fan(PLATE,verts,.064,(4,18*s,3))
        cord(m,GILT,verts[1:4],1.29,.21)
        for i in [0,1]:
            thorn(m,GILT if king else PLATE,(1,15*s,0-i*5),(-22,19*s,-7-i*8),4.3,.048)
        m.oval(UNDER,(2.,16*s,4.),(5.78,1.8,6.45),n=7,sides=3)
        stone(m,(2.,17.6*s,4.),(0,s,0),6.,5.,GLASS)
        throat=[(19,.0,1.2),(15.,8.7*s,3.1),(11.,13.*s,5.6)]
        m.fan(INK,[(18,.0,-3.),(12.,12.*s,.0),(11.,13.*s,11.),
                   (17.,7.*s,13.),(19,.0,8.)],-.14,(16.1,8.6*s,5.3))
        # One sloping eye slit with a bright core. No glowing eye on the back.
        m.tube(GEM,[(18.,s*1.39,3.),(17.2,s*6.37,4.6),(12.3,s*12.23,7.77)],
              [.27,2.1,.2],n=5,light=.312)
        cord(m,LIGHT,[(18.,s*3,3.46),(17.96,s*6.57,4.86),(14.6,s*10.,6.4)],.66,.47)
        m.tube([GILT,GILT,GILT,PLATE],[(19.7,.0,8.),(16.9,8.4*s,10.44),
            (10.3,14.7*s,14.),(1,19.5*s,18.),(-8,20.5*s,25.)],[2.25,2.8,3.57,2.65,.21],
            n=5,light=.118,smooth=False)
        if king:
            m.fan(INK,[(19,.0,1.),(15.,10.*s,4.),(11.,13.*s,-5.),
                  (11.,6.*s,-14.),(12.,0,-20.)],-.3)
            thorn(m,GILT,(12.,12.*s,3.),(11.,7.*s,-19.),3.8,.15,(1,2.*s,0))
            cord(m,FLAME,throat,1.,.191)
        else:
            m.fan(PLATE,[*throat,(12.,12.*s,-10.),(16.,6.*s,-16.),(18.,0,-19.)],
                  .146,(17.4,6.5*s,-9.6))
            cord(m,GILT,throat,1.,.14)
            for i in range(3):
                x,y=19.05-.528*i-.409*i*i,2.57+3.19*i
                cord(m,INK,[(x,y*s,-1.34+.75*i),(x-.66,y*s,-12.+1.06*i)],1.,-.15)
        if not king:thorn(m,GILT,(3,10*s,11.6),(-16,17.4*s,34.),6.56,.091,(.97,1.*s,-1.5))
    # An unlit groove keeps each of the forehead fins separate in profile.
    for s in (-1,1):
        if not king:
            cord(m,PLATE,[(4.,10*s,15.),(-1.,15*s,20.4),(-13.1,17.4*s,31.)],1.36,-.16)
        else:
            thorn(m,DAMASK,(-1.,10.*s,12.),(-7.3,17.7*s,23.),4.34,.009)
        cord(m,UNDER,[(16.8,.0,8.2),(14.,7.3*s,10.19),(8.2,14.2*s,14.2)],.99,-.151)
    # Silver-white vents and overlapping nape lames.
    if not king:
        cord(m,GILT,[(19.5,.0,9.),(19.,.0,1.),(18.,.0,-18.)],1.26,.227)
        thorn(m,GILT,(9.,.0,13.),(-12.,.0,43.),7.1,.184,(.71,.0,1.9))
        thorn(m,GEM,(16.7,.0,6.),(7.,0,27.),4.34,.174,(1.,0,1.))
    else:
        stone(m,(17.9,0,14.),(.87,.0,.486),9.2,6.7,GEM)
    for j in range(3):
        cord(m,GILT,[(-7.3,12,4.-6*j),(-13.1,7.3,3.-6*j),(-14.6,.0,2.-6*j),
                  (-13.1,-7.3,3.-6*j),(-7.3,-12,4.-6*j)],1.26,.071)


def diadem(m):
    m.bone=5
    m.layer=7
    wheel(m,GILT,np.array((0.,0.,1.)),(0,0,1),20.,20.,2.34,1.85,20,.174)
    wheel(m,BRONZE,np.array((0.,0.,4.)),(0,0,1),20.9,20.9,1.2,1.68,20,.05)
    wheel(m,GILT,np.array((0.,0.,6.)),(0,0,1),22.,22.,1.26,1.53,20,.26)
    for j in range(10):
        a=tau*j/10.
        e=np.array((cos(a),sin(a),.0))
        h=33.-11.*(j%2)+9.*(j==0)
        thorn(m,GILT,e*20+[.0,.0,5.],e*26.+[0,0,h],5.9 if j%2==0 else 4.12,.166,
              (0.,0.,-.36),.79)
        if j==0:
            stone(m,(25.,0.,9.),(1,0,0),12.5,7.55,GEM,FLAME)
        elif j%2==0:
            stone(m,e*24.1+[0.,0.,9.85],e,7.76,4.24,GEM)
    # The sun floats behind the shoulders, an open dial seen edge on.
    m.bone=22
    m.layer=9
    for r,w,k in [(54,2.03,GILT),(49.,1.,BRONZE),(43.7,.65,GEM)]:
        wheel(m,k,np.zeros(3),(1,0,0),r,r,w*.92,w,40,.11)
    for j in range(12):
        a=tau*j/12.
        d=np.array([0.,cos(a),sin(a)])
        l=1.5 if j%3==0 else .87
        thorn(m,GILT,d*47.,d*(58.+8.*l),3.7*l,.145)
        if j%3==0:
            for s in [-1,1]:
                stone(m,d*54.+[3.*s,0,0],(s,0,0),6.1,6.1,GEM)


def cuirass(m,king):
    m.bone=2
    m.layer=4
    m.shell([UNDER,PLATE,PLATE,PLATE,UNDER],[
        hoop(-34,13.,16.),hoop(-26,15.,18.),hoop(-12,17.,22.),
        hoop(7,20.,27.),hoop(19,15.,24.),hoop(27,11.,12.)],caps=True)
    # Overlapping curved lames tuck into the next at the sternum.
    for j in range(4):
        z=-25.+j*8.46
        w=17.+j*2.83
        d=15.77+j*1.785
        def rim(h,push):
            return hoop(z+h,d+push,w+push,n=16,fold=lambda a:2.6-(7.8+.41*j)*abs(cos(a))**3)
        m.shell([UNDER,GILT,PLATE,PLATE],[rim(-1.,1.43),rim(.2,2.44),rim(2.21,2.41),
           rim(4.66,1.64),rim(11.57,-1.03)],.045,smooth=True)
    for s in [-1,1]:
        path=[(24.,0.,1.),(21.,11.*s,10.),(15.,20.*s,18.),(3.,25.*s,22.)]
        m.tube(GILT,path,[2.43,2.21,3.3,2.71],n=5,light=.12)
        cord(m,BRONZE if king else UNDER,[(x,y,z-4.1) for x,y,z in path],2.42)
        cord(m,DAMASK,[(x,y,z-5.73) for x,y,z in path],1.36,.18)
        cord(m,GILT,[(10.,16.*s,21.),(11.,9.78*s,23.),(11.6,0.,20.)],1.25)
    m.shell([PLATE,GILT,GILT],[hoop(14.,13.,16.),hoop(27.,14.,18.),
            hoop(28.,15.4,18.3),hoop(30.,13.,16.)],caps=True)
    stone(m,(24.73,0.,-.376),(1.,0.,.061),18.3,12.,GLASS,GILT,height=3.14)
    stone(m,(27.42,0.,.946),(1.,0.,.087),12.5,7.39,GEM,UNDER,height=1.86)
    m.bone=3
    m.layer=5
    m.shell([GILT,KID,PLATE,KID,GILT],[hoop(-7.,14.,20.),hoop(-5.4,16.,21.),
          hoop(-4.4,16.,21.),hoop(4.,16.,21.),hoop(6.,16.,21.),hoop(7.,14.,20.)],caps=True)
    stone(m,(16.54,0.,.0),(1,0,0),8.65,8.15,GLASS)
    for s in [-1,1]:
        def hem(height,width,bow):
            return np.array([[x,s*y,height+z] for x,y,z in
                    [(15.,width-7,1.),(11.,width,0.),(1.,width+bow,-3.),
                     (-9.,width,-.5),(-14.,width-4,2.)]])
        for i in range(2):
            h=-6.1-i*7.6
            w=20.1+i*3.7
            m.shell([PLATE,PLATE,GILT,UNDER],[hem(h+5.,w-2.,1.5),hem(h+2.,w+.83,1.34),
             hem(h-3.,w+1.23,2.4),hem(h-4.6,w+1.31,2.51),hem(h-6.,w+.75,2.)],
             .019,closed=False)
    m.bone=21
    m.layer=8
    for j in range(2):
        hem=[]
        for z,r,x in [(0,13.,.0),(-19.,12.3,.67),(-34.,9.41,1.26),(-41.,.6,2.65)]:
            v=j*2.1
            hem.append([(x-.7,-r+v,z+v),(x+1.42,.0,z+v-1.6),(x-.7,r-v,z+v)])
        m.shell(GILT if j==0 else VELVET,np.array(hem)+np.array([.53*j,0.,.0]),
                .15*j,closed=False,smooth=False)
    stone(m,(2.81,.0,-19.),(1.,0.,.0),12.,6.67,GLASS)



def spaulder(m,s,king):
    m.bone=6 if s==1 else 7
    m.layer=12 if s==1 else 13
    # Three nested chevrons. The lower scales can slip under the upper
    # bevel as the arm rises and their edging sweeps over the shoulder.
    m.oval(PLATE,(0.,0.,0.),(16.,15.,15.),n=10,sides=5)
    for j in range(3):
        h=-11.6+7.82*j
        def rim(w,y,z):
            return hoop(h+z,17.1+w,15.77+w,-j*1.72,s*(2.5+.45*j),n=10,
                 fold=lambda a:2.4-5.8*abs(cos(a))**4-3.4*max(.0,s*sin(a))**5)
        m.shell([UNDER,GILT,GILT,PLATE,PLATE],[rim(-.3,s,-1.92),rim(1.32,s,-.78),
             rim(1.29,s,1.81),rim(1.03,s,2.52),rim(.38,s,6.1),rim(-1.3,s,10.3)],
             .103,smooth=False,caps=j==2)
    # The upper faces carry a rayed escutcheon. It stays legible at
    # the steep angle of the combat camera where a vertical badge hides.
    m.oval(UNDER,(-.2,3.*s,15.2),(11.,10.,4.25),n=8,sides=3)
    stone(m,(1.86,3.*s,18.86),(.38,.09*s,.95),10.53,8.35,GEM,GILT,up=(-1,0,0),height=2.53)
    for j in range(3):
        x=6.9-10.67*j
        h=34. if j==1 else 24.
        thorn(m,GILT if j!=2 else DAMASK,(x,8.*s,8.6),
              (x-8.6+j*1.7,(17.+6*(j%2))*s,h+4.8*king),5.24,.123,(-.17,2.15*s,0.))
    stone(m,(16.3,4.*s,4.),(1.,.32*s,.14),10.1,8.3,GLASS,GILT,height=1.6)
    stone(m,(-1.,18.97*s,5.),(0.,s,.0),9.35,8.55,GEM)


def arm(m,s):
    joint=8 if s==1 else 11
    m.bone=joint
    m.layer=10
    m.shell([UNDER,KID,PLATE,DAMASK],[hoop(-4.,7.,6.6,n=8),
        hoop(5.,7.14,7.77,n=8),hoop(15.,7.,7.6,n=8),
        hoop(22.,9.,9.,n=8),hoop(35.,7.,6.,n=8)],caps=True)
    # Flared vambrace. The inner elbow remains free to fold.
    m.bone=joint+1
    m.layer=6 if s==1 else 8
    m.oval(PLATE,(-1.8,.0,31.),(8.65,8.6,8.6),.07,n=8,sides=4)
    shape=lambda z,r:hoop(z,r,r+.5,n=8,fold=lambda a: -.21*z*max(.0,cos(a))**3)
    m.shell([KID,GILT,PLATE,DAMASK,PLATE,GILT,GILT,UNDER],
        [shape(2.,6.25),shape(5.,7.85),shape(7.,8.12),shape(10.,7.12),shape(14.,9.33),
        shape(24.,10.4),shape(26.5,11.3),shape(28.,11.1),shape(30.,9.1)],.067,caps=True)
    thorn(m,DAMASK,(-6.,.0,12.),(-14.2,.0,39.6),5.53,.1,(-2.51,.0,.0))
    stone(m,(.0,11.15*s,19.1),(0.,s,.0),9.1,6.16,GEM)
    m.bone=joint+2
    m.layer=14 if s==1 else 15
    m.oval(KID,(-.21,-.37,.64*s),(9.05,7.78,7.37),.055,n=9,sides=4)
    for i in range(4):
        x=5.52-3.81*i
        path=[(x,-3.76,s*5.84),(x+.3,.0,s*6.66),(x,4.31,s*4.76),
              (x,6.43,.26*s),(x-.41,5.3,-3.56*s),(x-.67,2.,-s*5.37)]
        m.tube(DAMASK if i%2==0 else PLATE,path,2.,2.1,n=5,normal=(1,0,0),light=.128)
        cord(m,GILT,[(x,1.7,s*8.15),(x,4.6,s*6.58),(x,6.32,s*4.8)],.688,.091,n=4)
    m.tube(DAMASK,[(-5.41,-5.7,-.26*s),(-3.2,-4.59,-4.63*s),
          (2.9,-2.36,-6.49*s),(4.36,3.8,-5.37*s)],[4.12,3.93,3.4,2.4],n=6)
    m.oval(PLATE,(-1.,-5.,4.67*s),(7.7,4.98,3.62),.19,n=7,sides=3)


def leg(m,s):
    joint=14 if s==1 else 17
    m.bone=joint
    m.layer=8 if s==1 else 9
    m.shell([KID,DAMASK,PLATE,DAMASK,KID],
            [hoop(z,r,r+.38,n=8) for z,r in [(-4.,7.),(6.,8.),
             (8.,9.41),(18.,10.),(26.,10.75),(35.,8.86)]],caps=True)
    m.bone=joint+1
    m.layer=10 if s==1 else 11
    # The knee is a diamond over the two nested cups of the greave.
    m.oval(PLATE,(3.7,0.,30.),(11.,10.3,10.88),.104,n=8,sides=5)
    stone(m,(14.,.0,31.),(1.,0.,.18),12.8,9.44,GEM)
    def ring(z,r):
        return hoop(z,r+.83,r,dx=-1.38,n=9,fold=lambda a:-4.*abs(cos(a))**4)
    m.shell([UNDER,GILT,PLATE,PLATE,GILT,GILT,PLATE],
       [ring(3.,7.7),ring(6.,8.27),ring(8.,8.4),ring(15.,8.6),ring(23.,10.66),
        ring(24.,10.94),ring(26.,11.61),ring(29.,9.42)],.09,caps=True)
    thorn(m,DAMASK,(7.,.0,11.),(14.,0.,29.),4.57,.14)
    m.bone=joint+2
    m.layer=12 if s==1 else 13
    m.shell([UNDER,GILT,PLATE,DAMASK,PLATE],[hoop(.12,16.,8.,5.6,n=10),
        hoop(1.,17.,8.41,5.57,n=10),hoop(3.,17.1,8.72,5.36,n=10),
        hoop(6.,15.2,8.71,4.12,n=10),hoop(11.,10.,7.75,-.81,n=10),
        hoop(15.,7.23,7.,-1.11,n=10)],.09,caps=True)
    thorn(m,GILT,(7.,.0,5.),(26.,.0,1.82),5.61,.14,slim=.63)
    for x,z in [(7.,10.2),(13.5,7.8)]:
        cord(m,GILT,[(x,-7.12,4.),(x+2.2,-4.,z-1.3),
                 (x+3.1,.0,z),(x+2.2,4.,z-1.3),(x,7.12,4.)],1.13,.14)


def mantle(m,king):
    m.layer=7
    m.bone=20
    # Vertices run down four pairs of independently frayed scallops.
    # watch.gd bends the cloth around the moving hips and the wind
    # shader displaces each fold in the same way for colour and cast.
    size=112. if king else 86.
    def cloth(s,t):
        s=np.asarray(s)
        a=4.*s*pi
        trim=(1.-np.cos(a))*6.2 + 5.26*np.sin(2.4*s-.77)
        bow=2.1*np.cos(a+.24*t)+.99*np.sin(a*2.-.74*t)
        x=-9.41*t-19.34*np.sin(t*2.15)+bow*(.79+1.16*t)+8.7*s*s*(1.-t)
        y=s*(24.+24.*t+2.2*np.sin(t*4.12))
        z=-t*(size+trim*t**7)-.53+6.74*np.sin(s*pi)**2*(1.-t)
        return np.stack((x,y,z),axis=-1)
    widths=np.linspace(-1.,1.,41)
    h=[.0,.07,.131,.32,.6,.77,.897,.959,.993,1.]
    groups=[cloth(widths,u) for u in h]
    m.shell([UNDER,GILT,VELVET,VELVET,VELVET,VELVET,VELVET,FLAME if king else GILT,UNDER],
            groups,.061,closed=False)
    for d in (-1,1):
        for s in [.396,.942]:
            path=np.array([cloth(d*s,t) for t in h[2:]])+np.array((-.61,0,0))
            cord(m,GILT if s>.9 else DAMASK,path,.99,.14,n=4)
    if not king:
        for i in [-1,1]:
            pts=[cloth(s*i,u)+[-1.,0.,0.] for s,u in
                [(0.,.24),(.08,.38),(.39,.46),(.09,.52),(.0,.79)]]
            cord(m,DAMASK,pts,.94,.13)
    if king:
        # The eclipse woven into the velvet follows the fluting around
        # the back of the cloak instead of sitting on a flat quad.
        for r in [.438,.96]:
            a=np.linspace(0,tau,22)
            points=[cloth(.421*r*cos(u),.456+.145*r*sin(u))+[-1.81,0.,.0] for u in a]
            cord(m,FLAME if r<.6 else GILT,points,1.06,.139,n=4)
        for i in range(4):
            e=pi*.5*i
            line=[cloth(.43*u*cos(e),.456+.15*u*sin(e))+[-2.15,0.,.0] for u in [.43,.86,1.41]]
            cord(m,FLAME,line,1.26,.172,n=4)


def soldier(king=False):
    m=Model()
    if king:
        greatsword(m)
        diadem(m)
    else:
        spear(m)
        buckler(m)
    visor(m,king)
    cuirass(m,king)
    for s in [1,-1]:
        spaulder(m,s,king)
        arm(m,s)
        leg(m,s)
    mantle(m,king)
    return m


def maul(m):
    # The long axis is the haft. The two striking faces are +/-Y,
    # centered 84 units beyond the palm, exactly 31 from the eye.
    m.bone=0
    m.layer=1
    m.lathe([OPAL,PLATE,OPAL,KID,BRONZE,PLATE,OPAL],
        [(-31.,.33),(-25.,7.),(-20.,6.),(-17.,4.7),(38.,4.7),(43.,8.),
         (57.,8.7),(67.,12.)],n=10)
    steel_grip(m,4.87,-18.,34.,BRONZE)
    for x in [-19.,26.,40.,55.]:
        m.lathe([BRONZE,OPAL,BRONZE],[(x-2.,6.),(x-1.,9.2),(x+1.6,9.3),(x+3.03,5.7)],n=9)
    m.layer=2
    def rim(y,x,z):
        return [(84.+x*i,y,z*j) for i,j in [(1.,.71),(.68,1.),(-.68,1.),(-1.,.71),
                         (-1.,-.71),(-.68,-1.),(.68,-1.),(1.,-.71)]]
    m.shell([BRONZE,NIGHT,AZURE,NIGHT,BRONZE],[rim(y,x,z) for y,x,z in [
          (-22,18,16),(-18,20,19),(-14,18,17),(14,18,17),(18,20,19),(22,18,16)]],
          .068,smooth=False,caps=True)
    for s in [-1,1]:
        m.shell([BRONZE,OPAL,COPPER,SKY,IRON,MOON,IRON,NIGHT],[
            rim(s*y,x,z) for y,x,z in [(16.,21.,18.),(18.,23.,21.),(21.,23.,21.),
             (23.,21.,19.),(25.,22.,20.),(27.,24.,22.),(29.5,24.,22.),
             (31.,21.,19.),(28.7,14.,14.)]],.063,smooth=False,caps=True)
        for t in [-1,1]:
            path=[(84.+x,s*y,17.1*t) for x,y in [(-15.,12.),(-9.,9.),(0.,13.),(9.,9.),(15.,12.)]]
            cord(m,OPAL,path,1.56,.04)
            cord(m,SKY,np.array(path)+(0.,-2.25*s,.0),1.,.09)
        wheel(m,OPAL,np.array([84.,.0,18.*s]),(0,0,s),11.8,11.8,1.6,1.27,12,.19)
        bezel(m,(84.,.0),11.4,8.27,17.1,20.36,SKY,OPAL,s)
        # The inset striking faces carry a dark fluted sunburst.
        # All ornament is recessed into the sole, with a planar outer lip.
        m.shell([IRON,NIGHT,NIGHT],[rim(s*y,x,z) for y,x,z in
                 [(31.,20.8,18.86),(30.35,18.1,16.3),(29.67,15.78,14.32),
                  (29.48,.41,.35)]],-.048,smooth=False)
        for j in range(8):
            u=tau*j/8
            heights=[(2.12,1.12),(7.43 if j%2 else 9.76,2.4),(12.3 if j%2 else 15.9,.05)]
            rows=[]
            for r,w in heights:
                q=np.array((84.+r*cos(u),s*30.02,r*.85*sin(u)))
                arrow=np.array((-sin(u),0.,cos(u)))*w
                rows.append([q-arrow,q+[0,.21*s,0],q+arrow])
            plume(m,COPPER if j%2 else OPAL,rows,-.026)
        m.oval(SKY,(84.,30.51*s,.0),(3.8,.47,3.8),.142,n=8,sides=3)
    for j in range(3):
        cord(m,OPAL,[(103.,-15.,j*6.-6.),(102.7,0.,j*6.-6.),(103.,15.,j*6.-6.)],
             1.14,.176,n=5)
    m.layer=3
    for s in (-1,1):
        m.tube([BRONZE,OPAL],[(42.,0.,0.),(55.,12.*s,.0),(71.,17.*s,.0)],
            [3.84,4.86,3.98],n=5,smooth=False)


def sunshield(m):
    m.bone=1
    m.layer=11
    m.lathe([PLATE,GILT,GILT,UNDER,PLATE,FLAME,PLATE,GLASS],[
        (-5.,18.,22.),(-3.,25.,30.),(2.,27.,32.),(5.,25.,29.),
        (6.,23.4,27.),(9.,21.,24.),(10.,19.5,22.),(12.,16.,18.),(13.,6.)],n=16)
    for i in range(12):
        y,z=cos(i*pi/6),sin(i*pi/6)
        c=np.array([5.37,24.47*y,28.*z])
        m.oval(FLAME,c,(1.8,2.4,2.29),n=5,sides=3,light=.15)
        if i%2==0:
            points=[(x,r*y,r*z) for x,r in [(13.,5.),(13.45,12.),(9.,20.)]]
            cord(m,GILT,points,1.7)
    stone(m,(15.,0.,0.),(1,0,0),17.6,14.4,GEM,FLAME,height=3.)
    m.tube([GILT,PLATE,GILT],[(-3.,0.,-16.),(-14.,0.,-13.),(-14.,0.,13.),(-3.,0.,16.)],
           4.12,n=7)


def boiler(m):
    m.bone=2
    m.layer=4
    def drum(paint,rows,n=16):
        m.shell(paint,[hoop(z,r,r,n=n) for z,r in rows],.059,caps=True)
    drum([PLATE,GILT,UNDER,DAMASK,GLASS,UNDER,PLATE,GILT,DAMASK,PLATE,FLAME,PLATE],[
        (-35,17),(-28,21),(-26,22),(-23,27),(-19,28),(-17,28),(-14,29),
        (6,34),(11,35),(18,34),(22,33),(24,34),(30,24)])
    drum([GILT,FLAME,GILT],[(-20,28),(-17,31),(-14,32),(-11,30)])
    # Sunken furnace doors. Wide iron seams and rivets hold their
    # shape on the far shoulder at the native playfield resolution.
    for j in range(15):
        u=tau*j/15
        d=np.array([cos(u),sin(u),0.])
        side=np.cross(d,[0.,0.,1.])
        def at(r,h,x=.0):return d*r+side*x+[0.,0.,h]
        if abs(sin(u))<.8 and cos(u)>0.:
            rim=[at(30.,-10.,-4.),at(34.8,6.,-5.),at(34.8,6.,5.),at(30.,-10.,4.)]
            m.fan(GEM,rim,.026)
            cord(m,PLATE,[at(30.83,-11.),at(35.6,7.)],1.41,.03)
        else:
            m.tube(PLATE,[at(29.,-13.),at(34.4,1.),at(34.6,15.)],[3.1,4.17,2.29],
                   n=5,smooth=False)
        m.oval(FLAME,at(31.3,-15.),(1.63,1.63,1.63),.19,n=5,sides=3)
        thorn(m,PLATE,at(28.,-19.),at(33.,-30.-4.*(j%2)),4.27,.086)
    for s in (-1,1):
        m.tube([DAMASK,GILT,PLATE],[(0.,24.*s,22.),(3.,28.*s,34.),
            (.0,35.*s,34.),(-10.,39.*s,21.)],4.63,n=7)
        # Riveted spine and exposed flues on the reverse.
        for j in range(3):
            y=(7.+5.*j)*s
            cord(m,DAMASK,[(-24.,y,-13.),(-29.5,y,6.),(-30.,y,22.),(-25.,y,30.)],1.53,.036)
        for h in [-8.,15.]:
            m.oval(GILT,(-28.,15.*s,h),(2.7,2.44,2.31),.117,n=6,sides=3)
    wheel(m,BRONZE,np.array([36.,.0,8.]),(1,0,0),15.,15.,3.2,2.49,n=14)
    m.lathe([GILT,PLATE,PLATE],[(28.,12.),(33.,13.),(39.,12.),(40.2,11.)],n=12)
    stone(m,(41.,0.,.0),(1,0,0),13.,10.,GEM,FLAME,height=2.)
    m.bone=3
    m.layer=5
    drum([UNDER,DAMASK,GILT,GILT,KID],[(-8,18),(-6,23),(-3,24),(2,26),(5,26),(9,20)],12)
    for j in range(8):
        u=pi*j/4.
        m.oval(FLAME,(25.*cos(u),25.*sin(u),1.),(2.2,2.2,2.3),.12,n=6,sides=3)
    for s in [-1,1]:
        m.bone=20 if s==1 else 21
        m.layer=10
        drum([UNDER,GILT,PLATE,GLASS,BRONZE,PLATE,UNDER,GEM],
           [(-16.,10.),(-14.,15.),(9.,14.),(10.,14.),(13.,14.),(14.,16.),(19.,16.),(20.,13.),(23.,10.)],12)
        for j in range(6):
            u=tau*j/6.
            cord(m,DAMASK,[(14*cos(u),14*sin(u),z) for z in [-11.,8.]],1.54)
        wheel(m,GILT,np.array([.0,.0,18.]),(0,0,1),15.,15.,2.12,2.52,12)
        wheel(m,PLATE,np.array([.0,.0,23.]),(0,0,1),11.7,11.7,2.32,2.2,12)


def grate(m):
    m.bone=4
    m.layer=6
    m.shell([UNDER,PLATE,PLATE,BRONZE,DAMASK,PLATE],
       [hoop(z,x,y) for z,x,y in [(-20.,13.,13.),(-14.,18.,17.),(1.,19.,21.),(13.,18.,20.),
        (15.,18.,20.),(20.,14.,15.),(22.,7.,8.)]],.071,caps=True)
    for s in [-1,1]:
        # A lattice of soot-dark bars over two slits of flame.
        m.fan(UNDER,[(23.,0.,13.),(13.,16.*s,8.),(13.,14.*s,-11.),(22.,0.,-19.)])
        m.tube(GEM,[(22.,1.*s,1.),(21.3,7.*s,2.),(13.6,15.*s,6.)],[.94,3.03,.82],n=6,light=.42)
        cord(m,GILT,[(23.,0.,8.),(21.7,9.4*s,10.),(14.,16.*s,14.),(1.,21.*s,16.)],3.08,.136)
        for j in range(3):
            x=22.3-2.15*j
            y=3.35+4.3*j
            cord(m,GILT,[(x,y*s,-4.),(x-1.,y*s,-14.+1.83*j)],1.26,.071)
        wheel(m,FLAME,np.array([.0,s*19.4,1.7]),(0,s,0),8.,8.,1.53,1.58,10)
        thorn(m,GILT,(-3.,s*10.,15.),(-11.,s*16.,33.),8.,.097)
        thorn(m,DAMASK,(12.,9.*s,10.),(5.,10.*s,29.),7.,.152)
        cord(m,BRONZE,[(-8.,17.*s,2.),(-13.,17.*s,-9.),(-11.,12.*s,-24.)],4.18,.06)
    thorn(m,FLAME,(19.,0.,5.),(11.,0.,35.5),7.58,.116)
    thorn(m,GILT,(22.,0.,8.),(24.,0.,-19.8),4.24,.088)
    stone(m,(23.,0.,10.),(1.,0.,0.),6.43,4.94,GEM)



def piston(m,k,w):
    m.bone=k
    m.layer=8 if k in [8,11,14,17] else 9
    # A copper piston passes through a tapered cuff.
    m.shell([UNDER,KID,GILT,DAMASK,PLATE,GILT,GILT,UNDER],
        [hoop(z,r*w,r*w,n=9) for z,r in [(-2.,6.4),(4.,7.53),(6.,8.15),(8.,7.32),
        (16.,10.4),(22.,11.25),(24.,12.51),(26.,12.77),(32.,9.85)]],.07,caps=True)
    for j in range(4):
        u=pi*j/2.
        cord(m,BRONZE if j%2 else DAMASK,[
            (w*r*cos(u),w*r*sin(u),z) for r,z in [(8.,8.),(11.,16.),(11.5,23.)]],1.54)
    m.oval(PLATE,(0.,0.,32.),(w*10.36,w*10.36,8.66),.09,n=9,sides=4)


def iron_limb(m,s):
    m.bone=6 if s==1 else 7
    m.layer=12 if s==1 else 13
    m.shell([GILT,PLATE,UNDER,PLATE,GILT,PLATE,PLATE],
       [hoop(z,r,r,n=12) for z,r in [(-24.,15.),(-21.,21.),(-17.,22.),
         (-6.,22.),(-4.,23.),(2.,21.5),(13.,17.),(18.,7.)]],.126,caps=True)
    m.shell([BRONZE,PLATE,GILT,GILT],[
        hoop(z,x,x,n=12) for z,x in [(15.,13.),(16.,13.27),(18.,11.91),(19.,9.13),(18.,7.14)]])
    for j in range(10):
        u=j*tau/10.
        e=np.array([cos(u),sin(u),0.])
        side=np.cross(e,[0.,0.,1.])
        m.fan(GEM,[(22.34*e+side*dx+[0.,0.,z]) for dx,z in [
            (-3.,-16.),(3.,-16.),(2.85,-11.),(.0,-8.),(-2.87,-11.)]],.264)
        m.oval(FLAME,22.*e+[0.,0.,-19.1],(1.84,1.84,1.84),.21,n=5,sides=3)
        if j%2==0:
            thorn(m,DAMASK,e*15.+[0.,0.,2.],e*24.+[.0,.0,23.+2.*j%3],6.1,.19)
    thorn(m,GILT,(-.2,6.*s,8.),(-7.,12.*s,34.),6.11,.16)
    stone(m,(20.,0.,5.),(.85,.0,.52),12.65,7.44,GEM)
    elbow=8 if s==1 else 11
    piston(m,elbow,1.08)
    piston(m,elbow+1,1.11)
    m.bone=elbow+2
    m.layer=14 if s==1 else 15
    m.oval(PLATE,(0.,.0,.0),(12.,9.7,9.52),.029,n=9,sides=4)
    for j in range(4):
        x=j*5.25-7.87
        m.tube([GILT,PLATE,DAMASK],[(x,-5.,7.32*s),(x,4.52,7.89*s),
                (x,8.24,-3.87*s),(x,3.,-6.46*s)],[3.3,3.,2.83,2.1],n=5,light=.106,
                normal=(1,0,0))
    cord(m,BRONZE,[(-8.,-6.,.0),(-5.41,-5.,-6.*s),(6.,.0,-7.3*s)],4.19,.114)
    thigh=14 if s==1 else 17
    piston(m,thigh,1.26)
    piston(m,thigh+1,1.19)
    m.bone=thigh+1
    stone(m,(13.,0.,31.),(1.,.0,.0),9.2,7.33,GEM)
    m.bone=thigh+2
    m.layer=12 if s==1 else 13
    m.shell([UNDER,GILT,PLATE,PLATE],[hoop(z,rx,ry,dx=x) for z,rx,ry,x in [
              (.16,22.,14.,7.),(3.,22.,14.,7.),(6.,21.,15.,7.),(13.,19.,14.,4.),
              (18.,12.,12.,-.2)]],.09,caps=True)
    for x,z in [(8.,17.),(15.,14.),(21.,10.)]:
        rim=lambda q: [(x+3.86*cos(v),14.*sin(v),4.+(z+q)*cos(v)) for v in np.linspace(-pi/2,pi/2,8)]
        m.shell([UNDER,DAMASK,PLATE], [np.array(rim(q))+[r,.0,.0]
           for q,r in [(0.,1.),(.6,1.),(.6,-.7),(.0,-3.)]],.087,closed=False)
    for j in range(3):
        y=(j-1)*8.49
        thorn(m,FLAME,(22.,y,5.),(36.-2.*abs(j-1),y,.7),4.47,.142,slim=.77)


def warden():
    m=Model()
    maul(m)
    sunshield(m)
    boiler(m)
    grate(m)
    for s in [1,-1]:iron_limb(m,s)
    return m


if __name__=="__main__":
    from pinion import wing
    from flights import ordnance
    store(Path(__file__).resolve().parents[1]/"art"/"watch.folio",
          [soldier(),soldier(True),warden(),wing()]+ordnance())
