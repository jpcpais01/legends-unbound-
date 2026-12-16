"""Build the articulated cast in right, forward, up coordinates (one unit per pixel).
Each part has a joint-local pivot. UV.x stores material + 16 * motion type + 128 for the hero treatment.
UV.y is a lighting bias or 10 + a fixed palette step (0..6) for painted details.
"""
import json
import struct
from math import sin, cos, pi, tau
from pathlib import Path
import numpy as np
from PIL import Image
import armory
import bestiary as orchard
import traveler
import underdrawing
import draw

IRON, SILVER, GOLD, BLUE, RED, VIOLET, HIDE, BONE, GREEN = range(9)
ramps = [draw.iron,draw.silver,draw.gold,draw.blue,draw.blood,draw.wine,draw.hide,draw.bone,draw.green]
parts = {}
sides = [-1,1]

def part(name):
    global faces
    assert name not in parts
    parts[name] = faces = []

def triangle(m,a,b,c,bias=0,rounded=False):
    faces.extend([(*v,m,bias,rounded) for v in (a,b,c)])

def quad(m,a,b,c,d,bias=0):
    triangle(m,a,b,c,bias)
    triangle(m,a,c,d,bias)

def shell(m,rows,bias=0,cap=True,rounded=True):
    for a,b in zip(rows,rows[1:]):
        for j in range(len(a)):
            triangle(m,a[j-1],a[j],b[j],bias,rounded)
            triangle(m,a[j-1],b[j],b[j-1],bias,rounded)
    if cap:
        for edge in [rows[0],rows[-1]]:
            for j in range(2,len(edge)):
                triangle(m,edge[0],edge[j-1],edge[j],bias)

def turn(m,profile,bias=0,n=12,x=0,y=0,rounded=True):
    shell(m,[[(x+rx*sin(tau*i/n),y+ry*cos(tau*i/n),z) for i in range(n)]
             for z,rx,ry in profile],bias,rounded=rounded)

def gem(m,x,y,z,w,h,d,bias=0,n=6):
    turn(m,[(z-h,0,0),(z-h*.22,w,d),(z+h*.34,w*.89,d*.9),(z+h,0,0)],bias,n,x,y,False)

def oval(m,x,y,z,w,h,d,bias=0,n=12):
    # Round cheekbones, joints and pearls. Keep cut stones faceted.
    turn(m,[(z+h*f,w*r,d*r) for f,r in
            [(-1,0),(-.83,.56),(-.42,.91),(.12,1),(.62,.79),(.91,.42),(1,0)]],bias,n,x,y)

def thread(m,points,r=.65,bias=1,n=5):
    rows = []
    for i,p in enumerate(points):
        direction = np.subtract(points[min(i+1,len(points)-1)][:3],points[max(i-1,0)][:3])
        direction = direction/np.linalg.norm(direction)
        u = np.cross(direction,(0,1,0) if abs(direction[1])<.9 else (1,0,0))
        u /= np.linalg.norm(u)
        v = np.cross(direction,u)
        w = p[3] if len(p)>3 else r
        rows.append([p[:3]+w*(u*cos(tau*j/n)+v*sin(tau*j/n)) for j in range(n)])
    shell(m,rows,bias)

def ring(m,z,w,d,b=.95,bias=1):
    turn(m,[(z-b,w-.65,d-.65),(z,w,d),(z+b,w-.65,d-.65)],bias)

