"""Bake the offline bank from our ElevenLabs masters. No network or API key."""
from pathlib import Path
import subprocess as sp
import numpy as np
from scipy import signal

SRC = Path(__file__).parent / 'masters'
DEST = Path('audio')
DEST.mkdir(exist_ok=True)
R = 32000
rng = np.random.default_rng(8143)


def decode(name, channels=1, rate=R):
    data = sp.check_output(['ffmpeg','-loglevel','error','-i',str(SRC/(name+'.mp3')),
                            '-ar',str(rate),'-ac',str(channels),'-f','f32le','-'])
    return np.frombuffer(data,'<f4').astype(float).reshape(-1,channels).squeeze()


def filt(x, freq, kind='highpass', rate=R):
    return signal.sosfilt(signal.butter(2,freq,kind,fs=rate,output='sos'),x,axis=0)


def rms(x):
    return max(1e-8,np.sqrt(np.mean(x*x)))


def peak(x):
    return max(1e-8,np.max(np.abs(x)))


def encode(name,x,rate=R,loop=False):
    assert np.isfinite(x).all() and peak(x)>.01, name
    path = DEST/(name+'.ogg')
    sp.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(rate),'-ac',str(x.ndim),
            '-i','-','-map_metadata','-1','-c:a','libvorbis','-q:a','5' if x.ndim==2 else '4',
            '-fflags','+bitexact',str(path)],input=x.astype('<f4').tobytes(),check=True)
    if loop:
        # Keep Godot's stable resource UID when rebuilding.
        meta = path.with_suffix('.ogg.import')
        if not meta.exists():
            meta.write_text('[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\nloop=true\n')


def loop_mix(x,n):
    # Equal power overlap, rotated to keep the attack away from the seam.
    t = np.linspace(0,np.pi/2,n).reshape((-1,)+(1,)*(x.ndim-1))
    seam = np.sin(t)*x[:n]+np.cos(t)*x[-n:]
    return np.concatenate([x[n:-n],seam])


def interlude(name,x,rate):
    """Answer the orchestral A section with a quieter variation on D–A–F–E."""
    beat = {'home':.75,'dawn':.75,'vault':1.}[name]
    n = round(rate*beat*32)
    y = np.zeros((n,2))
    choir = decode('choir',2,rate)
    # Overlap bowed/choral grains with a slow stereo drift and no rhythmic
    # transients. Reuse the opening harmony underneath the answering phrase.
    for i in range(-1,int(n/rate)+1):
        a = round((.64+.29*(i%7))*rate)
        grain = choir[a:a+2*rate]
        if i%2: grain = grain[::-1,::-1]
        grain = grain*np.hanning(len(grain))[:,None]
        lo,hi = max(0,i*rate),min(n,(i+2)*rate)
        y[lo:hi] += grain[lo-i*rate:hi-i*rate]
    y = filt(y,2900,'lowpass',rate)
    y *= .53/rms(y)
    melodies = {
        'home': [62,69,65,64, 62,57,60,62, 65,69,74,72, 69,65,64,62],
        'dawn': [74,69,65,64, 62,65,69,72, 74,77,76,69, 65,64,60,62],
        'vault':[50,57,53,52, 50,45,48,53, 57,60,58,53, 52,48,45,50]}
    t = np.arange(4*rate)/rate
    for i,midi in enumerate(melodies[name]):
        at = round((i*2+[0,.5,0,-.5][i%4])*beat*rate)
        f = 440*2**((midi-69)/12)
        # Three slightly detuned courses with progressively shorter harmonics.
        tone = np.zeros(len(t))
        for j in range(1,9):
            b = f*j*(1+.00009*j*j)
            env = np.exp(-t*(.86+.44*j))
            tone += (np.sin(2*np.pi*b*t)+.64*np.sin(2*np.pi*b*1.003*t))*env/j**1.25
        tone *= np.minimum(1,t/(.045 if name=='vault' else .006))
        for delay,pan,level in [(0,.33,.79),(.28,.65,.29),(.52,.21,.15),(.77,.74,.08)]:
            k = at+round(delay*rate)
            if k>=n: continue
            if i%2: pan = 1-pan
            part = tone[:n-k]*level
            y[k:k+len(part)] += part[:,None]*np.sqrt([pan,1-pan])
    # Work in the same acoustic space as the main cue.
    ir = np.random.default_rng(59).normal(size=(rate*2,2))*np.exp(-3.1*t[:rate*2,None])
    y += .005*signal.fftconvolve(y,ir,axes=0)[:n]
    y *= .69*rms(x)/rms(y)
    overlap = round(rate*1.4)
    ramp = np.linspace(0,np.pi/2,overlap)[:,None]
    return np.concatenate([x[:-overlap],x[-overlap:]*np.cos(ramp)+y[:overlap]*np.sin(ramp),y[overlap:]])


