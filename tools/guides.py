"""The three visitors to the hanging gardens.

Each upper and lower wing has its own sweep, pitch and folding hinge. Paint
directly into the projected facet. Thin leading edges survive the downstroke.
"""
from pathlib import Path
from math import sin,cos,tau,pi
from PIL import Image,ImageDraw
from atelier import palette
import pigment
import json

STEPS=16
HEADINGS=16
ART=Path(__file__).absolute().parents[1]/'art'
PERI=palette('271147 401a74 6137ac 886aff b094ff e1c7ff fff3ff')
GRAPE=palette('271031 611452 902d79 d64eae ff80db ffadf5 fff6fd')
DUSK=palette('18133b 23185b 324197 376ad9 5ee5fb bdf9ff f8fffc')
SOL=palette('391331 781c29 b3451b ed7221 ffad44 ffe575 fffbe1')
FLAME=palette('390d20 741727 b43130 e74633 ff7742 ffb365 ffeabd')
RIVER=palette('0c2637 0c4250 138081 18bdab 41e9c9 adf9df fbffe1')
TIDE=palette('0b2338 143960 186aba 4197ef 65dded bfefff f2ffff')
PAIRS=[(PERI,GRAPE,DUSK),(SOL,FLAME,SOL),(RIVER,TIDE,RIVER)]


def sprite(k,angle,phase):
    im=Image.new("RGBA",(120,120))
    d=ImageDraw.Draw(im)
    high,low,tail=PAIRS[k]
    c,s=cos(angle),sin(angle)
    flutter=phase+.13*cos(phase)
    # One short recovery and one broader downstroke with flex at the tips.
    stride=sin(flutter)
    sweep=.32*cos(flutter-.38)
    def p(x,y,z):
        return 60+round(x*c-y*s),60+round(.75*(x*s+y*c)-z*.685)
    def dot(at,r,hue,outline=None):
        x,y=at
        if r==0:d.point((x,y),'#'+hue)
        else:d.ellipse((x-r,y-r,x+r,y+r),'#'+hue,'#'+outline if outline else None)
    def line(color,*pts,w=1):
        d.line(pts,'#'+color,w,joint="curve")
    def fill(color,pts,edge=None):
        d.polygon(pts,'#'+color,'#'+edge if edge else None)
    def wing(j,top):
        tone=high if top else low
        lift=.312+.978*sin(flutter if top else flutter-.45)
        fold=.05+max(.0,stride)*.36+(0 if top else .29)
        def point(u,v):
            pitch=lift-.169*sin(flutter-1.6)*u/32.-.06*v/21.
            y=(1+u*cos(pitch))*j
            x=v+u*(sweep-fold)
            z=u*sin(pitch)+v*.144-1.
            return p(x,y,z)
        if top:
            form=[[(0,-5),(3,7),(9,17),(25,23),(34,22),(28,15),(35,18),(33,11),
                   (36,11),(30,6),(26,4),(27,1),(24,-3),(19,-5),(10,-7)],
                  [(0,-4),(2,9),(9,22),(14,26),(15,21),(24,26),(34,23),
                   (27,20),(35,14),(30,8),(32,5),(26,6),(22,-1),(16,-4)],
                  [(0,-3),(1,8),(7,15),(15,20),(26,21),(32,19),(38,12),(30,12),
                   (33,6),(29,6),(30,3),(20,-2),(14,-4)]][k]
            eye=(18,9)
            tip=(32,19)
        else:
            form=[[(0,1),(9,1),(22,-1),(24,-6),(20,-12),(16,-12),(15,-17),
                   (17,-23),(19,-30),(13,-26),(9,-19),(6,-13),(3,-12)],
                  [(0,2),(15,2),(29,-4),(32,-9),(24,-9),(20,-15),(24,-19),
                   (17,-18),(14,-20),(9,-19),(10,-25),(4,-16),(1,-12)],
                  [(1,3),(15,1),(21,-4),(22,-13),(19,-16),(17,-23),(23,-32),(15,-29),
                   (12,-22),(10,-13),(8,-12),(5,-28),(1,-22)]][k]
            eye=(13,-7)
            tip=(20,-7)
        pts=[point(x,y) for x,y in form]
        c0=-1 if lift<-.41 else 0
        fill(tone[3+c0],pts,tone[0])
        base=point(0,0)
        for i in range(1,len(pts)-1):
            u,v=form[i]
            w,z=form[i+1]
            color=4 if i%2 else 3
            fill(tone[color+c0],[base,point(u*.89,v*.89),point(w*.89,z*.89)])
            line(tone[2],base,point(u*.94,v*.94))
            if i>=3:
                line(tone[6+c0],point(u*.77,v*.77),point(w*.75,z*.75))
        line(tone[6+c0],*pts[1:5],w=2)
        line(tone[7],*pts[1:4])
        line(tone[5],point(1,1),point(tip[0]*.78,tip[1]*.77))
        dot(point(*eye),5 if top else 3,tone[1],tone[6])
        dot(point(*eye),3 if top else 2,tail[5])
        dot(point(*eye),1 if top else 0,'fcfcfa')
        for x,y in form[2+int(j>0)::3]:
            dot(point(x*.81,y*.86),1 if top else 0,'ffdf7b' if k==1 else 'efffff')
        line(tone[5],p(-3,j,0),point(5,4),point(9,8))
    # Antennae, the far pair and the near pair cross over independently.
    for sign in (-1,1):
        feeler=p(14,sign*8,6+sin(phase)*.7)
        line(high[6],p(4,0,1),p(10,sign*3,3),feeler)
        dot(feeler,1,high[7])
    order=(-1,1) if c>.0 else (1,-1)
    for sign in order:
        wing(sign,False)
        wing(sign,True)
    base=p(-13,0,0)
    head=p(8,0,3)
    line(high[0],base,head,w=6)
    line(high[5],base,head,w=3)
    for i in range(4):dot(p(-i*3,0,1.),1,high[7])
    dot(head,3.,high[1],low[0])
    x,y=head
    dot((x-1,y-1),1.,'ffffff')
    dot(p(1,0,4),3,tail[6],tail[2])
    dot(p(2,0,4),1.,'fffff4')
    x,y,r,b=im.getbbox()
    assert x>0 and y>0 and r<120 and b<120,(k,angle,phase,x,y,r,b)
    return im.crop((x,y,r,b)),[0,0,r-x,b-y,x-60,y-60]


def draw():
    cells=[sprite(k,tau*j/HEADINGS,tau*i/STEPS) for k in range(3)
           for j in range(HEADINGS) for i in range(STEPS)]
    width=2048
    packed=Image.new("RGBA",(width,2048))
    x=y=2
    h=0
    for im,info in sorted(cells,key=lambda cell:-cell[0].height):
        if im.width+x+2>=width:
            y+=h+2
            x=2
            h=0
        assert im.height+y+2<=packed.height
        info[0]=x
        info[1]=y
        packed.paste(im,(x,y))
        h=max(h,im.height)
        x+=im.width+2
    pigment.publish(packed.crop((0,0,width,y+h+2)),'guides')
    (ART/'guides.json').write_text(json.dumps([v for _,v in cells],separators=(',',':')))
    print("%d views, %d x %d"%(len(cells),width,y+h+2))


if __name__=="__main__":
    draw()
