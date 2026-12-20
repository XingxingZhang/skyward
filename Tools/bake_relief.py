"""Bake seamless 20 m terrain, relief normals, ambient occlusion and horizon masks.
Run from repo root after Tools/base_relief.gd, with numpy, scipy and Pillow.
No Python or network access is needed by the game at runtime.
"""
from pathlib import Path
import numpy as np
from scipy import ndimage as nd
from PIL import Image
import sys

DST=Path("Game/landscape")
DST.mkdir(exist_ok=True)
N=1536
def norm(a):
    return (a-a.mean())/max(1e-5,a.std())

def smooth(a):
    a=np.clip(a,0,1)
    return a*a*(3-2*a)

def bake(region,src):
    rng=np.random.default_rng(6707+region)
    def field(cells):
        g=rng.normal(size=(cells,cells)).astype('f')
        return norm(nd.zoom(g,N/cells,mode='grid-wrap',grid_mode=True))
    coarse=np.fromfile(src/("base%d.raw"%region),dtype='<f4').reshape(384,384)
    z,x=(np.indices((N,N),dtype='f')-N/2)*20
    # Keep the flight corridor, course and airport clear while breaking up
    # straight segments and angular 80 m ridges outside of it.
    warp=[field(62)*35+field(190)*13+field(440)*5 for _ in (0,1)]
    h=nd.map_coordinates(coarse,[(z+warp[0])/80+192,(x+warp[1])/80+192],order=3,mode='grid-wrap')
    ridges=norm(.5-np.abs(field(155)))+norm(.5-np.abs(field(325)))*.56+field(700)*.18
    h+=ridges*(4+smooth((h-8)/310)*(24 if region else 18))
    h+=field(415)*4+field(840)*1.6
    # A shallow, sandy littoral contrasts with steep granite fjords.
    if region==0:
        h=h*(.45+.55*smooth(np.abs(h)/150))
        h=np.where(h>680,680+(h-680)*.72,h)
    else:
        h+=smooth((h-420)/690)*(field(210)*17+np.maximum(0,ridges)*16)
    dist=np.maximum(abs(x)-286,abs(z-9600)-1170)
    h=np.minimum(h, -22+smooth(dist/360)*2400)
    h=np.minimum(h, (14460-np.maximum(abs(x),abs(z)))*.62)
    h=np.maximum(h,-740)
    # Flat waterfront sites. Low town blocks and piers meet the ocean at the quay.
    for cx,cz,half_x,half_z,side in [(-900,3870,305,430,-1),(1320,-760,278,345,1),(-2120,-7110,255,320,-1),(2010,5350,218,305,1)]:
        along=z-cz
        across=(x-cx)*side
        d=np.maximum(np.abs(along)-half_z,np.maximum(across-half_x,-across-half_x-215))
        w=1-smooth((d-22)/285)
        shelf=np.where(across<-half_x-25,-26.,8.+np.maximum(across-half_x+5,0)*.1)
        h+=w*(shelf-h)
    # Bake high frequency self-shadow and soft sky occlusion once instead of
    # tracing terrain shadows in the pixel shader during flight.
    y=np.maximum(0,h)
    cavity=np.zeros_like(y)
    for spacing,strength in [(1.6,.28),(6,.30),(22,.32),(50,.19)]:
        v=nd.gaussian_filter(y,spacing,mode='wrap')
        cavity+=strength*np.clip((v-y)/(spacing*13.),-.22,1.)
    def shadow(sx,sz,sy):
        occlusion=np.zeros_like(y)
        for distance in [1,2,3,5,7,9,12,15,19,24,30,37,45,55,68,83,102,128,156,192,235,288,360]:
            dh=np.roll(y,(-round(distance*sz),-round(distance*sx)),(0,1))-y
            penumbra=5+distance*1.4
            occlusion=np.maximum(occlusion,smooth(.5+(dh-distance*20*sy)/(2*penumbra)))
        return nd.gaussian_filter(occlusion,.73,mode='wrap')
    occl=1-np.maximum(cavity,0)
    light=np.stack((occl,1-shadow(.86,.5,1.05),1-shadow(-.29,-.96,.156),np.clip(-h/365,0,1)),axis=2)
    label=['isles','fjord'][region]
    Image.fromarray(np.uint8(np.clip(light,0,1)*255+.5)).save(DST/(label+"_light.png"))
    e=np.rint(np.clip((h+768)*20,0,65535)).astype('uint16')
    dz,dx=np.gradient(nd.gaussian_filter(h,.46,mode='wrap')/20)
    div=np.sqrt(dx*dx+dz*dz+1)
    pixels=np.stack([e//256,e%256,127.5-127.5*dx/div,127.5-127.5*dz/div],axis=2).astype('uint8')
    Image.fromarray(pixels).save(DST/(label+"_relief.png"))
    print(label,'elevation',h.min(),h.max(),flush=True)
if __name__=='__main__':
    for region in range(2):bake(region,Path(sys.argv[1]))
