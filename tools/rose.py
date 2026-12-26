"""Lead, antique gold and five cuts of glass for the Hollow King's mantle.

Local +X runs from the hinge to the point. Reflections, fluting and chips
are painted for each bank of the fan. Broken leaves use the same cuts.
"""
from math import cos, sin, tau, pi
from atelier import (
    off, line, dot, arc, poly, trunk, diamond, roundel, palette, VIOLET,
    SILVER, BRASS, RUBY, INDIGO, CHALK, INK
)
from regent import AURUM, OBSIDIAN, HEART, PORT


MULBERRY=palette('241336 431437 802050 ad1c58 e13a67 fd7284 ffc68b')
ROSE=palette('260f2e 681132 951634 cd2944 ff5447 ff9876 ffffce')
LAVENDER=palette('180f27 2b1646 4c216a 853175 bb4584 ff789a ffc5b2')
METAL=palette('31182b 5a2635 853a2c b85b33 f59744 ffb663 fffad3')


# The two warm windows at the top are long and canted like a falcon's.
# The violet and wine panes drop away below them, catching the cold sky.
DAMSON=palette('1a1126 30132f 501947 822461 b1387b ec6886 ffd298')
GRENADINE=palette('21142b 481433 791833 af243f ed464d ff795e ffdca0')
CLARET=palette('171126 301732 571333 861f44 ba3346 e15652 ffb075')
TWILIGHT=palette('121127 211838 361c4d 5c3263 8b447f cc689a ffb287')
PRISM=palette('140e23 231835 402448 614069 7b608f af86b2 efc79f')


def blade(f):
    i=f.slot%5
    k=-1 if f.slot>=5 else 1
    glass=(GRENADINE,CLARET,DAMSON,TWILIGHT,CLARET)[i]
    arc=(7.,2.4,-3.3,-7.2,-11.)[i]
    width=(.84,.93,1.,.98,.83)[i]
    lean=(4.,2.,-2.,-3.,-8.)[i]
    def p(x,y=0):
        return x,k*(y*width+arc*sin(pi*x/132.)+x*lean/132.)
    # One dark lead rim shared by three pieces of glass. Keep the
    # reflections broad, leaving space between the two brightest cuts.
    upper=[p(0,-6),p(29,-15),p(65,-20),p(91,-17),p(112,-11),p(132)]
    lower=[p(109,6),p(82,14),p(58,20),p(26,16),p(4,9),p(0,-6)]
    poly(OBSIDIAN[2],*upper,*lower,edge=INK,l=2)
    poly(PRISM[3],p(27,-12),p(65,-17),p(91,-15),p(127,-2),p(132),
         p(91,5),p(54,16),p(22,11))
    # A lap of blue-black enamel at the root and a ring of brass
    # partway along the shaft. Lead widens where the facets meet.
    poly(PRISM[1],p(2,-3),p(22,-12),p(48,-14),p(63,-9),p(54,4),p(61,14),
         p(33,16),p(6,7),edge=INK)
    poly(PRISM[3],p(15,-7),p(48,-13),p(69,-14),p(47,-5),p(30,-3))
    poly(PRISM[4],p(15,9),p(44,11),p(54,16),p(35,14))
    for sign in (-1,1):
        q=lambda x,y:p(x,sign*y)
        edge=[q(13,9),q(41,15),q(63,18 if sign<0 else 17),q(88,15 if sign<0 else 10)]
        line(AURUM[2],*edge,w=4)
        line(AURUM[5 if sign<0 else 3],*edge,w=2)
        line(AURUM[6 if sign<0 else 4],edge[1],edge[2])
    poly(INK,p(31,-3),p(58,-13),p(84,-14),p(112,-8),p(130),
         p(88,9),p(53,15),p(30,8))
    # The long outside lancet. One reflected band crosses all the
    # glass, changing sides with the bank of the wing.
    poly(glass[3],p(37,3),p(61,-11),p(81,-12),p(110,-6),p(128),
          p(87,7),p(52,13),p(43,9))
    poly(glass[4],p(41,5),p(62,-10),p(81,-12),p(92,-8),p(81,1),p(52,11))
    poly(glass[5],p(53,7),p(80,-10),p(97,-8),p(111,-5),p(88,-2),p(73,5))
    poly(glass[6],p(70,4),p(93,-7),p(107,-5),p(123),
         p(97,-2),p(89,2),p(81,1))
    poly(glass[2],p(64,10),p(81,1),p(99,-3),p(124),
         p(80,7),p(79,6))
    poly(glass[4],p(86,5),p(100,-1),p(126),p(109,2))
    # Two curved black mullions and one broken reflection. A bright
    # silhouette is reserved for the leading edge and the last glass chip.
    line(glass[1],p(53,-7),p(76,-8),p(93,-3),p(96,4),w=2)
    line(glass[1],p(68,10),p(75,0),p(87,-9),w=2)
    line(METAL[4],p(77,1),p(87,-8))
    line(glass[7],p(89,-7),p(102,-5),p(110,-4),w=2)
    if i in (0,2):
        poly(glass[6],p(56,-1),p(63,-4),p(70,-4),p(67,1),p(57,4))
        line(glass[7],p(60,-1),p(66,-3))
        line(METAL[7],p(96,-6),p(103,-5))
    if i==4:
        line(PRISM[5],p(88,8),p(98,5),p(110,3))
    line(INK,p(85,-14),p(106,-10),p(131,0),w=3)
    line(METAL[5],p(83,-15),p(106,-10),p(131,0),w=2)
    line(METAL[6 if i!=0 else 7],p(106,-10),p(121,-4))
    line(PRISM[6],p(87,10),p(109,4),p(131,0))
    line(glass[6],p(104,4),p(119,1))
    poly(METAL[5],p(114,-3),p(132,0),p(117,2))
    line(PRISM[7],p(119,-2),p(131,0))
    # A folded socket, identifiable even as adjacent plumes overlap.
    poly(INK,p(14,-4),p(52,-11),p(70,-7),p(49,4),p(45,12),p(12,9))
    poly(OBSIDIAN[2],p(17,-4),p(50,-10),p(65,-7),p(47,1),p(34,9),p(15,7))
    poly(PRISM[4],p(26,-2),p(42,-7),p(60,-7),p(46,-4),p(35,2))
    line(AURUM[4],p(49,5),p(60,0),p(68,-7),w=3)
    line(AURUM[6],p(48,4),p(60,-1),p(66,-6))
    line(INK,p(47,6),p(57,11),p(72,10),w=3)
    line(METAL[4],p(47,7),p(57,11),p(71,10))
    diamond(METAL,p(51,1),5,7)
    diamond(glass,p(51,1),3,5)
    dot(glass[7],p(50,-1))
    if i==0:
        poly(PRISM[3],p(37,-16),p(69,-26),p(54,-16),edge=INK)
        line(AURUM[6],p(39,-16),p(68,-26))
    elif i in (3,4):
        poly(PRISM[3],p(39,16),p(79,24),p(60,13),edge=INK)
        line(METAL[5],p(41,16),p(76,23))
        line(PRISM[5],p(45,16),p(60,15),p(70,20))



