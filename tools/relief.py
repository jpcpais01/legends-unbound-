"""Build the pixel-painted architecture and split oak canopies.

Architecture uses east, vertical down and south. Pitch is applied once at
render time. Bridges use the same axes baked into their projected vertices.
Faces are wound in painter order within each prop, then sorted by the game
with actors and the rest of the scenery at their original ground anchors.
"""
from math import cos, sin, pi
from pathlib import Path
from random import Random
import struct
import sys
import conifers
import numpy as np
import weathering
from PIL import Image, ImageDraw
import ancients
import sanctuary as s
import wilds
from cathedral import Cathedral, INK, METAL

W = 2176
images, models = {}, {}
STONE, LEFT, RIGHT, LEAVES, SILK, BARK, UNDER, SPANDREL = range(8)


def model(name):
    global faces
    assert name not in models
    models[name] = faces = []


def material(name, im):
    assert name not in images
    images[name] = im
    return name


def capture(name, draw, rect):
    wilds.begin()
    draw()
    return material(name, s.im.crop(rect))


def quad(texture, points, shade=1., kind=STONE, uv=None, flex=0.):
    if uv is None:
        w, h = images[texture].size
        uv = [(0, 0), (w, 0), (w, h), (0, h)]
    faces.append((texture, points, uv, shade, kind, flex))


def front(tex, x, y, z, shade=1., kind=STONE, flex=0.):
    w, h = images[tex].size
    quad(tex, [(x,y,z),(x+w,y,z),(x+w,y+h,z),(x,y+h,z)], shade, kind, flex=flex)


def prism(x, top, bottom, radius, depth, side, lid, z=None):
    # Ground datum lies halfway between the front and back edges. The
    # front carving is drawn separately so it can overhang the stone.
    if z is None:
        z = depth*.5
    rear = z-depth
    for sign, kind, light in [(-1, LEFT, 1.07), (1, RIGHT, .65)]:
        u = x+sign*radius
        quad(side, [(u,top,z),(u,top,rear),(u,bottom,rear),(u,bottom,z)], light, kind)
    if lid:
        quad(lid, [(x-radius,top,rear),(x+radius,top,rear),
                   (x+radius,top,z),(x-radius,top,z)],1.08)


def panels(k, mason):
    # Fluting on the returns has a lower spatial frequency than the
    # facade, so the gold lines stay distinct at very oblique angles.
    c, g = mason.stone, METAL
    rng = Random(501+k)
    def flank():
        for i in range(32):
            shade = [1,3,5,4,3,3,2,1][i%8]
            s.box(i,0,1,160,c[shade])
        for y in range(0,160,27):
            s.box(0,y,32,1,c[0])
            s.box(0,y+1,32,1,c[5])
            for _ in range(4):
                s.box(rng.randrange(32),y+rng.randrange(3,25),2,2,c[rng.randrange(2,5)])
        for u in [0,28]:
            for j in range(4):
                s.box(u+j,0,1,160,[INK,g[4],g[2],INK][j])
        for y in [13,147]:
            s.gem(16,y,8,11,INK)
            s.gem(16,y,6,9,g[4])
            s.gem(16,y,4,6,c[1])
            s.gem(16,y,2,4,mason.jewel[2])
    flank_tex = capture('flank%d'%k,flank,(0,0,32,160))
    def molding():
        for j, v in enumerate([0,5,7,5,4,3,2,1,0,5,3,2,1,0]):
            s.box(0,j,48,1,c[v])
        for x in range(2,48,7):
            s.box(x,3,3,4,c[1])
            s.box(x,3,2,2,c[6])
        s.box(0,9,48,1,g[4])
    trim = capture('molding%d'%k,molding,(0,0,48,14))
    def paving():
        s.box(0,0,64,32,c[4])
        for j in range(3):
            s.d.rectangle((j,j,63-j,31-j),outline=s.rgb([c[0],c[7],c[5]][j]))
        for y in (10,21):
            s.box(3,y,58,1,c[2])
            s.box(3,y+1,58,1,c[6])
        for x in [15,43]:
            s.box(x,2,1,8,c[2])
            s.box(x+6,11,1,10,c[2])
            s.box(x,22,1,9,c[2])
    lid = capture('lid%d'%k,paving,(0,0,64,32))
    return flank_tex,trim,lid


def turn(start,angle):
    # Turn the carved figure independently of its square pedestal.
    for i in range(start,len(faces)):
        tex,pts,uv,light,kind,flex=faces[i]
        facing=[(x*cos(angle)-z*sin(angle),y,x*sin(angle)+z*cos(angle)) for x,y,z in pts]
        faces[i]=(tex,facing,uv,light,kind,flex)