def breast(k,m):
    part('chest%d'%k)
    trim = [GOLD,GOLD,GOLD,GOLD,SILVER,HIDE][k]
    enamel = [GOLD,BLUE,RED,BLUE,VIOLET,BLUE][k]
    lining = [RED,BLUE,GREEN,RED,VIOLET,GREEN][k]
    # Curve the plackart in toward the waist. The central keel projects
    # forward between the two swept halves of the upper plate.
    turn(m,[(44,9,6),(52,9.3,6.6),(59,11,8.5),(64,13,10),(68,14,10.3),
            (71,12,8),(74,6,6)],.48,18)
    for i in range(2):
        z=49+4.4*i
        w=10.4+i*.52
        d=7.5+i*.38
        turn(m,[(z-1,w-.7,d-.4),(z,w,d),(z+4,w-.15,d-.55)],.23)
        ring(IRON,z,w+.2,d+.15,.84,10)
        ring(m,z+1.1,w+.3,d+.24,.58,14)
    for side in sides:
        for j in range(4):
            x=side*3*j
            # Shape each panel to the curve of the chest.
            def point(x,u):
                a=abs(x)/12
                return (x*(.79+.21*u),10.58+1.72*u-4.9*a*a-1.42*a,
                        52.3+u*15.3+4.6*a)
            for low,high in ((0,.45),(.45,1)):
                quad(m,point(x,low),point(x+side*3,low),
                     point(x+side*3,high),point(x,high),.49)
        for j in range(1 if k in (0,5) else 2):
            line=[(0,12.8-j*.45,59-4*j),(side*6,10.9-j*.42,62-3*j),
                  (side*11,6.9-j*.46,69-4*j)]
            thread(IRON,line,1.58,10)
            thread(trim,[(x,y+.76,z+.43) for x,y,z in line],.96,15-j)
        thread(HIDE,[(side*10,-5,71),(0,-10,62),(-side*9,-4,49)],1.9)
        if k==0:
            thread(HIDE,[(side*12,4,70),(side*8,10,66),(side*4,11.8,62)],1.78,13)
            gem(GOLD,side*7.7,11.4,65,1.28,1.3,1.1,15)
        elif k==5:
            for j in range(3):
                for i in range(2):
                    gem(GOLD,side*(3.25+3.45*i),11.62-1.5*i+.42*j,54+4*j+2*i,1.1,1.2,1.2,15)
        else:
            for j in range(3):
                # Wing, dragon scale, cinder and thorn shapes.
                extent=[0,12-j,10+j*.6,9+j,11-j,0][k]
                z=[0,71-j*3,70-j*4,73-j*4,66+j*2,0][k]
                pointed_leaf([m,SILVER,GREEN,GOLD,VIOLET,m][k],(side*2,12.5,62-j*1.6),
                             (side*extent,7.6,z),2,1.6-j*.45,1.2)
    escutcheon(trim,enamel,0,13.2,62,4.2,6.35)
    # A strip of the suit's heraldic metal remains visible in profile.
    for side in sides:
        thread(trim,[(side*11,2,66),(side*11.7,1,58),(side*10.8,0,51)],.84,14)
    gem(GOLD,0,-10,62,3,4,1.2)
    for j in range(3):
        ring(lining,71.5+j*1.93,10.7-j,8.9-j,1.38,[12,14,13][j])
    ring(trim,70,11.6,9.3,.73,14)
    part('shoulder%d'%k)
    w=8.15+min(k,2)*.7
    turn(m,[(-7,w-.9,w-1),(-4,w,w-.3),(1,w+.22,w),(4,w-.84,w-.87),
            (6,w-2.7,w-2.8),(7.5,3.2,3.2),(7.7,1,1)],.32,16)
    # Fluted fan ribs follow the dome over to the back, where the cape
    # can hide the chest completely. Each has a dark engraved return.
    for j in range(3 if k!=0 else 2):
        a=(j-1)*.84+.48
        u,v=sin(a),cos(a)
        arc=[(u*r,v*r,z) for r,z in [(w+.32,0),(w-.34,4),(w-2.24,6),(3.3,7.69)]]
        thread(IRON,arc,1.07,11)
        thread(trim if j==1 else m,[(x+.45*u,y+.45*v,z+.5) for x,y,z in arc],.76,14+j%2)
    for side in sides:
        thread(trim,[(w-.35,1,2),(w*.68,side*w*.67,4),(1,side*(w-.94),4.6),
                     (-w*.6,side*w*.63,4)],.75,14)
    if k==1:
        ring(BLUE,1.2,w+.54,w+.48,1.,14)
    if k in (2,4):
        for j in range(3):
            pointed_leaf(trim if j==1 else m,(1,1-j*2,7),(w+3,4-j*4,1-j),2.48,1.45)
    if k==3:
        for j in range(2):
            pointed_leaf(GOLD,(1,2-j*4,7),(w+2,1-j*6,4-j*3),2.24,1.34)
    # Two flared lames. The broad coloured band turns under a metal
    # lip and comes to a low point on the outside of each shoulder.
    for j in range(2):
        rim=[]
        for i in range(17):
            a=tau*i/16
            u,v=sin(a),cos(a)
            r=w+.85-.36*j
            z=-3.9+3.65*j-(1.4+.22*k)*max(0,u)**3
            rim.append([(u*(r+d),v*(r+d-.18),z+h)
                        for d,h in [(-.4,-1.2),(0,0),(.09,1.08),(-.74,2.7)]])
        for i,(a,b) in enumerate(zip(rim,rim[1:])):
            shade=(3,4,5,4,3,3,4,4,3,3,4,4,3,3,4,4)[i]
            quad(IRON,a[0],b[0],b[1],a[1],10)
            quad(trim,a[1],b[1],b[2],a[2],10+shade)
            quad(lining if j==0 else m,a[2],b[2],b[3],a[3],9+shade)
    # Enamel pins and swept fins distinguish the suits in silhouette.
    gem(IRON,w*.78,w*.59,1.8,3.8,4.35,3.74,10,4)
    gem(trim,w*.87,w*.66,1.8,3.1,3.34,2.94,1.36,4)
    gem([GOLD,BLUE,RED,BLUE,VIOLET,BLUE][k],w*1.05,w*.77,1.8,1.44,1.85,1.54,2.6,4)
    gem(SILVER,w*1.12,w*.86,2.4,.94,1.13,.97,16,4)
    if k==5:
        # Riveted copper lames over moss-green cloth. The shoulder cap
        # echoes the scalloped sills of the water abbey.
        turn(HIDE,[(2,9.8,9.6),(5,8.6,8.3),(8,5.2,5.2),(9,2,2)],1.9)
        for j in range(8):
            a=tau*j/8
            gem(GOLD,9.1*cos(a),9.1*sin(a),4,1.26,1.3,1.26,15)
        ring(GOLD,7,6.6,6.6,.64,15)
    if k==5:
        for j in sides:
            thread(GOLD,[(2,0,9.2),(6,j*4,7.5),(7,j*6,4.2)],.81,15)
    for j in range([0,2,2,3,3,0][k]):
        if k==1:
            thread(SILVER,[(2,-j*2,4,2),(5,-4-j*2,8,1.5),(7,-8-j*2,11-j,0)])
        elif k==3:
            thread(RED,[(5,0,4-j*2,2.4),(10,-4,8-j*4,2),(15,-9,10-j*5,0)],bias=1.4)
        else:
            thread(trim,[(4,3-j*3,4,2.6),(8,1-j*4,9,1.8),(12,-1-j*4,13+j,0)])
    part('skirt%d'%k)
    turn(HIDE,[(-3,11.4,8),(2,11.3,8.6),(4,10,7)],11)
    for z in (-2.4,2.8):
        ring(IRON,z,11.7,8.5,.65,10)
    for i in range(10):
        gem(GOLD,11.46*cos(i*tau/10),8.56*sin(i*tau/10),0,.87,.94,.87,15)
    for s in sides:
        for j in range(3):
            w=8+j*1.32
            z=-4-j*4
            pts=[(s*4,7+j*.88,z-1),(s*w,7+j*.62,z-1.6),(s*(w+3.4),1,z),(s*w,-7-j*.7,z-1)]
            for a,b in zip(pts,pts[1:]):
                quad(m,a,b,(b[0]*.89,b[1]*.83,b[2]+5),(a[0]*.89,a[1]*.83,a[2]+5),.2)
            thread(IRON,pts,.97,10)
            thread(trim,[(x*1.035,y*1.035,h+.88) for x,y,h in pts],.58,14)
        # A woven stripe flanks the pressed central fold of the tabard.
        panel=[(0,10,-1),(s*1.6,9.7,-1),(s*3.1,9.4,-1),(s*4.4,9,-1)]
        hem=[(0,14,-23),(s*1.9,13.7,-22.3),(s*3.4,13.5,-21.6),(s*5,13,-21)]
        for j,tone in enumerate((14-(s>0),12,13)):
            quad(lining,panel[j],panel[j+1],hem[j+1],hem[j],tone)
        thread(trim,[(s*4.4,9,-1),(s*5,13,-21),(0,14,-23)],.79,14)
        thread(trim,[(s*4,13.3,-16),(0,14,-19)],.65,14)
    gem(trim,0,13,-12,1.87,3.2,1,15,4)
    gem(IRON,0,10,0,5,4.2,2,10,6)
    gem(GOLD,0,11,0,3.74,3.35,2.4,1.45,6)
    gem(enamel,0,13,0,2.17,2.3,1.26,13,4)
    gem(SILVER,-.55,14.1,.68,.85,.82,.39,16,4)