def beam(f):
    k=-1 if f.slot==1 else 1
    def p(x,y=0):
        return (x,k*y)
    # A forked brace with a line of small lancet windows. One side
    # is lit by the braziers, the other by the sky off the causeway.
    trunk(OBSIDIAN,(*p(0),11),(*p(45,-2),16),(*p(76),12),(*p(95),9),hard=True)
    for side in [-1,1]:
        ridge=[p(0,side*9),p(47,-2+side*15),p(78,side*11),p(95,side*7)]
        line(BRASS[3],*ridge,w=4)
        line(AURUM[6 if side*k<0 else 5],*ridge,w=2)
    for j in range(5):
        x=j*14+18
        y=-1+2*cos(j*1.36)
        v=8.-1.4*abs(j-2)
        diamond(METAL,p(x,y),6,v+3)
        diamond(HEART if j%2 else LAVENDER,p(x,y),4.3,v+.5)
        line(CHALK,p(x-2,y-2*k),p(x-1,y-4*k))
        for side in [-1,1]:
            q=p(x,y+(10.+2.*sin(j*.8))*side)
            dot(OBSIDIAN[1],q,2)
            dot(AURUM[5],q,1.)
    for j in range(4):
        x=68-j*13
        q=p(x-2,-12)
        tip=p(x+12,-35+j*3)
        poly(OBSIDIAN[2],q,p(x+7,-13),tip,p(x-8,-13),edge=INK)
        line(METAL[5],p(x-6,-15),tip,p(x+6,-16))
        line(METAL[7],p(x-5,-16),tip)
        line(HEART[5],p(x,-14),p(x+9,-29+j*3))
    roundel(AURUM,OBSIDIAN,p(95),11,11)


