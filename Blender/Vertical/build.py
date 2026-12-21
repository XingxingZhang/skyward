"""Original Meridian carrier and campaign F-18 livery. Run from repo root in Blender."""
import bpy,math,random
from mathutils import Vector
from pathlib import Path
root=Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)
mats={}
def mat(key,rgb,metal=.16,rough=.6,glow=0):
 m=bpy.data.materials.new(key)
 col=tuple((v/255.)**2.2 for v in bytes.fromhex(rgb))+(1.,)
 m.diffuse_color=col
 m.use_nodes=True
 b=m.node_tree.nodes.get("Principled BSDF")
 for k,v in [('Base Color',col),('Metallic',metal),('Roughness',rough),('Emission Color',col),('Emission Strength',glow)]: b.inputs[k].default_value=v
 mats[key]=m
for key,rgb in [('Hull','50687a'),('Belt','293b4b'),('Deck','414a54'),('Steel','8595a1'),('White','d4ded9'),('Gold','eda529'),('Black','1c2934'),('Rust','98392f'),('Red','db4d29')]:mat(key,rgb)
mat("Glass","1c3a4d",.6,.16)
mat("Lamp","82fffc",.1,.28,4.)
mat("Beacon","ff512a",.1,.25,3.)
mat("Ivory","f5df9c",.1,.25,2.)
V=[];F=[];M=[]
def geo(v,f,k):
 a=len(V)
 V.extend(v)
 for face in f:
  F.append(tuple(i+a for i in face));M.append(k)
def loft(rows,k):
 n=len(rows[0])
 f=[tuple(reversed(range(n))),tuple(range((len(rows)-1)*n,len(rows)*n))]
 for j in range(len(rows)-1):
  for i in range(n):
   t=(i+1)%n;a=j*n;f.append((a+i,a+t,a+t+n,a+i+n))
 geo(sum(rows,[]),f,k)
def slab(poly,z,h,k,shrink=1):
 loft([[(a*shrink,b*shrink,z) for a,b in poly],[(a,b,z+h) for a,b in poly]],k)
def box(x,y,z,w,l,h,k,a=0):
 c=math.cos(a);s=math.sin(a)
 slab([(x+u*w*c-v*l*s,y+u*w*s+v*l*c) for u,v in [(-.5,-.5),(.5,-.5),(.5,.5),(-.5,.5)]],z-h*.5,h,k)
def pipe(a,b,r,k,n=10,r2=None):
 a,b=Vector(a),Vector(b);l=(b-a).normalized();u=l.orthogonal().normalized();v=l.cross(u)
 loft([[tuple(z+rad*(u*math.cos(i*math.tau/n)+v*math.sin(i*math.tau/n))) for i in range(n)] for z,rad in [(a,r),(b,r if r2==None else r2)]],k)
def mesh(label):
 me=bpy.data.meshes.new(label)
 me.from_pydata(V,[],F)
 keys=list(dict.fromkeys(M))
 for name in keys:me.materials.append(mats[name])
 for p,k in zip(me.polygons,M):p.material_index=keys.index(k)
 o=bpy.data.objects.new(label,me)
 bpy.context.collection.objects.link(o)
 V.clear();F.clear();M.clear()
 return o
def save(label):
 bpy.ops.wm.save_as_mainfile(filepath=str(root/f'Blender/Vertical/{label}.blend'),compress=True)
 bpy.ops.export_scene.gltf(filepath=str(root/f'Game/vertical/{label}.glb'),export_format='GLB',export_yup=True,export_animations=False,export_cameras=False)
hull=[(-20,-161),(20,-161),(24,-123),(24,102),(18,142),(0,171),(-18,142),(-24,102),(-24,-123)]
slab(hull,-27,9,'Rust',.72);slab(hull,-18,12,'Hull',.94)
deck=[(-29,-161),(29,-161),(33,-139),(34,-85),(44,-64),(44,48),(35,65),(35,113),(24,160),(-24,160),(-36,112),(-48,73),(-48,14),(-36,-9),(-32,-128)]
slab(deck,-7,5.5,'Belt',.81);slab(deck,-1.5,1.45,'Steel');slab(deck,-.05,.05,'Deck')
for side in [-1,1]:
 for j in range(27):
  y=j*10-135
  x=23.9*side
  box(x,y,-9,1.3,9,2.1,'Belt')
  box(x,y,-8,1.6,9,.23,'White')
  for i in range(4):box(x+.72*side,y+i*2-3,-9,.2,1.3,.44,'Glass')
  pipe((x,y,-12),(x+5*side,y,-3),.45,'Hull',6)
 for j in range(54):
  y=j*5-135
  box(22*side,y,.035,.21,4.7,.04,'White')
  box(22.6*side,y,.06,.22,.48,.1,'Lamp')
 for j in range(19):
  box(16*side,59+j*5,.054,3.,3.,.04,'White')
  box(19*side,59+j*5,.06,.31,4.8,.05,'Gold')
 for i in range(6):
  box(side*(2+i*1.7),149,.064,.87,14,.06,'White')
