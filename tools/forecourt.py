"""Broken foreground stair, lamps and night flowers of the frontispiece."""
from math import sin, cos, pi
from random import Random
import numpy as np
from PIL import Image,ImageDraw

from nocturne import (Ink, NIGHT, GOLD, PALE, DARK, ROCK, BRICK, TRIM, AUBURN,
                       CYAN, ICE, X, Y, W, H, ART, LEFT, TOP, mix)

OBSIDIAN=['070616','0d0a21','191333','28183f','422551','673667','96517c','ef95a2']
MAUVE=['0d0723','241249','401973','711c99','a243bf','dc74ee','ffcaff','fff8fc']
JADE=['09081e','0b1933','0b3254','0d5774','1996a6','4be8df','bafffb','fafefb']
LEAF=['06091b','0e1831','19253f','1e4051','305e6a','5d8291','959fab','dfe3dd']
BRASS=['0d0717','201029','411e34','653033','9d4a3e','d58052','ffd082','fff7b4']
STONE=['080618','100e23','1f1b3d','302143','532d55','77406b','c36781','ffbd98']


def shadow():
    # A violet curtain of atmospheric depth behind the nameplate. It
    # follows the silhouette of the towers instead of boxing in the text.
    img=Image.new("RGBA",(W,H),'#07051c')
    radial=np.sqrt(((X-478)/189)**2+((Y-175)/119)**2)
    soft=.81*np.exp(-radial**2*.65)
    low=.83*np.maximum(0,(Y-242.)/154.)**1.8
    edges=.89*np.maximum(0,abs(X-302)/438-.4)**1.67
    alpha=np.clip((1.-(1.-soft)*(1.-edges.clip(0,1))*(1.-low.clip(0,1))),0,.99)
    img.putalpha(Image.fromarray(np.uint8(255*alpha)))
    return Ink(img)


def ledge(q,x,y,w,h,side=1):
    for i,c in enumerate([0,5,4,0,1,2,4,2,1,0]):
        px=x-w+i*.33
        py=y+h*i/10
        q.box(STONE[c],px,py,x+w-i*.33,py+max(1,h/10))
        if i in (0,3,7):q.line(STONE[1],(x-w*.72,py),(x+w*.61,py))
        if i in (2,6):q.line(BRASS[5],(x+w*side*.54,py),(x+w*side*.91,py))


def pier(q,x,y,w,h,side):
    r=Random(692+x)
    top=y-h
    def bar(x0,x1,y0,y1,c):
        q.box(c,x+x0*w*side,y0,x+x1*w*side,y1)
    bar(-1,1,top,y,NIGHT)
    for i in range(-4,5):
        x1=i/5.
        bar(x1-.122,x1+.119,top,y,OBSIDIAN[2 if i>=0 else 1])
        bar(x1-.122,x1-.105,top,y,OBSIDIAN[1])
        bar(x1+.073,x1+.105,top,y,STONE[3 if i<3 else 4])
    for yy in range(y-14,top+14,-26):
        bar(-.87,.91,yy,yy+1,OBSIDIAN[1])
        bar(.45,.82,yy+2,yy+2,STONE[4])
        for i in range(8):
            dx=r.randint(-w+1,w-1)
            dy=r.randint(-10,10)
            q.line(r.choice(OBSIDIAN[1:4]),(x+dx,yy+dy),(x+dx,yy+dy+3))
    for j in [-1,1]:
        vx=x+(w-1)*j
        q.line(OBSIDIAN[1],(vx,top),(vx,y),w=4)
        q.line(STONE[3],(vx+j,top),(vx+j,y))
        q.line(STONE[5 if side==j else 2],(vx+2*j,top),(vx+2*j,y))
    ledge(q,x,top,w*1.35,11,side)
    ledge(q,x,y-9,w*1.41,12,side)
    if h>79:
        ledge(q,x,y-33,w*1.16,9,side)
        ledge(q,x,top+21,w*1.16,9,side)
        for k in (-1,1):
            v=x+int(w*.58)*k
            q.line(OBSIDIAN[3],(v,y-35),(v,top+31))
            q.line(OBSIDIAN[4],(v,y-35),(v,top+52),(x,top+34))
        for i in range(3):
            off=top+44+i*15
            q.diamond(x,off,6,9,OBSIDIAN[2],BRASS[3])
            q.diamond(x,off,4,7,OBSIDIAN[1],BRASS[5])
            q.diamond(x,off,2,4,OBSIDIAN[4 if i!=1 else 6])
    if h>210:
        for i in range(3):
            q.diamond(x,y-48-i*47,round(w*.6),25,STONE[1],STONE[4])
            q.diamond(x,y-48-i*47,round(w*.5),21,STONE[1],BRASS[4])
            q.diamond(x,y-48-i*47,round(w*.42),15,ROCK,BRASS[3])
        ledge(q,x,y-136,w*1.25,12,side)


