"""Build the articulated cast in right, forward, up coordinates (one unit per pixel).
Each part has a joint-local pivot. UV stores a material and a hand-authored shade bias.
"""
import json
import struct
from math import sin, cos, pi, tau
from pathlib import Path
import numpy as np
from PIL import Image
import armory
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
    for i in range(4):
        z=48+3.1*i
        w=10.4+i*.52
        d=7.5+i*.38
        turn(m,[(z-1,w-.7,d-.4),(z,w,d),(z+3,w-.15,d-.55)],-.6)
        ring(IRON,z,w+.2,d+.15,.66,-2)
        ring(m,z+.85,w+.3,d+.24,.55,1.3)
    # Ribbed cuirass with a deep central keel and inlaid chevrons.
    trim = [GOLD,GOLD,BONE,GOLD,SILVER][k]
    for s in sides:
        for j in range(2+(k>1)):
            y = 10.1-j*.46
            path=[(0,y,63-3*j),(s*6,y-1.1,66-3*j),(s*12,5,71-2*j)]
            thread(IRON,path,1.4,-2)
            thread(trim,[(x,b+.68,z+.5) for x,b,z in path],.83,1)
        thread(HIDE,[(s*10,-5,71),(0,-10,62),(-s*9,-4,49)],1.9)
        for j in range(k):
            gem(trim,s*(5+j*1.52),8.6-j*.72,70,.85,1.4,1,1)
    gem(trim,0,10,66,4.2,5.3,2,1)
    gem([RED,BLUE,RED,BLUE,VIOLET][k],0,11.8,66,2.4,3.55,1.43,2)
    gem(GOLD,0,-10,62,3,4,1.2)
    for j in range(3):
        ring(RED,72+j*1.65,10.5-j,8.5-j,1.36,j*.55)
    part('shoulder%d'%k)
    for j in range(3):
        w=7.7-j*.8+(k>0)*1.1
        z=-5+j*3
        turn(m,[(z-2,w-.8,w-.9),(z,w,w),(z+3,w-.4,w-.55),(z+6,3,3)],j*.4-.7,10)
        ring(trim if j!=1 else IRON,z,w+.25,w+.25,.79,1 if j!=1 else -1)
    if k==1:
        for i in range(3):
            thread(SILVER,[(2,-i*2,4,2),(5,-4-i*2,8,1.5),(7,-8-i*2,11-i,0)])
    if k in (2,4):
        for j in range(3):
            thread(trim,[(3,4-j*4,4,2.4),(6,3-j*4,8,1.45),(9,2-j*4,11+j,0)])
    if k==3:
        gem(GOLD,5,1,2,3.5,4.5,3)
        gem(BLUE,7,1,2,2,3,2,2)
    part('skirt%d'%k)
    turn(HIDE,[(-3,11.4,8),(2,11.3,8.6),(4,10,7)])
    for z in (-2.4,2):
        ring(GOLD,z,11.7,8.5,.7)
    for i in range(10):
        gem(GOLD,11.45*cos(i*tau/10),8.45*sin(i*tau/10),0,.87,.94,.87,1)
    gem(GOLD,0,8.85,0,4,3.55,2,1,4)
    gem(IRON,0,10.5,0,2.1,2,1.1,-1,4)
    for s in sides:
        for j in range(4):
            w=8+j*1.35
            z=-3-j*3
            pts=[(s*5,7+j*.88,z-1),(s*w,7+j*.62,z-1.6),(s*(w+4),1,z),(s*w,-7-j*.7,z-1)]
            for a,b in zip(pts,pts[1:]):
                quad(m,a,b,(b[0]*.89,b[1]*.83,b[2]+4),(a[0]*.89,a[1]*.83,a[2]+4),.45*j)
            thread(trim,pts,.63)
    for s in sides:
        quad(RED,(0,9,-2),(s*4,8,-2),(s*4.6,13,-17),(0,14,-22),.5+s*.55)
        thread(GOLD,[(s*4,8,-2),(s*4.6,13,-17),(0,14,-22)],.52)

