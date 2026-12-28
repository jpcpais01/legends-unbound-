"""Two related moths, one a glassblower and one a bell.

The wing is a closed, cambered volume. Its deep and pale faces have
different veins. Brass rims, tails and eyespots remain visible edge on.
"""
from math import sin,cos,tau,pi
import numpy as np
from goldsmith import Model,ellipse,unit
from raiment import hoop,cord
from opals import trunk,crystal,eye,tuft,flame
from spectra import (SOOT,SHADOW,HIDE,HORN,ARMOR,GUM,FLINT,HALF,GROUND,
                      GEM,EYE,ENAMEL,DEEP,WARM,THREAD,SURFACE,SILVER,INLAY,TEETH,GLOW)


def cabochon(m,center,n,w,h,jewel,bezel,prism,rounds=12,lum=.13):
    p=np.asarray(center)
    normal=unit(np.asarray(n))
    right=unit(np.cross((0.,0.,1.),normal))
    vertical=np.cross(normal,right)
    def ring(r,z):
        return ellipse(p+normal*z,right*w*r,vertical*h*r,rounds)
    # A thin, polished bezel around a dark enameled well.
    m.shell([SHADOW,bezel,bezel,GROUND,prism,SHADOW],
            [ring(1.01,-2.62),ring(1.,.32),ring(.927,1.31),ring(.853,.94),
             ring(.755,.82),ring(.61,1.18),ring(.515,.93)],lum,caps=False)
    m.fan(GROUND,ring(.518,.95),.038,p+normal*1.59)
    edge=p+normal*2.18
    gem=ellipse(edge,right*.263*w,vertical*.541*h,4)
    for i,light in enumerate([.19,.087,.354,.009]):
        m.tri(jewel,gem[i],gem[i-1],edge+normal*(w*.157)+vertical*.69,lum+light)
    q=p+normal*1.85+vertical*.36*h-right*.31*w
    m.tri(SILVER,q-vertical*1.14,q-right*1.36,q+vertical*1.71,.387)


