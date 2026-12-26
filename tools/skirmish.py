"""Spatial sounds for an encounter with the Order's outriders."""
import numpy as np
from music import time, env, noise, phase, step, TAU
from resonance import start_bank
from eastwind import close
from tempered import strike, texture, add


def buckler():
    r=start_bank(2913)
    t=time(.745)
    # First the cup rings, then the mounting gives, showering glass
    # onto the court at the end of the short ballistic flight.
    y=noise(t,117,1297)*env(t,.0,.0013,.036)
    y+=noise(t,2815,6873)*env(t,.0,.001,.012)*.59
    y+=np.sin(phase(93.+178.*np.exp(-134*t)))*env(t,.0,.001,.064)*1.27
    for freq,width,amp in [(327.,.07,.51),(463.,.081,.48),(682.,.18,.37),
                           (783.,.16,.22),(1502.,.09,.17),(2294.,.056,.08)]:
        n=freq*t+.054*(1.-np.exp(-254.*t))
        y+=amp*np.sin(n*TAU)*env(t,.001,.0016,width)
    ring=noise(t,874,8465)
    for count,lo,hi in [(20,.014,.134),(24,.264,.51)]:
        for i in range(count):
            at=r.uniform(lo,hi)
            f=r.uniform(1032.,4272.)
            tone=.71*np.sin(TAU*f*t)+.47*np.sin(TAU*f*1.614*t)
            tone+=ring*.91*env(t,at,.0008,.009)
            y+=tone*env(t,at,.0006,r.uniform(.004,.029))*.31*(1.-at)
    close("buckler",strike(t,y,"buckler"),-22.6,.24)


def bind():
    # A full edge struck by the ridge of another blade. The bright
    # nick moves along the steel, then two partials beat as they ring out.
    start_bank(10471)
    t=time(.633)
    y=.72*noise(t,123.,1371.)*env(t,.0,.001,.031)
    y+=np.sin(phase(101.+264.*np.exp(-112*t)))*env(t,.0,.002,.055)
    for hz,vol,sustain in ((355.,.45,.074),(749.,.38,.094),(1306.,.27,.146),
                           (1312.,.145,.136),(2389.,.16,.124),(3957.,.14,.097)):
        y+=vol*np.sin(phase(hz*(1.+.037*np.exp(-124*t))))*env(t,.004,.001,sustain)
    y=add(y,texture(t,'iron',.007,1.08,113.,10457.,.259),1.52)
    y=add(y,texture(t,'tempered',.026,1.31,1347.,9212.,.166),.47)
    y=add(y,texture(t,'deep',.075,-.88,368.,3011.,.165),.18)
    close('bind',y,-23.9,.26)


def calling():
    # A distant whisper finds a pitch. As the leaves flare apart,
    # one of three different mechanisms settles onto the platform.
    for i,name in enumerate(("silkwake","lockstep","quartz")):
        r=start_bank(1127+i*83)
        t=time(.847)
        n=step(t/.231)
        t0=.278
        base=[395.,143.,261.][i]
        x=noise(t,358,1467)*env(t,.0,.144,.082)*.27
        x+=np.sin(phase(base*(.71+.29*n+.08*np.sin(t*21.))))*env(t,.02,.15,.077)*.43
        x+=noise(t,64,334)*env(t,t0,.007,.052)*.71
        for h,w in zip((1.,1.04,1.732,2.4,3.54,4.36),(.44,.37,.31,.21,.122,.082)):
            x+=w*np.sin(phase(base*h*(.89+.11*n)))*env(t,.12,.099,.071)
        for k in range(13):
            at=r.uniform(.09,.446)
            f=r.uniform(1264.,5331.)
            x+=np.sin(f*TAU*t)*env(t,at,.0018,r.uniform(.011,.024))*.065
        if i==0:
            wings=1.+.69*np.sin(phase(18.-13.*step((t-.271)/.44)))
            x+=noise(t,771.,3783.)*wings*env(t,.197,.064,.125)*.21
        elif i==1:
            for at,gain in ((.196,.51),(.284,1.),(.36,.34)):
                x+=noise(t,191,1694)*env(t,at,.001,.038)*gain
                for h in (233.,397.,861.,1035.,2319.):
                    x+=np.sin(TAU*h*t)*env(t,at,.0017,.082)*gain*.31
        else:
            x+=noise(t,713.,6206.)*env(t,.252,.013,.046)*.33
            x+=np.sin(phase(283.-199.*step((t-.271)/.174)))*env(t,.265,.022,.095)*.38
            for j in range(21):
                when=r.uniform(.22,.367)
                x+=noise(t,1236.,5760.)*env(t,when,.0004,.007)*.43
        close(name,x,-24.3,.46)


if __name__=="__main__":
    calling()
    buckler()
    bind()