def frond(q,x,y,w,h,pal,r,back=False):
    # Split the leaves into three overlapping clusters. The shaded
    # leaf and its highlight follow the direction of the same stem.
    skew=r.uniform(-6.,6.)
    def pt(t):
        return x+w*t+skew*sin(t*pi),y-h*t+abs(w)*(.51*t*t-.45*t)
    sign=1 if w>0 else -1
    prev=pt(0)
    for n in range(8):
        s=(n+1)/8
        u=pt(s)
        q.line(pal[1 if back else 3],prev,u)
        for j in (-1,1):
            a=s+r.uniform(-.1,.08)
            p=pt(a)
            k=r.uniform(.71,1.19)
            width=.17*abs(h)*(1.12-.57*s)*k+.5
            v=pt(min(1.,a+.13))
            tip=(v[0]+j*width,v[1]-k-2*sign*j)
            tip2=(v[0]+j*width*.7,v[1]+2*k)
            side=-1 if j<0 else 1
            q.shape(pal[r.choice([1,1,2] if back else [2,3,4])],p,tip,tip2)
            if not back and r.random()<.54:q.line(pal[5],tip,(tip[0]-side*2,tip[1]+1))
        prev=u


def bud(q,x,y,pal,z,shine):
    r=max(1,int(z*2))
    q.disc(pal[1],(x,y),r+1,fill=True)
    for k in range(5):
        c,s=cos(k*pi*.4),sin(k*pi*.4)
        q.disc(pal[4 if s>0 else 5],(x+c*r,y+s*r),round(r*.65),fill=True)
    q.star((x,y),r+1,pal[6],PALE)
    if shine:q.shine((x,y),pal[5],r*3.1,.52)


def meadow(q,x,y,w,h,r,palette=JADE,back=False):
    for j in range(22 if w>18 else 13):
        dx=r.randrange(-w,w)
        dy=r.randrange(-4,4)+abs(dx)/5
        frond(q,x+dx,y+dy,dx*.32+r.uniform(-11.,11.),h*r.uniform(.31,1.21),
              LEAF if j%5 else palette,r,back)
    if not back:
        for i in range(7):
            dx=r.randrange(-w,w)
            dy=r.randrange(-4,4)+abs(dx)*.26
            z=r.uniform(.41,1.42)
            stem=r.randint(3,13)
            q.line(LEAF[4],(x+dx,y+dy),(x+dx+2,y+dy-stem))
            bud(q,x+dx+2,y+dy-stem,palette,z,i%3==0)


def shard(q,x,y,w,h,skew,pal):
    def p(i,u):
        return (x+skew*u+w*i,y-h*u)
    q.shape(pal[0],p(-.15,0),p(-1.,.51),p(-.63,.88),p(.05,1),
            p(.98,.77),p(.71,.15),p(.2,-.06))
    q.shape(pal[4],p(-.21,.06),p(-.79,.52),p(-.5,.87),p(.05,.98),
            p(.84,.74),p(.67,.18),p(.07,.04))
    q.shape(pal[2],p(-.75,.51),p(-.22,.04),p(.1,.53),p(.13,.74))
    q.shape(pal[3],p(.15,.03),p(.68,.21),p(.82,.74),p(.15,.5))
    q.shape(pal[5],p(-.69,.55),p(.02,.97),p(.17,.61))
    q.shape(pal[6],p(-.55,.83),p(.05,.98),p(.1,.64))
    q.line(pal[7],p(-.53,.81),p(.07,.98),p(.77,.74))
    q.line(pal[6],p(-.71,.56),p(.18,.67),p(.76,.74))
    q.line(pal[5],p(.17,.58),p(.1,.12))
    q.line(pal[6],p(-.12,.33),p(-.24,.15))
    q.dot(pal[7],*p(.42,.34))
    q.shine(p(.12,.72),pal[5],w*1.74,.51)


