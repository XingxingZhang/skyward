"""Draw the J-16 finish in the UV layout used by both Blender and Godot."""
from pathlib import Path
from math import sin,cos,pi
import numpy as np
from PIL import Image, ImageDraw, ImageFont

out=Path(__file__).resolve().parent
def font(size):
    f=Path('C:/Windows/Fonts/bahnschrift.ttf')
    return ImageFont.truetype(str(f),size) if f.exists() else ImageFont.load_default(size=size)

for id,base in enumerate(('#596e84','#768a9f','#52667b')):
    fin=id==2
    w,h=(1024,1536) if fin else (2048,3072)
    rng=np.random.default_rng(75237+id)
    img=Image.new('RGB',(w,h),base)
    d=ImageDraw.Draw(img,'RGBA')
    def pt(x,y):
        return (round((x-3)*w/6),round((4.3-y)*h/9)) if fin else (round((x+8)*128),round((12-y)*128))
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
    def badge(cx,cy,r,angle,flip=1,col='#bbcbd4bc'):
        def uv(a,b):
            return flip*(cx+r*(a*cos(angle)-b*sin(angle))),cy+r*(a*sin(angle)+b*cos(angle))
        line([uv(sin(j*pi/5)*(.40 if j%2 else 1),cos(j*pi/5)*(.40 if j%2 else 1)) for j in range(11)],col,3)
        for s in [-1,1]:
            line([uv(s*a,b) for a,b in [(1.01,.23),(2.48,.23),(2.48,-.24),(.88,-.24),(.73,-.04),(1.01,.23)]],col,3)
        line([uv(-.095,.081),uv(.093,.081)],col,2)
        line([uv(.023,.081),uv(.147,-.089)],col,2)
    if fin:
        for flip in (0,1):
            off=4.5*flip
            def seg(points,c='#25364990',width=2):
                line([(x,y-off) for x,y in points],c,width)
            poly([(5.08,3.84-off),(6.38,3.51-off),(7.36,3.58-off),(7.48,3.99-off)],'#8693a2')
            seg([(4.32,.205),(5.158,1.57),(5.432,1.627),(6.619,3.505)])
            seg([(6.99,3.57),(6.786,2.535),(6.864,2.39),(6.615,.433)],'#233044a0',3)
            seg([(6.689,.516),(7.665,.574)])
            seg([(5.04,.83),(5.55,.8)],'#d3d6beaa',6)
            seg([(5.595,.823),(5.679,.823)],'#b1b396',6)
            for j in range(12):
                x=7.00-.031*j
                seg([(x,3.3-.203*j),(x+.058,3.3-.203*j)],'#363f4c9a',3)
            badge(6.092,2.026-off,.336,0,col='#c2d1d9ac')
            label(5.75,1.027-off,'75237',59,0,bool(flip),'#243443')
    else:
        for s in (-1,1):
            def tr(seq,*args):line([(s*x,y) for x,y in seq],*args)
            def fill(seq,c):poly([(s*x,y) for x,y in seq],c)
            def panel(x,y,w,h,c='#263b4b65',r=.049):
                tr([(x+r,y),(x+w-r,y),(x+w,y-r),(x+w,y-h),(x,y-h),(x,y-r),(x+r,y)],c)
            def rivets(a,b,n=15):
                for q in np.linspace(.06,.94,n):
                    x,y=(1-q)*np.array(a)+q*np.array(b)
                    tr([(x,y),(x+.016,y)],'#192a385f',2)
            # Fine seams track the wing taper and the inset trailing panels.
            fill([(2.104,.79),(7.632,-3.91),(7.622,-4.37),(2.132,.312)],'#b4c0cd2c')
            fill([(2.335,-3.53),(5.583,-4.811),(5.59,-5.379),(2.357,-4.502)],'#c4d2d621')
            tr([(2.103,1.188),(2.12,.318),(7.566,-4.427)],'#243441ad',2)
            tr([(2.358,-3.55),(5.582,-4.831),(5.579,-5.377)],'#203444c1',3)
            tr([(2.365,-3.566),(5.553,-4.845)],'#d9e0e157',2)
            tr([(2.422,.039),(2.58,-.217),(2.632,-3.599)])
            tr([(3.884,-1.271),(3.916,-4.117)],'#29375040',1)
            tr([(5.46,-2.612),(5.504,-4.725)],'#29375047',1)
            tr([(6.801,-3.722),(6.97,-3.868)],'#eee5bba4',5)
            rivets((2.412,-3.524),(5.556,-4.801),34)
            rivets((2.189,.136),(7.3,-4.262),51)
            rivets((2.663,-.217),(2.679,-3.583),28)
            tr([(2.036,-5.683),(5.143,-8.357),(4.518,-9.271),(2.15,-9.038)],'#a3b2ba59',9)
            tr([(2.263,-6.061),(4.828,-8.313),(4.392,-9.179)])
            tr([(4.183,-7.647),(4.223,-8.674),(4.625,-8.957)],'#2637455f')
            fill([(4.351,-7.562),(5.196,-8.304),(4.729,-8.921),(4.424,-8.72)],'#aa9e9042')
            badge(5.72,-3.704,.391,-.481,s,'#b9c8d2ce' if id==0 else '#384f65cd')
            for x,y in ((3.27,-2.048),(4.427,-1.966),(6.95,-5.029),(1.61,-1.498),(1.42,-2.873)):
                tr([(x+.059*cos(a),y+.059*sin(a)) for a in np.linspace(0,2*pi,17)],'#28394b85')
                tr([(x-.019,y),(x+.022,y)],'#c5c7c9a1',3)
            for y in (8.618,7.988,5.495,4.41,3.137,2.004,1.787,.842,-.052,-1.442,-2.853,-3.891,-4.675):
                tr([(0,y),(.469,y),(.535,y-.08),(.882,y-.08)],'#1d324537',1)
            if id==0:
                panel(1.072,.094,.966,1.044,'#bbccd682',.121)
                panel(1.173,-.016,.762,.82,'#b7c6ce69',.083)
                tr([(1.504,-.432),(1.619,-.432)],'#c4d0d587')
                tr([(1.562,-.389),(1.562,-.491)],'#c4d0d587')
                tr([(.026,1.727),(.64,1.727),(.62,.203),(.49,-1.51),(.026,-1.51)],'#263b4f94',2)
                tr([(.338,-1.78),(.31,-2.88),(.271,-5.337),(.262,-7.782)])
                panel(.329,3.038,.156,.324,'#c3d1dcab')
                panel(.933,2.858,.199,.351)
                for y in (3.702,3.388,3.074,2.76,2.446):
                    for q in range(5):
                        tr([(.816,y-q*.04),(1.029,y-q*.04-.038)],'#1c2935bc',2)
                for y in (6.194,4.781):
                    fill([(.542,y),(.748,y+.108),(.742,y-.118)],'#c2cad28d')
                for y in (-6.841,-7.094,-7.344,-7.591,-7.858,-8.099,-8.379):
                    for k in range(3):
                        tr([(.36,y-k*.049),(.508,y-k*.049)],'#d9ddd9ca',3)
                for x,y in [(1.016,1.629),(1.69,-3.143),(2.386,-.221),(.473,3.005)]:
                    tr([(x,y),(x+.069,y)],'#e6decece',4)
                    tr([(x,y-.064),(x+.093,y-.064)],'#202c35ab',3)
            else:
                panel(.623,1.669,1.224,1.486)
                for y in (2.767,1.453,.292,-1.024,-2.193,-3.305,-4.712,-5.265):
                    panel(.812,y,.681,.53)
                    tr([(1.46,y),(1.59,y)],'#202e3d91',5)
                for k in range(12):
                    tr([(.911,1.276-.117*k),(1.784,1.276-.117*k)],'#27384acc',7)
                    tr([(.911,1.246-.117*k),(1.784,1.246-.117*k)],'#c6d2d8ae',4)
    grain=rng.normal(0,1.47,(h//2,w//2,1)).repeat(2,0).repeat(2,1)
    wash=np.asarray(Image.fromarray(rng.normal(0,2.25,(44,28)).astype('float32')).resize((w,h),Image.Resampling.BICUBIC))[:,:,None]
    pixels=np.clip(np.asarray(img)+grain+wash,0,255).astype('uint8')
    Image.fromarray(pixels).quantize(192,dither=Image.Dither.NONE).convert('RGB').save(out/f'Paint2_{id}.png')
