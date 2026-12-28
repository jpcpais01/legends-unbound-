"""The Night Courier, from crested hood to hobnails.

The silhouette should read at a hundred pixels. Broad folds have smooth
normals; metal, cut stones, visor slits and each hem have a sharp lip.
Every piece is modelled on the anatomical side that wears it.
"""
from pathlib import Path
from math import sin,cos,tau,pi,sqrt
import numpy as np
from goldsmith import (Model, INK, UNDER, KID, BRONZE, GILT, DAMASK, PLATE, LINING,
    VELVET, GLASS, GEM, FROST, IRON, VIOLET, AZURE, SKY, TIDE, OPAL, WIND, SEA,
    NIGHT, COPPER, MOON, BLUE, QUILL, DUSK, RED, LACE, PEARL, SALT, FLAME, LIGHT,
    sample, ellipse, rings, store, unit, along)
import jointwork as j


def hoop(z,x,y,dx=.0,dy=.0,n=12,fold=None):
    points=ellipse((dx,dy,z),(x,0,0),(0,y,0),n)
    if fold:
        for i,p in enumerate(points):p[2]+=fold(i*tau/n)
    return points


def stone(m,center,normal,rise,radius,glass=GEM,metal=GILT,up=(0,0,1),height=.81):
    """The small star set into the brass. The facets meet at different
    heights to preserve the shape even when the light shines head-on.
    """
    direction=unit(np.array(normal))
    right=unit(np.cross(direction,up))
    vertical=np.cross(right,direction)
    c=np.array(center)
    def ring(r,z):
        return ellipse(c+direction*z,right*radius*r,vertical*rise*r,4)
    m.shell([INK,metal,BRONZE,glass],[ring(.91,-.9),ring(1.,.04),ring(.72,.76),
            ring(.59,.43),ring(.43,1.1)],.057,smooth=False)
    m.fan(glass,ring(.43,1.1),.259,c+direction*(height+1.1)-right*.08*radius+vertical*.08*rise)


def cord(m,k,path,radius,light=.0,n=5):
    m.tube(k,path,radius,n=n,light=light,caps=False)


def plume(m,k,row,light=.0):
    # A raised midrib running along a pointed leaf.
    edge=np.array(row)
    for i,side in enumerate((edge[:,:2],edge[:,1:])):
        m.shell(k,side,light+.1*(1-2*i),closed=False,smooth=False)