def wing(m,k,s,high,small):
    m.bone=k
    m.layer=12 if high else 11
    # Outward distance and altitude, expressed at full scale.
    if high:
        shape=[(.0,.0),(20.,54.),(47.,76.),(76.,89.),
             (111.,95.) if s>0 else (116.,102.),(105.,73.) if s>0 else (102.,71.),
             (104.,51.) if s>0 else (111.,63.),(99.,32.),(89.,18.),(72.,8.),(46.,3.),(18.,-1.)]
        u,v=64.,48.
        center=(42.,33.)
    else:
        shape=[(.0,.0),(31.,7.),(74.,4.),(94.,-5.),(95.,-18.),(88.,-33.),
               (72.,-45.),(54.,-57.),(34.,-52.),(17.,-43.),(6.,-31.)]
        u,v=54.,-22.
        center=(38.,-19.)
    # Trace the leading edge and the serrations in the scalloped train.
    outline=[]
    for i,a in enumerate(shape):
        b=shape[(i+1)%len(shape)]
        r=.508 if i<(4 if high else 3) else .463
        outline.extend([a,(r*(a[0]+b[0]),r*(a[1]+b[1]))])
    metal=HIDE if small else INLAY
    rich=WARM if small else SURFACE
    pale=HALF if small else DEEP
    def point(a,x,amount=1.):
        y=center[0]+(a[0]-center[0])*amount
        z=center[1]+(a[1]-center[1])*amount
        # The forward edge scoops air and then rolls back at the tip.
        camber=6.49*sin(.029*y)-.00086*z*z+.017*z
        return np.array([x+camber,y*s,z])
    front=[point(a,.674) for a in outline]
    rear=[point(a,-.674) for a in outline]
    m.shell(SHADOW,[rear,front],.12,smooth=False)
    # The window is inset into raised foil ribs on both surfaces.
    for sign in [1,-1]:
        ridge=[point(a,1.49*sign,.95) for a in outline]
        rim=[point(a,1.51*sign,.901) for a in outline]
        band=[point(a,1.74*sign,.79) for a in outline]
        lumen=[point(a,2.38*sign,.54) for a in outline]
        core=point(center,3.1*sign)
        boost=.105 if sign>0 else .03
        for j in range(len(outline)):
            i=j-1
            q=front if sign>0 else rear
            shine=.061*(j%3)+boost-.066
            m.quad(pale,q[i],q[j],ridge[j],ridge[i],shine-.007)
            m.quad(metal,ridge[i],ridge[j],rim[j],rim[i],shine+.093)
            m.quad(GROUND,rim[i],rim[j],band[j],band[i],shine)
            c=rich if i%2 else HALF
            m.quad(c,band[i],band[j],lumen[j],lumen[i],shine+.054)
            m.tri(HALF,lumen[i],lumen[j],core,shine-.024)
            # Fine radial veins. The leading and trailing ends diverge
            # around a seam of contrasting opal, leaving thin dark bays.
            if i%2==0:
                x=band[i]+np.array([.56*sign,0.,0.])
                l=lumen[i]+np.array([.61*sign,0.,0.])
                y=lumen[i+1]+np.array([.38*sign,0.,0.])
                m.tri(GEM,x,.76*l+.24*x,.52*l+.48*y,shine+.298)
                m.tri(SHADOW,x,l,core+np.array([.63*sign,0,0]),.071)
            if j%2==1 and j>4:
                p=.41*rim[j]+.59*band[j]+np.array([.78*sign,.0,.0])
                m.tri(EYE if j%4==1 else metal,p+np.array([0.,-1.6,0.]),
                      p+np.array([0.,1.61,.3]),p+np.array([0.,0.,3.2]),.44)
        # Flexible spar at the root and a second ridge along the margin.
        a=[(1,1),(24,49),(52,72),(81,87),(105,93)] if high else [(1,0),(26,-6),(48,-6),(79,-9),(92,-16)]
        b=[(4,4),(27,21),(67,49),(88,72),(103,88)] if high else [(2,-1),(27,-14),(63,-24),(87,-29)]
        c=[(4,2),(22,9),(64,17),(91,32)] if high else [(1,-2),(18,-21),(44,-44),(63,-48)]
        for j,line in enumerate((a,b,c)):
            base=[point(p,sign*(1.71 if j==0 else 2.77)) for p in line]
            m.tube([metal,rich,HALF][j],base,np.linspace(2.137,.417,len(base)),n=5,light=boost+.157)
        # Leave a fine groove in each spoke for gilded glass. Each
        # branch only coats its own face, so it foreshortens to a line
        # at the grazing angle and reappears in a new metal on the back.
        root=(19.,18.) if high else (16.,-8.)
        for k in range(2,len(shape)-1):
            p=shape[k]
            a=point(p,sign*1.72,.925)
            b=point(p,sign*2.7,.64)
            c=point(root,sign*3.46)
            d=a*.23+b*.77
            m.tube(GROUND,[c,b,a],[1.41,.97,.211],n=4,light=.045)
            m.tube(TEETH if small and k%3==0 else metal if k%3==1 else GEM,
                   [c*.58+b*.42+[sign*1.14,0,0],b+[sign*1.024,0,0],a+[sign*.47,0,0]],
                   [.673,.894,.314],n=4,light=boost+.289)
            h=point(p,sign*2.08,.82)
            scale=.91 if high else .7
            cut=unit(a-d)*2.71*scale
            width=unit(np.cross(cut,(1.,0.,0.)))*1.532*scale
            m.tri(GLOW,h+cut,h+width,h-cut,.202)
            m.tri(EYE if k%3==0 else SILVER,h+cut,h-width,h-cut,.329)
        # Three concentric ridges at the wing root. Dark space between
        # them matters just as much as the silver wire.
        if high:
            strokes=[[(4.,5.),(12.,18.),(23.,33.),(39.,53.)],
                     [(6.,9.),(15.,29.),(31.,49.),(56.,69.)],
                     [(6.,4.),(19.,11.),(39.,12.),(71.,16.)]]
        else:
            strokes=[[(5.,-4.),(14.,-12.),(26.,-23.),(39.,-34.)],
                     [(8.,-6.),(16.,-18.),(26.,-32.),(46.,-45.)]]
        for k,line in enumerate(strokes):
            points=np.array([point(p,sign*3.69) for p in line])
            m.tube(GROUND,points,[1.12,2.1,2.11,.228],n=5,light=-.056)
            m.tube(GEM if k%2 else metal,points+np.array([sign*1.17,0.,0.]),
                   [.67,1.12,1.19,.18],n=4,light=.262)
            p=points[2]
            chip=p+np.array([sign*1.96,0.,0.])
            m.tri(EYE,chip+(0,-1.,-.73),chip+(0.,3.1,-.53),chip+(0.,.42,2.34),.367)
        # The large eye is a double convex boss. Distinct gems on each
        # side mean a turn shows a changing pattern as well as silhouette.
        # Seat the reverse bezel flush with the hollow under the
        # camber. Without this recess the rear wires cover its lens.
        dome=point((u,v),4.71 if sign>0 else -6.86)
        radius=(16.63 if high else 12.64)*(.936 if sign<0 else 1.)
        cabochon(m,dome,(sign,.06*s*sign,.084*sign),radius,radius*.92,EYE,metal,
                 GEM if sign>0 else rich,lum=boost+.103)
        for j in range(6):
            a=tau*j/6.
            p=dome+np.array([.0,cos(a),sin(a)])*(radius+2.18)
            p[0]=dome[0]+.72*sign
            m.tri(metal,p+np.array([.0,-2.,-.53]),p+np.array([.0,.0,2.3]),
                  p+np.array([.0,1.973,-.84]),.414)
    # One long swallowtail or a string of hanging beads, suspended
    # from the real edge. The mounts on either wing are different.
    if not high:
        tip=(61. if s>0 else 69.,-87.-(4. if s<0 else .0))
        light=point(tip,.0)
        tuft(m,rich,point((45.,-39.),.0),point((53.,-62.),.0),light,11.42,
             (1.,.0,.0),GEM,.169)
        m.tube(metal,[point(p,2.) for p in [(57.,-48.),(58.,-63.),tip]],[1.81,1.21,.336],n=5,light=.226)
        crystal(m,light+[0,0,6],light+[0,0,-6],2.96,heart=EYE)
    elif s>0:
        ring=point((103,77),1.)
        cord(m,INLAY,[ring,ring+[0,5,-12],ring+[1,3,-23],ring+[0,8,-33]],1.,.23,n=4)
        crystal(m,ring+[0,8,-31],ring+[0,8,-40],2.76,heart=EYE)
    else:
        crystal(m,point((36.,62.),.0),point((49.,78.),.0),3.14,.24,heart=EYE)
    m.splits[m.bone]=[(1,[29.*s,63.*s,83.*s] if s>0 else [-83.,-63.,-29.]),(2,[39. if high else -38.])]


