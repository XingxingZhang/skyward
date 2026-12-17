import wave
import numpy as np
rng=np.random.default_rng(522)
r=32000
t=np.arange(2*r)/r
def layer(low,high):
    noise=rng.normal(size=len(t))
    f=np.fft.rfftfreq(len(t),1/r)
    b=np.fft.irfft(np.fft.rfft(noise)*(1-np.exp(-(f/low)**2))*np.exp(-(f/high)**2))
    return b/b.std()
x=layer(47,240)*np.exp(-3.9*t)*.77+layer(250,1500)*np.exp(-7.3*t)*.42
x+=np.sin(2*np.pi*(44*t-2.2*np.exp(-17*t)))*np.exp(-6*t)*.83+layer(600,9300)*np.exp(-37*t)*.54
for i in range(33):
    y=t-rng.uniform(.08,1.1)
    x+=np.where(y>0,layer(800,5600)*np.exp(-47*np.maximum(y,0))*.068,0)
x=np.tanh(x*np.minimum(1,t*900))*np.clip(6-3*t,0,1)
with wave.open("Game/audio/burst.wav","wb") as out:
    out.setparams((1,2,r,0,"NONE",""))
    out.writeframes((x*30200).astype('<i2').tobytes())