def coif(m):
    m.bone=j.HOOD
    m.layer=5
    # Eye socket, fitted under an overhanging two-piece hood.
    m.oval(INK,(.41,0,.2),(11.,11.1,11.24),n=18,sides=8)
    n=32
    def rim(x,y,z,center,under,front):
        loop=hoop(z,x,y,center,n=n)
        for i,p in enumerate(loop):
            t=i*tau/n
            opening=max(.0,cos(t))
            valley=cos(2*t)
            p[0]+=front*opening**2
            p[2]+=under*(1.-opening**2.25)+.49*valley
            # Tension lines radiate from the brow and spill down behind
            # the ear pieces. They deform the silhouette, too.
            pinch=.55*cos(5*t+.12*z)+.27*sin(8*t-.25*z)
            st=.26+.74*min(1.,abs(sin(t)))
            p[0]+=.84*pinch*cos(t)*st
            p[1]+=pinch*sin(t)*st
            p[2]+=.46*pinch
        return loop
    hood=[rim(12.9,12.96,6.,-1.6,-14.,1.76),
          rim(13.13,13.21,6.51,-1.47,-13.6,1.96),
          rim(13.46,13.5,7.27,-1.41,-12.1,1.86),
          rim(13.6,13.23,7.43,-1.49,-10.65,1.87),
          rim(13.34,13.11,9.57,-1.55,-6.61,.71),
          rim(10.49,11.22,12.,-1.95,-3.3,.25),
          rim(7.84,8.24,13.56,-2.62,-1.5,.0),
          rim(4.5,4.92,14.26,-3.63,-.44,.0)]
    m.shell([INK,GILT,DUSK,VELVET,VELVET,VELVET,VELVET],hood,-.086)
    # Quilted panels run around the head to the centre seam. Map the
    # stitching onto the curved cloth instead of drawing over the face.
    for side in (-1,1):
        for vein in (8,13):
            inside=[]
            bright=[]
            for row,t in zip(hood[3:],(0,0,-1,-1,-2)):
                point=row[side*(vein+t)]*np.array([1.028,1.034,1.027])
                inside.append(point)
                bright.append(point+(-.69,.13*side,.17))
            cord(m,LINING,inside,[.09,.61,.535,.49,.071],-.04)
            cord(m,QUILL,bright,[.08,.38,.42,.336,.068],.031)
    # A bent band of chased gold around the opening and a dark piping.
    for i,k in ((1,GILT),(3,LINING)):
        border=hood[i]*[1.024,1.024,1.]
        cord(m,k,np.concatenate([border,border[:1]]),.55 if i==1 else .36,.104)
    for s in (-1,1):
        cord(m,GILT,[(13.74,0,7.23),(13.,s*3.41,6.51),(11.85,s*5.64,4.52),
                   (8.64,s*9.23,1.11),(6.,s*11.59,-2.)],[.89,.81,.74,.66,.42],.24)
        cord(m,SALT,[(13.61,s*.23,8.66),(12.48,s*3.45,7.88),
             (10.13,s*7.,5.03),(6.66,s*10.36,2.4)],[.49,.6,.51,.41],.081)
        for k,r in [(LINING,.66),(SALT,.37)]:
            p=[row[s*i] for row,i in zip(hood[3:],(5,5,5,4,3))]
            p=np.array(p)*[1.04,1.046,1.015]+[.14,s*.27 if k==SALT else .0,.02]
            cord(m,k,p,[.24,r,r*.87,r*.68,.099],.03)
    m.fan(VELVET,hood[-1],.061,(-4.,0,14.98))
    # The hood is a hollow shell. A dark inner fold shades the eyes.
    m.shell(UNDER,[hood[0]*[.83,.87,.93],hood[0]],-.095)
    m.shell([UNDER,LINING],[hoop(-12.,9.,10.),hoop(-8.,11.5,11.4),hoop(-4.,11.68,11.6)])
    # Split falls cover the back of the neck. Two seams run up and over
    # the crown. The back seam meets the clasp of the silk.
    for s in (-1,1):
        # A long, shallow V seams the rear panels together.
        attach=[(-14.53,s*.41,-2.),(-13.95,s*4.62,.8),(-12.15,s*7.61,4.14),
                (-10.43,s*8.46,6.54),(-7.91,s*9.56,8.21)]
        cord(m,LINING,attach,.75,.027)
        cord(m,SALT,np.array(attach)+[.0,.0,.55],.45,-.023)
        cord(m,QUILL,[(.75,s*9.59,11.),(-5.,s*8.75,11.44),
              (-9.16,s*8.46,9.43),(-12.,s*4.95,8.45)],[.18,.77,.94,.13],-.081)
    # Folded point on the temple, running forward over the crown.
    for s in (-1,1):
        path=[(12.94,1.1*s,8.34),(10.2,2.44*s,10.93),(6.8,3.55*s,12.77),
              (2.44,2.97*s,14.32),(-3.71,.24*s,15.04)]
        cord(m,LINING,path,[.93,1.,1.02,.83,.5],-.136)
        cord(m,SALT,np.array(path)+(0.,.29*s,.45),[.55,.59,.56,.47,.23],-.012)
    m.bone=j.COIF
    # The folded tip of the hood has its own moving joint. Light and
    # dark seams follow the exact crest and curl under its narrow end.
    fold=sample([(-5,0,9.3),(-11.,.1,10.87),(-15.8,.23,5.97),
                 (-19.4,.51,9.44)],10)
    down=np.array([4.32,5.67,6.12,6.35,6.07,5.31,4.35,3.33,2.38,1.31,.1])
    rise=np.array([3.06,3.37,3.64,4.13,4.05,3.93,3.22,2.75,1.67,.82,.08])
    tuft=rings(fold,down,rise,16)
    m.shell(VELVET,tuft,-.057,caps=True)
    for s in (-1,1):
        mark=np.array([row[4+s*2] for row in tuft])
        cord(m,LINING,mark,.591,-.059)
        cord(m,QUILL,mark+(-.01,-.26*s,.43),.334,-.014)
    spine=tuft[:,4]+(.0,.0,.12)
    cord(m,SALT,spine,np.linspace(.73,.09,len(spine)),-.061)
    cord(m,RED,spine[3:9],[.16,.65,.76,.53,.44,.155],.05)
    stone(m,spine[5]+(-.05,.0,.27),(-.21,.0,1.),2.88,2.12,GLASS,up=(1.,.0,.0))
    m.bone=j.HOOD
    stone(m,(-13.94,0,.0),(-1.,0,.2),4.5,3.23)
    # The iron veil sits proud of the face. The eye slits are placed
    # on the sphere and stop before the temple. No mirrored texture.
    mask=[]
    for z,spread,peak in [(1.46,11.02,1.64),(.18,11.25,1.77),
            (-4.,10.4,1.56),(-6.4,9.52,1.32),(-9.13,8.6,1.12)]:
        row=[]
        for t in np.linspace(-1.48,1.48,15):
            f=cos(t)
            row.append((.7+spread*f+peak*max(0.,f)**13,spread*sin(t),z-3.68*f**2))
        mask.append(row)
    m.shell([GILT,PLATE,LINING,PLATE],mask,closed=False,light=.03)
    for s in (-1,1):
        def eye(t,h,k):
            return (0.65+11.25*cos(t)+k,s*11.37*sin(t),h+.67)
        crescent=[[eye(t,h+w,k),eye(t,h,k+.09),eye(t,h-w,k)]
            for t,h,w,k in [(0.081,-.54,.16,.29),(.28,.03,1.09,.39),
                      (.52,.56,1.22,.19),(.783,1.19,.82,.16),(.94,2.,.09,.02)]]
        eyes=np.array(crescent)
        m.shell(GLASS,eyes[:,:2],.24,closed=False)
        m.shell(GEM,eyes[:,1:],.28,closed=False)
        cord(m,LIGHT,[eye(.184,-.146,.626),eye(.353,.09,.63),eye(.498,.59,.63)],.38,.338)
        cord(m,LINING,[(12.6,.6*s,2.28),(10.1,6.35*s,3.98),(6.03,9.51*s,5.72)],
             [.46,.91,.44])
        for i in range(2):
            a=2.4+i*2.25
            cord(m,UNDER,[(12.31-i*.69,s*a,-3.24+i*.44),
                          (11.54-i*.68,s*(a-.41),-5.31+i*.41),
                          (10.02-i*.71,s*(a-.53),-7.5+i*.41)],.44)
        # Both clasps carry the chosen mantle's metalwork.
        stone(m,(1.33,s*14.19,.0),(.1,s,.07),4.4,3.55,GLASS)
        cord(m,LACE,[(12.6,1.*s,-3.),(11.45,4.21*s,-2.),
                      (8.1,8.6*s,.142)],[.87,.77,.3],.153)
        cord(m,PLATE,[(12.5,.9*s,-3.),(11.21,3.4*s,-5.7),
                      (8.82,5.5*s,-7.2)],[1.06,1.04,.5],.195)
        cord(m,GILT,[(10.87,4.68*s,-4.58),(10.42,5.42*s,-3.96),(9.67,6.5*s,-3.2)],.48,.174)

    # Point of the hood and centre of the cheek guard.
    stone(m,(13.2,0,7.24),(1,0,.37),4.37,3.22,GLASS)
    cord(m,GILT,[(13.58,0,10.2),(11.,0,11.44),(8.2,0,12.93),(6.8,0,13.69)],
         [1.01,.51,.4,.11],.175)
    stone(m,(5.02,0,13.56),(.38,0,1.),2.13,1.64,GLASS,up=(1.,0.,0.))

    m.tri(PLATE,(14.09,.0,-1.69),(11.74,-2.,-6.),(11.45,.0,-8.),.12)
    m.tri(PLATE,(14.09,.0,-1.69),(11.74,2.,-6.),(11.45,.0,-8.),-.05)
    m.bone=j.COLLAR
    m.layer=6
    collar=[]
    for k,(z,x,y) in enumerate([(-4.3,8.6,9.9),(-2.51,11.33,12.7),
            (-1.6,12.05,13.14),(.45,11.73,13.66),(1.6,12.4,14.06),
            (3.4,11.97,13.11),(4.73,11.1,12.68)]):
        collar.append(hoop(z,x,y,-.61,n=18,fold=lambda t:-1.55*cos(t)+.9*sin(2*t+k*.47)))
    m.shell([UNDER,LACE,VELVET,LINING,VELVET,QUILL],collar)
    m.fan(LINING,collar[-1])
    stone(m,(6.4,-10.85,-.91),(.61,-.87,-.08),3.5,3.,GLASS)
    for s in [-1,1]:
        cord(m,SALT,[(-11,1.6*s,3.8),(-9.,9.2*s,2.06),(-5.6,12.3*s,1.9),
            (2.,13.14*s,.56)],.56,-.02)



