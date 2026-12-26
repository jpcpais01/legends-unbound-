"""Foundries of the Spire. Columns share the same octagonal heel and
load-bearing width, but the courts kept very different parts of the old sky.
"""
from math import cos,sin,pi,tau
import scenery as s
from scenery import shift,mix,pt,line,poly,gem,oval,dot,ink,tube,disc,ivy,sprout,block,glow
from sanctum import BRASS, BRONZE, IRON, MARBLE, SEA, STORM, SUN, GLASS

GOLD=['0d0a18','281d24','4a2d28','825035','ac7241','ddb063','f8d889','ffecc3']
IRONWOOD=['0b0c1a','181829','242432','383747','605869','84777f','a79a94','dbccc3']
MOON=['0c101b','101526','22243d','363b53','58577d','7870a3','b699db','ffe2b7']


def ring(x,y,r,depth,k,paint=IRONWOOD,lit=1.):
    """Octagonal rim with a clipped top bevel on each edge."""
    def point(j,dr=0,dy=0):
        a=pi*(j-.5)/4.
        return x+(r+dr)*cos(a),y+(r+dr)*.414*sin(a)+dy
    for j in range(0,5):
        d=[1,2,4,3,2][j]
        face=shift(paint[d],(-8 if k else 0)+lit*3.)
        a,b=point(j),point(j+1)
        poly([a,b,point(j+1,0,depth),point(j,0,depth)],face,paint[0])
        if depth>3:
            line([point(j,-.55,depth-2),point(j+1,-.55,depth-2)],paint[max(1,d-1)])
            line([point(j,.22,1),point(j+1,.22,1)],paint[min(7,d+1)])
    top=[point(j) for j in range(8)]
    poly(top,paint[3+k],paint[1])
    for i in range(1,5):
        line([point(i),point(i+1)],paint[[4,4,5,6,3][i]])
        if i%2==1:dot(*point(i),paint[7])
    if r>13:
        poly([point(j,-2) for j in range(8)],paint[3],None)


def shaft(x,y,w,h,paint,metal,inset,lit=False):
    """Recessed tracery, broken lead and a fine edge facing the sky."""
    def p(i,u,z,offset=0):
        a=(i-.5)*pi/4.
        return x+cos(a)*(w+offset),y+sin(a)*(w+offset)*.414-z+u
    for i in range(5):
        gain=[.26,.68,1.,.79,.44][i]
        a=p(i,0,0)
        b=p(i+1,0,0)
        poly([a,b,p(i+1,0,h),p(i,0,h)],paint[round(gain*4)],ink)
        def pl(u,v):
            l,r=p(i,0,h*v),p(i+1,0,h*v)
            return s.morph(l,r,u)
        if i in (0,4):continue
        for pad,k in ((.09,2),(.16,4),(.205,1)):
            poly([pl(pad,.15),pl(.5,.05),pl(1-pad,.15),pl(1-pad,.8),
                  pl(.5,.976),pl(pad,.8)],paint[k],paint[0] if k==2 else None)
        line([pl(.12,.2),pl(.12,.82),pl(.48,.939)],metal[4 if i==1 else 5])
        line([pl(.87,.75),pl(.87,.17),pl(.51,.08)],metal[3])
        # Veins of coloured ingot stop a little short of the base.
        a,b=pl(.5,.17),pl(.5,.79)
        line([a,b],inset[2],max(1,round(w*.15)))
        line([pl(.48,.28),pl(.48,.759)],inset[5 if lit else 3])
        for t in [.235,.385,.524,.696]:
            dot(*pl(.55,t),inset[4])
        if w>=18:
            for t in [.16,.79]:
                cx,cy=pl(.5,t)
                gem(cx,cy,w*.15,4,metal[4],metal[1])
                dot(cx-.4,cy-1,metal[6])
        if h>60:
            r=pl(.5,.537)
            for k,c in enumerate([metal[4],metal[0],inset[2],inset[6] if lit else inset[4]]):
                gem(*r,max(1.,.265*w-1.6*k),10.-2.*k,c,None)
            for n in range(4):
                z=s.R.uniform(.23,.76)
                u=s.R.choice((.06,.87,.94))
                line([pl(u,z),pl(u,z+.026)],s.R.choice((paint[1],paint[4],paint[5])))
    for i in [1,2,3,4]:
        for dx,k in [(0,1),(-1,4 if i!=1 else 5)]:
            line([(u+dx,v) for u,v in (p(i,0,.8),p(i,0,h))],paint[k])
        if w>16:
            for u in [4,7,h-8,h-12]:
                dot(*p(i,0,u),metal[5])


