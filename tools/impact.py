"""Flecks shed on contact. The long axis of a catch follows blade travel."""
from PIL import Image,ImageDraw
from math import cos,sin,pi
from random import Random

# Tooth crystal, embers, green wood, orchid shell, forged copper,
# a teal pinion, obsidian, moon chitin and blued plate.
MATERIAL=[
    ("180f29","4b237b","9650db","e383fb","ffd7fe"),
    ("2a1120","772532","c54121","ff9e26","fff39a"),
    ("190e19","5c3025","ba6b3b","f99c59","ffde85"),
    ("1d1136","582362","aa4591","ff83cb","fffacf"),
    ("210d20","75382a","c87538","ffb756","fff6b8"),
    ("0b202e","14515d","118792","71e8c5","e1ffe4"),
    ("140d2d","342550","60448d","df9e73","fffac3"),
    ("1b1436","284679","556cca","9bf1f6","fff6ff"),
    ("101122","25314c","53617d","a6bfe6","fff5cb"),
    ("0b1223","153759","0a7f9d","7bf8ff","fffebf")]
LIME=("16131e","344326","607f2b","9dbc37","f1ff9f")


def flake(i,j):
    im=Image.new("RGBA",(22,18))
    d=ImageDraw.Draw(im)
    colors=['#'+v for v in (LIME if i==2 and j==1 else MATERIAL[i])]
    def line(k,*pts):d.line(pts,colors[k])
    def poly(k,*pts):d.polygon(pts,colors[k])
    if i==9:
        # Lodestar point, crescent of brass rim, flake of dark glass.
        if j==0:
            poly(0,(1,4),(20,2),(15,13),(10,15))
            poly(2,(3,5),(18,3),(10,14))
            poly(3,(10,13),(18,4),(14,12))
            line(4,(3,5),(18,3),(12,10))
            line(1,(6,6),(15,4),(8,9))
        elif j==1:
            poly(0,(1,8),(10,2),(20,3),(18,9),(12,9),(8,14),(4,15))
            poly(2,(2,9),(10,3),(19,4),(13,8),(6,13))
            line(1,(9,10),(12,7),(18,8))
            d.line([(3,9),(11,4),(18,4)],'#a86b40',3)
            d.line([(4,8),(10,4),(19,4)],'#fbe5ae')
            line(4,(9,4),(13,4))
        else:
            poly(0,(1,5),(17,4),(20,14),(6,12))
            poly(1,(3,6),(16,5),(19,13),(7,11))
            poly(2,(3,6),(14,5),(8,8))
            line(3,(3,6),(16,5),(19,13))
            line(4,(15,5),(17,8))
    elif i==5 or (j==1 and i in (2,3,7)):
        # Curled pinion with the vane folded back along a pale shaft.
        poly(0,(1,15),(4,7),(9,4),(20,2),(16,8),(13,9),(15,9),(10,13),(6,13))
        poly(1,(3,13),(5,8),(9,5),(18,3),(13,8),(8,12))
        poly(2,(4,9),(10,5),(17,4),(5,12))
        line(3,(4,11),(9,6),(15,4))
        line(3,(2,14),(7,10),(18,4))
        line(4,(7,10),(10,9))
        if i==5:
            for x in range(3):line(2,(5+x*3,11-x*2),(7+x*3,12-x*2))
    elif i in (4,6,8) and j==0:
        poly(0,(6,3),(14,2),(18,7),(17,13),(11,16),(5,14),(3,9))
        poly(1,(6,4),(14,3),(17,8),(16,12),(11,14),(5,12),(4,8))
        poly(2,(6,4),(14,3),(15,7),(10,12),(5,9))
        line(3,(5,8),(7,4),(13,3))
        line(3,(16,8),(12,12),(8,11))
        line(4,(6,7),(9,5),(13,5))
        line(0,(8,8),(12,6),(13,8),(9,10),(8,8))
    elif j==2:
        poly(0,(1,6),(8,5),(19,8),(21,13),(12,11),(10,12),(5,8))
        poly(2,(3,6),(8,6),(18,9),(19,11),(11,9),(10,10))
        line(4,(3,6),(9,6),(16,8))
        line(1,(6,7),(16,10))
    else:
        poly(0,(0,11),(6,7),(20,3),(13,13),(6,14))
        poly(1,(2,11),(8,8),(19,4),(12,12),(7,13))
        poly(3,(2,11),(6,8),(18,5),(9,10))
        poly(2,(6,12),(17,6),(11,11))
        line(4,(6,8),(14,6))
    return im


def catch(n):
    warm=["ff4724","ff912c","ffcb67","ffffc8","ffffff"]
    arc=["7436ff","026bfb","1ddfff","a3ffff","ffffff"]
    halo=["961376","f16589","f7bd4c","ffee82","ffffff"]
    hues=[warm,arc,halo][n]
    im=Image.new("RGBA",(234,162))
    d=ImageDraw.Draw(im)
    rng=Random(72+n*441)
    F=rng.uniform
    def c(k,v=255):return tuple(bytes.fromhex(hues[k]))+(round(v),)
    def p(a,r):return round(117+cos(a)*r),round(81+sin(a)*r*.78)
    # A true contact opens in the direction of travel. Bits carried
    # backwards are shorter and darker than those escaping to either side.
    for j in range(32):
        bearing=F(-1.5,1.5) if j%3!=1 else F(-pi,pi)
        length=F(24,92) if cos(bearing)>.0 else F(17,36)
        width=F(.022,.082)
        a=F(1,7)
        b=F(.21,.6)
        d.polygon([p(bearing,a),p(bearing-width,b*length),p(bearing,length),
                   p(bearing+width*.91,.42*length)],c(rng.choice([0,1,1]),F(137,231)))
        d.line([p(bearing,a),p(bearing,length*.77)],c(3,F(178,255)),rng.choice([1,1,2]))
        if j%3==0:
            d.line([p(bearing,length+3),p(bearing,length+F(5.5,11))],c(2,212),2)
    for k in range(12):
        bearing=k*pi/6+F(-.086,.086)
        length=F(38,69) if k%3==0 else F(18,30)
        if k==0:length=106
        if k==6:length=68
        d.polygon([p(bearing-.6,4),p(bearing-.18,17),p(bearing,length),p(bearing+.121,21),
                   p(bearing+.51,7)],c(3))
        d.polygon([p(bearing-.6,6),p(bearing-.112,16),p(bearing,length*.86),p(bearing+.39,9)],c(4))
    d.ellipse((106,73,125,89),c(4))
    return im


def paint(sprites):
    for i in range(len(MATERIAL)):
        for j in range(3):
            sprites['fleck%d_%d'%(i,j)]=flake(i,j)
    for n in range(3):
        sprites['catch'+str(n)]=catch(n)