def helmet(k,m):
    part('helm%d'%k)
    turn(m,[(-9,4,5),(-6,7,7),(.4,8.2,8.2),(4,7.7,7.9),(7,5.3,5),(9,.5,.5)],.36,14)
    # Recessed eye slit, swept cheek plates, vents and raised nasal ridge.
    turn(IRON,[(-2.2,8,8.6),(1.2,8.2,9)],-3,16)
    for s in sides:
        thread(BLUE if k!=3 else RED,[(s*.8,9.12,-.64),(s*3.1,8.6,-.14),(s*6,6.33,.81)],.68,3.7)
        thread(GOLD,[(0,10,1.6),(s*4,8.4,2.63),(s*8.15,2,2.4),(s*7,-4,2)],.94,1.55)
        quad(m,(0,11,-2),(s*7,6,-1),(s*5.5,4.3,-7),(0,8.2,-9),1)
        thread(GOLD,[(0,8.5,-9),(s*5.5,4.55,-7),(s*7.5,3,-2)],.63)
        for j in range(3):
            x=1.6+1.25*j
            thread(IRON,[(s*x,11.4-x*.68,-3),(s*x,10.1-x*.68,-6.8+j*.36)],.46,-2)
        gem(GOLD,s*7.95,0,.24,1.85,3.7,3)
        if k==1:
            for j in range(3):
                thread(SILVER,[(s*8,0,0,2),(s*10,-5,4-j*2,2.6),(s*(13-j),-12,16-j*5,0)])
        if k==2:
            for j in range(2):
                thread(GOLD,[(s*7,0,0,2.6),(s*(10+3*j),-2,6,1.9),(s*(9+6*j),-5,16-4*j,0)])
        if k==3:
            thread(VIOLET,[(s*7,0,0,3),(s*12,-6,9,2),(s*12,-10,19,0)])
    thread(GOLD,[(0,10.7,-6,.43),(0,10,2,1.4),(0,6,7,1.24),(0,-2,9,.96),(0,-8,2,.75)])
    gem([RED,BLUE,RED,VIOLET][k],0,9,4,1.75,2.4,1.9,2.6)
    if k!=2:
        for j in range(5):
            x=(j-2)*.82
            thread([RED,BLUE,GOLD,VIOLET][k]+32,[(0,-2,8,1.5),(x,-6,15+j*.45,2),(x,-14,16+j*.66,2.2),
                   (x-1,-21,14+j*.68,1.85),(x-2,-25-j,4+j*1.25,0)],bias=.47*j)
    else:
        for j in range(9):
            gem(GOLD,6*sin(j*tau/9),6*cos(j*tau/9),7,1.4,5+(j%2)*2,1.4,1)

def mantle(k,m):
    part('cape%d'%k)
    trim = [GOLD,SILVER,GOLD,BONE,GOLD][k]+16
    def p(i,t):
        u=i/9
        taper = max(0,t-.8)*5
        wave = cos(i*1.74+.34*k)
        return (u*(12+t*(9+k)), -7.5-9*t-5*t*t+wave*(1.8+t*1.6)+abs(u)*3,
                -t*(59+2*k)+taper*(abs(u)*6+(i%3)*(1.2+k*.54)+2*wave))
    levels = [0,.08,.14,.24,.35,.47,.59,.7,.8,.86,.92,.945,.974,1]
    for i in range(-9,9):
        for j,(a,b) in enumerate(zip(levels,levels[1:])):
            edge = i in (-9,8) or j in (10,12)
            crest = k in (1,2,4) and abs(abs(i+.5)-abs(4-j)*.76)<.59 and 1<=j<=7
            quad(trim if edge or crest else m+16,p(i,a),p(i+1,a),p(i+1,b),p(i,b),
                 .6 if edge else .66*cos(i*1.6)+.25)
    for s in sides:
        thread(trim,[p(s*8,t) for t in levels],.48)
    # Individually drawn sigils travel with the pleats.
    for side in sides:
        pts = [[(0,.22),(side*3,.36),(0,.55),(side*2,.68)],
               [(side*1,.21),(side*5,.43),(side*2,.48),(side*4,.61),(0,.74)],
               [(side*2,.23),(side*4,.4),(side*1,.55),(0,.64)],
               [(0,.24),(side*4,.34),(side*2,.45),(side*5,.54),(0,.72)],
               [(0,.17),(side*5,.39),(side*4,.57),(0,.72)]][k]
        path=[]
        for (i,t),(n,u) in zip(pts,pts[1:]):
            for j in range(abs(n-i)):
                w=j/abs(n-i)
                x,y,z=p(round(i+(n-i)*w),t+(u-t)*w)
                path.append((x,y-.55,z))
        x,y,z=p(*pts[-1])
        thread(trim,path+[(x,y-.55,z)],.84)
    if k in (3,4):
        for i in range(-8,9,2):
            x,y,z=p(i,1)
            gem(16+BLUE if k==4 else trim,x,y,z,1.2,3,1,2)

