"""Draw two original sets of diffuse maps. Run with Python, Pillow and NumPy."""
from pathlib import Path
from math import pi, sin, cos
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

for jet in (3,6):
    r=jet==3
    dest=Path(__file__).resolve().parent/('F-22' if r else 'F-35')
    dest.mkdir(exist_ok=True)
    for part in range(3):
        rng=np.random.default_rng(jet*100+part)
        fin=part==2
        w,h=(1200,1440) if fin else (2048,2816)
        base=(['#838991','#737b84','#656c77'] if r else ['#474e5c','#535965','#414957'])[part]
        img=Image.new('RGB',(w,h),base)
        d=ImageDraw.Draw(img,'RGBA')
        def xy(x,y):
            return (round((x-1.5)*w/7.5),round((4-y)*h/9)) if fin else (round((x+8)*128),round((11-y)*128))
        def line(points,col='#1e26335e',size=2):
            d.line([xy(x,y) for x,y in points],col,width=size,joint='curve')
        def fill(points,col):d.polygon([xy(x,y) for x,y in points],col)
        def text(x,y,word,size,flip=False,ink='#bac2c8'):
            label=Image.new('RGBA',(size*7,size*2))
            p=Path('C:/Windows/Fonts/bahnschrift.ttf')
            f=ImageFont.truetype(str(p),size) if p.exists() else ImageFont.load_default(size=size)
            ImageDraw.Draw(label).text((size*3.5,size),word,ink,font=f,anchor='mm')
            if flip:label=label.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            a,b=xy(x,y)
            img.paste(label,(a-label.width//2,b-label.height//2),label)
        def badge(x,y,k,col,inner):
            def p(u,v):return x+k*u,y+k*v
            for sign in (-1,1):
                line([p(sign*u,v) for u,v in ((.81,.28),(2.09,.28),(2.09,-.28),(.81,-.28))],col,3)
                line([p(sign,0),p(sign*2.04,0)],col,3)
            fill([p(sin(t),cos(t)) for t in np.linspace(0,2*pi,42)],col)
            fill([p(sin(t*pi/5)*(.35 if t%2 else .964),cos(t*pi/5)*(.35 if t%2 else .964)) for t in range(10)],inner)
        if fin:
            for side in [0,1]:
                offset=4.5*side
                def trace(points,c='#2f354599',s=2):
                    line([(x,z-offset) for x,z in points],c,s)
                if r:
                    outline=[(3.046,.261),(4.865,3.224),(7.673,3.116),(7.986,1.011),(6.731,.089)]
                    tx,ty=5.93,2.237
                else:
                    outline=[(3.034,.21),(4.817,2.773),(6.373,2.645),(7.039,.841),(6.994,.149)]
                    tx,ty=5.385,1.923
                trace(outline,'#a9adb4',43 if r else 29)
                trace([(x*.88+.668,z*.877+.157) for x,z in outline],'#b2b6bd81',6)
                trace([(outline[2][0]-.56,outline[2][1]-.146),(outline[3][0]-.829,.923),(outline[3][0]-.963,.748)])
                trace([(3.88,.776),(5.34,.768),(5.586,.615),(6.501,.608)])
                trace([(4.084,1.043),(4.701,1.043)],'#d0c9a3bd',6)
                text(tx,ty-offset,'FF' if r else 'LF',118 if r else 91,bool(side),'#adb4bd' if r else '#858d9a')
                text(tx,ty-.65-offset,'AF  143' if r else 'AF  035',41 if r else 33,bool(side),'#b6bdc3')
                trace([(tx-.318,ty-.422),(tx+.295,ty-.422)],'#a7b2ba9d',2)
        else:
            if r and part==0:
                for j in range(76):
                    x,y=rng.uniform(-6,6),rng.uniform(-8,7)
                    a,b=rng.uniform(.55,1.92),rng.uniform(.62,2.59)
                    pts=[]
                    for t in np.linspace(0,2*pi,44):
                        rad=1+.175*sin(4*t+j)+.157*sin(7*t)+rng.normal(0,.069)
                        pts.append((x+a*rad*cos(t),y+b*rad*sin(t)))
                    fill(pts,['#303b4a33','#cbc9c336','#48505a40','#a4a9aa58'][j%4])
                img=img.filter(ImageFilter.GaussianBlur(12))
                d=ImageDraw.Draw(img,'RGBA')
            for sign in [1,-1]:
                def tr(points,*args):line([(x*sign,y) for x,y in points],*args)
                def poly(points,c):fill([(x*sign,y) for x,y in points],c)
                def diamond(x,y,a,b,c):
                    poly([(x-a,y),(x,y+b),(x+a,y),(x,y-b)],c)
                def stitches(a,b,n):
                    for u in np.linspace(.018,.982,n):
                        x,y=np.array(a)*(1-u)+np.array(b)*u
                        tr([(x,y),(x+.013,y)],'#2029327c',2)
                if r:
                    outline=[(2.059,1.21),(6.739,-3.242),(6.646,-4.021),(5.711,-4.848),(2.44,-5.81)]
                    tail=[(1.671,-5.401),(2.422,-5.944),(4.393,-7.792),(4.38,-8.945),(2.648,-9.338),(1.456,-8.174)]
                    for seq in (outline,tail):
                        tr(seq,'#535c66a0',68)
                        tr(seq,'#b9babb',54)
                        tr(seq,'#c9cacaad',12)
                    tr([(2.473,.467),(6.209,-3.183),(6.145,-3.975),(5.58,-4.521),(2.663,-5.456)])
                    tr([(2.376,-4.761),(5.685,-3.795),(6.063,-3.489)],'#242f4089',3)
                    tr([(3.156,-4.584),(3.249,-5.466)],'#d7dee0ac',4)
                    for x in (3.126,4.351,5.62):
                        y=-4.757+(x-2.39)*.288
                        tr([(x,y),(x+.059,y-.984)],'#242b368a',3)
                    poly([(5.71,-4.812),(6.551,-3.951),(6.184,-3.636),(5.666,-4.031)],'#c1c4c4b2')
                    tr([(5.996,-3.803),(5.368,-3.997)],'#dbd6b6ea',7)
                    tr([(2.081,-6.221),(3.928,-7.962),(3.921,-8.639),(2.686,-8.904),(1.976,-8.134)],'#c4c4bd75',17)
                    for k in range(4):
                        y=.389-.231*k
                        tr([(.381+.13*i,y+(.086 if i%2 else -.038)) for i in range(7)],'#3a434f94',2)
                    tr([(.993,4.52),(1.803,3.823),(1.956,1.36),(2.546,.805),(2.969,.334),(2.162,-.101),(2.159,-2.431),(1.703,-3.286)],'#373e489b')
                    poly([(1.186,3.85),(1.591,3.534),(1.441,3.443),(1.071,3.721)],'#424a56')
                    poly([(.649,4.34),(.938,4.039),(.926,3.746),(.645,4.011)],'#252f3c')
                    for x,y,a,b in [(1.691,-1.189,.209,.302),(3.516,-2.196,.121,.121),(1.35,-3.197,.097,.106)]:
                        diamond(x,y,a,b,'#d1d4d37e')
                        diamond(x,y,a*.69,b*.67,'#3a435099')
                    tr([(1.767,1.641),(1.548,.992),(1.592,-1.259),(1.249,-2.166)])
                    for y in (2.192,.856,-2.19,-3.027,-4.14,-5.155):
                        tr([(.037,y),(.229,y-.067),(.643,y-.067),(.839,y-.176),(1.341,y-.176)],'#454d594f',1)
                    tr([(1.67,-2.456),(1.497,-4.841),(1.239,-5.042),(.968,-4.774),(.636,-5.068),(.327,-4.79)],'#393e5080')
                    stitches((2.493,.462),(6.171,-3.156),45)
                    stitches((2.442,-4.789),(5.654,-3.833),42)
                    if (sign<0)==(part==0):
                        badge(5.06*sign,-3.077,.313,'#586575c1','#939ba2')
                else:
                    outline=[(1.959,1.319),(5.587,-1.487),(5.563,-2.46),(1.914,-3.961)]
                    tail=[(1.263,-4.691),(3.666,-6.505),(3.691,-7.433),(1.086,-8.266)]
                    for seq in (outline,tail):
                        tr(seq,'#888d98',31)
                        tr(seq,'#999ca1',8)
                    tr([(2.14,1.059),(5.179,-1.342),(5.102,-2.433),(2.041,-3.635)],'#2a303da2',2)
                    tr([(2.122,-3.194),(5.052,-2.231)],'#838b938d',4)
                    tr([(5.587,-1.505),(5.173,-1.72),(5.162,-2.46),(5.542,-2.493)],'#959ba5',8)
                    tr([(1.411,-5.037),(3.438,-6.594),(3.47,-7.235),(1.201,-7.991)],'#9799a2',17)
                    for y in (2.64,1.806,.932,.109,-.774,-1.67,-2.601,-3.53,-4.47):
                        tr([(.852,y),(.947,y-.096),(1.067,y-.096),(1.153,y-.191),(1.214,y-.141),(1.282,y-.206),(1.414,y-.206),(1.473,y-.141),(1.635,y-.141)],'#9297a070',8)
                    tr([(1.659,2.751),(1.74,2.268),(1.683,1.755),(1.652,.387),(1.689,-1.894),(1.382,-3.271),(1.137,-4.619)],'#8a929e83',9)
                    tr([(.687,2.652),(.785,1.521),(.73,-.501),(.848,-2.694),(.555,-4.651)],'#9297a04f',7)
                    tr([(.399,-1.241),(.447,-2.93),(.372,-4.468)],'#989aa07b',6)
                    tr([(1.92,-.107),(1.877,-1.722),(1.751,-2.461)])
                    stitches((2.122,1.052),(5.176,-1.329),33)
                    if (sign<0)==(part==0):
                        badge(4.552*sign,-1.777,.239,'#d9dee0','#49525e')
                if part==0:
                    for y in (4.244,3.947,3.755):
                        tr([(.457,y),(.521,y-.059),(.583,y-.011)],'#d9d9ce87',3)
                    tr([(.232,4.036),(.264,3.374),(.171,3.198)],'#29313c7c')
                    for x,y in ((1.932,.49),(.667,-1.725),(.97,-4.078),(1.478,2.905)):
                        tr([(x,y),(x+.104,y)],'#d6d6d38c',3)
                else:
                    b=1.645 if r else 1.591
                    tr([(0,1.622),(.504,1.579),(.776,1.728),(1.104,1.631),(b,.956),(b,-2.677),(1.183,-3.331),(.516,-3.536),(.283,-3.387),(0,-3.496)],'#282e397a',4)
                    for k in range(4):
                        diamond(1.948,-2.441+k*.391,.127,.123,'#313f4c')
                        diamond(1.948,-2.441+k*.391,.069,.074,'#7c848a')
            if part==0:
                y=1.057 if r else 2.426
                c='#cbd0d1' if not r else '#afb5ba'
                fill([(-.441,y),(.441,y),(.19,y-.756),(-.19,y-.756)],c)
                for a in (-1,1):line([(a*.294,y),(a*.131,y-.723)],'#2b3239',9)
                for j in range(3):line([(-.081,y-.132-.191*j),(.081,y-.132-.191*j)],'#1b2228',5)
                fill([(-.181,y-.812),(0,y-.745),(.181,y-.812),(.179,y-1.421),(0,y-1.611),(-.186,y-1.419)],'#505966')
                if not r:
                    fill([(0,y-1.589),(-.241,y-1.976),(.241,y-1.976)],'#d3d8da')
                    for k in range(3):
                        cy=-.626-.674*k
                        line([(.277*sin(t),cy+.267*cos(t)) for t in np.linspace(0,2*pi,28)],'#959ba688',4)
                        line([(-.091,cy),(.092,cy)],'#d4d6ce88',4)
                else:
                    fill([(0,-2.211),(.201,-2.403),(.182,-2.745),(0,-2.887),(-.182,-2.745),(-.201,-2.403)],'#3a4351')
                    line([(0,-2.911),(0,-5.672)],'#373d44a1',21)
        noise=rng.normal(0,1.89 if r else 1.49,(h//2,w//2,1)).repeat(2,0).repeat(2,1)
        for scale,k in [(28,4.2),(100,3.1),(224,1.66)]:
            a=Image.fromarray(rng.normal(0,k*(1 if r else .368),(int(h*scale/w),scale)).astype('float32'))
            noise+=np.asarray(a.resize((w,h),Image.Resampling.BICUBIC))[:,:,None]
        pix=np.clip(np.asarray(img)+noise,0,255).astype('uint8')
        Image.fromarray(pix).quantize(192,dither=Image.Dither.NONE).convert('RGB').save(dest/f'Paint{jet}_{part}.png')
