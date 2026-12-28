"""Lumen, the little astronomer of the Quiet Garden.

A narrow fox's mask above a wide white ruff. Serrated rims around the
ears, a tiny floating bell, two constellations stitched into the brush.
The nineteen hoops in the plume share vertices across the joints.
"""
from math import cos,sin,pi,tau
import numpy as np
from goldsmith import Model,unit,ellipse
from opals import tuft,trunk
from raiment import cord,hoop,stone
from spectra import (SOOT,SHADOW,HIDE as RED,HORN as GOLD,ARMOR as BLUE,
                     HALF as BIB,GROUND as RUST,GEM as NIGHT,EYE as LENS,
                     DEEP as SOCK,WARM as PETAL,SURFACE as CREAM,GLOW)


def mask(m):
    m.bone=4
    m.layer=6
    trunk(m,[RUST,RED,RED,RED,RED,RED],[
        (-8.57,0,1.31,2.1,3.8),(-6.48,0,1.1,6.12,6.61),
        (-3.81,0,.81,8.48,7.88),(.0,0,.91,9.12,8.27),
        (4.39,0,.78,7.73,7.11),(6.9,0,.51,5.91,5.3),
        (8.12,0,-.52,4.44,3.15)],14,.103)
    # A two-colour muzzle with a short, almost triangular chin.
    m.oval(CREAM,(4.56,0,-3.1),(6.99,7.,4.11),.18,12,5)
    trunk(m,[BIB,CREAM,BIB],[(6.,0,-2.,5.63,3.72),(9.,0,-2.61,4.29,2.78),
                             (11.11,0,-2.56,3.12,2.25),(13.66,0,-2.06,1.36,1.41)],10,.209)
    tuft(m,RED,(5.66,0,2.46),(8.64,0,1.38),(13.28,0,-1.69),2.13,(0,0,1),BIB,.171)
    trunk(m,SOCK,[(12.04,0,-1.74,2.17,1.53),(13.48,0,-1.62,2.1,1.31),
                  (14.69,0,-1.7,.76,.58)],8,-.275,False)
    cord(m,NIGHT,[(12.64,-1.23,-.33),(13.12,-.14,-.098),(13.91,.73,-.51)],.43,.275,4)
    for s in [-1,1]:
        f=lambda x,y,z:(x,s*y,z)
        for k in range(3):
            tuft(m,RUST if k==0 else BIB,f(4.91-k,4.3,.12-1.6*k),
                 f(1.,8.06,.61-2.27*k),f(-7.3+k*1.61,11.02-.88*k,.15-3.04*k),
                 3.21-k*.36,f(.3,.88,.4),BIB,.15)
        tuft(m,CREAM,f(7.04,3.75,.41),f(5.58,6.82,-.51),f(-2.39,10.18,.15),2.03,
             f(.61,.71,.3),CREAM,.253)
        cord(m,SOCK,[f(12.88,.5,-3.62),f(10.27,3.6,-4.21),f(7.65,5.54,-3.41)],
             [.21,.47,.12],-.206,4)
        # Clear black arc still reads when the eye closes.
        cord(m,SHADOW,[f(7.73,4.66,1.74),f(5.79,6.76,.94),f(4.12,7.82,1.15),f(1.7,9.15,2.57)],
             [.408,.771,.77,.13],-.06,4)
        tuft(m,RUST,f(6.31,4.03,4.1),f(4.02,6.59,4.59),f(-1.41,8.94,5.14),
             1.53,f(.5,.8,.39),BIB,.031)
        cord(m,BIB,[f(6.73,4.65,4.2),f(4.77,6.02,4.41),f(4.,6.73,4.11)],
             [.4,.634,.15],.334,4)
        for j in range(2):
            tuft(m,RED,f(.4,2.+j*3.23,6.8),f(-3.72,2.34+j*3.23,8.-j*1.5),
                 f(-9.01,2.73+j*3.23,8.-j*2.15),1.84,(0,0,1),RUST,.137)
    stone(m,(5.78,0,6.11),(.711,0,.7),2.56,1.83,LENS,NIGHT)


