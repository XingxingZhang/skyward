"""Prepare offline landscape assets from Poly Haven JPG / RGBE originals.
Pass the asset directory containing <id>_Diffuse.jpg, <id>_nor_gl.jpg etc.
Run from the game repo root using Pillow, SciPy and NumPy.
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import zoom,gaussian_filter
import sys,subprocess
dst=Path("Game/landscape")
src=Path(sys.argv[1])
dst.mkdir(exist_ok=True)
rng=np.random.default_rng(723)
def put(name,arr,q=92):
    img=Image.fromarray(np.uint8(np.clip(arr*255+.5,0,255)))
    if arr.shape[-1]==4:img.save(dst/(name+'.png'))
    else:img.save(dst/(name+'.jpg'),quality=q,subsampling=0)
def load(asset,channel='Diffuse',side=1024):
    im=Image.open(src/(asset+'_'+channel+'.jpg')).convert('RGB').resize((side,side),1)
    return np.asarray(im,dtype='f')/255
def z(a):return (a-a.mean())/(a.std()+1e-5)
def texture(name,key,side,rough=False):
    col=load(key,'Diffuse',side).mean(axis=2)
    n=load(key,'nor_gl',side)
    val=.5+.186*z(col)
    if rough:
        ao=load(key,'AO',side)[:,:,0]
        val*=.55+.45*ao
        r=load(key,'Rough',side)[:,:,0]
        put(name,np.dstack([n[:,:,:2],val,r]))
    else:put(name,np.dstack([n[:,:,:2],val]),96)
texture('strata','rock_face_03',2048,True)
texture('turf','aerial_grass_rock',1024)
texture('asphalt','asphalt_track',1024,True)
texture('cliffs','cliff_side',1024)
def channel(key):return .5+.18*z(load(key).mean(axis=2))
put('coasts',np.dstack([channel('coast_sand_01'),channel('snow_field_aerial'),channel('coral_ground_02')]),96)
def field(n,w=1024,h=1024,aspect=1.):
    a=rng.normal(size=(max(2,int(n*aspect*h/w)),n)).astype('f')
    return z(zoom(a,(h/a.shape[0],w/n),mode='grid-wrap',grid_mode=True))
cloudnoise=sum(.58**i*field(4*2**i) for i in range(8))
coarse=sum(.68**i*field(11*2**i) for i in range(6))
put('weather',np.stack([.5+z(cloudnoise)*.18,.5+z(coarse)*.19,.54-.2*z(abs(field(47)+.4*field(180)))],-1),97)
wave=sum(.56**i*field(10*2**i,aspect=2.) for i in range(6))
b,a=np.gradient(wave)
put('swell',np.stack([.5+.16*z(a),.5+.16*z(b),.5+.17*z(wave)],-1),98)
# Luminance and coverage for three different cumulus banks.
for i in range(3):
    w,h=768,384
    y,x=np.indices((h,w),dtype='f')
    x/=w;y/=h
    density=np.zeros_like(x)-3.
    for j in range(39):
        u=rng.uniform(.15,.85)
        r=rng.uniform(.04,.135)*(1.23-1.23*abs(u-.5))
        v=.685-(.45-abs(.5-u))*rng.uniform(.1,1.05)
        density=np.maximum(density,1.-((x-u)/r)**2-((y-v)/(r*rng.uniform(1.2,2.6)))**2)
    noise=sum(.63**j*field(9*2**j,w,h) for j in range(7))
    edge=np.minimum(np.minimum(x,1-x),np.minimum(y,1-y))
    a=np.clip((density+.40+noise*.39)*.72,0,1)*np.clip((.83-y)*8,0,1)*np.clip(edge*12,0,1)
    a=gaussian_filter(a,1.1)
    lum=1.-.73*y+.077*noise+.104*(a-gaussian_filter(a,14))
    put('cloud%d'%i,np.stack([lum,lum,lum,a],-1))
for name,key in [('noon','kloofendal_48d_partly_cloudy_puresky'),('evening','industrial_sunset_02_puresky')]:
    b=subprocess.check_output([sys.argv[2],'-v','error','-i',str(src/(key+'.hdr')),'-f','rawvideo','-pix_fmt','gbrpf32le','-'])
    a=np.frombuffer(b,'<f4').reshape(3,2048,4096)[[2,0,1]].transpose(1,2,0)
    put(name,np.log2(1+np.clip(a,0,None)*8)/6.,97)

from PIL import ImageDraw
rng=np.random.default_rng(372)
def tree_bank():
    for cold in range(2):
        img=Image.new('RGBA',(1024,512))
        draw=ImageDraw.Draw(img)
        def tint(v):
            return (int(v),int(v),int(v),255)
        for j in range(2):
            x=j*512+256
            draw.polygon([(x-8,510),(x+9,510),(x+2,81),(x-3,81)],fill=tint(42))
            if cold:
                for k in range(38):
                    y=400-9.7*k
                    span=164*(1.-k/40.)**.8
                    for side in [-1,1]:
                        end=x+side*span*rng.uniform(.7,1.38)
                        yend=y+rng.uniform(10,61)
                        draw.line((x,y,end,yend),fill=tint(45),width=6)
                        for step in np.linspace(0,1,46):
                            px=x+(end-x)*step+rng.normal(0,6)
                            py=y+(yend-y)*step+rng.normal(0,9)
                            length=rng.uniform(12,35)
                            draw.polygon([(px-14,py+10),(px+14,py+8),(px+side*4,py-length)],fill=tint(57+int(70*step)+rng.integers(0,39)+k))
            else:
                for k in range(85):
                    theta=rng.random()*np.pi*2
                    r=rng.uniform(0,1)
                    dx=np.cos(theta)*r*174
                    dy=np.sin(theta)*r*159
                    px=x+dx
                    py=229+dy
                    rad=rng.integers(31,67)
                    draw.ellipse((px-rad,py-rad*.7,px+rad,py+rad*.7),fill=tint(47))
                for k in range(135):
                    theta=rng.random()*np.pi*2
                    r=rng.uniform(0,1)
                    dx=np.cos(theta)*r*181
                    dy=np.sin(theta)*r*164
                    px=x+dx
                    py=220+dy
                    value=129-.28*dy+.17*dx+rng.normal(0,14)
                    for _ in range(157):
                        a,b=rng.normal(0,18,2)
                        size=rng.uniform(1,12)
                        draw.ellipse((px+a-size,py+b-size*.78,px+a+size,py+b+size*.78),fill=tint(np.clip(value-b*1.6+rng.uniform(-34,30),28,255)))
        img.resize((512,256),Image.Resampling.LANCZOS).save(dst/('pine.png' if cold else 'canopy.png'))
tree_bank()
