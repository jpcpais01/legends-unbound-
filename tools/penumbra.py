"""Lay the Courier's actual bones over the floor before trimming the sprite.

A flat shear peels a boot's shadow away whenever that boot lands away from
the middle of the pose. Even a sword raised above the head should still have
a point on the correct side of the paving.
"""
from math import hypot, sin, cos
from PIL import Image,ImageDraw,ImageFilter

CENTER=192
STEP=3
CAST=(.48,.31)


class Shade:
    def __init__(self):
        self.pieces=[]

    def begin(self,c,s,elevation):
        self.c=c
        self.s=s
        self.e=elevation
        self.soles=[]
        self.im=Image.new("L",(CENTER*2,CENTER*2))
        self.pen=ImageDraw.Draw(self.im)

    def xy(self,p):
        f,r,h=p
        return (round(CENTER+self.c*f-self.s*r+h*CAST[0]),
                round(CENTER+(self.c*r+self.s*f)*self.e+h*CAST[1]))

    def circle(self,p,r,k=255):
        x,y=p
        self.pen.ellipse((x-r,y-r*.78,x+r,y+r*.78),k)

    def norm(self,p,q):
        x=q[0]-p[0]
        y=q[1]-p[1]
        l=max(hypot(x,y),.01)
        return x/l,y/l

    def taper(self,p,q,r,t):
        a,b=self.norm(p,q)
        def offset(p,k):return p[0]-b*k,p[1]+a*k
        self.pen.polygon([offset(p,-r),offset(q,-t),offset(q,t),offset(p,r)],255)

    def leg(self,hip,knee,foot,pitch):
        f,r,h=foot
        # Sole contact and lift for each boot are in the same frame as the shadow.
        sx,sy=self.xy((f+2,r,0))
        self.soles.extend((sx-CENTER,sy-CENTER,max(0,round(h))))
        a=self.xy(hip)
        b=self.xy(knee)
        c=self.xy((f,r,h+5))
        self.taper(a,b,8,6)
        self.taper(b,c,5,4)
        self.circle(b,6)
        toe=max(0.,-pitch*8.)+max(0.,h-pitch*7.)
        heel=self.xy((f-3,r,h+2+4*max(.0,pitch)))
        tip=self.xy((f+8*cos(pitch),r,toe+2))
        self.taper(heel,c,5,5)
        self.taper(c,tip,5,4)
        self.circle(heel,5)
        self.circle(tip,4)

    def arm(self,shoulder,elbow,hand):
        a,b,c=map(self.xy,(shoulder,elbow,hand))
        self.circle(a,9)
        self.taper(a,b,7,5)
        self.circle(b,5)
        self.taper(b,c,5,4)
        self.circle(c,5)

    def body(self,hips,neck,head,wind,beat,run):
        self.knot_height=head[2]-8.
        a,b,c=map(self.xy,(hips,neck,head))
        self.taper(a,b,11,14)
        self.circle(a,11)
        self.circle(b,13)
        self.circle(c,13)
        self.taper(b,c,10,12)
        f,r,h=head
        self.taper(c,self.xy((f-15,r,h+11)),11,1)
        f,r,h=hips
        for sign in (-1,1):
            start=self.xy((f,r+sign*7,h))
            end=self.xy((f-16-13*run-19*wind+2*sin(beat),r+sign*11,
                         h-21+6*run+10*wind+2*cos(beat)))
            self.taper(start,end,10,1)

    def blade(self,hand,tip):
        p,q=map(self.xy,(hand,tip))
        u,v=self.norm(p,q)
        self.taper(p,q,4,1.)
        self.taper((p[0]-u*12,p[1]-v*12),p,2,2)
        self.taper((p[0]+u*9+v*11,p[1]+v*9-u*11),(p[0]+u*9-v*11,p[1]+v*9+u*11),2,3)

    def crop(self):
        x,y,r,b=self.im.getbbox()
        assert min(x,y,CENTER*2-r,CENTER*2-b)>2
        x=(x//STEP-2)*STEP
        y=(y//STEP-2)*STEP
        w=(r-x)//STEP+3
        h=(b-y)//STEP+3
        part=self.im.crop((x,y,x+w*STEP,y+h*STEP)).resize((w,h),Image.Resampling.BOX)
        part=part.filter(ImageFilter.GaussianBlur(.48))
        self.pieces.append((part,[0,0,w,h,x-CENTER,y-CENTER,*self.soles]))

    def store(self,path):
        width=3072
        x=y=2
        high=0
        for part,at in sorted(self.pieces,key=lambda p:(-p[0].height,-p[0].width)):
            if x+part.width+2>width:
                y+=high+2
                high=0
                x=2
            at[0],at[1]=x,y
            x+=part.width+2
            high=max(high,part.height)
        assert y+high+2<=4096
        atlas=Image.new("L",(width,y+high+2))
        for part,at in self.pieces:
            atlas.paste(part,(at[0],at[1]))
        atlas.save(path,compress_level=8)
        return [v for _,v in self.pieces]