def jacket(m):
    m.bone=j.CHEST
    m.layer=4
    m.shell([UNDER,LINING,PLATE,UNDER,VELVET],[hoop(z,x,y) for z,x,y in
        [(-1.,7.9,8.94),(4.,8.,9.33),(15.,9.2,12.),(22.,9.4,13.21),
         (27.,7.2,11.31),(33.,5.2,6.)]],caps=True)
    # A waistcoat of overlapping lacquered plates, each with a shadow
    # beneath the lip. The point turns with the chest rather than sliding
    # across a front-facing trapezoid.
    for i in range(3):
        base=6.7+5.23*i
        w=10.72+1.15*i
        h=8.81+.69*i
        def lower(t):return 1.33-abs(cos(t))**4*3.1
        def row(z,rx,ry):return hoop(z,h*rx,w*ry,n=16,fold=lower)
        m.shell([INK,GILT if i==2 else LINING,PLATE if i==2 else DUSK,PLATE],[
            row(base,.96,.96),row(base+.52,1.016,1.037),
            row(base+1.44,1.054,1.045),row(base+2.01,1.013,1.013),
            row(base+7.82,.991,1.03)],.045)
    # Winged insignia on the back of the breastplate.
    for s in (-1,1):
        m.tube(BRONZE,[(-10.,.0,18.),(-9.,s*4.,21.),(-6.34,s*9.5,23.91)],
               [1.73,2.1,.11],1.01,n=6,normal=(1,0,0))
        cord(m,GILT,[(-10.6,0,18.3),(-10.02,s*4.74,21.13),(-6.4,s*9.68,24.07)],
             [.89,.66,.24],.1)
    stone(m,(-10.35,0,18.),(-1.,0,.0),5.35,4.)
    for sign in (-1,1):
        # The strap doubles back under the fastening, and follows the
        # curvature of the plates where it crosses the sword shoulder.
        path=[(5.36*sign,-9.41,4.14),(8.42*sign,-6.09,8.55),
              (9.9*sign,-2.62,13.),(10.47*sign,1.77,17.35),
              (9.16*sign,6.41,22.07),(6.66*sign,9.23,26.46),(1.24*sign,9.01,27.34)]
        m.tube(KID,path,2.39,.96,n=8,normal=(1,0,0),light=.043)
        for t in (1,-1):
            edge=np.array(path)+(sign*.69,t*1.14,-t*1.)
            cord(m,BRONZE if t<0 else UNDER,edge,.49,.038)
    stone(m,(10.44,1.1,16.98),(1,0,.1),4.4,3.54,GLASS)
    # A double sash, crossed weathered leather and a square fly buckle.
    m.bone=j.HIPS
    m.layer=7
    m.shell([UNDER,DAMASK,KID,RED,DAMASK,BRONZE],
        [hoop(z,x,w,n=16,fold=lambda t:.89*sin(2*t+.071*z)) for z,x,w in
         [(-6.,7.35,9.),(-3.9,8.46,10.06),(-2.39,8.88,10.91),
          (.44,9.,11.1),(2.44,9.27,11.52),(4.44,9.03,11.05),(5.,8.26,10.3)]],caps=True)
    m.shell([INK,BRONZE,KID,BRONZE,INK],
        [hoop(z,r*9.6,r*11.87,n=16,fold=lambda t:1.04*sin(t+.2)) for z,r in
        [(-2.,.84),(-1.6,.98),(-.98,1.),(1.38,1.),(1.88,.97),(2.3,.85)]])
    for angle in [pi/5,-pi/5,.46*pi,-.46*pi,pi*.76,-pi*.76,pi]:
        m.oval(GILT,(9.51*cos(angle),11.93*sin(angle),.32+sin(angle)),(.81,.8,.76),n=5,sides=3)
    stone(m,(9.77,.0,.46),(1,0,-.06),4.,4.53,GLASS)
    m.bone=j.SATCHEL
    m.shell([INK,KID,BRONZE,KID], [hoop(z,.82*w,w,n=8) for z,w in
             [(-6.7,3.53),(-5.71,4.91),(-.4,5.3),(.48,5.51),(3.1,4.8)]],caps=True)
    cord(m,BRONZE,[(2.44,-4.3,.6),(.0,-5.34,-1.7),(-3.,-4.01,.44)],.71)
    m.oval(GILT,(0,-5.22,-1.4),(1.26,.78,1.07),.13,n=7,sides=4)