def sculpture(k,m,tex,x,y,trim,lid,side):
    """Sculpt the threshold angel. Cross sections follow the mantle and
    taper again at the head. All parts have independent depth and UVs."""
    c=m.stone
    # Inlaid stepped plinth, with a top large enough for the robe's hem.
    for top,base,r,d in [(-11,0,77,55),(-22,-11,72,50),(-46,-22,65,44),(-56,-46,71,49)]:
        prism(0,top,base,r,2*d,trim if top!=-46 else side,lid)
        quad(tex,[(-r,top,d),(r,top,d),(r,base,d),(-r,base,d)],.88,
            uv=[(-r-x,top-y),(r-x,top-y),(r-x,base-y),(-r-x,base-y)])
    def contact():
        for j in range(8):
            s.d.ellipse((2*j,j,119-2*j,95-j),fill=(15,17,29,32+j*15))
    shadow=capture('contact%d'%k,contact,(0,0,120,96))
    quad(shadow,[(-60,-56,-48),(60,-56,-48),(60,-56,48),(-60,-56,48)])
    def gild():
        for j in range(16):
            s.box(0,j,48,1,METAL[[0,2,4,6,5,4,3,2,1,1,3,4,5,3,2,0][j]])
    gilt=capture('nimbus%d'%k,gild,(0,0,48,16))
    # Projecting keeps and gilded drip edges return around the corners.
    for u in (-58,58):
        prism(u,-45,-22,5,8,trim,lid,49)
        quad(gilt,[(u-5,-45,49),(u+5,-45,49),(u+5,-22,49),(u-5,-22,49)],.91)
    for h,r,d in [(-48,71,49),(-13,73,51)]:
        for i in range(4):
            a=-r+i*r/2
            quad(gilt,[(a,h,d),(a+r/2,h,d),(a+r/2,h+4,d),(a,h+4,d)])
        quad(gilt,[(-r,h,-d),(-r,h,d),(-r,h+4,d),(-r,h+4,-d)],.87)
    statue=len(faces)
    # Stone quills are ridged on the top and stepped under the edge.
    def quill():
        for j in range(24):
            s.box(0,j,96,1,c[[0,4,7,6,5,4,3,2,4,6,8,7,6,4,3,4,5,4,3,2,1,1,1,0][j]])
        for i in range(2,94,5):
            s.path(c[3],i,9,i-4,2)
            s.path(c[2],i,13,i-6,21)
            s.path(c[6],i+1,14,i-3,18)
        s.path(METAL[4],0,11,95,11)
    feather=capture('quill%d'%k,quill,(0,0,96,24))
    for sign in [1,-1]:
        for i in range(10):
            # Sweep tips up and back. The lower feathers fold forward.
            def edge(t,v):
                reach=22+(107-4*i)*sin(t*pi*.48)
                high=165-5*i+(144-13*i)*t**1.52
                width=(4+17*sin(pi*t*.8))*(1-t**6)
                return (sign*(reach+v*width*.42),-high+v*width,
                        -20+3*i+22*sin(pi*t)-(34-i)*t-abs(v)*width*.47)
            for j in range(5):
                a,b=j/5,(j+1)/5
                # Solid lower return, visible in the recurved tips.
                def underside(t):
                    u,h,z=edge(t,1)
                    return u,h+6*(1-t),z-12*(1-t)
                quad(feather,[edge(a,1),edge(b,1),underside(b),underside(a)],.61,
                     uv=[(a*96,14),(b*96,14),(b*96,22),(a*96,22)])
                for l,r in [(-1,0),(0,1)]:
                    uv=[(t*96,(v+1)*12) for t,v in [(a,l),(b,l),(b,r),(a,r)]]
                    quad(feather,[edge(a,l),edge(b,l),edge(b,r),edge(a,r)],
                         (1.1 if sign<0 else .86)*(.8 if l==0 else 1.),uv=uv)
    # A short layer of coverts sweeps forward, breaking the parallel
    # primary feathers at the bend in each wing.
    for sign in [1,-1]:
        for i in range(6):
            def covert(t,v):
                w=(1-t**4)*(6+6*sin(pi*t))
                u=34+(57-2*i)*t+v*w*.41
                h=169-7*i+(70-5*i)*t**1.8-v*w
                z=10+2*i+14*sin(pi*t)-11*t-abs(v)*w*.48
                return sign*u,-h,z
            for j in range(3):
                a,b=j/3,(j+1)/3
                for l,r in [(-1,0),(0,1)]:
                    quad(feather,[covert(a,l),covert(b,l),covert(b,r),covert(a,r)],
                         .99 if l<0 else .7,
                         uv=[(t*96,(v+1)*12) for t,v in [(a,l),(b,l),(b,r),(a,r)]])
    # A pierced double halo and radiating bronze finials behind the hood.
    def point(a,r,z):
        return r*cos(a),-234+r*sin(a),z
    for j in range(48):
        a,b=j*pi/24,(j+1)*pi/24
        for radius,w in [(52,4),(62,8)]:
            quad(gilt,[point(a,radius,-18),point(b,radius,-18),point(b,radius,-12),point(a,radius,-12)],.66)
            quad(gilt,[point(a,radius,-12),point(b,radius,-12),point(b,radius-w,-12),point(a,radius-w,-12)])
        if j%2==0:
            quad(gilt,[point(a-.049,61,-15),point(a,86 if j%6==0 else 72,-15),
                       point(a+.049,61,-15),point(a,59,-11)])
    # Sample the original carving on the front, then wrap the fluted
    # side and crown around it. Each ring specifies the anatomical width,
    # forward reach and width of its corresponding painted cross section.
    def sculpt(rings,folds):
        cuts=[-1.,-.92,-.80,-.68,-.54,-.42,-.31,-.20,-.11,0.,.11,.20,.31,.42,.54,.68,.80,.92,1.]
        def section(row,j):
            h,r,d,u,uvh,offset=row
            t=cuts[j]
            z=offset+d*(1-t*t)**.54+(folds if j%2 else 0)
            return (t*r,-h,z),(u*t-x,-uvh-y)
        for lower,upper in zip(rings,rings[1:]):
            def rim(row,t):
                h,r,d,_,_,offset=row
                return r*sin(t),-h,offset-d*cos(t)*.84
            for j in range(8):
                a,b=j*pi/8-pi/2,(j+1)*pi/8-pi/2
                quad(feather,[rim(upper,a),rim(upper,b),rim(lower,b),rim(lower,a)],.62+.23*cos(a),
                     uv=[(9,3),(9,8),(62,8),(62,3)])
            for j in reversed(range(len(cuts)-1)):
                pts,uv=zip(section(upper,j),section(upper,j+1),section(lower,j+1),section(lower,j))
                quad(tex,pts,1.08-.27*cuts[j]+(.11 if j%2 else -.07),uv=uv)
    sculpt([(55,54,38,53,60,0),(77,47,32,49,77,0),(112,37,29,39,112,0),
            (145,29,25,30,145,0),(172,25,21,24,172,0)],6)
    # Follow the ridges around the entire hem with a scalloped border.
    for j in range(20):
        def hem(i,h):
            t=pi*(i/20-.5)
            return 54*sin(t),-h,39*cos(t)+6*(i%2)
        quad(gilt,[hem(j,64),hem(j+1,64),hem(j+1,58),hem(j,58)],.86)
    sculpt([(106,18,19,16,106,17),(124,48,33,45,124,13),(145,60,37,60,145,7),
            (175,56,35,55,175,4),(198,53,30,53,198,0),(216,30,19,29,216,0),
            (223,4,5,5,223,0)],1)
    sculpt([(178,6,4,6,178,40),(195,30,22,25,195,22),(207,40,28,39,207,14),
            (234,32,31,31,234,11),(254,25,23,23,254,9),(269,10,10,9,269,7),
            (276,0,0,0,274,6)],0)
    # Separate stone facets for the brow, nasal ridge, cheekbones and
    # armoured fingers. Each section runs from temple to temple, with z
    # measured in front of the centre seam of the hood.
    def palette():
        for j,col in enumerate(c+METAL+m.jewel):
            s.box(0,j*6,12,6,col)
            s.box(2,j*6+1,7,1,s.tone(col,1.08))
            s.box(7,j*6+4,3,1,s.tone(col,.89))
    rock=capture('carving%d'%k,palette,(0,0,12,120))
    def facet(pts,level,light=1.):
        v=6*level+1
        quad(rock,pts,light,uv=[(1,v),(11,v),(11,v+4),(1,v+4)])
    def carving(rings,levels):
        # Continuous cross-sections; the last point rounds into the
        # underlying hood or hand, rather than facing the eye.
        n=len(levels)
        def p(row,i):
            x,h,z,w,d=row
            t=pi*(i/n-.5)
            return x+w*sin(t),-h,z+d*cos(t)
        for a,b in zip(rings,rings[1:]):
            for i,level in enumerate(levels):
                facet([p(a,i),p(a,i+1),p(b,i+1),p(b,i)],level)
    carving([(0,254,30,1,1),(0,242,35,14,9),(0,231,38,17,11),
             (0,217,40,17,10),(0,203,42,12,9),(0,194,41,4,7),(0,192,40,0,1)],
            [1,3,5,4,3,2,2,1])
    for sign in [1,-1]:
        def mask(points,level):
            facet([(sign*u,-h,z) for u,h,z in points],level)
        # Recessed sockets, crystalline eyes and a chipped temple guard.
        mask([(0,229,50),(15,234,44),(15,224,45),(0,220,52)],0)
        mask([(3,226,52),(13,229,47),(11,226,48),(4,223,52)],18)
        mask([(5,226,53),(10,227,50),(9,225,51),(6,225,53)],19)
        mask([(0,231,53),(14,236,45),(16,233,45),(1,227,53)],6 if sign<0 else 4)
        mask([(4,219,51),(16,224,45),(13,212,47),(9,207,48)],5 if sign<0 else 3)
        mask([(4,218,52),(15,222,46),(11,215,49),(7,211,50)],3)
        mask([(0,232,54),(3,225,52),(4,215,53),(0,214,58)],6 if sign<0 else 3)
        mask([(0,214,58),(4,215,53),(3,212,51),(0,211,52)],1)
        mask([(0,207,52),(7,209,50),(7,207,50),(0,205,52)],1)
        mask([(0,204,53),(6,205,50),(3,202,52),(0,202,53)],5)
        mask([(0,256,32),(13,242,39),(10,241,42),(0,251,36)],13)
        mask([(0,251,38),(4,245,41),(3,237,47),(0,233,50)],11)
        mask([(0,248,40),(3,243,43),(1,237,48),(0,235,49)],18 if sign<0 else 17)
        # Hands emerge from carved bracers on both sides of the seal.
        carving([(sign*44,166,21,6,9),(sign*49,151,24,12,14),
                 (sign*43,137,32,14,15),(sign*32,120,40,11,12),
                 (sign*28,116,41,5,5)],[1,4,6,5,3,2])
        carving([(sign*35,143,39,9,10),(sign*33,139,41,11,12),
                 (sign*30,128,45,10,9),(sign*28,121,44,8,7)],[9,11,14,13,11,9])
        carving([(sign*24,145,44,5,8),(sign*20,138,46,12,12),
                 (sign*19,124,44,11,11),(sign*20,120,42,6,8)],[2,4,6,5,3,1])
    # Heavy moulding around the convex glass reliquary.
    def bezel(j,r,z):
        t=j*pi/12
        return r*cos(t),-149+r*sin(t),z
    for j in range(24):
        for r,z,d,level in [(22,45,58,10+j%3),(22,58,59,13),(20,59,61,14)]:
            v=r if z==45 else r-2
            facet([bezel(j,r,z),bezel(j+1,r,z),bezel(j+1,v,d),bezel(j,v,d)],level)
    def medallion(): m.rosette(20,20,18)
    jewel=capture('seal%d'%k,medallion,(0,0,40,40))
    for j in range(24):
        def sample(i,r):
            t=i*pi/12
            return 20+r*cos(t),20+r*sin(t)
        quad(jewel,[bezel(j,19,61),bezel(j+1,19,61),bezel(j+1,0,67),bezel(j,0,67)],1.2,
             uv=[sample(j,17),sample(j+1,17),(20,20),(20,20)])
    for sign in [-1,1]:
        for j in range(4):
            px=sign*(8+5*j)
            h=132+3*j
            carving([(px,h,60,1,1),(px,h-3,60,3,5),(px+2*sign,h-10,56,3,6),
                     (px+4*sign,h-13,52,1,3)],[2,6,7,4,2])
        carving([(sign*26,155,52,1,2),(sign*24,151,54,4,6),
                 (sign*22,144,55,4,6),(sign*20,139,51,3,3)],[2,5,7,5,2])
    # Keep one local casting so each guardian can face its own approach.
    body=faces[statue:]
    del faces[statue:]
    return body


