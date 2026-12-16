# Three original four-bar hits for the variable-length highlight reel.
from pathlib import Path
import wave, numpy as np
r=22050
rng=np.random.default_rng(459)
length=4.5
def ts(d):
    return np.arange(int(d*r))/r
out=np.zeros((int(r*length)*3,2))
def add(start,a,pan=0):
    i=round(start*r)
    b=out[i:i+len(a)]
    b+=a[:len(b),None]*np.sqrt([1-pan,1+pan])
def wash(start,sec,cut,level,reverse=False):
    t=ts(sec)
    a=rng.standard_normal(len(t))
    f=np.fft.rfftfreq(len(t),1/r)
    a=np.fft.irfft(np.fft.rfft(a)*np.exp(-(f/cut)**2),len(t))
    add(start,a*level*np.exp(-t*4.4/sec) if not reverse else a*level*np.exp(-(sec-t)*4.4/sec),-.13)
for i,base in enumerate([55.,65.406,73.416]):
    off=i*length
    for j in range(12):
        t=ts(.33)
        f=base*[1,2,1.5,3,1,2,3,4,2,3,4,6][j]
        a=np.sin(2*np.pi*f*t)+.26*np.sin(4*np.pi*f*t)
        add(off+.236*j,a*.19*np.exp(-t*12)*np.minimum(1,t*99),.33*(-1)**j)
        if j%2==1:wash(off+.236*j,.14,7300,.038)
    for stamp in [0,.947,1.88,2.97]:
        t=ts(1.48)
        low=np.sin(2*np.pi*(base*.82*t-3.*np.exp(-24*t)))
        add(off+stamp,low*.71*np.exp(-t*(2.92 if stamp>2 else 4.8)))
        wash(off+stamp,.65,3300,.18)
    wash(off+1.31,1.64,5700,.25,True)
    wash(off+2.98,1.23,2200,.48)
    t=ts(1.44)
    for ratio in [2,3,4,5,6,8]:
        phase=base*ratio*t*2*np.pi+.22*np.sin(t*23)
        add(off+2.99,.132*(np.sin(phase)+.35*np.sin(phase*1.005))*np.minimum(1,t*44)*np.exp(-t*1.98),rng.uniform(-.6,.6))
    t=ts(4.5)
    out[int(r*off):int(r*(off+length))]*=np.clip((length-t)/.32,0,1)[:,None]
with wave.open('Game/audio/reel.wav','wb') as f:
    f.setparams((2,2,r,0,'NONE',''))
    f.writeframes((np.tanh(out)*29000).astype('<i2').tobytes())