def spinner():
    m=Model()
    m.layer=4
    m.bone=0
    trunk(m,[GROUND,DEEP,DEEP,GROUND,HALF,GROUND],[(-32.,0,-13.,.11,.11),
          (-21.,0,-10.,5.3,5.6),(-12.,0,-4.,8.,8.12),(-6.,0,-1.,10.,10.4),
          (2.,0,0,11.11,11.),(8.,0,.0,10.,10.),(11.,0,1.,7.31,7.53)],n=10,light=.134)
    # The narrow bands pass round the underside of the abdomen too.
    for x in range(-23,6,6):
        w=6.01+(23+x)*.223
        m.shell([INLAY,HIDE,HALF],[
            ellipse((x+1.12*t,0.,x*.53),(.0,w*g,.0),(.0,.0,w*g),8)
            for t,g in [(-1.,.93),(-.21,1.01),(.68,1.03),(1.01,.961)]],.172)
        tuft(m,HALF,(x+4.,0,x*.53+w*.72),(x,0,x*.53+w*1.18),(x-7.,0,x*.53+w*.87),
             5.61,(0.,0.,1.),GEM,.237)
    crystal(m,(4.,.0,6.),(1.,.0,20.),4.73,.27,heart=EYE)
    m.layer=5
    m.bone=1
    m.oval(SHADOW,(.0,.0,.0),(9.63,10.96,10.37),.122,n=10,sides=5)
    for i,s in enumerate([1,-1]):
        cabochon(m,(6.13,6.52*s,.36),(.77,s*.72,.126),4.87,6.32,EYE,INLAY,GLOW,9,.188)
        flame(m,HORN,(4.31,3.49*s,-3.),(9.7,1.71*s,-9.41),2.72,(1.9,1.1*s,-.41),.24)
        m.bone=2+i
        m.tube(INLAY,[(.0,.0,.0),(-2.,6.*s,9.),(2.,12.*s,15.)],
               [1.31,1.04,.864],n=5,light=.243)
        crystal(m,(2.,12.*s,13.),(2.,12.*s,19.),2.39,color=HORN,heart=EYE)
        for j in range(3):
            m.bone=4+i*3+j
            m.layer=6
            m.tube(INLAY,[(.0,.0,.0),(4.*(j-1),7.*s,-3.),(6.*(j-1),9.*s,-9.),
                         (9.*(j-1),7.*s,-16.)],[1.81,1.32,1.37,.39],n=5,light=.189)
            crystal(m,(4.*(j-1),7.*s,-3.),(6.*(j-1),9.*s,-10.),1.81,heart=GEM)
        m.bone=1
        m.layer=5
    # Four brass flutes break up the dark pronotum.
    m.bone=1
    for s in (-1,1):
        for j in range(2):
            cord(m,INLAY,[(-5.,3.12*s*j,7.9),(1.,s*(1.9+j*3.),10.1-.55*j),
                 (7.51,(1.67+j*2.)*s,6.52),(8.64,s*2.,1.16)],[.64,1.27,1.04,.67],.263,4)
        tuft(m,GLOW,(-6.,3.1*s,6.27),(-6.47,6.11*s,8.07),(-8.1,9.01*s,5.34),
             2.92,(-.14,s,.38),GEM,.237)
    # The diamond ferrule at the end of the hollow, silk-spinning beak.
    m.bone=10
    m.layer=8
    m.tube(HORN,[(.0,.0,6.2),(.0,.0,3.2),(.0,.0,.0)],[1.86,2.53,1.08],n=7,light=.17)
    m.oval(EYE,(.0,.0,.0),(1.59,1.59,1.59),.371,n=5,sides=3)
    for i,s in enumerate([1,-1]):
        for j in [0,1]:
            wing(m,11+2*i+j,s,j==0,True)
    return m