def score():
    rate = 44100
    for name in ['choir','home','dawn','vault','king','hollow']:
        x = filt(decode(name,2,rate),36,rate=rate)
        if name=='choir':
            x = x[:rate*5]
        else:
            x = x[:rate*(16 if name=='hollow' else 24)]
        if name in ['home','dawn','vault']:
            x = interlude(name,x,rate)
        # Measure gated integrated loudness before limiting peaks.
        meter = sp.run(['ffmpeg','-loglevel','info','-f','f32le','-ar',str(rate),'-ac','2',
                        '-i','-','-af','ebur128','-f','null','-'],input=x.astype('<f4').tobytes(),
                       stderr=sp.PIPE,check=True)
        lu = float(meter.stderr.decode().rsplit('I:',1)[1].split()[0])
        x *= 10**((-18.5-lu)/20)
        if name=='choir':
            # Leave a long sustain under slow loading, without MP3 encoder silence.
            x = loop_mix(x,int(.85*rate))
        else:
            x = loop_mix(x,int((.055 if name in ['king','hollow'] else 1.15)*rate))
        encode(name,.9*np.tanh(x/.9),rate,True)
    for name in ['leaves','wind','river','embers']:
        x = filt(decode(name),76)
        # Interleave two drifting layers so individual gusts don't repeat in lockstep.
        x = loop_mix(x,int(.5*R))
        a = np.tile(x,3)
        b = signal.resample(np.tile(x[::-1],4),len(a))
        bed = a+.29*b
        encode(name,bed*min(.075/rms(bed),.8/peak(bed)),loop=True)


def fade(x,attack=.002,tail=.03):
    ramp = np.arange(len(x))/R
    return x*np.minimum(1,ramp/attack)*np.minimum(1,ramp[::-1]/tail)


def place(x,delay):
    return np.pad(x,(round(delay*R),0))


def mix(*layers):
    y = np.zeros(max(map(len,layers)))
    for layer in layers:
        y[:len(layer)] += layer
    return y


def cut(name,speed=1.,length=.5,start=0.,reverse=False):
    x = sources[name][round(start*R):round((start+length*speed)*R)]
    if reverse: x = x[::-1]
    y = np.interp(np.arange(0,len(x),speed),np.arange(len(x)),x)
    y = fade(y,.001,min(.038,length*.24))
    return y/peak(y)


def noise(length,low,high):
    t = np.arange(int(length*R))/R
    n = filt(rng.normal(size=len(t)),[low,high],'bandpass')
    return n/peak(n)


def air(length,center,bright):
    t = np.arange(int(length*R))/length/R
    return fade(noise(length,140,bright)*np.exp(-22*(t-center)**2),.006,.015)


def drum(f=72,length=.29):
    t = np.arange(int(length*R))/R
    return fade(np.sin(2*np.pi*(f*t+1.6*(1-np.exp(-53*t))))*np.exp(-5*t/length))


def ring(f,length=.5):
    t = np.arange(int(length*R))/R
    y = sum(a*np.sin(2*np.pi*f*r*t)*np.exp(-t*(4+r)/length)
            for a,r in [(1,1),(.28,2.01),(.16,2.76),(.085,4.14)])
    return fade(y,.004,.03)


def chord(notes,gap=.066,length=.85):
    return mix(*(place(ring(440*2**((m-69)/12),length),i*gap) for i,m in enumerate(notes)))


def save(name,*layers):
    x = filt(mix(*layers),53)
    x = x[:np.flatnonzero(abs(x)>peak(x)*.002)[-1]+1]
    # Match the strongest 80 ms, not the entire tail of a reverb or chime.
    w = min(len(x),int(.08*R))
    cum = np.cumsum(np.r_[0,x*x])
    body = np.sqrt(np.max(cum[w:]-cum[:-w])/w)
    gain = min(.74/peak(x),.192/body)
    encode(name,.87*np.tanh(fade(x,.0006,.009)*gain/.87))


