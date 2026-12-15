"""Build the articulated cast in right, forward, up coordinates (one unit per pixel).
Each part has a joint-local pivot. UV.x stores material + 16 * motion type.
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
import draw

IRON, SILVER, GOLD, BLUE, RED, VIOLET, HIDE, BONE, GREEN = range(9)
ramps = [draw.iron,draw.silver,draw.gold,draw.blue,draw.blood,draw.wine,draw.hide,draw.bone,draw.green]
parts = {}
sides = [-1,1]

def part(name):
    global faces
    assert name not in parts
    parts[name] = faces = []

def triangle(m,a,b,c,bias=0):
    faces.extend([(*v,m,bias) for v in (a,b,c)])

def quad(m,a,b,c,d,bias=0):
    triangle(m,a,b,c,bias)
    triangle(m,a,c,d,bias)

def shell(m,rows,bias=0,cap=True):
    for a,b in zip(rows,rows[1:]):
        for j in range(len(a)):
            quad(m,a[j-1],a[j],b[j],b[j-1],bias)
    if cap:
        for edge in [rows[0],rows[-1]]:
            for j in range(2,len(edge)):
                triangle(m,edge[0],edge[j-1],edge[j],bias)

def turn(m,profile,bias=0,n=12,x=0,y=0):
    shell(m,[[(x+rx*sin(tau*i/n),y+ry*cos(tau*i/n),z) for i in range(n)]
             for z,rx,ry in profile],bias)

def gem(m,x,y,z,w,h,d,bias=0,n=6):
    turn(m,[(z-h,0,0),(z-h*.22,w,d),(z+h*.34,w*.89,d*.9),(z+h,0,0)],bias,n,x,y)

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
    turn(m,[(44,9,6),(52,9.3,6.6),(61,11,8),(68,14,9.7),(71,12,8),(74,6,6)])
    # Stepped fluting with a dark return and a single lit lip on each plate.
    for i in range(3):
        z=49+3.45*i
        w=10.4+i*.52
        d=7.5+i*.38
        turn(m,[(z-1,w-.7,d-.4),(z,w,d),(z+3,w-.15,d-.55)],-.6)
        ring(IRON,z,w+.2,d+.15,.82,10)
        ring(m,z+1.1,w+.3,d+.24,.58,14)
    trim = [GOLD,GOLD,GOLD,GOLD,SILVER,HIDE][k]
    for s in sides:
        for j in range(1+(k>1)):
            path=[(0,10.45-j*.46,63-4*j),(s*6,9.24-j*.46,66-4*j),(s*12,5,71-3*j)]
            thread(IRON,path,1.52,10)
            thread(trim,[(x,b+.86,z+.5) for x,b,z in path],.95,14)
        thread(HIDE,[(s*10,-5,71),(0,-10,62),(-s*9,-4,49)],1.9)
    if k==5:
        for i in range(3):
            for x in (-7,-3.5,0,3.5,7):
                gem(GOLD,x,7.53+.38*i-.034*x*x,51+3.45*i,.84,.9,.82,15)
    gem(IRON,0,10,66,5.25,5.85,2.1,10)
    gem(trim,0,11,66,4.2,4.78,2,1.35)
    gem([GOLD,BLUE,RED,BLUE,VIOLET,BLUE][k],0,12.5,66,2.2,2.74,1.4,2)
    gem(SILVER,-.52,13.85,66.84,.96,1.26,.66,16,4)
    gem(GOLD,0,-10,62,3,4,1.2)
    for j in range(3):
        ring(RED,71.5+j*1.93,11.25-j,9.5-j,1.38,[12,14,13][j])
    part('shoulder%d'%k)
    w=8.15+min(k,2)*.7
    turn(m,[(-7,w-.9,w-1),(-4,w,w-.3),(1,w+.22,w),(5,w-1.6,w-1.7),(7,3,3)],.4)
    for z in (-5,-1):
        ring(IRON,z,w+.38,w+.23,1.04,10)
        ring(trim,z+.87,w+.55,w+.35,.65,14)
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
        quad(RED,(0,10,-1),(s*4.4,9,-1),(s*5,13,-21),(0,14,-23),13-s)
        thread(IRON,[(s*4.4,9,-1),(s*5,13,-21),(0,14,-23)],.63,10)
    gem(IRON,0,10,0,5,4.2,2,10,6)
    gem(GOLD,0,11,0,3.74,3.35,2.4,1.45,6)
    gem(GOLD,0,13,.44,1.48,1.64,.86,16,4)

def helmet(k,m):
    part('helm%d'%k)
    # A lit dome, continuous dark visor and a long gold cross. Give the
    # slit depth so its silhouette still reads in a profile view.
    turn(m,[(-7,5,5),(-2,7.6,7.5),(4,7.3,7.8),(7,5.1,5),(9,.5,.5)],.8,14)
    turn(IRON,[(-6.3,5.6,6),(-2,7.9,8.7),(1.6,7.9,9.3)],10,16)
    for s in sides:
        thread(BLUE if k!=3 else RED,[(s*1.1,9.24,-.26),(s*3,8.94,.04),(s*5.7,6.9,.65)],.64,16)
        thread(GOLD,[(0,10,1.7),(s*5,7.9,2.44),(s*8.15,2,2.4),(s*7,-4,2)],.92,15)
        quad(IRON,(0,10.8,-1.7),(s*7,6,-1),(s*5.5,4.3,-7),(0,8.8,-9),11)
        thread(m,[(s*6,7.1,-1.7),(s*4.8,7.7,-4.5),(s*1,9.2,-8)],.79,14)
        gem(GOLD,s*7.7,0,.24,1.5,2.7,2.5,.75)
        if k==0:
            thread(GOLD,[(s*7.1,0,0,1.55),(s*10,-3,5,1.32),(s*13,-5,13,0)],bias=1.6)
        elif k==1:
            for j in range(3):
                thread(SILVER,[(s*8,0,0,1.85),(s*10,-5,5-j*2,1.83),(s*(14-j),-13,18-j*5,0)],bias=1.45)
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
        # Continuous ribbon with a narrow ridge, split into long tapered
        # vanes at the tip. Both edges share the animated root.
        plume=[RED,BLUE,GOLD,VIOLET][k]+32
        for j in range(3):
            thread(plume,[(0,-2,8,.95),(-.6,-6,15+j*.92,1.15),(-2,-14,16+j*1.17,1.45),
                          (-3,-21,12+j*1.81,1.26),(-5,-27-j,1+j*2.7,0)],bias=12+j)
        thread(plume,[(0,-6,16,.91),(0,-14,18.3,.94),(-1,-23,14,.9),(-3,-29,3,0)],bias=13)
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
    levels = [0,.12,.25,.36,.48,.59,.7,.8,.91,.96,1]
    for i in range(-12,12):
        fold=[3,3,2,1,1,2,3,4,3,2,1,2][int(abs(i+.5))]
        for j,(a,b) in enumerate(zip(levels,levels[1:])):
            edge = i in (-12,11) or j==8
            col = 13 if edge else 10+max(1,fold-(j>=7))
            quad(trim if edge else m+16,p(i,a),p(i+1,a),p(i+1,b),p(i,b),col)
    def stitch(path,width,color=trim,tone=14):
        line=[]
        for (i,t),(n,u) in zip(path,path[1:]):
            steps=max(1,abs(n-i),round(abs(u-t)*12))
            for j in range(steps):
                w=j/steps
                x,y,z=p(i+(n-i)*w,t+(u-t)*w)
                line.append((x,y-.85,z))
        x,y,z=p(*path[-1])
        thread(color,line+[(x,y-.85,z)],width,tone)
    for s in sides:
        # Five heraldic emblems with different silhouettes.
        motif = [[(s*7,.29),(s*5,.4),(0,.48),(s*2,.55),(0,.73)],
                 [(s*2,.28),(s*6,.39),(s*3,.53),(s*5,.58),(0,.73)],
                 [(0,.25),(s*6,.42),(0,.62),(s*2,.71)],
                 [(s*6,.28),(s*3,.41),(s*6,.5),(0,.7)],
                 [(0,.22),(s*5,.32),(s*6,.5),(0,.69)]][k]
        stitch(motif,.85)
        if k in (1,3):
            for j in range(2): stitch([(s*4,.48+j*.065),(0,.56+j*.065)],.57)
    x,y,z=p(0,.42)
    gem(IRON+16,x,y-1,z,6,7.3,2,10,4)
    gem(trim,x,y-2,z,4.9,6.2,2,1.3,4)
    gem([RED,BLUE,SILVER,GREEN,VIOLET][k]+16,x,y-3.5,z,2.55,3.68,1.37,1.5,4)
    gem(SILVER+16,x,y-4.9,z+.85,.95,1.24,.8,16,4)

def limbs():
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
        ring(IRON,z,4.5,4.68,1.12,10)
        ring(IRON,z+.92,4.68,4.78,.74,14)
    gem(GOLD,2.6,2.9,1,1.93,3,2.14)
    for k,m in enumerate([IRON,SILVER,GOLD,BLUE,GREEN]):
        part('shin%d'%k)
        turn(m,[(0,3.9,3.8),(5,4.4,4.3),(16,3,3),(20.25,3,3)],.85,9)
        for j,w in [(6,4.55),(16,3.6)]:
            ring(IRON,j,w,w,.94,10)
            ring(GOLD,j-.83,w+.24,w+.24,.54,14)
        thread(m,[(0,4.2,6,.72),(0,3.34,12,.87),(0,3,15,.36)],bias=15)
        if k==4:
            for j in range(2):
                for s in sides:
                    thread(BLUE,[(0,4,8+j*4,1.25),(s*4,1,11+j*4,1.3),(s*4,-5,13+j*4,0)],bias=15)
        part('knee%d'%k)
        gem(m,0,1,0,4.85,5.65,5.6,.24)
        gem(GOLD,0,5,0,2.35,3.3,1.9,.85,4)
        part('boot%d'%k)
        turn(HIDE,[(-6,3.55,7),(-4.6,4,7.44),(-3.3,4,7.3)],11,10,y=2.8)
        turn(m,[(-3.5,4,7.4),(-1,4,6.8),(2,3.6,4.32),(4,3,3.26)],-.25,10,y=2.4)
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
        thread(HIDE,[(side*9,3,64),(side*3,9,55),(-side*6,7,41)],1.13,-1)
        thread(BONE,[(side*5,-6,57),(side*9,-4,63),(side*3,-7,65)],1.34)
    for i in range(8):
        gem(BONE,0,-8,40+i*3,1.8,2,1.6,.72)
    part('skull')
    gem(BONE,0,0,1,7.9,10,7,1.2,10)
    gem(BONE,0,4,-4,5,5,4,.28)
    for s in sides:
        gem(IRON,s*3,6.1,1,3.45,3.15,2.46,-2)
        gem(RED,s*3.1,8.2,.88,1.65,1.13,.97,3)
        for j in range(2):
            thread(BONE,[(s*(1+2*j),8,-3,1),(s*(1+2*j),7,-8,0)])
    part('claw')
    gem(IRON,0,0,0,5,4,5,.65)
    for i in range(-1,2):
        thread(BONE,[(i*3,0,1,1.72),(i*4,5,-2,1.36),(i*5,8,-10,0)])
    for s in sides:
        thread(GOLD,[(s*4,2,3),(s*4,5,0),(s*4,5,-2)],.63)
    part('bat')
    gem(VIOLET,0,0,0,10,20,9,0,9)
    for s in sides:
        thread(VIOLET,[(s*6,3,12,4),(s*14,0,27,0)])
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
        triangle(VIOLET,wrist,a,mid,-.2)
        triangle(RED,wrist,mid,b,-.87)
        thread(IRON,[(*wrist,1.9),(*a,.35)])
        thread(BONE,[(*wrist,1.34),(*mid,.37)],bias=-1)
        thread(RED,[(a[0],a[1],a[2]),tuple(mid),b],.66)
    triangle(VIOLET,(0,0,4),wrist,tips[-1])
    thread(BONE,[(0,0,0,3),(*wrist,2.7),(61,-11,6,.2)])
    part('robe')
    turn(RED,[(24,13,12),(44,9,9),(64,13,10),(70,8,8)])
    for i in range(18):
        x,y=sin(i*tau/18),cos(i*tau/18)
        thread(RED+64,[(8*x,8*y,57,3),(13*x,13*y,30,4),(18*x,18*y-5,10,3),(23*x,20*y-8,3+i%4*3,0)],bias=i%3*.55)
        if i%3==0: thread(GOLD,[(10*x,10*y,54),(13*x,13*y,29),(18*x,18*y-5,11)],.75)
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
    turn(RED,[(-10,12,10),(-1,10,10),(8,7.7,8),(15,0,0)],.44)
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
    part('king')
    turn(IRON,[(39,13,10),(50,15,11),(66,21,12),(73,19,10)])
    for j in range(5):
        ring(GREEN,50+j*4,17+j,13,2.72)
        ring(GOLD,48+j*4,17+j,13,.83)
    for i in range(15):
        x,y=cos(i*tau/15),sin(i*tau/15)
        thread((GREEN if i%2 else HIDE)+64,[(13*x,10*y,46,5),(20*x,14*y,31,5),(26*x,19*y,7+i%4*4,0)])
    gem(GOLD,0,12,63,7,11,4,1.2,4)
    gem(BLUE,0,15,63,4,7,3,2,4)
    # Inlaid harness, spinal chain and hanging pennants echo the fallen kingdom.
    for s in sides:
        for j in range(4):
            z=67-4*j
            for sign in sides:
                thread(IRON,[(s*19,sign*4,z+2),(s*11,sign*11,z),(0,sign*14,z-5)],1.44,-1.7)
                thread(GOLD,[(s*19,sign*4,z+3),(s*11,sign*11.7,z+1),(0,sign*14.64,z-4)],.82)
        thread(HIDE,[(s*17,-7,70),(s*9,-14,64),(-s*9,-14,47)],2,-.8)
        for j in range(5): gem(GOLD,s*9,-14,65-4*j,1.2,1.4,1,1.7)
        for sign in sides:
            for j in range(2):
                thread(GOLD+64,[(s*(4+j*9),sign*16,44),(s*(6+j*11),sign*19,29),(s*(8+j*12),sign*21,12)],.84)
            thread(GREEN+64,[(0,sign*16,45,5),(0,sign*21,28,8),(0,sign*23,8,0)])
            for j in range(3):
                thread(GOLD+64,[(s*6,sign*24,35-j*6),(0,sign*27,28-j*6)],.8)
    for i in range(6):
        gem(GOLD,0,-15,49+4*i,2.7,3.4,2,1)
    gem(GOLD,0,-15,63,5,8,2.2,1)
    gem(BLUE,0,-17,63,3.4,5.6,2,2)
    part('crown')
    for j in range(10):
        x,y=cos(j*tau/10),sin(j*tau/10)
        thread(GOLD,[(8*x,7*y,5,2.8),(10*x,9*y,11,2.1),(14*x,13*y,16+j%3*3,0)])
    ring(GOLD,6,9,8,1.5)
    ring(IRON,8.5,9,8,1.,-1)
    for j in range(8):
        gem(RED,9.3*cos(j*tau/8),8.6*sin(j*tau/8),7,1.42,2.5,1.55,2)
    for side in sides:
        thread(GOLD,[(side*8,3,3),(side*4,8,4),(0,10,2)],1.25)
        gem(BLUE,side*3.1,8.54,.9,1.76,1.12,1.13,4)
        for i in range(3):
            thread(IRON,[(side*(8+i*2),0,4-i),(side*(12+i*2),-4,9+i*2),(side*(10+i*3),-10,15+i)],.84)
    for s in sides:
        thread(BONE,[(s*6,0,1,3.8),(s*15,-4,4,2.75),(s*21,-7,14,1.88),(s*19,-10,20,0)])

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
    orchard.build(part,turn,gem,thread,triangle,(IRON,SILVER,GOLD,BLUE,RED,VIOLET,HIDE,BONE,GREEN))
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
    palette=Image.new('RGB',(7,9))
    for j,ramp in enumerate(ramps):
        for i,c in enumerate(ramp): palette.putpixel((i,j),tuple(bytes.fromhex(c[1:])))
    palette.save('art/livery.png')
    with Path('art/cast.meshbin').open('wb') as out:
        out.write(struct.pack('<I',len(parts)))
        for name,vertices in parts.items():
            data=np.array(vertices,dtype='<f4')
            assert np.isfinite(data).all()
            out.write(struct.pack('<I',len(name))+name.encode()+struct.pack('<I',len(vertices)))
            out.write(data[:,:3].tobytes()+data[:,3:].tobytes())
    print(len(parts),'rigid and deformable parts',sum(len(f)//3 for f in parts.values()),'triangles')

if __name__=='__main__': build()
