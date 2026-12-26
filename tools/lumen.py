"""Lumen, the fox that sleeps under the lantern tree.

Draw all sixteen headings from the joints in the animal's local frame.
The ground projection, paw heights, nose, tip of the tail and spot behind
the ears are retained for shadows, small effects and the Courier's hand.
"""
import json
from math import sin, cos, pi, tau, atan2
from PIL import Image,ImageDraw
import atelier as A
from atelier import off, mid, line, dot, poly, trunk, organic, diamond, INK
from penumbra import Shade

STATES=[("idle",26),("trot",18),("bound",16),("sit",12),("listen",21),("nuzzle",19),
        ("sniff",15),("nest",14),("sleep",18)]
STRIDE=sum(n for _,n in STATES)

def p(colors):return [INK]+colors.split()
RED=p('361223 71212b ac3b1e e06622 ff9b34 ffce78 fff5c3')
RUST=p('301021 56152b 953021 b44117 dd7025 ffab4b ffe297')
BIB=p('492538 84433c b66d4e e2a674 ffdea1 fff5d0 ffffe6')
SOOT=p('1b1123 2c192b 482333 64333b 956262 c69f93 ffd6ac')
NIGHT=p('140f22 211639 2b2560 413883 62549f d592e4 ffdcf4')
LAPIS=p('101332 112352 20428a 2176c4 46d7fc 89fff9 fffeef')
PETAL=p('48182e 893546 bd4c4a f27e49 ffa585 ffd6a4 ffffd9')
BRASS=A.BRASS

def clip(t):return min(1.,max(0.,t))
def ease(t):return clip(t)**2*(3.-2.*clip(t))
def interp(a,b,t):return a+(b-a)*t
def between(a,b,u):return tuple(interp(a[i],b[i],u) for i in range(len(a)))
def add(a,b):return tuple(x+y for x,y in zip(a,b))
def kick(t,a,m,b):return ease((t-a)/(m-a))*(1.-ease((t-m)/(b-m)))


