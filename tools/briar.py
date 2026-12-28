"""The Bramble. Cambium spirals round the trunk, splitting around
the heart. One antler is taking root, one has flowered through the ash.
"""
from math import sin,cos,tau
import numpy as np
from goldsmith import Model,unit,along,ellipse,rings
from opals import eye,crystal,tuft
from raiment import hoop
from spectra import (HIDE as OAK,DEEP as ASH,THREAD as MOSS,HALF as LEAF,
                     GEM as PETAL,EYE,GLOW,SHADOW,WARM as VOID)


def bough(m,c,line,shine=.0,n=7,raised=False):
    """Ring section lengths vary along a branch, as do the flutes."""
    radius=np.array([p[3] for p in line])
    pts=np.array([p[:3] for p in line])
    bands=rings(pts,radius,n=n,normal=(1.,.0,.0))
    m.shell(c,bands,shine,caps=False)
    m.fan(c,bands[0],shine-.11)
    if radius[-1]>.61:m.fan(c,bands[-1],shine)
    if raised:
        for i,k in ((1,.47),(n//2+1,.32)):
            for layer in range(len(bands)-1):
                a=bands[layer]
                b=bands[layer+1]
                def raised_corner(j,a,i):
                    return a[i]+.072*(a[i]-pts[j])
                ear=raised_corner(layer,a,i)
                next_ear=raised_corner(layer+1,b,i)
                m.quad(c,ear,(1.-k)*ear+k*a[i+1],(1.-k)*next_ear+k*b[i+1],
                       next_ear,shine+.193)


def petiole(m,p,q,w,dye=LEAF):
    """Ridged, folded leaves with a light face and deep underside."""
    a,b=np.array(p),np.array(q)
    h,r=along(a,b)
    if r[2]<0:r=-r
    arc=a*.53+b*.47+r*w*.36
    for s in (-1,1):
        p1=arc+h*s*w
        p2=arc+h*s*w*.38+r*w*.73
        shine=.156+.066*s
        m.tri(dye,p1,p2,a,shine)
        m.tri(dye,p1,p2,b,shine+.135)
        m.quad(dye,p1,a,arc,b,shine-.174)
        m.quad(MOSS,a,p2,b,arc,shine-.034)


def sprout(m,at,r,phase):
    p=np.asarray(at)
    for k in range(6):
        a=k*tau/6+phase
        out=np.array([r*cos(a),r*sin(a),r*(.51+.91*sin(1.7*k))])
        petiole(m,p,p+out*(.82+.41*cos(k*2.7)),r*(.36+.07*sin(k*2)),MOSS if k%3 else LEAF)


def flower(m,at,size,axis):
    p=np.asarray(at)
    sky=unit(np.array(axis))
    r,s=along(p,p+sky)
    for j in range(5):
        a=j*tau/5+.14
        d=r*cos(a)+s*sin(a)
        o=np.cross(d,sky)
        end=p+size*(d+.31*sky)
        lip=p+size*(d*.62+.66*sky)
        for k in (-1,1):
            wing=lip+k*o*size*.342
            m.tri(PETAL,p,end,wing,.128-.09*k)
            m.tri(EYE,lip,end,wing,.289)
            m.tri(GLOW,p,lip,wing,.098)
    m.oval(EYE,p+size*sky*.55,np.array([.419,.419,.415])*size,.38,n=5,sides=3)


def lichen(m,at,r,d):
    p=np.asarray(at)
    sky=unit(np.array(d))
    x,y=along(p,p+sky)
    # A scalloped ledge of soft growth clings to the wood.
    for j in range(6):
        a=j*tau/6
        spot=p+r*(.67*x*cos(a)+.67*y*sin(a)+sky*.18)
        radius=r*(.45+.13*sin(1.37*j+.42))
        m.oval(LEAF if j%3==1 else MOSS,spot,np.array([1.,.817,.91])*radius,
               .177+.031*j,n=5,sides=3,smooth=False)
        if j%2==1:
            petiole(m,spot,spot+(x*cos(a)+y*sin(a)+sky*1.41)*radius*1.74,
                    radius*.71,LEAF)


def antler(m,s):
    m.bone=3 if s>0 else 4
    m.layer=7
    span=1. if s<0 else .883
    def horn(c,pts,gleam=.0):
        bough(m,c,[(x,y*s,h*span,w) for x,y,h,w in pts],gleam,n=7,raised=True)
    horn(OAK,[(-1,0,0,8),(-4,7,10,7),(-8,18,16,5.8),(-6,21,28,5),(-12,23,42,3.8),
             (-8,30,51,2),(-9,38,53,.086)],.028)
    horn(ASH,[(-7,21,22,4.4),(-12,32,28,3.4),(-15,36,39,2.6),(-11,44,43,.072)],.107)
    horn(ASH,[(-8,14,14,4.2),(-14,12,25,3.),(-9,8,36,2.),(-11,4,43,.085)],.057)
    horn(MOSS,[(-6.,11.,11.,3.2),(1.,13.,18.,2.34),(.0,11.,26.,.072)],.115)
    horn(ASH,[(-9.,22.,38.,2.8),(-17.,22.,46.,1.61),(-19.,19.,51.,.097)],.091)
    sprout(m,(-1.,3.*s,4.),7.11,.132)
    lichen(m,(-6.,15.*s,15.*span),6.37,(-.2,.6*s,.45))
    if s>0:
        crystal(m,(-10.,20.,28.*span),(-16.,14.,48.*span),4.56)
        sprout(m,(-12.,34.,34.*span),6.23,.52)
        flower(m,(-11.,35.,38.*span),4.21,(.81,1.,.65))
    else:
        crystal(m,(-9.,-21.,18.),(-4.,-29.,32.),4.19,color=MOSS,heart=LEAF)
        sprout(m,(-6.,-23.,26.),7.1,.23)
        flower(m,(-6.,-24.,29.),3.81,(.54,-1.,.92))
        sprout(m,(-11.,-36.,39.),5.12,.57)
        lichen(m,(-9.,-31.,49.),3.8,(.0,-.8,1.))


def heart(m):
    m.bone=0
    m.layer=4
    m.shell(OAK,[hoop(h,r,r*1.35,x,n=15) for x,h,r in [(-2.,-39.,11.),(-3.,-23.,15.4),
            (-3.,-1.,19.),(-1.,16.,22.),(-2.,28.,19.),(1.,41.,14.)]],-.088,caps=True)
    for j in range(15):
        u=(j+.5)*tau/15.
        shift=sin(u*3.1)
        stem=[]
        for i,(z,r,twist,gauge) in enumerate([(-44.,.57,-.16,.34),(-29.,.76,-.22,4.16),
                (-13.,.84,-.077,5.11),(-1.,.91,.132,5.32),(17.,1.09,.12,6.21),
                (26.,1.03,-.05,5.22),(39.,.864,.076,.91)]):
            a=u+twist
            stem.append((19.1*cos(a)*r-1.42,29.3*sin(a)*r,z+shift*(5. if i in (0,6) else 1.68),
                         gauge*(1.+.13*shift)))
        bough(m,OAK if j%3 else ASH,stem,.041+.096*cos(u*5.31),7,True)
        if j%3==1:
            theta=u+.146
            def knot(r,z,w):
                return (18.9*cos(theta)*r,28.4*sin(theta)*r,z,w)
            bough(m,MOSS,[knot(1.,13.,6.44),knot(1.37,27.,4.51),knot(1.48,43.,.21)],.024)
            sprout(m,knot(1.31,26.,0)[:3],8.3,u)
    # Back crest, splintered lightning scar and arched rib cage.
    for i in range(-2,3):
        x=-19.+i*i
        crystal(m,(x,8.*i,.0),(x-10.,11.*i,24.-2.*abs(i)),4.01+i%2,
                color=MOSS if i else PETAL,heart=LEAF if i else GLOW)
    lichen(m,(-21.,4.,22.),10.92,(-.84,.0,.61))
    lichen(m,(-20.,-13.,3.),6.11,(-.9,-.6,.01))
    flower(m,(-23.,9.,24.),5.27,(-.87,.31,1.))
    m.oval(VOID,(21.,.0,1.23),(5.,13.61,18.33),-.076,n=10,sides=6)
    for s in [-1,1]:
        for j in range(3):
            z=10.+j*8.
            bough(m,ASH,[(8.,24.*s,z,4.64),(17.,18.5*s,z-6.,4.2),(22.5,12.*s,z-15.,3.71),
                         (26.,(3.21+2.2*j)*s,z-25.,.32)],.062+.041*j,n=7,raised=True)
        for i in range(2):
            bough(m,PETAL,[(24.4,3.*s,-6.,1.61),(23.81,(8.+i)*s,6.+i*1.9,1.42),
                     (18.65,5.*s,14.+3.*i,.93),(15.,(1.+i)*s,25.+3.*i,.13)],.18,n=5)
    m.bone=5
    m.layer=9
    crystal(m,(.0,.0,-12.67),(2.6,.0,14.01),7.74,.23)
    for s in [-1,1]:
        bough(m,OAK,[(-3.33,8.2*s,11.,2.48),(.791,8.51*s,2.19,1.65),(1.2,5.4*s,-11.,.26)],.08)


def mask(m):
    m.bone=1
    m.layer=5
    m.oval(OAK,(-2.01,.0,4.68),(16.64,20.86,18.91),n=11,sides=6)
    m.oval(SHADOW,(9.12,.0,-.331),(9.08,17.41,16.55),-.097,n=10,sides=5)
    for j in range(-2,3):
        y=j*6.37
        x=-15.+.824*j*j
        bough(m,ASH,[(x+3,.56*y,-12.,2.54),(x,y,.0,4.94),(x+1.,y,14.,4.24),
                  (x-7.,y*1.24,25.+1.9*j,.23)],.122,n=6,raised=True)
    sprout(m,(-15.,5.,15.),10.25,.354)
    lichen(m,(-3.,9.,17.),10.71,(.21,.56,.81))
    for s in (-1,1):
        for i in range(3):
            h=7.15-4.*i
            bough(m,ASH if i!=1 else OAK, [(h,17.41*s,7.,4.31),(h+7.,(18.-i)*s,-3.,4.77),
                  (h+9.,(14.-i)*s,-13.,4.13),(12.-i,(10.-i*3)*s,-23.-abs(i-1)*3.,.14)],
                  .059,n=6,raised=True)
        bough(m,MOSS,[(19.58,2.3*s,4.92,3.4),(14.,10.*s,10.,4.76),
                     (7.,17.08*s,13.43,4.34),(-4.,25.*s,26.,.123)],.125,n=7,raised=True)
        bough(m,OAK,[(18.,4.*s,4.23,1.57),(13.,11.*s,7.36,2.31),
                      (5.,19.*s,13.16,.3)],.27,n=6)
        bough(m,ASH,[(6.,17.*s,-7.,3.42),(15.,12.*s,-12.,2.4),(21.,9.*s,-14.,.11)],.117)
        eye(m,(15.11,9.64*s,.287),(.94,.48*s,.04),(.43,-.91*s,-.461),6.64,2.85,
            glow=GLOW,pupil=False)
        # A strip of white-hot sap just visible beneath the iris.
        tuft(m,EYE,(18.57,5.42*s,-.81),(17.12,s*9.34,.0),(13.95,14.5*s,2.89),
             1.372,(1.,s*.31,.11),None,.463)
    bough(m,ASH,[(15.,0.,13.,5.3),(19.,0.,5.,4.32),(22.,0.,-5.,.53)],.097,n=7,raised=True)
    crystal(m,(13.,0.,8.81),(10.,.0,24.),5.12,.29)
    sprout(m,(2.,-7.,19.),8.91,.2)
    flower(m,(4.,-7.,24.),5.43,(1.,-.51,1.))
    m.bone=2
    m.layer=6
    m.oval(VOID,(6.31,0.,-.48),(7.,10.4,4.99),.024,n=8,sides=4)
    for j in range(-2,3):
        x=14.-.68*abs(j)
        bough(m,OAK if j%2 else ASH,[(x,4.*j,1.31,3.24),(x+1.6,4.*j,-4.,2.75),
                    (x+.41,3.52*j,-13.-6.73*cos(j*.89),.174)],.1,n=6,raised=True)


def log(m,k,s,arm,fore):
    m.bone=k
    m.layer=10 if arm else 8
    length=37. if arm else 30.
    breadth=1. if arm else .88
    stops=[(-.144,7.),(.0,9.26),(.31,11.86),(.78,11.),(1.,9.6),(1.08,6.33)]
    m.shell(OAK,[hoop(h*length,r*breadth,r*breadth,n=9) for h,r in stops],-.026,caps=True)
    for i in range(6):
        a=tau*i/6.4
        def p(t,w,b,r=1.):
            return ((10.8*cos(a+b)*r)*breadth,10.72*sin(a+b)*r*breadth,t*length,w)
        bough(m,ASH if i%2 else MOSS if i==3 else OAK,[p(-.092,2.,-.3,.64),
              p(.22,4.14,.186),p(.61,4.52,.1),p(.87,3.6,-.21),p(1.14,.09,-.25,1.13)],
              .038+.053*cos(a*3.1),n=5,raised=i%2==1)
    if fore:
        crystal(m,(6.12,8.*s,23.),(11.,13.*s,9.),4.51,.007)
        sprout(m,(-.5,-11.*s,25.),8.23,.23)
        bough(m,ASH,[(-9.,0.,11.,4.12),(-16.,.0,19.11,3.16),(-18.,.0,25.4,.15)],.141)
    elif arm:
        m.bone=6 if s==1 else 7
        m.oval(MOSS,(.0,.0,.0),(16.42,16.51,15.77),.154,n=10,sides=5)
        lichen(m,(8.03,s*11.,4.23),11.2,(.9,s,.44))
        for i in range(-1,2):
            bough(m,ASH if i else MOSS,[(6.*i,s*6.,7.,6.21),(9.*i,s*11.,17.,4.),
                  (14.*i,15.*s,23.+3.7*sin(i*1.12),.065)],.093,n=6)
        sprout(m,(5.,9.*s,9.),12.81,-.32)
        sprout(m,(-7.,9.*s,12.),10.79,.2)
        flower(m,(3.,15.*s,15.),4.11,(-.11,s,1.))
    else:
        sprout(m,(.53,7.*s,4.),8.91,.6)


def claw(m,k,s):
    m.bone=18+k
    m.layer=11
    m.oval(OAK,(.0,.0,.0),(13.01,15.5,10.72),.016,n=11,sides=5)
    bough(m,MOSS,[(-7.,-4.*s,6.,4.),(-3.,6.*s,9.28,3.8),(2.,13.*s,7.,.3)],.197)
    lichen(m,(-5.,7.*s,7.),6.1,(-.42,s,1.))
    for j in range(5):
        y=5.236*(j-2)*s
        bough(m,ASH,[(.0,y*.84,9.,3.42),(6.,y,5.,3.176),(13.,1.13*y,.0,.181)],.082,n=6)
        m.bone=20+k*5+j
        bough(m,ASH,[(.0,.0,.0,4.51),(6.1,y*.34,-6.,4.06),
                    (9.16,y*.63,-15.,3.063),(7.,y*.66,-21.5,.161)],.095,n=7,raised=True)
        m.bone=18+k
    m.bone=12+k
    m.layer=9
    m.oval(OAK,(.0,.0,9.7),(14.6,13.5,10.81),-.041,n=9,sides=4)
    for x,y in [(-17.,-10.),(-14.,12.),(18.,-14.),(18.,14.),(26.,3.)]:
        bough(m,ASH if x<0 else OAK,[(.0,.3*y,15.,8.4),(.73*x,y,8.61,5.62),
                 (x*1.12,y*1.14,2.,2.55),(1.27*x,1.2*y,.0,.084)],.116,n=7,raised=True)
    sprout(m,(2.,4.*s,18.),9.42,.24)
    lichen(m,(8.,s*7.,13.),8.87,(.66,s,1.))


def model():
    m=Model()
    m.splits={0:(2,[-17.,.0,15.,25.,32.]),1:(2,[-8.,1.,14.]),
              3:(2,[11.,21.,31.,41.]),4:(2,[11.,21.,31.,41.])}
    heart(m)
    mask(m)
    for i,s in enumerate([1,-1]):
        antler(m,s)
        for j in range(4):
            log(m,(8,10,14,16)[j]+i,s,j>=2,j%2==1)
        claw(m,i,s)
    assert {round(v[0,6]) for v in m.triangles}==set(range(30))
    return m
