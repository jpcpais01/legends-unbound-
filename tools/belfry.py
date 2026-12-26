"""The drowned carillon of Bellwater.

The bracket, clapper and sound bow are separate paintings. The common
datum is the axle, 156 px above the bottom of the stone steps. This lets
the shells swing independently from their iron tongues when rung.
"""
from math import sin,cos,pi,tau,sqrt
import scenery as s
import botany as b
from scenery import curve, morph, line, poly, tube, oval, dot, shift, pt, gem, glow, mix, ink
from sanctum import BRASS, BRONZE, MARBLE, SEA, IRON, pillar, ring, fleche

SILK=['110f1e','271831','492244','8f3556','d15562','ff916f','ffcc8f','fff7de']
VIOLET=['110f23','241632','3c2a52','554087','8063c4','b390f9','f0bbff','fff6ff']
MINT=['0a1623','0f292e','25433d','347268','43b092','68ecc4','b1ffca','efffef']
PEARL=['101321','222132','303442','445765','687e83','93b4b1','d0d5b9','ffeed2']
WATER=['0b1020','171829','1c3345','24586b','38828c','7da398','d0d8c3','fff5cc']
SHELL=['100e1a','2f2023','523032','6e4638','a2643a','d9975a','fcd485','fff4c0']
EVE=['131024','2e1d26','51303e','7b4538','a65b43','e59066','ffc590','fff1ca']
CHORD=[VIOLET,SILK,MINT]
BRONZES=[SHELL,EVE,PEARL]


def carved(pts,pal,r=5):
    """Raised fillet darkening under a ledge, catching light on one edge."""
    path=[curve(pts,i/24.) for i in range(25)]
    for width,col,offset in [(r+2,0,1),(r,2,1),(r-1,4,0),(r-2,3,1),(1,5,-r+1)]:
        line([(x,y+offset) for x,y in path],pal[col],max(1,2*width-1))
    line([(x,y+2-r) for x,y in path[5:12]],pal[6])


def badge(i,x,y,r,pal,shield=True):
    if shield:
        oval(x,y,r+3,BRONZE[4],r+3,ink,2)
        oval(x,y,r,pal[1],r,pal[5])
    if i==0:
        oval(x,y,r*.76,pal[6],r*.76)
        oval(x+r*.26,y-r*.21,r*.64,pal[1])
        gem(x+r*.22,y-r*.13,r*.19,r*.26,pal[7],None)
    elif i==1:
        for j in range(5):
            angle=tau*j/5.-pi*.5
            v=cos(angle),sin(angle)
            side=-v[1],v[0]
            poly([(x+v[0]*t*r+side[0]*w*r,y+v[1]*t*r+side[1]*w*r)
                  for t,w in [(0,0),(.42,-.22),(.84,0),(.42,.22)]],pal[6],None)
        oval(x,y,1.52,pal[7])
    else:
        for j in (-1,1):
            line([(x+t*r*.74,y+r*(j*.21+.15*sin(t*3.2))) for t in (k*.1 for k in range(-10,11))],pal[6],2)
        dot(x,y-2,pal[7])