def shroom(q,x,y,w,h,skew):
    r=Random(round(x*155+y*144))
    tx,ty=x+skew,y-h
    rind=['0e0716','321137','51214e','853659','be4c6a','df656c','ff9a61','ffd377','fffc99']
    # The stalk leans into the light. The cap has a dark underside,
    # curling, luminous gills and separate cap and spot highlights.
    lean=r.uniform(-.17,.23)
    def p(i,v):return tx+i*w,ty+w*(v+lean*i)
    for k in range(10):
        v=k/10
        a=x+skew*v+w*.15*sin(5.*v)
        b=y-v*h
        z=.075*w+w*(v-.52)**2*.43
        q.box(rind[0],a-z-1,b-h*.12,a+z+1,b+1)
        for t,c in [(-1.,1),(-.58,2+.99*v),(-.27,2.+2.5*v),(.03,3+.88*v),(.4,1+v)]:
            q.box(rind[round(c)],a+z*t,b-h*.105,a+z,b+1)
    def slice(i):return .62*max(0.,1-i*i)**.62
    back=[p(i/24,.15+slice(i/24)*.44) for i in range(-24,25)]
    crown=[p(i/24,.03-slice(i/24)*1.36) for i in range(-24,25)]
    q.shape(rind[0],*back,*reversed(crown))
    q.shape(rind[2],*back[1:-1],p(.73,-.24),p(-.73,-.23))
    for j in range(-15,16):
        i=j/16
        q.line(rind[4 if j%2 else 3],p(i*.19,.22),p(i*.51,.32),p(i,.13+slice(i)*.45))
    for k in range(9):
        a=[]
        for j in range(-22+k,23-k):
            i=j/24
            cap=slice(i)
            a.append(p(i,.135-cap*(1.49-.033*k)))
        b=[]
        for j in reversed(range(-22+k,23-k)):
            i=j/24
            cap=slice(i)
            b.append(p(i,.14+cap*(.22-.176*k)))
        q.shape(rind[min(6,2+round(k*.56))],*a,*b)
    q.line(rind[4],*crown[3:-3])
    q.line(rind[7],*crown[9:21])
    for n,z in [(12,.77),(7,.48),(3,.22),(1,.0)]:
        for i in range(n):
            u=(.34+i)*2.*pi/n
            xx=z*cos(u)
            yy=-.286-z*sin(u)*.6-.094*(1-xx*xx)
            if yy<.04-slice(xx)*1.37:continue
            radius=max(1,int(r.uniform(.075,.125)*w*min(1.16,.47+1.54*slice(xx))))
            a,b=p(xx,yy)
            h=max(1,round(radius*min(1.,.51+yy+.54)))
            q.disc(rind[5],(a,b),radius+1,h+1,True)
            q.disc(rind[7],(a,b),radius,h,True)
            q.disc('ffffbc',(a,b-.65),max(0,radius-1),max(0,h-1),True)
    q.shine(p(-.22,-.44),'ffc563',w*.66,.23)
    q.shine(p(.13,-.65),'fd6e61',w*1.41,.2)
    if w>=18:
        for a,b in [(-.55,-.52),(-.33,.11),(.34,-.51)]:
            xx,yy=p(a,b)
            q.line('ffc68b',(xx-1,yy),(xx+1,yy))
            q.line('ffffbc',(xx,yy-2),(xx,yy+1))


