"""Wind, tension in the chains and Oryn's two-part call.
The same offline instrument bank feeds the score and the other rooms."""
import numpy as np
from music import time, env, step, noise, phase, TAU
from resonance import start_bank
from eastwind import close


def breath():
    rand=start_bank(87731)
    t=time(3.14)
    # A gentle, air-driven diphthong over a low, pitched hum, with a
    # narrow overtone which stays audible through a small speaker.
    # The answer starts midway through the first breath, drifting down
    # in small steps and slipping into a higher, clearer register.
    up=step(t/.33)
    bend=step((t-.35)/.8)
    hum=phase(108.+17.*up-23.*bend+1.6*np.sin(t*21.))
    low=step((t-1.42)/.55)
    drift=noise(t,3,7)*11.
    song=phase(322.+94.*up-241.*bend+13.*np.sin(t*13.7)+drift)
    breathy=(.65*np.sin(song)+.094*np.sin(song*2.013)+.123*np.sin(song*3.1))
    voice=(breathy+.062*noise(t,216,2124))*env(t,.0,.165,.681)*step((1.63-t)/.52)
    y=phase(596.-270.*step((t-.67)/.79)+80.*low+9.7*np.sin(t*17.)+drift)
    last=phase(239.+112.*low-87.*step((t-1.85)/.62)+4.*np.sin(t*18.7))
    x=voice+.23*np.sin(hum)*env(t,.08,.28,.97)
    x+=(np.sin(y)+.07*np.sin(2.01*y))*env(t,.67,.31,.334)*.63
    x+=np.sin(last)*env(t,1.3,.33,.41)*.37
    x+=noise(t,61,479)*env(t,.0,.13,.61)*.25
    close('skycall',x,-23.6,.57)
    t=time(1.34)
    x=noise(t,67,133)*env(t,.17,.182,.148)
    x+=noise(t,174,925)*env(t,.0,.244,.193)*.74
    x+=noise(t,1560,5060)*env(t,.12,.342,.21)*.27
    for i in range(11):
        b=rand.uniform(.16,.39)
        x+=noise(t,363+22*i,1620+126*i)*env(t,b,.019,.082)*.39
    x+=np.sin(phase(51.+53.*np.exp(-5.4*t)))*env(t,.09,.16,.21)*.73
    close('unfurl',x,-21.6,.32)
    t=time(.894)
    x=noise(t,61,243)*env(t,.0,.046,.16)
    x+=noise(t,151,2262)*env(t,.023,.072,.077)*1.12
    x+=noise(t,2106,7130)*env(t,.015,.1,.197)*.46
    x+=np.sin(phase(41.+72.*np.exp(-t*10.4)))*env(t,.071,.016,.176)*.52
    for j in [231.,411.,648.]:
        freq=j*(1.71-1.04*step(t/.27))
        x+=np.sin(phase(freq))*env(t,.015,.036,.16)*.087
    close("dive",x,-20.3,.29)


def hardware():
    rand=start_bank(480611)
    t=time(1.53)
    x=noise(t,130,5600)*env(t,.04,.007,.063)
    x+=np.sin(phase(70+108*np.exp(-17.*t)))*env(t,.063,.01,.16)*.91
    for j in range(21):
        u=rand.uniform(.007,.38)**1.43
        f=rand.uniform(519,1826)
        for k,r in enumerate([1.,1.673,2.117,3.713]):
            x+=np.sin(TAU*f*r*t)*env(t,u,.002,rand.uniform(.083,.32))*.29/(1.+j*.18+k*.56)
        x+=noise(t,2911,7311)*env(t,u,.003,.022)*.67
    x+=noise(t,125,1243)*env(t,.112,.021,.12)*.88
    close("unfasten",x,-21.8,.63)
    t=time(1.26)
    up=step(t/.816)
    x=noise(t,79,249)*env(t,.0,.24,.46)
    for j,f in enumerate([128.,256.,387.,518.,772.,1307.]):
        y=phase(f*(1.+.45*up+.019*np.sin((27.+.34*j)*t)))
        x+=np.sin(y)*(.43-.29*j/6.)*env(t,.023*j,.361,.32)*step((.904-t)/.113)
    for j in range(9):
        delay=.023*j+rand.uniform(.0,.11)+.047*j
        x+=noise(t,578,3353)*env(t,delay,.011,.036)*.38
    close("strained",x,-23.,.46)
    t=time(1.06)
    sweep=step(t/.17)
    x=noise(t,1384,5412)*env(t,.01,.054,.084)*.35
    x+=noise(t,166,584)*env(t,.0,.029,.087)*.24
    for j in range(3):
        x+=np.sin(phase((573.+j*138.)*(2.18-1.14*sweep-.43*step(t/.262))))*env(t,.024*j,.012,.124)*.18
    for i,base in enumerate([736.,984.,1479.,2425.]):
        x+=np.sin(t*base*TAU+.35)*env(t,.004+i*.019,.0043,.157-i*.018)*(.123-i*.028)
    close("fling",x,-24.4,.51)


def tempest():
    rand=start_bank(614046)
    t=time(1.08)
    swell=step(t/.75)
    x=noise(t,124,659)*env(t,.0,.49,.272)
    x+=noise(t,1145,5349)*env(t,.08,.51,.31)*.35
    for k in range(74):
        delay=.006+rand.uniform(.0,.82)
        voice=np.sin(TAU*t*rand.uniform(910.,2399.))
        x+=(voice+noise(t,664,11600))*env(t,delay,.001,rand.uniform(.002,.013))*.24*swell
    x+=np.sin(phase(178+128*swell+3.*np.sin(87*t)))*env(t,.05,.38,.28)*.21
    close('static',x,-22.,.21)
    t=time(1.16)
    x=noise(t,434,7424)*env(t,.0,.003,.037)*1.3
    x+=noise(t,172,2448)*env(t,.005,.021,.132)*.99
    x+=noise(t,53,233)*env(t,.034,.018,.197)*1.14
    x+=noise(t,53,149)*env(t,.119,.078,.32)*.76
    for j in range(30):
        delay=rand.uniform(.0,.39)**1.24
        x+=noise(t,417,rand.uniform(1324,5317))*env(t,delay,.002,.013)*.34*(1.-delay)
    x+=np.sin(phase(49.+134.*np.exp(-17.*t)))*env(t,.015,.016,.13)*.64
    close('strike',x,-22.3,.64)


if __name__=="__main__":
    breath()
    hardware()
    tempest()
