"""Mara, Sena and Orso at their work.

The upper arm, cuff, fingers and object in the left hand are four
independent solids. The headwear, earrings, wrists and boots have
different fittings on either side. Each paper leaf hinges from the
fold resting on the open right palm. Pose with keeper.gd.
"""
from math import sin,cos,pi,tau
import numpy as np
from goldsmith import Model,ellipse,unit,sample
from opals import tuft,trunk
from raiment import cord,hoop,stone
import atelier as a
import post as p
from spectra import (SOOT as INK, SHADOW as SHADE, HIDE as SKIN, HORN as GOLD,
                     ARMOR as STEEL, GUM as CHEEK, FLINT as CLASP, HALF as COAT,
                     GROUND as HAIR, GEM as GLASS, EYE as CORE, ENAMEL as BONE,
                     DEEP as LEATHER, WARM as TRIM, THREAD as LINEN, SURFACE as APRON,
                     SILVER, INLAY as WAX, TEETH as LEAF, GLOW as LIGHT)


def colours():
    for i in range(3):
        iris=(p.SURF,p.PLUME,a.INDIGO)[i]
        yield [[a.INK]*8,a.PITCH,p.SKIN[i],a.BRASS,a.STEEL,a.FLESH,a.BRASS,p.COAT[i],
               p.HAIR[i],iris,p.AUREATE,a.BONE]+[a.PITCH]*12+[
                   a.LEATHER,p.TRIM[i] if i!=2 else a.VELVET,p.CANVAS,p.APRON,a.SILVER,a.RUBY,p.SURF,a.BONE]


def gem(m,pos,side,h,w,colour=GLASS,up=(0,0,1)):
    stone(m,pos,side,h,w,colour,GOLD,up)


def loop(m,colour,wire,width,light=.0):
    cord(m,colour,[*wire,wire[0]],width,light,4)


def lantern(m):
    # The bail swings through the hole formed by the thumb and fingers.
    m.bone=20
    m.layer=14
    cord(m,LEATHER,[(.0,-5.,-11.),(.0,-6.,-4.),(.0,-4.,.0),(.0,4.,.0),
                    (.0,6.,-4.),(.0,5.,-11.)],.816,.113)
    m.shell([GOLD,SHADE,GOLD,CLASP,GOLD,CLASP],[
        hoop(z,r,r,n=8) for z,r in [(-33.,.4),(-30.,2.83),(-28.,2.4),(-25.,6.05),
                                    (-24.,6.11),(-23.3,5.71),(-22.8,5.9)]],.113,caps=True)
    m.shell([GOLD,CLASP,STEEL,GOLD,CLASP,GOLD],[
        hoop(z,r,r,n=8) for z,r in [(-13.1,7.96),(-12.2,8.17),(-11.67,7.94),
                                    (-8.02,3.257),(-7.23,1.3),(-6.13,1.41),(-5.3,.26)]],
        .164,smooth=False,caps=True)
    for i in range(8):
        def at(r,z,a=i*tau/8):
            return np.array([r*cos(a),r*sin(a),z])
        m.quad(CORE,at(5.43,-23.),at(5.43,-23.,(i+1)*tau/8),
               at(7.11,-13.,(i+1)*tau/8),at(7.11,-13.),.639-.092*(i%2))
        cord(m,CLASP,[at(5.57,-23.7),at(7.34,-13.),at(6.7,-11.92)],[.654,.71,.533],-.051,4)
        cord(m,GOLD,[at(1.63,-6.8),at(7.31,-11.79),at(8.17,-12.1)],[.38,.67,.81],.184,4)
        m.tri(LIGHT,at(5.85,-21.6,i*tau/8+.17),
              at(6.95,-14.,i*tau/8+.202),at(6.87,-14.,i*tau/8+.37),.546)


def rosette(m,pos,normal,radius):
    center=np.array(pos)
    facing=unit(normal)
    across=unit(np.cross(facing,(0,0,1)))
    up=unit(np.cross(across,facing))
    for i in range(7):
        a=tau*i/7
        side=cos(a)*across+sin(a)*up
        left=-sin(a)*across+cos(a)*up
        q=center+radius*(.54*side+.141*facing)
        crown=ellipse(q,side*(radius*.47),left*(radius*.36),8)
        m.fan(TRIM,crown,.24,q+facing*radius*.42)
        m.fan(WAX,crown,.033,q-facing*radius*.31)
        m.tri(LIGHT,crown[0],q+.335*radius*facing,crown[7],.379)
    m.oval(CORE,center+facing*radius*.336,(radius*.345,)*3,.391,8,4)