def clasp(x,y,r,h,stone,trim=GOLD):
    """A faceted teardrop and its folded-metal setting."""
    gem(x,y,r+2,h+3,trim[3],ink)
    gem(x,y-1,r+.69,h+.69,trim[6],None)
    gem(x,y,r,h,stone[1],trim[1])
    for i in range(4):
        corners=[(x-r+1,y),(x,y-h+1),(x+r-1,y),(x,y+h-1)]
        poly([corners[i],corners[(i+1)%4],(x-r*.18,y+h*.16)],stone[[5,4,3,4][i]],None)
    gem(x-1,y,r*.4,h*.58,stone[6],None)
    line([(x-r*.46,y),(x-.92,y-h*.51),(x+r*.41,y)],stone[7])
    dot(x-.68,y-h*.36,'fffbd9')


def bracket(x,y,scale,sign,hot=False):
    """A folded acanthus support. The outer two leaves catch firelight."""
    def p(u,v):return x+u*scale*sign,y+v*scale
    metal=BRASS if hot else BRONZE
    poly([p(0,0),p(4,4),p(20,-4),p(21,-15),p(26,-29),p(15,-26),
          p(6,-14),p(-1,-9),p(-5,-1)],metal[2],ink,2)
    poly([p(3,0),p(15,-7),p(23,-27),p(14,-22),p(4,-11)],metal[4],None)
    line([p(2,-3),p(10,-10),p(15,-21),p(24,-28)],metal[5],2)
    line([p(1,1),p(17,-4),p(20,-14),p(23,-20)],metal[1],2)
    line([p(5,-3),p(12,-10),p(17,-19)],metal[3])
    line([p(3,-7),p(5,-15),p(14,-26)],metal[1],3)
    line([p(4,-8),p(7,-14),p(14,-25)],metal[6])
    line([p(11,-4),p(17,-8),p(20,-16)],metal[6])
    line([p(11,-14),p(15,-20)],metal[7])
    dot(*p(14,-21),'ffefd8')