def weapons():
    # Blade air / resonant material / register / overtone / wind colour.
    designs = [
        ('steel','plate',1.14, 880,6400), ('axe','ice',.86, 1245,3200),
        ('bow','steel',1.18, 660,7200), ('axe','strike',.73, 147,1700),
        ('magic','arc',1.18,1174,5100), ('bow','bone',1.13,392,4200),
        ('steel','void',.82, 311,3700), ('axe','fire',.93,220,2200),
        ('steel','arc',1.32, 740,7900), ('void','magic',.75,185,1200),
        ('magic','ice',.94, 1568,6800), ('bow','magic',1.35,988,6100)]
    for i,(base,element,speed,n,colour) in enumerate(designs):
        handle = 'plate' if i%6<4 else base
        charge = cut(handle,speed,.12,.08,True)
        save('charge'+str(i),charge*.55,air(.12,.79,colour),
             .24*cut(element,1.3,.118,.15,True),.08*ring(n*.5,.12)[::-1])
        save('swing'+str(i),air(.155,.46,colour),.58*cut(base,speed,.157,.088),
             .08*ring(n*.74,.16)[::-1])
        save('release'+str(i),air(.21,.21,colour)*.55,
             .91*cut(base,speed,.31,.16 if base=='axe' else 0),
             .31*cut(element,speed,.33,.13 if element=='plate' else 0),
             (.17 if i%6>=4 else .06)*ring(n,.42))
        save('hit'+str(i),cut(element,speed,.39,.19 if element=='plate' else 0),
             .56*cut('strike',speed,.17),.15*ring(n*1.5,.37),.42*drum(87*speed))
    save('weight',drum(62,.42),.55*cut('strike',.69),.23*cut('arc',.59))
    save('crit',cut('steel',1.44),.3*chord([88,93],.04,.52))
    save('invoke',cut('void',1.9,.13,.58,True),air(.14,.81,5000))
    save('resonate',cut('magic',1.23,.145,.12,True),.24*ring(440,.13)[::-1])


def magic():
    c = cut
    spells = [
        [c('fire',1.12,1),c('axe',1.42),.4*drum()],
        [c('ice',.78,1.3),place(.52*c('ice',1.18),.17),.19*ring(1479,.9)],
        [c('arc',1.42),c('steel',1.2),air(.4,.25,7600)],
        [c('fire',.89,1),*[place(.8*c('axe',1.45),t) for t in (0,.16,.32)]],
        [c('magic',1.23,.86),.25*chord([76,83,86,90,95],.037,.61)],
        [place(c('bow',p),i*.023) for i,p in enumerate([1.,1.3,.83,1.1])],
        [c('steel',.78),c('growl',1.8,.46,.24,True)*.45,drum(98)],
        [c('strike',.72),.6*c('fire',1.6,.33,0,True),drum(82,.32)],
        [c('arc',.88,1.),place(c('arc',1.4,.29),.105),.6*drum()],
        [c('void',1.5,.52,0),.37*ring(160,.52)[::-1],air(.52,.92,2300)],
        [c('magic',.96,.68),.6*c('ice',1.2,.34,0,True),.25*chord([86,81])],
        [c('bow',.84),c('magic',1.46),.28*chord([74,81,86],.024)],
        [c('fire',.68,1.3),.45*drum(63,.65),.23*chord([62,69,74,78],.065,1.35)],
        [c('river',1.,1.,.24),c('splash',.68,.74,.94),.21*chord([62,69,76,81],.11,1.12)],
        [c('arc',.68,1.32),.58*c('void',1.1,1.),.55*drum(60,.53)],
        [c('bone',.8,.9),c('leaves',1.25,1.2,1.2),.65*place(c('bone',1.3),.23)],
        [c('void',.83,1.62),.44*c('magic',.7,1.4),.24*chord([57,64,69,72],.034,1.85)]]
    for i,layers in enumerate(spells): save('skill'+str(i),*layers)
    save('shatter',c('ice',.89,1.),c('strike',1.1))
    save('eruption',c('fire',.8,.9),c('bone',.79,.54),drum(59,.45))
    save('collapse',c('void',.78,.85,.82),c('strike',.72),drum(66,.47))
    save('steam',air(.56,.22,9200),c('splash',1.35,.39))
    save('drain',c('void',1.88,.41,.38,True),.13*ring(392,.31)[::-1])
    save('pulse',c('arc',.88,.47,.12),.42*drum(78))
    save('zap',c('arc',1.65,.21),.34*c('ice',1.5,.16))
    save('shine',c('magic',1.65,.28),.19*ring(1318,.4))
    save('ricochet',c('bone',1.24,.19),.28*c('steel',1.54))