def helmet(k,m):
    part('helm%d'%k)
    # A lit dome, continuous dark visor and a long gold cross. Give the
    # slit depth so its silhouette still reads in a profile view.
    turn(m,[(-7,5,5),(-2,7.6,7.5),(3,7.6,7.8),(6,6.25,6.46),
            (8,4,4),(9,.5,.5)],.44,18)
    ring(GOLD,-4.65,7.3,7.4,.74,14)
    for s in sides:
        thread(m,[(s*3,7.68,3),(s*3,5.32,7),(s*3,0,8.37),(s*3,-6,5),(s*3,-7.3,-1)],.87,14)
        thread(GOLD,[(s*7,1,1),(s*6,-4.3,2),(0,-8,2)],.81,14)
        # Overlapping nape guards dip down towards the spine.
        for j in range(2):
            z=.8-j*3.1
            arc=[(s*7.7,-1,z),(s*5.7,-5.65,z-.4),(0,-8,z-1.1)]
            def lip(p,h):
                x,y,z=p
                return (x*(1+.024*h),y*(1+.035*h),z-h)
            for a,b in zip(arc,arc[1:]):
                quad(m,a,b,lip(b,2),lip(a,2),14-j)
                quad(IRON,lip(a,2),lip(b,2),lip(b,3.2),lip(a,3.2),11)
    turn(IRON,[(-6.3,5.6,6),(-2,7.9,8.7),(1.6,7.9,9.3)],10,16)
    for s in sides:
        thread(BLUE if k!=3 else RED,[(s*1.1,9.24,-.26),(s*3,8.94,.04),(s*5.7,6.9,.65)],.64,16)
        thread(GOLD,[(0,10,1.7),(s*5,7.9,2.44),(s*8.15,2,2.4),(s*7,-4,2)],.92,15)
        quad(IRON,(0,10.8,-1.7),(s*7,6,-1),(s*5.5,4.3,-7),(0,8.8,-9),11)
        # Sloped cheek plates and two cut vents beneath the eye.
        jaw=[(s*.7,10.95,-1.7),(s*3.9,9.2,-1.4),(s*7.4,5.6,-.65)]
        chin=[(s*.5,9.2,-8.7),(s*3.5,8.2,-6.9),(s*6.2,4.7,-5.8)]
        for j in range(2):
            quad(m,jaw[j],jaw[j+1],chin[j+1],chin[j],13-j)
        thread(m,jaw,.67,15,4)
        thread(m,chin,.67,14,4)
        for j in range(2):
            x=s*(2.1+2*j)
            y=10.62-j
            thread(IRON,[(x,y,-2.5),(x-s*.43,y-.69,-6+j*.76)],.62,10,4)
        gem(GOLD,s*7.7,0,.24,1.5,2.7,2.5,.75)
        if k==0:
            thread(GOLD,[(s*7.1,0,0,1.55),(s*10,-3,5,1.32),(s*13,-5,13,0)],bias=1.6)
        elif k==1:
            for j in range(3):
                pointed_leaf(SILVER,(s*8,0,0),(s*(14-j),-13,18-j*5),2.1,15-j,2.1)
        elif k==2:
            for j in range(2):
                thread(GOLD,[(s*7,0,0,2.5),(s*(10+3*j),-2,6,1.9),(s*(9+6*j),-5,16-4*j,0)])
        else:
            thread(VIOLET,[(s*7,0,0,3),(s*12,-6,9,2),(s*10,-10,20,0)])
    thread(GOLD,[(0,9.3,-9,.45),(0,11.35,-2,.96),(0,10,2,1.12),(0,6,7,1.02),(0,-2,9,.84),(0,-8,2,.75)],bias=15)
    gem(GOLD,0,8.8,4.5,2.8,3.3,2.5,.65)
    gem([RED,BLUE,RED,VIOLET][k],0,10.45,4.6,1.55,2.3,1.65,2.1)
    gem(GOLD,0,11.72,5.3,.96,.98,.69,16,4)
    if k!=2:
        plume=[RED,BLUE,GOLD,VIOLET][k]+32
        # One arched crest with a dark underside and a curling split tip.
        # The highlight tapers with the spine instead of tracing each fibre.
        crest=[(0,-2,8,1.1),(.4,-4,13,2.7),(0,-9,16.9,3.8),
               (-1,-15,17,3.9),(-2,-21,14.7,3.4),(-4,-25,10,2.7),
               (-5,-28,3,.18)]
        rows=[]
        for x,y,z,r in crest:
            rows.append([(x+r*u,y,z+r*v) for u,v in
                         [(-1,0),(-.58,.78),(-.23,1),(.52,.9),(1,0),(.48,-.77),(-.6,-.9)]])
        for a,b in zip(rows,rows[1:]):
            for j,tone in enumerate((13,14,15,14,13,12,11)):
                quad(plume,a[j-1],a[j],b[j],b[j-1],tone)
        thread(plume,[(-1,-18,14,1.3),(0,-23,10,1.85),(0,-26,4,0)],bias=13)
        thread(plume,[(-2,-18,18,1.2),(-4,-24,16,1.48),(-7,-30,9,0)],bias=14)
    else:
        for j in range(7):
            gem(GOLD,6*sin(j*tau/7),6*cos(j*tau/7),7,1.75,4+(j%2)*2,1.45,.54)

