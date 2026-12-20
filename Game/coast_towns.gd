extends Node3D
const P=preload("res://parts.gd")
const DISTRICTS=[Vector4(-900,3870,305,430),Vector4(1320,-760,278,345),Vector4(-2120,-7110,255,320),Vector4(2010,5350,218,305)]
enum {CONCRETE,STEEL,WHITE,ASPHALT,GLASS,BLOCK,LIGHT,RED,AMBER,BLUE,SAGE,ICE}
var stacks=[]
var mats=[]
var dice=RandomNumberGenerator.new()
var world
var cold
var rotors=[]
var groves=[]
var foliage
var canopy
var windows

func block(id,p,dims,angle=0.):
 P.block(stacks[id],p,dims,angle)
func beam(id,a,b,width):
 var v=b-a
 var basis=Basis(Quaternion(Vector3.UP,v.normalized()))
 stacks[id].append(Transform3D(basis.scaled_local(Vector3(width,v.length(),width)),(a+b)*.5))
func flush():
 for i in stacks.size():
  if stacks[i].is_empty():continue
  var mesh=P.multi(self,BoxMesh.new(),mats[i],stacks[i])
  mesh.visibility_range_end=12700.
  mesh.cast_shadow=0
  stacks[i]=[]

func build(w):
 world=w
 cold=w.map==1
 dice.seed=10938+w.map
 windows=P.shader("res://facade.gdshader")
 mats=[P.mat("949ba1"),P.mat("3d515e",.35),P.mat("d4dadd"),P.mat("414651"),P.mat("244c65",.52,.23),windows,P.mat("ffe6ae",.1,.38,1.),P.mat("b34532"),P.mat("efa33a"),P.mat("39667f"),P.mat("367466"),P.mat("bedde1",.07,.32)]
 for i in mats.size():stacks.append([])
 canopy=QuadMesh.new()
 for district in DISTRICTS:waterfront(district)
 flush()
 bridge()
 flush()
 woodland()
 if cold:ice_field()
 else:wind_farm()
 flush()
 set_level(world.quality)