def bloom(m):
    m.bone=20
    m.layer=14
    cord(m,LEAF,[(.0,-.8,-11.3),(.0,.0,-3.1),(.0,.0,2.),(.1,-2.14,10.),(.0,-2.,17.)],
         [.278,.966,1.16,.986,.9],.145,5)
    for s in [-1,1]:
        tuft(m,LEAF,(.0,.0,4.-s),(.647,s*4.-1.,7.-s),(-.66,s*8.-.87,12.-s),3.12,
             (.87,.0,.67),LEAF,.149)
    rosette(m,(.0,-2.,17.),(.78,-.18,.625),7.81)


def hammer(m):
    # Forged peen, inset ferrule and separate replaceable felt stop.
    m.bone=20
    m.layer=14
    m.shell([GOLD,LEATHER,APRON,LEATHER,GOLD,LEATHER,GOLD],[
        hoop(z,r,r,n=9) for z,r in [(-10.,1.26),(-8.79,1.98),(-6.9,1.76),
             (.0,1.42),(6.37,1.34),(6.96,1.26),(14.6,1.14),(16.76,1.91)]],.107, caps=True)
    for s in [-1,1]:
        cord(m,CLASP,[(s*1.471,.0,-7.),(s*1.4,.0,7.)],.32,.19,4)
    trunk(m,[CLASP,GOLD,SHADE,CLASP,GOLD,LEATHER,SILVER],
          [(x,0,18.,r,r) for x,r in [(-9.,1.11),(-5.,2.571),(-3.48,2.77),(-2.39,3.12),
                                     (2.31,3.12),(4.14,1.92),(4.86,3.43),(8.,3.43)]],9,.123)
    m.oval(BONE,(8.,.0,18.),(1.29,3.12,3.12),.065,8,4)
    for s in [-1,1]:
        gem(m,(0,2.57*s,18.),(0,s,0),2.52,2.1,TRIM)


def letters(m):
    # A little gilt key on the left leaf and the red wax on the back.
    for i,s in enumerate([1,-1]):
        m.layer=15
        m.bone=21+i
        for k in [-1,1]:
            x=.205*k
            m.quad(BONE,(x,0,-.6),(x,8.73*s,-.6),(x,9.54*s,12.99),(x,0,12.4),
                   .352+.089*s+.034*k)
            m.tri(LIGHT,(x,0,12.4),(x,9.54*s,12.99),(x,6.42*s,13.71),.38)
        m.quad(LINEN,(-.205,0,12.4),(-.205,9.54*s,12.99),(.205,9.54*s,12.99),(.205,0,12.4),.178)
        for k,w in enumerate([3.62,5.63,4.87,4.91]):
            h=k*2.18+3.16
            m.quad(APRON,(-.25,1.74*s,h),(-.25,(1.74+w)*s,h+.31),
                   (-.25,(1.74+w)*s,h+.874),(-.25,1.74*s,h+.524),-.038)
        if i==0:
            m.oval(WAX,(.34,4.83,6.24),(.64,2.63,2.57),.138,8,4)
            gem(m,(.84,4.83,6.24),(1,0,0),1.79,1.26,TRIM)
        else:
            m.quad(GOLD,(.26,-1.,10.),(.26,-8.,10.4),(.26,-8.,11.),(.26,-1.,10.6),.17)
            gem(m,(.12,-4.41,6.),(1,0,0),3.,1.94,GLASS)


def eyes(m,i,k):
    m.bone=3+k
    m.layer=12
    s=1-2*k
    # The whites stop inside the lid. The eyelid closes as a whole,
    # leaving a curved stroke in the underlying face when shut.
    m.oval(SHADE,(.0,.0,.0),(.72,2.638,1.79),-.27,9,4)
    m.oval(LIGHT,(.395,.0,-.21),(.589,2.305,1.318),.388,9,4)
    m.oval(INK,(.89,-s*.2,-.057),(.457,1.42,1.582),-.128,8,4)
    m.oval(GLASS,(1.27,-s*.218,-.661),(.181,.974,.639),.2,7,3)
    m.oval(LIGHT,(1.379,.328,.518),(.241,.686,.739),.685,6,3)
    cord(m,SHADE,[(.45,-s*1.78,1.12),(.73,s*.5,1.537),(.19,s*2.15,1.273),
                  (-.73,s*3.49,1.752 if i!=2 else .567)],[.39,.62,.65,.103],-.216,4)