def skirt(m):
    # Split coat with a hand-turned hem, one longer tail on the left.
    # Each fall has its own pitch and root below the belt.
    for s in (-1,1):
        m.bone=j.SKIRT if s>0 else j.LEFT_SKIRT
        m.layer=7
        tail=20.8 if s==1 else 26.1
        rows=[]
        for i,(width,x,z) in enumerate([(4.,1.,1.),(5.86,-1.,-.25*tail),
                         (6.34,-2.96,-.63*tail),(4.9,-4.14,-tail*.89),
                         (4.11,-4.,-tail*.95),(3.79,-4.,-tail)]):
            row=[]
            for t in np.linspace(-1.,1.,9):
                side=t*width
                fold=1.73*abs(t)**2+.95*max(0.,1.-abs(t-.22)*1.6)
                row.append([x+fold,.67+side,z+abs(t-.11)*3.2*i/5])
            rows.append(row)
        cross=np.array(rows)
        m.shell([LINING,VELVET,VELVET,GILT,UNDER],cross,closed=False)
        for c in [0,-1]:
            cord(m,LINING,cross[:,c],.61)
        cord(m,SALT,cross[:,2]+(-.47,.0,.0),.48,.08)
        stone(m,np.array(rows[-3][4])+(-.58,.0,1.31),(-1.,.0,.0),2.82,1.97,GLASS)



def fingers(m):
    # The long axis of the closed glove is the weapon's axis. Four
    # individual curled fingers wrap over the leather, with the thumb
    # returning over the first two. No separate hand drawn on top.
    for s,bone in ((1,j.HAND),(-1,j.LEFT_HAND)):
        m.bone=bone
        m.layer=14 if s==1 else 15
        m.oval(KID,(-.63,-1.19,.88*s),(5.25,4.14,3.8),.065,n=9,sides=5)
        m.oval(UNDER,(-.54,-.27,.0),(4.65,4.03,4.2),n=10,sides=4)
        for i in range(4):
            x=2.43-2.14*i
            h=.86 if i==3 else 1.
            path=[(x-.39,-2.16,s*3.1),(x,.0,s*3.78),(x+.155,2.52,s*2.88),
                  (x,3.62,s*.7),(x-.17,3.23,-1.67*s),(x-.37,1.21,-s*3.17)]
            m.tube(BRONZE if i in (0,3) else KID,path,1.126*h,1.18*h,n=6,
                   normal=(1,0,0),light=.142)
            m.oval(PLATE,(x,2.13,3.24*s),(.84,1.28,.97),.17,n=6,sides=3)
            cord(m,GILT if i==0 else BRONZE,
                 [(x,.73,s*4.32),(x+.17,1.91,s*4.26),(x+.29,2.9,s*3.78)],.409,.119)
        m.tube(BRONZE,[(-3.23,-3.19,-.48*s),(-1.6,-2.79,-3.4*s),
           (.61,-2.16,-3.71*s),(2.36,.13,-3.89*s),(1.77,2.21,-3.08*s)],
           [2.28,1.93,1.72,1.51,1.18],n=7,light=.092)
        m.oval(PLATE,(-1.1,-2.67,3.21*s),(3.62,2.22,1.72),.16,n=7,sides=4)
        cord(m,GILT,[(-3.5,-2.9,4.03*s),(-1.2,-2.17,4.92*s),(1.63,-2.5,4.36*s)],.61)
        if s==1:
            stone(m,(-1.55,-2.43,4.92*s),(0.,-.36,s),1.72,1.5,GLASS,up=(1.,.0,.0))