def liana(q,r,x,y,h,cool=False):
    a=x
    def point(v):
        return a+2.7*sin(v*1.6)+3.6*v+sin(v*8.15),y+v*h
    colors=['0a0a1c','0f1028','14183b','29265b','3f4785','597dc6','a1d6e0'] if cool else [
            '0b071a','150c28','1b0c39','391651','58215c','933874','fe9ea8']
    for i in range(13):
        b,d=point(i/12.)
        xx,yy=point((i+1)/12.)
        q.line(colors[2],(b,d),(xx,yy))
    for j in range(2,h,2):
        u=j/h
        x,y1=point(u)
        j=1 if r.random()<.54 else -1
        g=(1.68-u)*r.uniform(.54,1.67)
        side=1 if u<.35 else 2 if u<.61 else 3
        tip=(x+g*j*3.1,y1+4.*g)
        mid=(x+g*j*2.7,y1+g*1.19)
        q.shape(colors[side-1],(x,y1),(x,y1+3.*g),tip,mid)
        q.shape(colors[side],(x,y1),tip,mid)
        if r.random()<.81:q.line(colors[side+1],tip,mid)
        if r.random()<.17 and u>.46:q.dot(colors[side+2],*tip)
    if r.random()<.33:
        x,y1=point(1.09)
        q.diamond(x,y1,1,3,colors[6],colors[5])


