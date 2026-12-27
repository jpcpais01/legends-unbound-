"""The Courier's reward mantles. New cloth on the same inked skeleton.

The dye table is arranged by contour, steel, brass, leather, cowl,
starfire, embroidery and deep shadow. Keep every shade distinct.
"""
from pathlib import Path
from math import cos, sin, tau, pi
from random import Random
from PIL import Image,ImageDraw
import numpy as np

ART=Path(__file__).resolve().parents[1]/'art'

LOOMS=[
    # Iona's Tidesilk. Blue-black leather, celadon thread and pale silk.
    """060b18 0c1524 112737 143e51 25656c 54918d 87b7af bbe5d2
       361923 66313f a8584e ec9768 ffd499 fff7ce
       344963 7798a6 bad9cf fffff3
       174650 155b6d 238e8e 4bad9a 7ee3ca b6ffe0 f1fff4
       32867e 31bdab 56fdd6 cbfff3 1c424b
       bd4749 ff7777 ffb774
       11202b 183846 226268 50a796""",
    # Stormwake. Ivory sails, indigo enamel and a line of electric blue.
    """040817 0c1226 162645 234379 3464a0 577db2 91bef5 c3e7ff
       301e20 5d3d36 986844 e4a246 ffd57a fff7cd
       394261 788eb8 c1d7f0 fffef2
       4b527a 667591 9ca9ba bed2db d7e9f0 e7f5ff fffcf3
       125ad2 159eff 62deff bcfaff 12346e
       244c90 338dfa 9fdcff
       131934 1b2857 304784 6876ce""",
    # The Lanternmoth. Deep plum and ruby under reflected gold.
    """0e0716 1d101c 35142a 581d30 892e3e b34c49 eb8665 ffbd8c
       301520 653036 a95541 ea9043 ffc66a fff0ae
       563249 975364 e8a78d ffffe2
       631839 901934 ba2745 e54d55 f58c5a ffd289 fff5be
       d0444e f69349 ffc750 ffeea1 752044
       9c2841 f3524f ffaf4e
       221325 411f37 663450 a45665""",
    # The First Dawn. Warm parchment over violet glass and fine gold.
    """080b16 171427 302436 554255 886063 ad8972 d8b898 f4e0bb
       2e1927 643538 a45a34 d7843d f2b960 ffe7a5
       67485a b8886d e9c599 fffde6
       78687a 947a6c d9b08a f0cca0 ffe2ae fff1cf fff7e2
       873e87 c56e91 ffa578 fff4ae 4c2744
       b64554 ff8d83 ffce6f
       241832 3e3155 735c78 b08392""",
    # White Crane. A chalk-white hood, jade lacquer and a vermilion knot.
    """080f1c 0d1925 132e39 204649 31625f 558b7d 8bb7a6 c2dac0
       451926 7b252a b84433 e9723f ffbd74 fff3ce
       355154 699893 bcd4c9 fffdee
       584961 757984 a7b6ac dbdaca f2ead9 fff5dd fffff6
       be2333 f44a37 ff8d51 fff3b0 782233
       b5303d f55838 ffc66c
       121728 1e3140 35615c 69a492"""
]

RIBBONS=[
    ['ff9362','44f5d4','139f9a','095966','133147','052437','0d1327'],
    ['ffdf94','cae8ff','869ed3','3d71d4','182f7e','192d52','0e1838'],
    ['ffef99','ffbe35','f6792e','df422d','86253a','511232','220c20'],
    ['fff2aa','ffdd91','ff9c6e','ee797c','ad4b78','663a66','322252'],
    ['ffc96c','fff1d2','c2ded2','449c90','22616d','18374b','101624']
]


def table(values):
    rows=[values]
    for raw in LOOMS:
        row=[(0,0,0,0)]+[(*bytes.fromhex(c),255) for c in raw.split()]
        assert len(row)==len(values)
        rows.append(row)
    from catchlight import STITCHES
    result=Image.new("RGBA",(len(STITCHES),len(rows)))
    result.putdata([row[ix] for row in rows for ix in STITCHES])
    return result


# The last row is reserved for the folded-letter apparition. It can
# share geometry and every chased surface, but never borrow the wearer's
# colours or show up as an equippable mantle.
UNSENT="""14081f 240e2f 38123e 591d46 8a244b bc3856 f5585c ffaa7b
          441128 822439 c1373d fa6b43 ffc96d fff1a6
          6b2544 fb5054 ff995c fffbba
          140e2a 201436 331844 472050 792c57 c93758 ff9578
          c02045 ff3d42 ff8153 ffffb1 8f2346
          9d2453 ff594f ffd584
          1a0d26 24122f 371943 582550"""