def arms(m):
    for s,shoulder,sleeve,arm in [(1,j.SHOULDER,j.SLEEVE,j.ARM),(-1,j.LEFT_SHOULDER,j.LEFT_SLEEVE,j.LEFT_ARM)]:
        m.bone=sleeve
        m.layer=12 if s==1 else 13
        m.shell([UNDER,LINING,PLATE,LINING,PLATE,VELVET,UNDER],[
            hoop(z,r,r*.94,n=10) for z,r in [(-2.,3.46),(.0,4.11),(2.62,4.93),
            (3.53,4.83),(7.7,4.99),(8.64,5.32),(13.14,5.71),(19.3,4.)]],caps=True)
        # Studded cuffs wrap the biceps. Leave a patch of velvet
        # between the upper band and the rolled edge of the armhole.
        path=hoop(6.41,5.11,4.89,n=10,fold=lambda a:s*.81*sin(2*a))
        cord(m,BRONZE,[*path,path[0]],.714,.08,n=4)
        for k in (1,3):
            rivet=path[k*s]
            m.oval(GILT,rivet,(.9,.94,.87),.14,n=5,sides=3)
        m.bone=arm
        m.oval(UNDER,(0,0,18.3),(4.7,4.45,4.52),n=8,sides=4)
        m.shell([BRONZE,PLATE,GILT,UNDER,KID,BRONZE,PLATE,UNDER],[
            hoop(z,x,w,n=10) for z,x,w in [(1.74,2.61,2.67),(3.32,3.96,3.89),
            (5.77,4.16,4.09),(6.45,4.29,4.14),(7.03,4.09,4.05),
            (12.36,5.12,4.4),(13.24,5.32,4.94),(16.4,5.12,4.93),(19.81,4.2,4.13)]],.083,caps=True)
        for k,r in enumerate([8.58,11.38]):
            path=hoop(r,4.77+k*.54,4.4+k*.22,n=10,fold=lambda a:1.04*cos(a))
            cord(m,BRONZE if k==1 else KID,[*path,path[0]],.684,.084)
        # Wrist to elbow scale on the outside of the vambrace.
        for b in (-1,1):
            wing=sample([(2.83,2.51*b,5.36),(3.46,4.47*b,10.6),(3.06,4.89*b,15.77),
               (1.89,4.45*b,19.54)],6)
            m.tube(PLATE,wing,[.44,1.22,1.34,1.57,1.49,1.12,.14],.72,n=6,normal=(1,0,0),light=.103)
        stone(m,(5.11,0,14.),(1.,.0,.05),3.31,2.7,GLASS if s==1 else DAMASK)
        # A scalloped return protects the tip of the elbow. The point
        # lies over the outside of the forearm, clear of the inner fold.
        scallop=[[(.8,s*4.97,21.14),(-1.3,s*4.39,22.17),(-2.9,s*3.47,20.23)],
                 [(2.1,s*4.71,17.41),(-1.6,s*5.79,18.56),(-4.21,s*3.41,17.83)],
                 [(2.3,s*4.66,14.18),(-1.67,s*5.58,14.76),(-4.2,s*3.33,15.46)],
                 [(-.4,s*4.84,8.52),(-1.54,s*5.16,7.77),(-2.9,s*3.26,9.23)]]
        plume(m,PLATE,scallop,.073)
        for k in (0,-1):
            cord(m,BRONZE if k else LACE,np.array(scallop)[:,k],[.22,.69,.59,.22],.07)
        stone(m,(-1.51,s*5.66,16.91),(-.32,s,-.12),3.29,2.1,GILT,BRONZE,height=.36)
        if s>0:
            cord(m,PLATE,[(2.13,3.8,5.44),(1.02,4.26,3.83),(-2.,3.18,3.67)],.61)
        m.bone=shoulder
        # The right shoulder carries the large, gilded guard. A second
        # lamina moves beneath it on the sleeve.
        r=1. if s==1 else .838
        def piece(z,w,q,x=.0):
            return hoop(z,r*w,r*q,x,1.75*s,n=14,fold=lambda t:s*sin(t)*(-1.76+.08*z)+.94*cos(2*t))
        m.shell([UNDER,BRONZE,LINING,GILT,PLATE,PLATE,PLATE,BRONZE],[
            piece(-6.01,6.21,5.6),piece(-4.3,7.23,7.11),piece(-3.48,7.34,7.41),
            piece(-2.2,7.72,7.61),piece(-1.1,7.94,7.72),
            piece(1.42,7.54,7.01),piece(3.43,6.41,6.23),
            piece(4.41,4.81,4.91),piece(5.33,1.69,1.84)],.058,caps=True)
        path=[(6.6*r,s*2.83,2.35),(4.61*r,s*5.61,3.04),
              (.0,s*7.27,1.16),(-4.64*r,s*5.61,3.14),(-6.49*r,s*2.43,2.78)]
        cord(m,GILT if s==1 else LACE,path,.77,.1)
        stone(m,(.74,s*(1.73+r*7.34),-.7),(.0,s,.23),3.88*r,3.86*r,GLASS)



