"""Small-scale wear drawn into the ground and the foot of the architecture."""
from random import Random
from math import sin
from PIL import ImageDraw

def palette(night):
    stone='111421 232436 41455b 585e75 818693 aebbbc' if night else '1c1c24 423631 695747 907861 b09871 e3c690'
    moss='14252e 273a3d 3e5353 647168 9a9c77' if night else '1a2924 36412a 545b29 899039 c0b75a'
    return tuple(['#'+c for c in row.split()] for row in (stone,moss))


def growth(draw,x,y,rng,night,size):
    # Compact clumps of stonecrop with a broken, sun-facing edge.
    _,m=palette(night)
    for i in range(size):
        u=x+rng.randint(-size,size)
        v=y+rng.randint(-2,2)
        h=rng.randint(2,size+3)
        tip=(u+rng.randint(-4,3),v-h)
        draw.line([(u,v),tip],m[0],3)
        draw.line([(u,v-1),tip],m[rng.randint(1,3)],2)
        draw.line([tip,(tip[0]-1,tip[1]+1)],m[rng.randint(3,4)])


def footings(im,land,props,bridges,origin,night):
    ox,oy=origin
    d=ImageDraw.Draw(im,'RGBA')
    stones,moss=palette(night)
    rng=Random(8923)
    r=rng.randint
    def chip(x,y,w,h,old=False):
        cut=r(1,max(1,w//4))
        path=[(x,y+1),(x+w-cut,y),(x+w,y+cut//2),(x+w-1,y+h-1),(x+cut,y+h),(x,y+h-2)]
        d.polygon([(i+1,j+2) for i,j in path],(15,13,22,148))
        d.polygon(path,stones[r(2,4)]+'cb')
        d.line(path[:3],stones[5]+'bb')
        d.line(path[3:],stones[1]+'cb')
        if old:
            for _ in range(w//3):
                u,v=x+r(1,w-2),y+r(0,h-2)
                d.line([(u,v),(u+2,v)],rng.choice(stones[1:]+moss[1:])+'9c')
            if r(0,2):
                d.line([(x+cut,y),(x+cut+3,y+4),(x+cut+1,y+h//2)],stones[1]+'b2')
    def edge(x,y,dx,dy,length):
        for i in range(0,length,3):
            u,v=x+dx*i,y+dy*i
            if not land[v,u]: continue
            # A narrow contact line opens into irregular patches of soil,
            # grit and lichen, with sparse fallen pieces farther out.
            for radius,alpha in ((r(10,18),13),(8,28),(4,55)):
                d.ellipse((u-radius,v-radius,u+radius,v+radius),(13,14,20,alpha))
            if r(0,2):
                u+=r(-12,10)
                v+=r(-11,11)
                chip(u,v,r(3,8),r(2,5))
            if not r(0,5):
                growth(d,u,v,rng,night,r(4,9))
    sizes={'gate':(174,1),'pillar':(34,34),'watchman':(74,38),'mill':(98,98),
           'belfry':(75,75),'altar':(45,28),'fire':(16,12)}
    for key,u,v,z in props:
        kind=key.rstrip('0123456789_')
        if kind not in sizes: continue
        x,y=u+ox,v+oy
        a,b=[round(w*z) for w in sizes[kind]]
        if kind=='gate':
            for i in (-a,60): edge(x+i,y,1,0,a-60)
            continue
        edge(x-a,y-b,0,1,b*2)
        edge(x-a,y+b,1,0,a*2)
        if kind=='mill':
            for i in range(3):
                for j in range(-2,2):
                    chip(x-a-23*(i+1),y+17*j+r(-2,2),22,16,True)
    for start,end,center in bridges:
        for x,sign in [(start+ox,-1),(end+ox,1)]:
            y=center+oy
            for j in range(-4,4):
                for i in range(4):
                    u=x+sign*(i*21+r(-2,1)+1)
                    if sign<0: u-=21
                    v=y+j*17+r(-1,1)
                    if i>=2 and r(0,4)<i: continue
                    if land[v+8,u+10]: chip(u,v,r(18,21),r(14,17),True)
            for side in (-1,1):
                edge(x,y+side*71,sign,0,63)
                for j in range(24):
                    u=x+sign*r(2,84)
                    v=y+side*r(54,85)
                    if land[v,u]: chip(u,v,r(3,9),r(2,6))


def creepers(im,width,night):
    d=ImageDraw.Draw(im)
    rng=Random(76+width)
    _,m=palette(night)
    for end,sign in [(16,1),(width+16,-1)]:
        for i in range(28):
            x=end+sign*rng.randint(-9,33)
            v=rng.randint(143,149)
            for j in range(rng.randint(3,32)):
                u=round(x+sin(j*.37)*1.6)
                if im.getpixel((u,v+j))[3]==0: break
                d.point((u,v+j),m[0])
                if rng.randrange(3)==0:
                    k=rng.choice((-2,2))
                    d.line([(u,v+j),(u+k,v+j-2)],m[rng.randint(1,3)],2)
                    d.point((u+k,v+j-2),m[4])