def mantle(k,m):
    part('cape%d'%k)
    # A pair of wide shadow folds frames a quieter central field of
    # cloth. Paint the embroidery on the surface, even around the folds.
    trim = [GOLD,SILVER,VIOLET,GOLD,SILVER][k]+16
    def p(i,t):
        u=i/12
        taper = max(0,t-.78)/.22
        wave = cos(u*4*pi+.18*k)
        hem = (9*abs(u),11*u*u,8*abs(sin(u*2*pi)),9*abs(cos(u*3*pi)),14*(1-abs(u)))[k]
        return (u*(10+t*(14+2*(k==2)))-t*t*4,
                -8-16*t-9*t*t+wave*(1.15+t*1.6)+u*u*(2+6*t),
                -t*(63+k)+taper*(hem+1.55*wave))
    # Half-patterns, read from the spine out. A stitch shares the cloth's
    # actual vertices so the design cannot lift off a turning, wet cape.
    # Dawn feathers, curling tide, void star, thorn leaves, eclipse.
    pattern = (
        ("       +", "   .  ++", "  +  +#.", " +  +#.", "   +##++",
         "  +##..", " ###++", "+#...", "+. +", "+.", "#"),
        ("    ++", "   +#.+", "  +.  #", "  #  .#", "    +#.",
         "   +#. +", "  +#. +#", " +#. +#.", "+#. +.", "# ++", ".#"),
        ("+", "#.   +", ".#  +.", "  #+#", "  +###+.", "   #+",
         "  +. #", " +.  .+", "+#    .", "#.", "+"),
        ("      +", "   + +#", "   #+.", "   .#  +", "    #++#",
         "    #..", " + +. +", " #+# +#", " .#++.", "+#.", "#"),
        ("++", "..++", "   .++", "    .#+", "     .#", " +   .#",
         " #+  +#", " .#++#.", "  .##.", " ++.", "+.")
    )[k]
    levels = (0,.12,.19,.24,.29,.34,.39,.44,.49,.54,.59,.64,.69,.74,.81,.87,.91,.96,1)
    for i in range(-12,12):
        c=int(abs(i+.5))
        fold=(4,3,2,1,2,3,4,4,3,2,2,3)[c]
        for j,(a,b) in enumerate(zip(levels,levels[1:])):
            fabric=m+16
            # Shaded piping along the selvage and a broken inner braid.
            tone=max(1,fold-(j>=13)+(j in (2,3) and fold>=3))
            if c==11 or j==16:
                fabric,tone=trim,3+(fold>=3)+(i<0 and fold==4)
            elif j==14 and c%4 in (1,2):
                fabric,tone=trim,4
            elif c==10 or j in (15,17):
                tone=1
            elif 2<=j<2+len(pattern):
                stitch=pattern[j-2][c:c+1]
                if stitch in ('+','#','.'):
                    fabric=trim
                    tone={'+':5,'#':4,'.':2}[stitch]-(fold==1)
            quad(fabric,p(i,a),p(i+1,a),p(i+1,b),p(i,b),10+tone)
    x,y,z=p(0,.42)
    gem(IRON+16,x,y-1,z,6,7.3,2,10,4)
    gem(trim,x,y-2,z,4.9,6.2,2,1.3,4)
    gem([RED,BLUE,SILVER,GREEN,VIOLET][k]+16,x,y-3.5,z,2.55,3.68,1.37,1.5,4)
    gem(SILVER+16,x,y-4.9,z+.85,.95,1.24,.8,16,4)

def limbs():
    def band(m,z,w,d,b,tone):
        # The band sinks into the limb at both edges. Leave the buried
        # end caps out and preserve the gold silhouette around the back.
        shell(m,[[(x*sin(i*tau/10),y*cos(i*tau/10),h) for i in range(10)]
                 for h,x,y in [(z-b,w-1.15,d-1.15),(z,w,d),(z+b,w-1.15,d-1.15)]],
              tone,cap=False)

    for name,length,m in [('arm',15.6,HIDE),('bracer',15.6,IRON),('thigh',20.25,IRON),('bone',16,BONE)]:
        part(name)
        w={'arm':4,'bracer':4.4,'thigh':5.4,'bone':2.8}[name]
        turn(m,[(0,w*.7,w*.7),(3,w,w),(length-4,w*.83,w*.83),(length,w*.66,w*.66)],0,9)
        for j in range(3):
            z=3+j*3.48
            ring(IRON,z,w+.27,w+.27,.89,10)
            ring(GOLD if j==0 or (name=='bracer' and j==2) else m,z-.89,w+.42,w+.42,.67,14)
        gem(m,0,0,0,w*.85,w*.88,w*.85)
    part('fist')
    turn(IRON,[(-4,3.6,4),(-2,4.2,4.3),(2,4.35,4.5),(4,3.3,4)],0,9)
    for i in range(3):
        z=-2.64+i*2.42
        band(IRON,z,4.5,4.68,1.12,10)
        band(IRON,z+.92,4.68,4.78,.74,14)
    gem(GOLD,2.6,2.9,1,1.93,3,2.14)
    for k,m in enumerate([IRON,SILVER,GOLD,BLUE,GREEN]):
        part('shin%d'%k)
        turn(m,[(0,3.9,3.8),(5,4.4,4.3),(16,3,3),(20.25,3,3)],.85,9)
        for j,w in [(6,4.55),(16,3.6)]:
            band(IRON,j,w,w,.94,10)
            band(GOLD,j-.83,w+.24,w+.24,.54,14)
        # The shin points down its joint axis, so forward is local -Y.
        # A raised blade and two bevels taper from the knee to the instep.
        trim=[HIDE,BLUE,RED,SILVER,BLUE][k]
        for side in sides:
            def bevel(v):
                x,y,z=v
                return (side*(3.52-.16*(z-6)),y+1.6,z)
            ridge=[(0,-5,6),(0,-4.43,11),(0,-3.56,16)]
            for a,b in zip(ridge,ridge[1:]):
                quad(m,a,bevel(a),bevel(b),b,14 if side<0 else 12)
            thread(trim,[(side*3.62,-2.8,6,1.13),(side*2.7,-3.1,11,.88),
                         (side*1.7,-2.59,16,.47)],bias=14,n=4)
        thread(m,[(0,-5,6,.86),(0,-4.43,11,.72),(0,-3.56,16,.26)],bias=15,n=4)
        if k==4:
            for j in range(2):
                for s in sides:
                    thread(BLUE,[(0,4,8+j*4,1.25),(s*4,1,11+j*4,1.3),(s*4,-5,13+j*4,0)],bias=15)
        part('knee%d'%k)
        oval(m,0,1,0,4.85,5.65,5.6,.24,10)
        gem(GOLD,0,5.75,0,3.12,4.14,1.67,.85,4)
        gem(trim,0,7,0,1.77,2.64,.95,13,4)
        gem(SILVER,-.36,7.77,.57,.69,.79,.43,16,4)
        part('boot%d'%k)
        turn(HIDE,[(-6,3.55,7),(-4.6,4,7.44),(-3.3,4,7.3)],11,10,y=2.8)
        turn(m,[(-3.5,4,7.4),(-1,4,6.8),(2,3.6,4.32),(4,3,3.26)],-.25,10,y=2.4)
        # A heel counter joins the sole to the greave in profile.
        turn(m,[(-4.3,3.6,3.69),(-1,3.84,4.14),(3,3.2,3.74)],.22,10)
        band(trim,.74,3.97,4.32,.93,14)
        for i in range(3):
            path=[(-3.9,2.5+i*2.7,-2.8),(0,4+i*2.7,2.3-i*1.32),(3.9,2.5+i*2.7,-2.8)]
            thread(IRON,path,1.1,10)
            thread(m,[(x,y,h+.86) for x,y,h in path],.72,14)
            thread(m,[(-2.2,3.46+i*2.7,1.34-i*.68),(0,4+i*2.7,3.19-i*1.32)],.61,15)
        if k==4:
            ring(GOLD,3.7,4.6,5.9,.86,14)
            thread(BLUE,[(0,-3,1,2.1),(0,-8,5,1.75),(0,-10,11,0)],bias=15)
        elif k>1: thread(m,[(0,-3,0,1.55),(0,-8,3,0)])
    part('string')
    turn(BONE,[(0,.55,.55),(1,.55,.55)],2,4)
    part('arrow')
    turn(HIDE,[(0,.78,.78),(1,.78,.78)],1,5)
    gem(SILVER,0,0,1,2.7,.12,2.7,2.5,4)

