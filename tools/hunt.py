"""The huntsman's wax seal, a crystal flash and three close spatial cues."""
from math import cos,sin,pi
from PIL import Image,ImageDraw
from portents import color


def stamp():
    im=Image.new("RGBA",(152,152))
    d=ImageDraw.Draw(im)
    def p(a,r):
        return 76+round(cos(a)*r),76+round(sin(a)*r)
    def ring(r,a,b):
        return [p(a+(b-a)*i/84,r) for i in range(85)]
    for i in range(64):
        v=i/64
        d.line(ring(i,0.,2*pi),color("de202d",41+88*v**5),2)
    for r,code,alpha,w in ((64,"39101d",222,7),(64,"f33b2c",252,5),
                           (64,"fff5a2",239,2),(57,"ff7750",204,2)):
        d.line(ring(r,0,2*pi),color(code,alpha),w)
    for side in (-1,1):
        for i in range(-2,3):
            a=side*(pi/2-i*.47)
            r=27 if i==1 else 39 if i==-1 else 47
            tip=p(a-.094*side,r)
            base=p(a,55)
            l=p(a+.135*side,57)
            mid=p(a+.031*side,r+11)
            right=p(a-.135*side,57)
            d.polygon((l,base,right,tip,mid),color("832234",220),color("ff7956",247),2)
            d.polygon((l,base,tip),color("ff914e",250))
            d.line((l,mid,tip),color("fff6ad",248),2)
            d.line((p(a-.12,68),p(a+.12,68)),color("ff8961",214),2)
        d.polygon([p(0,49),p(.18*side,31),p(0,8)],color("fe4f47",218))
    return im


def talon():
    im=Image.new("RGBA",(80,32))
    d=ImageDraw.Draw(im)
    ps=[(3,10),(19,12),(45,9),(62,3),(79,2),(72,12),(59,21),(32,24),(15,19)]
    d.polygon(ps,color("ad397f",190),color("ff585f",225))
    d.polygon([ps[0],ps[1],ps[2],ps[4],(49,16)],color("ffbe67",232))
    d.polygon([ps[4],ps[5],(51,17)],color("ff8e31",251))
    d.line(ps[:5],color("fff8e2",248),3)
    d.line([ps[0],ps[8],(60,20)],color("ff6745",203),1)
    return im


def paint(sprites):
    sprites.update(maw=stamp(),fanglit=talon())


def sounds():
    import numpy as np
    from music import time, env, noise, phase, step, TAU
    from resonance import start_bank
    from eastwind import close

    r=start_bank(30135)
    t=time(.498)
    # The upper and lower teeth meet a few milliseconds apart.
    x=noise(t,267,3021)*env(t,.0,.003,.035)
    x+=noise(t,2815,9010)*env(t,.012,.0013,.017)*.74
    for at,f in ((.002,314.),(.016,490.),(.036,157.)):
        x+=np.sin(phase(f*(1.+.41*np.exp(-147.*np.maximum(t-at,0)))))*env(t,at,.001,.031)*1.56
    for h in (591.,1164.,1925.,2871.,4208.):
        x+=np.cos(TAU*t*h)*env(t,r.uniform(.004,.023),.0014,r.uniform(.015,.083))*.27
    x+=np.sin(phase(101.+173.*np.exp(-22.*t)))*env(t,.015,.006,.064)
    close("gnash",x,-21.5,.249)
    # Paired pads, then a short dry skid.
    x=noise(t,196,1081)
    x*=env(t,.0,.002,.025)+.84*env(t,.036,.003,.034)
    x+=np.sin(phase(91.+96.*np.exp(-55.*t)))*env(t,.0,.005,.054)
    x+=noise(t,1065,4412)*env(t,.034,.028,.052)*.39
    for j in range(12):
        at=r.uniform(.037,.214)
        x+=noise(t,934,3092)*env(t,at,.001,r.uniform(.004,.014))*.217
    close("scuff",x,-23.9,.27)
    # Rush of wind, with a quartz resonance under the flutter.
    t=time(.391)
    x=noise(t,172,751)*env(t,.0,.071,.047)
    x+=noise(t,715,3147)*env(t,.03,.067,.067)*.35
    for f in (418.,625.,946.):
        x+=np.sin(phase(f*(1.17-.34*step(t/.193))))*env(t,.0,.053,.088)*.216
    close("sail",x,-23.8,.22)


if __name__=="__main__":
    sounds()