def face(m,i):
    m.bone=2
    m.layer=11
    r=[1.,.976,1.124][i]
    m.shell(SKIN,[hoop(z,x,d*r,dx,n=16) for z,x,d,dx in [
        (-10.,2.21,3.8,5.),(-8.98,5.1,6.53,3.56),(-6.59,7.23,9.12,2.21),
        (-3.15,8.52,10.48,1.427),(.0,9.27,10.712,1.11),(2.81,9.61,10.84,1.192),
        (6.14,9.68,10.36,.71),(9.82,7.51,8.65,-.1),(10.87,3.25,4.59,-.3)]],.319,caps=True)
    # A short bridge and turned-up nose, warm cheeks under the eyes.
    m.oval(SKIN,(10.11,.0,-.76),(1.54,1.36,3.27),.191,8,4)
    m.oval(SKIN,(11.43,.0,-1.31),(1.39+i*.32,1.476+i*.34,1.454),.287,8,4)
    m.tri(LIGHT,(12.54,.35,-.67),(12.48,-.77,-.73),(12.83,-.4,-1.53),.33)
    cord(m,APRON,[(10.,-2.65,-4.41),(10.184,-1.,-5.),(10.21,.73,-5.),(9.86,2.71,-4.57)],
         [.2,.534,.514,.116],-.258,4)
    cord(m,SKIN,[(9.882,-1.541,-5.58),(10.,.063,-5.74),(9.762,1.385,-5.52)],
         [.169,.498,.14],.37,4)
    m.oval(HAIR,(-2.51,.0,1.02),(10.38,11.86*r,12.91),.017,12,6)
    m.oval(HAIR,(-.857,.0,7.59),(10.73,11.61*r,6.75),.057,12,5)
    for s in [1,-1]:
        def f(x,y,z):
            return np.array([x,s*y*r,z])
        m.oval(SKIN,f(.37,10.72,-1.21),(2.76,1.928,3.6),.171,8,4)
        m.oval(CHEEK,f(1.48,12.02,-1.21),(1.24,.86,1.928),.036,7,3)
        cord(m,HAIR if i==2 else SHADE,[f(10.5,2.24,4.65),f(9.82,4.496,5.11),
             f(8.336,6.889,5.05),f(7.5,7.86,4.32)],
             [.55,.69,.539,.106] if i!=2 else [1.,1.43,1.16,.19],.126 if i==2 else -.054,5)
        cord(m,APRON,[f(10.37,2.56,1.78),f(9.764,4.84,1.026),f(8.4,6.93,2.027)],
             [.267,.574,.259],-.239,4)
        cord(m,CHEEK,[f(9.63,3.45,-1.24),f(9.2,5.26,-1.15),f(8.1,6.81,-.728)],
             [.167,.526,.21],.081,4)
        if i==0:
            for h,y in enumerate([4.23,6.,5.6]):
                m.oval(APRON,f(10.126-.041*y*y,y,-2.61+.56*(h%2)),(.39,.383,.333),-.12,5,3)
        for k in range(3):
            tuft(m,HAIR,f(-8.6+k*2.3,5.12+k*1.67,6.),f(-9.46+k*3.,6.81+k*1.98,-1.8),
                 f(-9.67+k*3.61,5.03+k*2.4,-10.4-k*.571),
                 3.78,(-.661,.51*s,.11),HAIR,.031)
        if i!=2:
            tuft(m,HAIR,f(4.6,6.66,9.03),f(5.2,9.42,4.71),f(3.784,10.6,-4.32),
                 3.214,(.37,.81*s,.02),HAIR,.108)
    if i==0:tam(m)
    elif i==1:chignon(m)
    else:spectacles(m)
    for k in range(2):
        eyes(m,i,k)
        if i!=2:
            m.bone=25+k
            m.layer=13
            loop(m,GOLD,ellipse((0,0,-2.9),(1.042,1.933,0),(0,0,3.28),10),.469,.133)
            if i==1:
                gem(m,(0,0,-8.),(1,.4*(1-2*k),.0),2.71,1.55,TRIM)