def brazier():
    s.start(116,142,'brazier')
    x=58
    for y,r,h,m in [(112,39,9,IRONWOOD),(108,39,5,IRONWOOD),(103,35,6,BRONZE),
                    (97,30,8,IRONWOOD),(96,31,4,BRONZE),(91,25,6,IRONWOOD)]:
        ring(x,y,r,h,0,m)
    shaft(x,95,21,34,IRONWOOD,BRONZE,SUN,True)
    for i in (-1,1):
        a=x+18*i
        line([(a,93),(a,65),(a+i*7,56)],IRONWOOD[0],6)
        line([(a-2,91),(a-2,71),(a-2+i*7,56)],GOLD[3],3)
        dot(a-2,89,GOLD[5])
        bracket(x+23*i,63,.97,i,True)
    for y,r,h,m in [(62,25,6,BRONZE),(57,29,6,IRONWOOD),(52,32,7,BRONZE),
                    (47,35,8,IRONWOOD),(43,38,5,BRASS)]:
        ring(x,y,r,h,0,m)
    # Bronze ribs cradle a bowl of red clinker, with gaps for air.
    for j in range(9):
        a=(j+.12)*pi/8.2
        u=x+35*cos(a)
        v=34+sin(a)*10.
        z=7.*cos(a)
        poly([(u-z,v+20),(u-z-4,v+12),(u-5,v-2),(u,v-4),
              (u+5,v-1),(u-z+4,v+12)],BRASS[3],BRASS[1])
        line([(u-2,v),(u-z-2,v+12),(u-z,v+16)],GOLD[6],2)
        line([(u,v+5),(u-z+1,v+11)],SUN[2],1)
        dot(u-z+1,v+15,BRONZE[4])
    for z,r,h,k in [(33,43,11,0),(32,43,11,5),(31,42,11,3),(30,40,9,6),(30,38,9,1)]:
        oval(x,z,r,GOLD[k],h)
    oval(x,31,35,'9a3626',7,GOLD[2])
    for j in range(50):
        u=s.R.uniform(-32.,32.)
        v=31+s.R.uniform(-4.,5.)*(1.-u*u/1270.)
        line([(58+u,v),(59+u,v+1)],s.R.choice(SUN[3:7]),2)
    for i in (-1,1):
        u=x+41*i
        poly([(u-i*3,45),(u+i*7,31),(u+i*6,19),(u,25),(u-i*4,34)],BRASS[3],ink)
        line([(u,39),(u+i*5,31),(u+i*6,21)],BRASS[6])
        gem(u-i,34,2,4,'ff9d33',GOLD[1])
        x0=x+i*26
        line([(x0,38),(x+i*23,48)],BRASS[0],3)
        line([(x0,38),(x+i*23,48)],GOLD[6])
    clasp(x,57,6,11,SUN)
    glow(x,34,32,'ff8c17',.45)
    glow(x,78,10,'ff7a0a',.19)
    for x,y in [(31,120),(27,123),(80,121),(93,117)]:
        sprout(x,y,.51)
    s.finish(2)


def lamp():
    s.start(72,134,'lamp')
    x=36
    for y,r,h,m in [(111,35,7,MARBLE),(108,34,4,MARBLE),(104,31,5,BRONZE),
                    (100,27,6,MARBLE),(97,23,5,BRONZE)]:
        ring(x,y,r,h,0,m)
    shaft(x,98,19,37,MARBLE,BRONZE,SEA,True)
    for y,r,h,m in [(65,23,6,BRONZE),(61,28,5,MARBLE),(58,29,4,BRONZE),(54,25,5,MARBLE)]:
        ring(x,y,r,h,0,m)
    # Brass cradle and a green glass votive. Internal facets are clear
    # at gameplay scale, even as the armature passes behind the gem.
    for i in [-1,1]:
        bracket(x+i*7,56,.92,i)
        line([(x+18*i,50),(x+i*26,35),(x+i*19,14)],BRONZE[1],6)
        line([(x+18*i,49),(x+i*25,34),(x+i*19,13)],BRONZE[5],2)
        line([(x+i*25,33),(x+i*20,22)],SEA[6])
        gem(x+i*19,14,4,8,GOLD[4],BRONZE[0])
        dot(x+i*19-1,12,BRONZE[7])
    glow(x,43,27,'06bea9',.23)
    clasp(x,32,15,28,SEA)
    for k in range(3):
        t=21+5*k
        line([(x-2,t),(x+1,t+3),(x+4,t-3)],SEA[4])
    gem(35,34,3,8,SEA[7],None)
    glow(35,33,13,'20ffe0',.29)
    for sign in (-1,1):
        line([(x,66),(x+12*sign,61),(x+19*sign,51)],BRONZE[0],3)
        line([(x,65),(x+12*sign,60),(x+19*sign,52)],BRONZE[5])
    clasp(x,80,5,9,SEA,BRONZE)
    ivy(49,62,20)
    for x,y in [(10,118),(45,124),(50,123),(49,101)]:sprout(x,y,.54)
    s.finish(2.5)


