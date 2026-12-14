"""A 40-second, seamless title score in D minor. Run from the project root."""
import subprocess

import numpy as np
from scipy.signal import butter, sosfilt

rate = 32000
rng = np.random.default_rng(42)
track = np.zeros((40*rate,2))

def place(start, wave, pan):
    ix = (round(start*rate)+np.arange(len(wave)))%len(track)
    track[ix] += wave[:,None]*np.sqrt(np.array([1-pan,1+pan])*.5)

def play(start, midi, seconds, volume, pan, kind):
    t = np.arange(round(seconds*rate))/rate
    q = 2*np.pi*t*440*2**((midi-69)/12)
    if kind == 'bow':
        wave = np.zeros_like(t)
        for k in range(5):
            phase = q*rng.uniform(.997,1.003)+rng.uniform(0,6)+.14*np.sin(29*t+k)
            wave += np.sin(phase)+.39*np.sin(phase*2)+.18*np.sin(phase*3)+.09*np.sin(phase*4)
        wave *= np.sin(np.pi*t/seconds)**1.35/3
    elif kind == 'bell':
        wave = (np.sin(q)+.4*np.sin(q*2.005)+.15*np.sin(q*3.96)*np.exp(-2*t))*np.exp(-1.48*t)
    elif kind == 'horn':
        phase = q+.14*np.sin(28*t)
        wave = (np.sin(phase)+.38*np.sin(2*phase)+.24*np.sin(3*phase))*np.sin(np.pi*t/seconds)**1.5
    else:
        noise=sosfilt(butter(2,340,fs=rate,output='sos'),rng.normal(size=t.size))
        wave=(np.sin(q+34*(1-np.exp(-21*t)))+noise*2.7)*np.exp(-4*t)
    place(start, wave*volume*np.minimum(1,t*70)*np.minimum(1,(seconds-t)*15),pan)

for bar,(root,third) in enumerate([(38,3),(34,4),(41,4),(36,4),(38,3),(34,4),(36,4),(33,3)]):
    start=bar*5
    for j,key in enumerate([root,root+7,root+12,root+12+third,root+19,root+26]):
        play(start-1.6,key,8.2,.09/(1+j*.35),(-1)**j*.45,'bow')
    play(start,26,2,.19,0,'drum')
    for j,offset in enumerate([0,7,12,12+third,19,12,7,12+third]):
        play(start+j*.625,root+offset+12,3,.064 if j%4 else .084,.43*(-1)**j,'bell')
    for at,note in enumerate([(69,74),(72,69),(65,69),(67,64),(69,77),(74,72),(67,72),(69,64)][bar]):
        play(start+at*2.5-.25,note-12,3.2,.091,.11,'horn')
        play(start+at*2.5,note+12,4,.034,-.25,'bell')
# Short stereo early reflections, then a soft diffuse tail.
mix=track.copy()
for i in range(35):
    delay = .071+i*.053
    mix += np.roll(track[:,::-1],round(rate*delay),axis=0)*.18*np.exp(-delay*2.7)
mix = .79*np.tanh(2*mix)
assert np.isfinite(mix).all()
subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac','2',
                '-i','-','-c:a','libvorbis','-q:a','4','art/overture.ogg'],
               input=mix.astype('<f4').tobytes(),check=True)