def creatures():
    c = cut
    save('pain',c('pain',.94,.39,.025),.69*c('plate',.78,.38,.16),.54*drum())
    for i,(skin,vocal,speed,motion,weapon) in enumerate([
        ('bone','growl',1.45,'bone','steel'), ('wing','wing',1.37,'wing','axe'),
        ('strike','pain',.79,'leaves','magic'), ('plate','growl',.67,'plate','arc')]):
        start = .18 if skin=='plate' else 0
        save('body'+str(i),c(skin,speed,.32,start),.52*drum(126*speed,.18))
        save('move'+str(i),c(motion,speed,.21,start),.43*(air(.22,.38,1650)
             if i in (1,2) else drum(106*speed,.14)))
        save('hurt'+str(i),c(vocal,speed,.29,.03),.45*c(skin,1.3,.23,start))
        save('warn'+str(i),.66*c(vocal,speed,.42,.09,True),c(weapon,.78,.4,0,True),air(.51,.68,1400))
        save('attack'+str(i),c(weapon,speed,.72),.7*c(vocal,speed,.35,.027),
             .5*drum(102*speed),air(.26,.26,2950))
        save('death'+str(i),c(vocal,speed*.73,1.65,.054),place(c(skin,.77,.94,start),.11),
             place(.59*c('void' if i>=2 else 'bone',speed,.99),.24))
    save('mail',c('plate',1.17,.145,.18))
    for j in range(3):
        stone = c('stone',1.,.165,[.19,.81,1.41][j])
        grit = c('dirt',[1.,1.16,.85][j],.195,[0,.02,.046][j])
        save('dirt'+str(j),grit,.42*stone,.42*drum(118+8*j,.1))
        save('stone'+str(j),stone,.51*drum(140-7*j,.14),.29*grit)
        save('bridge'+str(j),.57*grit,c('strike',1.28+j*.12,.16),
             .26*ring(228+9*j,.23),.58*drum(102,.17))
        save('splash'+str(j),c('splash',1.+j*.09,.36,[0,.975,.06][j]),.3*grit)


def interface():
    c = cut
    tick = c('coins',1.18,.083,.041)
    clasp = c('plate',1.,.25,.17)
    save('select',tick,.25*ring(880,.13))
    save('open',clasp,air(.31,.38,2600),.25*chord([62,69]))
    save('close',c('plate',.87,.21,.18),air(.25,.34,1400),.21*chord([69,62],.05,.32))
    save('locked',c('strike',1.3,.13),.42*ring(147,.23))
    save('journey',c('steel',.8,.47),.54*drum(74,.55),.26*chord([50,57,62,65],.073,1.2))
    save('chest',c('bone',.68,.37),clasp,place(c('coins',.89,.57),.22))
    save('magnet',air(.19,.62,4800),.1*ring(1174,.17)[::-1])
    for i,base in enumerate(['steel','plate','leaves','stone','coins']):
        save('equip'+str(i),clasp,place(c(base,.97,.34,.06),.067),.19*ring(587+i*56,.41))
    for i,notes in enumerate([[74],[74,81],[74,81,86],[74,81,86,90,93]]):
        save('drop'+str(i),c('coins',1.32-.12*i,.18+.12*i),.49*drum(141-13*i,.15),
             .17*chord(notes,.057,.27+i*.21))
        save('take'+str(i),tick,.47*chord([n-5 for n in notes],.052,.39+i*.18),
             .11*i*c('magic',1.25,.74))
    for name,base,notes in [
        ('shrine','magic',[62,69,76,77,81]),('gate','plate',[38,45,50,57]),
        ('portal','void',[50,57,65,69]),('level','coins',[69,74,78,81]),
        ('lost','wind',[57,53,52,50,38]),('won','magic',[50,57,62,66,69,74])]:
        save(name,c(base,.76,1.1),.47*chord(notes,.132,1.45),.51*drum(74,.6))


if __name__=='__main__':
    score()
    sources = {p.stem:decode(p.stem) for p in SRC.glob('*.mp3') if p.stat().st_size<150000}
    weapons()
    magic()
    creatures()
    interface()