def podium(cx,height,paint,metal,inset):
    # Paired rings run around an actual octagon, with a matching
    # projection on top to give a perch to each of the instruments.
    foot=height-28
    z0=foot-26
    for dz,r,h,m in [(0,47,7,paint),(-4,48,5,paint),(-8,43,6,metal),(-13,40,6,paint),
                     (-19,37,8,paint),(-21,37,3,metal),(-26,31,6,paint)]:
        ring(cx,foot+dz,r,h,0,m)
    shaft(cx,z0,28,69,paint,metal,inset,True)
    y=z0-69
    for dy,r,depth,m in [(4,29,6,metal),(0,31,5,paint),(-6,35,7,metal),
                          (-12,38,7,paint),(-14,38,3,metal),(-19,34,6,paint)]:
        ring(cx,y+dy,r,depth,0,m)
    for sign in (-1,1):
        a=cx+sign*24
        poly([(a,y+2),(a+7*sign,y+14),(a,y+29),(a-5*sign,y+13)],metal[3],metal[0])
        line([(a-3,y+10),(a,y+22),(a+5,y+14)],metal[5])
        dot(a-1,y+13,metal[7])
        line([(a+4*sign,y+65),(a+4*sign,y+56),(a+sign*2,y+55)],paint[1],3)
        dot(a+4*sign,y+54,paint[6])
    clasp(cx,y+22,6,13,inset)
    return y-20


def trim(x,y):
    # Shading beneath the plinth is applied on the raised deck itself.
    # Only the leaves and clinging moss can cross that silhouette.
    for u,v in [(-40,-20),(-25,-14),(9,-8),(23,-11),(38,-17)]:
        sprout(x+u,y+v,s.R.uniform(.41,.78))
    for j in range(13):
        px=x+s.R.randint(-42,37)
        py=y-5.-.13*abs(px-x)+s.R.randint(-3,1)
        oval(px,py,2,s.R.choice(('181522','25232d','384131')),1)
        if j%3==0:dot(px-.2,py-1,'818278')


def glasshouse():
    """A rib vault still supporting a pane of the Orchid conservatory."""
    from sanctum import lancet
    x,h=67,269
    s.start(x*2,h,'glasshouse')
    y=podium(x,h,MOON,BRONZE,STORM)
    for i in [-1,1]:
        k=x+i*28
        lancet(k,y,65+(8 if i<0 else 0),6,MOON,tilt=-.2*i)
        line([(k,y-43),(k,y-83)],BRONZE[4],2)
        gem(k,y-80,4,10,BRONZE[6])
        gem(k,y-80,2,6,STORM[4],None)
    lancet(x,y+3,101,15,STORM)
    poly([(x-13,y-44),(x-4,y-56),(x+1,y-57),(x+13,y-45),(x+1,y-35)],STORM[3])
    for off in [3,-4]:
        line([(x-14,y-19+off),(x,y-50+off),(x+16,y-22+off)],STORM[0],2)
        dot(x+10,y-31+off,STORM[7])
    for i in [-1,1]:
        u=x+i*23
        bracket(u,y+4,.96,i)
        tube([(u+8*i,y+6),(u+31*i,y-48),(u-11*i,y-51),(u+i*13,y-71)],(3.2,.72))
        ivy(u+i*13,y-71,19)
        sprout(u+i*13,y-71,.77)
        for k in range(35):
            t=s.R.random()*tau
            f=s.R.uniform(.25,1.1)
            px=x+i*(30+16*cos(t)*f)
            py=y-44+9*sin(t)*f
            c=s.R.choice(['1d1936','342249','3b2b55','61427f','935bad'])
            oval(px,py,3.8,c,2.)
            line([(px-1,py-1),(px+1,py-1)],shift(c,36))
        for j in range(6):
            # Wisteria racemes with a pale lip on the windward side.
            u=x+i*(18+j*5.7)
            w=s.R.randint(9,24)
            for k in range(w):
                p=u+2.*sin(j+k*.235)
                z=y-41+k
                b=(1-k/w)*2.5
                oval(p,z,b,'34204b',1.8)
                if k%2==1:dot(p-b,z,s.R.choice(['ac73cb','7f4cb2','e9aeff']))
    ivy(x-29,y-4,38)
    ivy(x+23,y+17,27)
    clasp(x,y-38,5,10,STORM)
    glow(x,y-39,34,'ab44db',.25)
    trim(x,h)
    s.finish(2.4)


