"""An illuminated letter, folded into a courier swallow.
Animate the paper creases before projecting each frame into the ink atlas.
"""
from math import cos, sin, tau, pi
import pigment
from PIL import Image, ImageDraw

CELL = 96
COLUMNS = 12
COUNT = 96 + 4*48
DUSK = "#331738"
SEA = "#124759"
TURQUOISE = "#30afbb"
FOAM = "#97fff9"
BLUE = "#4269a1"
RED = "#c3293a"
ROSE = "#ff6651"
CLARET = "#791e3b"
EDGE = "#9c5037"
GOLD = "#ec903c"
SUN = "#ffd773"
CREAM = "#fff2be"
FLAX = "#eab480"
MILK = "#fff9ec"


def mix(p, q, t):
    return tuple(x+t*(y-x) for x,y in zip(p,q))


def ease(a, b, x):
    f = min(1.,max(.0,(x-a)/(b-a)))
    return f*f*(3.-2.*f)


def frame(number):
    # The second flight heads away from us, into the morning.
    delivery = number >= 96
    out = 72 <= number < 96
    p = max(0., number-72)/24.
    clock = min(71,number)/42.
    age = clock+.36
    land = ease(.94,1.66,age)
    brake = ease(1.37,1.75,age)
    letter = ease(1.67,1.998,age)
    tuck = ease(1.59,1.896,age)
    if delivery:
        # The same wax folds windward, then opens into a different
        # physical flight for each of the four handoff directions.
        u=(number-96)%48/47.
        route=(number-96)//48
        landing=ease(.70,.927,u)
        letter=1.-ease(.014,.204,u)+ease(.807,.994,u)
        tuck=1.-ease(.074,.247,u)+ease(.729,.966,u)
        brake=1.-ease(.09,.34,u)+landing
    if out:
        letter = brake = land = tuck = .0
    beat = (age*3.23-.63*ease(.62,1.28,age)+.17*land)*tau
    if out:
        beat = (p-.065)*tau
    if delivery:beat=(-.13+2.86*u+.12*sin(tau*u))*tau
    wave = sin(beat)
    yaw = .51-.84*ease(.42,1.12,age)+.65*land
    bank = -.29*cos((age-.66)*4.37)-.21*ease(.97,1.16,age)
    pitch = -.2+.33*sin((age-.62)*6.12)+.12*sin(beat-.91)+brake*.31
    if out:
        yaw,bank,pitch = -pi*.5,.18*sin(beat+.06),.17+.083*wave
    if delivery:
        yaw=route*pi*.5-.25*cos(tau*u)+.13
        bank=.37*sin(tau*u+.37)
        pitch=.47*cos(pi*u)+.08*sin(beat)
    body = 1.64*sin(beat-.79)*(1.-tuck)
    wing = (.29+.93*wave)*(1.-brake)+brake*.74
    sweep = 5.3*sin(beat-1.11)*(1.-brake)
    wing_tip = wing-.44*cos(beat+.271)*(1.-brake)
    image = Image.new("RGBA",(CELL,CELL))
    ink = ImageDraw.Draw(image)

    def point(q):
        x,y,z = q
        z,y = z*cos(bank)+y*sin(bank),y*cos(bank)-z*sin(bank)
        x,z = x*cos(pitch)-z*sin(pitch),x*sin(pitch)+z*cos(pitch)
        x,y = x*cos(yaw)-y*sin(yaw),x*sin(yaw)+y*cos(yaw)
        return x, .66*y-.751*(z+body)

    def screen(pt):
        return tuple(round(CELL/2+k) for k in pt)

    def fold(q, end, t=letter):
        return mix(point(q),end,t)

    def tri(ps, color, side=None):
        ink.polygon([screen(pt) for pt in ps], color, outline=side)

    def stroke(ps, color, w=1):
        ink.line([screen(pt) for pt in ps],color,width=w)

    def tinsel(a,b,c,accent,dark):
        tri([mix(a,b,.41),mix(b,a,.17),mix(b,c,.25)],accent)
        stroke([a,b],dark)
        stroke([mix(mix(a,c,.14),b,.17),mix(mix(a,c,.26),b,.7)],SUN)

    def fork(side):
        flutter = 2.48*sin(beat-.94*side-.4)*(1.-brake)
        twist = tuck if delivery else ease(1.6,1.93,age) if not out else .0
        base = fold((3,0,-1), (12,3),twist)
        root = fold((-11,side*3,.5),(-13,-5),twist)
        tail = fold(((-42 if delivery else -44)+brake*13,side*(15.-6.*brake),flutter+2.7),(-14,7),twist)
        mid = fold((-20,side*2.,1.),(-5,7),twist)
        tri([base,root,tail,mid],CREAM,DUSK)
        tri([mix(root,mid,.39),mix(tail,root,.07),mid],GOLD)
        stroke([mix(root,tail,.15),mix(tail,root,.01)],MILK)
        stroke([mix(mid,tail,.12),tail],SUN)
        if twist<.62:
            stroke([mix(mid,tail,.31),mix(tail,mid,.23)],EDGE)

    def plumage(side):
        flex = -1. if side<0 else 1.
        chord = 23.2+brake*2.7
        wrist_y = cos(wing)*chord
        wrist_z = sin(wing)*chord
        reach_y = wrist_y+cos(wing_tip)*19.
        reach_z = wrist_z+sin(wing_tip)*19.
        end = -14. if side<0 else 14.
        a = fold((14,side,1.),(end,-8))
        b = fold((10.+sweep,flex*wrist_y,wrist_z),(end,8))
        c = fold((-15.+sweep*.73,flex*reach_y,reach_z+1.6),(0,7))
        d = fold((-10.,flex*wrist_y*.85,wrist_z*.9-1.5),(0,2))
        e = fold((-12.,side*2,.0),(-end,-8))
        seam = fold((-1.+sweep*.63,flex*wrist_y*.42,wrist_z*.43+2.3),(0,3))
        light = (side==-1 and wave<.85) or (side==1 and wave<.04)
        tri([a,b,c,d,e],CREAM if light else FLAX,DUSK)
        tri([a,b,seam,e],MILK if light else CREAM,EDGE)
        tri([b,c,seam],SUN if light else GOLD,EDGE)
        tri([a,seam,e],CREAM if light else FLAX)
        tri([c,d,seam],FLAX if light else EDGE)
        tri([mix(a,b,.28),mix(a,b,.92),mix(seam,b,.37)],SEA)
        stroke([mix(a,b,.26),mix(b,seam,.26),mix(c,b,.44)],TURQUOISE)
        stroke([mix(b,a,.07),mix(b,seam,.25)],FOAM)
        tinsel(b,c,d,CREAM,DUSK)
        stroke([a,b,c],MILK if light else CREAM)
        stroke([seam,d,c],EDGE)
        stroke([d,e],DUSK)
        if letter<.47:
            for i in (.17,.33,.51):
                stroke([mix(mix(b,c,i),seam,.41),mix(mix(b,c,i-.1),seam,.56)],EDGE)
            mark = mix(mix(a,b,.7),seam,.23)
            x,y = screen(mark)
            ink.line((x,y-2,x,y+2),SUN)
            ink.line((x-1,y,x+1,y),MILK)

    def breast():
        a = fold((-14,0,2),(-14.,-8.))
        b = fold((9,0,8),(14.,-8.))
        c = fold((15,0,1.5),(14.,8.))
        d = fold((3,1,-6),(-14.,8.))
        tri([a,b,c,d],SUN,DUSK)
        tri([a,b,c],CREAM,EDGE)
        stroke([a,b],MILK)
        stroke([d,c],EDGE)
        f = fold((2,6,1),(0.,3.))
        tri([a,b,f],MILK,GOLD)
        if letter<.69:
            h = fold((17,0,12),(6.,-7.),tuck)
            crown = fold((11,0,9),(0.,-7.),tuck)
            cheek = fold((18,0,5),(8.,-6.),tuck)
            tip = fold((26,0,4),(12.,-8.),tuck)
            tri([b,crown,h,tip,cheek,c],CREAM,DUSK)
            stroke([crown,h],MILK)
            stroke([h,tip],SUN)
            e = fold((16,2,8),(5.,-6.),tuck)
            tri([crown,cheek,e],GOLD)
            if not out and tuck<.78:
                x,y = screen(e)
                ink.ellipse((x-1,y-1,x+1,y+1),DUSK)
                ink.point((x,y-1),FOAM)
        return f

    def signet(o):
        x,y = screen(o)
        r = (2 if out else 3)+round(2.*letter)
        ink.ellipse((x-r-1,y-r-1,x+r+1,y+r+1),CLARET,outline=DUSK)
        ink.ellipse((x-r,y-r,x+r,y+r-1),RED,outline=ROSE)
        ink.line((x,y-r+1,x,y+r-1),SUN)
        ink.line((x-r+1,y,x+r-1,y),SUN)
        ink.point((x,y),MILK)

    fork(-1)
    fork(1)
    reverse=delivery and cos(yaw)<0
    plumage(1 if reverse else -1)
    if out:
        plumage(1)
    pin = breast()
    if not out:
        plumage(-1 if reverse else 1)
    if letter>.65:
        w = 14.
        h = 8.
        f = ease(.63,.99,letter)
        x = f*w
        tri([(-x,-h),(x,-h),(x,h),(-x,h)],SUN,DUSK)
        tri([(-x+1,h-1),(.0,-1),(x-1,h-1)],CREAM,EDGE)
        tri([(-x+1,-h+1),(x-1,-h+1),(.0,3.)],MILK,EDGE)
        stroke([(-x+1,-h+1),(x-1,-h+1)],MILK)
        stroke([(-x,-h),(x,-h),(x,h),(-x,h),(-x,-h)],DUSK)
        pin = mix(pin,(0.,1.),f)
    signet(pin)
    return image