def frame(q,r,x,top,side):
    # A rib with a steep return gives an ogee silhouette against the sky.
    def p(i,k=0.):
        u=i/92.
        s=min(1.,u)
        bend=122*s+224*s**3
        base=4.+61*s*s+56*s**4+bend*max(0.,u-1.)
        return (x+side*(base+k*133./np.hypot(bend,133.)),
                top+7-133*u+k*bend/np.hypot(bend,133.))
    colors=['080516','100c20','19102c','22153a','492347','6d354f','a14f6a','fa9b80']
    for i in range(153):
        q.shape(colors[0],p(i),p(i+1),p(i+1,-28),p(i,-28))
    # Facets inside the two outer spandrels.
    for i in range(96):
        a,b=p(i,-19)
        c,d=p(i+1,-19)
        l=x-side*31
        q.shape(colors[0 if i%7==0 else 1],(a,b),(c,d),(l,d),(l,b))
    for i in range(3,97,8):
        start=p(i,-21)
        end=(x-side*31,start[1])
        q.line(colors[0],start,end)
        for k in range(2+(i//16)%2,int(abs(start[0]-end[0])//15)):
            x1=end[0]+side*k*15
            q.line(colors[0],(x1,start[1]-8),(x1,start[1]-1))
            q.line(colors[2],(x1+side,start[1]-7),(x1+side,start[1]-1))
        q.line(colors[3],(start[0],start[1]-1),(end[0],end[1]-1))
    for i in range(0,152,4):
        for k,col in [(24,1),(23,3),(22,2),(18,3),(10,2),(9,5),(8,1),(5,3),(3,2),(1,4),(0,1)]:
            q.line(colors[col],p(i,k*-1.),p(i+4,k*-1.),w=2 if k in [3,5,8,18] else 1)
        if i%16==0:
            q.line(colors[0],p(i,-24),p(i,-1))
            q.line(colors[5],p(i+1,-22),p(i+1,-4))
            q.line(colors[6],p(i,-1),p(i+6,-1))
        if i%24==4:
            a,b=p(i,-14.)
            q.diamond(a,b,3,4,MAUVE[3],BRASS[4])
            q.diamond(a,b,1,2,MAUVE[5])
    for n in range(40):
        i=r.randrange(7,120)
        a,b=p(i,-r.randrange(3,25))
        h=int(r.randrange(21,83)*(.52+.3*sin(n)))
        liana(q,r,a,b,h,n%5==1)
    for i in range(15,77,21):
        a,b=p(i,1)
        for k in range(1,10-i//14):
            q.disc(BRASS[3],(a,b+k*4),k%2,3)
            q.dot(BRASS[5],a+(k%2),b+k*4)
        b+=4*(11-i//14)
        q.diamond(a,b,3,6,OBSIDIAN[2],BRASS[4])
        q.diamond(a,b,1,3,BRASS[6])
        q.shine((a,b),BRASS[5],6,.36)
        q.dot(BRASS[7],a,b-1)
    for a,b,w in [(0,0,9),(0,-5,13),(0,-15,8)]:
        ledge(q,x+a,top+b,w,6,side)


def stones(q,r):
    # Change row and tile size with depth. Shallow cracks, worn edges
    # and touches of reflected glass break up the rhythm of the tiles.
    for j in range(19):
        y=271+10*j+j*j*.24
        l=19+j
        for i in range(-13,10):
            x0=77+i*l+(j%2)*l*.52
            x1=x0+l
            if x1>195+(y-290)*1.13 or x1< -10 and y>331:continue
            if j<2 and x1>147+(j*24):continue
            dx=r.randrange(-2,3)
            c=r.choice([1,1,1,2,2,3])
            q.shape(STONE[c],(x0,y),(x1-1,y),(x1+2,y+l*.43),(x0-4,y+l*.43))
            q.line(STONE[c+1],(x0-2,y+l*.41),(x0,y),(x1-2+dx,y))
            if r.random()<.68:
                q.line(STONE[c+2],(x0+l*r.uniform(.09,.89),y),(x1-3,y))
            q.line(STONE[0],(x0-2,y+l*.4),(x1+3,y+l*.4))
            for n in range(r.randrange(4,17)):
                x=x0+r.randrange(l)
                v=y+r.randrange(2,int(l*.43))
                q.line(STONE[c-1 if r.random()<.53 else c+1],(x,v),(x+r.randrange(1,5),v))
            if r.random()<.34:
                x=x0+r.randrange(3,l-4)
                for k in range(r.randrange(2,5)):
                    dx=r.randint(-4,3)
                    q.line(STONE[0],(x+1,y+k*2),(x+dx+1,y+k*2+2))
                    q.dot(STONE[c+1],x,y+k*2+1)
                    x+=dx
    for j in range(57):
        x=r.randrange(124,218)
        y=r.randrange(288,341)
        q.line(['132742','103858','14425f'][int(x>=150)+int(x>=190)],(x,y),(x+r.randrange(1,7),y))
    for i in range(12):
        x=164+i*6
        y=284+i*3
        q.line(STONE[1],(x,y+1),(x+6,y+4),w=4)
        q.line(STONE[4],(x-1,y),(x+4,y+2))
        if i%2==0:q.dot(STONE[6],x,y)
        if i%3==0:
            q.shape(STONE[1],(x,y),(x+4,y+3),(x+5,y+12),(x+1,y+9))
    # Contact in the cool paving light, long shadows angled away from
    # the Spire and darker, sharper stones immediately below the boots.
    for x,y in [(76,321),(159,302)]:
        q.shape(NIGHT,(x-15,y-4),(x+13,y-1),(x-64,y+22),(x-81,y+12))
        q.disc('060411',(x,y-1),22,4,fill=True)
        q.line(STONE[4],(x-21,y+3),(x+2,y+3))
        q.line(STONE[5],(x+10,y+2),(x+18,y+2))



def balcony():
    q=Ink()
    r=Random(20471)
    # A fragment of the nearby broken terrace, pointing to the Spire.
    q.shape(NIGHT,(-256,258),(-60,233),(26,244),(55,270),
            (169,285),(219,306),(249,329),(260,380),(385,490),(-256,553))
    stones(q,r)
    # Eastern ruin with two flanking buttresses to meet a gilded arch.
    for x,w,y,z in [(747,42,339,428),(704,24,363,431),(662,27,321,428),(620,14,310,175)]:
        pier(q,x,y,w,z,-1)
    q.shape(NIGHT,(616,321),(665,254),(880,169),(892,535),(273,511),(334,411))
    for x,y,z in [(642,265,14),(714,235,21),(762,192,42)]:
        ledge(q,x,y,z*1.6,14,-1)
    pier(q,-49,274,31,469,1)
    pier(q,3,267,14,194,1)
    pier(q,42,271,14,43,1)
    q.shape(STONE[1],(32,228),(43,206),(52,232),(46,238))
    q.diamond(42,220,4,10,MAUVE[4],MAUVE[7])
    q.shine((42,220),MAUVE[4],18,.74)
    q.star((42,220),2)
    frame(q,r,4,71,1)
    frame(q,r,622,132,-1)
    pier(q,-49,274,31,469,1)
    pier(q,662,321,27,428,-1)
    # Broken stones, hanging roots and flowers continue into the
    # overscan for screens taller than the design frame.
    for i in range(9):
        x=252+i*11
        y=367+10*i
        q.shape(STONE[2],(x-15,y),(x+13,y),(x+16,y+14),(x+10,y+87),(x-26,y+43))
        q.line(STONE[4],(x-14,y),(x+10,y))
        q.line(STONE[3],(x+13,y+1),(x+14,y+9),(x+4,y+36))
        if i%2==0:liana(q,r,x+10,y+7,49,True)
    # The broken edge returns below the right arch. This is visible on
    # a tablet, where the composition exposes another sixty pixels.
    for j in range(7):
        a,b=512-j*16,398+j*19
        t=a+32
        q.shape(NIGHT,(a,b-11),(t,b-18),(t+139,b-30),(t+138,b+41),(a,b+43))
        for i in range(6):
            p=a+i*29
            q.shape(STONE[r.randrange(1,4)],(p,b-9),(p+28,b-12),(p+30,b),(p-4,b+3))
            q.line(STONE[4],(p-5,b+3),(p+24,b+1))
            q.line(STONE[3],(p,b+6),(p+17,b+5))
            q.line(STONE[2],(p,b+7),(p,b+18))
            if i==0:
                q.line(STONE[5],(p,b-10),(p-2,b))
                q.line(STONE[5],(p-4,b+3),(p+4,b+2))
                liana(q,r,p+4,b,34,False)
        if j==0:
            shard(q,a+43,b-3,9,38,7,MAUVE)
            shard(q,a+40,b-6,6,26,-8,MAUVE)
    for x,y,w in [(81,405,85),(218,423,34),(646,406,63),(545,398,39),(167,452,70)]:
        meadow(q,x,y,w,r.randint(34,53),r,JADE if x<288 else MAUVE)
    for x,y,h in [(702,72,132),(680,184,81),(646,116,79),(-49,-21,92),(-14,28,83)]:
        for i in range(7):
            liana(q,r,x+r.randint(-15,18),y+r.randint(-18,10),r.randint(16,h),i%4==0)
    for x,y,w in [(249,357,16),(256,359,9),(207,325,24),(39,251,28),(45,312,51),
                  (625,300,49),(712,255,41),(771,244,56),(555,346,26)]:
        meadow(q,x,y,w,r.randint(10,31),r,back=True)
    for x,y,w,h,dx,c in [
        (210,325,4,18,4,JADE),(206,319,7,36,-8,JADE),(224,329,6,34,8,JADE),
        (619,311,14,63,7,MAUVE),(599,310,10,46,-7,MAUVE),(587,307,5,25,-11,MAUVE),
        (34,278,10,40,-4,MAUVE),(42,279,7,27,7,MAUVE),(60,287,8,23,9,MAUVE),
        (-61,255,8,31,-7,JADE),(-41,255,12,44,3,JADE)]:
        shard(q,x,y,w,h,dx,c)
    for x,y,w,h,dx in [(-23,312,31,68,14),(17,314,26,47,-2),(47,316,12,25,-11),
                       (573,333,12,26,-3),(630,337,17,26,7),(601,353,26,42,-5),
                       (646,353,36,68,6),(698,324,13,51,-9),(555,341,9,19,3)]:
        shroom(q,x,y,w,h,dx)
    for x,y,w,h,pal in [(11,301,39,13,BRASS),(54,321,32,31,MAUVE),(45,358,67,22,LEAF),
                        (211,340,38,12,JADE),(595,349,52,14,MAUVE),(614,320,43,12,JADE),
                        (728,334,75,31,MAUVE),(783,291,49,26,JADE)]:
        meadow(q,x,y,w,h,r,pal)
    # A pair of lost paving stones and a chain dangling over the abyss.
    for i in range(21):
        x=253+3*sin(i*.36)
        y=344+i*6
        q.disc(BRASS[2],(x,y),1+i%2,4)
        q.line(BRASS[4],(x-2,y-2),(x-2,y))
    q.shine((33,272),'ff735e',49,.17)
    q.shine((642,317),'fe5f74',67,.12)
    q.shine((209,301),'14aecc',29,.43)
    return q


def procession():
    # A distant school crosses behind the rose window. Paint a small
    # cover-size strip so the opening never depends on the gameplay atlas.
    from tide import Animal,FRAMES
    img=Image.new("RGBA",(78*8,67*5))
    for j in range(FRAMES):
        m=Animal(j/FRAMES)
        raw=m.paint()
        ray=raw.resize((76,65),Image.Resampling.LANCZOS)
        img.alpha_composite(ray,(1+(j%8)*78,1+(j//8)*67))
    img.save(ART/'procession.png')


if __name__=="__main__":
    shadow().save("drape")
    balcony().save("balcony")
    procession()
