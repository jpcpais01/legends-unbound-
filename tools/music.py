"""Starfall · Glassgarden
Rebuild the complete original stereo score and effects with Python, numpy,
scipy and ffmpeg (libvorbis). No samples, soundfonts or network needed.
"""
from functools import lru_cache
from pathlib import Path
import math
import subprocess
import numpy as np
from scipy import signal

OUT = Path(__file__).resolve().parents[1] / 'sound'
FS = 44100
TAU = np.pi * 2
rng = np.random.default_rng(42)


def time(sec):
    return np.arange(round(sec * FS), dtype=float) / FS


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def norm(x):
    return x / max(np.sqrt(np.mean(x ** 2)), 1e-10)


def filt(x, lo, hi):
    return signal.sosfilt(signal.butter(2, (lo, hi), btype='bandpass', fs=FS, output='sos'), x, axis=0)


def noise(t, lo, hi):
    return norm(filt(rng.standard_normal(len(t)), lo, hi))


def step(t):
    x = np.clip(t, 0, 1)
    return x * x * (3 - 2 * x)


def env(t, delay, attack, decay):
    return step((t - delay) / attack) * np.exp(-np.maximum(t - delay - attack * .75, 0) / decay)


def phase(f):
    return TAU / FS * np.cumsum(f)


def stereo(x, pan=0.):
    return x[:, None] * np.array([np.sqrt(1-pan), np.sqrt(1+pan)]).T


def room(tail, seed):
    # Early stone returns leading to diffuse, darkening tails. Samples of
    # both channels share timing but never the same dense reflection field.
    t = time(tail)
    ir = np.zeros((len(t), 2))
    rand = np.random.default_rng(seed)
    for channel in (0, 1):
        for lo, hi, decay, gain in [(110, 1500, .23, .62), (760, 5100, .155, .49),
                                    (3900, 10500, .093, .18)]:
            x = filt(rand.standard_normal(len(t)), lo, hi)
            x *= env(t, .022, .051, tail * decay) * step((tail - t) / .16)
            ir[:, channel] += x / np.linalg.norm(x) * gain
        for delay, gain in [(23, .22), (42, .17), (56, .13), (77, .09)]:
            ir[round((delay + rand.uniform(-5, 5)) * .001 * FS), channel] += gain
    return ir


def reflect(x, ir, loop=False):
    wet = signal.oaconvolve(x.astype('f'), ir.astype('f'), axes=0)
    if loop:
        wet[:len(ir)-1] += wet[len(x):]
    return wet[:len(x)]


def write(name, x, db, quality=5):
    x = np.nan_to_num(x)
    x *= (10 ** (db / 20) / np.sqrt(np.mean(x*x)))
    # Gentle tanh saturation on loud transient peaks, then leave headroom
    # for interpolation and combined playback.
    x = .76 * np.tanh(x / .79)
    assert np.isfinite(x).all()
    dst = OUT / (name + '.ogg')
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(FS),
                    '-ac', '2', '-i', '-', '-af', 'aformat=sample_fmts=fltp',
                    '-c:a', 'libvorbis', '-q:a', str(quality), '-metadata',
                    'title=' + ('Glassgarden' if name == 'theme' else name.title()),
                    str(dst)], input=x.astype('<f4').tobytes(), check=True)
    print(f'{name:10s} {len(x)/FS:6.3f}s  RMS {20*np.log10(np.sqrt(np.mean(x*x))):5.1f} '
          f'peak {20*np.log10(np.max(np.abs(x))):5.1f} dBFS  {dst.stat().st_size/1024:.1f} KiB',
          flush=True)


def tine(note, kind='bell', duration=3.0):
    # Independent modal decay and slight dispersion for bronze, gut, felt.
    f = hz(note)
    t = time(duration)
    if kind == 'bell':
        ratios = [1, 2.003, 2.711, 3.987, 5.426, 8.112, 11.28]
        gains = [1, .52, .13, .22, .092, .045, .032]
        decay, attack = .72, .005
    elif kind == 'harp':
        ratios = np.arange(1, 14) * (1 + .000052 * np.arange(1, 14)**2)
        gains = np.abs(np.sin(np.arange(1, 14)*.72)) / np.arange(1, 14)**1.17
        decay, attack = .42, .0037
    else:
        ratios = np.arange(1, 12) * (1 + .000028 * np.arange(1, 12)**2)
        gains = [.95, .53, .41, .11, .26, .15, .12, .06, .038, .06, .035]
        decay, attack = .49, .008
    tau = (t + .00019*(1 - np.exp(-t*48))) * TAU*f
    x = np.zeros(len(t))
    for k, (r, g) in enumerate(zip(ratios, gains)):
        if r*f > 12900:
            break
        voice = np.sin(tau*r + .3)
        if k < 4:
            voice = .71*voice + .29*np.sin(tau*r*1.0019 + .36)
        x += g * voice * np.exp(-t*(1+.31*k)/decay) / (1 + (r*f/4600)**2)
    x += .04 * noise(t, 480, 6000) * np.exp(-t*90)
    return x * step(t/attack) * step((duration-t)/.12)


