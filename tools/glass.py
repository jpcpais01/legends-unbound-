"""Foley made from the modes of flat glass, turbulent air and bent metal."""
import numpy as np
from music import time, env, noise, phase, TAU, step
from resonance import start_bank
from eastwind import close


def glass(t,d,f,duration,c):
    out=np.zeros_like(t)
    for k,(ratio,mass) in enumerate([(1.,.79),(1.603,.43),(2.123,.24),(2.721,.13),
                                     (3.716,.089),(5.045,.063),(7.13,.027)]):
        freq=f*ratio
        tail=env(t,d+c.uniform(.0,.0011),.0029,duration/(1+.24*k))
        tone=np.sin(t*TAU*freq)+.48*np.sin(t*TAU*(freq+k*1.94+.71))
        out+=tone*tail*mass
    return out


def shutters():
    c=start_bank(1892663)
    t=time(1.81)
    spring=noise(t,172,1401)
    curve=step((t-.03)/.531)
    breath=env(t,.0,.22,.22)
    low=phase(47.+56.*curve)
    x=(np.sin(low)+.62*np.sin(low*3.18)+spring*.29)*breath
    x+=noise(t,233,1651)*env(t,.055,.037,.13)*.161
    # Leading and fillets seat in succession on the base of each leaf.
    chatter=noise(t,600,3721)
    for j in range(16):
        d=.088+.043*j+c.uniform(-.019,.011)
        f=c.uniform(421.,1157.)
        x+=glass(t,d,f,c.uniform(.07,.18),c)*(.56+.38*(1.-abs(j-9)*.1))
        x+=chatter*env(t,d,.00057,.018)*.143
    x+=glass(t,.541,361.,.417,c)*1.07
    x+=spring*env(t,.579,.005,.14)*.23
    close("panes",x,-21.6,.6)


def launch():
    c=start_bank(1892643)
    t=time(.854)
    sweep=(step(t/.074)-step((t-.064)/.191))**1.3
    x=noise(t,113.,1931.)*sweep*.41
    x+=noise(t,1703.,6274.)*sweep*.16
    x+=np.sin(phase(1203.-973.*step(t/.204)))*sweep*.25
    x+=np.sin(phase(198.-134.*step(t/.12)))*env(t,.0,.0036,.09)
    x+=glass(t,.018,917.,.154,c)*.91
    x+=glass(t,.043,1465.,.083,c)*.46
    close("splinter",x,-20.4,.34)


def wheel():
    c=start_bank(1962032)
    t=time(1.612)
    curve=step(t/.97)
    x=glass(t,.012,228.,.36,c)*1.14
    x+=glass(t,.112,895.,.18,c)*.39
    whirr=noise(t,174.,1268.)*.37+.11*noise(t,1384.,3917.)
    # Acceleration through the midpoint mirrors the sweep in regalia.gd.
    spin=.422*np.clip(t/.938,.0,1.)+.578*step(t/.938)
    motor=phase(62.+54.*np.sin(curve*np.pi))
    whoosh=.55+(.5+.5*np.sin(spin*TAU*1.89+2.7))**2.5
    x+=(whirr+.69*np.sin(motor)+.17*np.sin(motor*3.071))*whoosh*step(t/.137)*(1.-step((t-.77)/.363))
    x+=noise(t,86.,331.)*env(t,.017,.024,.15)
    for j in range(25):
        d=.88*j/24.+c.uniform(.0,.02)
        x+=whirr*env(t,d,.0034,.017)*c.uniform(.31,1.16)
    x+=glass(t,.913,489.,.123,c)*.24
    close("spin",x,-19.7,.32)


if __name__=="__main__":
    shutters()
    launch()
    wheel()