def sentinel(m):
    """The Weaver's porcelain mask snaps over a silk-covered shell."""
    m.bone=1
    m.layer=5
    m.oval(SURFACE,(-.63,0.,1.02),(14.51,16.9,17.1),-.013,n=12,sides=7)
    for k in (-1,1):
        p=lambda a,b,c:np.array((a,b*k,c))
        # Two swept hollows for the eyes, above a pointed china beak.
        tip=p(15.96,.0,-16.21)
        bridge=p(17.91,.0,1.21)
        brow=p(11.9,.0,13.)
        high=p(7.5,13.21,12.)
        side=p(11.95,13.14,-.38)
        edge=p(13.13,8.71,-7.8)
        m.quad(TEETH,bridge,brow,high,side,.318)
        m.tri(SILVER,bridge,side,edge,.362+k*.074)
        m.tri(SILVER,bridge,edge,tip,.416)
        m.tri(SILVER,bridge,tip,p(17.,.0,-10.),.274)
        cord(m,INLAY,[tip,edge,side,high],1.28,.157,5)
        m.tri(INLAY,brow,p(15.,2.11,4.35),high,.193)
        eye(m,p(15.31,7.19,1.44),(.91,.42*k,.086),(.41,-.94*k,-.312),
            4.93,2.14,GLOW,pupil=False)
        cord(m,INLAY,[p(18.14,.0,1.77),p(14.86,7.61,7.9),p(8.7,14.2,12.67)],
             [1.01,2.01,.57],.31,5)
        tuft(m,HALF,p(9.,12.,6.2),p(4.21,17.1,14.17),p(-1.,15.,23.),
             3.84,(.23,k,.14),GEM,.218)
        m.oval(INLAY,p(15.25,6.,-4.01),(1.02,1.02,1.02),.342,n=5,sides=3)
        tuft(m,HALF,p(-6.,9.,8.),p(-12.,15.,-4.),p(-16.,16.,-27.),6.11,
             (-1.,k,.0),SURFACE,.161)
        crystal(m,p(-1.,10.,7.),p(-10.,22.,32.),4.19,.24,INLAY,TEETH)
        crystal(m,p(.0,12.,8.),p(-4.,18.,26.),4.,.04)
        m.bone=2 if k>0 else 3
        cord(m,INLAY,[p(.0,.0,.0),p(-2.,6.,13.),p(-8.,9.,28.),p(-11.,17.,31.),
              p(-8.,19.,27.)],[1.67,1.41,1.31,1.13,.651],.149,n=5)
        crystal(m,p(-8.,19.,29.),p(-8.,19.,23.),2.81,.092,GEM,EYE)
        m.bone=30 if k>0 else 31
        cord(m,INLAY,[p(0,0,0),p(-3.,3.,-9.),p(-2.,4.,-21.)],.91,.196)
        crystal(m,p(-2.,4.,-18.),p(-2.,4.,-29.),3.42,.51,GEM,EYE)
        m.bone=1
    cabochon(m,(-13.11,.0,6.41),(-1.,.0,.13),7.92,9.12,GEM,INLAY,HALF,rounds=10,lum=.134)
    for j in range(3):
        z=14.-j*6.49
        tuft(m,HALF,(-5.,0.,z+3.),(-14.11,0.,z-2.),(-16.41,0.,z-8.),
             9.73,(-1.,.0,.41),GEM,.216)
    crystal(m,(14.,.0,2.),(10.,.0,21.),5.84,.49,INLAY,TEETH)
    cabochon(m,(14.14,.0,12.),(1.,.0,.29),4.13,6.17,EYE,INLAY,HALF,rounds=8,lum=.223)