@lru_cache(maxsize=72)
def ensemble(note, timbre):
    # Dense, slightly detuned peaks per harmonic. Diffuse sections bow at
    # different rates. Long loops and offset starts prevent phase locking.
    n = 6 * FS
    f0 = hz(note)
    spectrum = np.zeros(n//2+1, dtype=complex)
    for k in range(1, min(55, int(8000 / f0))):
        f = f0*k
        def body(u, w):
            return np.exp(-.5*((f-u)/w)**2)
        if timbre == 'choir':
            strength = (.17 + body(590, 150) + .43*body(1160, 130) +
                        .33*body(2340, 215)) / k**1.16
            width = .0059*f + .29
        elif timbre == 'bow':
            strength = (1 + .74*body(420, 108) + 1.1*body(980, 290) +
                        1.28*body(2560, 620)) / (k**1.16*(1 + (f/3480)**2))
            width = .0042*f + .24
        else:
            strength = (1.3 + .7*body(340, 140)) / (k**1.35*(1 + (f/1080)**2))
            width = .0028*f + .154
        bins = np.arange(round(6*(f-4*width)), round(6*(f+4*width)))
        spectrum[bins] += (strength * np.exp(-.5*((bins/6-f)/width)**2) /
                           np.sqrt(width) * np.exp(1j*TAU*rng.random(len(bins))))
    return norm(np.fft.irfft(spectrum)).astype('f')


def drum(duration, f, force):
    t = time(duration)
    z = phase(f*(1. + .86*np.exp(-t*30)+3.*np.exp(-t*230)))
    body = (np.sin(z)+.56*np.sin(1.539*z+.3)*np.exp(-t*5) +
            .45*np.sin(2.11*z+.7)*np.exp(-t*8)+.22*np.sin(3.21*z))
    grit = noise(t, 93, 500)*.5 + noise(t, 1300, 5500)*.24*force
    return (body*env(t, 0, .005, .205) + grit*env(t, 0, .002, .033))*step((duration-t)/.1)


def score():
    # 32 measures of 6/8. A rising A-D-E answer over the falling bass,
    # restated in the high strings before it returns to the music box.
    beat = 1/3
    total = FS*64
    dry = np.zeros((total, 2), dtype='f')
    send = np.zeros_like(dry)

    def put(at, x, gain, pan=0., reverb=.34):
        start = round(at * beat * FS) % total
        if x.ndim == 1:
            x = stereo(x, pan)
        else:
            x = x*np.sqrt([1-pan,1+pan])
        sig = (x*gain).astype('f')
        for dest, vol in [(dry, 1.), (send, reverb)]:
            count = min(total-start,len(x))
            dest[start:start+count] += sig[:count]*vol
            dest[:len(x)-count] += sig[count:]*vol

    def section(at, note, length, gain, pan, tone='bow', attack=.21, release=.54):
        length *= beat
        t = time(length+release)
        raw = ensemble(note,tone)
        start = rng.integers(len(raw))
        left = np.roll(raw, start)[:len(t)]
        right = .54*left+.70*np.roll(raw, start+FS*2)[:len(t)]
        volume = step(t/attack)*step((length+release-t)/release)*(.85+.16*np.sin(t*3.6))
        put(at, np.column_stack((left,right))*volume[:,None], gain, pan,
            .66 if tone=='choir' else .23 if tone=='bass' else .38)

    # Bass, cello, viola, violins I & II. Preserve shared tones across
    # harmonic changes, including the suspended dominant before bar one.
    form = [
        (38,45,53,60,64), (34,46,53,60,62), (31,43,53,58,65), (33,45,52,60,64),
        (38,50,53,57,64), (36,48,53,57,65), (34,46,53,60,65), (33,45,52,58,61),
        (38,45,53,60,64), (34,46,53,57,62), (36,48,55,62,64), (33,45,52,60,64),
        (34,46,53,57,62), (31,43,50,58,65), (33,45,52,57,62), (33,45,52,58,61),
        (34,46,53,57,62), (36,48,55,60,64), (38,45,53,60,65), (41,48,57,60,64),
        (31,43,50,58,65), (34,46,53,60,65), (33,45,52,57,62), (33,45,52,58,61),
        (38,45,53,60,64), (36,48,53,57,62), (34,46,53,57,62), (31,43,53,58,65),
        (34,46,53,60,62), (33,45,52,57,61), (38,45,53,60,64), (33,45,52,57,62)
    ]
    for bar, chord in enumerate(form):
        start = bar*6
        weight = [1.,1.05,1.22,.91][bar//8]
        for j, note in enumerate(chord):
            section(start-.36+rng.uniform(-.05,.05),note,5.9,
                    [.177,.119,.118,.098,.061][j]*weight,
                    [.03,.25,-.28,-.48,.5][j],['bass','bow','bow','choir','bow'][j],.4,.74)
        section(start+.41,chord[2]+12,4.52,.045*weight,.3,'choir',.83,.91)
        if bar in (1,5,10,14,18,19,21,24,28,30):
            section(start-.1,chord[3]+12,5,.051,-.32,'choir',.67,.86)
        # Breathing undercurrent of bow strokes. Extra offbeats in the rise.
        if 8<=bar<24:
            for i in ([0,3,5] if bar<16 else [0,1.55,3,4,5]):
                accent = 1 if i in (0,3) else .58
                section(start+i-.07,chord[1]+(12 if i==4 else 0),.55,.18*accent,.04,'bow',.08,.22)
        arp = [[(0,1),(1,2),(2,3),(4,4)],
               [(0,1),(2,3),(3,2),(4.5,4),(5,3)],
               [(0,1),(1.5,2),(3,4),(4,3)],
               [(0,1),(1,2),(3,3),(5,4)]][bar%4]
        if bar in (7,15,23,29,31):
            arp = [(0,1),(1,2),(2,3)]
        for i,j in arp:
            note = chord[j]+(12 if j==1 else 0)
            put(start+i+rng.uniform(-.032,.032),tine(note,'harp',1.9),
                rng.uniform(.155,.24),-.44+.2*j,.55)
        if bar in (0,4,8,12,16,18,20,22,24,28):
            put(start,drum(1.26,53,.81),.39,.02,.4)
        if 8<=bar<24:
            put(start+3, drum(.68,89,.54),.18,-.21,.39)
            if bar>=16:
                put(start+5,drum(.5,113,.69),.101,.29,.45)
                put(start+1.5,drum(.49,86,.74),.116,.12,.43)
        if bar in (7,15,23,31):
            t = time(3.37)
            air = noise(t, 770, 9300)*env(t,0,1.72,.58)*step((3.37-t)/.36)
            put(start+1,air,.019,-.16,.65)

    # Each row is two measures. Parentheses are onset, pitch, and
    # duration in eighths. Rests leave room for the play sounds.
    melody = [
        [(0,69,2),(2,74,1),(3,76,2),(5,77,1),(6,76,1.5),(7.5,72,1.5),(9,74,2.4)],
        [(0,70,2),(2,69,1),(3,67,2.7),(7,64,1),(8,67,1),(9,69,2)],
        [(0,65,2),(2,69,1),(3,74,3),(6,72,2),(8,69,1),(9,65,2)],
        [(0,67,2.5),(3,65,2),(5,64,1),(6,64,2),(8,61,1),(9,62,1.8)],
        [(0,69,2),(2,74,1),(3,76,2),(5,77,1),(6,81,3),(9,77,2)],
        [(0,79,2),(2,76,1),(3,74,2),(5,72,1),(6,76,2),(8,72,1),(9,69,2)],
        [(0,70,2),(2,74,1),(3,77,2),(5,76,1),(6,74,2.7),(9,70,1.9)],
        [(0,69,3),(3,67,1.7),(5,65,1),(6,64,3),(9,61,1.5)],
        [(0,62,2),(2,65,1),(3,69,2.8),(6,72,2),(8,74,1),(9,76,2)],
        [(0,77,3),(3,76,1.7),(5,74,1),(6,72,3),(9,69,2.5)],
        [(0,70,1.5),(1.5,69,1.5),(3,67,2),(5,69,1),(6,74,3),(9,77,2.1)],
        [(0,76,1.8),(2,74,1),(3,69,2.4),(6,70,2.4),(9,73,2.9)],
        [(0,74,3),(3,69,1.8),(5,65,1),(6,69,2.5),(9,65,1.9)],
        [(0,62,2),(2,65,1),(3,69,2),(6,67,2),(8,65,1),(9,62,2.4)],
        [(0,65,3),(3,62,2.5),(6,64,4.1),(10,61,1.6)],
        [(0,62,4),(7,64,1.2),(9,67,1.8)]]
    for m, phrase in enumerate(melody):
        for i,(on,note,length) in enumerate(phrase):
            at = m*12+on+rng.uniform(-.034,.034)
            strength = .94+(.15 if on%3==0 else -.12)
            if 4<=m<12:
                section(at-.27,note,length-.11,.166*strength,-.13,'bow',.18,.27)
                section(at-.05,note-12,length,.10,.27,'choir',.22,.37)
            else:
                section(at-.17,note-12,length,.095,-.17,'bow',.22,.28)
            if m<4 or m>=12 or i%2==0:
                put(at,tine(note,'felt',2.4),.256*strength,-.14,.55)
            if on in (0,6) or m in (0,4,10) and i==2:
                put(at+.013,tine(note+12),.084*strength,.17,.77)
            if on==0 and m%2==0:
                put(at+1.56,tine(note+12),.026,-.51,.59)

    ir = room(4.5, 24)
    score = dry + reflect(send, ir, True)
    # A slow linked gain envelope cushions the denser rising passage.
    blocks = np.sqrt(np.mean(score.reshape(-1, FS//20, 2)**2,axis=(1,2)))
    volume = sum(np.roll(blocks, k) for k in range(-10,11))/21
    curve = np.minimum(1.22,(.45/np.maximum(volume,.08))**.45)
    score *= np.interp(np.arange(total)*20/FS, np.arange(len(curve)), curve,
                       period=len(curve))[:,None]
    write('theme',score,-19,6)


def effects():
    ensemble.cache_clear()
    global rng
    rng = np.random.default_rng(815)
    ir = room(1.84,341)

    def bake(name, x, wet=.25, level=-19, pan=0.):
        if x.ndim==1:
            x = stereo(x,pan)
        x = x + wet*reflect(x,ir)
        x *= step((np.arange(len(x),0,-1)/FS)/.059)[:,None]
        write(name,x,level)

    def swoosh(t, center, width, low=300):
        u = (t-center)/width
        x = noise(t,low,low*4)*np.exp(-1.3*(u+.19)**2)
        x += .44*noise(t,2200,8100)*np.exp(-1.7*(u-.09)**2)
        x += 1.33*noise(t,75,440)*np.exp(-(u-.33)**2)
        return x*step(t/.016)

    def ring(t, onset, base, decay, ratios):
        x = np.zeros(len(t))
        for i,k in enumerate(ratios):
            if k*base < 13000:
                x += np.sin(t*TAU*(base*k))*env(t,onset,.002,decay/(1+.24*i))/(1+i*.36)
        return x

    def chord(t, notes, kind, gain):
        x = np.zeros((len(t),2))
        for i,(at,note) in enumerate(notes):
            start = round(at*FS)
            v = tine(note, kind, min(3., len(t)/FS-at))
            count = min(len(v), len(t)-start)
            x[start:start+count] += stereo(v[:count],.32*np.sin(i*2.7))*gain/(1+.08*i)
        return x

    # Quick layered air pressure passes a plucked metallic harmonic.
    t = time(.58)
    x = swoosh(t,.102,.056,395)
    x += .38*np.sin(phase(470+800*np.exp(-t*11)))*env(t,.016,.051,.056)
    x += .12*ring(t,.111,1220,.111,[1,1.64,2.4,4.41])
    bake('slash',x,.13,-20,-.41*np.tanh((.121-t)*19))

    # Blunt transient, short tearing texture, two distinct blade modes.
    t = time(.56)
    x = drum(.56,94,1.2)
    x += .73*noise(t,119,4130)*env(t,0,.0013,.044)
    x += .65*noise(t,370,1600)*env(t,.027,.005,.033)
    x += .39*ring(t,.004,755,.086,[1,1.581,2.36,3.8,5.75])
    bake('hit',x,.19,-18)

    t = time(1.72)
    x = .35*swoosh(t,.112,.088)+1.55*np.roll(drum(1.72,53,.71),int(.105*FS))
    x += .84*noise(t,57,515)*env(t,.102,.006,.32)
    x += .28*noise(t,890,7700)*env(t,.099,.009,.16)
    for k in range(7):
        x += .17*ring(t,.096+k*.043,hz([57,69,76,81,86,88,93][k]),.31,[1,2.04,3.01])
    bake('burst',x,.46,-17.5)

    t = time(.72)
    x = swoosh(t,.08,.048,187)+swoosh(t,.192,.053,656)*.44
    x += .58*np.sin(phase(110+760*np.exp(-t*22)))*env(t,.01,.004,.119)
    x += .117*ring(t,.20,1174,.14,[1,1.497,2.003])
    bake('dash',x,.29,-20,.56*np.tanh((t-.141)*15))

    t = time(.84)
    x = np.zeros((len(t),2))
    for k in range(3):
        at = .028*k
        u = t-at
        p = phase((322+2166*np.exp(-np.maximum(u,0)*19))*(1+.18*k))
        wave = np.sin(p+.92*np.sin(p*1.73)*np.exp(-t*9))
        x += stereo(wave*env(t,at,.01,.085)+.46*swoosh(t,.086+at,.058,870),.55*(k-1))
    x += stereo(.61*noise(t,87,321)*env(t,.043,.005,.12))
    bake('bolt',x,.32,-19)

    t = time(.73)
    x = drum(.73,73,1.1) + .64*noise(t,200,2800)*env(t,.01,.003,.057)
    x += .54*noise(t,200,730)*env(t,.062,.025,.089)
    x += .27*ring(t,.024,312,.124,[1,1.04,1.91])
    bake('hurt',x,.23,-18)

    # Vocal-fold pulses and two contrasting resonant cavities.
    for name,length,base,gain in [('enemy',.69,162,-21),('boss',1.92,79,-17)]:
        t = time(length)
        u = t/length
        p = phase(base*(.79+.61*np.sin(np.pi*np.minimum(1.,u*2.27))+
                        .09*np.sin(t*TAU*23.6)+.14*noise(t,31,86)))
        voice = np.tanh(np.sin(p)*3.1)+.67*np.sin(2.03*p)+.58*np.sin(.51*p)+.36*noise(t,70,2300)
        x = filt(voice,130,670)*1.2 + filt(voice,880,1360)*.62+filt(voice,1820,2460)*.52
        x *= env(u,.004,.133,.28)
        x += .91*noise(t,61,311)*env(u,.02,.081,.19)
        if name=='boss':
            x += .64*drum(length,58,.68)
            x += .36*ring(t,.112,82,.48,[1,1.45,2.67,4.2,5.1])
        bake(name,x,.39,gain)

    t = time(.94)
    x = chord(t, [(0,81),(.065,88),(.119,93)],'bell',.51)
    x += stereo(noise(t,2700,6600)*env(t,0,.004,.035)*.11)
    bake('shard',x,.52,-23)

    t = time(1.32)
    x = chord(t,[(.06,65),(.133,69),(.225,76),(.343,81)],'harp',.52)
    for j in range(6):
        at = j*.054
        p = phase((312+46*j)*(1+.53*step((t-at)/.046)))
        x += stereo(.22*np.sin(p)*env(t,at,.006,.028),.34*np.cos(j*2.2))
    x += stereo(.095*swoosh(t,.267,.216,701))
    bake('heal',x,.51,-22)

    t = time(1.82)
    notes = [(0,50),(.055,57),(.13,62),(.20,65),(.28,69),(.364,76),(.5,81)]
    x = chord(t,notes,'felt',.67)+chord(t,[(.25,74),(.5,81),(.66,88)],'bell',.34)
    x += stereo(.14*swoosh(t,.372,.24,1389))
    bake('level',x,.57,-19)

    t = time(2.16)
    x = chord(t,[(.094,50),(.205,57),(.349,64),(.628,76)],'bell',.32)
    x += stereo(.42*swoosh(t,.52,.314,246),.43*np.sin(5.41*t))
    x += stereo(.62*np.sin(phase(62+30*step(t/.81)))*env(t,.01,.5,.48))
    x += stereo(.31*noise(t,87,251)*env(t,.54,.023,.34))
    bake('gate',x,.53,-20)

    for name,notes in [('victory',[(0,50),(.15,57),(.34,62),(.58,65),(.78,69),
                                  (1.1,74),(1.39,76),(1.61,81)]),
                       ('death',[(0,62),(.36,57),(.84,53),(1.32,52),(1.57,50)])]:
        t = time(4.29)
        x = chord(t,notes,'felt',.61)
        x += chord(t,[(at,n+12) for at,n in notes[1:]],'bell',.172)
        x += stereo(drum(4.29,53,.35)*.48)
        for i,n in enumerate([38,45,53,64] if name=='victory' else [33,45,52,58]):
            y = ensemble(n,'bow')[:len(t)]*env(t,0,.47+i*.08,.92)
            x += stereo(y*.19,.35*np.sin(i*2.7))
        bake(name,x,.62,-19)


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    score()
    effects()