def bloom(bow):
    # A thin, turned profile. The reed's flare is long and narrow,
    # whereas the low bell has thick shoulders and an outsized lip.
    i=bow
    tint,metal=CHORD[i],BRONZES[i]
    s.start(114,120,"voice"+str(i))
    x0=57
    r=[42.,37.,31.][i]
    dy=[.93,1.,1.05][i]

    def p(q,y,w):
        return x0+r*w*sin(q),7+y*dy+r*w*cos(q)*.233
    def shade(t):
        sheen=(1.-abs(t+.35))**6
        return (3.+3.29*sheen+.43*sin(t*9.5+1.6)+.82*cos(t*4.4-2.24)+1.*abs(t)**3)
    def stage(u,z,v,k,pal,bias=0,steps=34):
        for j in range(steps):
            q=-pi/2+pi*j/steps
            t=q+pi/steps
            light=shade(-1.+(j+.5)*2/steps)
            h=max(1,min(6,round(light+bias)))
            col=shift(pal[h],round((light+bias-h)*11.))
            poly([p(q,z,u),p(q,k,v),p(t,k,v),p(t,z,u)],col,None)
            if j in (0,steps-1):
                a=t if j else q
                line([p(a,z,u),p(a,k,v)],ink,2)
    def rim(y,w,pal):
        edge=[p(q*pi/52-pi/2,y,w) for q in range(53)]
        line(edge,pal[1],2)
        line([(x,y-1) for x,y in edge],pal[5])
        line([(x,y-1) for x,y in edge[10:20]],pal[7])
        line([(x,y-1) for x,y in edge[45:]],pal[6])
    oval(x0,8,7,BRONZE[5],8,ink,2)
    oval(x0,7,3,ink,4)
    start=.50-.046*i
    oval(x0,24,start*r,metal[3],10,ink)
    oval(x0,22,start*r-1,metal[5],6)
    for k in range(3):
        q=-pi*.31+k*pi*.31
        carved([p(q,2,.1),p(q,9,.33),p(q,18,start+.1),p(q,27,start)],BRONZE,4)
    stages=[(16,.25,BRONZE,1),(21,start,metal,.62),(24,start+.05,metal,-1.2),(32,start+.07,metal,.27),
            (38,start+.092,metal,-.81),(50,start+.124,metal,-.06),(62,.69-.043*i,metal,-.4),
            (68,.76-.038*i,metal,.62),(73,.81-.04*i,metal,.5),(80,1.,metal,-.32),
            (84,1.,BRONZE,-1.82)]
    last=(13,.17)
    for z,w,pal,gain in stages:
        stage(last[1],last[0],w,z,pal,gain)
        last=(z,w)
    for k in (0,2,4,7,8,9,10):
        y,radius,pal,_=stages[k]
        rim(y,radius,pal)
    # Punched quatrefoils along the waist. The central enamel inset
    # carries the same symbol as the engraving on the stepping stone.
    for sign in (-1,1):
        for jj,e in enumerate((.66,1.,1.32)):
            x,y=p(sign*e,50,start+.12)
            gem(x,y,4.6-jj,10,metal[2],BRONZE[5])
            gem(x,y,2,5,tint[5],None)
    for j in range(15):
        q=-1.42+2.84*j/14.
        a,b=p(q,66,.73-.04*i)
        line([(a,b),(a+sin(q)*1.3,b+3)],ink,2)
        dot(a,b,tint[6] if j%2==0 else metal[6])
    y=p(0,49,start+.11)[1]
    badge(i,x0,y,10,tint)
    glow(x0,y,13,tint[4],.35)
    glow(x0,p(0,84,1)[1],23,tint[4],.36,9)
    s.finish(3)


def tongue(i):
    s.start(34,58,"clapper"+str(i))
    pal=CHORD[i]
    x,y=17,33
    line([(x,0),(x,37)],ink,7)
    line([(x,1),(x,33)],BRONZE[4],4)
    line([(x-1,0),(x-1,33)],BRONZE[6])
    for h in [17,22]:
        oval(x,h,6,BRONZE[5],3,ink)
        dot(x-2,h,BRONZE[7])
    gem(x,y+3,11,15,BRONZE[4])
    gem(x,y+3,8,12,pal[5],pal[1])
    gem(x-1,y+1,4,7,pal[7],None)
    glow(x,y,9,pal[4],.35)
    s.finish(3)


def foot(x,y,w,stem):
    # Cut octagonal terrace with an oxidised brass tide channel.
    def p(t,i,h):
        return x+w*t*i[0],y+t*33*i[1]-h
    angles=[(cos(pi*(j+.5)/6),sin(pi*(j+.5)/6)) for j in range(12)]
    for z,h,t,pal in [(0,6,1.,MARBLE),(6,2,.98,BRONZE),(8,5,.915,MARBLE),(13,3,.878,stem)]:
        poly([p(t,u,z) for u in angles],pal[2])
        poly([p(t,u,z+h) for u in angles],pal[4])
        for j in range(-1,6):
            a,c=angles[j],angles[j+1]
            poly([p(t,a,z),p(t,c,z),p(t,c,z+h),p(t,a,z+h)],pal[2+int(j in (2,3))+int(j==5)])
            line([p(t,a,z+h),p(t,c,z+h)],pal[5])
    for w0,h,r,col in [(.87,27,6,ink),(.83,25,4,stem[2]),(.83,25,1,stem[6]),(.61,21,1,BRONZE[4])]:
        oval(x,y-16,w*w0,None,h,col,r)
    for j in range(14):
        a=j*tau/14
        gem(x+w*.58*cos(a),y-16+18*sin(a),4,2,stem[5],None)
    oval(x,y-17,w*.41,ink,10,BRONZE[4])
    oval(x,y-17,w*.31,stem[2],6,stem[3])
    oval(x,y-17,w*.18,stem[4],4,stem[6])


