"""A fox's breath, soft yip and the clapper of a silver collar."""
import numpy as np
from music import time, env, noise, phase, TAU, step
from resonance import start_bank
from eastwind import close

def rustle():
    r=start_bank(119731)
    t=time(1.05)
    x=noise(t,351,993)*env(t,.018,.036,.087)*.34
    rustle=noise(t,1648,7184)
    for k in range(36):
        x+=rustle*env(t,r.uniform(.008,.23),r.uniform(.001,.008),r.uniform(.011,.026))*.17
    for i,base in enumerate([1783.9,2722.3,4692.6,6609.]):
        roll=.01*i
        tone=np.sin(t*base*TAU)+.36*np.sin((base+5.73)*TAU*t)
        x+=tone*env(t,.197+roll,.002,.115-i*.021)*(.42-.11*i)
        x+=tone*env(t,.296+roll,.001,.137-i*.028)*(.15-.028*i)
    close('stir',x,-29.,.35)


def greet():
    start_bank(61083)
    t=time(3.21)
    # A two-part call. Follow the glissando with a throat formant
    # and a little chiff. The tail of the bell hangs in the garden.
    breath=noise(t,580,2077)
    noise_floor=noise(t,88,460)
    x=noise_floor*env(t,.014,.028,.19)*.17
    for start,length,hz,amount in [(.042,.269,478.,.83),(.378,.119,534.,.49)]:
        u=(t-start)/length
        e=step(u*5.)*step((1.-u)*2.8)
        f=hz+129.*np.sin(np.clip(u,0.,1.)*np.pi)+5.*np.sin(53.*t)
        f+=27.*np.sin(21.*t)+noise_floor*17.
        w=phase(f)
        call=np.sin(w)*.73+np.sin(2*w+.2)*.34+np.sin(3*w+.71)*.4
        call+=np.sin(4*w-.7)*.13+np.sin(5*w-.44)*.12
        x+=e*amount*(call+.35*breath)
        x+=breath*.076*env(t,start-.02,.02,.14)
    for i,base in enumerate([1174.66,1760.,2369.,2936.66,4689.,6127.]):
        onset=.25+i*.032
        tint=np.sin(TAU*base*t)+.26*np.sin(TAU*(base+1.69)*t)
        x+=tint*env(t,onset,.006+.003*i,.674-.089*i)*.31/(1.+i*.41)
        x+=tint*env(t,onset+.192,.044,.85-i*.109)*.13/(1.+i*.51)
    close("nuzzle",x,-26.4,.74)

if __name__=="__main__":
    rustle()
    greet()