def bell(m):
    m.bone=0
    m.layer=4
    m.shell([HALF,SURFACE,SURFACE,HALF,SURFACE,HALF],
            [hoop(z,r,1.062*r,x) for x,z,r in [(0.,-27.,13.),(0.,-22.,16.23),
               (-2.,-7.,11.),(0.,3.,14.63),(1.,9.,16.9),(1.,18.,14.),(1.,27.,6.4)]],
            .047,caps=True)
    for j in range(3):
        z=-21.+6.*j
        r=16.82-1.42*j
        m.shell([GROUND,INLAY,HORN,GROUND],[hoop(z+h,r*t,r*t*1.12,-.77)
                for h,t in [(-2.,.96),(-1.,1.),(.0,1.06),(1.22,1.),(2.74,.94)]],.171)
        for k in (-1,0,1):
            m.oval(INLAY,(r-1.7*abs(k),k*8.,z), (1.51,1.81,1.65),.313,n=5,sides=3)
    for k in (-1,1):
        p=lambda a,b,c:(a,b*k,c)
        crystal(m,p(-5.,12.,8.),p(-12.,23.,29.),6.17,.23)
        m.tube(INLAY,[p(1,14,16),p(6,14,5),p(12,4,-3)],[5.3,4.41,.84],n=7,light=.176)
        for j in range(3):
            tuft(m,HALF,p(3.,11.,13.-4.*j),p(7.,16.-j*1.2,9.-4.*j),p(10.,16.-j,1.-4.*j),
                 5.41,(.36,k,.0),SURFACE,.182)
    cabochon(m,(14.,.0,4.),(1.,.0,.21),9.33,12.37,EYE,INLAY,HALF,lum=.194)
    for k in (-1,1):
        m.tube(HORN,[(-7.12,12.*k,16.),(-10.2,9.*k,4.),(-12.4,6.*k,-7.),
               (-14.6,1.7*k,-18.)],[1.94,1.56,1.04,.44],n=5,light=.211)
    for i in range(6):
        x=-9.16-.8*min(i,4)
        z=17.-6.*i
        tuft(m,FLINT,(x+2.,0.,z+4.),(x-3.,0.,z),(x-3.72,0.,z-8.),
             8.29,(-1.,0.,0.),SILVER,.119)


