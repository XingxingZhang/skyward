"""SKYWARD II / 054. Draw matched upper, lower and double-sided fin maps."""
from pathlib import Path
from math import pi, sin, cos
from PIL import Image, ImageDraw, ImageFont
import numpy as np

out=Path(__file__).resolve().parent
ice='#e9e9e3'
blue='#224861'
sky='#426783'
fog='#a5b3bc'
navy='#233f59'
for part in range(3):
    rng=np.random.default_rng(570+part)
    fin=part==2
    w,h=(1200,1440) if fin else (2048,2816)
    img=Image.new('RGB',(w,h),ice)
    d=ImageDraw.Draw(img,'RGBA')
    def xy(x,y):
        if fin:return round((x-1.5)*160),round((4-y)*160)
        return round((8+x)*128),round((11-y)*128)
    def line(pts,c='#25323e83',size=2):
        d.line([xy(*p) for p in pts],c,width=size,joint='curve')
    def poly(pts,c):d.polygon([xy(*p) for p in pts],c)
    def star(x,y,r,rot=0):
        for k,col in [(1.16,'#f1f1eb'),(1.08,'#253345'),(.97,'#fff8ec'),(.84,'#b82234')]:
            poly([(x+sin(j*pi/5+rot)*r*k*(1 if j%2==0 else .405),
                   y+cos(j*pi/5+rot)*r*k*(1 if j%2==0 else .405)) for j in range(10)],col)
    def chips(x,y,dist,step,inks,count):
        for _ in range(count):
            i,j=rng.integers(-dist,dist+1,2)
            dx,dy=rng.integers(1,4,2)
            a,b=x+i*step,y+j*step
            d.rectangle([xy(a,b+dy*step),xy(a+dx*step,b)],rng.choice(inks))
    if fin:
        for side in range(2):
            z=-side*4.5
            for j in range(21):
                v=j*.12
                lo=4.05+v*1.04+rng.integers(-2,3)*.12
                hi=7.18-.19*v+rng.integers(-2,3)*.12
                if hi>lo:
                    d.rectangle([xy(lo,z+v+.12),xy(hi,z+v)],navy)
                    for x in (lo,hi):chips(x,z+v,2,.095,[ice,navy,blue],2)
            poly([(5,z+2.34),(8,z+2.34),(8,z+3.8),(5,z+3.8)],'#c6cdcb')
            line([(4,z+.37),(7.86,z+.37)])
            line([(4.5,z+2.32),(7.6,z+2.32)])
            line([(6.97,z+.26),(6.92,z+2.37)],'#2433405e')
            star(6.29,1.55+z,.395)
            label=Image.new('RGBA',(166,60))
            font=ImageFont.truetype('C:/Windows/Fonts/bahnschrift.ttf',52)
            ImageDraw.Draw(label).text((83,29),'054',font=font,anchor='mm',fill=navy,stroke_width=2,stroke_fill=ice)
            if side:label=label.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            x,y=xy(5.89,.715+z)
            img.paste(label,(x-83,y-30),label)
    else:
        for s in [-1,1]:
            def stroke(points,c='#212e3c76',n=2):line([(s*x,y) for x,y in points],c,n)
            def fill(points,c):poly([(s*x,y) for x,y in points],c)
            # The boundary steps forward on the wing and narrows again on the tail.
            for j in range(81):
                y=8.72-j*.224
                edge=np.interp(y,[-9.5,-8.5,-7.5,-6,-5.3,-4.1,-3.5,-2.5,-1,1,3,4.5,6,7,8,8.72],
                                 [.14,.51,.83,2.72,4.84,6.45,5.91,4.85,3.52,2.05,1.32,.94,.81,.55,.37,.08])
                if part:edge=.81*edge+.18
                step=.112
                a=round(edge/step)*step+step*rng.integers(-2,3)
                fill([(0,y), (a,y),(a,y-.225),(0,y-.225)],blue if not part else '#8495a5')
                if j>2 and j<76:
                    for _ in range(4):
                        u=a+step*rng.integers(-4,4)
                        v=y-step*rng.integers(0,2)
                        b=u+step*rng.integers(1,4)
                        if u>.18:
                            ink=rng.choice([blue,blue,sky,ice,ice] if not part else [fog,'#8495a5','#596c7e',ice,ice])
                            fill([(u,v),(b,v),(b,v-step),(u,v-step)],ink)
            if not part:
                fill([(0,4.99),(.94,4.99),(.94,4.77),(1.23,4.77),(1.23,4.1),
                      (1.38,4.1),(1.38,3.54),(.7,3.54),(0,3.34)],blue)
                for j in range(5):
                    fill([(.43+j*.12,-8.14+j*.086),(.55+j*.12,-8.14+j*.086),
                          (.55+j*.12,-9.53),(.43+j*.12,-9.53)],ice if j%2 else fog)
            if part:
                fill([(0,8.48),(.57,7.48),(.76,4.2),(.64,-7.65),(0,-9.2)],'#909fac')
                fill([(.85,1.1),(2.27,.52),(2.04,-4.62),(.88,-4.59)],'#697f92')
            fill([(6.48,-2.1),(7.6,-2.1),(7.6,-6.7),(6.92,-6.7)],'#6e96a6' if not part else '#b1bbbe')
            fill([(2.25,-5.52),(4.21,-6.82),(4.85,-8.02),(3.41,-7.06),(2.6,-6.57)],'#697e95')
            # Riveted panel breaks in the paint.
            for path in [[(.18,3.9),(.5,3.7),(.5,1.54),(.28,.9),(.28,-2.24),(.14,-2.47)],
                [(2.48,1.91),(2.69,.65),(6.92,-3.29)],[(2.7,.68),(2.81,-4.66),(3.28,-5.94)],
                [(3.22,.36),(3.33,-4.63)],[(4.67,-1.06),(4.72,-4.53)],
                [(3.05,-4.59),(5.33,-4.79),(6.94,-4.7)],[(5.33,-4.79),(5.78,-5.93)],
                [(2.18,-5.2),(4.59,-7.64)],[(2.2,-7.92),(4.82,-8.01)],
                [(.48,4.69),(2.23,2.66),(2.66,.42)],
                [(.71,3.29),(.83,2.04),(1.66,1.55),(1.95,1.02),(2.43,.92)]]:
                stroke(path,'#ecf4f72c',3)
                stroke(path,'#14233170',1)
                for a,b in zip(path,path[1:]):
                    for t in np.arange(0,1,.06/max(.05,np.linalg.norm(np.subtract(a,b)))):
                        x,y=np.multiply(a,1-t)+np.multiply(b,t)
                        i,k=xy(s*(x+.027),y-.025)
                        d.ellipse((i-1,k-1,i+1,k+1),'#1e2d3b5d')
            for y in [8.5,7.45,5.73,4.02,2.9,1.42,.29,-1.65,-3.9,-4.32,-5.1,-6.9,-8.41]:
                stroke([(0,y),(.38,y),(.56,y-.095),(2.43,y-.095)],'#17293d56',1)
            for k in range(58):
                x=rng.choice([.5,1.4,2.32,3.61,4.2,5.08,6.27])+rng.uniform(-.19,.19)
                y=rng.uniform(-5.33,4.31)
                stroke([(x,y),(x+.052,y),(x+.052,y-.096),(x,y-.096),(x,y)],'#22344c86',1)
                stroke([(x+.077,y),(x+.123,y)],'#eff0df80',2)
            star(s*5.93,-3.67,.456,-s*.15)
    # Low-contrast, non-repeating wear on the paint.
    pix=np.asarray(img).astype(np.float32)
    for div,gain in [(1,2.3),(12,1.8),(64,2.8),(256,3.5)]:
        v=rng.normal(size=(h//div,w//div)).astype(np.float32)
        layer=Image.fromarray(v).resize((w,h),Image.Resampling.BICUBIC)
        pix+=gain*np.asarray(layer)[:,:,None]
    im=Image.fromarray(np.clip(np.rint(pix/2)*2,0,255).astype('uint8'))
    im.save(out/f'Paint7_{part}.png')