def legs(m):
    for s,idx in ((1,j.THIGH),(-1,j.LEFT_THIGH)):
        m.bone=idx
        m.layer=10 if s==1 else 11
        # Breeches taper into a wrapped band above the knee.
        sections=[hoop(z,x,w,n=10,fold=lambda a:.5*sin(2*a)) for z,x,w in [
            (-.85,4.14,4.24),(2.64,4.86,5.),(6.11,5.63,5.48),(7.22,5.88,5.71),
            (8.3,5.43,5.56),(13.8,6.6,6.),(18.9,6.84,6.2),(21.76,6.41,6.23),(23.46,4.82,5.)]]
        m.shell([UNDER,KID,BRONZE,PLATE,LINING,PLATE,LINING,UNDER],sections,.087,caps=True)
        for k in [3,5]:
            path=sections[k][[9,0,1,2]]+[.13,.0,.19]
            cord(m,DUSK,path,.67,.087)
        if s==1:
            cord(m,GILT,[(.0,5.6,8.29),(1.15,6.04,13.4),(.42,6.55,17.74),
                (-.84,5.62,20.66)],[.42,.84,.71,.24],.074)
        m.bone=idx+1
        m.shell([UNDER,KID,BRONZE,KID,KID,BRONZE,LINING,KID],[
            hoop(z,x,w,n=10) for z,x,w in [(-1.,3.4,3.8),(2.4,3.86,4.06),
            (4.,4.47,4.46),(4.9,4.6,4.48),(9.,4.8,4.24),(14.6,5.3,5.),
            (15.63,5.22,5.37),(18.84,4.86,4.9),(23.,4.48,4.6)]],.104,caps=True)
        # Chevrons of hammered bronze on the top of the boot. Leave the
        # narrow dark gaps between courses visible from behind, too.
        for i in range(2):
            r=4.63+.5*i
            path=hoop(7.23+5*i,r+.23,r,n=10,fold=lambda u:1.04*cos(u)+.85*sin(s*u))
            cord(m,BRONZE,[*path,path[0]],.94,.04)
            cord(m,GILT,[*path[:3]],.56,.048)
        m.oval(UNDER,(.21,0,22.26),(5.15,5.5,5.47),n=10,sides=5)
        m.oval(PLATE,(2.75,0,22.11),(4.09,5.78,5.92),.154,n=10,sides=5)
        for k in (-1,1):
            cord(m,BRONZE,[(6.71,.0,18.86),(5.61,3.69*k,19.77),
                            (3.77,5.74*k,21.64)],[.93,.84,.61],.15)
        cord(m,LACE,[(4.69,-3.11,24.14),(6.34,-.81,24.26),(5.61,2.1,23.94)],
            [.37,.76,.31],.13)
        # Swept greaves. Bright outer lips surround a single broad
        # dark panel, keeping the two legs legible when they cross.
        guard=np.array([
            [(2.61,4.74,16.03),(.51,5.58,18.44),(-2.9,4.21,17.54)],
            [(3.49,4.08,13.07),(.34,5.86,14.7),(-3.1,4.31,13.47)],
            [(3.31,3.48,8.31),(.43,5.36,8.7),(-2.69,4.13,9.27)],
            [(1.48,3.95,4.17),(.77,4.77,3.04),(-.91,4.16,4.83)]
        ])*np.array([1.,s,1.])
        plume(m,PLATE,guard,.052)
        cord(m,GILT,guard[:,0],[.45,.641,.62,.249],.056)
        cord(m,BRONZE,guard[:,2],[.74,.65,.55,.18],.016)
        cord(m,BRONZE,[guard[0,0],guard[1,1],guard[0,2]],.67)
        cord(m,LACE,[guard[1,0],guard[2,1],guard[1,2]],.51,.19)
        stone(m,(1.59,5.67*s,21.91),(.21,s,.0),3.12,2.7,GILT,BRONZE,height=.45)
        m.bone=idx+2
        m.layer=8 if s==1 else 9
        # The toe rolls off the paving. A raised heel has its own dark
        # sole and strip of brass, never the projected profile of a toe.
        outlines=np.array([[-5.,-2.5],[-3.4,-3.88],[2.7,-4.06],[7.72,-3.75],
             [10.26,-2.61],[11.68,-1.1],[11.68,1.1],[10.26,2.61],[7.72,3.75],
             [2.7,4.06],[-3.4,3.88],[-5.,2.5]])
        def sole(z,side,span):
            return [(x*(span if x>.0 else side),y*side,z+.44*max(.0,x-8.)) for x,y in outlines]
        m.shell([INK,BRONZE,KID,BRONZE,KID],[
            sole(.0,.91,.94),sole(1.36,1.,1.),sole(1.94,.99,.972),
            sole(3.47,.949,.91),sole(4.21,.93,.8),sole(6.9,.86,.43)],.059,caps=True)
        cord(m,LINING,[(-4.,3.48*s,3.11),(-1.61,4.04*s,5.74),
             (1.43,4.29*s,5.14),(5.72,3.51*s,2.88)],.651,.11)
        cord(m,GILT,[(-3.63,3.92*s,4.87),(-.47,4.35*s,3.16),
             (2.17,4.09*s,4.33)],.56,.084)
        m.oval(PLATE,(7.01,0,3.33),(4.48,3.87,2.61),.138,n=10,sides=4)
        cord(m,GILT,[(8.94,-3.38,4.),(9.84,-1.21,5.14),(9.7,1.46,5.09),
            (8.27,3.63,4.07)],[.39,.77,.72,.36],.059)
        cord(m,BRONZE,[(-3.64,-3.01,6.41),(-5.41,.0,4.5),(-3.64,3.01,6.41)],.93,.14)