func waterfront(d):
 var side=signf(d.x)
 var center=Vector3(d.x,8.,d.y)
 var shore=d.x-side*(d.z+15.)
 var nx=floori((d.z-24.)/62.)
 var nz=floori((d.w-28.)/62.)
 block(CONCRETE,center,Vector3(d.z*2.,.85,d.w*2.))
 block(STEEL,Vector3(shore,3.,d.y),Vector3(21,11,d.w*2.))
 block(CONCRETE,Vector3(shore,8.1,d.y),Vector3(23,.82,d.w*2.))
 var gardens=[]
 for side_z in [-1,1]:
  for j in range(-nx,nx):
   var block_pos=center+Vector3(j*62.+31.,.52,side_z*(nz*62+28.))
   block(ASPHALT,block_pos+Vector3(0.,.1,0.),Vector3(48,.28,26))
   for t in [-1,1]:
    var shed=block_pos+Vector3(t*10,0,0)
    block(BLOCK,shed+Vector3(0,5,0),Vector3(16,10,20))
    block([RED,BLUE,WHITE,STEEL][dice.randi_range(0,3)],shed+Vector3.UP*10,Vector3(17,1,21))
 for z in range(-nz*62,nz*62,16):
  var tree_pos=Vector3(shore+side*10.,12,z+d.y)
  P.block(gardens,tree_pos,Vector3(10.,12.,10.))
  block(STEEL,tree_pos+Vector3(0,-2.4,0),Vector3(.62,5.,.62))
 for j in range(-nz,nz+1):
  block(ASPHALT,center+Vector3(0,.48,j*62.),Vector3(d.z*2.,.18,13.))
  for i in range(-nx,nx):
   var pos=center+Vector3((i+.5)*62.,.57,j*62.)
   block(WHITE,pos+Vector3.UP*.06,Vector3(34,.07,.29))
   block(LIGHT,pos+Vector3(16,.78,6.7),Vector3(2.9,.83,.84))
 for i in range(-nx,nx+1):
  block(ASPHALT,center+Vector3(i*62.,.51,0),Vector3(14,.17,d.w*2.))
  for j in range(-nz,nz):
   var pos=center+Vector3(i*62.,.61,(j+.5)*62.)
   block(WHITE,pos,Vector3(.27,.08,37))
   for side_z in [-1,1]:
    for k in [-1,1]:
     var curb=pos+Vector3(k*9.,0,side_z*15.)
     if (i+j)%3==0:
      block(STEEL,curb+Vector3.UP*3.6,Vector3(.32,7.2,.32))
      block(LIGHT,curb+Vector3.UP*7.4,Vector3(1.35,1.2,1.35))
     else:P.block(gardens,curb+Vector3.UP*3.,Vector3(9.,12.,9.))
   if i==nx:continue
   pos.x+=31.
   if dice.randf()<.13:
    block(SAGE,pos+Vector3.UP*.06,Vector3(44,.19,46))
    for k in 11:
     P.block(gardens,pos+Vector3(dice.randf_range(-18,18),5.,dice.randf_range(-18,18)),Vector3(15,19,15))
    continue
   var num=2 if cold or dice.randf()<.4 else 1
   var downtown=exp(-Vector2(i,j).length()*.25)
   for k in num:
    var b=pos+Vector3(0,0,(k-.5)*23 if num==2 else 0.)
    var h=dice.randf_range(15.,54.)+dice.randf_range(20.,203.)*downtown
    if cold:h=dice.randf_range(8.,22.)+downtown*14.
    elif (i-j)%4==0:h*=.53
    var width=dice.randf_range(22.,41.)
    var depth=dice.randf_range(14.,19.) if num==2 else dice.randf_range(24.,40.)
    block(BLOCK,b+Vector3.UP*(h*.5-.4),Vector3(width,h+.8,depth))
    block(WHITE if cold else STEEL,b+Vector3.UP*h,Vector3(width+.68,1.15,depth+.65))
    if cold:
     var roof=[RED,STEEL,BLUE,WHITE][dice.randi_range(0,3)]
     for sign_z in [-1,1]:
      var slope=Basis(Vector3.RIGHT,sign_z*.39).scaled_local(Vector3(width+1.,.86,depth*.58))
      stacks[roof].append(Transform3D(slope,b+Vector3(0,h+depth*.095,depth*.25*sign_z)))
    else:
     block(CONCRETE,b+Vector3.UP*(h+1.6),Vector3(width*.62,3.,depth*.52))
     if h>91.:
      block(STEEL,b+Vector3.UP*(h+5.),Vector3(width*.34,6.,depth*.3))
      block(WHITE,b+Vector3.UP*(h+11),Vector3(.76,12,.76))
      block(LIGHT,b+Vector3.UP*(h+17),Vector3(1.5,1.7,1.5))
     if h>48. and (i+j)%3==0:
      block(WHITE,b+Vector3(width*.5,h*.47,0),Vector3(.9,h*.94,4.))
      block(BLUE,b+Vector3(0,h*.84,0),Vector3(width+1,1.8,depth+.9))
    block(STEEL,b+Vector3(-2.,.025,-1.),Vector3(width+5.,.09,depth+3.))
    block(STEEL,b+Vector3(0.,-.1,0),Vector3(width+5.,4.,depth+2.))
 var trees=P.multi(self,canopy,null,gardens)
 trees.cast_shadow=0
 groves.append(trees)
 for i in range(-2,3):
  var p=Vector3(shore-side*77.,4.,d.y+i*116.)
  block(CONCRETE,p,Vector3(144,8,32))
  for j in range(4):
   var yard=Vector3(shore+side*32.,8.7,d.y+i*116.+j*13-15)
   block([BLUE,WHITE,AMBER,RED][j],yard+Vector3.UP*3.,Vector3(16.,6.,9.))
   block(STEEL,yard+Vector3.UP*6.2,Vector3(16.6,.5,9.6))
  for j in [-1,1]:block(LIGHT,p+Vector3(-70*side,5.,j*15),Vector3(1.6,1.4,1.6))
  block(ASPHALT,p+Vector3.UP*4.,Vector3(141,.8,30))
  for j in 6:
   for row in [-1,1]:
    for k in dice.randi_range(1,3):
     block([RED,AMBER,BLUE,SAGE,WHITE][dice.randi_range(0,4)],p+Vector3(j*17-44,6+k*3.4,row*7.),Vector3(14,3.15,4.8))
  var crane=p+Vector3(-45*side,4,0)
  for z in [-1,1]:
   for x in [-1,1]:block(AMBER,crane+Vector3(x*7.,17.,z*10.),Vector3(2.7,34,2.7))
   block(AMBER,crane+Vector3(-side*14.,34.,z*10.),Vector3(59,3.,2.5))
   beam(AMBER,crane+Vector3(0,53,z*10),crane+Vector3(-side*41.,35,z*10),1.)
   block(AMBER,crane+Vector3(0,43,z*10),Vector3(2,20,2.))
  block(WHITE,crane+Vector3(0,30,0),Vector3(11,8,21))
 for k in [-1,1]:ship(Vector3(shore-side*172.,0.,d.y+k*132.))
 var base=Vector3(shore-side*96.,8.,d.y-227.)
 P.cyl(self,mats[WHITE],base+Vector3.UP*17,6.,34.,3.4,12)
 for j in 2:P.cyl(self,mats[RED],base+Vector3.UP*(11+j*14),5.6-j*1.13,5.,5.1-j*1.13,12)
 P.cyl(self,mats[STEEL],base+Vector3.UP*34,5.2,1.5)
 P.cyl(self,mats[LIGHT],base+Vector3.UP*37,3.1,4.8)
 P.cyl(self,mats[RED],base+Vector3.UP*41,4.7,3.,.35)