def bestiary():
    part('ribs')
    turn(HIDE,[(36,6,5),(44,7,6),(59,12,8),(66,10,7)],-1.6)
    for i in range(6):
        w=7+i*.82
        for s in sides:
            thread(BONE,[(0,7,42+i*3),(s*w*.75,6,44+i*3),(s*w,1,45+i*3),(s*w*.78,-5,45+i*3),(0,-8,43+i*3)],1.15,.42)
        gem(RED,0,8,43+i*3,1,1.44,1,1)
    for side in sides:
        thread(BONE,[(side*3,1,68),(side*8,3,65),(side*10,3,61)],1.92,14)
        thread(HIDE,[(side*9,3,64),(side*3,9,55),(-side*6,7,41)],1.13,-1)
        thread(BONE,[(side*5,-6,57),(side*9,-4,63),(side*3,-7,65)],1.34)
    for i in range(8):
        gem(BONE,0,-8,40+i*3,1.8,2,1.6,.72)
    escutcheon(GOLD,RED,0,8.6,56,2.9,4.87)
    part('skull')
    oval(BONE,0,-.8,2,8.1,8.9,7.43,1.16,14)
    turn(BONE,[(-8.95,3,2.4),(-7,5.25,4.41),(-3,6,5),(.1,6.72,5.52)],.44,12,y=3.1)
    gem(IRON,0,8.75,-2.14,1.64,2.43,1.69,10,4)
    for s in sides:
        oval(IRON,s*3.47,6.6,1,3.41,3.29,2.72,10,9)
        thread(BONE,[(s*.35,8.3,2,1.2),(s*4,8.2,4,1.54),(s*7,4.72,4,.93)],bias=1.5)
        thread(BONE,[(s*6.38,4,0,1.72),(s*5.3,7.6,-2.8,1.63),(s*3,8.2,-4,.71)],bias=1.03)
        gem(RED,s*3.41,9.16,.89,1.82,1.21,.97,15)
        gem(GOLD,s*3.36,9.99,1.,.89,.79,.64,16)
        thread(IRON,[(0,8.7,-5),(s*4,7,-5),(s*6,3,-4)],1.31,10)
        for j in range(2):
            thread(BONE,[(s*(1+2*j),9-j,-3.93,.78),(s*(1+2*j),8.6-j,-6.76,.48)],bias=15-j)
        thread(BONE,[(s*5,1,-1),(s*4,4,-7),(0,7,-8)],1.28,14)
        thread(BONE,[(s*6,-4,2),(s*4,-7,-1),(0,-7.4,-3)],.78,13)
    part('claw')
    oval(IRON,0,0,0,5,4,5,.65,9)
    for j in range(-1,2):
        thread(GOLD,[(j*2,2,3),(j*3,4,1),(j*3,4,-2)],.69,14)
    for i in range(-1,2):
        oval(GOLD,i*3,3.6,.6,1.78,1.68,1.53,.42,8)
        thread(BONE,[(i*3,0,1,1.72),(i*4,5,-2,1.53),(i*4.6,7.6,-6,.94),(i*5,6.7,-10,0)],n=7)
    for s in sides:
        thread(GOLD,[(s*4,2,3),(s*4,5,0),(s*4,5,-2)],.63)
    part('bat')
    oval(VIOLET,0,0,0,10,19,9,.2)
    oval(IRON,0,4,8,7.7,7.4,6.4,.4)
    gem(RED,0,11,5,2.47,2.2,1.51,14,4)
    for s in sides:
        pointed_leaf(VIOLET,(s*4,3,8),(s*14,0,27),4.4,1)
        pointed_leaf(RED,(s*4,5,9),(s*13,1,25),2.5,.9)
        thread(BONE,[(0,10,9),(s*5,10,11),(s*8,7,10)],1.27,14)
        thread(BONE,[(s*4,0,-10,2),(s*7,3,-18,1.6),(s*6,10,-16,0)])
        gem(RED,s*4,9,7,2.35,1.8,2,3.7)
        thread(BONE,[(s*3,9,4,1.83),(s*2,10,-3,0)])
    for i in range(4):
        gem(BONE,0,-8,12-5*i,2,3.8,3,1)
        for s in sides: thread(RED,[(0,8,2-i*3),(s*7,6,5-i*3)],.94)
    part('wing')
    wrist=(24,4,15)
    tips=[(61,-11,6),(53,-10,-11),(41,-8,-19),(29,-6,-27),(15,-5,-22),(0,0,-10)]
    for j,(a,b) in enumerate(zip(tips,tips[1:])):
        mid=np.add(a,b)*.39+np.array(wrist)*.22
        # Arched membrane scallops between the wing fingers.
        for p,q in ((a,mid),(mid,b)):
            prev=prev2=wrist
            for t in (.34,.69,1.):
                x,y=[np.array(wrist)*(1-t)+np.array(v)*t+[0,3.5*sin(t*pi),0] for v in (p,q)]
                quad(VIOLET if t<1 else RED,prev,prev2,y,x,12+j%2 if t<1 else 13)
                prev,prev2=x,y
        thread(RED,[(v[0],v[1]+1,v[2]) for v in (a,mid,b)],.98,15)
        for q,col in ((a,IRON),(mid,RED)):
            arc=[tuple(np.array(wrist)*(1-t)+np.array(q)*t+[0,3.5*sin(t*pi),0])+(1.46-t,) for t in (0,.34,.69,1.)]
            thread(col,arc,bias=12 if col==IRON else 14)
        thread(RED,[(a[0],a[1],a[2]),tuple(mid),b],.66)
    triangle(VIOLET,(0,0,4),wrist,tips[-1])
    thread(BONE,[(0,0,0,3),(*wrist,2.7),(61,-11,6,.2)])
    part('robe')
    turn(RED,[(35,11,10),(44,9,9),(64,13,10),(70,8,8)])
    vestment(RED,GOLD,11,10,47,5,10,7)
    for z in range(45,55,3): ring(GOLD,z,11,10)
    for s in sides:
        for i in range(4):
            thread(GOLD if i%2==0 else HIDE,[(s*13,1,65-i*2),(s*9,8,65-i*3),(0,11,59-3*i)],.91)
        thread(GOLD,[(s*12,2,66),(s*10,-6,60),(0,-10,49)],1)
        thread(GOLD+64,[(s*2,11,46),(s*4,14,30),(s*5,18,14),(s*11,16,6)],.8)
        for j in range(3):
            thread(GOLD+64,[(s*12,-8,37-j*6),(0,-16,26-j*6),(-s*12,-8,37-j*6)],.72)
    gem(GOLD,0,10,57,4,6,2,2)
    gem(BLUE,0,12,57,2,4,1.5,2)
    gem(GOLD,0,-11,52,4,6,2,1)
    part('hood')
    turn(RED,[(-10,12,10),(-1,10,10),(6,9,9),(10,6,6),(12,2,3)],.58,16)
    thread(RED,[(0,1,8,6),(0,-6,11,5),(0,-11,6,3),(0,-13,-2,0)],bias=.75,n=9)
    escutcheon(GOLD,BLUE,0,8,8,2.95,4)
    for s in sides:
        thread(RED,[(s*9,3,-2,2.61),(s*11,3,-9,3.25),(s*15,-2,-18,0)],bias=1.26)
        thread(GOLD,[(s*7,9,0),(s*8,8,-9),(s*12,4,-14)],.78,14)
    gem(IRON,0,7,-1,7,10,5,-3)
    for s in sides:
        thread(GOLD,[(s*8,8,-9),(s*6,10,3),(0,8,9)],.81)
        gem(BLUE,s*2.7,11,0,2,1,1.3,4)
    for s in sides:
        thread(GOLD,[(s*7,-7,1),(0,-10,10),(-s*7,-7,1)],.84)
        thread(GOLD,[(s*9,4,-4),(s*8,6,4),(0,1,14)],.86)
    part('staff')
    turn(GOLD,[(-39,1,1),(-36,2,2),(24,2.3,2.3),(28,4,4)],0,7)
    for s in sides:
        thread(GOLD,[(0,0,25,3),(s*8,0,33,2),(s*5,0,47,0)])
    gem(RED,0,0,36,4,8,4,2)
    for k in range(3): royalty(k)