def petticoat(m):
    m.layer=8
    for i in range(12):
        # The twelve panels flex independently, like the tips of a
        # lantern lily. Each panel has an embossed brass hem.
        m.bone=14+i
        a=i*tau/12
        h=46.+9.71*cos(a*4)+7.*sin(a)
        w=8.93+1.23*sin(a*3.+1.221)
        x=15.+4.*cos(a*3.)
        a0,a1=np.array([.0,-6.02,1.2]),np.array([.0,6.02,1.2])
        b0,b1=np.array([6.58,-w,-.431*h]),np.array([6.58,w,-.431*h])
        tip=np.array([x,.31,-h])
        high=np.array([10.71,-.93,-.497*h])
        root=np.array([2.31,.0,2.])
        m.quad(SURFACE,a0,b0,high,root,.167)
        m.quad(SURFACE,a1,b1,high,root,.069)
        m.quad(HALF,a0,a1,b1,b0,.022)
        m.tri(SURFACE,b0,high,tip,.232)
        m.tri(HALF,b1,high,tip,.221)
        m.tri(HALF,b1,b0,tip,.065)
        m.tube(INLAY,[b0,tip,b1],[.615,.94,.691],n=4,light=.138)
        cord(m,HALF,[a0,b0+[1.78,.0,2.],high,tip],[1.16,1.61,1.21,.2],.235,4)
        tuft(m,GEM,(5.,0.,-9.),(10.24,0.,-18.),(11.7,0.,-27.),3.71,(1.,0.,.0),GLOW,.088)
        if i%3==1:
            crystal(m,tip+[0.,0.,3.],tip-[0.,0.,6.],2.65,.21,INLAY,EYE)
    for k in range(2):
        m.bone=12+k
        cord(m,INLAY,[(.0,.0,.0),(-2.,.0,-19.),(1.,.0,-41.),(1.42,.0,-52.)],
             [2.41,1.63,.93,1.31],.185,n=4)
        for j in range(4):
            m.oval(INLAY,(-1.3+.87*j,.0,-13.-j*9.), (1.63,1.65,2.31),.27,n=4,sides=3)
        crystal(m,(1.42,.0,-46.),(1.42,.0,-60.),5.17,.312,INLAY,EYE)
        crystal(m,(4.,.0,-48.),(3.,.0,-57.),3.06,.312,HALF,EYE)


def gauntlets(m):
    m.layer=10
    for i,s in enumerate([1,-1]):
        m.bone=4+i
        m.shell([HALF,SURFACE,HALF,HALF],[hoop(h,r,r*.91,n=8)
              for h,r in [(-3.,4.11),(.0,5.51),(6.,4.17),(21.,5.72),(28.,4.03)]],.174,caps=True)
        m.oval(INLAY,(.0,.0,25.),(8.33,8.21,7.72),.139,n=8,sides=4)
        for k in (-1,0,1):
            tuft(m,SURFACE,(3.,4.11*k,27.),(6.,4.*k,22.),(3.,4.*k,13.),4.07,
                 (1.,.31*k,.0),GEM,.192)
        crystal(m,(7.,.0,26.),(7.,.0,18.),2.78,.613,GEM,EYE)
        m.bone=6+i
        m.shell([HORN,INLAY,HALF,SURFACE,INLAY], [hoop(h,r,r*.928,n=8)
                 for h,r in [(-3.,3.36),(.0,4.41),(3.,4.33),(15.,5.91),(22.,6.02),(26.,4.7)]],.127,caps=True)
        for k in [-1,1]:
            crystal(m,(-1.,k*3.,11.),(-4.,k*8.,23.),3.58,.4)
        m.bone=8+i
        m.oval(SHADOW,(2.86,.0,.0),(6.16,6.,4.14),.197,n=8,sides=4)
        cabochon(m,(1.14,.0,2.31),(.28,.0,.91),3.78,4.22,GEM,INLAY,SURFACE,rounds=7)
        flame(m,HORN,(2.,-3.*s,.27),(9.,-7.*s,.11),1.69,(1.,-.91*s,2.86),.244)
        m.bone=10+i
        for j in range(4):
            y=(j-1.5)*2.621
            end=10.14-1.49*abs(j-1.32)
            m.tube(HORN,[(.0,y,.0),(5.,y*1.35,.59),(end,y*1.29,-3.04)],
                  [1.71,1.36,.41],n=5,light=.19)


def weaver():
    m=Model()
    m.splits={0:(2,[.0]),1:(2,[7.,19.])}
    bell(m)
    sentinel(m)
    petticoat(m)
    gauntlets(m)
    for i,s in enumerate([1,-1]):
        for j in [0,1]:wing(m,26+2*i+j,s,j==0,False)
    assert {round(v[0,6]) for v in m.triangles}==set(range(32))
    return m