def guardian(body,height,scale,angle,spread=1.,sweep=0):
    # Fold the flight feathers from the shoulder sockets. The innermost
    # row stays buried in the robe, even when the tips drop to the hem.
    for tex,pts,uv,light,kind,flex in body:
        wing=tex.startswith("quill")
        def bend(x,y,z):
            if wing:
                reach=max(0,abs(x)-30)
                x+=(1 if x>0 else -1)*(spread-1)*reach
                y+=sweep*reach
                z-=.46*(1-spread)*reach
            return ((x*cos(angle)-z*sin(angle))*scale,-height+(y+55)*scale,
                    (x*sin(angle)+z*cos(angle))*scale)
        quad(tex,[bend(*p) for p in pts],light,kind,uv,flex)


def lantern(k,x):
    # An octagonal lantern fills each vacant capital beside the gate.
    # Limit their height to leave clear sky either side of the keystone.
    def ring(i,h,r):
        a=i*pi/4
        return x+r*cos(a),-h,r*sin(a)
    for h,v,r,d,tex in [(184,190,17,13,'molding'),(190,201,12,16,'nimbus'),
                        (201,213,16,10,'nimbus'),(213,217,14,15,'molding'),
                        (217,238,15,0,'flank')]:
        for i in range(-1,4):
            quad(tex+str(k),[ring(i,v,d),ring(i+1,v,d),ring(i+1,h,r),ring(i,h,r)],
                 [.55,.74,1.06,1.19,.82][i+1])


