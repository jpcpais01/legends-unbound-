"""Joint-local solids for the orchard and drowned abbey."""
from math import cos, sin, tau

def build(part, turn, gem, thread, triangle, oval, leaf, jewel, vestment, ring, materials):
    iron, silver, gold, sea, red, wine, bark, bone, sage = materials
    sides = (-1, 1)

    def leaves(s, x, y, z):
        for j in range(3):
            leaf(sage,(s*x,y,z),(s*(x+14-j),y+9*j-9,z+10*j-9),4-j*.4,.65+.43*j)
        thread(sage,[(s*x,y+1,z),(s*(x+9),y+2,z+1)],.65,15)

    def fruit(x,y,z,r):
        oval(red,x,y,z,r,r*1.12,r,1,9)
        thread(bark,[(x,y,z+r*.75),(x+1,y,z+r+3)],.82,12)
        gem(bone,x-r*.42,y+r*.87,z+r*.45,.26*r,.32*r,1,15,4)

    # Old cider trees twist around a glowing heart. The young one's
    # blossom is the eye itself, the elder's is sunk into its trunk.
    for elder in (False, True):
        part('graft' if elder else 'sapling')
        w = 19 if elder else 11
        turn(bark, [(33,w*.76,w*.6),(48,w*.65,w*.53),(62,w,w*.87),(72,w*.8,w*.67)])
        for i in range(11):
            a = tau*i/11
            x, y = w*sin(a), w*cos(a)*.78
            thread(bone if i%3==0 else bark, [(1.3*x,1.3*y,22+i%4*3,0),
                   (.6*x,.8*y,43,3),(x-y*.3,y+x*.22,61,4),(1.4*x,1.4*y,78+i%3*3,0)],
                   bias=i%3*.56-.56)
        for s in sides:
            for j in sides:
                leaves(s, w, j*6, 65)
            if elder:
                thread(bark,[(s*14,-8,63,7),(s*30,-13,82,5),(s*29,-14,98,3),(s*47,-14,108,0)],bias=.7)
                thread(bone,[(s*29,-14,86,3),(s*48,-10,91,2),(s*53,-7,103,0)])
                leaves(s, 36, -15, 99)
                # Grafted fruit, curling shoots and a second canopy fork.
                thread(bark,[(s*19,-10,71,4),(s*19,-12,91,2.4),(s*12,-10,102,0)],bias=.75,n=8)
                leaves(s,19,-9,89)
                for j in range(3):
                    fruit(s*(37+j*5),-9+j,94-j%2*4,4-j*.6)
                for x,y,z in [(17,-7,68),(26,-8,78),(30,-10,88)]:
                    thread(sage,[(s*(x-3),y,z+3),(s*x,y+1,z-1),(s*(x+4),y,z+5)],1.2,14)
            # Long furrows curve around the knots in the bark. The
            # pale stripe is only on the lip that faces the light.
            for j in range(2):
                for f in sides:
                    path=[(s*(w*.42+j*4),f*w*.77,36),(s*(w*.69+j*3),f*w*.8,49),
                          (s*(w*.53+j*4),f*w*.94,60),(s*(w*.65+j*3),f*w*.75,71)]
                    thread(bark,path,1.95,11)
                    thread(bark,[(x-.7,y+f*1.4,z) for x,y,z in path],.94,15)
            leaves(s,w*.6,-w*.58,51)
        jewel(bone,red,0,-w*.91,58,4.6,7.6,-1)
        gem(red,0,w*.9,55,8,11,5,1.)
        gem(gold,0,w*.9+4,55,4,8,2,2.4)
        part('heartwood' if elder else 'bud')
        oval(bark,0,1,1,10,14,9,.95)
        for s in sides:
            for j in range(3):
                thread(bark,[(s*(1+j*2),-7,1),(s*(1+j*2),-5,10-j),(s*(2+j*3),0,13-j),(s*(1+j*3),7,8-j)],.91,13+j%2)
        for s in sides:
            if elder:
                thread(bone,[(s*2,10,-10,2),(s*8,6,4,3.8),(s*18,1,18,0)])
                thread(sage,[(s*5,10,-3,3),(s*5,11,-11,3),(s*2,10,-22,0)],bias=1)
                gem(iron,s*4,9,1,5,4,3,10)
                gem(gold,s*4,12,1,2.9,1.8,1.6,16)
                thread(bone,[(0,13,0,1.6),(s*6,12,5,2.2),(s*12,6,6,.35)],bias=1.1,n=7)
                for j in range(3):
                    leaf(sage,(s*(3+3*j),9,-3),(s*(4+j*4),11,-25+j*5),3.12,.62*j)
                thread(bark,[(s*6,12,-2,1.5),(s*5,13,-8,1.1),(s*2,13,-16,0)],bias=1.4)
                leaves(s,4,-4,12)
                fruit(s*6,3,13,3.8)
            else:
                leaves(s,3,-4,9)
        if elder:
            jewel(gold,red,0,10,9,3.4,5.6)
            leaf(bone,(0,10,4),(0,15,-9),2.6,.38)
        if not elder:
            for i in range(8):
                x,z = sin(i*tau/8), cos(i*tau/8)
                thread(red,[(4*x,6,4*z,3),(11*x,8,11*z,5),(16*x,6,16*z,0)],bias=.65+i%2)
            gem(iron,0,11,0,8,9,5,10)
            gem(gold,0,16,0,3.6,6,2,16)
            gem(red,0,18,0,1,4,1,12)
    part('bough')
    thread(bark, [(0,0,-2,4),(1,1,6,5),(-1,-1,12,3),(0,0,17,4)],bias=1)
    thread(bone, [(2,0,11,2),(7,-2,4,0)])
    for j in range(2):
        for s in sides:
            thread(bark,[(s*3,j*5-3,1),(s*4.6,j*5-1,7),(s*2,j*5-3,15)],.83,12+j*2)
    ring(sage,5,5.95,5.9,.85,14)
    part('root')
    oval(bark,0,0,0,6,7,5,.82,10)
    for j in (-1,0,1):
        thread(bark,[(j*2,-2,5),(j*3,3,3),(j*4,6,-3)],.95,14)
    for j in (-1,0,1):
        thread(bark, [(j*3,0,1,2.5),(j*5,5,-1,2.4),(j*6,8,-3,1.7)],bias=.95,n=7)
        thread(bone, [(j*6,8,-3,1.7),(j*7,10,-4,1.3),(j*7,11,-6,0)],bias=.62,n=7)
    for s in sides:
        leaf(sage,(s*2,-3,3),(s*7,-7,11),2.63,1.2)

    # A stained-glass membrane with a raised lead rim and peacock spots.
    part('moth')
    for j in range(6):
        gem(gold if j%2 else iron,0,9-5*j,1-j*2,8-.6*j,7-j*.5,6,1.)
    for s in sides:
        thread(gold,[(s*3,9,3,1.3),(s*7,13,16,1.4),(s*19,14,23,0)])
        gem(sea,s*5,13,3,4,4,4,2.6)
        for j in range(3):
            thread(iron,[(s*5,6-4*j,-4,1.6),(s*13,8-6*j,-11,1),(s*10,13-5*j,-19,0)])
    part('pane')
    for rim, eye in [
        ([(0,0,0),(23,9,27),(57,13,40),(68,11,29),(60,8,10),(41,3,2)], (44,10,19)),
        ([(0,0,0),(41,3,2),(51,-4,-15),(38,-7,-24),(35,-10,-44),(24,-9,-24),(11,-6,-17)], (31,0,-12))]:
        def blend(u,v,t):
            return tuple(a*(1-t)+b*t for a,b in zip(u,v))
        for i,p in enumerate(rim):
            q = rim[i-1]
            # A second lead came crosses each tapered stained-glass panel.
            h,k=blend(p,eye,.34),blend(q,eye,.34)
            inner=blend(blend(h,k,.5),eye,.21)
            triangle(wine if i%3==0 else sea,p,q,h,12+i%3)
            triangle(wine if i%3==0 else sea,h,q,k,12+i%3)
            triangle(sea,h,k,inner,15)
            for a,b in ((h,inner),(inner,k)):
                triangle(sea,a,b,eye,14-i%2)
            thread(gold,[h,inner,k],.79,14)
            thread(iron,[p,q],2,10)
            thread(gold,[p,eye],.83,14)
            thread(gold,[(x,y+1.6,z) for x,y,z in (p,q)],1,15)
        x,y,z = eye
        for color,r,b in [(gold,10,14),(iron,8,10),(sea,5,16)]:
            oval(color,x,y,z,r,r*1.1,7-r*.36,b,9)
        gem(wine,x,y+5.4,z,3.3,5,2.6,13,4)
        gem(silver,x-1,y+7.6,z+1,1.32,1.7,.76,16,4)

    # Hanging petal robes for the singer and a wider foam-edged tide
    # for the abbess. The last rows catch the cast shader's cloth motion.
    for abbess in (False, True):
        part('tides' if abbess else 'cantor')
        cloth, hem, w = (sea,silver,19) if abbess else (wine,gold,12)
        turn(cloth,[(27,w,w),(49,w*.72,w*.62),(66,w,w*.85),(73,w*.64,w*.59)])
        vestment(cloth,hem,w*.91,w*.82,48,5,12 if abbess else 10,10)
        # A scalloped stole crosses the upper skirt, with a second
        # shorter fan across the back and a raised bright piping.
        for face in sides:
            for j in range(-2,3):
                tip=(j*w*.68,face*(w*1.34+.5-abs(j)*1.4)-3,17+abs(j)*5)
                leaf(cloth+64,(j*w*.31,face*w*.74,53),tip,w*.35,1.13-abs(j)*.34,face*5)
                thread(hem+64,[(j*w*.33,face*w*.84,48),
                       (j*w*.53,face*(w*1.19+3.4-abs(j)*1.1),32+abs(j)*3),tip],.94,14)
            jewel(hem,sea if abbess else red,0,face*w,52,5,7,face)
        for j in range(2):
            ring(hem,43+4*j,w*.96,w*.88,1.2,14+j)
        for s in sides:
            for j in range(3):
                thread(hem,[(s*(w+6),-1,74-j*4),(s*w*.72,w*.69,66-j*4),(0,w*.94,60-j*4)],1.5,15-j)
            thread(gold,[(s*w,0,67,4),(s*(w+8),-5,79,2),(s*(w+6),-10,87,0)])
        jewel(hem,sea if abbess else red,0,w+1,60,4.5,7)
        for side in sides:
            for j in range(3):
                leaf(hem if abbess else red,(side*9,-3,59-j*3),
                     (side*(w+9+j*2),-7,82-j*7),3.75,1.2-.48*j)
                thread(gold,[(side*6,w*.88,61-j*3),(side*w,w*.75,63-j*2),
                           (side*(w+8),5,64-j*3)],.85,14)
        part('mitre' if abbess else 'blossom')
        turn(cloth,[(-11,11,10),(-1,11,11),(6,9,9),(10,7,6)],1)
        ring(hem,5,10,10,.89,15)
        gem(iron,0,8,-2,7,9,6,10)
        for s in sides:
            gem(sea if abbess else red,s*3,13,-1,2,1.5,1.6,16)
            for i in range(4):
                thread(hem if abbess else red,[(s*5,0,4,4),(s*(3+i*4),3-i*2,13,5),
                          (s*(2+i*6),2-i*3,27-i*4,0)],bias=1.6-i*.39)
            thread(gold,[(s*8,9,-9),(s*8,11,1),(0,10,10)],1,15)
            thread(cloth,[(s*6,-4,5,5),(s*11,-11,-6,5),(s*14,-21,-23,4),(s*19,-26,-35,0)],bias=.8,n=9)
            thread(hem,[(s*7,-8,5),(s*11,-16,-6),(s*14,-25,-23),(s*19,-26,-35)],.9,14)
            for j in range(3):
                leaf(hem if abbess else red,(s*4,6,4),(s*(5+6*j),6-j*2,26-4*j),2.6,1)
                thread(cloth,[(s*4,9,4),(s*(5+4*j),10-2*j,14-j*2),(s*(5+6*j),6-j*2,26-4*j)],.72,13)
            thread(hem,[(s*9,8,2),(s*10,8,-11),(s*5,10,-16)],.81,15)
            gem(hem,s*10,8,-11,1.73,3.24,2.21,15,4)
        jewel(gold,cloth,0,-10,3,4,6,-1)
        jewel(hem,cloth,0,10,10,4,6)
        for j in range(3):
            gem(hem,0,13,-5-j*3,1.29,1.14,1.8,14,4)
    part('chime')
    thread(bark,[(0,0,-39,1),(0,0,25,2.5)])
    for s in sides:
        thread(gold,[(0,0,20,2),(s*11,0,34,2),(s*8,0,47,2),(0,0,50,1)])
    turn(gold,[(30,8,8),(33,5,5),(40,4,4),(43,1,1),(49,1,1)],1)
    gem(red,0,0,29,3,4,3,16)
    part('pearl')
    oval(sea,0,0,0,7,9,7,2)
    ring(gold,-4,7.7,7.7,1,15)
    gem(silver,-2,5,3,3,4,2,16)
    for i in range(6):
        x,y = cos(i*tau/6),sin(i*tau/6)
        thread(silver,[(0,0,-9,3),(x*9,y*9,0,1.5),(x*10,y*10,8,0)],bias=1.6)