def tam(m):
    # Rolled felt brim with a russet feather pinned over the right ear.
    for j in [-1,0,1]:
        tuft(m,HAIR,(7.39,j*4.+1.78,8.027),(9.56,j*4.,6.8),
             (10.68,j*4.-3.,4.35+j*.59),2.65,(1.,.0,.43),HAIR,.065)
    m.shell([SHADE,COAT,GOLD,TRIM,COAT,COAT,COAT],[
        hoop(z,x,y,dx,dy,18,lambda q:.92*cos(q)+1.2*sin(q)) for z,x,y,dx,dy in [
            (7.12,10.,11.1,.0,.0),(7.63,12.73,14.18,.0,.0),(8.56,12.49,14.02,.0,.0),
            (9.187,12.03,13.62,.0,.0),(11.81,11.756,13.46,.0,.0),
            (13.624,12.84,14.3,-1.32,1.79),(17.182,11.18,13.18,-2.82,2.611),
            (19.8,5.46,7.58,-3.798,3.47)]],.071,caps=True)
    # Two alternating rows of fine russet thread on the sloping brim.
    for j in range(23):
        t=tau*j/23.
        points=[]
        for d in [t,t+.082]:
            points.append((12.37*cos(d),13.989*sin(d),10.18+.92*cos(d)+1.2*sin(d)))
        cord(m,GOLD,points,.363,.161,4)
    for j in range(6):
        t=tau*j/6.
        h=.92*cos(t)+1.2*sin(t)
        cord(m,COAT,[(-1.32+12.91*cos(t),1.79+14.46*sin(t),h+13.64),
              (-2.82+11.336*cos(t),2.612+13.4*sin(t),h+17.248),
              (-3.81+5.52*cos(t),3.49+7.86*sin(t),h+19.89),
              (-3.76,3.52,20.11)],[.784,.824,.646,.143],.217 if j%2 else -.096,5)
    cord(m,GOLD,[(-7.19,7.4,19.1),(-7.47,8.,21.18)],.96,.144)
    gem(m,(6.82,11.62,9.47),(.609,.82,.22),4.6,3.23)
    m.bone=5
    m.layer=13
    tuft(m,WAX,(.0,.0,.0),(-2.7,4.51,9.56),(-12.2,7.41,19.3),3.49,
         (1.,.62,.37),CORE,.194)
    cord(m,LIGHT,[(.0,.0,.0),(-.83,6.21,9.58),(-5.71,7.377,15.46),(-12.2,7.41,19.3)],
         [.64,.427,.381,.097],.222,4)
    for j in [1,2,3]:
        m.tri(CORE,(-.71-2.*j,4.69+j,6.+j*2.79),(-2.-j*2.,5.46+j,6.4+j*2.79),
              (-6.-j*2.,3.12+j,11.62+j*2.),.274)


def chignon(m):
    m.oval(HAIR,(-6.18,-1.79,15.17),(9.491,10.225,8.523),.019,12,5)
    for j in range(8):
        t=tau*j/8
        m.oval(HAIR,(-6.13+7.13*cos(t),-1.6+7.66*sin(t),16.+.61*sin(t*3.)),
               (3.85,4.03,6.423),.047+.051*(j%3),8,4)
    for s in [-1,1]:
        for j in range(3):
            m.oval(HAIR,(5.+1.124*j,s*(8.12-j*2.19),6.4+1.01*j),(4.071,4.14,3.89),.079*j,8,4)
        cord(m,GOLD,[(10.4,.0,6.89),(9.61,6.4*s,8.327),(4.61,11.81*s,9.871),
              (-2.44,12.3*s,9.251),(-7.61,10.37*s,7.789)],.621,.159)
    gem(m,(10.732,.0,5.36),(1.,0.,.16),2.5,1.517,TRIM)
    rosette(m,(4.,10.4,9.79),(.683,.816,.256),5.41)
    rosette(m,(.13,11.857,5.01),(.562,.883,.04),3.496)
    cord(m,GOLD,[(-8.,8.37,10.17),(-3.52,-16.2,18.109)],.781,.125)
    gem(m,(-3.52,-16.2,18.109),(.74,-.783,.0),3.712,2.364,TRIM)
    m.bone=5
    m.layer=13
    for s in [-1,1]:
        cord(m,GOLD,[(.0,.0,.0),(s*1.73,.0,-5.),(s*1.24,.0,-9.6-s*1.76)],.334,.19,4)
        m.oval(LIGHT,(s*1.24,.0,-9.6-s*1.76),(1.,1.1,1.36),.302,6,3)