def ears(m,i,s):
    m.layer=7
    m.bone=5+i
    f=lambda x,y,z:np.array((x,y*s,z))
    # Dish the pinna and leave the top third dark. The pearl tuft
    # sits in front of the pink lining, the darker rim behind it.
    tip=f(-4.83,4.56,12.81)
    edge=[f(1.84,-4.42,-.19),f(.46,-3.83,4.75),f(-2.,-.65,9.19),tip,
          f(-3.31,5.11,7.7),f(-1.03,4.31,1.17),f(1.06,2.33,-1.36)]
    c=f(.34,.79,3.76)
    rim=[c+(v-c)*.75+f(.74,.0,.0) for v in edge]
    seam=[c+(v-c)*.59+f(.55,.0,.0) for v in edge]
    m.shell([SOCK,RED],[edge,rim,seam],-.074,smooth=False)
    m.fan(PETAL,seam,.056,c)
    back=f(-3.71,.76,4.4)
    for k,j in enumerate(edge):
        m.tri(RED if k not in [1,2,3] else SOCK,j,edge[(k+1)%len(edge)],back,.04)
    tuft(m,CREAM,f(.22,.0,-1.56),f(2.17,-.41,.84),f(.16,1.96,5.32),
         1.829,f(1.,0.,.04),BIB,.271)
    cord(m,BIB,[f(.411,-3.84,1.84),f(-1.16,-2.71,6.12),f(-2.56,.34,9.21)],
         [.39,.71,.17],.239)
    m.tri(BIB,f(-4.047,1.66,4.28),f(-3.59,-1.4,5.41),f(-3.732,1.43,7.47),.286)
    if i==1:
        ring=ellipse(f(-1.43,4.78,3.87),(0,1.41,0),(0,0,1.51),9)
        cord(m,GOLD,list(ring)+[ring[0]],.43,.079,4)


def eyes(m,i):
    # Local X points out of the socket. Fold in Z for the blink,
    # leaving a single dark lid on the cheek in the sleeping pose.
    m.layer=8
    m.bone=7+i
    m.oval(SHADOW,(.0,0.,.0),(1.08,2.59,2.09),-.222,11,5)
    m.oval(LENS,(.837,.0,.0),(.713,1.61,1.734),.246,10,5)
    m.oval(SOOT,(1.298,.0,.191),(.441,.862,1.396),-.16,8,4)
    m.oval(CREAM,(1.684,-.439,1.02),(.31,.787,.77),.612,7,3)
    m.oval(GLOW,(1.463,.19,-1.033),(.254,.73,.583),.556,7,3)


def chest(m):
    m.bone=0
    m.layer=5
    trunk(m,[RUST,RED,RED,RUST],[(.0,0,-.88,6.75,8.41),(4.2,0,-.56,7.45,8.86),
          (12.,0,0.,7.53,8.23),(18.,0,-.95,7.77,9.48),(23.,0,-1.11,7.29,9.09)],10,.079)
    m.oval(BIB,(12.3,.0,-5.7),(9.72,5.89,3.27),.181,9,4)
    for s in [-1,1]:
        for i in [0,1]:
            tuft(m,RED,(19.,s*(2.85+i*.51),5.91),(13.,s*(3.46+i*3.),6.17-2.5*i),
                 (2.12,s*(5.72+i*2.),6.28-3.54*i),2.01,(0,s*.31,1),BIB,.056)
    m.bone=2
    m.oval(RED,(.0,.0,-1.71),(8.97,8.,9.26),.012,10,5)
    m.bone=1
    m.oval(RED,(.0,.0,-2.12),(8.9,7.82,9.),.13,10,5)
    m.bone=3
    m.layer=9
    m.shell([BIB,CREAM,RED,RED],[hoop(-12.,4.35,5.6,-2.),hoop(-8.,8.17,8.36,-1.),
            hoop(-3.79,9.,8.87),hoop(1.16,7.26,7.43),hoop(6.,6.1,5.27,3.)],.144,caps=True)
    for s in [-1,1]:
        for i in range(4):
            tuft(m,CREAM,(6.4-2.15*i,4.*s,-3.),(6.31-i*3.17,(6.52+.71*i)*s,-5.67),
                 (4.34-i*3.56,(6.56+.96*i)*s,-13.7+1.62*i),2.736,(1,.4*s,-.2),BIB,.191)
    tuft(m,BIB,(5.,0,-3.),(8.06,0,-7.),(4.12,0,-16.),4.34,(1,0,0),CREAM,.193)
    m.shell([NIGHT,BLUE,GOLD,BLUE,NIGHT],
            [hoop(z,r,r+.51) for z,r in [(-5.,8.92),(-4.15,9.79),(-3.31,9.53),(-2.18,9.46),(-.98,9.04),(-.76,8.42)]],
            .122)
    m.bone=9
    m.layer=10
    m.shell([GOLD,SOCK,GOLD,GOLD],[hoop(-2.61,1.31,1.31,n=7),hoop(-1.39,2.21,2.21,n=7),
         hoop(-.44,2.27,2.27,n=7),hoop(1.33,1.82,1.84,n=7),hoop(2.13,.71,.71,n=7)],.105,caps=True)
    stone(m,(1.113,0.,.11),(1.,0.,.11),1.67,1.39,LENS,GOLD)
    cord(m,GOLD,[(0,0,1.68),(-.39,.0,5.91)],.61,.14)


