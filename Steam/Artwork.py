"""Run after steam_art.gd and steam_capture.gd. Build Steam graphical assets from project artwork."""
from pathlib import Path
from PIL import Image,ImageOps,ImageDraw,ImageFont,ImageFilter,ImageEnhance
import numpy as np, math,random,shutil
Q=Path('dist/SteamQA')
K=Q/'keyart'
D=Path('dist/Steam/Store')
C=D/'Capsules'
L=D/'Library'
S=D/'Screenshots'
for folder in (S,L,C):folder.mkdir(parents=True,exist_ok=True)
font=ImageFont.truetype('Game/pc/NotoSansSC.ttf',520)
font.set_variation_by_axes([900])
ice='#f7fbff'
gold='#ffbc47'
# Geometric all-cap wordmark drawn directly at export resolution.
glyph={
 'S':['10,0 100,0 100,20 24,20 24,40 89,40 100,51 100,90 90,100 0,100 0,80 76,80 76,60 10,60 0,50 0,10'],
 'K':['0,0 24,0 24,38 39,38 75,0 105,0 58,48 106,100 73,100 39,61 24,61 24,100 0,100'],
 'Y':['0,0 28,0 53,39 79,0 107,0 65,61 65,100 41,100 41,61'],
 'W':['0,0 25,0 39,68 58,0 80,0 98,68 113,0 138,0 112,100 87,100 69,37 51,100 26,100'],
 'A':['0,100 39,0 70,0 110,100 84,100 76,80 35,80 27,100','!42,60 55,24 69,60'],
 'R':['0,0 85,0 99,13 99,51 86,64 74,64 104,100 73,100 45,65 24,65 24,100 0,100','!24,21 70,21 75,26 75,40 70,45 24,45'],
 'D':['0,0 77,0 101,24 101,76 77,100 0,100','!24,21 67,21 77,31 77,69 67,79 24,79'],
 'I':['0,0 25,0 25,100 0,100']}
def word():
 im=Image.new('RGBA',(2880,360))
 d=ImageDraw.Draw(im)
 x=12
 for i,k in enumerate('SKYWARDII'):
  if i==7:x+=65
  extent=0
  for path in glyph[k]:
   xy=[list(map(int,v.split(','))) for v in path.lstrip('!').split()]
   extent=max(extent,max(p[0] for p in xy))
   d.polygon([(x+(a+(100-b)*.21)*3,12+b*3) for a,b in xy],fill=(0,0,0,0) if path[0]=='!' else gold if i>=7 else ice)
  x+=3*(extent+10)
 return im.crop(im.getbbox())
def logo():
 im=Image.new('RGBA',(1850,800))
 d=ImageDraw.Draw(im)
 d.text((896,320),'凌 空',font=font,anchor='mm',fill=ice,stroke_width=3,stroke_fill=ice)
 im=im.transform(im.size,Image.Transform.AFFINE,(1,.214,-92,0,1,0),Image.Resampling.BICUBIC)
 chinese=im.crop(im.getbbox())
 out=Image.new('RGBA',(1700,890))
 chinese=chinese.resize((1450,593),1)
 out.alpha_composite(chinese,(108,10))
 out.alpha_composite(word().resize((1690,184),1),(4,685))
 d=ImageDraw.Draw(out)
 for i in range(2):
  x=1568+i*65
  d.polygon([(x,565),(x+29,565),(x+85,415),(x+56,415)],gold)
 return out.crop(out.getbbox())
mark=logo()
def scaled(img,w):return img.resize((int(w),int(img.height*w/img.width)),1)
def title(bg,x,y,width):
 a=scaled(mark,width)
 sh=Image.new('RGBA',a.size,(0,12,35,0));sh.putalpha(a.getchannel('A').filter(ImageFilter.GaussianBlur(4)))
 bg.paste(sh,(int(x),int(y+width*.012)),sh)
 bg.paste(a,(int(x),int(y)),a)
def backdrop(size,k=0,vertical=False):
 bg=ImageOps.fit(Image.open(K/f'terrain{k}.jpg').convert('RGB'),size,centering=(.46,.4))
 w,h=size
 bg=bg.filter(ImageFilter.GaussianBlur(w*.0013))
 pixels=np.asarray(bg,dtype=np.float32)/255.
 brightness=np.mean(pixels,axis=2)
 # Curved duotone shadows and amber highlights, preserve ice in the midtones.
 a=np.stack([np.interp(brightness,[0,.24,.42,.57,.72,.9,1],v) for v in
 ([.006,.022,.056,.125,.52,1.,1.],[.033,.081,.19,.36,.57,.77,.99],[.09,.17,.32,.51,.63,.42,.82])],axis=2)
 a=a*.8+pixels*.2
 y,x=np.ogrid[0:1:h*1j,0:1:w*1j]
 shade=np.clip((.64-y if vertical else .71-x)*1.82,0,1)*(.83 if vertical else .88)
 if k==2:shade*=.12
 t=np.clip(1-(x-.67)**2*.32-(y-.4)**2*.76,.46,1)
 a=a*t[:,:,None]*(1.-shade[:,:,None])+np.array([.02,.066,.151])*shade[:,:,None]
 return Image.fromarray(np.uint8(np.clip(a*255,0,255)))