def spectacles(m):
    m.shell([LEATHER,APRON,GOLD,TRIM,TRIM],[
        hoop(z,x,y,dx,n=16) for z,x,y,dx in [(6.,12.,13.41,.0),(7.21,12.35,13.87,.0),
        (9.,12.11,14.,-.15),(9.59,12.14,14.1,-.28),(15.56,10.46,11.978,-1.58),
        (18.16,7.78,7.73,-2.3)]],.059,caps=True)
    for j in range(6):
        t=tau*j/6.
        cord(m,APRON if j%2==0 else GOLD,[(r*cos(t)+dx,1.108*r*sin(t),z)
             for r,z,dx in [(12.23,9.78,-.31),(10.661,15.77,-1.58),
                             (7.84,18.19,-2.31),(1.4,18.37,-2.31)]],
             [.72,.49,.547,.63],-.05,4)
    m.oval(CLASP,(-2.39,0.,18.75),(2.56,2.38,1.197),.185,8,4)
    for s in [-1,1]:
        def g(x,y,z):
            return (x,y*s,z)
        tuft(m,HAIR,g(1.,11.,2.),g(3.,11.,-4.),g(5.62,8.15,-11.),4.57,
             (.59,.84*s,.11),HAIR,.014)
        for i in range(3):
            tuft(m,HAIR,g(5.2+i*1.45,7.-i*2.51,-4.3),g(8.21+i*1.18,7.31-i*2.267,-10.36),
                 g(11.45+i*.89,7.83-i*2.41,-15.08-i*2.413),4.72-i*.37,
                 (.88,.55*s,.0),SILVER,.061+i*.019)
        tuft(m,HAIR,g(10.87,.0,-3.61),g(12.021,4.63,-3.82),g(8.84,9.73,-6.53),
             2.71,(.91,.37*s,.33),SILVER,.211)
        # Smoked lenses recessed in a concave brass rim.
        center=np.array(g(10.62,5.392,10.81))
        d=unit((1.,s*.327,.23))
        across=unit(np.cross(d,(0,0,1)))
        up=unit(np.cross(across,d))
        m.shell([LEATHER,GOLD,CLASP,GLASS],[
            ellipse(center+d*z,across*r,up*r,12) for r,z in
            [(5.43,-1.26),(5.5,.4),(5.,1.46),(4.29,1.27),(4.12,.91)]],.031)
        m.fan(GLASS,ellipse(center+d*.94,across*4.18,up*4.18),-.16,center+d*1.32)
        m.tri(LIGHT,center+d*1.46+up*2.6,center+d*1.5+up*1.86+across*2.58,
              center+d*1.5+across*3.34,.427)
        m.oval(CORE,center+d*1.68+across*1.407+up*2.0,(.58,.65,.54),.62,6,3)


