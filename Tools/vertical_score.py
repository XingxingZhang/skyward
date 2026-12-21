"""Original instrumental loop for the arcade campaign, no external samples."""
from pathlib import Path
import numpy as np,wave
R=22050
rng=np.random.default_rng(77)
song=np.zeros(R*120)
def add(at,a):
 j=int(R*at)
 song[j:min(j+len(a),len(song))]+=a[:len(song)-j]
def tone(at,n,d,l,voice):
 t=np.arange(int(R*d))/R
 ph=t*2*np.pi*440*2**((n-69)/12)
 if voice==1:
  x=np.sin(ph)+.41*np.sin(ph*2.002)+.24*np.sin(ph*3.01)
  x*=np.exp(-t*8)*np.minimum(t*350,1)
 elif voice==2:
  x=np.tanh(1.2*np.sin(ph)+.39*np.sin(2*ph))*np.exp(-t*3.)*np.minimum(t*220,1)
 else:
  x=sum(np.sin(ph*f+i)*1.2/f**1.44 for i,f in enumerate([.997,1.004,2,3,4.01,5.]))*.41
  x*=np.minimum(t*4,1)
 add(at,x*l*np.clip((d-t)*8,0,1))
for i in range(60):
 chord=[[38,45,50,53,57,64],[34,41,46,53,57,62],[29,41,48,53,57,60],[36,43,48,52,55,62]][i%4]
 pos=2*i
 for note in chord[1:]:tone(pos,note,2.42,.119,0)
 for k in range(8):
  tone(pos+k*.25,chord[[2,3,4,5,2,4,5,3][k]]+12,.47,.135 if i>6 else .075,1)
  if k%2:tone(pos+k*.25,chord[0]+(12 if k==5 else 0),.24,.28,2)
  t=np.arange(int(R*.44))/R
  if k in ([0,3,4,6] if i>6 else [0,4]):
   add(pos+k*.25,np.sin(6.283*(46*t-2.62*np.exp(-32*t)))*.52*np.exp(-10*t))
  if i>4:add(pos+k*.25,rng.normal(0,.067,len(t))*np.exp(-t*(34 if k%2 else 81)))
 if i>7 and i%8<6:
  for k,n in enumerate([chord[2],chord[4],chord[5]]):
   tone(pos+[0,.96,1.5][k],n+12,1.14 if k==0 else .67,.157,0)
song[-R*3:]*=np.linspace(1,0,R*3)
song[:R]*=np.linspace(0,1,R)
with wave.open('Game/vertical/score.wav','wb') as f:
 f.setparams((1,2,R,0,'NONE',''))
 f.writeframes((np.tanh(song)*26000).astype('<i2').tobytes())