def plane(bg,idx,x,y,w,angle,light=1.,leader=True):
 jet=Image.open(K/f'plane{idx}.png').convert('RGBA')
 jet=jet.crop(jet.getbbox())
 a=jet.getchannel('A')
 jet=ImageEnhance.Contrast(jet.convert('RGB')).enhance(1.21)
 jet=ImageEnhance.Brightness(jet).enhance(light)
 jet.putalpha(a)
 jet=jet.rotate(angle,Image.Resampling.BICUBIC,expand=True)
 jet=jet.crop(jet.getbbox())
 jet=scaled(jet,w)
 if leader:
  width=bg.width
  haze=Image.new('RGBA',bg.size)
  d=ImageDraw.Draw(haze,'RGBA')
  rng=random.Random(27)
  for i in range(56):
   px=rng.random()*width;py=rng.random()*bg.height
   if py>bg.height*.80 or (px>width*.58 and py<bg.height*.24):
    sz=rng.uniform(.02,.18)*width
    d.line((px,py,px+sz,py-sz*.55),fill=(216,243,255,rng.randrange(24,98)),width=max(1,int(width*.0009)))
  bg.paste(haze,(0,0),haze)
 bg.paste(jet,(int(x-jet.width/2),int(y-jet.height/2)),jet)
def capsule(w,h,vert=False,sml=False):
 scale=2
 W,H=w*scale,h*scale
 bg=backdrop((W,H),0,vert)
 if vert:
  plane(bg,0,.50*W,.674*H,.895*W,17,1.14)
  plane(bg,0,.787*W,.873*H,.221*W,20,.91,False)
  title(bg,.094*W,.09*H,.81*W)
 elif sml:
  plane(bg,0,.795*W,.56*H,.38*W,9,1.17)
  title(bg,.044*W,.113*H,.563*W)
 else:
  plane(bg,0,.722*W,.536*H,.504*W,10,1.1)
  plane(bg,0,.842*W,.812*H,.123*W,15,1.,False)
  plane(bg,0,.898*W,.697*H,.083*W,14,1.,False)
  title(bg,.058*W,.5*H-.103*W,.398*W)
 return bg.resize((w,h),1)
header=capsule(920,430)
header.save(C/'Header_920x430.png')
header.save(L/'Header_920x430.png')
capsule(462,174,sml=True).save(C/'Small_462x174.png')
capsule(1232,706).save(C/'Main_1232x706.png')
capsule(748,896,True).save(C/'Vertical_748x896.png')
capsule(600,900,True).save(L/'Capsule_600x900.png')
hero=backdrop((3840,1240))
plane(hero,0,2150,607,1270,-4,1.11)
plane(hero,0,3030,820,504,4,1.,False)
plane(hero,0,3230,542,345,3,.93,False)
hero.save(L/'Hero_3840x1240.png')
scaled(mark,1280).save(L/'Logo_1280.png')
bg=ImageEnhance.Brightness(ImageOps.fit(hero,(1438,810))).enhance(.45)
bg.save(C/'Background_1438x810.jpg',quality=95)
icon=Image.open('Game/skyward.png').convert('RGBA')
icon.resize((256,256),1).save(L/'Shortcut_256.png')
app=Image.new('RGB',icon.size,'#0c1a2c')
app.paste(icon,(0,0),icon)
app.resize((184,184),1).save(L/'AppIcon_184.jpg',quality=98)
for i,k in enumerate(['coast','cockpit','departure','tomcat','rings','stunt','night','duel','summit']):
 shutil.copyfile(Q/'store-captures'/(k+'.png'),S/f'{i+1:02d}_{k}.png')
b=Image.new('RGB',(1370,954),'#05101c')
for name,x,y,w in [('Main_1232x706.png',0,0,824),('Vertical_748x896.png',840,0,405),('Small_462x174.png',0,493,462)]:
 b.paste(scaled(Image.open(C/name),w),(x,y))
b.paste(scaled(hero,1040),(0,676))
b.paste(scaled(Image.open(L/'Capsule_600x900.png'),302),(1055,500))
b.paste(app.resize((134,134)),(505,512))
b.save(Q/'sheet.jpg',quality=95)
end=capsule(1920,1080)
end.save(Q/'closing.png')