def feather(m,path,width,normal,front,back,vein,weight=1.,curve=.71):
    """A cambered feather, fin or vane with a folded return.

    Sculpt both faces and the lip. The inside finish is visible from
    the far shoulder, particularly as one arm reaches out on a parry.
    """
    wire=sample(path,7)
    normal=unit(np.array(normal))
    rails=[]
    for i,point in enumerate(wire):
        t=i/7.
        span=width*(.23+.82*sin(pi*t)**.65)*(1.-.84*t**3)
        along=unit(wire[min(i+1,7)]-wire[max(i-1,0)])
        side=unit(np.cross(along,normal))
        axis=unit(np.cross(side,along))
        ridge=axis*weight*(.67+.51*sin(t*pi))*(1.-t*.7)
        rails.append([point+side*span,point+ridge,point-side*span*curve,point-ridge*.81])
    rails=np.array(rails)
    for k,color in enumerate((front,back,LINING,KID if back==BRONZE else DUSK)):
        m.shell(color,rails[:,[k,(k+1)%4]],.074 if k==0 else -.023,closed=False,smooth=False)
    m.fan(back,rails[0])
    m.fan(vein,rails[-1],.19)
    size=weight*np.array([.51,.59,.56,.58,.52,.412,.322,.1])
    cord(m,vein,rails[:,1],size,.176)
    return rails


def messenger(m,s):
    # A comet's head at one temple, two streamers sweeping aft.
    root=(1.,s*13.4,.15)
    for i in range(2):
        end=(-11.8-4.1*i)*(1. if s==1 else .813)
        feather(m,[root,(-3.47,15.57*s,1.72-i),(-7.93,15.71*s,4.22-2*i),
                    (end,(11.97+i)*s,9.98-5.39*i)],1.74-.321*i,
                    (0.,s,.29),GILT if not i else PLATE,BRONZE,SALT,.852)
    cord(m,GILT,[(1.42,14.4*s,1.),(.0,14.25*s,6.32),(-3.53,12.31*s,9.33)],
         [.75,1.14,.11],.166)
    if s>0:
        stone(m,(-3.9,12.54,8.36),(.11,1.,.32),1.93,1.71,GLASS)
        m.oval(GILT,(-6.31,9.41,11.44),(.92,.89,.97),.2,n=6,sides=3)


def tide(m,s):
    # A carp's translucent fin folds over a copper pin.
    tip=12.8 if s>0 else 10.77
    root=(1.34,13.61*s,.37)
    rays=[]
    for k in range(4):
        t=k/3.
        ray=sample([root,(-1.,15.2*s,1.5-2.*t),
             (-8.,(17.2-.89*t)*s,3.8-5.7*t),
             (-9.8-5.62*t,(11.89+2.6*t)*s,tip-(tip+1.93)*t)],6)
        rays.append(ray)
    for i in range(3):
        m.shell([GLASS,VELVET,PLATE][i],np.stack([rays[i],rays[i+1]],axis=1),
                [.018,.067,-.017][i],closed=False)
    for i,ray in enumerate(rays):
        cord(m,GILT if i%3==0 else LACE,ray,[.53,.81,.65,.59,.56,.41,.19],.06)
    m.oval(GEM,rays[1][4],(1.,.89,.94),.15,n=6,sides=3)
    # A graduated string of droplets from brow to nape.
    for i in range(4):
        c=(-1.21-2.44*i,(13.73-.087*i*i)*s,-2.14-.65*i)
        m.oval(GILT,c,(1.17-.09*i,1.,1.26),n=5,sides=4)
        m.oval(PEARL,np.add(c,(.0,.62*s,.14)),(.76,.67,.93),.13,n=6,sides=4)


def mariner(m,s):
    # The mast of the Dawn, a tapering white sail on the weather side
    # and a triangular pennant running in the opposite direction.
    x=1. if s>0 else .855
    corner=(-9.85,13.28*s,12.59*x)
    stem=[(1.34,s*14.,-.47),(-3.86,s*15.61,3.32),corner]
    cord(m,GILT,sample(stem,7),np.linspace(1.32,.37,8),.129,n=6)
    wing=feather(m,[(.81,14.*s,.31),(-4.,15.24*s,1.3),
                 (-10.9,14.2*s,4.2),(-15.27,11.48*s,8.03*x)],2.61,
                 (.13,s,.06),VELVET,PLATE,BRONZE,1.)
    cord(m,LACE,wing[:,0],.47,.05)
    sail=[stem[0],stem[1],corner,(-9.71,14.53*s,5.69),(-14.21,12.71*s,1.31)]
    m.fan(LINING,sail,.065,(-7.,15.49*s,4.04))
    for k,c in enumerate([BRONZE,GILT]):
        cord(m,c,[corner,(-9.94,14.34*s,5.33),(-14.22,12.65*s,1.23)]
             if k else [stem[0],(-7.3,15.22*s,-.41),(-14.26,12.7*s,1.32)],
             [.26,.82,.22],.14)
    # Two strokes of lightning in the same blue glass as Stormkeel.
    cord(m,GLASS,[(-1.1,15.32*s,.65),(-5.4,16.3*s,4.21),(-5.,16.22*s,2.4),
           (-8.74,15.57*s,6.69)],[.74,.61,.524,.27],.08)
    m.oval(GEM,(-1.31,15.03*s,.21),(1.17,1.11,1.2),.156,n=6,sides=3)