def pillar_materials(k, mason):
    # One pointed window per facet keeps the glazing legible at a distance.
    c, g = mason.stone, METAL
    glass = ("642721 ad4921 f38b32 ffd76c fff9be" if not k else
             "122b4a 145586 269ead 7de1de f1ffff").split()
    def lancet():
        s.box(0,0,20,40,c[1])
        for x,level in enumerate([0,5,7,4,2]):
            s.box(x,0,1,40,c[level])
            s.box(19-x,0,1,40,c[max(0,level-2)])
        for inset,shade in [(0,g[4]),(1,g[1]),(3,INK)]:
            x = 1+inset
            s.poly(shade,x,39, x,15, 4+inset,8, 10,1+inset,
                   16-inset,8, 19-inset,15, 19-inset,39)
        for y in range(8,37):
            r = min(5,1+(y-8)//2)
            s.box(10-r,y,2*r,1,glass[min(3,(y-8)//6)])
        s.gem(10,26,3,9,glass[4])
        s.path(g[2],5,19,14,19)
        s.path(g[1],5,33,14,33)
        s.box(2,37,16,1,g[5])
    def slate():
        for i in range(6):
            y = i*6
            for j,level in enumerate([1,2,3,4,5,1]):
                s.box(0,y+j,24,1,c[level])
            s.box(6+10*(i%2),y,1,5,c[1])
        s.box(0,0,2,36,g[5])
        s.box(22,0,2,36,g[2])
    def split():
        rng = Random(61+k)
        s.box(0,0,38,38,c[5])
        for _ in range(63):
            x,z = rng.randrange(37), rng.randrange(37)
            s.box(x,z,rng.randint(1,4),2,rng.choice(c[3:7]))
        for fissure in [(0,14,9,18,16,15,20,19,18,23,26,30,26,38),
                        (20,19,24,17,27,11,33,9,33,5)]:
            s.path(c[7],*(a+1 for a in fissure),w=2)
            s.path(c[1],*fissure,w=2)
    capture('break%d'%k,split,(0,0,38,38))
    return (capture('lancet%d'%k,lancet,(0,0,20,40)),
            capture('slate%d'%k,slate,(0,0,24,36)))


def pinnacle(k, base, radius, window, roof, glass, slate):
    # Seat the octagon on the capital. Paint the far roof slopes before
    # the near ones, with a single gold finial above the ridge.
    trim, gold = 'molding%d'%k, 'nimbus%d'%k
    def point(i,h,r):
        angle = (i+.5)*pi/4
        return round(r*cos(angle)),-base-h,round(r*sin(angle))
    def ring(material,low,high,r,t):
        for i in [6,5,7,4,0,3,1,2]:
            shade = [.58,.78,1.04,1.27,1.13,.91,.72,.64][i]
            quad(material,[point(i+1,high,t),point(i,high,t),
                           point(i,low,r),point(i+1,low,r)],shade)
    ring(trim,0,7,radius+4,radius)
    ring(gold,7,11,radius,radius)
    eave = 11+window
    if window:
        ring(glass,11,eave,radius-1,radius-1)
    ring(gold,eave,eave+4,radius+2,radius+4)
    peak = eave+4+roof
    if roof>36:
        ring(slate,eave+4,eave+17,radius+4,radius-3)
        ring(gold,eave+17,eave+21,radius-3,radius)
        ring(slate,eave+21,peak,radius,4)
    else:
        ring(slate,eave+4,peak,radius+4,4)
    ring(gold,peak,peak+5,4,6)
    ring(gold,peak+5,peak+20,6,0)


def fracture(k, top, tilt, side, front_tex, cap):
    # Clip both fluted walls at the same torn edge. The exposed stone
    # spans the whole section and slopes toward the missing corner.
    rng = Random(top)
    stone = 'break%d'%k
    rim = []
    for x,z in [(-22,-22),(-22,0),(-22,22),(0,22),(22,22),(22,0),(22,-22),(0,-22)]:
        height = top + round(x*tilt) + rng.randrange(-8,9)
        rim.append((x,-height,z))
    for j in range(4):
        a,b = rim[j:j+2]
        pts = [a,b,(b[0],-24,b[2]),(a[0],-24,a[2])]
        if j<2:
            quad(side,pts,1.07,LEFT,[((z+22)*32/44,136+y) for x,y,z in pts])
        else:
            quad(front_tex,pts,.87,uv=[(49+x,cap+y) for x,y,z in pts])
    # Follow the full perimeter with a chipped bevel. Sample one
    # continuous crack across the top, even where the facets change.
    bevel = [(round(x*.84),y-rng.randrange(2,7),round(z*.84)) for x,y,z in rim]
    center = (0,-top-3,0)
    for j in range(8):
        i = (j+1)%8
        quad(stone,[bevel[j],bevel[i],rim[i],rim[j]],1.18 if j<2 else .85,
             uv=[(0,0),(32,0),(32,4),(0,4)])
        pts = [bevel[j],bevel[i],center,center]
        quad(stone,pts,rng.uniform(.94,1.14),
             uv=[(19+x,19+z) for x,y,z in pts])


def sealed_gate(k, mason, trim):
    """Set the doors in the rebate between the stone throat and front arch."""
    g = METAL
    metal = ('0c101c', '1d2030', '303349', '535465', '928e88', 'e8d8ae')
    wood = ('0e111e', '191c29', '282838', '363040') if k else ('16121b', '251c26', '392932', '48313a')
    def doors():
        # Dark oak backing, a pair of tall lancets and forged uprights.
        rng = Random(523+k)
        s.box(0,0,120,246,wood[0])
        for x in range(0,120,10):
            for u in range(1,10):
                for y in range(0,246,13):
                    col = wood[1 if u==9 else (3 if u==1 else 2)]
                    s.box(x+u,y,1,13,s.tone(col,rng.uniform(.8,1.08)))
        for x in [30,90]:
            for radius, color in [(26,INK),(24,g[2]),(23,g[4]),(22,INK),(19,metal[3]),(18,metal[1])]:
                for sign in (-1,1):
                    edge = [(x+sign*radius*(1-(i/16)**2),88-radius*2*i/16) for i in range(17)]
                    s.path(color,(x+sign*radius,220),*edge)
            mason.jewel_cut(x,70,6)
            s.gem(x,192,9,23,INK)
            s.gem(x,192,7,20,g[3])
            s.gem(x,192,6,18,metal[1])
            s.gem(x,192,3,9,g[4])
        for x in range(0,121,15):
            if x in (30,90): continue
            for u,col in enumerate((INK,metal[4],metal[3],metal[2],metal[1],metal[0],INK)):
                s.box(x-3+u,0,1,246,col)
            s.path(g[2],x,0,x,246)
        for y in [86,146,224]:
            for j,col in enumerate((INK,g[4],g[1],metal[3],metal[2],metal[2],metal[1],g[3],INK)):
                s.box(0,y+j,120,1,col)
            for x in range(0,121,15):
                s.gem(x,y+4,4,4,INK)
                s.gem(x,y+4,2,2,g[3])
                s.box(x-1,y+3,2,1,g[6])
        # Each half of a chain terminates under the raised lock plate.
        for sign in (-1,1):
            for rise in (-1,1):
                for i in range(10):
                    x = 60+sign*(15+5*i)
                    y = 145+rise*(10+4*i)+round(5*sin(i*pi/9))
                    s.oval(x,y,5,4,metal[0])
                    s.oval(x,y,4,3,g[3])
                    s.oval(x,y,3,2,g[0])
                    s.path(g[5],x-3,y-2,x,y-3,x+2,y-2)
                    s.path(g[2],x,y,x+sign*4,y+rise*3,w=2)
        for j,col in enumerate((INK,g[4],g[1],*metal[1:4],metal[1],INK,INK,INK)):
            s.box(0,236+j,120,1,col)
        # Occlusion under the projecting stone rim and along both jambs.
        for y in range(246):
            radius = 60*(1-(max(0,81-y)/81)**2)
            for x in range(120):
                depth = max(0,min(1,(radius-abs(x-59.5))/13))
                s.im.putpixel((x,y),s.tone(s.im.getpixel((x,y))[:3],.48+.52*depth))
    leaf = capture('doors%d'%k,doors,(0,0,120,246))
    front(leaf,-60,-246,-6,1.18)
    quad(trim,[(-60,0,-6),(60,0,-6),(60,0,0),(-60,0,0)],.82)
    def lock():
        for r,col in [(24,INK),(23,g[5]),(22,g[2]),(21,g[1]),(19,g[4]),(18,metal[0]),(16,metal[2])]:
            s.oval(25,25,r,r,col)
        for i in range(16):
            a = i*pi/8
            s.oval(round(25+20*cos(a)),round(25+20*sin(a)),1,1,g[5])
        for i in range(8):
            a = i*pi/4
            def point(t,r):
                return (25+r*cos(t),25+r*sin(t))
            v = point(a,18 if i%2==0 else 13)
            s.poly(g[3],(25,25),point(a-.48,8),v,point(a+.48,8))
            s.poly(g[6],(25,25),point(a-.48,8),v)
        mason.jewel_cut(25,25,7)
    plate = capture('lock%d'%k,lock,(0,0,51,51))
    def rim(i,z):
        return 24*cos(i*pi/12),-101+24*sin(i*pi/12),z
    for i in range(24):
        quad(trim,[rim(i,-6),rim(i+1,-6),rim(i+1,1),rim(i,1)],.65)
    front(plate,-25,-126,1,1.15)


def architecture(k):
    s.palette(bool(k))
    m = Cathedral(k)
    side, trim, lid = panels(k,m)
    key = 'watchman%d'%k
    model(key)
    im,x,y = wilds.sprites[key]
    body = sculpture(k,m,material(key,im),x,y,trim,lid,side)
    base = faces.copy()
    guardian(body,55,1.,.26)
    model(key+"_1")
    faces.extend(base)
    guardian(body,55,.93,1.19,.65,.82)

    glass, slate = pillar_materials(k,m)
    for i, h in [(1,166),(2,210)]:
        key = 'pillar%d_%d'%(k,i)
        model(key)
        def carve():
            m.shaft(210,400,21,h)
            m.weather()
        cap = h+4
        tex = capture(key,carve,(161,400-cap,260,404))
        # Square courses. Build upwards so projecting rims always hide
        # the upper edge of the course below, even at the near corner.
        def block(r,top,bottom,wall,front_tex,uv=None):
            prism(0,top,bottom,r,2*r,wall,lid)
            quad(front_tex,[(-r,top,r),(r,top,r),(r,bottom,r),(-r,bottom,r)],.87,uv=uv)
        for j,r in enumerate([34,30,26]):
            block(r,-8*(j+1),-8*j,trim,trim)
        foot = faces.copy()
        block(22,24-h,-24,side,tex,[(27,cap+24-h),(71,cap+24-h),(71,cap-24),(27,cap-24)])
        for j,r in enumerate([25,29,34]):
            block(r,16-h-8*j,24-h-8*j,trim,trim)
        contact(k,0,0,31,31,h)
        if i==1:
            courses=faces.copy()
            for index,(radius,window,roof) in enumerate([(21,43,29),(16,33,49),(24,30,18)]):
                if index:
                    model(key+"_%d"%index)
                    faces.extend(courses)
                pinnacle(k,h,radius,window,roof,glass,slate)
            # Ruins share the plinth and fluting of the lantern columns.
            for index,(top,tilt) in enumerate([(104,.48),(62,-.52),(84,-.23),(39,.17)]):
                model('pillar%d_0'%k+('_%d'%index if index else ''))
                faces.extend(foot)
                fracture(k,top,tilt,side,tex,cap)
            continue
        # Omit the lantern housing on the taller pennant shafts.
        pinnacle(k,h,19,0,42,glass,slate)
        cloth = capture('banner%d'%k,lambda: m.banner(210,200,124),(180,196,241,331))
        for j in range(15):
            a, b = 9*j, 9*(j+1)
            quad(cloth,[(-30,a-195,24),(31,a-195,24),(31,b-195,24),(-30,b-195,24)],
                 1.07,SILK,[(0,a),(61,a),(61,b),(0,b)],(a/135,b/135))
    for name in ['gate','altar','chest','fire']:
        key = name+str(k)
        model(key)
        im,x,y = wilds.sprites[key]
        if name=='gate':
            # Leave both capitals bare for the free-standing castings.
            class Arch(Cathedral):
                def effigy(self,x,y):
                    self.course(x,y+3,26,6,True)
                def wings(self,x,y,size):
                    # Short overlapping feathers leave the central spire clear
                    # when the east axis foreshortens one side of the crown.
                    for sign in (-1,1):
                        for i in range(5):
                            u,v=x+sign*(64-5*i),y-44+12*i
                            base=x+sign*16
                            s.poly(INK,base,y+16,u,v,u-sign*5,v+15,base,y+25)
                            s.poly(METAL[2],base,y+16,u-sign*2,v+3,u-sign*6,v+11,base,y+23)
                            s.path(METAL[5],base,y+16,u-sign*2,v+3)
                            s.path(METAL[4],base,y+19,u-sign*7,v+11)
            arch=Arch(k)
            wilds.begin()
            arch.gate(210,400)
            arch.weather()
            x0,y0,x1,y1=s.im.getbbox()
            im,x,y=s.im.crop((x0,y0,x1,y1)),x0-210,y0-400
        tex = material(key,im)
        if name=='gate':
            # The crown is seen from above. Give the voussoirs their own
            # stone caps, with continuous bronze drip rails on both sides.
            def coping():
                c = arch.stone
                for j in range(56):
                    level = [1,6,4,3,2,1,0,3][min(j,55-j,7)]
                    s.box(0,j,24,1,s.tone(c[level],.91+.1*sin(.4*j)))
                for j in (3,52):
                    s.box(0,j,24,1,METAL[4])
                s.box(0,7,1,42,c[1])
                s.box(1,7,1,42,c[5])
                s.box(0,13,24,1,c[4])
                s.box(0,44,24,1,c[2])
                s.gem(12,28,5,8,c[2])
                s.gem(12,27,4,7,c[4])
                s.gem(12,26,2,4,c[3])
            cap = capture('coping%d'%k,coping,(0,0,24,56))
            # Buttresses and the stone throat behind the portcullis.
            for sign in (-1,1):
                prism(sign*141,-166,-10,19,38,side,lid,0)
                prism(sign*96,-176,-1,29,58,side,lid,0)
                prism(sign*96,-23,1,35,62,trim,lid,0)
                u = sign*60
                quad(side,[(u,-165,0),(u,-165,-58),(u,0,-58),(u,0,0)],.49,
                     RIGHT if sign<0 else LEFT)
                # Individual voussoirs follow the same pointed arch as
                # Cathedral.gate. The open passage has a real soffit.
                for radius,stone,light in [(126,cap,1.06),(60,trim,.54)]:
                    def arc(j,z):
                        return sign*radius*(1-(j/24)**2),-165-radius*1.36*j/24,z
                    for j in range(0,24,2):
                        quad(stone,[arc(j,-56),arc(j+2,-56),arc(j+2,0),arc(j,0)],light)
            # The open and closed meshes share the complete surround.
            # The closed grille must occlude the return faces behind it,
            # while the front stones must occlude the top of the grille.
            rebate = len(faces)
            assert im.crop((-43-x,-180-y,43-x,-y-10)).getbbox() is None
            front(tex,x,y,0)
            # Raised sun boss on the keystone, with an enamel face.
            for j in range(28):
                def rim(i,r,z):
                    t=i*pi/14
                    return r*cos(t),-283+r*sin(t),z
                quad(trim,[rim(j,29,0),rim(j+1,29,0),rim(j+1,29,6),rim(j,29,6)],.91)
            for j in range(28):
                coords=[rim(j,29,6),rim(j+1,29,6),rim(j+1,0,9),rim(j,0,9)]
                quad(tex,coords,1.08,uv=[(a-x,b-y) for a,b,_ in coords])
            for sign in [-1,1]:
                prism(sign*96,-184,-173,28,44,trim,lid,19)
                quad(trim,[(sign*96+u,v,19) for u,v in
                     [(-28,-184),(28,-184),(28,-173),(-28,-173)]])
                lantern(k,sign*96)
            surround = faces
            model('sealed%d'%k)
            faces.extend(surround[:rebate])
            sealed_gate(k,m,trim)
            faces.extend(surround[rebate:])
        elif name=='altar':
            # Carved plinth and stepped foot, capped by the solar wheel.
            for j,r in enumerate([45,39,33]):
                h=-8*j
                prism(0,h-8,h,r,r*1.6,trim,lid)
                quad(trim,[(-r,h-8,r*.8),(r,h-8,r*.8),(r,h,r*.8),(-r,h,r*.8)])
            prism(0,-76,-24,14,28,side,lid)
            quad(side,[(-14,-76,14),(14,-76,14),(14,-24,14),(-14,-24,14)])
            for j in range(2):
                r=19+j*6
                h=-69-7*j
                prism(0,h-7,h,r,2*r,trim,lid)
                quad(trim,[(-r,h-7,r),(r,h-7,r),(r,h,r),(-r,h,r)])
            dial=len(faces)
            # A raised solar dial, flanked by swept stone wings.
            xs = [x,-36,-18,-9,9,18,36,x+im.width]
            depths = [-9,-3,7,10,10,7,-3,-9]
            for j,(a,b) in enumerate(zip(xs,xs[1:])):
                u,v = depths[j:j+2]
                quad(tex,[(a,y,u),(b,y,v),(b,-72,v),(a,-72,u)],
                     uv=[(a-x,0),(b-x,0),(b-x,-72-y),(a-x,-72-y)])
            for j in range(32):
                def ring(i,z):
                    t=i*pi/16
                    return (25*cos(t),-108+25*sin(t),z)
                quad(trim,[ring(j,-6),ring(j+1,-6),ring(j+1,13),ring(j,13)],.87)
            jewel=capture('dial%d'%k,lambda:m.rosette(28,28,25),(0,0,56,56))
            front(jewel,-28,-136,13)
            turn(dial,.38)
        elif name=='chest':
            # A curved coopered lid, two riveted bands and oak end panels.
            def oak():
                for j in range(7):
                    s.box(0,j*6,56,6,'301d26')
                    s.box(0,j*6,56,5,'855035')
                    s.box(0,j*6,56,1,'bd8550')
                for i in [0,9,43,52]:
                    for a,col in enumerate((INK,METAL[4],METAL[2],INK)):
                        s.box(i+a,0,1,42,col)
                    for j in range(3,42,8): s.box(i+1,j,2,2,METAL[6])
            wood=capture('oak_lid%d'%k,oak,(0,0,56,42))
            prism(0,-24,0,28,32,wood,None)
            for i in range(10):
                def hoop(x,t):
                    return x,-24-13*sin(t*pi/10),-16*cos(t*pi/10)
                quad(wood,[hoop(-28,i),hoop(28,i),hoop(28,i+1),hoop(-28,i+1)],
                     1.19-.38*i/10,uv=[(0,i*4),(56,i*4),(56,i*4+4),(0,i*4+4)])
                quad(wood,[(-28,-24,0),hoop(-28,i),hoop(-28,i+1),(-28,-24,0)],.79,
                     uv=[(28,24),(28-16*cos(i*pi/10),24-13*sin(i*pi/10)),
                         (28-16*cos((i+1)*pi/10),24-13*sin((i+1)*pi/10)),(28,24)])
            front(tex,x,y,16)
        else:
            # Faceted bronze cup with a flared lip, glowing coals and claws.
            prism(0,-8,0,16,32,trim,lid)
            quad(trim,[(-16,-8,16),(16,-8,16),(16,0,16),(-16,0,16)])
            def coal():
                s.box(0,0,36,36,'491523')
                rng=Random(76)
                for i in range(156):
                    s.box(rng.randrange(35),rng.randrange(35),2,2,rng.choice(['fe6825','f5bc49','a6341e']))
            embers=capture('ember%d'%k,coal,(0,0,36,36))
            def bowl(j,h,r):
                return r*cos(j*pi/6),-h,r*sin(j*pi/6)
            for i in range(12):
                for h,r,t,w in [(7,13,14,8),(14,8,24,12),(24,12,35,19)]:
                    a,b=bowl(i,h,r),bowl(i+1,h,r)
                    p,q=bowl(i,t,w),bowl(i+1,t,w)
                    if i in range(1,8):
                        quad('nimbus%d'%k,[p,q,b,a],1.-.3*cos(i*pi/6))
                quad(embers,[p,q,(0,-35,0),(0,-35,0)],1.2)
            for j in [2,5,8,11]:
                x,h,z=bowl(j,36,17)
                quad('nimbus%d'%k,[(x,-55,z),(x+3,h,z),(x,-29,z),(x-3,h,z)])


def spray(tone, variant):
    """Paint a tilted fan of twigs. Light breaks along the outer leaf edges."""
    rng = Random(7743+variant*141)
    leaves = ancients.CANOPIES[tone].split()
    image = Image.new("RGBA",(100,78))
    pen = ImageDraw.Draw(image)
    def c(v):
        return '#'+leaves[max(0,min(7,int(v)))]
    # Each tuft is a branch with several partially overlapping sprays.
    # The lower side has almost no isolated highlights.
    pen.ellipse((23,26,75,55),c(0))
    tilt = rng.uniform(-.26,.26)
    fingers = []
    for i in range(13):
        a = i*2*pi/13+rng.uniform(-.19,.19)
        r = rng.uniform(.53,.87)
        fingers.append((r*cos(a),r*sin(a)))
    fingers += [(rng.uniform(-.46,.46),rng.uniform(-.42,.3)) for _ in range(6)]
    for u,v in sorted(fingers,key=lambda p:-p[1]+abs(p[0])*.25):
        x,y = 50+36*u,39+24*v+u*tilt*28
        size = rng.uniform(.75,1.19)
        base = 2.85-1.42*u-2.12*v+rng.uniform(-.6,.5)
        pen.ellipse((x-10*size,y-6*size,x+10*size,y+7*size),c(base-1.85))
        for _ in range(19):
            a = rng.uniform(0,2*pi)
            r = rng.random()**.59
            dx,dy = cos(a)*r,sin(a)*r
            px,py = round(x+dx*13*size),round(y+dy*8*size)
            level = base-.72*dx-1.25*dy+rng.uniform(-.95,.51)
            length = rng.randint(2,5)
            slant = rng.choice([-2,-1,-1,0,1])
            pen.line((px-length,py+2,px+2,py+slant+1),c(level-1),3)
            pen.line((px-length,py,px+2,py+slant),c(level),2)
            if rng.randrange(3):
                pen.line((px-1,py,px+1,py-2),c(level+.83),2)
            if level>3.1 and rng.randrange(4)==0:
                pen.line((px-3,py-1,px-2,py-2),c(level+1.3),2)
    return image


def oaks():
    # Keep terrain silhouettes and limbs in register with the shadow maps.
    # The crown now has a far shell, a recessed centre and individual
    # branches that reach out beyond the trunk toward the viewer.
    for tone in range(5):
        for v in range(7):
            material('spray%d_%d'%(tone,v),spray(tone,v))
    for k in range(10):
        key = 'oak%d'%k
        model(key)
        wilds.begin()
        rng = Random(3137+k)
        boughs = []
        def foliage(x,y,r,light,near):
            # The three sprays at a branch tip share a depth and a gust.
            if not near or len(boughs)%3==0:
                width = max(.26,1.-(x/198)**2-((y+255)/163)**2)**.5
                dist = rng.uniform(26,86)*width
                foliage.z = dist if near else -dist
                foliage.phase = rng.randrange(1,26)/31
            z = foliage.z+rng.uniform(-7.,7.)
            # Keep the trunk side cool and allow a few sunlit tips
            # through gaps in the canopy on the far side.
            shade = max(.52,min(1.33,.68+light*.14+(-y-240)*.0011-x*.0009))
            if not near: shade *= .79
            tex = 'spray%d_%d'%(k%5,rng.randrange(7))
            boughs.append((z,x,y,r,shade,foliage.phase,tex))
        def capture_wood():
            bounds = s.im.getbbox()
            material(key,s.im.crop(bounds))
            capture_wood.box = bounds
            wilds.begin()
        tips = ancients.oak(k,capture_wood,foliage)
        # Sparse young growth at the ends of the woody forks. Its stem
        # follows the nearby wood rather than the deep crown behind it.
        twigs = Random(5019+k)
        twigs.shuffle(tips)
        perched = []
        for x,y in tips:
            if abs(x)<91 and y>-232: continue
            if any((u-x)**2+(v-y)**2<45**2 for u,v in perched): continue
            perched.append((x,y))
            tex = 'spray%d_%d'%(k%5,twigs.randrange(7))
            z = 14*cos(x/48)+8*sin(.019*y+k)*sin(x/79)
            for i in range(3):
                boughs.append((max(2,z+9+i),x+twigs.uniform(-11,11),y-i*6,
                               twigs.uniform(9,18),twigs.uniform(.79,1.14),
                               .13*i,tex))
            if len(perched)>=(4 if k in (7,9) else 10): break

        def crown(near):
            for z,x,y,r,shade,phase,tex in sorted(boughs):
                if (z>0)!=near: continue
                rx,ry = r*rng.uniform(1.11,1.42),r*rng.uniform(.85,1.11)
                slope = rng.uniform(-.23,.23)
                # Convex patches keep a rounded silhouette when viewed
                # obliquely. The back edge recedes from the lit cheek.
                def point(u,v):
                    return x+rx*u,y+ry*v+slope*rx*u,z+r*(.52-.26*(u*u+v*v))
                for u in (-1,0):
                    for v in (-1,0):
                        corners = [(u,v),(u+1,v),(u+1,v+1),(u,v+1)]
                        quad(tex,[point(*q) for q in corners],shade,LEAVES,
                             [(50+50*a,39+39*b) for a,b in corners],phase)
        crown(False)
        x,y,u,v = capture_wood.box
        # The fluted bole swells toward the viewer. Keep the root flare
        # fixed at the soil and let the two large lateral forks diverge.
        def wood(a,b):
            px,py = x-210+a,y-400+b
            anchored = min(1.,max(0.,-py/74))
            z = anchored*(14*cos(px/48)+8*sin(.019*py+k)*sin(px/79))
            return px,py,z
        for i in range(14):
            for j in range(12):
                uv = [(a*(u-x)/14,b*(v-y)/12) for a,b in
                      [(i,j),(i+1,j),(i+1,j+1),(i,j+1)]]
                quad(key,[wood(*q) for q in uv],1.09,BARK,uv)
        crown(True)


def outcrops(k):
    global faces
    c = Cathedral(k).stone
    rng = Random(231+k)
    def face():
        for j in range(24):
            s.box(0,j,32,1,c[4 if j<17 else 3])
        for x,y in [(2,8),(21,15),(16,19),(10,2),(27,3)]:
            s.box(x,y,4,1,c[5])
            s.box(x,y+1,3,1,c[3])
        s.path(c[6],0,0,31,0)
        s.path(c[2],0,23,31,23)
        s.path(c[2],8,0,9,6,14,9,12,16)
        s.path(c[5],9,1,10,5,15,9)
    capture('stone%d'%k,face,(0,0,32,24))
    def moss():
        s.box(0,0,32,18,c[5])
        colors = (['294238','4d643e','7b8843','b7a256'] if k==0 else
                  ['1c2438','303747','415571','688397'])
        for j in range(42):
            x,y = rng.randrange(30),rng.randrange(10)
            s.box(x,y,rng.randrange(2,7),rng.randrange(2,6),rng.choice(colors[0:3]))
            s.box(x,y,2,1,rng.choice(colors[2:]))
        s.path(c[7],0,17,31,17)
    capture('lichen%d'%k,moss,(0,0,32,18))
    # Plan coordinates, with the same central obstruction as the baked grid.
    # A fallen lintel, fractured bedrock, a tall split wedge and lower scree.
    groups = [
        [(-22,-7,14,10,16), (4,1,29,13,22), (-33,9,10,8,7)],
        [(20,-2,16,13,34), (-14,1,17,14,42), (1,12,10,7,10)],
        [(-21,-6,16,11,11), (11,0,21,15,43), (-8,7,13,9,21), (-31,9,8,6,6)],
        [(17,-5,18,8,11), (-14,0,23,14,27), (24,9,14,9,17)],
        [(-30,-4,9,9,20), (0,-2,19,15,30), (26,9,11,8,12), (-16,13,14,7,8)],
    ]
    for j,group in enumerate(groups):
        model('rock%d_%d'%(k,j))
        for x,z,r,d,h in sorted(group,key=lambda p:.75*p[1]-.625*p[0]):
            shard(rng,k,x,z,r,d,h,rng.uniform(-.57,.57),mossy=h>13)
        for i in range(13):
            t=rng.random()*pi*2
            x=cos(t)*rng.uniform(34,54)
            z=sin(t)*rng.uniform(16,26)
            chip(rng,k,x,z,rng.uniform(1,5))

    # Fallen fragments belong on the ground around the broken shafts.
    key='pillar%d_0'%k
    for i in range(4):
        faces=models[key+('_%d'%i if i else '')]
        for j in range(10):
            chip(rng,k,rng.uniform(-33,33),rng.uniform(35,46),rng.uniform(1,5))


def contact(k,x,z,r,d,h=0):
    quad('contact%d'%k,[(x-r,-h,z-d),(x+r,-h,z-d),(x+r,-h,z+d),(x-r,-h,z+d)])


def chip(rng,k,x,z,r):
    # A sliver along the ground with one exposed edge.
    d=r*rng.uniform(.36,1.)
    contact(k,x,z,1.9*r,2*d)
    quad('stone%d'%k,[(x-r,-d,z),(x,-d,z-d),(x+r,-d,z),(x+.4*r,-d,z+.6*d)],
         rng.uniform(.73,1.21))
    quad('stone%d'%k,[(x-r,-d,z),(x+.4*r,-d,z+.6*d),(x+.4*r,0,z+.6*d),(x-r,0,z)],.53)


def shard(rng,k,x,z,r,d,h,angle,mossy=False):
    # Cut a different amount from each corner. Splay the sides up from
    # the footing to a tilted fracture plane with a freshly exposed lip.
    contact(k,x,z,r*1.6,d*1.8)
    corners=[]
    for i in range(4):
        for u,v in [(1,rng.uniform(.1,.8)),(rng.uniform(.1,.8),1)]:
            for j in range(i):
                u,v=-v,u
            corners.append((u,v))
    def point(u,v,lift):
        return (x+u*r*cos(angle)-v*d*sin(angle),-lift,
                z+u*r*sin(angle)+v*d*cos(angle))
    slope=rng.uniform(-.43,.43)
    pitch=rng.uniform(-.23,.23)
    rim=[]
    for u,v in corners:
        t=h*(.85+u*slope+v*pitch)
        w=rng.uniform(.73,.97)
        rim.append((point(u,v,0),point(u*w,v*w,t*.82),point(u*w*.82,v*w*.82,t)))
    tex='stone%d'%k
    for a,b in zip(rim,rim[1:]+rim[:1]):
        dx,dz=b[0][0]-a[0][0],b[0][2]-a[0][2]
        if dx+.8125*dz>0: continue
        shade=.78+.22*(dx-dz)/(dx*dx+dz*dz)**.5
        quad(tex,[a[1],b[1],b[0],a[0]],shade)
        quad(tex,[a[2],b[2],b[1],a[1]],shade+.33,uv=[(0,0),(32,0),(32,4),(0,4)])
    top='lichen%d'%k if mossy else tex
    uv=[(16+15*u,9+8*v) for u,v in corners]
    for j in range(0,8,2):
        run=[j,j+1,(j+2)%8]
        quad(top,[rim[i][2] for i in run]+[point(0,0,h*.89)],rng.uniform(.91,1.21),
             uv=[uv[i] for i in run]+[(16,9)])


def foundations():
    # Draw beneath the walls. Loose grit accumulates at the projecting
    # buttresses and along the darker west return, off the doorsteps.
    rng=Random(1703)
    for name,r in [('priory',150),('chapel',94),('minster',214),('lantern',50)]:
        model(name+'_sill')
        for x in range(-r,r,32):
            contact(0,x+12,1,39,rng.randint(9,17))
        for z in range(-75,1,23):
            contact(0,-r,z,13,34)
        for i in range(8 if r>100 else 4):
            u=rng.choice([-1,1])*rng.uniform(r*.51,r)
            for j in range(rng.randint(4,9)):
                x=u+rng.uniform(-15,15)
                chip(rng,0,x,rng.uniform(3,18),rng.uniform(.8,2.9))
        for i in range(12):
            chip(rng,0,-r-rng.uniform(2,14),rng.uniform(-63,6),rng.uniform(1,2.6))


def viaducts(k):
    # A segmented barrel vault recedes from the existing front arch.
    # Repaint its lip last so that the soffit shows only in the opening.
    s.palette(bool(k))
    s.stone, s.shade = ("414554","161826") if k else ("897e69","2c292b")
    m = Cathedral(k)
    c = m.stone
    def voussoir():
        for j in range(52):
            s.box(0,j,16,1,c[4 if j<6 else 3 if j<21 else 2])
        for j in (0,15,32,49):
            s.box(0,j,16,1,c[0])
            s.box(0,j+1,16,1,c[5])
        s.box(0,0,1,52,c[0])
        s.box(1,0,1,52,c[6])
    arch = capture('vault%d'%k,voussoir,(0,0,16,52))
    def rail():
        # Pierced brass parapet above the far curb.
        for x in range(0,151,15):
            s.path(INK,x,16,x,9,x+7,2,x+15,9,x+15,16,w=3)
            s.path(METAL[4],x,16,x,9,x+7,2,x+15,9,x+15,16)
            s.gem(x+7,6,2,4,METAL[5])
        for i,col in enumerate((INK,c[7],METAL[4],c[1])):
            s.box(0,i,150,1,col)
        for x in [0,75,149]:
            m.finial(x,18,3,17)
    def pendant():
        # Hammered sunburst, contrasting enamel and a pointed silhouette.
        for j in range(58):
            radius=min(13,1+j*.49,(59-j)*.64)
            for q,col in enumerate((INK,METAL[4],c[2],c[4])):
                if radius>q: s.path(col,15-radius+q,j,15+radius-q,j)
        for r,col in [(12,INK),(10,METAL[3]),(8,METAL[5]),(6,c[1]),(4,m.jewel[2]),(2,c[8])]:
            s.gem(15,35,r,r+4,col)
        s.path(METAL[6],15,3,15,19)
    crown=capture('crown%d'%k,pendant,(0,0,30,58))
    balustrade = capture('rail%d'%k,rail,(0,0,150,18))
    for i,(start,end,y) in enumerate(wilds.REGIONS[k]['bridges']):
        width = end-start
        key = 'span%d_%d'%(k,i)
        model(key)
        span = wilds.bridge(width,k)
        # Recessed masonry and raised gilded voussoirs follow the curve
        # of each opening. Keep transparent pixels in the live channel.
        pixels = span.load()
        for v in range(158,211):
            for u in range(16,16+width):
                if pixels[u,v][3]:
                    row = (v-158)//9
                    if (v-158)%9==0 or (u+row*13)%26==0:
                        pixels[u,v] = (*s.tone(pixels[u,v][:3],.72),255)
        # Faint metal inlays guide the eye along the old processional road.
        d=ImageDraw.Draw(span,'RGBA')
        for side in (-1,1):
            edge=80+side*54
            d.line((16,edge,16+width,edge),(39,25,29,170),3)
            d.line((16,edge,16+width,edge),(229,183,94,203))
            for u in range(30,width+12,28):
                d.polygon([(u-4,edge),(u,edge-4),(u+4,edge),(u,edge+4)],'#403338','#c99848')
        # A horizontal flagstone deck and vertical spandrel meet along
        # their shared edge. The spring line is a full storey above water.
        weathering.creepers(span,width,k)
        face = material(key,span.crop((0,139,width+33,232)))
        deck = material('deck'+key,span.crop((16,12,width+16,148)))
        def point(x,y,h):
            return x+.8125*y,-.625*x+.75*y-h,0
        def horizontal(texture,a,b,u,v,h=0,light=1.):
            quad(texture,[point(a,u,h),point(b,u,h),point(b,v,h),point(a,v,h)],light)
        def vertical(texture,a,b,y,h,base,light=1.,kind=STONE):
            quad(texture,[point(a,y,h),point(b,y,h),point(b,y,base),point(a,y,base)],light,kind)
        n = round(width/150)
        trim, slab = 'molding%d'%k, 'lid%d'%k
        gilt, shadow = 'nimbus%d'%k, 'contact%d'%k
        # The near bank hides everything below street level on its west
        # side. Invert the projection at that curb, including the soffit:
        # dropping one unit vertically shifts plan x west by 104/161.
        bank = .8125/(.75+.8125*.625)
        for j in range(n):
            a,b = round(j*width/n),round((j+1)*width/n)
            cx = (a+b)*.5
            def inner(t,z):
                x = cx+cos(t)*((b-a)*.5-17)
                drop = min((71-sin(t)*40)*1.32,x/bank)
                return point(x,z,-drop)
            for u in range(20):
                lo,hi = u*pi/20,(u+1)*pi/20
                quad(arch,[inner(lo,72),inner(hi,72),inner(hi,19),inner(lo,19)],
                     .86-.29*sin(lo),UNDER)
            # Continue the masonry onto the visible return. The pier at
            # the west bank is buried. The opposite one keys into the quay.
            quad(arch,[point(b-12,31,-12),point(b-12,72,-12),
                       point(b-12,72,-108),point(b-12,31,-108)],.68,UNDER)
        # Keep the carved arch at its original scale. Slice it obliquely
        # where it meets the bank, closing the far end flush to the wall.
        lip = 122*bank
        quad(face,[point(0,72,1),point(width+9,72,1),
                   point(width+9,72,-122),point(lip,72,-122)],.98,SPANDREL,
             [(16,0),(width+25,0),(width+25,93),(16+lip,93)])
        horizontal(deck,0,width,-72,72)
        # The stone sill runs across the avenue and flares into a wing
        # under each lantern. A narrow fillet of bronze seats the last
        # course of deck flags. Keep the centre traversable at grade.
        for anchor,sign in [(0,-1),(width,1)]:
            def u(distance):
                return anchor+sign*distance
            for y in (-64,0):
                quad(slab,[point(u(-2),y,0),point(u(-2),y+64,0),
                           point(u(20),y+64,0),point(u(20),y,0)],1.12)
            for x in (1,15):
                # Lay each strip lengthwise along the sill.
                quad(gilt,[point(u(x),-64,0),point(u(x),64,0),
                           point(u(x+3),64,0),point(u(x+3),-64,0)],.94)
            # A matching enamel stud covers the joint between slabs.
            stud = round(width/n)
            quad(deck,[point(u(0),-6,0),point(u(19),-6,0),
                       point(u(19),6,0),point(u(0),6,0)],1.26,
                 uv=[(stud-20,56),(stud+20,56),(stud+20,80),(stud-20,80)])
            horizontal(shadow,u(-21),u(67),48,118,0)
            for d,front,h,light in [(48,99,3,1.),(41,95,6,1.11)]:
                x0,x1 = sorted([u(0),u(d)])
                vertical(trim,x0,x1,front,h,h-4,.83)
                quad(trim,[point(x0,62,h),point(x0,front,h),
                           point(x0,front,h-4),point(x0,62,h-4)],.76)
                horizontal(slab,x0,x1,62,front,h,light)
            horizontal(gilt,u(4),u(37),64,67,6)
            horizontal(shadow,u(-16),u(49),-86,-45,0)
        # Seat the exposed piers on broad cutwater blocks. The toe
        # and its broken reflection share a waterline in light.gdshader.
        for j in range(1,n+1):
            x = round(j*width/n)
            for d,y,h,base in [(19,77,-103,-115),(16,75,-99,-104)]:
                # The last block is bonded to the far bank on the right.
                east = min(x+d,width+9)
                quad(trim,[point(x-d,48,h),point(x-d,y,h),
                           point(x-d,y,base),point(x-d,48,base)],.85,UNDER)
                vertical(trim,x-d,east,y,h,base,.86,SPANDREL)
                horizontal(slab,x-d,east,72,y,h,.86)
                horizontal(slab,x-d,x-12,48,72,h,.74)
        # The deck receives shadows before the actors. Both rails need
        # their own depth in the same pass as characters and vegetation.
        for y,h,layer in [(-69,44,'far'),(68,17,'near')]:
            model(layer+key)
            for j in range(n):
                a,b=round(j*width/n),round((j+1)*width/n)
                if y<0:
                    vertical(balustrade,a,b,-68,34,0)
                    horizontal('molding%d'%k,a,b,-74,-65,34,1.08)
                else:
                    vertical('molding%d'%k,a,b,72,9,-3)
                    horizontal('molding%d'%k,a,b,64,72,9,1.14)
            for j in range(n+1):
                u=round(j*width/n)
                vertical('molding%d'%k,u-9,u+9,y+7,h,-1)
                quad('molding%d'%k,[point(u-9,y-7,h),point(u-9,y+7,h),
                                     point(u-9,y+7,0),point(u-9,y-7,0)],.74)
                horizontal('lid%d'%k,u-9,u+9,y-7,y+7,h,1.18)
                if 0<j<n:
                    if y<0:
                        vertical(crown,u-12,u+12,y,87,37)
                    else:
                        vertical(crown,u-12,u+12,y+10,15,-42,.86)


def pack():
    # Keep two texels of clear border for filtered edge samples.
    atlas = Image.new("RGBA",(W,4096))
    x,y,row = 2,2,0
    origins = {}
    for key,im in sorted(images.items(),key=lambda entry:-entry[1].height):
        if x+im.width+2>W:
            y += row+4
            x,row = 2,0
        assert y+im.height+2<=atlas.height
        atlas.paste(im,(x,y))
        origins[key]=(x,y)
        row=max(row,im.height)
        x+=im.width+4
    h = y+row+2
    atlas.crop((0,0,W,h)).save('art/relief.png')
    with Path('art/relief.meshbin').open('wb') as f:
        f.write(struct.pack('<I',len(models)))
        for key,items in models.items():
            pos,uv,colors = [],[],[]
            for texture,points,coords,shade,kind,flex in items:
                x,y = origins[texture]
                for i,((u,v,z),(a,b)) in enumerate(zip(points,coords)):
                    # The canvas renderer transports the third coordinate
                    # alongside tint. One depth step is one southward plan pixel.
                    weight = flex[i//2] if isinstance(flex,tuple) else flex
                    pos.append((u,v))
                    uv.append(((x+a)/W,(y+b)/h))
                    colors.append((round(128+z),round(160*shade),kind*32+round(weight*31),255))
            f.write(struct.pack('<I',len(key))+key.encode()+struct.pack('<I',len(pos)))
            assert np.min(colors)>=0 and np.max(colors)<=255
            for array,dtype in [(pos,'<f4'),(uv,'<f4'),(colors,'u1')]:
                f.write(np.asarray(array,dtype=dtype).tobytes())
    print(len(models),'scenery meshes,',sum(map(len,models.values())),'faces,',W,'x',h,'texels')


if __name__=='__main__':
    wilds.make_props()
    oaks()
    conifers.build(sys.modules[__name__])
    for area in range(2):
        architecture(area)
        viaducts(area)
        outcrops(area)
    foundations()
    pack()