def pages(values):
    from catchlight import STITCHES
    base=table(values)
    result=Image.new("RGBA",(base.width,base.height+1))
    row=[(0,0,0,0)]+[(*bytes.fromhex(c),255) for c in UNSENT.split()]
    assert len(row)==len(values)
    result.putdata(list(base.getdata())+[row[ix] for ix in STITCHES])
    return result


def dye(values):
    atlas=pages(values)
    f=ART/'swatches.png'
    if not f.exists() or Image.open(f).tobytes()!=atlas.tobytes():
        atlas.save(f)


def crane(pen,x,y,scale):
    """Fold the two wings along different creases. The bill leads the procession."""
    def points(*pts):return [(x+round(u*scale),y+round(v*scale)) for u,v in pts]
    def pleat(color,*pts):
        poly=points(*pts)
        if scale>=.6:pen.line(poly+[poly[0]],'#193e43',width=3,joint='curve')
        pen.polygon(poly,'#'+color)
    pleat('86adae',(-4,-2),(-10,-16),(1,-7),(4,1))
    pleat('ede5c9',(-10,-16),(-2,-6),(-2,-2))
    pleat('fef3ce',(4,1),(24,-6),(7,5),(-1,5))
    pleat('69888f',(4,1),(24,-6),(9,2))
    pleat('fff8dc',(-3,4),(-15,-6),(-21,-3),(-16,-9),(-5,-4),(6,2))
    pleat('d3453a',(-21,-3),(-16,-9),(-13,-7),(-16,-6))
    pleat('a1c6c1',(-5,-2),(7,-11),(17,-15),(6,3),(-1,5))
    pleat('fffdf2',(-5,-2),(17,-15),(7,-4),(-1,3))
    pleat('fff5cc',(-7,-3),(-1,3),(10,2),(3,7),(-3,5))
    pen.line(points((-3,4),(3,6),(10,3)),'#d99653')
    pen.line(points((7,-3),(17,-15)),'#fae3aa')
    pen.point(points((-14,-7))[0],'#291d25')


def flight(pen,wide):
    # A red sun rises over bronze cloud scrolls. Leave the last selvedge dark.
    if wide:
        sizes=[(99,31,.87),(165,39,1.19),(241,24,.82)]
        x,y,r=173,30,17
        rows=[(65,307,47,5.2),(105,328,52,4.1),(26,254,12,5.)]
    else:
        sizes=[(46,13,.355),(79,20,.594),(111,12,.37)]
        x,y,r=83,15,9
        rows=[(26,144,24,2.4),(50,145,27,1.5)]
    for left,right,z,h in rows:
        path=[(k,round(z+h*sin((k-left)*.089))) for k in range(left,right)]
        pen.line(path,'#2d7b79',width=2)
        pen.line(path,'#e1ad60')
        for u,v in path[5::(39 if wide else 24)]:
            pen.line([(u-4,v-2),(u+3,v-2)],'#f7e6ac')
    pen.ellipse((x-r,y-r,x+r,y+r),'#9c2735','#fdcc81')
    pen.ellipse((x-r+2,y-r+1,x+r-1,y+r-2),'#f65735')
    pen.arc((x-r+2,y-r+1,x+r-1,y+r-2),211,336,'#ffb25d',2)
    for x,y,k in sizes:crane(pen,x,y,k)
    if wide:
        for x,y,k in [(248,39,8),(265,44,12),(286,39,8)]:
            pen.line([(x-k,y),(x+k,y)],'#e2914d',2)
            pen.line([(x-k+2,y-1),(x+k-2,y-1)],'#f6e5ac')
        for x,y in [(60,19),(112,24),(217,38),(274,21)]:
            pen.line([(x-2,y),(x+2,y)],'#b9eeee')
            pen.line([(x,y-3),(x,y+3)],'#f7e7ab')
            pen.point((x,y),'#fffdf4')