def rosette(f):
    k=1 if f.slot==0 else -1
    def p(r,i):
        t=tau*i/8+pi/8
        return cos(t)*r,sin(t)*r
    dot(INK,(0,0),25)
    dot(AURUM[4],(0,0),23)
    dot(OBSIDIAN[1],(0,0),21)
    for j in range(8):
        poly(AURUM[2],p(18,j-.6),p(29,j),p(18,j+.6),p(15,j),edge=INK)
        line(METAL[6],p(18,j-.5),p(27,j),p(18,j+.6))
        poly(HEART[3],p(9,j),p(15,j-.4),p(20,j),p(15,j+.4),edge=INK)
        line(HEART[6],p(10,j),p(16,j-.2),p(19,j))
        dot(CHALK,p(16,j))
    dot(INK,(0,0),12)
    arc(BRASS[5],(0,0),11,11,0.,tau,2)
    arc(METAL[7],(0,0),11,11,3.8,5.3)
    diamond(AURUM,(0,0),9,15)
    diamond(HEART,(0,0),6,11)
    line(CHALK,(-k*3,-1),(-k,-6),(k,-3))
    dot(CHALK,(-k*3,-2),1)


def glass(f):
    # A single projectile can be caught and returned to the throne.
    glass=ROSE if f.slot%2==0 else INDIGO
    metal=METAL if f.slot%2==0 else SILVER
    for side in [-1,1]:
        def p(x,y=0):return -x,side*y
        poly(metal[1],p(0),p(44,10),p(69,5),p(81,1),edge=INK)
        poly(glass[4 if side==1 else 5],p(5),p(42,8),p(59,3),p(66,0))
        poly(glass[6],p(8),p(32,5),p(47,3),p(50))
        line(glass[7],p(4),p(30,3),p(49,1))
        line(metal[6],p(2),p(45,9),p(61,6))
        line(metal[5],p(23,1),p(40,8),p(57,0))
        line(metal[7],p(55,4),p(83,14),p(74,5))
        line(glass[5],p(59,4),p(81,13))
    line(CHALK,(1,0),(-71,0))
    roundel(metal,glass,(-52,0),6,6)
    dot(CHALK,(-49,-2),1.2)


def inlay(f):
    # Three rows of rounded coverts knit the long vanes to the hinge.
    # Only the upper rim catches the reflected sky.
    k=-1 if f.slot>=3 else 1
    i=f.slot%3
    jewel=(CLARET,TWILIGHT,DAMSON)[i]
    def p(x,y=0):
        return x,k*(y+4.9*sin(pi*x/76.))
    poly(PRISM[1],p(0,-6),p(14,-17),p(34,-17),p(46,-13),p(58,-5),p(78),
         p(60,4),p(38,14),p(13,15),p(1,8),edge=INK,l=2)
    poly(PRISM[4],p(2,-3),p(17,-14),p(33,-14),p(45,-10),p(55,-4),
         p(37,-7),p(23,-5),p(14,1))
    poly(PRISM[3],p(6,5),p(26,-2),p(51,-3),p(73),p(51,5),p(35,12),p(18,9))
    poly(PRISM[2],p(31,8),p(47,1),p(73),p(50,5),p(37,10))
    line(PRISM[6],p(16,-14),p(33,-14),p(45,-10))
    line(AURUM[3],p(6,-6),p(21,-10),p(44,-10),p(58,-4),p(74),w=3)
    line(AURUM[5],p(17,-10),p(39,-11),p(52,-7),p(65,-3),w=2)
    line(AURUM[6],p(25,-11),p(32,-12))
    line(AURUM[3],p(28,13),p(50,6),p(74),w=2)
    line(PRISM[4],p(35,9),p(50,5),p(59,4))
    line(INK,p(17,1),p(33,-7),p(48),p(32,9),p(16,3),w=3)
    poly(jewel[3],p(18,1),p(33,-6),p(46),p(32,7))
    poly(jewel[5],p(24,2),p(34,-5),p(41,-1),p(30,3))
    line(jewel[6],p(28,-1),p(33,-4),p(36,-2))
    line(METAL[5],p(28,8),p(33,8),p(48,1))
    dot(jewel[7],p(33,-3),1.2)



def tracery(c):
    c.slot('plume',blade,10)
    c.slot('strut',beam,2)
    c.slot('rose',rosette,2)
    c.slot('pane',glass,2)
    c.slot('covert',inlay,6)