for x in [0,-13]:
 for dx,col,w in [(0,'Black',1.4),(0,'Steel',.41),(-.97,'Gold',.2),(.97,'Gold',.2)]:
  box(x+dx,40,.035 if w>1 else .073,w,213,.04,col)
 for i in range(42):
  box(x+1.6,i*5-61,.069,.29,2.1,.04,'Ivory' if i%3==0 else 'White')
for j in range(27):
 box(-13+j*.081,-154+j*5,.036,.53,3.7,.03,'Gold',-.017)
for i in range(32):
 box(0,-158+i*9,.012,49,.041,.018,'Black')
for i in range(5):
 box(0,-132+i*9,.143,49,.16,.15,'Belt')
for j in range(4):
 for side in (-1,1):
  x=side*19;y=-123+j*29
  box(x,y,.053,9,17,.043,'Steel')
  for dx in [-4.3,4.3]:box(x+dx,y,.084,.22,17,.025,'White')
  for i in range(8):box(x-3.9+i*1.12,y+8,.098,.51,1,.023,'Black',-.33)
for i in range(40):
 for j in range(8):
  x=j*5-17.5;y=i*7-134
  pipe((x,y,.014),(x,y,.037),.13,'Black',8)
# Stepped hangar island and overhanging glazed galleries
for x,y,z,w,l,h,k in [(30,-10,8,12,53,16,'Hull'),(30,-16,20,10,32,11,'Steel'),(30,-7,30,8,18,14,'Hull'),(30,-11,41,5,11,9,'Belt')]:
 box(x,y,z,w,l,h,k)
 for sign in [-1,1]:
  for j in range(int(l/2.7)):
   box(x+sign*(w*.5+.08),y-l*.46+2.7*j,z+1,.32,1.65,.85,'Glass')
for y,z,l in [(-10,14,50),(-18,23,33),(-6,32,24),(-7,38,17)]:
 box(30,y,z,16,l,.96,'Belt')
 box(30,y,z+2,15,l-.8,3.,'Glass')
 box(30,y,z+3.8,16,l,.61,'White')
 for s in [-1,1]:
  for j in range(int(l/2)):
   box(30+7.57*s,y-l/2+j*2,z+2,.21,.19,3,'Steel')
  for j in range(-3,4):box(30+j*2,y+s*(l-.75)/2,z+2,.12,.22,3,'Steel')
for x,y,z in [(30,-10,46),(30,7,22),(30,-30,28)]:
 pipe((x,y,z-6),(x,y,z+21),1.32,'Hull',12,.18)
 for i in range(3):
  box(x,y,z+6*i,12-i*3,1.8,.48,'Steel')
  for a in [-1,1]:pipe((x+a*(5.7-i*1.5),y,z+6*i),(x,y,z-5+6*i),.19,'Steel')
 box(x,y,z+21,.46,.46,.62,'Beacon')
 for i in range(8):
  a=i*math.pi/8
  pipe((x,y,z+2+i*.53),(x,y,z+2+(i+1)*.53),2.6*math.sin(a)+.12,'White',20,2.6*math.sin(a+.3927)+.12)
for side in [-1,1]:
 for j in range(5):
  x=side*27;y=25+j*10
  box(x,y,1.1,3.,5.5,1.7,'Gold')
  box(x,y,2.24,2.6,2.3,1.7,'Hull');box(x,y,2.55,2.8,2.4,.67,'Glass')
  for dx in [-1.45,1.45]:
   for dy in [-1.7,1.7]:pipe((x+dx-.31,y+dy,.65),(x+dx+.31,y+dy,.65),.68,'Black')
mesh('Meridian')
save('Meridian')
# A new stylised flight-show airframe for the campaign.
for o in list(bpy.context.scene.objects):bpy.data.objects.remove(o,do_unlink=True)
mat('Fog','9caebc',.31,.49)
mat('Pearl','c4cfd6',.24,.41)
mat('Indigo','10365c',.48,.32)
mat('Smoke','152237',.74,.13)
mat('Carbon','303842',.57,.31)
def tube(stations,key,x=0,n=40):
 rows=[]
 for y,z,w,h in stations:
  rows.append([(x+w*math.cos(i*math.tau/n),y,z-h*math.sin(i*math.tau/n)) for i in range(n)])
 loft(rows,key)
def profile(rows,k,x=0):
 for a,b in zip(rows,rows[1:]):tube([a,b],k,x)