def boots(m,i,k):
    s=1-2*k
    m.layer=4+k
    m.bone=8+3*k
    # Greaves under a long, divided coat. The brass hooks and the
    # narrow panel over the shin help distinguish rear from profile.
    r=(1.,.823,1.187)[i]
    m.shell([SHADE,STEEL,STEEL,SHADE],
            [hoop(z,x*r,x*r,n=8) for z,x in [(-2.,4.11),(1.,4.56),(11.,5.46),(17.,6.17),(22.,5.91)]],
            -.116,caps=True)
    m.bone+=1
    m.shell([SHADE,LEATHER,LEATHER,LEATHER,GOLD,APRON,STEEL],
            [hoop(z,x*r,x*r,n=9) for z,x in [(-1.,3.91),(1.6,4.19),(5.14,3.83),(10.,4.381),
              (12.57,5.11),(13.51,5.24),(14.91,4.671),(19.8,4.1)]],.008,caps=True)
    cord(m,APRON,[(3.48*r,1.441*r*s,.0),(3.7*r,1.94*r*s,6.1),(4.36*r,2.52*r*s,12.6)],
         [.84,1.,1.16],.14,4)
    for h in [4.57,8.35]:
        cord(m,LINEN,[(4.21*r,-2.16*s,h),(4.78*r,.0,h+.871),(4.08*r,2.282*s,h+1.441)],
             .538,.077,4)
    m.bone+=1
    m.shell([SHADE,SHADE,GOLD,LEATHER,LEATHER],
            [hoop(z,x*r,y*r,dx,n=10) for z,x,y,dx in [(.0,7.99,4.43,3.93),(.8,8.18,4.93,3.992),
              (1.7,8.27,5.,4.125),(2.54,8.174,4.917,4.182),(5.24,7.741,4.576,3.845),
              (8.3,4.21,3.96,-.12)]],-.063,caps=True)
    m.shell([LEATHER,STEEL if i==0 else APRON,GOLD],[
        [(dx+x*r*cos(t),y*r*sin(t),z) for t in np.linspace(-1.12,1.12,9)] for z,x,y,dx in [
            (1.96,8.35,5.1,4.36),(3.1,8.45,5.06,4.24),(4.9,8.01,4.881,4.07),
            (5.66,6.53,4.57,3.78)]],.019,closed=False)
    m.oval(APRON,(-.24,.0,7.),(4.942*r,4.733*r,1.62),.031,8,3)
    cord(m,GOLD if i==0 else LINEN,[(8.46,-3.967,2.31),(7.22,-2.83,5.34),(6.45,.0,6.5),
         (7.41,2.931,5.49),(8.123,3.862,2.452)],.604,.171,4)


def skirt(m,i):
    m.bone=1
    m.layer=6
    r=[1.,.953,1.208][i]
    length=[26.6,40.5,26.421][i]
    def flare(h,d=.0):
        width=10.82+r*2.+(5.2+6.6*(i==1))*h
        depth=8.37+r*2.+(3.9+5.1*(i==1))*h
        ring=hoop(1.38-h*length,depth+d,width+d,-2.34*h,n=32)
        for k,pt in enumerate(ring):
            t=tau*k/32.
            front=max(.0,cos(t))
            if i==0:pt[2]+=21.*front**2*h-2.57*h*max(.0,-cos(t))
            elif i==2:pt[2]+=h*6.41*(1.-abs(cos(t)))
            else:pt[2]+=2.71*h*front**5
            pt[:2]*=(1.-h*.119*(k%2))
            pt[2]+=h*1.21*sin(5.*t)
        return ring
    m.shell([TRIM,COAT if i!=2 else SHADE,COAT if i!=2 else SHADE,TRIM,GOLD,TRIM],
        [flare(h) for h in [.0,.127,.53,.868,.917,.944,1.]],.023,smooth=False,caps=True)
    if i==0:
        for j in [3,5,8,13,16,19,24,27,29]:
            t=tau*j/32.
            cord(m,LEAF,[flare(q,.77)[j] for q in [.058,.738,.927]],
                 [.16,.622,.71],.237,4)
            gem(m,flare(.828,1.03)[j],(cos(t),sin(t),.203),1.975,1.165,CLASP)
    if i!=0:
        q=6 if i==1 else 4
        def piece(h,d=.0):
            cloth=flare(h,d)
            return np.concatenate([cloth[-q:],cloth[:q+1]])
        m.shell([APRON if i==2 else TRIM,APRON if i==2 else TRIM,GOLD,TRIM],
            [piece(h,.741) for h in [.032,.48,.906,.952,1.024]],.106,smooth=False,closed=False)
        for j in [0,-1]:
            cord(m,GOLD,[piece(h,1.04)[j] for h in [.053,.49,.82,1.]],.712,.082)
    if i==1:
        for j in [2,6,9,13,16,19,23,26,30]:
            t=tau*j/32.
            center=flare(.792,1.1)[j]
            gem(m,center,(cos(t),sin(t),.27),2.244,1.46,CORE)
            cord(m,GOLD,[flare(h,1.01)[j] for h in [.364,.619,.753]],[.129,.398,.46],.112,4)
    if i==2:
        for s in [-1,1]:
            cord(m,LINEN,[(-5.4,s*14.23,-4.),(-6.19,s*15.361,-10.51),(-4.83,s*16.572,-20.3)],
                 [.46,.91,.231],.08)
        # Rolled chamois and a pair of steel pitch pipes in the apron.
        m.oval(APRON,(10.,4.51,-12.1),(2.674,6.328,7.941),.112,8,4)
        for j in range(2):
            cord(m,STEEL,[(11.81,3.52+j*2.67,-12.2),(11.3,3.526+j*2.46,-4.88+j*2.12)],
                 .967,.174,6)
            m.oval(GOLD,(11.43,3.523+j*2.47,-5.45+j*2.12),(1.21,.962,.596),.153,6,3)
        cord(m,LEATHER,[(9.82,-8.843,-9.6),(11.251,-1.774,-11.08),(9.386,8.716,-9.7)],.927,-.123)