def pointed_leaf(m,root,tip,width,bias=0,arch=2):
    # A lenticular leaf with a folded midrib, visible on either side.
    a,b=np.array(root),np.array(tip)
    axis=b-a
    side=np.cross(axis,[0,1,0])
    side=side/np.linalg.norm(side)*width
    rows=[]
    for t,w in [(0,.12),(.32,.93),(.58,.8),(.84,.34),(1,0)]:
        c=a+axis*t+[0,arch*sin(pi*t),0]
        rows.append([c-side*w,c+[0,width*.54*w,0],c+side*w,c-[0,width*.38*w,0]])
    shell(m,rows,bias,False)

def escutcheon(m,stone,x,y,z,w,h,side=1):
    # Dark bezel and an enamel centre with a single painted catchlight.
    for material,off,size,tone in [(IRON,0,1.18,10),(m,1,1,1.25),(stone,2,.64,1.75)]:
        gem(material,x,y+off*side,z,w*size,h*size,2.1*size,tone,4)
    gem(SILVER,x-.22*w,y+3.32*side,z+.22*h,.22*w,.235*h,.48,16,4)

def vestment(cloth,hem,w,d,top,base,panels,train):
    # Joined, pleated panels. The border and lining share the fabric's
    # wind tag, including the arcs at the bottom of the scallops.
    def point(j,t,extra=0):
        a=tau*j/panels
        flute=cos(tau*j)
        flare=t*(.39+.65*t)
        hemline=(1-flute)*2.1+3.*abs(sin(a*2))
        r=1+flare+.125*flute*(.28+t)
        return ((w*r+extra)*sin(a),(d*r+extra)*cos(a)-train*t*t,
                top+(base-top)*t+hemline*t**4)
    for i in range(panels*4):
        j=i*.25
        for a,b in [(0,.45),(.45,.78),(.78,.89),(.89,.94),(.94,1)]:
            edge=a==.89
            tone=14 if edge else [13,12,11,13][i%4]+int(a<.45)
            quad((hem if edge else cloth)+64,point(j,a),point(j+.25,a),point(j+.25,b),point(j,b),tone)
        if i%8==0:
            thread(hem+64,[point(j,t,.65) for t in (0,.45,.78,.9)],.81,14)
            gem(hem+64,*point(j,.78,1),1.85,3.55,1.78,15,4)

