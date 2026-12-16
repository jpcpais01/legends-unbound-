"""Common clothes on the knight's existing joint pivots."""
from math import cos, sin, tau

import armory


def build(part, turn, shell, thread, oval, quad, triangle, ring, materials):
    iron, silver, brass, _, red, _, hide, flax, sage = materials
    sides = (-1, 1)

    # The flax shirt gathers under the belt. Carry the pleats onto the
    # lower panel, which follows the hips independently of the chest.
    def linen(profile, border=False):
        rows = []
        for z, w, d, fullness in profile:
            row = []
            for j in range(32):
                a = j*tau/32
                pleat = fullness*(cos(8*a+.07*z)+.4*sin(5*a))
                # Cut a walking slit in front and lift the cloth at each hip.
                lift = max(0,-z*.1) if border else 0
                slit = 3.4*max(0,1-min(j,32-j)/2) + 1.3*sin(a)**2
                row.append(((w+pleat)*sin(a),(d+pleat)*cos(a),z+lift*slit))
            rows.append(row)
        if border:
            for i, (dye, tone) in enumerate(((flax,13),(red,13),(flax,15))):
                shell(dye,rows[i:i+2],tone,False)
            rows = rows[3:]
        shell(flax,rows,1.15,not border)

    part('tunic')
    linen([(43,9,6,.1),(48,10,7,.35),(50,11.3,8.2,.9),(58,10,7.8,.58),
           (66,13,9,.35),(71,13,7.6,.15),(74,6,5,0)])
    # The folds start under the arm and open into the belt.
    for side in sides:
        for i in range(2):
            x = side*(4+i*3)
            crease = [(x,7.8-i*1.63,49,1.12),(x*.95,7.6-i*1.48,53-i,.91),
                      (x+side*2.7,6-i*2.9,58-i,0)]
            thread(flax,crease,bias=13)
            thread(flax,[(u-side,v+.42,z+.48,r*.8) for u,v,z,r in crease],bias=15)

    # Open neck, whipstitched edge and two leather ties.
    triangle(red,(-5,7.2,72),(5,7.2,72),(0,9.96,60),11)
    for s in sides:
        path = [(s*6,4.7,73),(s*3.3,8.2,69),(0,9.5,60)]
        thread(hide,path,1,12)
        thread(flax,[(x+.55*s,y+.4,z) for x,y,z in path],.63,16)
        thread(flax,[(s*3,9.45,68),(-s*1.6,10,64)],.65,14)
        thread(red,[(s*10,3.8,72),(s*7,7.4,70),(s*4,8.2,71)],1.5,13)
        oval(brass,s*7,8.6,70,1.32,1.44,.72,14,7)
    for i in range(2):
        ring(red,73+2*i,9.2-i,7.7-i,1.7,13+i)

    # A saddle-stitched strap passes from the right shoulder to the pouch.
    strap = [(10,4,72),(7.7,8.1,66),(3.3,9.7,59),(-3,8.85,53),(-9,5.6,47)]
    thread(hide,strap,2.1,11,8)
    thread(hide,[(x,y+.6,z+.42) for x,y,z in strap],1.86,13,8)
    thread(hide,[(x+.65,y+2,z+.8) for x,y,z in strap],.56,14)
    thread(brass,[(2,11.9,62.4),(6.1,11.48,59.6)],.94,14)
    thread(brass,[(.3,11.85,59.6),(4,11.83,56.9)],.81,13)

    part('hem')
    linen([(-11,14,10,.94),(-10,14,10,.94),(-8.6,13.9,10,.93),
           (-7.5,13.66,9.9,.9),(-3,12,9,.64),(1,10.6,7.3,.24)],True)
    turn(hide,[(-2.2,11.6,9),(-1.6,12,9.3),(2,11.7,9.2),(2.6,11,8.9)],.22)
    ring(hide,-1.7,12.18,9.5,.71,11)
    ring(hide,1.73,11.93,9.48,.61,14)
    for side in sides:
        thread(hide,[(side*6,8.15,-2.6),(side*6,8.45,2.34)],1.05,12)
        oval(brass,side*6,9.35,.2,.77,.74,.51,14,6)
    thread(iron,[(-2.6,9.5,2),(2.6,9.5,2),(2.6,9.5,-2),
                 (-2.6,9.5,-2),(-2.6,9.5,2)],.72,14)
    thread(iron,[(-2.61,10.13,0),(.93,10.12,0)],.59,15)
    oval(hide,-9.6,6.6,-4,4.2,5.1,3.8,.27,9)
    oval(hide,-9.6,7,-2.5,4.4,2.4,3.9,.9,9)
    thread(hide,[(-13,9,-2),(-11.44,10.5,-4.4),(-8,10.66,-4.4),(-6,9,-2)],.77,12)
    thread(hide,[(-9.6,10,-1),(-9.6,10.8,-6.8)],1.09,14)
    oval(brass,-9.6,11.9,-3,.72,.72,.58,14,6)

    part('sleeve')
    oval(flax,-.9,0,-1.2,6.35,6.15,6.45,1.65)
    # The red running welt wraps over the crown of the sleeve.
    seam = [(2.63,-5,-2),(3.34,-3.6,2),(3.46,0,3.5),(3.34,3.6,2),(2.63,5,-2)]
    thread(red,seam,.91,12)
    thread(flax,[(x+.42,y,z+.92) for x,y,z in seam],.67,15)
    for side in sides:
        thread(flax,[(.64,5.74*side,1,.28),(2.96,4.7*side,-2,1.31),
                     (3.4,2.8*side,-5,.34)],bias=13)
    part('rolled')
    turn(flax,[(0,4.8,4.8),(7,5.4,5.2),(10,4.6,4.4),(14,3.6,3.6)],1.8)
    ring(flax,8.94,5.43,5.22,1.17,13)
    ring(red,11.38,5.3,5.29,1.15,12)
    for z in (10,12.6):
        ring(flax,z,5.35,5.2,1.75,15 if z==10 else 14)
    turn(hide,[(13,3.58,3.58),(16,3.4,3.4)],2)
    part('forearm')
    oval(hide,0,0,0,3.65,3.67,3.65,2,9)
    turn(hide,[(0,3.4,3.4),(4,3.9,3.7),(12,2.65,2.65),(15.6,2.6,2.6)],2,9)
    # Wind two narrow thongs around the lower arm.
    for z,r in [(5,4.11),(9,3.65)]:
        path = [(r*sin(i*tau/12),r*cos(i*tau/12),z+1.6*sin(i*tau/12)) for i in range(13)]
        thread(hide,path,.92,12)
        thread(hide,[(x,y,t-.64) for x,y,t in path],.56,14)
    ring(hide,12,3.25,3.25,1.6,12)
    part('hand')
    oval(hide,0,0,0,3.68,4.32,3.64,2,10)
    oval(hide,2.78,1,1.5,1.38,1.87,1.65,2,7)

    for i in (-1,0,1):
        z = i*1.72
        thread(hide,[(-2.2,2.66,z),(.14,3.63-.43*i*i,z),(2,2.88,z)],1,14-i%2)

    part('trousers')
    turn(sage,[(0,5.3,5.4),(6,5.85,5.85),(15,4.77,4.56),(20.25,4,4)],-.4)
    for side in sides:
        thread(sage,[(side*5.61,0,4),(side*5.18,0,12),(side*4,0,19)],.8,11)
        thread(sage,[(side*4,2.6,12,.94),(0,4.78,14,.32)],bias=14)
    part('breeches')
    oval(sage,0,.33,0,4.36,5.12,4.5,-.4,10)
    part('leather')
    turn(sage,[(0,4,4),(5,4.6,4.6),(8,3.9,3.9)],-.4)
    turn(hide,[(5,4.36,4.36),(10,4.29,4.36),(16,3.36,3.46),(21,3.5,3.5)],.3)
    turn(hide,[(5,4.43,4.43),(6,4.93,4.93),(9,4.74,4.74)],.85)
    ring(hide,9,4.9,4.9,.72,12)
    ring(hide,17,3.92,3.92,1,13)
    # The shin pivot points down, so negative local Y faces the toe.
    for side in sides:
        thread(hide,[(side*2,-3.91,9),(side*1.7,-3.44,13),(side*1.3,-3.27,17)],.85,11)
        for z in (10.4,13.58):
            thread(hide,[(side*2,-4.44,z),(-side*1.55,-4.17,z+2.35)],.68,15)
        oval(brass,side*4.86,0,7.3,.62,1.04,1.08,14,6)
    ring(hide,6.05,5.1,5.1,.81,14)
    part('shoe')
    turn(hide,[(-6,3.7,6.86),(-4.3,4,7.5)],11,y=2.74)
    turn(hide,[(-4.33,4,7.4),(-2,3.9,7),(.1,3.56,4.59)],.55,y=2.73)
    turn(hide,[(-3,3.67,4.12),(2,3.38,3.94),(4,3.28,3.44)],.45)

    turn(hide,[(-4.65,4.1,7.56),(-3.85,4.1,7.42)],13,16,y=2.74)
    thread(hide,[(-3.38,6,-3.3),(-2.42,6.74,-1.26),(0,7.26,-.12),
                 (2.42,6.74,-1.26),(3.38,6,-3.3)],.67,12)

    # Weave the swallow directly into the cloth grid. Every shared edge
    # follows the same drape, even at the tips of the wings and tail.
    part('wool')
    bird = (
        "#...............#",
        "##.............##",
        ".###..........##.",
        ".#####......###..",
        "..####+.##.####..",
        "...###++##+###...",
        "....##+++++##....",
        "......#+++#......",
        ".......#+#.......",
        "......#+.#.......",
        ".....##...#......",
        "....#......#.....",
    )

    def fold(j, t):
        u = j/12
        bulge = cos(2*tau*u+.5*t)
        hem = (5*u*u+1.4*bulge+sin(11*u))*max(0,(t-.8)*5)
        return (u*(10+10*t)-4*t*t, -8.45-22*t+bulge*(.65+1.6*t)+2.4*u*u,
                -60*t+hem)

    levels = (0,.08,.14,.2,*[.26+i*.026 for i in range(len(bird))],
              .58,.65,.71,.76,.8,.84,.88,.91,.94,.97,1)
    for j in range(-12,12):
        edge = int(abs(j+.5))
        for i,(a,b) in enumerate(zip(levels,levels[1:])):
            # Broader light on the gathered shoulders, narrow ridges
            # below the waist. The doubled selvedge meets a fretwork hem.
            wave = cos(tau*(j+.5)/6+a*.5)
            ridge = wave+.18*sin(12*a+j*.61)
            gathered = a<.16+.19*(j/12)**2+.05*ridge
            shadow = a>.64+.11*sin(j*.7)+.09*ridge
            tone = 2+(ridge>-.38)+(ridge>.74)+gathered-shadow
            dye = red
            if edge==11 or a>=.97:
                tone = 1
            elif edge==10 or a in (.84,.94):
                tone = 4+(wave>0)
            elif a in (.88,.91) and (j%4 in (0,3))==(a==.88):
                dye,tone = flax,3+(wave>0)
            elif 4<=i<4+len(bird) and -8<=j<=8:
                stitch = bird[i-4][j+8]
                if stitch!='.':
                    dye,tone = flax,3+(stitch=='+')+(wave>0)
            quad(dye+16,fold(j,a),fold(j+1,a),fold(j+1,b),fold(j,b),10+tone)

    # A tied band can be shown by itself in the vault or on a drop.
    def headband():
        rows = []
        for z,w,d in [(1.4,6.66,7.3),(2,7.16,7.62),(4.5,6.9,7.32),(4.8,6.5,7)]:
            rows.append([(w*sin(i*tau/18),d*cos(i*tau/18),z+.53*sin(i*tau/18)) for i in range(18)])
        shell(red,rows[:2],12,False)
        shell(red,rows[1:3],14,False)
        shell(red,rows[2:],15,False)
        thread(red,[(-6.8,2.4,2),(-4.6,6,2.22),(.7,7.53,2.73),(5.4,5,3.8)],.57,13)
        oval(red,-5,-5.7,2.4,2,1.9,2,1,8)
        for s in sides:
            thread(red,[(-5,-6,2,1.43),(-7,-8,-2,1.5),(-8+s*3,-9,-9+s*3,0)],bias=13+s)

    part('band')
    headband()
    part('traveler')
    # Adult jaw, cheekbones, ears, brow and a cropped chestnut beard.
    turn(hide,[(-12,3.4,3.5),(-4,4.12,4.2)],1.46)
    turn(hide,[(-7,3.8,4.5),(-4,5.22,5.9),(-1.8,6.12,6.72),
               (2,6.27,6.7),(5,5.85,6),(7,3.2,3.6)],3,16,y=.43)
    turn(hide,[(-9,2,2),(-7.3,4.3,4.5),(-4.52,5.56,5.64)],.3,14,y=1.62)
    for s in sides:
        # Keep a bright cheek plane beneath the brow, a dark almond
        # for the lid and one warm pixel at the corner of each eye.
        thread(hide,[(s*1.6,6.99,-2.14,.36),(s*3.5,6.12,-2.17,.92),
                     (s*5.5,3.21,-1.69,.2)],bias=16)
        oval(hide,s*5.96,.68,-1,1.26,1.99,1.4,2.52,8)
        oval(hide,s*6.79,1.37,-1.3,.51,1.05,.87,13,7)
        thread(hide,[(s*1.14,7.15,-1.07,.42),(s*2.58,6.84,-.94,.87),
                     (s*4.38,5.55,-.77,.33)],bias=10)
        oval(flax,s*3.52,6.61,-1.18,.56,.47,.45,15,6)
        thread(hide,[(s*.99,7,.07),(s*3.66,5.92,.75),(s*4.85,4.93,.48)],.62,11)
        thread(hide,[(s*5.8,2.1,-.8,1),(s*4.98,3.7,-4.7,1.27),
                     (s*2.15,6.33,-6,1)],bias=12)
    thread(hide,[(0,6.56,.36,.78),(0,7.7,-2.81,1.1),(0,6.77,-3.45,.7)],bias=15)
    thread(hide,[(-2,6.9,-4.7),(0,7.46,-4.7),(2,6.9,-4.7)],.46,11)
    for s in sides:
        thread(hide,[(0,7.52,-3.86,.52),(s*1.7,7.27,-4.06,.87),
                     (s*3.54,6.14,-5.62,.39)],bias=12)
        thread(hide,[(s*3.6,5.95,-5.41,.2),(s*2.2,6.64,-6.92,.71),
                     (.23*s,5.57,-8.51,.19)],bias=13)
    thread(hide,[(-1.47,7.37,-5.48),(0,7.61,-5.51),(1.47,7.37,-5.48)],.53,14)

    # Back locks taper at the nape. Sweep the fringe across the band.
    oval(hide,0,-3,.24,6.89,8.36,5.82,-.22)
    oval(hide,0,0,5.13,7.12,4.46,7.61,-.3)
    for i in range(-3,4):
        x = i*1.92
        y = .11*x*x
        thread(hide,[(x-1,-5+y,6,1.8),(x,-7.41+y,1,1.86),
                     (x+1,-7+y,-8+i%2,0)],bias=i%3*.38-.92)
        thread(hide,[(x+1,0,8.1-.08*x*x,1.3),(x,4.7,6.85-.1*x*x,1.75),
                     (x-2,7.26-.12*x*x,4-.4*i,0)],bias=i%3*.69-.67)
    for i in range(-2,3):
        x = i*2.35
        y = .095*x*x
        thread(hide,[(x-1.6,-4.47+y,7.87-y,1.16),(x,-7.4+y,4.23,1.05),
                     (x+1.3,-8.7+y,-1.7-i%2,.62),(x+1.5,-8.26+y,-5.8,0)],
               bias=(12,13,12,11,13)[i+2])
    # A sweep of chestnut above the temples, broken by the tied band.
    for side in sides:
        for i in range(3):
            y = 2.8-i*2.52
            thread(hide,[(side*1.16,y+1.3,9.21,1.09),
                         (side*5.44,y,7.92-i*.45,1.46),
                         (side*6.94,y-1.42,4.27-i,.93),
                         (side*6.37,y-3.63,-1-i,0)],bias=(13,12,11)[i])
        thread(hide,[(side*3.1,-6.41,5,1.08),(side*4.3,-7.11,.44,1.43),
                     (side*5.38,-5.48,-7.63,0)],bias=13)
    headband()

    # Keep the 71-unit reach and the grip pivot of the first combo.
    part('worn')
    sword = armory.Model()
    sword.lathe(hide,[(-11,2.12),(12,2.12)],bias=.5)
    for y in range(-8,10,4):
        sword.lathe(hide,[(y-1,2.24),(y,2.6),(y+1,2.24)],8,.9)
    sword.lathe(iron,[(-15,1.67),(-13,3.75),(-10,3.44),(-9,2.17)])
    sword.ridge(iron,[(-13,10,0,1.55,1.74),(0,11,0,2.16,2.33),(13,10,0,1.55,1.74)])
    sword.ridge(silver,[(0,12,0,3.92,1.67),(0,58,0,2.95,1.2),(0,71,0,0,0)],.62)
    sword.wings(silver,[(3.7,13,.44,.49),(2.85,58,.38,.47),(0,71,0,0)],15)
    for pts,(m,bias) in zip(sword.faces,sword.paint):
        triangle(m,*pts,bias)
