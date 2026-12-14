"""Render two looping arrangements at 120 BPM. Requires numpy and ffmpeg."""
import numpy as np
import subprocess
sr=24000
rng=np.random.default_rng(77)
for dark,name in enumerate(('sunspire','nightfall')):
    track=np.zeros(sr*32)
    def note(beat,n,kind,vol,duration):
        t=np.arange(int(duration*sr))/sr
        x=2*np.pi*t*440*2**((n-69)/12)
        env=np.minimum(1,t*120)*np.minimum(1,(duration-t)*24)
        if kind=='harp':
            y=(np.sin(x)+.4*np.sin(2.003*x)+.16*np.sin(3*x)+.13*np.cos(x*4.02))*np.exp(-5*t)
        elif kind=='strings':
            y=(np.sin(x)+np.sin(x*1.004)+.27*np.sin(2*x))*np.sin(np.pi*t/duration)**1.5
        elif kind=='pipe':
            x+=.08*np.sin(t*35)
            y=(np.sin(x)+.18*np.sin(3*x))*np.minimum(1,t*18)*np.exp(-2*t)
        elif kind=='drum':
            y=np.sin(310*t+26*(1-np.exp(-21*t)))*np.exp(-9*t)
        else:
            y=rng.normal(size=len(t))*np.exp(-40*t)
        idx=(int(beat*sr/2)+np.arange(len(t)))%len(track)
        track[idx]+=y*env*vol
    for bar in range(16):
        root,third=([(50,3),(46,4),(48,4),(45,3),(50,3),(53,4),(48,4),(43,3)],
                    [(45,3),(41,4),(43,4),(40,3),(45,3),(41,4),(38,3),(40,4)])[dark][bar%8]
        chord=[root,root+third,root+7,root+12,root+third+12,root+19]
        beat=4*bar
        for n in chord[:3]:
            note(beat,n,'strings',.044,2.4)
        for k,i in enumerate([0,2,3,4,2,1,3,2]):
            note(beat+.5*k,chord[i]+(0 if dark else 12),'harp',.118 if k%2==0 else .07,1.3)
            if dark or k%2:note(beat+.5*k,0,'hat',.044,.12)
        for k in ([0,1.5,2,3.5] if dark else [0,2.5]):
            note(beat+k,0,'drum',.26,.5)
            note(beat+k,root-12,'harp',.18,1.)
        if bar%4!=3:
            for k,i in enumerate([[3,4,5,4],[4,3,2,1],[2,3,4,3],[2,1,2,3]][(bar+bar//4)%4]):
                note(beat+[0,.75,1.5,3][k],chord[i]+(0 if dark else 12),'pipe',.105,[.38,.35,.77,.48][k])
    stereo=np.stack([track+.24*np.roll(track,9000)+.13*np.roll(track,18000),track+.22*np.roll(track,9100)+.15*np.roll(track,17900)],axis=1)
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(sr),'-ac','2','-i','-','-c:a','libvorbis','-q:a','3','art/'+name+'.ogg'],input=stereo.astype('<f4').tobytes(),check=True)
