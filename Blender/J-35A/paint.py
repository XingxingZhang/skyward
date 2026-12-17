"""Draw the J-35A finish in the UV layout used by both Blender and Godot."""
from pathlib import Path
from math import sin,cos,pi
import numpy as np
from PIL import Image, ImageDraw, ImageFont

out=Path(__file__).resolve().parent
def font(size):
    f=Path('C:/Windows/Fonts/bahnschrift.ttf')
    return ImageFont.truetype(str(f),size) if f.exists() else ImageFont.load_default(size=size)

for id,base in enumerate(('#808b9f','#727e90','#515e72')):
    fin=id==2
    w,h=(1024,1280) if fin else (1920,2880)
    rng=np.random.default_rng(350006+id)
    img=Image.new('RGB',(w,h),base)
    d=ImageDraw.Draw(img,'RGBA')
    def pt(x,y):
        return (round((x-3)*w/6),round((3.6-y)*h/8)) if fin else (round((x+7.5)*128),round((11.5-y)*128))
    def line(p,c='#27334770',width=2):
        d.line([pt(*q) for q in p],fill=c,width=width,joint='curve')
    def poly(p,c):d.polygon([pt(*q) for q in p],fill=c)
    def label(x,y,text,size,angle=0,flip=False,tint='#d4dce9'):
        a=Image.new('RGBA',(size*5,size*2))
        ImageDraw.Draw(a).text((size*2.5,size),text,font=font(size),fill=tint,anchor='mm')
        if flip:a=a.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        a=a.rotate(angle,resample=Image.Resampling.BICUBIC)
        u,v=pt(x,y)
        img.paste(a,(round(u-a.width/2),round(v-a.height/2)),a)
    if fin:
        for flip in (0,1):
            off=4*flip
            def seg(p,c='#2d3c51',width=2):
                line([(x,z-off) for x,z in p],c,width)
            poly([(6.24,3.18-off),(7.17,2.682-off),(8.61,2.68-off),(8.67,3.48-off)],'#b8bfca')
            seg([(3.72,.21),(6.774,2.73),(7.62,2.69),(8.145,2.162),(7.255,.285)],'#a8b2c3',16)
            seg([(6.995,2.66),(7.46,2.26),(6.548,.406),(4.056,.375)])
            seg([(4.513,.79),(5.38,1.505),(5.664,1.48)],'#94a2b3',3)
            seg([(5.28,1.21),(5.677,1.53)],'#d4ceb2',7)
            label(6.17,.77-off,'350006',38,0,bool(flip),'#bcc5d1')
            label(6.89,2.305-off,'75',37,0,bool(flip),'#aab7c9')
    else:
        for s in [-1,1]:
            def trace(seq,*args):line([(s*x,y) for x,y in seq],*args)
            def fill(seq,c):poly([(s*x,y) for x,y in seq],c)
            fill([(2.04,.784),(6.906,-3.417),(6.964,-3.681),(2.104,.39)],'#d7dfeb48')
            trace([(2.103,.402),(6.84,-3.668)])
            fill([(2.08,-4.868),(5.965,-4.105),(5.978,-4.927),(2.133,-5.754)],'#2b384c47')
            trace([(2.126,-4.88),(5.976,-4.128),(5.961,-5.109)],'#3c4c60be',3)
            trace([(2.185,-4.791),(4.331,-4.356),(4.331,-5.222)],'#27334798',2)
            trace([(4.349,-4.411),(4.349,-5.245)],'#c5ccd598',2)
            trace([(2.065,.788),(2.082,.318),(2.493,-.077),(2.502,-2.892),(2.122,-3.318),(2.104,-4.408)])
            trace([(4.53,-1.797),(4.526,-3.216),(4.746,-3.457),(4.732,-4.283)],'#2d364932')
            trace([(2.64,-3.994),(4.296,-3.657),(4.309,-4.304)],'#d7dee32a')
            trace([(1.956,-6.32),(4.36,-7.936)],'#bbc6d36a',4)
            trace([(2.055,-8.741),(4.416,-8.291)])
            trace([(.45,6.59),(.522,6.428),(.522,5.031),(.746,4.723)])
            trace([(1.013,3.44),(1.635,3.837),(1.706,3.381)],'#d2d9e487',4)
            trace([(1.972,1.001),(1.645,.722),(1.65,.984),(1.972,1.168)],'#29344777',3)
            trace([(.21,-.139),(.447,-.386),(.441,-1.305),(.312,-1.458)])
            trace([(.171,-2.846),(.264,-3.344),(.275,-5.558),(.503,-6.15)])
            for y in [7.84,6.96,4.105,3.07,2.132,1.289,.13,-1.501,-2.085,-4.138,-5.312,-6.169]:
                trace([(0,y),(.254,y),(.395,y-.095),(.774,y-.084)],'#23344a38',1)
            for x,y in [(2.157,-.442),(4.611,-2.124),(6.618,-4.128),(.772,4.526),(.566,3.067),(.692,-4.745)]:
                trace([(x-.036,y),(x+.036,y)],'#d7e1edcc',7)
                trace([(x-.033,y-.082),(x+.033,y-.082)],'#364053a2')
            for j in range(24):
                x=2.608+j*.132
                y=-4.96+.192*(x-2.08)
                trace([(x,y),(x+.015,y)],'#1a284b77',2)
            # Outline insignia and stencilled numerals on both sides.
            x,y=3.495,-3.51
            ink='#cad3e1db' if id==0 else '#a7b5c9a1'
            shape=[(x+sin(t*pi/5)*(.282 if t%2==0 else .112),y+cos(t*pi/5)*(.282 if t%2==0 else .112)) for t in range(11)]
            trace(shape,ink,3)
            for sign in (-1,1):
                trace([(x+sign*.275,y+.082),(x+sign*.685,y+.082),(x+sign*.685,y-.097),(x+sign*.208,y-.097)],ink,3)
            if id==0:label(s*3.918,-4.937,'05',64,12*s)
            else:
                trace([(1.146,1.906),(1.146,-2.563),(.978,-2.737),(0,-2.739)],'#384251',3)
                trace([(1.154,1.904),(.928,2.081),(0,2.084)],'#384251',3)
                trace([(0,2.081),(0,-2.741)],'#384251',3)
        if id==0:
            for y in (2.56,2.44,-4.899,-5.149):
                line([(-.108,y),(.108,y)],'#495972',7)
                line([(-.108,y+.03),(.108,y+.03)],'#c5d0dd',3)
            poly([(-.119,-1.839),(0,-1.701),(.119,-1.839),(.086,-2.096),(0,-2.302),(-.086,-2.096)],'#d9e0e7')
            line([(-.05,-1.943),(.05,-1.943)],'#727e90',14)
    grain=rng.normal(0,1.52,(h//2,w//2,1)).repeat(2,0).repeat(2,1)
    wash=np.asarray(Image.fromarray(rng.normal(0,1.84,(32,23)).astype('float32')).resize((w,h),Image.Resampling.BICUBIC))[:,:,None]
    pixels=np.clip(np.asarray(img)+grain+wash,0,255).astype('uint8')
    Image.fromarray(pixels).quantize(192,dither=Image.Dither.NONE).convert('RGB').save(out/f'Paint1_{id}.png')
