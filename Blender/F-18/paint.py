"""F/A-18F naval finish. Aircraft coordinates are shared with studio.py."""
from pathlib import Path
from math import sin, cos, pi
from PIL import Image, ImageDraw, ImageFont
import numpy as np

here=Path(__file__).parent
font=Path('C:/Windows/Fonts/bahnschrift.ttf')
for layer,color in enumerate(['#929fab','#adb6be','#424e5b']):
    fin=layer==2
    w,h=(1024,1536) if fin else (2048,3072)
    img=Image.new('RGB',(w,h),color)
    draw=ImageDraw.Draw(img,'RGBA')
    def pt(x,y):
        return (round((x-3)*w/6),round((4.3-y)*h/9)) if fin else (round((x+8)*128),round((12-y)*128))
    def line(p,c='#222f3e93',width=2):
        draw.line([pt(*xy) for xy in p],fill=c,width=width,joint='curve')
    def poly(p,c):
        draw.polygon([pt(*xy) for xy in p],fill=c)
    def text(x,y,word,size,angle=0,mirror=False,c='#303a44'):
        face=ImageFont.truetype(str(font),size) if font.exists() else ImageFont.load_default(size=size)
        stamp=Image.new('RGBA',(size*8,size*2))
        ImageDraw.Draw(stamp).text((size*4,size),word,font=face,anchor='mm',fill=c)
        if mirror:stamp=stamp.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        stamp=stamp.rotate(angle,expand=True,resample=Image.Resampling.BICUBIC)
        u,v=pt(x,y)
        img.paste(stamp,(u-stamp.width//2,v-stamp.height//2),stamp)
    def seam(p,weight=2):
        line([(x,y-.018) for x,y in p],'#e5edf343',weight)
        line(p,'#27384879',weight)
        for (x,y),(a,b) in zip(p,p[1:]):
            count=int(((a-x)**2+(b-y)**2)**.5*14)
            for i in range(count):
                t=i/count
                u,v=pt(x+(a-x)*t+.028,y+(b-y)*t+.034)
                draw.ellipse((u-1,v-1,u+1,v+1),'#1d2a3757')
    def hatch(x,y,W,H):
        r=.035
        seam([(x+r,y),(x+W-r,y),(x+W,y-r),(x+W,y-H+r),(x+W-r,y-H),(x+r,y-H),(x,y-H+r),(x,y-r),(x+r,y)],1)
    if fin:
        for flip in (0,1):
            off=4.5*flip
            def f(*pts):return [(x,y-off) for x,y in pts]
            poly(f((3,.03),(8,.03),(8,.7),(3,.24)),'#8b96a0')
            poly(f((4,3.25),(8,2.99),(8,3.55),(4,3.9)),'#2a3542')
            line(f((4.92,3.23),(7.56,3.04)),'#d3a256',12)
            line(f((4.92,3.16),(7.56,2.97)),'#c4c8c7',2)
            seam(f((6.54,.2),(6.59,2.79),(7.5,2.73)))
            seam(f((3.89,.43),(5.53,2.84),(6.56,2.79)))
            seam(f((4.63,1.46),(6.55,1.43)))
            for j in range(8):
                line(f((6.91,2.68-j*.29),(7.32,2.68-j*.29)),'#1b2a3962',2)
            text(5.91,2.43-off,'AG',133,0,bool(flip),'#c2cbd0')
            text(5.66,.82-off,'437',65,0,bool(flip),'#c1c9cf')
            poly(f((5.75,2.02),(5.25,1.51),(5.58,1.55),(5.28,1.1),(6.16,1.77),(5.78,1.73),(6.04,2.02)),'#ceaa6d')
            line(f((6.77,.82),(7.1,.82)),'#ede2ae',7)
    else:
        for sign in (-1,1):
            def f(*pts):return [(sign*x,y) for x,y in pts]
            # Navy grey paint, walkways, fold hinges and access panels.
            poly(f((.58,3.94),(.99,3.07),(.69,3.22)),'#344250')
            poly(f((.78,-.84),(1.06,-.86),(1.02,-4.51),(.71,-4.52)),'#303a472b')
            seam(f((1.82,-.12),(6.52,-2.58)))
            seam(f((1.88,-.65),(6.46,-2.87)))
            seam(f((1.36,-3.32),(4.54,-3.61),(6.51,-3.83)),3)
            seam(f((1.26,-3.43),(4.53,-3.71),(6.55,-3.9)),1)
            for x in [4.73,4.79,4.87]:
                seam(f((x,-1.57),(x,-4.51)),2)
            seam(f((1.95,.37),(1.95,-.84),(1.28,-1.12),(1.27,-3.35)))
            seam(f((1.91,-4.18),(4.78,-4.26),(6.49,-4.18)),1)
            seam(f((1.3,-7.55),(3.65,-8.7)))
            seam(f((1.55,-5.98),(3.52,-7.85)))
            seam(f((.54,4.82),(1.04,2.66),(1.56,1.52),(1.82,.43)))
            for y in [1.9,1.31,.68,.22,-.91,-2.15,-3.45,-4.32,-4.84,-6.11,-6.64,-7.18]:
                seam(f((0,y),(.32,y),(.5,y-.09),(1.32,y-.09)),1)
            for x,y,W,H in [(2.19,-1.32,.46,.43),(3.24,-2.9,.62,.38),(5.32,-3.25,.55,.43),(1.33,1.03,.25,.48),(.65,.67,.52,.68),(.48,-5.7,.44,.72),(.28,4.92,.22,.51),(.66,-3.84,.42,.33),(.78,-1.59,.33,.52)]:
                hatch(sign*x,y,sign*W,H)
            for j in range(6):
                x=.4+j*.089
                line(f((x,-4.81),(x-.028,-5.2)),'#2b3845',5)
            for j in range(5):
                x=2.19+j*.48
                hatch(sign*x,-3.19,.11,.065)
            if layer==0:
                text(sign*4.27,-4.03,'437',48)
                text(sign*1.32,-1.82,'NO STEP',11,90)
                text(sign*.98,.89,'RESCUE',13,90)
                for y in [6.82,6.72,6.62,6.52]:
                    line(f((.038,y),(.172,y)),'#33404c',6)
            if layer==1:
                text(sign*4.27,-4.03,'437',45,180,True)
                for y in [6.1,5.8,1.2,-2.7,-3.2]:
                    poly(f((.14,y),(.34,y),(.34,y-.19),(.14,y-.19)),'#495662')
        for y in (7.48,6.86,6.19,5.76,4.95,3.89,3.12):
            seam([(-.76,y),(.76,y)],1)
        for y in (.13,-.16,-1.46,-2.28,-4.63):
            hatch(-.29,y,.58,.39)
        cx=-5.53 if layer==0 else 5.53
        cy=-3.19
        def circle(r,c):
            u,v=pt(cx,cy)
            draw.ellipse((u-r,v-r,u+r,v+r),c)
        poly([(cx-.58,cy+.089),(cx+.58,cy+.089),(cx+.58,cy-.089),(cx-.58,cy-.089)],'#485867')
        for step in [-.044,.044]:
            line([(cx-.55,cy+step),(cx+.55,cy+step)],'#a9b5bd',5)
        circle(35,'#455664')
        poly([(cx+sin(t*pi/5)*(.098 if t%2 else .245),cy+cos(t*pi/5)*(.098 if t%2 else .245)) for t in range(10)],'#b4bfc5')
    rng=np.random.default_rng(18437+layer)
    lum=np.zeros((h,w),dtype=np.float32)
    for scale,amp in [(150,3.1),(38,2.3),(13,1.3),(4,1.2),(1,1.25)]:
        cloud=rng.normal(0,amp,(h//scale,w//scale)).astype('f')
        lum+=np.asarray(Image.fromarray(cloud).resize((w,h),Image.Resampling.BICUBIC))
    if not fin:
        x=(np.arange(w)-w/2)/128
        y=(h/2-np.arange(h))/128
        for x0,y0,A,B,t in [(.58,.32,.22,3.2,19),(.66,-5,.14,1.28,22),(1.11,-5.75,.32,1.62,12),(4.8,-3,.07,1.6,16),(2.1,-2,.17,2,10),(1.73,1.01,.12,1.28,9)]:
            lum-=t*np.exp(-((abs(x)-x0)/A)**2)[None,:]*np.exp(-((y-y0)/B)**2)[:,None]
    pixels=(np.asarray(img).astype('f')+lum[:,:,None]).clip(0,255).astype('uint8')
    Image.fromarray(pixels).quantize(160,dither=Image.Dither.NONE).convert('RGB').save(here/f'Paint5_{layer}.png')