def tapestry(i,write=True):
    """A woven border, a different hem and a story on each length of silk."""
    rng=Random(23571+i)
    colors=np.array([list(bytes.fromhex(c)) for c in RIBBONS[i]],float)
    def rgb(t):return tuple(np.uint8(np.clip(t,0,255)))
    img=Image.new('RGBA',(152,32))
    pen=ImageDraw.Draw(img)
    for x in range(img.width):
        t=x/151.
        u=.72+4.9*t
        for y in range(img.height):
            m=u+.37*cos(y*.24+x*.08)
            j=int(m)
            c=colors[j]+(colors[j+1]-colors[j])*(m-j)
            if y<4 or 20<y<27:c*=.75
            if y<14+3.*sin(x*.15):c*=.79
            if abs(y-15.-sin(x*.15)*3.)<1.6:c*=1.24
            if abs(y-26.+sin(x*.087)*3.)<.85:c*=1.45
            if y in (1,29):
                c=colors[0 if x%18<5 else 1]*.83
            if y in (0,31):c=colors[-1]*.56
            pen.point((x,y),rgb(c))
    def row(sequence,color,w=1):pen.line(sequence,rgb(color),w,joint='curve')
    def glint(x,y,size=2):
        row([(x-size,y),(x+size,y)],colors[1])
        row([(x,y-size-1),(x,y+size+1)],colors[1])
        pen.point((x,y),'#fff9c9')
    def stripe(a,b):return [(x,round(a+b(x))) for x in range(152)]
    if i==0:
        # Shoreline curls and koi swim against the current.
        for j in range(2):
            row(stripe(12+j*4,lambda x:sin(x*.13+j*.9)*8.),colors[3],3)
            row(stripe(12+j*4,lambda x:sin(x*.13+j*.9)*8.),colors[2])
        for x,y in [(41,16),(83,12),(107,24)]:
            p=[(x-10,y),(x-6,y-3),(x+2,y-2),(x+9,y-4),(x+6,y),(x+11,y+3),
               (x+3,y+1),(x-4,y+3)]
            pen.polygon(p,'#ffb96a','#963334')
            row([(x-6,y-1),(x-1,y-2),(x+2,y-1)],(255,235,156),2)
            pen.point((x-6,y),'#631734')
            glint(x-14,y-4,1)
    if i==1:
        # Two forks of a sea storm in the torn pennant.
        for j in (-1,1):
            p=[(x,round(16+j*(3+cos(x*.107)*5.5)+rng.uniform(-4,4))) for x in range(0,149,7)]
            row(p,colors[3],5)
            row(p,colors[1],2)
            for x,y in p[1::4]:glint(x,y)
        for j in range(18):
            y=rng.randint(3,28)
            a=rng.randrange(50,138)
            row([(a,y),(a+rng.randint(2,7),y)],colors[0])
    if i==2:
        # Three small night moths and the curves of their flight.
        row(stripe(16,lambda x:cos((x-23)*.135)*9.),colors[1])
        for x,y in [(38,11),(77,20),(108,12)]:
            for j in (-1,1):
                pen.polygon([(x,y),(x+j*10,y-7),(x+j*8,y),(x+j*1,y+1),(x+j*4,y+5),
                         (x,y+7)],'#ffa135','#de3f41')
                row([(x+j,y),(x+j*6,y-3)],(255,245,129),2)
            glint(x,y,1)
    if i==3:
        # Feathered rays alternating with the irises of a rose window.
        for j in (-1,1):
            for x in range(29,128,9):
                row([(x,16),(x+6,16+7*j),(x+19,16+11*j)],colors[2],3)
                row([(x,16),(x+6,16+7*j),(x+19,16+11*j)],colors[0])
        row([(9,16),(139,16)],colors[1])
        for x in range(25,139,32):
            pen.polygon([(x-10,16),(x,8),(x+10,16),(x,24)],'#822e54','#fee4a0')
            glint(x,16,3)
    if i==4:
        flight(pen,False)
        for y in range(32):
            # Two oblique cuts in the silk, tipped in red lacquer.
            extent=144-abs(y-15)//3-abs(y-15)%6+4
            if 10<=y<=21:extent-=12-abs(y-16)*2
            pen.line([(extent-4,y),(extent-1,y)],'#e55637')
            pen.point((extent-1,y),'#ffd285')
            pen.line([(extent,y),(151,y)],(0,0,0,0))
    for x in range(152):
        if x>113:
            cut=round((x-113)*.49)
            if i==0:
                cut=round((x-113)*.18)
                pen.line([(x,15-cut),(x,15+cut)],(0,0,0,0))
            if i==1:
                for j in [5,17,26]:
                    if x>=138-(j%7)*4:pen.line([(x,j),(x,j+cut//4)],(0,0,0,0))
            if i in (2,3) and x>123:
                trim=round((x-123)*.44)
                for j in [0,31]:pen.line([(x,j),(x,j+trim*(1 if j==0 else -1))],(0,0,0,0))
        elif x%6==0:
            pen.point((x,rng.randint(3,28)),rgb(colors[1]))
    if write:img.save(ART/f'ribbon{i+1}.png')
    return img


def swatch(row,i):
    # A folded little bolt of cloth with a two-sided gold pin. The badge
    # uses the same inks as the hood and metal in the preview.
    im=Image.new('RGBA',(84,104))
    d=ImageDraw.Draw(im)
    def c(k):return row[k+1]
    def path(seq,k,width=1):d.line(seq,c(k),width,joint='curve')
    def fill(seq,k,ink=None):d.polygon(seq,c(k),c(ink) if ink!=None else None)
    for j in [1,-1]:
        seam=42+18*j
        x=42-10*j
        p=[(x-4,18),(seam+9*j,17),(seam+11*j,57),(seam+4*j,91),(x+11*j,80)]
        fill(p,18,0)
        path([p[1],p[2],p[3],p[-1]],22,2)
        path([(seam+7*j,22),(seam+j*8,54),(seam+2*j,85)],11)
        path([(seam+2*j,26),(seam+j,50),(seam-j*6,77)],20,4)
        path([(seam-4*j,21),(seam-8*j,57),(seam-j*5,77)],4,4)
    for j in range(3):
        fill([(17+j*4,26+j*6),(42,15+j*6),(67-j*3,26+j*6),
              (66-j*3,62+j*5),(42,83+j*5),(18+j*4,62+j*5)], [2,19,18][j],0)
    for j in (-1,1):
        path([(23 if j<0 else 61,36),(42+20*j,60),(42+8*j,77),(42,84)],21,4)
        path([(42+j*17,34),(42+j*16,60),(42+j*6,76),(42,81)],12)
        path([(42+11*j,43),(42+11*j,64),(42+j*5,76)],20,5)
    for y,k in [(13,8),(14,10),(16,12),(19,10),(22,9),(23,1)]:
        path([(15,y),(69,y)],k,3)
    for x in (15,69):
        fill([(x-6,17),(x,11),(x+6,17),(x,23)],11,1)
        path([(x-3,16),(x,13),(x+4,16)],13,2)
    for j in range(8):
        x=21+6*j
        path([(x,13),(x,24)],0,5)
        path([(x,14),(x,25)],21,3)
        path([(x-1,15),(x-1,24)],23)
    fill([(42,24),(57,41),(42,65),(27,41)],9,1)
    fill([(42,26),(55,41),(42,62),(29,41)],12,8)
    fill([(42,29),(53,41),(42,59),(31,41)],18,11)
    if i==0:
        d.ellipse((35,35,48,49),c(23))
        d.ellipse((40,32,51,45),c(18))
        path([(46,37),(46,41)],13)
    elif i==1:
        for dy in (39,45):
            path([(35,dy),(39,dy-2),(45,dy+1),(48,dy)],27,2)
    elif i==2:
        fill([(44,31),(36,43),(42,43),(39,53),(48,39),(42,39)],27)
    elif i==3:
        for j in [-1,1]:
            fill([(42,43),(42+7*j,37),(42+5*j,44),(42+j*3,49)],13)
    elif i==5:
        d.ellipse((36,34,48,48),'#e95234','#c5322e')
        crane(d,42,43,.477)
    else:
        for j in range(8):
            a=tau*j/8
            path([(42,42),(42+round(7*cos(a)),42+round(8*sin(a)))],13,2)
        d.ellipse((39,39,45,45),c(11))
    return im


def loom(palette):
    dye(palette)
    for j in range(len(LOOMS)):tapestry(j)
    rows=table(palette)
    atlas=Image.new("RGBA",(84*rows.height,104))
    for j in range(rows.height):
        row=[rows.getpixel((x,j)) for x in range(rows.width)]
        atlas.alpha_composite(swatch(row,j),(j*84,0))
    atlas.save(ART/'vestments.png',optimize=True)


if __name__=="__main__":
    import hero
    loom(hero.pal)