def royalty(k):
    # Briar, Hollow, Solar. These share joints and attack timing, but
    # each regalia set has a different profile and colour placement.
    plate,trim,stone,cloth=[(GREEN,GOLD,RED,GREEN),(IRON,SILVER,VIOLET,VIOLET),
                            (SILVER,GOLD,BLUE,RED)][k]
    part(['king','hollow','regent'][k])
    turn(plate,[(37,11,9),(44,14,10),(53,15,12),(62,20,14),(68,21,13),(73,16,10),(75,10,8)],.12,18)
    vestment(cloth,trim,13,10,45,6,12,4)
    for z in [40,44,48]:
        ring(IRON,z,16.3,12.4,1.58,10)
        ring(trim,z+.65,16.55,12.74,.94,14)
    for s in sides:
        for face in sides:
            for j in range(3):
                z=65-j*5
                line=[(0,face*14,z-7),(s*10,face*12.7,z-2),(s*18,face*6,z+3)]
                thread(IRON,line,1.96,10)
                thread(trim,[(x,y+face,h+.64) for x,y,h in line],1,14 if j==0 else 13)
            for i in range(3):
                pointed_leaf(trim if i==0 else plate,(0,face*15,60-i*2),
                             (s*(17-i*2),face*10,73-i*6),2.7,.85,face*1.6)
            # A long central hanging tabard cuts through the pleats.
            middle=[(0,face*14,43),(0,face*20-1,28),(0,face*26-2,10)]
            edge=[(s*8,face*14,44),(s*9,face*20-1,30),(s*6,face*26-2,17)]
            for j in range(2):
                quad(cloth+64,middle[j],edge[j],edge[j+1],middle[j+1],13+s*.94)
            thread(trim+64,edge+[middle[-1]],1,14)
        for j in range(3):
            pointed_leaf(trim,(s*7,23,22+j*4),(0,25,16+4*j),1.6,1)
    for face in sides:
        escutcheon(trim,stone,0,face*16,62,6,10,face)
        escutcheon(trim,stone,0,face*13.8,44,3.1,3.67,face)
        for side in sides:
            for j in range(3):
                x=side*(4+j*2)
                thread(trim,[(x,face*20-1,29+2*j),(0,face*24-2,23+2*j)],.76,14)
    ring(trim,72,17,11,1.25,14)
    ring(cloth,74,14,10,1.95,13)

    part(['briar_guard','hollow_guard','solar_guard'][k])
    turn(plate,[(-9,7,7),(-6,10,9),(-1,11,10),(3,10,9),(7,7,6),(9,2,2)],.45,16)
    for j in range(2):
        ring(IRON,-6+j*4,10.65+j*.35,9.6+j*.55,1.39,10)
        ring(trim,-5+j*4,10.8+j*.4,9.8+j*.6,.81,14)
    for face in sides:
        for i in range(3):
            thread(trim,[(0,0,9),(3+i*2,face*(6.8-i),6),(4+i*3,face*(9.6-i*2),.2)],.69,14)
        escutcheon(trim,stone,3,face*9.5,1.2,2.65,3.8,face)
    for face in sides:
        # Split laurel chasing, skull relief or a sunburst follows the
        # raised shoulder, well clear of the face at the top of a swing.
        for j in range(2):
            pointed_leaf(trim,(4,face*10,1),(9+j,face*(7-j*2),4+j*3),1.42,1.18,face*.78)
    for j in range(3):
        if k==0:
            pointed_leaf(GREEN,(5,2-3*j,3),(20-j*2,-j*4,9+j*4),4,1)
            thread(GOLD,[(7,3-j*3,4,1.2),(15-j,-j*3,8+j*2,.97),(20-j*2,-j*4,9+j*4,0)],bias=14)
        elif k==1:
            thread(BONE,[(7,3-j*3,3,3.2),(14+j,2-j*4,6,2.6),(18+j,-j*4,14-j*3,1.5),(16+j,-j*4,18-j*3,0)],bias=.47,n=8)
        else:
            pointed_leaf(GOLD,(6,3-j*2,3),(21-j*3,-6-j*2,7+j*5),3.3,1.65)
            pointed_leaf(SILVER,(5,5-j*2,3),(19-j*3,-3-j*2,6+j*5),1.9,1.4)

    part(['crown','ossuary','sunmask'][k])
    # Cast circlet above recessed eyes. Leave the jaw of the skull bare.
    turn(plate,[(2,8,7.8),(5,9.4,8.7),(10,8,7.4),(12,4,4),(12.5,0,0)],.65,16)
    ring(trim,3.5,9.5,9,1.12,14)
    ring(trim,8.1,9.2,8.55,.9,15)
    for j in range(10):
        a=tau*j/10
        x,y=sin(a),cos(a)
        gem(stone,x*9.45,y*8.83,6,1.3,2,1.25,15,4)
        if k==2:
            # Splayed rays in the plane behind the face.
            a=pi*(j/9-.5)
            pointed_leaf(GOLD,(7*sin(a),-6,5+7*cos(a)),(21*sin(a),-7,5+22*cos(a)),2.65,1.55)
        else:
            h=14+4*(j%2)+3*cos(2*a)
            thread(trim,[(x*8,y*7,7,2.4),(x*10,y*9,12,1.83),(x*11,y*10,h,0)],bias=1.5,n=7)
    for s in sides:
        thread(trim,[(s*8,3,3),(s*4,8,3),(0,10,1.75)],1.22,15)
        gem(stone,s*3.1,9,.5,1.98,1.06,1.23,16)
        if k==0:
            thread(HIDE,[(s*6,1,1,3.8),(s*14,-2,6,3.12),(s*19,-6,16,2.3),(s*16,-9,24,0)],bias=1,n=8)
            for j in range(2):
                pointed_leaf(GREEN,(s*(13+j*3),-2,6+j*7),(s*(25-j),-3,13+j*8),3,1.55)
            gem(RED,s*16,-1,9,2.34,3.25,2.51,1.7)
        elif k==1:
            thread(BONE,[(s*7,0,2,3.48),(s*16,-1,3,3.21),(s*20,1,-1,2.35),
                         (s*19,3,-7,1.8),(s*14,5,-9,1.2),(s*12,6,-5,0)],bias=.53,n=9)
        else:
            pointed_leaf(GOLD,(s*7,6,3),(s*5,10,-10),2.7,1)
            pointed_leaf(SILVER,(s*6,7,2),(s*11,6,13),2.8,1.23)
    escutcheon(trim,stone,0,9.1,7,2.7,4.4)
    for s in sides:
        thread(trim,[(s*8,4,2,1.2),(s*6,8,-4,1.36),(s*3,8,-9,.45)],bias=14)
        gem(stone,s*3.26,10.23,.42,2.24,1.26,1.04,15,4)