func ship(p):
 block(RED,p+Vector3.UP*1.2,Vector3(24,4,133))
 block(STEEL,p+Vector3.UP*6.,Vector3(25,7,131))
 block(WHITE,p+Vector3(0,15,44),Vector3(21,14,16))
 block(GLASS,p+Vector3(0,21,44),Vector3(23,4,18))
 block(WHITE,p+Vector3(0,24,44),Vector3(24,1,19))
 block(RED,p+Vector3(0,18,58),Vector3(6,19,5))
 for i in 6:
  for j in 4:
   for k in dice.randi_range(1,3):
    block([RED,AMBER,BLUE,SAGE][dice.randi_range(0,3)],p+Vector3(j*5.4-8.,11.+k*3.5,i*15.5-53.),Vector3(5.,3.3,14.))

func bridge():
 for i in range(-29,30):
  var p=Vector3(i*94,93,-2090)
  block(ASPHALT,p,Vector3(94,6,26))
  block(CONCRETE,p+Vector3.DOWN*54,Vector3(7,104,21))
  block(CONCRETE,p+Vector3.DOWN*5,Vector3(15,6,23))
  block(AMBER,p+Vector3.UP*3.1,Vector3(94,.15,.55))
  for side in [-1,1]:
   block(WHITE,p+Vector3(0,4,12*side),Vector3(94,1.7,.9))
   for j in 6:block(WHITE,p+Vector3(j*15.-37,3.11,side*6),Vector3(7,.12,.32))
   block(STEEL,p+Vector3(0,10,12*side),Vector3(.6,14,.6))
   block(LIGHT,p+Vector3(0,17,11*side),Vector3(3,.9,3))
   if abs(i)==4:
    block(WHITE,p+Vector3(0,60,12*side),Vector3(10,131,5))
    block(LIGHT,p+Vector3(0,126,12*side),Vector3(4,2,4))
    for t in [-1,1]:
     for k in range(1,10):
      beam(WHITE,p+Vector3(0,94+k*3.,12*side),p+Vector3(k*t*37.,4,12*side),1.2)
  if abs(i)==4:block(WHITE,p+Vector3.UP*109,Vector3(8,8,24))