def tunic(m,i):
    r=[1.,.94,1.195][i]
    m.bone=0
    m.layer=7
    m.shell([COAT,COAT,COAT,COAT,TRIM,TRIM,SKIN],
          [hoop(z,x*r,y*r,dx,n=16) for z,x,y,dx in [
              (-3.46,9.42,11.38,.0),(6.17,8.83,10.63,-.44),(15.,10.11,12.57,.412),
              (21.383,10.79,14.12,.41),(25.43,8.92,13.421,.0),(30.016,6.963,8.014,-.35),
              (30.821,5.84,5.164,.242),(37.9,5.29,5.241,1.1)]],.091,caps=True)
    if i==2:
        m.shell([APRON,LEATHER,APRON],[
            [(-1.361+cos(t)*x,sin(t)*y,z) for t in np.linspace(-.861,.861,9)]
            for x,y,z in [(12.97,13.,.0),(12.641,14.775,14.),(12.718,14.863,15.),(13.89,17.41,20.56)]],
            .042,closed=False)
    for s in [1,-1]:
        cord(m,TRIM if i==0 else GOLD if i==1 else LEATHER,
            [(7.321*r,s*6.41*r,.3),(9.538*r,s*5.917*r,12.6),
             (10.03*r,s*6.79*r,19.561),(6.93*r,s*7.826*r,26.411),
             (.0,s*7.491*r,30.52),(-8.345*r,s*6.139*r,25.612),
             (-10.453*r,s*5.611*r,16.9),(-9.24*r,s*3.04*r,3.16)],
             1.516 if i==2 else .987,.086)
        cord(m,TRIM if i!=2 else LINEN,[(7.531*r,s*2.,29.731),(7.*r,s*6.4,29.046),
            (2.831*r,8.29*s,29.81),(-3.483*r,s*7.56,29.65),(-7.117*r,s*4.211,29.9)],
            [1.73,2.23,2.312,2.7,2.84],.13)
    for z in [7.624,12.124,16.624]:
        m.oval(GOLD,((9.851+(z-7.)*.14)*r,.0,z),(.72,.94,.991),.069,6,3)
    for s in [1,-1]:
        cord(m,GOLD,[(3.48*r,s*12.764*r,25.624),(8.764*r,s*7.23*r,23.41),
             (10.8*r,s*3.145*r,21.88),(11.193*r,.0,21.267)],.644,.211)
    gem(m,(11.199*r,.0,21.16),(1.,.0,.141),5.016,4.427,[CORE,GLASS,STEEL][i])
    # Belt, rosette and a folded coin pouch, including the back clasp.
    m.bone=1
    m.layer=8
    m.shell([GOLD,LEATHER,TRIM,GOLD],[hoop(z,x*r,y*r,n=16) for z,x,y in
         [(-2.,10.81,13.4),(-1.318,10.993,13.75),(.176,10.96,13.75),(2.17,10.86,13.536),
          (2.937,10.68,13.28)]],.092)
    for s in [-1,1]:
        gem(m,(s*10.767*r,.0,.442),(s,.0,.02),3.548,4.09,CORE if s==1 else TRIM)
    m.oval(LEATHER,(-4.,12.32*r,-3.834),(6.384,4.281,6.726),.081,9,4)
    m.oval(APRON,(-4.,14.*r,-1.97),(6.277,3.084,3.511),.107,8,4)
    gem(m,(-4.,15.997*r,-3.36),(.0,1.,.185),1.847,1.754,CLASP)
    if i!=1:
        m.bone=0
        gem(m,(-10.131*r,.0,16.19),(-1.,.0,.04),6.26,4.73,CORE if i==0 else GLASS)