class Fox:
    def __init__(self,index,clip,t,shadow=None):
        self.F=F=A.Frame(index)
        self.t=t
        self.clip=clip
        self.shade=shadow
        if shadow:shadow.begin(F.c,F.s,A.FORESHORTEN)
        b=t*tau
        self.b=b
        self.gait=1 if clip=='trot' else 2 if clip=='bound' else 0
        self.sit=ease(t) if clip=='sit' else float(clip in ['listen','nuzzle','nest','sleep','curled'])
        self.nuzzle=sin(t*pi)**2 if clip=='nuzzle' else 0.
        self.doze=ease(t) if clip=='nest' else float(clip=='sleep')
        self.sniff=sin(pi*t)**2 if clip=='sniff' else 0.
        self.breath=.59*sin(b) if clip not in ('bound','trot','sit','nuzzle','sniff','nest') else 0.
        self.yaw=.0
        self.blink=0.
        self.roll=.0
        self.twitch=.0
        self.rise=.0
        self.dip=.0
        self.paws=[]
        self.top=(.0,.0)
        self.nose=(.0,.0)
        self.charm=(.0,.0)
        self.tip=(.0,.0)
        self.brow=(.0,.0)
        if clip in ('idle','listen'):
            self.twitch=kick(t,.19,.28,.36)*.76+kick(t,.74,.81,.9)
            self.blink=kick(t,.354,.417,.499)
            self.yaw=.26*sin(b)*sin(b+.7)*sin(b*.5)
            self.roll=.11*kick(t,.1,.28,.58)
        if clip=='sniff':
            self.yaw=.34*sin(b)*self.sniff
            self.blink=.79*self.sniff
        if clip in ('sleep','nest'):
            self.roll=.41*self.doze
            self.yaw=.24*self.doze
        if clip=='sleep':
            self.twitch=kick(t,.09,.19,.26)
        if clip=='curled':
            # A larger sleeping portrait in the gallery. Ears react
            # first, then a drowsy look up at the passing moths.
            wake=kick(t,.219,.46,.745)
            self.doze=1.-.19*wake
            self.blink=1.-wake+kick(t,.512,.539,.562)
            self.twitch=kick(t,.273,.307,.36)+kick(t,.73,.756,.822)
            self.yaw=.59-.27*wake+.077*sin(b)
            self.roll=.35-.17*wake
        if clip=='nuzzle':
            self.blink=ease(self.nuzzle*3.4)
            self.yaw=sin(b)*.14
            self.roll=.26*self.nuzzle
        if clip!='curled':self.blink=max(self.doze,self.blink)
        if self.gait==2:
            self.rise=3.3*cos(2*b-.7)+.63
            self.dip=3.9*sin(b-1.42)
        elif self.gait==1:
            self.rise=1.27*cos(2*b+.49)
            self.dip=1.1*sin(b-.83)
        life=self.breath
        self.shoulder=(11.-5*self.sit+7*self.doze,0,
                       24.+life+self.rise+self.dip+2.*self.sit-9*self.sniff-16*self.doze)
        self.hip=(-12.+4*self.sit,0,
                   25.+.39*life+self.rise-self.dip-15.*self.sit-2.*self.doze)
        self.head=add(self.shoulder,(8.-2.*self.sit+6.*self.sniff+2.*self.doze,0.,
             8.5+3.1*self.sit+.5*life-2.*self.nuzzle-10.*self.sniff-10.83*self.doze
             +self.rise*.14-self.gait*.87+.34*sin(b)*self.nuzzle))
        self.top=F(*self.head)

    def turn(self,angle,center,roll=0):
        c,s=cos(angle),sin(angle)
        self.G=lambda x,y,h:self.F(*add(center,(x*c-y*s,y*c+x*s,h+roll*y)))

    def ink(self,point,r):
        if self.shade:self.shade.circle(self.shade.xy(point),r)

    def wedge(self,a,b,r1,r2):
        if self.shade:
            self.shade.taper(self.shade.xy(a),self.shade.xy(b),r1,r2)

    def paw(self,front,s):
        f=1 if front else -1
        # A diagonal trot and a four-beat gallop with a collected flight
        # phase. During stance the paw goes backwards at the ground speed.
        t=self.t
        run=self.gait
        weight=self.sit
        sleep=self.doze
        root=self.shoulder if front else self.hip
        root=add(root,(0,s*5.45,0))
        reach=0.
        lift=0.
        if run:
            bias=(s<0)*(.5 if run==1 else .126)+(.0 if front else .5 if run==1 else .615)
            u=(t+bias)%1.
            stance=.505 if run==1 else .329
            stride=55. if run==1 else 94.
            if u<stance:reach=(.5*stance-u)*stride
            else:
                q=(u-stance)/(1.-stance)
                # The toe continues to point back for the first heel lift.
                reach=stride*stance*(ease(q)-.5)-sin(q*tau)*(3.1 if run==1 else 5.2)
                lift=(8.3 if run==1 else 13.)*sin(q*pi)**1.37
        lane=s*(5.3 if front else 6.4)
        openstep=(.0 if run else 3.75)*(1.-weight*.42)
        px=reach+(14.3-s*openstep if front else -12.+s*openstep)
        px+=(-3.7 if front else 10.)*weight
        px+=7.84*sleep if front else -1.6*sleep
        px+=self.sniff*(6. if front else -2.)
        py=lane*(1.+.21*self.sniff+.31*weight*(not front)+.1*abs(self.F.s))
        foot=(px,py,1.3+lift)
        ankle=(px-1.6-lift*.38,py,4.7+lift)
        bend=lift*(.38 if front else .28)
        if front:
            wrist=(interp(px,root[0],.72)+bend*.2-3.1,py,root[2]*.65+lift*.28-1.)
            knee=(interp(px,root[0],.24)+bend*.95,py,7.9+lift-root[2]*.04)
            if sleep:
                wrist=between(wrist,(4.,py,4.3),sleep)
                knee=between(knee,(14.,py,2.1),sleep)
        else:
            wrist=(root[0]+5.1+reach*.46+bend,py,root[2]*.57+lift*.51)
            knee=(px-4.9+max(.0,-reach)*.4-5.3*weight,py,9.3+lift*.91-4.9*weight)
            if self.gait==2:knee=(knee[0]-1.7,knee[1],knee[2])
        self.paws.append((*self.F(foot[0],foot[1],.0),lift))
        self.ink(root,5.9)
        self.wedge(root,wrist,5.2,3.)
        self.wedge(wrist,knee,3.8,2.3)
        self.wedge(knee,foot,1.9,1.9)
        self.ink(foot,2.8)
        return root,wrist,knee,ankle,foot

    def leg(self,joints,near,front):
        F=self.F
        hip,elbow,knee,ankle,foot=map(lambda p:F(*p),joints)
        mantle=RED if near else RUST
        sock=SOOT if near else NIGHT
        r=4.79 if front else 6.8
        root=mid(hip,elbow,.35)
        ankleback=off(ankle,-F.c*.8,-F.s*.43)
        heel=off(foot,-F.c*1.,-F.s*.59)
        toe=off(foot,F.c*3.,F.s*1.78)
        trunk(sock,(*knee,2.52),(*ankleback,1.83),(*heel,1.94))
        dot(sock[2],foot,2.84,1.85,INK)
        dot(sock[2],toe,2.21,1.57,INK)
        line(sock[4 if near else 3],off(foot,-1,-1),off(toe,-.5,-1))
        if near:dot(BIB[5],off(toe,-1,-1))
        trunk(SOOT,(*elbow,3.66),(*mid(elbow,knee,.69),2.44),(*knee,2.48))
        trunk(mantle,(*hip,r*.75),(*root,r),(*elbow,3.49),
            (*mid(elbow,knee,.39 if front else .57),1.69))
        if not front:
            organic(mantle,root,r,5.7,F.c*2.,0)
            line(mantle[4],off(root,-2.9,-1.7),off(root,-1.7,-3.3),off(root,.2,-3.9))
        elif near:
            line(BIB[2],off(root,0,-1),off(elbow,1,.4))
        if near:
            line(SOOT[4],off(mid(ankle,knee,.5),-1.,-.7),off(ankle,-1.,-.9))

    def tuft(self,theme,p,q,w):
        x,y=A.unit(p,q)
        o=(-y*w,x*w)
        j=off(p,*o)
        k=off(p,-o[0],-o[1])
        poly(theme[3],j,k,q)
        line(theme[5],j,mid(j,q,.67))
        line(theme[1],k,q)

    def back(self):
        F=self.F
        h=F(*self.hip)
        w=F(*self.shoulder)
        self.ink(self.hip,8.6)
        self.ink(self.shoulder,9.2)
        self.wedge(self.hip,self.shoulder,8.8,9.7)
        middle=mid(h,w,.53)
        up=off(middle,0,-.8-2.*self.sit)
        if self.gait==2:up=off(up,0,-1.7*cos(self.b))
        trunk(RED,(*h,9.7),(*up,9.35),(*w,10.52))
        organic(RED,h,9.71,9.25,1.,0)
        organic(RED,w,10.,10.4,-1.,0)
        # One unbroken dorsal line, with little flame-shaped streaks
        # finishing along the flanks rather than through the leg.
        near=F.near
        a=add(self.hip,(0,0,6.))
        c=add(self.shoulder,(1.,0,8.))
        x=F(*a)
        y=F(*c)
        rib=mid(h,w,.48)
        arc_a=off(h,-F.c*1.,-3.)
        arc_b=off(w,F.c*2.,-4.)
        poly(RED[4],arc_a,arc_b,off(w,0,1.9),off(rib,0,3.1),off(h,0,1.))
        if abs(F.c)>.31:
            ridge=[off(h,0,-6.8),off(up,0,-6.),off(w,0,-8.)]
            poly(RED[4],*ridge,off(w,0,1.),off(rib,0,2.),off(h,0,1.))
            line(RED[5],*ridge,w=2)
            line(RED[6],ridge[0],mid(ridge[0],ridge[1],.57))
            line(RUST[3],off(mid(h,up),0,3.1),off(mid(up,w),0,1.))
        else:
            line(RUST[3],x,mid(x,y,.51),y,w=3)
            line(RED[5],off(x,2.,-1),off(rib,2.,0),off(y,2.,0))
        for j in range(3):
            r=between(self.hip,self.shoulder,.3+j*.184)
            origin=F(*add(r,(0.,near*5.,5.)))
            end=F(*add(r,(-2.9,near*7.,1.4)))
            self.tuft(RUST,origin,end,1.42)
        dot(BIB[4],off(rib,-.5,-2.))
        dot(BIB[5],off(rib,1.,-3.1))
        dot(BIB[3],off(rib,3.1,-1.))
        if self.sit>.3:
            line(RED[5],off(h,-4,-1),off(middle,-2,-1),off(w,-4,-1))
        if F.s<-.67:
            # The ruff stands clear on either side of the spine.
            for side in (-1,1):
                for i in range(3):
                    at=F(*add(self.shoulder,(-2.-i*2.3,side*6.86,3.)))
                    self.tuft(RED,at,off(at,side*(4.1-.6*i),2.95+.4*i),2.4)


    def tail_path(self):
        F=self.F
        lift=self.breath
        brush=[]
        for j in range(19):
            u=j/18.
            k=self.b-u*2.7
            sit=self.sit
            # The base stays in the haunch. When the fox sits, it curls
            # the tip around its front paws and the plume settles last.
            reach=42.+1.1*cos(k)
            resting=1. if self.clip=='sit' else 0.
            gather=sit*ease(self.t*1.52-.5*u) if resting else sit
            angle=-u*(3.52+.42*self.doze)
            scroll=(sin(angle)*16.,(1.-cos(angle))*10.83,
                    2.8+3.5*sin(u*pi)+3.6*kick(u,.68,1.,1.16))
            wag=4.+5.7*sin(k+.37)
            spread=(16.+4.*sin(k) if not self.gait else 5.+4.4*cos(k))
            height=self.hip[2]-14.*sin(pi*u)*.73-.76*u
            height+=9.5*u**4+4.8*sin(k-.5)*u+lift*u
            if self.gait==2:
                height+=u*6.+8.*sin(self.b-u*3)*u
                spread*=.45
            elif self.gait==1:height+=u*4.
            if self.sniff:height+=u*6.*self.sniff
            dx,dy,z=between((-u*reach,(spread+wag)*u**1.8,height),scroll,gather)
            z+=gather*(1.-u)**2*(self.hip[2]-2.8)
            z+=6.*self.nuzzle*u**5+sit*(.83*lift+2.6*sin(k))*u**5
            z=max(z,3.8+3.8*sin(pi*u))
            dy+=gather*(self.doze*1.35+1.4*lift)*u
            dy+=(1.-gather)*(7.+abs(F.s)*5.)*abs(F.s)*sin(pi*u)
            dy+=gather*(1.-gather)*27.*u*u
            point=(self.hip[0]+dx,dy,z)
            r=2.3+6.78*sin(pi*u)**.83+sin(tau*2.5*u)*.51
            if j>15:r*=1.-.86*ease((j-15.)/3.)
            if j==18:r=.25
            brush.append((point,max(r,.25)))
            self.ink(point,r)
        self.tip=F(*brush[-1][0])
        return brush

    def tail(self,brush,back):
        F=self.F
        # Depth-sort in short pieces. The tip can curl all the way to
        # the near side without pulling the root out of the haunches.
        seq=[]
        for j,(pt,r) in enumerate(brush):
            if j==0:continue
            base,bw=brush[j-1]
            depth=F.depth(*between(pt,base,.5))
            seq.append((depth,j,F(*base),bw,F(*pt),r))
        seq.sort()
        # Do the outside seam first. Drawing a black contour on every
        # segment would leave little rings down the middle of the brush.
        shown=[item for item in seq if (item[0]<3.)==back]
        for depth,j,b,bw,c,cw in shown:
            m=mid(b,c,.55)
            r=max(bw,cw)
            dot(INK,m,r+.85,r*.9+.86)
        for depth,j,b,bw,c,cw in shown:
            tone=RUST if j<=3 else RED if j<10 else BIB if j<=12 else NIGHT
            if j>16:tone=LAPIS
            radius=max(cw,bw)
            middle=mid(b,c,.55)
            dot(tone[2],middle,radius-.27,max(.0,radius*.9-.19))
            dot(tone[3],off(middle,-.6,-.94),radius*.87,radius*.72)
            dot(tone[4],off(middle,-.49,-radius*.34),radius*.87,radius*.39)
            dot(tone[5],off(middle,-1.34,-radius*.62),radius*.55,radius*.17)
        for j in range(2,len(brush)-1):
            pt,r=brush[j]
            if (F.depth(*pt)<3.)!=back:continue
            a=F(*brush[j-1][0])
            c=F(*brush[j+1][0])
            px,py=A.unit(a,c)
            loc=F(*pt)
            tint=RUST if j<8 else RED if j<10 else BIB if j<=12 else NIGHT
            if j in [5,8,9,10,12,14]:
                for side in (-1,1):
                    q=off(loc,-side*py*r*.7,side*px*r*.66)
                    target=off(q,px*4.-side*py*2.42,py*4.+side*px*2.42)
                    self.tuft(tint,q,target,1.8)
            if j%2==1:
                line(tint[5],off(a,-.3,-r*.51),off(loc,-.6,-r*.56),off(c,1.,-r*.5))
                line(tint[2],off(a,.8,r*.32),off(loc,.8,r*.48),off(c,.3,r*.24))
            if j==14:
                star=off(loc,-.8,-1.)
                line(BIB[5],off(star,-2,0),off(star,2,0))
                line(BIB[6],off(star,0,-3),off(star,0,3))
                dot(LAPIS[7],star,1.)
                for x,y in [(-4,-2),(3,3),(4,-4),(-3,4),(1,-4)]:
                    dot(BIB[6],off(star,x,y))

    def ruff(self):
        F=self.F
        chest=F(*self.shoulder)
        chin=F(*add(self.head,(0,0,-2)))
        self.wedge(self.shoulder,self.head,9.,8.)
        self.ink(self.head,9.)
        trunk(RUST,(*chest,9.3),(*mid(chest,chin,.57),9.2),(*chin,8.5))
        thick=max(7.,8.8-self.sniff)
        if F.s>-.82:
            anchor=add(self.shoulder,(4.,.0,1.))
            p=lambda x,r,h:F(*add(anchor,(x,r,h)))
            organic(BIB,p(1.,0,0),thick,8.,-F.c*2.,0)
            for s in F.sides(-.29):
                for i in range(3):
                    self.tuft(BIB,p(.1,6.85*s,3-i*2),p(-4.-i,10.7*s,3.-i*4.6),2.65)
            self.tuft(BIB,p(1.1,0.,.0),p(.41,0.,-13.),4.)
        if F.s<-.17:
            organic(RED,F(*add(self.shoulder,(-1.,0,2.4))),10.2,8.,.0,0)
        # A slim sky-blue braid and tiny engraved bell just below the neck.
        neck=between(self.shoulder,self.head,.42)
        self.charm=F(*add(neck,(7.,0.,-5.8)))
        start=-atan2(F.s,F.c)
        collar=[]
        for j in range(17):
            theta=start+pi*j/16
            pos=F(*add(neck,(cos(theta)*8.2,sin(theta)*8.9,-2.8*cos(theta))))
            collar.append(pos)
        line(INK,*collar,w=4)
        line(LAPIS[4],*collar,w=2)
        line(LAPIS[6],*[off(q,0,-.8) for q in collar[:14]])
        if F.s>-.19:
            diamond(BRASS,self.charm,2.4,3.45)
            dot(BIB[7],off(self.charm,0.,-1.42))

    def face(self):
        F=self.F
        self.turn(self.yaw,self.head,self.roll)
        G=self.G
        c,s=cos(F.angle+self.yaw),sin(F.angle+self.yaw)
        front=1 if c>0 else -1
        sides=[-front,front]
        center=G(.0,0.,1.45)
        def ear(sign):
            p=lambda x,y,h:G(x,sign*y,h)
            curl=1.76*self.twitch*(1 if sign==-1 else .27)+3.1*self.doze
            base=p(-1.35,5.86,5.1)
            far=sign!=front
            lean=-(s*sign*.58+c*.86)
            b=off(base,2.11*c if far else -.47*c,0)
            top=12.-curl*.96-1.42*self.gait-2.6*self.nuzzle
            tip=off(b,lean*(4.56+curl)-2.*c*(not far),-top*(.8 if far and abs(c)>.88 else 1.))
            l=off(b,-4.68,.7)
            r=off(b,4.52,.94)
            lt=off(mid(l,tip,.45),-.62,-.8)
            rt=off(mid(r,tip,.45),.51,.1)
            poly(SOOT[1],l,lt,tip,rt,r,off(b,0,2.),edge=INK)
            if s>-.7:
                cavity=mid(b,tip,.71)
                left=off(b,-2.62,-.48)
                right=off(b,2.8,-.4)
                poly(PETAL[2],left,cavity,right,off(b,.8,1.))
                line(PETAL[4],left,mid(left,cavity,.73))
                line(RUST[4],l,lt,mid(lt,tip,.51))
                self.tuft(BIB,b,off(mid(b,tip,.52),-.31,.7),1.53)
                if far:dot(RED[6],lt)
            else:
                poly(RUST[3],l,mid(l,tip,.34),mid(r,tip,.48),r,off(b,0,2.8))
                dot(BIB[5],mid(b,tip,.51),1.64,1.24)
            line(INK,tip,mid(tip,rt,.87))
            line(SOOT[1],tip,mid(tip,l,.41))
            line(BIB[4],lt,mid(lt,tip,.59))
            dot(RED[6],off(lt,-.47,.1))
            self.wedge(add(self.head,(0.,sign*6.,1.)),add(self.head,(-5.,sign*10.,16.-curl)),4.6,.6)
        ear(sides[0])
        ear(sides[1])
        organic(RED,center,10.1,8.66,-c*.54,0)
        # White cheek tuffs beneath a red mask.
        for sign in sides:
            if c*sign+.57*s<-.88:continue
            p=lambda x,y,h:G(x,y*sign,h)
            self.tuft(BIB,p(1.,6.,-.73),p(-5.,11.1,-3.),3.8)
            self.tuft(BIB,p(.6,6.,-1.6),p(-2.,8.,-6.),2.74)
            self.tuft(RED,p(.7,6.,1.8),p(-3.,12.,.1),2.45)
        nose=G(13.,0.,-2.1+2.*self.nuzzle)
        self.nose=nose
        self.brow=G(1.,0.,9.)
        self.wedge(self.head,add(self.head,(13.,0.,-2.1)),6.,2.)
        if s>-.665:
            muzzle=G(7.,0.,-1.1)
            chin=off(nose,0,2.17)
            trunk(BIB,(*G(4,0,-1),5.4),(*off(muzzle,0,1.1),3.7),(*chin,1.4))
            line(BIB[6],off(muzzle,.35,1.2),off(chin,-.32,-1.2))
            base=G(1.9,0,3.9)
            poly(RED[4],G(4,-4.4,1.),base,G(4,4.4,1.),off(nose,.0,.45))
            line(RED[5],base,G(7,0,2.1),off(nose,-.35,-.3))
            if A.DENSITY>1:
                for i in range(3):
                    a=G(7.,4.,-1.-i*.76)
                    line(BIB[4],a,off(a,-4.+i,2.1*i-1.6))
                    dot(RUST[2],a)
            if s>=.1:
                dot(BIB[6],G(6,-2.,.0))
                dot(BIB[6],G(6,2.,.0))
            line(INK,off(chin,-c*3.2,.0),off(chin,-c*1.3,.24),off(nose,.0,.7))
            dot(SOOT[1],nose,1.85,1.35,INK)
            dot(SOOT[5],off(nose,-.57,-1.))
            for sign in sides:
                if c*sign*.85+.66*s<.05:continue
                q=G(5.,6.*sign,2.25)
                out=1 if q[0]>nose[0] else -1
                local=lambda x,y:off(q,x*out,y)
                line(BIB[5],local(-1.4,1.3),local(1.,1.8),local(4.5,.55))
                line(RUST[2],local(-1.6,-2.),local(.0,-3.3),local(3.,-4.1))
                if self.blink>.55:
                    line(INK,local(-1.6,-.7),local(.25,.33),local(2.4,-.78))
                else:
                    poly(INK,local(-2.2,-1.),local(3.1,-2.),local(1.5,.8),local(.2,1.98),local(-1.6,.8))
                    line(INK,local(-2.,-.8),local(3.,-2.))
                    dot(LAPIS[4],q,1.02,1.03)
                    dot(LAPIS[6],local(.26,.65))
                    dot(INK,local(.66,-.28))
                    dot(BIB[7],local(-.51,-.63))
                    if A.DENSITY>1:
                        dot(BIB[7],local(-.28,-.43))
                        dot(LAPIS[4],local(.78,.34))
                        dot(LAPIS[6],local(.43,.88))
                line(RED[6],local(-1.,-3.1),local(1.,-3.8))
            if s>.12:
                jewel=G(3,0,5.6)
                diamond(NIGHT,jewel,2.,2.8)
                dot(LAPIS[6],jewel)
        if s<-.39:
            back=G(-2.,0.,3.2)
            organic(RED,back,7.88,6.4,-.53*c,0)
            line(RED[5],off(back,-3.,-3.),off(back,.41,-4.),off(back,3.,-3.7))
            self.tuft(RUST,G(-4.,0.,3.),G(-8.,0.,.46),2.37)
        if s<.54:ear(front)

    def paint(self):
        A.img=Image.new("RGBA",(448,432))
        A.pen=ImageDraw.Draw(A.img)
        F=self.F
        front=[]
        behind=[]
        for fore in [False,True]:
            for side in F.order:
                joints=self.paw(fore,side)
                depth=F.depth(*joints[0])
                first=F.depth(*(self.shoulder if fore else self.hip))
                near=depth>first+.72 or (abs(F.c)<.35 and F.s*(1 if fore else -1)>0.)
                (front if near else behind).append((joints,near,fore))
        brush=self.tail_path()
        self.tail(brush,True)
        for limb in behind:self.leg(*limb)
        self.back()
        for limb in sorted(front,key=lambda a:F.depth(*a[0][-1])):self.leg(*limb)
        self.ruff()
        self.face()
        self.tail(brush,False)
        if self.shade:self.shade.crop()
        return A.img


