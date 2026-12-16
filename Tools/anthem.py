import numpy as np, wave
from pathlib import Path
R=22050
rng=np.random.default_rng(36)
def save(name,data):
    print(name,len(data)/R)
    with wave.open('Game/audio/'+name+'.wav','wb') as f:
        f.setparams((data.ndim,2,R,0,'NONE',''))
        f.writeframes((np.clip(data,-1,1)*32000).astype('<i2').tobytes())
def time(sec):return np.arange(int(sec*R))/R
with wave.open('Tools/radio_source.wav','rb') as f:
    x=np.frombuffer(f.readframes(f.getnframes()),'<i2')/32768.
n=len(x)
freq=np.fft.rfftfreq(n,1/R)
x=np.fft.irfft(np.fft.rfft(x)*np.clip((freq-190)/210,0,1)*np.clip((3550-freq)/650,0,1),n)
x=np.pad(np.tanh(5.5*x),[3100,3300])
x+=rng.normal(0,.018,len(x))
t=time(.12)
x[:len(t)]+=rng.normal(0,.12,len(t))*np.exp(-t*39)+.19*np.sin(t*6800)*np.sin(np.pi*t/.12)**2
x[-len(t):]+=rng.normal(0,.16,len(t))*np.exp(-t*33)
save('radio',x*.82)
song=np.zeros((R*34,2))
def mix(start,x,pan=0.):
    s=int(start*R)
    song[s:s+len(x)]+=x[:,None]*np.sqrt([1.-pan,1.+pan])
def note(at,mid,d,vol,pan=0.,kind=0):
    t=time(d+.52)
    f=440*2**((mid-69)/12)
    env=np.minimum(1.,t/(.23 if kind==0 else .07))*np.clip((d+.52-t)/.59,0,1)**2
    if kind==2:env=np.minimum(1,t*170)*np.exp(-t*2.8)
    a=2*np.pi*f*t+.095*np.sin(32*t+mid)
    if kind==0:
        y=sum(np.sin(a*k*(1+det)+rng.uniform(-3,3))/k**1.52 for k in range(1,7) for det in [-.003,0,.0024])*.45
    elif kind==1:
        y=np.sin(a)+.49*np.sin(2*a)+.27*np.sin(3*a)+.12*np.sin(4*a)
    else:y=np.sin(a)+.32*np.sin(a*2.01)+.11*np.sin(a*4.09)
    mix(at,y*env*vol,pan)
def drum(at,vol):
    t=time(1.7)
    mix(at,(np.sin(2*np.pi*(46*t-1.8*np.exp(-27*t)))+.26*np.sin(t*517)+rng.normal(0,.25,len(t))*np.exp(-t*32))*np.exp(-4*t)*vol)
chords=[[38,50,57,62,66],[33,52,57,61,64],[35,50,54,59,66],[31,50,55,59,62],[38,50,57,62,66],[40,52,55,59,64],[31,50,55,59,66],[33,52,57,62,64],[35,50,57,59,66],[31,50,55,59,62],[38,50,57,62,66],[33,52,57,61,64],[31,50,55,59,62],[33,52,57,61,64],[38,50,57,62,66]]
mel=[[62,69],[73,69],[71,66],[67,69],[74,73],[71,67],[69,71],[73,76],[78,74],[79,78],[76,74],[73,69],[71,74],[76,73],[74,74]]
drum(.045,1.1)
for i,ch in enumerate(chords):
    a=1.35+2*i
    for j,m in enumerate(ch): note(a,m,3.4 if i==14 else 2,.16,(-1)**j*.48)
    for j,m in enumerate(mel[i]):
        if i==14 and j:continue
        note(a+j,m,3. if i==14 else 1,.16,-.1,1)
        note(a+j+.015,m-12,2.9 if i==14 else .97,.105,.21,1)
    for j in range(8):
        note(a+.25*j,ch[[1,2,3,4,2,4,3,2][j]]+12,.52,.069,.53*(j%2*2-1),2)
    drum(a,.72 if i>=6 else .36)
    if 5<=i<14:drum(a+1.48,.27)
    if i in [0,6,8,12,14]:
        t=time(2.1)
        mix(a-.78,rng.normal(0,.048,len(t))*np.exp(-abs(t-.78)*4.7))
for j in range(15):
    shift=int(R*(.049+.044*j))
    song[shift:]+=song[:-shift,::-1]*.107*np.exp(-j*.135)
t=np.arange(len(song))/R
song*=((1-.67*np.minimum(np.clip((t-4.6)/.5,0,1),np.clip((11.95-t)/.55,0,1)))*np.clip((34-t)/2.,0,1))[:,None]
save('home',np.tanh(song*1.06))
