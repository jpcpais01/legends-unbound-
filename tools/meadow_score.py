"""A 24-bar pastoral in D, with a matching three-bell peal and meadow ambience."""
import numpy as np
from scipy.signal import fftconvolve
from soundtrack import R, encode, peak, fade, loop_mix, filt, decode

rng = np.random.default_rng(152)
beat = .72
duration = 24*4*beat
music = np.zeros((round(R*duration),2))
def hz(note):
    return 440*2**((note-69)/12)

def note(m,start,length,voice,gain,pan):
    t = np.arange(round(length*R))/R
    f = hz(m)
    a = 2*np.pi*f*t
    if voice=='harp':
        tone = sum(np.sin(a*n*(1+.00007*n*n))*v*np.exp(-t*(1.3+.8*n))
                   for n,v in enumerate([0,1,.39,.2,.08,.04]) if n)
        tone += .021*rng.normal(size=len(t))*np.exp(-46*t)
        env = .004
    elif voice=='reed':
        phase = a+.13*np.sin(32*t)*(1-np.exp(-6*t))-.55*(1-np.exp(-31*t))
        tone = np.sin(phase)+.18*np.sin(phase*2)+.066*np.sin(phase*3)
        tone += .06*filt(rng.normal(size=len(t)),[1200,4800],'bandpass')
        tone *= .81+.16*np.sin(t*5)
        env = .14
    else:
        tone = np.zeros(len(t))
        for drift in [-.0032,0,.0036]:
            phase = a*(1+drift)+rng.uniform(0,6)+.19*np.sin(27*t+rng.uniform(0,6))
            for i in range(1,8):
                tone += np.sin(phase*i)*i**(-1.29)/2.8
        env=.75
    out = fade(tone,env,min(length*.4,.92 if voice=='bow' else .33))*gain
    idx = (round(start*R)+np.arange(len(t)))%len(music)
    music[idx]+=out[:,None]*np.sqrt([1-pan,1+pan])

chords=[[38,45,54,57,64],[33,45,52,61,64],[35,42,50,57,62],[31,43,50,59,62],
        [40,47,55,59,66],[38,45,54,57,62],[31,43,50,57,59],[33,45,52,59,64]]
melody=[[],[],[(69,1.5),(71,.5),(74,2)],[(76,1),(74,3)],[(71,2.5),(69,1.5)],
        [(66,2),(64,.5),(62,1.5)],[],[(64,2),(69,2)],
        [(74,3),(76,1)],[(73,1.5),(69,.5),(64,2)],[],[(67,1),(69,1),(71,2)],
        [(76,2),(78,1),(76,1)],[(74,3.8)],[],[],
        [(66,1),(69,1),(74,2)],[(73,1),(69,3)],[(71,3),(66,1)],[(67,3),(69,1)],
        [(64,2),(67,2)],[(66,2),(62,2)],[],[]]
for bar,phrase in enumerate(melody):
    ch=chords[bar%8]
    start=bar*4*beat
    for i,m in enumerate(ch):
        note(m,start-.36,beat*4+1.24,'bow',[.19,.10,.11,.08,.054][i],[-.13,.53,-.42,.34,-.6][i])
    for j,k in enumerate([0,1,3,2,4,3,2,1] if bar%2==0 else [1,2,4,3,1,3]):
        note(ch[k]+12,start+j*beat/2+rng.uniform(-.015,.015),2.3,'harp',.23 if j%4==0 else .145,.35-.1*k)
    for m,n in phrase:
        note(m,start,n*beat+.08,'reed',.225,-.16)
        start+=n*beat
for i in range(2):
    t=np.arange(3*R)/R
    ir=filt(rng.normal(size=len(t))*np.exp(-t*2.7),5800,'lowpass')
    ir[:int(.04*R)]=0
    ir*=.68/np.linalg.norm(ir)
    wet=fftconvolve(music[:,i],ir)
    music[:,i]+=wet[:len(music)]
    music[:len(ir)-1,i]+=wet[len(music):]
encode('sunmeads',music*.73/peak(music),loop=True)

for i,m in enumerate([62,66,69]):
    t=np.arange(R*6)/R
    bell=sum(v*np.sin(2*np.pi*t*hz(m)*k)*np.exp(-t*(.68+.21*k)) for k,v in
             [(.5,.4),(1,1),(1.003,.24),(1.195,.25),(1.5,.18),(2,.56),(2.66,.19),(3.04,.22),(4.1,.2),(5.4,.15)])
    bell+=.15*rng.normal(size=len(t))*np.exp(-69*t)
    encode('peal'+str(i),fade(bell,.002,1)*.84/peak(bell))

leaves = decode('leaves')
wind = decode('wind')
t=np.arange(R*21)/R
hiss=filt(rng.normal(size=len(t)),[1200,11000],'bandpass')
gusts=(.57+.22*np.sin(t*1.03)+.18*np.sin(t*2.23))
grain=np.resize(leaves,len(t))*.25/peak(leaves)+.1*np.resize(wind,len(t))/peak(wind)+.04*hiss*gusts
grain=loop_mix(grain,2*R)
encode('rye',grain*.57/peak(grain),loop=True)
for i in range(3):
    call=np.zeros(R*3)
    for j in range(4+i):
        at=int((.12+j*.21+(.63 if j>=2 else 0))*R)
        t=np.arange(round(R*rng.uniform(.09,.2)))/R
        f=2100+240*i+480*np.sin(19*t+j*.53)+340*np.sin(36*t)+70*np.sin(204*t)
        a=2*np.pi*np.cumsum(f)/R
        call[at:at+len(t)]+=fade(np.sin(a)+.11*np.sin(a*2),.026,.061)
    encode('lark'+str(i),call*.35)