def atlas():
    sheet=Image.new("RGBA",(CELL*COLUMNS,CELL*(COUNT//COLUMNS)))
    for k in range(COUNT):
        sprite=frame(k)
        l,t,r,b=sprite.getbbox()
        assert min(l,t,CELL-r,CELL-b)>0
        sheet.paste(sprite,(k%COLUMNS*CELL,k//COLUMNS*CELL))
    pigment.publish(sheet,"dispatch")


def foley():
    """Soft paper flutters, a crackling fold and the ring of the gold clasp."""
    from music import time, env, noise
    from resonance import start_bank
    from eastwind import close
    import numpy as np
    r=start_bank(21871)
    t=time(.34)
    snap=noise(t,981,4900)
    wind=noise(t,183,1050)
    low=noise(t,78,342)
    y=(.27*snap+wind*.62+low*.54)*env(t,.0,.042,.044)
    y+=.55*wind*env(t,.093,.017,.05)
    for k in range(25):
        at=r.uniform(.037,.135)
        y+=snap*r.uniform(.09,.43)*env(t,at,.0007,.008)
    close("vellum",y,-27.,.31)
    t=time(1.43)
    paper=noise(t,450,7351)
    wind=noise(t,118,1232)
    y=paper*env(t,.017,.028,.067)*.23
    for at in [.016,.049,.097,.131,.168,.226,.261]:
        y+=paper*env(t,at,.0012,.012)*r.uniform(.18,.79)
        y+=wind*env(t,at,.002,.023)*r.uniform(.17,.61)
    y+=noise(t,42,242)*env(t,.264,.006,.057)*1.71
    for f,level,duration in [(391.3,.54,.24),(786.4,.31,.23),
                             (1643.8,.15,.22),(2369.3,.084,.39),(3171.,.049,.5)]:
        y+=level*np.sin(t*tau*f)*env(t,.264,.0049,duration)
    close("signet",y,-25.,.67)


if __name__=="__main__":
    atlas()
    foley()
