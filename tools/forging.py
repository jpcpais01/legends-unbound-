"""Foley for the three cuts, answer and discharge of the two found blades."""
import numpy as np
from music import time, env, noise, phase, step, TAU
from resonance import start_bank
from eastwind import close
from tempered import gust


def pour(t,at,mass,duration):
    # Narrow air jet through the basket guard. A fine, beating overtone
    # hangs on for a moment when the leading edge changes direction.
    x=np.zeros_like(t)
    for partial,weight in zip((1.,1.014,1.63,2.38,4.27),(.17,.142,.08,.063,.029)):
        x+=np.sin(TAU*t*mass*partial)*env(t,at,.007,duration/(.72+.21*partial))*weight
    return x


def glass():
    for j,key in enumerate(["needle","curl","unwind","riposte"]):
        c=start_bank(3307+178*j)
        t=time([.376,.441,.611,.633][j])
        moment=[.064,.065,.078,.082][j]
        width=[.037,.044,.058,.052][j]
        v=(t-moment)/width
        lift=[1355.,609.,811.,1617.][j]
        shift=[-946.,705.,-559.,-1011.][j]
        f=lift+shift*step(t/(moment*1.72))+19.*np.sin(t*56.)
        fleck=np.sin(phase(f))*.23+noise(t,1394,5592)*.38+noise(t,308,1395)*.81
        rush=np.exp(-1.3*(v+.07)**2)*fleck+noise(t,92,357)*np.exp(-.96*(v-.37)**2)*.69
        rush*=step(t/.012)
        x=rush+pour(t,moment-.031,[1413.,861.,764.,1169.][j],.092)
        if j==3:
            x+=noise(t,159,684)*env(t,.018,.024,.038)*.81
            x+=np.sin(phase(903+1643*step(t/.191)))*env(t,.036,.03,.041)*.17
        for k in range(5+j*3):
            y=c.uniform(.065,.237)
            x+=np.sin(phase(c.uniform(2124,6082)*(1.+.25*step((t-y)/.016))))*env(t,y,.001,.005)*.047
        close(key,gust(t,x,key),[-23.2,-23.8,-23.9,-22.3][j],.24)

    t=time(.573)
    c=start_bank(9567)
    x=noise(t,376,1254)*env(t,.0,.029,.063)+noise(t,1621,4651)*env(t,.015,.022,.059)*.7
    for i in range(32):
        at=c.uniform(.017,.244)
        p=phase(c.uniform(513.,2855.)*(1.+.6*step((t-at)/.016)))
        x+=np.sin(p)*env(t,at,.002,c.uniform(.003,.012))*.32
    x+=pour(t,.046,1704.,.097)
    close("ripple",x,-27.8,.33)


def keel():
    for j,key in enumerate(["cleave","hew","plunge","stormturn"]):
        c=start_bank(128624+3*j)
        t=time([.581,.524,.761,.695][j])
        center=[.081,.075,.082,.093][j]
        u=(t-center)/[.063,.055,.070,.062][j]
        # The near edge drives a short puff and a descending tone.
        s=step((t-.012)/(center*1.63))
        f=[677.,247.,875.,532.][j]+[-491.,683.,-768.,-404.][j]*s
        form=phase(f)
        air=noise(t,79,393)*.9+noise(t,473,1338)*.6+.26*np.sin(form)
        tip=noise(t,2404,7839)*.26+.23*np.sin(phase(2104.-1307*s))
        x=(air*np.exp(-.87*(u-.21)**2)+tip*np.exp(-1.69*(u+.19)**2))*step(t/.013)
        x+=pour(t,center*.76,[713.,523.,278.,619.][j],.143)
        x+=env(t,center,.017,.068)*(.35*np.sin(phase(139-76*step(t/.214))))
        if j>=2:x+=noise(t,64,351)*env(t,.06,.021,.081)*.69
        for i in range(10+2*j):
            at=c.uniform(.057,.278)
            x+=noise(t,2177,7123)*env(t,at,.0009,.006)*c.uniform(.039,.124)
        close(key,gust(t,x,key),-22.5,.28)

    t=time(1.235)
    c=start_bank(926413)
    x=noise(t,48,171)*env(t,.017,.018,.198)
    x+=noise(t,158,686)*env(t,.008,.024,.096)
    x+=np.sin(phase(167.-112*step(t/.16)))*env(t,.0,.008,.117)*.67
    for s in [.004,.061,.123]:
        x+=noise(t,1099,8756)*env(t,s,.00053,.012)*.61
        x+=noise(t,276,1507)*env(t,s,.0014,.029)*.92
    for i in range(84):
        t0=c.uniform(.0,.413)
        burst=env(t,t0,.00048,.0026)
        freq=c.uniform(1316.,5354.)
        x+=np.sin(t*TAU*freq)*burst*(.61-t0)
    x+=pour(t,.03,440.,.18)
    close("tempest",x,-24.83,.41)


if __name__=="__main__":
    glass()
    keel()