def reset(index,mode,u,shadow=None):
    f=Fox(index,mode,u,shadow)
    picture=f.paint()
    return f,picture


def cushion():
    # A shallow velvet hassock with a double seam and a knotted cord.
    image=Image.new("RGBA",(168,80))
    d=ImageDraw.Draw(image)
    edge='#120d21'
    d.ellipse((6,34,161,66),'#0806198c')
    for y,ink in [(12,edge),(10,'#4e2837'),(8,'#281632'),
                  (4,'#42315d'),(2,'#24204c'),(0,'#5d4977')]:
        d.rounded_rectangle((7,13+y,160,52+y),radius=18,fill=ink,outline=edge)
    d.ellipse((5,11,163,61),'#281943',edge)
    for k in range(25):
        x=14+k*6
        y=int(50.+9.*sin(k*pi/24.))
        d.polygon([(x-2,y-9),(x+1,y-10),(x+3,y-1),(x+1,y+1)],'#342357')
        d.line((x,y-9,x+2,y-3,x+1,y),'#4a376c')
        d.point((x+1,y-4),'#765794')
    for y in range(7,-1,-1):
        col=['#836799','#342559','#473369','#33245d','#201446','#201034','#0c0819','#211024'][y]
        d.ellipse((8,9+y,159,47+y),col)
    d.ellipse((11,11,156,46),'#302050','#94667b')
    d.ellipse((13,13,154,44),'#261841','#5f3d71')
    d.ellipse((20,13,147,44),'#160f2f')
    for y,k in [(2,'#170d27'),(1,'#763b48'),(0,'#e1a468')]:
        d.arc((7,8+y,160,50+y),4,177,k,1)
    for j in range(33):
        a=.04+.971*j*pi/32.
        x=round(84+76*cos(a));y=round(29+21*sin(a))
        d.point((x,y),'#fff0bd')
        if j%8==0:
            end=y+(18 if j==0 or j==32 else 15)
            d.line((x,y,x,end),'#573042',3)
            d.line((x,y,x,end-3),'#e8a063')
            d.polygon([(x-4,end),(x+4,end),(x,end-11)],'#ad565e',edge)
            d.line((x,end-7,x-1,end-2),'#fbab68')
            d.ellipse((x-2,y+2,x+2,y+7),'#bd714f',edge)
            d.point((x-1,y+3),'#fffdb5')
    image.save(A.ART/'cushion.png')