def stoker():
    """Steam regulators outside the Ember Choir. A large iron vent above
    the older stone fragments carries the same fluting as the cathedral."""
    x,h=69,243
    s.start(x*2,h,'stoker')
    y=podium(x,h,IRONWOOD,BRASS,SUN)
    for i in [-1,1]:
        k=x+i*23
        for n in range(2):
            stem=k+5*n*i
            top=y-59+13*n+7*i
            tube([(stem,y-1),(stem,top)],(11.-n,10.-n),GOLD)
            for z in [top+11,top+8,top,top-5]:
                oval(stem,z,12-n,GOLD[4],4,GOLD[1])
                oval(stem,z-2,12-n,GOLD[2],4,GOLD[5])
            oval(stem,top-5,8-n,SUN[2],2.7,GOLD[0])
            oval(stem,top-5,6-n,SUN[5],1.6)
            glow(stem,top-5,10,'ff4f0a',.67)
        s.pipe([(k,y+31),(k+36*i,y+19),(k+37*i,y-25),(k,y-22)],5.4)
        s.pipe([(x,y+39),(k+6*i,y+39),(k+25*i,y+72),(k+18*i,y+88),(x+25*i,y+104)],4.4,BRONZE)
        disc(x+29*i,y+99,7,.2,.77)
    for v in reversed(range(5)):
        h0=y-77+v*5
        r=[16,16,16,17,20][v]
        ring(x,h0,r,6,0,GOLD if v!=3 else IRON)
    shaft(x,y,18,57,IRONWOOD,GOLD,SUN,True)
    for v in [-12,-6,0,6,12]:
        top=y-53+abs(v)*.36
        line([(x+v,top),(x+v,y-17)],SUN[0],6)
        line([(x+v,top+1),(x+v,y-18)],SUN[3],4)
        line([(x+v,top+2),(x+v,y-20)],SUN[5],2)
    for j in range(8):
        u=(j+.5)*pi/8.
        dot(x+cos(u)*14,y-75+5*sin(u),GOLD[6])
    oval(x,y-78,12,GOLD[5],4,ink)
    oval(x,y-78,10,GOLD[1],3)
    oval(x,y-78,7,SUN[4],2)
    s.wheel(x,y+7,27,.09,.94)
    glow(x,y-34,35,'ff8f10',.38)
    glow(x,y+7,16,'ff9412',.46)
    for v in [6,14]:
        s.links((x+28,y+43),(x-32,y+14),v+9,14)
    trim(x,h)
    s.finish(3.1)


