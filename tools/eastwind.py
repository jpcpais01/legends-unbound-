"""An original carillon, shallows and rigging, made with the game's
existing physical synthesis and space. Run python3 tools/eastwind.py."""
from scipy import signal
from scipy.io import wavfile
import numpy as np
from music import time, env, step, hz, stereo, room, reflect, write, noise, phase, FS, OUT, TAU
from resonance import start_bank, circle


def close(name,x,db,wet=.33):
    # A short early reflection and a diffuse stereo tail for interface
    # responses, mono tails for spatial voices. PCM after the offline bake.
    ir=room(2.5,351)
    if x.ndim==1:
        x=x+signal.oaconvolve(x.astype('f'),ir.mean(axis=1))[:len(x)]*wet
    else:
        x=x+reflect(x,ir)*wet
    x=x*(10**(.05*db)/np.sqrt(np.mean(x*x)))
    ramp=step(np.arange(len(x),0,-1)/(FS*.083))
    out=.86*np.tanh(x/.83)*(ramp[:,None] if x.ndim==2 else ramp)
    y=signal.resample_poly(out,320,441,axis=0)
    assert np.abs(y).max()<1.
    wavfile.write(OUT/(name+'.wav'),32000,np.rint(y*32767.).astype('<i2'))


def chimes():
    r=start_bank(293143)
    # Modes of a rubbed bronze shell. Each tongue has its own mass and a
    # slightly different set of upper partials. The paired hum dies last.
    t=time(3.24)
    def chime(t,f,i):
        x=np.zeros(len(t))
        for k,(ratio,duration,weight) in enumerate([
             (.501,1.08,.24),(1.,.96,.79),(1.198,.48,.21),(1.503,.54,.27),(2.003,.65,.49),
             (2.632,.37,.22),(3.048,.39,.195),(3.91,.298,.117),(5.09,.27,.11),(7.13,.22,.052),
             (8.97,.098,.033),(11.34,.073,.018)]):
            base=f*(ratio+.0011*i*(k-1))
            amp=env(t,.011,.0039+.0002*k,duration*(1.-i*.068))
            shape=np.sin(TAU*base*t)+.43*np.sin(TAU*(base+.49+.14*k)*t+.12)
            x+=shape*amp*weight
        x+=noise(t,230,2180)*env(t,.009,.0014,.014)*.38
        x+=noise(t,2210,8710)*env(t,.012,.002,.006)*.14
        x+=np.sin(t*TAU*(142+35*i))*env(t,.0,.0017,.049)*.37
        return x
    for j,key in enumerate(['alba','petal','foam']):
        close(key,chime(t,hz([62,65,69][j]),j),-22.1,.49)
    # The answer blooms outwards to both sides of the well.
    x=np.zeros((len(t),2))
    for j,p in enumerate([50,57,62,69,76]):
        tone=chime(t,hz(p),1)
        delay=int((.06 if j==0 else .19+.089*j)*FS)
        x[delay:]+=stereo(tone[:-delay]*(.84-.087*j),r.uniform(-.55,.55))
    close('song',x,-23.,.79)


def bubble(t,at,f,r):
    u=t-at
    length=r.uniform(.006,.026)
    tone=TAU*f*u*(1.+u*r.uniform(4.5,21.5))
    return np.sin(tone)*env(t,at,.0019,length)


def shore():
    r=start_bank(10225)
    t=time(.49)
    for j,key in enumerate(['wade','wade2','wade3']):
        x=noise(t,118,804)*env(t,.0,.014,.026)*.42
        x+=noise(t,661,3213)*env(t,.012,.008,.039)*.27
        x+=noise(t,967,6073)*env(t,.039,.041,.067)*.15
        for k in range(22):
            x+=bubble(t,r.uniform(.008,.127+.004*j),r.uniform(280.,2490.),r)*r.uniform(.018,.083)
        close(key,x,-26.9,.27)


def atmosphere(name,duration,seed,wet):
    # Long seamless tails. The right side at Bellwater carries the water
    # tipping into the abyss. The Wreck has an intermittent rope flutter,
    # low thunder and the hull creaking as it rises against the anchor.
    r=start_bank(seed)
    t=time(duration+1.)
    out=np.zeros((len(t),2),'f')
    def wave(rate,amp):
        return 1.+amp*np.sin(t*rate+TAU*r.random())
    for side in (-.79,.79):
        x=noise(t,93,430)*.17*wave(1.33,.27)
        if name=='bellwater':
            x+=noise(t,620,1480)*.183*wave(.73,.18)
            x+=noise(t,2810,5900)*.083*wave(.6,.11)
            x+=noise(t,300,450)*.044*wave(1.7,.67)
            x*=1.+side*.23
            u=time(.17)
            for _ in range(631):
                at=r.uniform(.03,duration+.97)
                chirp=bubble(u,.0,r.uniform(270.,3321.),r)
                circle(out,at,stereo(chirp*r.uniform(.02,.48),r.uniform(-.8,1.)))
        else:
            x+=noise(t,55,131)*.41*wave(.43,.58)
            x+=noise(t,1193,2600)*.061*wave(.77,.73)
            x+=noise(t,310,530)*.099*wave(1.2,.36)
            x+=noise(t,2700,4000)*.039*wave(1.1,.6)
            for j in [1.71,6.45,12.41]:
                at=j+r.uniform(-.9,.9)
                glide=wave(6.11,.039)*wave(1.41,.03)
                f=r.uniform(117,258)*glide
                x+=(np.sin(phase(f))*.31+noise(t,90,940)*.21)*env(t,at,.33,.32)
                x+=noise(t,75,240)*env(t,at+.41,.035,.15)*.71
            x+=noise(t,40,120)*env(t,8.2,.19,.78)*1.3
        out+=stereo(x,side)
    splice=step(time(1.))[:,None]*np.pi*.5
    n=len(splice)
    out[:n]=out[:n]*np.sin(splice)+out[-n:]*np.cos(splice)
    x=out[:-n]
    write(name,x+wet*reflect(x,room(2.87,seed+511),True),-22.,4)


if __name__=="__main__":
    chimes()
    shore()
    atmosphere('bellwater',17.,2206,.39)
    atmosphere('hull',19.,1108,.43)