def limbs(m,k):
    front=k<2
    m.layer=11+(k&1)
    m.bone=10+k*4
    def bone(pal,rows,shine=.0):
        m.shell(pal,[hoop(z,r,r*.79,n=8) for z,r in rows],shine,caps=True)
        m.bone+=1
    bone([RUST,RED,RED],[(-1.4,2.62),(2.3,4.17),(7.81,5.39 if front else 6.29),(11.3,4.21)],.024)
    bone([SOCK,RUST,RED],[(-.7,2.1),(4.2,2.63),(7.,3.84),(10.7,3.47)])
    bone([SOCK,SOCK,RUST],[(.0,1.66),(1.99,1.98),(4.,2.15),(7.3,2.51)],-.11)
    m.oval(SOCK,(.45,0.,1.66),(3.3,2.23,1.88),-.122,8,4)
    for y in [-1.23,.0,1.23]:
        m.oval(SOCK,(2.14-.463*abs(y),y,1.09),(1.99,.91,1.21),-.136,6,3)


def plume(m):
    # Shared rings keep the silhouette unbroken on the inside of a curl.
    # Joint n is authored at x=2.7*n and moves its own cross section.
    m.layer=13
    radius=[]
    for j in range(19):
        u=j/18.
        radius.append(2.24+6.84*sin(pi*u)**.872+.36*sin(u*tau*2.))
    radius[-3:]=[4.72,2.3,.165]
    for j in range(18):
        m.bone=26+j
        def ring(k):
            wire=ellipse((2.7*k,0,0),(0,radius[k],0),(0,0,.953*radius[k]),12)
            for i,p in enumerate(wire):
                p[0]+=(i%2-.5)*(.237 if k in [0,18] else 2.013)
            return wire
        a,b=ring(j),ring(j+1)
        for i in range(12):
            q=(i+1)%12
            paint=RED if j<=7 else RUST if j<=9 else CREAM if j<12 else NIGHT
            if j<8 and i in [7,8,9,10]:paint=RUST
            gleam=[.093,.138,.071,.016,.147,.117,.086][(i+j//5)%7]
            for t,axis in [([a[i],a[q],b[i]],(j,j,j+1)),([b[i],a[q],b[q]],(j+1,j,j+1))]:
                slope=(radius[j]-radius[j+1])/2.7
                n=[unit(np.array((slope,p[1]/radius[k],p[2]/radius[k]))) for k,p in zip(axis,t)]
                m.tri(paint,*t,gleam,n)
                m.triangles[-1][:,6]=np.array(axis)+26
    m.bone=44
    m.fan(NIGHT,b,.173)
    for i,angle,size in [(12,.391,1.13),(13,1.42,.84),(13,2.54,.56),(12,4.,1.34),
                         (14,.14,.67),(14,1.94,.97),(15,.52,1.12),(15,2.67,1.29),
                         (16,.96,.75),(16,1.93,.7),(15,4.67,.66),(17,3.22,.93)]:
        m.bone=26+i
        up=np.array((0,cos(angle),sin(angle)))
        tangent=np.array((0,-sin(angle),cos(angle)))
        point=np.array((2.7*i,.0,.0))+up*(radius[i]+.117)
        star=ellipse(point,(size*1.019,0.,0.),tangent*size,4)
        m.fan(GLOW,star,.529,point+up*.35)
        if size>1.1:
            m.tri(CREAM,point+tangent*.496+up*.167,point+up*.38,point+np.array((2.31,0,0)))


def model():
    m=Model()
    mask(m)
    for i in range(2):
        ears(m,i,1-2*i)
        eyes(m,i)
    chest(m)
    for k in range(4):limbs(m,k)
    plume(m)
    return m