def tower(i):
    b.begin(272,300,"carillon"+str(i))
    x=136
    w=[78,72,65][i]
    y=300-156
    tilt=[.124,.0,-.157][i]
    pal=CHORD[i]
    roof=[WATER,IRON,SEA][i]
    foot(x,262,w+28,pal)
    # A steep, ribbed pediment. The pivot and the bell remain in
    # front of the chain and behind the lower lip when it's played.
    def p(a,h):return x+a,y+h+tilt*a
    for side in (-1,1):
        t=w*side
        u,v=p(t,81)
        pillar(u,v+20,17.,142,MARBLE,BRONZE)
        line([p(t,-30),p(t,42)],ink,12)
        line([p(t,-29),p(t,41)],BRONZE[4],8)
        line([p(t,-27),p(t,41)],pal[2],5)
        line([p(t,-21),p(t,34)],pal[5],2)
        gem(*p(t,-17),8,13,BRONZE[4])
        gem(*p(t,-17),5,8,pal[5])
        gem(*p(t,-17),1,4,pal[7],None)
        fleche(*p(t,-41),14,44 if i==1 else 28,roof)
        for amp,hue in [(0,IRON),(6,BRONZE)]:
            carved([p(t,-35+amp),p(t*.64,-36+amp),p(t*.42,-12+amp),p(0,-29+amp)],hue,4)
        for q,j in [(0,1),(1,4),(2,6)]:
            a=p(t*.84,-24+q)
            b0=p(t*.74,-8+q)
            c=p(t*.32,0+q)
            line([curve([a,b0,c],k/19) for k in range(20)],BRONZE[j])
        for k in (1,2):
            stem=t*(.34+.16*k)
            h=10+(k^i)*6
            line([p(stem,-30),p(stem,h)],ink,4)
            line([p(stem,-30),p(stem,h)],BRONZE[4])
            gem(*p(stem,h),3,6,pal[5],BRONZE[1])
            dot(*p(stem,h-1),pal[7])
    # Carved flying ribs curving towards the trefoil.
    peak=[-106,-117,-97][i]
    for side in [-1,1]:
        t=w*side
        path=[p(t,-40),p(t*.48,-46),p(t*.15,peak+14),p(0,peak)]
        for k in range(15):
            cross=curve(path,k/14)
            end=p(t*(1.-k/14),-38)
            line([cross,end],roof[2+k%3],6)
            line([cross,end],roof[1])
        for j in (0,9):
            carved([(u,v+j) for u,v in path],BRONZE if j==0 else roof,5)
        carved([p(t,-37),p(t*.48,-32),p(t*.35,-30),p(0,-39)],BRONZE,4)
        for j in range(4):
            q=(j*.1+.45)*side
            a=p(q*w,-39-(3-j)*5)
            gem(*a,3,4,roof[4],BRONZE[3])
    line([p(0,-39),p(0,4)],ink,8)
    line([p(0,-39),p(0,4)],BRONZE[4],5)
    line([p(-1,-33),p(-1,-2)],BRONZE[6],1)
    for hh in [-24,-11,0]:oval(*p(0,hh),7,BRONZE[5],4,ink)
    ring(x,y-56,24,1,1,0,0,tau,BRONZE,True)
    badge(i,x,y-56,17,pal)
    gem(x,y+peak+5,9,17,BRONZE[4])
    gem(x,y+peak+5,6,12,pal[5])
    gem(x-1,y+peak+3,2,8,pal[7],None)
    for side in (-1,1):
        q=p(side*w,96)
        for j in range(4):
            v=side*(8+j*4)
            b.frond(q[0]+v*.28,q[1]+1,v*1.35,-b.U(8,24),6,b.JADE)
        b.fan(q[0],q[1]-2,.28,b.JADE)
        if side==-1 or i==0:s.ivy(*p(side*w+3,-41),36+i*8)
    glow(x,y-56,41,pal[4],.44)
    glow(x,244,62,pal[4],.46,22)
    s.finish(4)


if __name__=="__main__":
    for i in range(3):
        tower(i)
        bloom(i)
        tongue(i)

