"""Paint atlases for the fixed skin, moving wings and two fin faces."""
from pathlib import Path
from math import sin, cos, pi
import numpy as np
from PIL import Image, ImageDraw, ImageFont
out=Path(__file__).resolve().parent
rng=np.random.default_rng(104)
def numbers(txt,x,y,size,angle=0,color='#27323c',reverse=False):
    img=Image.new('RGBA',(size*6,size*2))
    face=Path('C:/Windows/Fonts/bahnschrift.ttf')
    font=ImageFont.truetype(str(face),size) if face.exists() else ImageFont.load_default(size=size)
    ImageDraw.Draw(img).text((size*3,size),txt,font=font,fill=color,anchor='mm',stroke_width=int(size>50),stroke_fill=color)
    if reverse:img=img.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    img=img.rotate(angle,Image.Resampling.BICUBIC,expand=True)
    u,v=pt(x,y)
    atlas.paste(img,(u-img.width//2,v-img.height//2),img)

for i,(w,h,base) in enumerate([(1536,2816,'#929da6'),(3024,1152,'#a4aeb5'),(1024,1536,'#808c96')]):
    atlas=Image.new('RGB',(w,h),base)
    draw=ImageDraw.Draw(atlas,'RGBA')
    def pt(x,y):
        u,v=[((x+6)/12,(11-y)/22),((x+10.5)/21,(2-y)/8),((x-2.8)/6.4,(3.9-y)/8.6)][i]
        return round(u*w),round(v*h)
    def ln(path,c='#29354472',th=2):
        draw.line([pt(*q) for q in path],c,th,joint='curve')
    def fill(path,c):draw.polygon([pt(*q) for q in path],c)
    def disc(x,y,r,c,solid=False):
        p=[(x+r*cos(a),y+r*sin(a)) for a in np.linspace(0,2*pi,41)]
        if solid:fill(p,c)
        else:ln(p,c,2)
    def rect(x,y,a,b,c='#192a3b63',th=2):
        ln([(x,y),(x+a,y),(x+a,y-b),(x,y-b),(x,y)],c,th)
    def seam(a,b,count):
        for t in np.linspace(.015,.985,count):
            x,y=(1-t)*np.array(a)+t*np.array(b)
            ln([(x,y),(x+.014,y)],'#18243287',2)
    def insignia(x,y,r,a):
        def p(u,v):return (x+r*(u*cos(a)-v*sin(a)),y+r*(u*sin(a)+v*cos(a)))
        for m,col in [(1,'#314158'),(.81,'#e1e2db')]:
            fill([p(-1.79*m,-.347*m),p(1.79*m,-.347*m),p(1.79*m,.347*m),p(-1.79*m,.347*m)],col)
        ln([p(-1.46,0),p(1.46,0)],'#ae4c43',4)
        disc(x,y,r,'#354358',True)
        fill([p(sin(j*pi/5)*(.366 if j%2 else .956),cos(j*pi/5)*(.366 if j%2 else .956)) for j in range(10)],'#eef0eb')
    for s in [-1,1]:
        def tr(path,*opts):ln([(x*s,y) for x,y in path],*opts)
        def panel(path,c):fill([(x*s,y) for x,y in path],c)
        if i==0:
            for y in (8.41,7.36,6.35,5.13,4.03,3.51,2.59,1.06,.352,-.44,-1.32,-2.07,-2.743,-3.14,-3.89,-4.88,-5.35,-6.18,-6.72,-7.28,-7.91,-8.64):
                x=.77 if y>4 else 2.41
                tr([(0,y),(.411,y),(.478,y-.069),(x,y-.069)],'#172d4240',1)
                seam((.067*s,y-.036),(.417*s,y-.036),6)
            for x in [.353,.783,1.052,1.59,2.371]:
                tr([(x,3.813 if x<2 else 2.631),(x,-2.864),(x*.89,-3.259),(x*.89,-7.984)],'#1728354d',1)
            for k in range(4):
                y=3.878-k*.465
                panel([(1.152,y),(1.805,y),(1.826,y-.423),(1.16,y-.423)],['#445260','#3a4854'][k%2])
                tr([(1.172,y-.171),(1.804,y-.171)],'#bdc1c637',1)
                seam((1.191*s,y-.395),(1.814*s,y-.395),14)
            panel([(1.284,1.511),(1.874,1.511),(1.874,1.138),(1.284,1.138)],'#444d57')
            tr([(1.115,1.534),(1.181,1.717),(1.774,1.717),(1.91,1.544)])
            for k in range(9):
                tr([(.784,2.12+k*.047),(.999,2.12+k*.047)],'#232a36db',3)
            for x,y in [(1.336,-1.295),(1.917,-4.767),(2.41,-5.348),(.191,-6.855),(.487,-4.113)]:
                disc(x*s,y,.103,'#475561ad')
                tr([(x-.058,y),(x+.061,y)],'#ebebe599',3)
            for y in (1.83,.526,-.426,-1.513):
                rect(s*1.149,y,s*1.193,.943,'#3f4a553f')
            tr([(1.021,-3.037),(2.46,-2.389),(3.129,-1.641),(3.431,-.531)],'#384652cf',3)
            tr([(2.126,-5.529),(3.896,-7.197),(4.988,-8.517)],'#2a405676',2)
            tr([(2.797,-8.553),(4.82,-9.062),(5.273,-8.848)],'#35425280',2)
            panel([(4.776,-9.481),(5.345,-9.47),(5.499,-8.374),(5.055,-8.563)],'#c2c5bcca')
            tr([(4.93,-9.203),(5.05,-8.68)],'#23354bcc',5)
            numbers('NO STEP',s*3.65,-8.946,13,10*s,'#424548')
            tr([(2.25,2.928),(2.358,2.432),(2.737,2.148)],'#983c38d4',4)
            tr([(.401,-5.321),(.441,-6.233),(.334,-6.422),(.33,-7.512),(.185,-7.694)])
        elif i==1:
            def front(x):return .849-.37*x
            def back(x):return -2.933-.145*x
            def row(f,x):return front(x)*(1-f)+back(x)*f
            for t in (.106,.121,.536,.699,.727,.858):
                tr([(x,row(t,x)) for x in (2.683,4.51,6.21,7.451,8.115,9.451)],'#24324197' if t in (.106,.727,.858) else '#34405255',2)
            for j,x in enumerate((3.922,4.97,6.036,7.164,8.247,9.299)):
                tr([(x,row(.117,x)),(x,row(.688,x))],'#34414d4a',1)
                tr([(x-.016,row(.695,x)),(x-.067,row(.748,x)),(x-.047,back(x))],'#1e293694',2)
                seam((s*(x+.038),row(.123,x)),(s*(x+.038),row(.704,x)),14)
                if j<5:
                    panel([(x,row(.724,x)),(x+1,row(.724,x+1)),(x+1,back(x+1)),(x,back(x))],
                          '#2f44501f' if j%2 else '#f5f2dd17')
            for j in range(17):
                x=3.61+j*.342
                tr([(x,row(.731,x)),(x+.047,row(.731,x+.047))],'#20313cd4',4)
            for j in range(4):
                tr([(9.659,-3.581-.117*j),(9.782,-3.619-.117*j)],'#e4c466de',5)
            tr([(9.611,-3.251),(9.327,-4.238)],'#25334b99',3)
            numbers('104',s*5.453,-3.291,89,(-8*s if s==1 else 8),'#26303c')
        else:
            y0=0 if s<0 else -4.3
            def stripe(path,c='#3544569c',th=2):ln([(x,y+y0) for x,y in path],c,th)
            fill([(5.227,2.978+y0),(8.618,3.021+y0),(8.781,3.671+y0),(5.4,3.694+y0)],'#252f3b')
            stripe([(5.387,2.84),(8.683,2.862)],'#3c4752',6)
            stripe([(5.465,3.096),(8.522,3.112)],'#bf5346',7)
            stripe([(4.477,.634),(6.816,.714),(7.661,2.877)],'#364457bb',3)
            stripe([(3.77,.47),(6.796,.451),(7.666,1.377)])
            stripe([(4.663,1.482),(7.816,2.122)],'#34425281')
            stripe([(4.324,1.384),(5.083,1.363)],'#ddd3abce',5)
            numbers('AJ',6.519,y0+2.093,146,0,'#29323c',s>0)
            numbers('NAVY',5.741,y0+.972,55,0,'#2a3642',s>0)
            numbers('104',7.6,y0+3.153,36,0,'#dbe0dc',s>0)
    if i==1:
        insignia(-6.809,-2.751,.291,.353)
        insignia(7.992,-2.908,.222,-.353)
    noise=rng.normal(0,2.49,(h//2,w//2,1)).repeat(2,0).repeat(2,1)
    for factor,strength in [(24,3.1),(83,1.88),(230,1.69)]:
        grain=Image.fromarray(rng.normal(0,strength,(int(factor*h/w),factor)).astype('float32'))
        noise+=np.asarray(grain.resize((w,h),Image.Resampling.BICUBIC))[:,:,None]
    pixels=np.clip(np.asarray(atlas)+noise,0,255).astype('uint8')
    Image.fromarray(pixels).quantize(192,dither=Image.Dither.NONE).convert('RGB').save(out/f'Paint4_{i}.png')