def meridian():
    """Armillary scale set over the twin bearings on the Crossing."""
    x,h=68,263
    s.start(x*2,h,'meridian')
    y=podium(x,h,MARBLE,BRONZE,SEA)
    o=y-56
    for i in [-1,1]:
        k=x+i*19
        bracket(k,y+2,1.44,i)
        tube([(k,y+4),(k+32*i,y-6),(k+34*i,y-32),(k+27*i,y-61)],(5,2),BRONZE)
        gem(k+27*i,y-61,4,8,GOLD[5])
        oval(k+27*i,y-61,1,SEA[6])
    ring(x,y-5,21,6,0,BRONZE)
    ring(x,y-9,15,5,0,MARBLE)
    oval(x,y-9,9,SEA[2],4,GOLD[4])
    line([(x-20,o+47),(x+18,o-45)],BRONZE[0],6)
    line([(x-20,o+47),(x+18,o-45)],BRONZE[5],2)
    gem(x+18,o-45,4,9,GOLD[4])
    def dial(radius,tilt,ratio,turn,fore=False,teeth=False):
        def p(a,r=radius):
            mx,my=r*cos(a),r*sin(a)*ratio
            return x+mx*cos(tilt)-my*sin(tilt),o+mx*sin(tilt)+my*cos(tilt)
        for k,r,w in [(0,radius,6),(4,radius,4),(1,radius+1,2),(6,radius-1,1)]:
            start=pi if not fore else 0
            points=[p(start+pi*i/64+turn,r) for i in range(65)]
            line(points,BRONZE[k],w)
        if teeth:
            for j in range(17):
                a=start+pi*j/16+turn
                line([p(a,radius-4),p(a,radius+2)],BRONZE[2],2)
                dot(*p(a,radius),GOLD[6 if j%4 else 7])
    levels=[(37,-.76,1.,.6),(37,-1.23,.38,.15),(37,.27,.39,.17)]
    for i,k in enumerate(levels):dial(*k,teeth=i==0)
    # Fluted moonstone, held in three different orbits.
    for i in range(8):
        t=i*pi/4.
        poly([(x+14*cos(t),o+14*sin(t)),(x+10*cos(t+pi/4.),o+10*sin(t+pi/4.)),(x,o)],SEA[3+i%3],SEA[2])
    oval(x,o,9,SEA[5],9,'0a3354')
    oval(x-2,o-2,6,SEA[6])
    oval(x-3,o-6,2,SEA[7])
    dot(x+6,o+4,'ecffff')
    for i,k in enumerate(levels):dial(*k,fore=True,teeth=i==0)
    for i in [-1,1]:
        disc(x+i*34,o+i*9,8,.29,.95,False)
        gem(x+i*34,o+i*9,3,5,SEA[6])
    glow(x,o,25,'40faff',.28)
    ivy(x-27,y,36)
    ivy(x+24,y+15,19)
    trim(x,h)
    s.finish(1.5)