def sleeve(m,i,k):
    w=[.982,.952,1.116][i]
    s=1-2*k
    cuff=[APRON,LEAF,SKIN][i]
    cloth=LINEN if i==2 else COAT
    leather=SKIN if i==1 else LEATHER
    m.layer=8+k
    m.bone=14+3*k
    m.shell([cloth,TRIM,cloth,cloth],[
        hoop(z,x*w,x*w,n=10) for z,x in [(-1.,4.384),(1.,4.86),(2.329,5.121),(11.3,5.71),(16.21,6.18)]],
        .086,caps=True)
    m.oval(cloth,(.0,.0,14.53),(6.37*w,6.94*w,6.37),.09,10,5)
    m.shell([GOLD,TRIM,cloth,cloth],[hoop(z,x*w,x*w,n=12)
        for z,x in [(11.24,6.721),(11.837,7.23),(13.,7.619),(17.,6.97),(20.55,3.83)]],.094)
    if i==0 or i==2:
        for h,x in [(18.2,6.91),(13.,7.53)]:
            loop(m,GOLD if i==0 else LEATHER,hoop(h,x*w,x*w,n=12),.551,.153)
    if i==1:
        for j in range(7):
            t=tau*j/7
            cord(m,TRIM,[(cos(t)*x,sin(t)*x,z) for z,x in [(12.,6.451),(14.776,7.634),
                (17.278,6.981),(20.071,3.65)]],.631,.082,4)
        cord(m,TRIM,[(.764,-.216,3.234),(.058,2.525*s,-2.678),(-1.045,2.63*s,-8.1),
                     (-2.16,2.13*s,-9.821)],[4.81,3.62,1.11,.142],.071,6)
    if i!=2:gem(m,(4.75,4.52*s,14.52),(.737,.68*s,.11),3.182,2.326,TRIM if i==1 else CORE)
    if i==2:
        cord(m,APRON,[(-4.27,5.96*s,11.58),(-5.11,6.91*s,17.1),(-3.48,5.7*s,19.73)],
             [.97,1.01,1.386],.086,5)
        gem(m,(4.516,6.241*s,14.86),(.65,.713*s,.126),2.411,2.341,STEEL)
    m.bone+=1
    m.shell([cuff,GOLD,cuff,cuff,GOLD,cuff],
        [hoop(z,r*w,.95*r*w,n=9) for z,r in [(-1.2,3.78),(1.32,4.07),(2.563,4.116),
               (7.21,4.631),(11.793,4.943),(12.695,5.16),(17.16,4.62)]],
        .134 if i==2 else .057,caps=True)
    if i!=2:
        cord(m,GOLD,[(3.881,.0,1.943),(4.71,.0,6.75),(4.691,.0,12.737)],.48,.106,4)
        gem(m,(4.297,.0,6.842),(1,.0,.0),2.657,1.765,CORE)
    m.bone+=1
    m.layer=10
    m.oval(leather,(-1.,.0,.0),(4.593,3.96,2.751),.158,9,4)
    if k==1:
        # Fixed fingers wrap the stem, the bail or the hammer.
        for j in range(4):
            z=(j-1.5)*1.6
            cord(m,leather,[(-2.,-1.36,z),(1.9,-2.26,z),(3.029,-.19,z),(1.52,1.531,z)],
                 [.93,1.261,1.,.761],.11 if j%2 else .183,5)
        cord(m,leather,[(-2.,1.4,1.15),(.827,2.537,1.691),(2.096,1.778,.38)],1.312,.206)
    else:
        cord(m,leather,[(-2.282,-2.,.84),(.36,-3.82,1.256),(2.91,-3.73,2.39)],1.23,.235,5)
        m.bone=27
        for j in range(4):
            y=(j-1.5)*1.742
            cord(m,leather,[(-.9,y,.0),(2.36,y*(1.+j*.021),.3),
                 (4.412-abs(j-1.16)*.41,y*1.168,1.263)],[1.14,1.046,.731],.144+.027*j,5)


def model(i):
    m=Model()
    for k in range(2):
        boots(m,i,k)
        sleeve(m,i,k)
    skirt(m,i)
    tunic(m,i)
    face(m,i)
    (lantern,bloom,hammer)[i](m)
    letters(m)
    return m