def limbs():
    for name,length,m in [('arm',15.6,HIDE),('bracer',15.6,IRON),('thigh',20.25,IRON),('bone',16,BONE)]:
        part(name)
        w={'arm':4,'bracer':4.4,'thigh':5.4,'bone':2.8}[name]
        turn(m,[(0,w*.7,w*.7),(3,w,w),(length-4,w*.83,w*.83),(length,w*.66,w*.66)],0,9)
        for j in range(3):
            ring(GOLD if j==0 else m,3+j*3.25,w+.35,w+.35,.64,1)
        gem(m,0,0,0,w*.85,w*.88,w*.85)
    part('fist')
    turn(IRON,[(-4,3.6,4),(-2,4.2,4.3),(2,4.35,4.5),(4,3.3,4)],0,9)
    for i in range(4):
        z=-2.95+i*1.88
        ring(SILVER,z,4.6,4.76,.85,.85)
    gem(GOLD,2.6,2.9,1,1.93,3,2.14)
    skeleton=[]
    for clip,count in draw.CLIPS.items():
        for f in range(count):
            draw.pose(0,clip,f,count)
            row=draw.action+draw.action_pose(clip,f,draw.AXES) if draw.attack else (draw.twist,draw.lean)
            skeleton.append([round(x,4) for x in row])
    data=dict(hero_clips=draw.CLIPS,skeleton=skeleton)
    Path('art/rig.json').write_text(json.dumps(data,separators=(',',':'))+'\n')
    for k,m in enumerate([IRON,SILVER,GOLD,BLUE]):
        part('shin%d'%k)
        turn(m,[(0,4,4),(5,5,4.7),(16,3,3),(20.25,3.8,3.8)],.2,10)
        for j in (4,8,15,18):
            ring(GOLD if j in (4,18) else m,j,5.14 if j<10 else 4.12,5 if j<10 else 4.12,.79)
        part('knee%d'%k)
        gem(m,0,1,0,5.4,6.1,5.85,.54)
        gem(GOLD,0,5,0,3.45,4.5,2.84,.85,4)
        part('boot%d'%k)
        turn(HIDE,[(-6,4,8.4),(-4.5,4.85,9),(-3.2,4.8,8.8)],-1,10,y=3)
        turn(m,[(-4,4.7,8.7),(-1,4.55,8),(2,3.8,5.44),(4,3.8,3.86)],.35,10,y=2.7)
        for i in range(3):
            thread(GOLD if i==0 else m,[(-4,4+i*2,-3),(0,5+i*2,2-i*.95),(4,4+i*2,-3)],.83)
        if k>1: thread(m,[(0,-3,0,2),(0,-10,4,0)])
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
    for k,m in enumerate([IRON,SILVER,GREEN,RED,VIOLET]): breast(k,m)
    for k,m in enumerate([SILVER,IRON,GOLD,VIOLET]): helmet(k,m)
    for k,m in enumerate([RED,BLUE,VIOLET,GREEN,VIOLET]): mantle(k,m)
    limbs()
    bestiary()
    for i in range(12):
        part('weapon%d'%i)
        solid=armory.model(i)
        for pts,(m,bias) in zip(solid.faces,solid.paint):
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