def build():
    cushion()
    shade=Shade()
    atlas=A.Cabinet()
    data=[]
    for i in range(16):
        for state,n in STATES:
            for j in range(n):
                u=j/(n-1) if state in ("sit","nuzzle","sniff","nest") else j/n
                f,img=reset(i,state,u,shade)
                box=img.getbbox()
                x,y,r,b=box
                part=[0,0,r-x,b-y,x-A.ANCHOR[0],y-A.ANCHOR[1]]
                atlas.cels.append((img.crop(box),part))
                numbers=[round(k) for anchor in (f.tip,f.nose,f.brow,f.charm,*f.paws) for k in anchor]
                data.append(numbers)
    atlas.index={k:[sum(q[1] for q in STATES[:j]),n] for j,(k,n) in enumerate(STATES)}
    A.DENSITY=2
    snuggle=[]
    for j in range(44):
        f,img=reset(1,'curled',j/44.)
        box=img.getbbox()
        x,y,r,b=box
        pos=[0,0,r-x,b-y,x-A.ANCHOR[0],y-A.ANCHOR[1]]
        atlas.cels.append((img.crop(box),pos))
        snuggle.append(list(map(round,(f.tip[0]*2,f.tip[1]*2))))
    A.DENSITY=1
    atlas.publish('lumen',3632)
    shapes=shade.store(A.ART/'vulpine.png')
    path=A.ART/'lumen.json'
    meta=json.loads(path.read_text())
    meta['stride']=STRIDE
    meta['evening']=meta['cels'][len(data):]
    del meta['cels'][len(data):]
    for cel,where in zip(meta['evening'],snuggle,strict=True):cel.extend(where)
    for cel,body,shadow in zip(meta['cels'],data,shapes,strict=True):
        cel.extend(body+shadow)
    path.write_text(json.dumps(meta,separators=(',',':')))


if __name__=='__main__':build()