def lantern(m,s):
    origin=(.61,13.49*s,.0)
    for i in range(2):
        wing=feather(m,[origin,(-5.6,(15.8+i)*s,1.1-i*2.7),
              (-7.,(18.-i)*s,4.-i*4.3),(-13.1,(14.8+i)*s,
              (13.77 if s>0 else 11.6)-i*9.4)],3.51-i*.74,
              (.1,s,.14),RED if not i else DAMASK,VELVET,GILT,.887,.96)
        for k in [0,2]:
            cord(m,KID,wing[:,k],.668,.08)
            cord(m,FLAME,wing[:,k]+(.09,.39*s,.0),.32,.17)
        if i==0:
            at=wing[4,1]+np.array([.0,.04*s,.16])
            stone(m,at,(-.042,s,.21),2.72,2.68,LIGHT,BRONZE,height=.261)
    tip=sample([origin,(3.,14.1*s,7.23),(-.67,13.5*s,9.23),(-1.11,12.*s,11.88)],6)
    cord(m,GILT,tip,.44,.121)
    m.oval(GLASS,tip[-1],(.95,.83,1.04),.2,n=6,sides=3)


def rose(m,s):
    root=(1.,s*13.72,.05)
    for i in range(3):
        t=i*.61
        feather(m,[root,(-3.,14.9*s,2.8-1.6*i),
            (-5.-2.06*i,15.*s,7.-2.69*i),(-3.8-10.57*sin(t),12.1*s,
            11.2*cos(t)-1.04*i)],1.86,(.18,s,.29),GILT,BRONZE,PEARL,.792)
    for i in range(6):
        t=tau*i/6
        m.oval(RED,(1.3+2.81*cos(t),14.7*s,.14+3.46*sin(t)),(1.44,.78,1.33),.086,n=6,sides=4)
    for k in range(2):
        x=8.61-5.78*k
        top=17.7+1.5*k
        spike=[(x,4.3*s,10.95+k*1.32),(x-1.51,6.56*s,13.73+k*1.4),
              (x-2.99,(9.-k*.64)*s,top)]
        feather(m,spike,1.62,(1.,.52*s,.1),BRONZE,GILT,LACE,.832)
        if not k:stone(m,spike[1],(1.,s,.39),1.84,1.4,RED,height=.42)
    cord(m,GILT,[(12.,.0,9.24),(9.46,4.27*s,12.18),(5.,7.47*s,12.69),
        (-1.11,9.65*s,11.93),(-4.,11.37*s,8.43)],[.93,1.34,1.04,.96,.46],.13,n=7)


def crane(m,s):
    for i in range(3):
        x=1. if s>0 else .76
        dx=x*(18.1-1.86*i)
        feather(m,[(1.9,13.45*s,.37),(-4.6,15.74*s,.4-1.44*i),
             (-10.7,15.*s,6.51-2.33*i),(-dx,11.73*s,13.-5.83*i)],
             1.87-.17*i,(.0,s,.37),PEARL,PLATE,GILT,.77)
    # The single red crown turns with the head rather than the silk.
    if s==1:
        vane=feather(m,[(10.,0.,11.13),(8.64,.0,14.72),
                 (-3.46,.0,17.4),(-10.,.0,16.24)],1.55,
                 (.0,0.,1.),RED,DAMASK,GILT,.823,1.)
        for k in (0,2):cord(m,DAMASK,vane[:,k],.38,.03)
        cord(m,RED,vane[:,1],.79,.138)


def appointment(which):
    m=Model()
    for s in (-1,1):
        m.bone=j.HOOD
        m.layer=5
        (messenger,tide,mariner,lantern,rose,crane)[which](m,s)
        m.bone=j.SHOULDER if s==1 else j.LEFT_SHOULDER
        m.layer=12 if s==1 else 13
        # The right shoulder carries the badge of the mantle. A small
        # pierced border follows the seam on the other shoulder.
        r=1. if s==1 else .838
        edge=[(6.23*r,3.91*s,2.98),(4.*r,6.53*s,2.71),
               (.0,(1.73+6.46*r)*s,1.25),(-3.84*r,6.4*s,2.63),(-6.43*r,3.41*s,2.84)]
        cord(m,LINING,edge,.671)
        cord(m,GILT if s>0 else SALT,np.array(edge)+(.0,.11*s,.59),.42,.09)
        if s<0:continue
        material=[PLATE,QUILL,LINING,DAMASK,GILT,PEARL][which]
        for k in (-1,1):
            feather(m,[(4.21*k,2.6,4.9),(5.38*k,4.93,3.6),
                         (3.4*k,8.4,2.9),(1.06*k,9.64,.0)],1.71,
                         (.34*k,.51,1.),material,LINING,GILT,.738)
        stone(m,(.13,4.61,4.71),(.17,.518,1.),3.81,3.17,
              RED if which==5 else GLASS,up=(1.,.0,.0))
    return m



def model():
    m=Model()
    coif(m)
    jacket(m)
    fingers(m)
    arms(m)
    legs(m)
    skirt(m)
    return m


if __name__=='__main__':
    store(Path(__file__).resolve().parents[1]/'art'/'raiment.folio',
          [model()]+[appointment(i) for i in range(6)])