profile([(-7.4,.06,1.39,.38),(-5,.15,1.68,.63),(-1,.04,1.72,.82),(1.4,.14,1.21,.79),(3.8,.14,.81,.76),(5.5,.1,.68,.63),(6.,.07,.62,.57),(7.9,.02,.38,.37),(9.4,0,.046,.044),(9.6,0,.005,.005)],'Fog')
for y in [5.48,5.54,5.98]:
 tube([(y,.1,.69-(y-5.48)*.112,.64-(y-5.48)*.09),(y+.022,.1,.69-(y-5.48)*.112,.64-(y-5.48)*.09)],'Carbon')
for i in range(7):
 box(0,.55-i*.19,.922,.38,.111,.04,'Carbon')
for s in [-1,1]:
 def wing(points,z,h,c):
  p=[(s*u,v) for u,v in points]
  if s==-1:p=p[::-1]
  slab(p,z,h,c)
 wing([(.6,-4.38),(5.98,-2.62),(6.,-.66),(2.04,1.62),(.58,2.26)],-.02,.22,'Fog')
 wing([(.52,.1),(2.14,1.52),(1.94,2.62),(.65,5.42)],-.11,.30,'Fog')
 wing([(1.2,-8.06),(4.38,-7.46),(4.15,-5.95),(1.12,-4.65)],.07,.16,'Fog')
 wing([(1.32,-7.89),(4.34,-7.325),(4.31,-7.02),(1.29,-7.58)],.231,.023,'Indigo')
 wing([(1.16,-4.14),(5.98,-2.62),(5.99,-2.16),(1.16,-3.78)],.204,.011,'Steel')
 wing([(4.77,-2.99),(5.94,-2.62),(5.99,-.67),(4.77,.013)],.216,.014,'Indigo')
 wing([(4.57,-3.04),(4.75,-2.99),(4.75,.035),(4.57,.14)],.217,.017,'Gold')
 for r in range(6):
  u=2.09+.68*r
  y=-3.94+(u-2.09)*.32
  box(s*u,y+1.02,.235,.019,2.01,.007,'Belt')
 for r in range(4):
  a=(s*(2.19+r*.93),1.42-r*.539,.219)
  pipe(a,(a[0]+s*.915,a[1]-.536,.219),.025,'Ivory' if r==3 else 'Steel',6)
 pipe((s*6.,-2.98,.07),(s*6.,-.25,.07),.128,'Steel',12,.084)
 box(s*6.,-1.,.19,.15,.31,.11,'Beacon' if s<0 else 'Lamp')
 x=s*.895
 profile([(-7.77,-.05,.59,.59),(-6.2,-.03,.77,.74),(-4.,-.028,.88,.8),(-.4,-.12,.915,.79),(1.6,-.16,.8,.71),(2.,-.15,.72,.6)],'Fog',x)
 tube([(1.97,-.16,.68,.56),(2.08,-.16,.62,.5)],'Black',x)
 tube([(-8.01,-.05,.515,.515),(-7.05,-.05,.719,.72)],'Carbon',x)
 for i in range(24):
  a=i*math.tau/24
  pipe((x+.523*math.cos(a),-8.01,-.05+.523*math.sin(a)),(x+.716*math.cos(a),-7.06,-.05+.716*math.sin(a)),.024,'Steel',6)
 for i in range(10):
  box(x+s*.39,-1.5-.17*i,.63,.29,.081,.045,'Belt')
 # Outward canted twin fins with a sunrise stripe
 def fin(pts,col,off=0):
  rows=[[(s*(1.52+z*.296+q+off),y,z) for y,z in pts] for q in [-.069,.069]]
  if s<0:rows.reverse()
  loft(rows,col)
 fin([(-7.64,.22),(-3.07,.22),(-5.25,3.04),(-7.07,3.11)],'Indigo')
 for off in [-.02,.02]:
  fin([(-7.12,2.75),(-5.04,2.71),(-5.25,3.04),(-7.07,3.11)],'Gold',off)
  fin([(-7.36,1.5),(-5.36,2.45),(-5.74,2.48),(-7.25,1.85)],'Pearl',off)
  fin([(-7.4,.9),(-5.78,1.69),(-6.14,1.74),(-7.39,1.13)],'Red',off)
 for i in range(6):box(s*1.86,-1.94+i*.21,.208,.27,.09,.03,'Steel')
tube([(1.2,.62,.21,.15),(2.35,.78,.57,.52),(3.76,.78,.64,.69),(4.84,.69,.57,.58),(5.46,.55,.35,.27),(5.78,.5,.12,.13)],'Smoke')
for y,z,w,h in [(2.36,.78,.57,.52),(4.13,.75,.62,.66),(4.22,.743,.62,.65),(5.37,.59,.41,.33)]:
 tube([(y,z,w+.04,h+.025),(y+.06,z,w+.04,h+.025)],'Carbon')
for s in [-1,1]:
 pipe((s*.63,1.8,.739),(s*.62,5.23,.62),.054,'Indigo',8)
 pipe((s*.63,2.48,.779),(s*.64,5.15,.67),.027,'Gold',8)
mesh('Hornet')
save('Sunrunner')