func woodland():
 var tex=preload("res://landscape/pine.png") if cold else preload("res://landscape/canopy.png")
 foliage=P.shader("res://woodland.gdshader",{"tree":tex,"leaf":Vector3(.036,.1,.086) if cold else Vector3(.07,.21,.079)})
 for trees in groves:trees.material_override=foliage
 var groups={}
 for patch in 1460:
  var center=Vector3(dice.randf_range(1100.,6300.)*(1 if patch%2 else -1),0,dice.randf_range(-11300,11500))
  var high=world.floor_y(center)
  if high<15 or high>(760 if cold else 930):continue
  var key=Vector2i(floori(center.x/2180.),floori(center.z/2180.))
  if not groups.has(key):groups[key]=[]
  var group=groups[key]
  for j in 132:
   var p=center+Vector3(dice.randfn(0,111),0,dice.randfn(0,111))
   var ht=world.floor_y(p)
   if ht<17. or ht>(460. if cold else 940.):continue
   if absf(world.floor_y(p+Vector3(11,0,4))-ht)>8.:continue
   var h=dice.randf_range(13.,30.)
   var w=h*(.73 if cold else 1.14)
   p.y=ht+h*.27
   P.block(group,p,Vector3(w,h,w))
 for group in groups.values():
  if group.is_empty():continue
  var mesh=P.multi(self,canopy,foliage,group)
  mesh.cast_shadow=0
  groves.append(mesh)

func ice_field():
 var ice=SphereMesh.new()
 ice.radius=.5
 ice.height=1.
 ice.radial_segments=7
 ice.rings=3
 var blocks=[]
 for i in 1500:
  var p=Vector3(dice.randf_range(-2800,3200),0,dice.randf_range(-9900,7500))
  var h=world.floor_y(p)
  if h>0. or absf(p.x)<310. or absf(p.z+2090.)<80.:continue
  var near_shore=false
  for v in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
   if world.floor_y(p+v*170.)>16.:near_shore=true
  if not near_shore:continue
  var radius=dice.randf_range(9.,54.)
  for n in 5:
   var q=p+Vector3(dice.randfn(0,24),-1.,dice.randfn(0,21))
   if world.floor_y(q)>0.:continue
   var scale=radius*(1. if n==0 else .31)
   P.block(blocks,q,Vector3(scale,scale*.44,scale*1.39),n*4.3)
 if not blocks.is_empty():P.multi(self,ice,mats[ICE],blocks).cast_shadow=0

func wind_farm():
 for j in 12:
  var pos=Vector3(-660-j%3*165,0,-3760-floori(j/3.)*322.)
  if world.floor_y(pos)>0:continue
  P.cyl(self,mats[WHITE],pos+Vector3.UP*48,4,96,2,9)
  P.cyl(self,mats[AMBER],pos+Vector3.UP*5,4.2,10.,4.)
  var hub=P.node(self,pos+Vector3.UP*96)
  hub.rotation.y=.55
  P.box(hub,mats[WHITE],Vector3.ZERO,Vector3(5,6,11))
  var rotor=P.node(hub,Vector3.BACK*7)
  var blades=[]
  for k in 3:
   var b=Basis(Vector3.BACK,k*TAU/3)
   blades.append(Transform3D(b.scaled_local(Vector3(2.95,42.,1.)),b*Vector3.UP*22.))
  P.multi(rotor,BoxMesh.new(),mats[WHITE],blades)
  rotors.append(rotor)

func set_level(q):
 var limit=[0.,4700.,6700.,9300.][q]
 foliage.set_shader_parameter("limit",limit)
 for item in groves:
  item.visible=q>0
  item.visibility_range_end=limit+1650.
  item.visibility_range_end_margin=320.
func weather(style):
 windows.set_shader_parameter("night",[0.,.34,1.,.18][style])
 foliage.set_shader_parameter("haze",world.land.get_shader_parameter("haze"))
 foliage.set_shader_parameter("lighting",[1.08,.65,.07,.50][style])
 mats[LIGHT].emission_energy_multiplier=3.6 if style==2 else 1.1
func advance(time):
 for i in rotors.size():rotors[i].rotation.z=time*.89+i*2.57