def magistrate():
    """The king's herald. A winged stone falcon looking down the stair."""
    x,h=86,281
    s.start(x*2,h,'herald')
    y=podium(x,h,IRONWOOD,GOLD,GLASS)
    # Fan the outer pinions first, carving an angled, bevelled spine
    # down each one. The primaries taper past the crown of the stone bird.
    for sign in (-1,1):
        tilt=sign*.04
        def p(u,v):return x+sign*u,y-v+tilt*u
        def quill(points,tone,strong=False):
            r,t,tip,w,m=points
            ridge=s.morph(r,tip,.61)
            poly(points,IRONWOOD[tone],ink,2)
            poly([r,t,tip,ridge],IRONWOOD[tone+1],None)
            line([r,t,tip],BRONZE[6 if strong else 4])
            line([m,w],IRONWOOD[2])
            line([s.morph(r,tip,.31),ridge,s.morph(tip,w,.061)],IRONWOOD[5])
        for j in range(7):
            u,v=70-j*3.1,123-j*13.8
            i=24-j*.85
            f=j*4.
            quill([p(i,51-f),p(u-11,v*.66+16),p(u,v),p(u+2,v-14),p(u-11,v*.57)],2+j%2,j==0)
            if j>3:
                line([p(u*.53,36.-1.4*j),p(u*.87,v-6),p(u+1,v-8)],IRONWOOD[4])
                dot(*p(u-2,v-7),GOLD[5])
        for j in range(7):
            a=pi*.14+j*.137
            u,v=18+cos(a)*42,35+52*sin(a)
            quill([p(15,27+j),p(u-10,v),p(u,v+6),p(u-2,v-5),p(u-9,v-14)],3-j%2)
        for j in range(4):
            u,v=17+j*7.,66+j*7.9
            quill([p(u-4,v-23),p(u-8,v-14),p(u+2,v),p(u+3,v-11),p(u,v-14)],2)
        line([p(9,53),p(24,62),p(44,81),p(59,95)],ink,5)
        line([p(9,53),p(24,62),p(44,81),p(59,95)],GOLD[4],2)
        line([p(36,74),p(44,82),p(58,96)],GOLD[6])
        poly([p(2,0),p(7,31),p(21,3),p(23,-7),p(16,-8)],IRONWOOD[3])
    # Russet lining and the overlapping stone ruff of the breast.
    oval(x,y-40,25,IRONWOOD[2],41,ink,2)
    for k in range(5):
        for j in range(-2,3):
            px=x+j*(6.4+.98*k)
            py=y-16-k*10+abs(j)*(-6+k*.7)
            gem(px,py,7,10,IRONWOOD[3+int(j<0)],IRONWOOD[1])
            line([(px-5,py),(px,py+8),(px+3,py+3)],IRONWOOD[5])
            dot(px-4,py+1,BRONZE[6])
    for sign in [-1,1]:
        k=x+sign*16
        oval(k,y-2,9,IRONWOOD[4],6,ink)
        for j in [-1,0,1]:
            o=k+4*j
            line([(o-1,y-6),(o,y-1),(o+1,y+4)],ink,5)
            line([(o-1,y-6),(o,y-1),(o+1,y+4)],BRONZE[4],3)
            dot(o-1,y-2,BRONZE[6])
        a=sign
        pt0=[(x+20*a,y-68),(x+24*a,y-87),(x+12*a,y-82),
             (x+3*a,y-87),(x,y-57),(x+14*a,y-57)]
        poly(pt0,IRONWOOD[3],IRONWOOD[1],3)
        poly([pt0[0],pt0[1],pt0[2],pt0[4]],IRONWOOD[4],None)
        line([(x+17*a,y-72),(x+11*a,y-66),(x+a,y-68)],ink,6)
        line([(x+14*a,y-71),(x+8*a,y-68),(x+4*a,y-69)],GLASS[5],2)
        dot(x+8*a,y-68,GLASS[7])
        line([(x+a,y-73),(x+12*a,y-79),(x+23*a,y-86)],BRONZE[6])
        glow(x+9*a,y-68,6,'ef3550',.47)
    # Hooked bill, brow and gilt coronet, seen from above.
    poly([(x-8,y-62),(x,y-71),(x+8,y-62),(x+3,y-53),(x-2,y-46)],GOLD[3],ink,2)
    poly([(x-7,y-63),(x,y-70),(x,y-62),(x-2,y-50)],GOLD[5],None)
    line([(x-5,y-63),(x,y-68),(x-1,y-59)],GOLD[6])
    poly([(x+7,y-59),(x+3,y-53),(x-2,y-46),(x+9,y-53)],GOLD[2])
    line([(x-2,y-46),(x+2,y-52),(x+4,y-56)],GOLD[4])
    for i in [-1,0,1]:
        k=x+13*i
        gem(k,y-86,7,21 if i==0 else 13,GOLD[3])
        line([(k,y-95),(k-4,y-87),(k-1,y-82)],GOLD[6],2)
    clasp(x,y-85,5,11,GLASS)
    clasp(x,y-32,8,14,GLASS)
    for sign in (-1,1):
        line([(x+20*sign,y-49),(x+18*sign,y-40),(x+9*sign,y-32)],BRONZE[1],5)
        line([(x+20*sign,y-48),(x+17*sign,y-40),(x+9*sign,y-33)],BRONZE[5],2)
        for j in range(4):
            z=y-37+6*j
            px=x+sign*(18-.9*j)
            line([(px,z),(px-3*sign,z+2)],IRONWOOD[6])
    glow(x,y-32,14,'ea293b',.365)
    s.links((x-30,y-3),(x+29,y-4),31,21)
    ivy(x+25,y+5,35)
    trim(x,h)
    s.finish(2.2)


def columns():
    glasshouse()
    stoker()
    meridian()
    magistrate()


if __name__=="__main__":
    brazier()
    lamp()
    columns()