def indexed(vertices):
    # Average only the swept sides of a surface. Caps, crests and gems
    # retain hard edges. Remove collapsed triangles where rings taper to
    # a point, and weld identical attributes before packing for Android.
    tris=np.asarray(vertices,dtype='<f4').reshape(-1,3,6)
    u=tris[:,1,:3]-tris[:,0,:3]
    v=tris[:,2,:3]-tris[:,0,:3]
    cross=np.cross(u,v)
    area=np.linalg.norm(cross,axis=1)
    keep=area>1e-6
    verts=tris[keep].reshape(-1,6)
    unit=(cross[keep]/area[keep,None]).repeat(3,axis=0)
    soft=verts[:,5]>0
    if np.any(soft):
        # Weight by corner angle so changing a quad diagonal does not
        # draw a diagonal highlight across a curved breastplate.
        pos=verts[:,:3].reshape(-1,3,3)
        a,b=[(np.roll(pos,i,axis=1)-pos).reshape(-1,3)[soft] for i in (-1,1)]
        angle=np.arctan2(np.linalg.norm(np.cross(a,b),axis=1),(a*b).sum(axis=1))
        keys,group=np.unique(verts[soft,:5],axis=0,return_inverse=True)
        normals=np.zeros((len(keys),3))
        np.add.at(normals,group,unit[soft]*angle[:,None])
        total=normals[group]
        length=np.linalg.norm(total,axis=1,keepdims=True)
        unit[soft]=np.where(length>1e-5,total/np.maximum(length,1e-5),unit[soft])
    # Painted embroidery, trim and glints select their own palette step.
    unit[verts[:,4]>=10]=(0,0,1)
    base,indices=np.unique(np.column_stack((verts[:,:5],unit)),axis=0,return_inverse=True)
    assert np.isfinite(base).all() and len(indices)%3==0
    return base.astype('<f4'),indices.astype('<i4')

def build():
    skeleton=[]
    for clip,count in draw.CLIPS.items():
        for f in range(count):
            draw.pose(0,clip,f,count)
            row=draw.action+draw.action_pose(clip,f,draw.AXES) if draw.attack else (draw.twist,draw.lean)
            skeleton.append([round(x,4) for x in row])
    data=dict(hero_clips=draw.CLIPS,skeleton=skeleton)
    Path('art/rig.json').write_text(json.dumps(data,separators=(',',':'))+'\n')
    for k,m in enumerate([IRON,SILVER,GREEN,RED,VIOLET,GREEN]): breast(k,m)
    for k,m in enumerate([SILVER,IRON,GOLD,VIOLET]): helmet(k,m)
    for k,m in enumerate([RED,BLUE,VIOLET,GREEN,IRON]): mantle(k,m)
    limbs()
    bestiary()
    orchard.build(part,turn,gem,thread,triangle,oval,pointed_leaf,escutcheon,vestment,ring,(IRON,SILVER,GOLD,BLUE,RED,VIOLET,HIDE,BONE,GREEN))
    for i in range(14):
        part('weapon%d'%i)
        solid=armory.model(i)
        # Extend the ice and ember inlay to the reverse face. Keep the
        # beveled rims crisp at grazing angles, with one continuous glint.
        if i==1:
            solid.ridge(BLUE,[(0,16,-2.2,3.4,.74),(0,56,-1.95,2.75,.65),(0,70,-.82,0,0)],-.8)
            for y in (22,34,46,58):
                solid.stone(BLUE,0,y,-2.95,1.8,3.1,.77,2)
        elif i==7:
            solid.ridge(RED,[(0,14,-2.8,3,1),(0,54,-2.6,2,1),(0,73,-.8,0,0)],1)
        for pts,(m,bias) in zip(solid.faces,solid.paint):
            if m==SILVER and bias>=2: bias=16
            elif m==GOLD and bias>=1: bias=1.5
            triangle(m,*pts,bias)
    traveler.build(part,turn,shell,thread,oval,quad,triangle,ring,
                   (IRON,SILVER,GOLD,BLUE,RED,VIOLET,HIDE,BONE,GREEN))
    palette=Image.new('RGB',(7,9))
    for j,ramp in enumerate(ramps):
        for i,c in enumerate(ramp): palette.putpixel((i,j),tuple(bytes.fromhex(c[1:])))
    palette.save('art/livery.png')
    with Path('art/cast.meshbin').open('wb') as out:
        out.write(b'CAS2'+struct.pack('<I',len(parts)))
        points=triangles=0
        for name,vertices in parts.items():
            data,indices=indexed(vertices)
            underdrawing.paint(name,data,indices)
            out.write(struct.pack('<I',len(name))+name.encode()+struct.pack('<II',len(data),len(indices)))
            out.write(data[:,:3].tobytes()+data[:,3:5].tobytes()+data[:,5:].tobytes()+indices.tobytes())
            points+=len(data)
            triangles+=len(indices)//3
    print(len(parts),'rigid and deformable parts',points,'vertices',triangles,'triangles')

if __name__=='__main__': build()
