extends Node3D
const P=preload("res://parts.gd")
const N=384
const STEP=80.0
const WIDTH=N*STEP
var port
var island
var sky
var env
var sun
var land
var grit
var tiles=[]
var clouds=[]
var heights=PackedFloat32Array()
var rng=RandomNumberGenerator.new()
var map=-1
var weather=0
var clock=0.0
var flying=false
var routes=[]
var city
var lightmat
var strips=[]
var gates=[]
var gate_mat
var future_mat
var lightning=0.0

func _ready():
 rng.seed=20261215
 var image=Image.create(512,512,false,Image.FORMAT_RGB8)
 var data=PackedByteArray()
 data.resize(512*512*3)
 for i in data.size(): data[i]=rng.randi()&255
 image.set_data(512,512,false,Image.FORMAT_RGB8,data)
 image.generate_mipmaps()
 grit=ImageTexture.create_from_image(image)
 env=Environment.new()
 env.background_mode=Environment.BG_SKY
 sky=P.shader("res://sky.gdshader")
 env.sky=Sky.new()
 env.sky.sky_material=sky
 env.sky.radiance_size=Sky.RADIANCE_SIZE_128
 env.sky.process_mode=Sky.PROCESS_MODE_QUALITY
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("cedcef")
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 var we=WorldEnvironment.new()
 we.environment=env
 add_child(we)
 sun=DirectionalLight3D.new()
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=64.0
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 sun.shadow_normal_bias=.36
 sun.shadow_bias=.035
 add_child(sun)
 port=P.node(self)
 island=P.node(self)
 land=P.shader("res://land.gdshader",{"grit":grit})
 build_apron()
 build_course()
 set_view(false,1)

func set_view(in_air,style):
 flying=in_air
 weather=style
 port.visible=not flying
 island.visible=flying
 var evening=(style==1)
 var night=(style==2)
 var storm=(style==3)
 var dir=Vector3(.55,.68,.32) if flying else Vector3(.78,.12,.62)
 if evening: dir=Vector3(-.28,.13,-.94) if flying else Vector3(.78,.09,.62)
 if night: dir=Vector3(-.5,.6,-.9)
 sky.set_shader_parameter("parade",0.)
 sky.set_shader_parameter("pano",load("res://art/dusk.jpg" if evening or night else "res://art/day.jpg"))
 sky.set_shader_parameter("offset",.03 if not flying else .29)
 sky.set_shader_parameter("sun",dir)
 sky.set_shader_parameter("night",1.0 if night else 0.0)
 sky.set_shader_parameter("tint",[Vector3(1.03,1.04,1.1),Vector3(1.02,.87,.74),Vector3(.043,.077,.16),Vector3(.4,.49,.6)][style])
 sky.set_shader_parameter("glow",[Vector3(.97,.92,.75),Vector3(1,.62,.26),Vector3(.3,.42,.6),Vector3.ZERO][style])
 sun.position=Vector3.ZERO
 var source=dir if flying else Vector3(-.15,.41,.92)
 sun.look_at(-source,Vector3.UP)
 sun.light_color=[Color("fff3dc"),Color("ffcb8c"),Color("94caff"),Color("d4e1ef")][style]
 sun.light_energy=[.84,.95,.36,.49][style]*(1. if flying else .73)
 sun.shadow_enabled=not flying
 env.ambient_light_energy=[.38,.4,.24,.36][style]
 env.ambient_light_color=[Color("c6d6f0"),Color("bdcdec"),Color("6d8ebe"),Color("b3c2cf")][style]
 env.tonemap_exposure=.91
 env.fog_enabled=true
 env.fog_density=(.00003 if not storm else .000125) if flying else .00142
 var haze=[Color("bdd5e8"),Color("ffcc9f"),Color("122643"),Color("8293a3")][style]
 env.fog_light_color=haze
 env.fog_sky_affect=.035
 env.fog_light_energy=(.78 if flying else .63) if not night else .47
 env.fog_sun_scatter=.045
 land.set_shader_parameter("haze",Vector3(haze.r,haze.g,haze.b))
 land.set_shader_parameter("sun",dir)
 land.set_shader_parameter("light",[1.04,.84,.185,.63][style])
 land.set_shader_parameter("wet",1.0 if storm else 0.0)
 lightmat.emission_energy_multiplier=2.3 if night else .94
 for cloud in clouds:
  cloud.modulate=Color(haze,.58 if storm else .35)

func build_apron():
 var tile=P.shader("res://apron.gdshader",{"grit":grit})
 var strip=PlaneMesh.new()
 strip.size=Vector2(1140,1140)
 P.mesh(port,strip,tile,Vector3(0,-2.08,0))
 var root=P.node(port,Vector3(0,-2.08,0))
 var paint=P.mat("dda745")
 var white=P.mat("d6d4c7")
 var steel=P.mat("394654",.38)
 var facade=P.mat("687787",.19)
 var glass=P.mat("1c3246",.54,.17)
 var light=P.mat("ffdb98",0,.5,1.12)
 var red=P.mat("ff5833",0,.28,1.38)
 var blocks=[[],[],[],[],[],[],[]]
 P.block(blocks[0],Vector3(0,.009,0),Vector3(.17,.012,84))
 for s in [-1,1]:
  P.block(blocks[0],Vector3(12*s,.012,0),Vector3(.18,.012,97))
  P.block(blocks[0],Vector3(12.45*s,.012,0),Vector3(.055,.012,97))
  P.block(blocks[1],Vector3(0,.011,14*s),Vector3(23.6,.016,.12))
  for i in range(-5,6):
   P.block(blocks[1],Vector3(10.8*s,.012,i*2),Vector3(.8,.013,.14))
  for i in 35:
   P.block(blocks[1],Vector3(20*s,.015,i*5-81),Vector3(1.88,.014,1.58))
 for i in 26:
  var a=TAU*i/26
  var d=rng.randf_range(162,235)
  var h=rng.randf_range(4,10)
  var axis=Basis(Vector3.UP,a)
  P.block(blocks[3],axis*Vector3(0,h/2,d),Vector3(31,h,19),a)
  P.block(blocks[2],axis*Vector3(0,h,d),Vector3(32,.5,20),a)
  P.block(blocks[4],axis*Vector3(0,h*.41,d-9.56),Vector3(25,h*.8,.2),a)
  for x in [-10,-5,0,5,10]:
   P.block(blocks[2],axis*Vector3(x,h*.41,d-9.7),Vector3(.14,h*.8,.24),a)
   P.block(blocks[5],axis*Vector3(x,h*.86,d-9.71),Vector3(2.7,.15,.2),a)
  if i%4==0:
   P.block(blocks[2],axis*Vector3(0,6,83),Vector3(.19,12,.19),a)
   P.block(blocks[5],axis*Vector3(0,12,83),Vector3(3.1,.46,.22),a)
 for i in 120:
  var a=TAU*i/120
  P.block(blocks[5],Vector3(sin(a)*67,.1,cos(a)*67),Vector3(.35,.18,.18),a)
 # Control tower and two service carts.
 var tower=P.node(root,Vector3(65,0,149))
 P.cyl(tower,facade,Vector3(0,9,0),4,18,2.8,8)
 P.cyl(tower,steel,Vector3(0,18,0),5.4,1.2,5.4,8)
 P.cyl(tower,glass,Vector3(0,20.4,0),4.7,3.8,5.6,8)
 P.cyl(tower,steel,Vector3(0,22.4,0),5.85,.5,5.85,8)
 P.cyl(tower,facade,Vector3(0,23.15,0),5.55,1.1,3.6,8)
 for i in 8:
  var a=i*TAU/8
  var v=Vector3(sin(a),0,cos(a))
  P.rod(tower,steel,v*4.7+Vector3.UP*18.5,v*5.61+Vector3.UP*22.35,.092)
  P.cyl(tower,steel,v*2+Vector3.UP*24.5,.07,rng.randf_range(2,6))
 P.cyl(tower,steel,Vector3.UP*26,.13,7)
 P.sphere(tower,red,Vector3.UP*29.5,.22)
 for d in [Vector3(48,0,20),Vector3(-33,0,16),Vector3(21,0,65)]:
  P.block(blocks[0],d+Vector3.UP*.76,Vector3(3.9,.74,1.88))
  P.block(blocks[1],d+Vector3(1,1.44,0),Vector3(1.36,.92,1.74))
  P.block(blocks[4],d+Vector3(1,1.47,0),Vector3(1.39,.57,1.76))
  P.block(blocks[6],d+Vector3(1,2,0),Vector3(.25,.17,.28))
  for s in [-1,1]:
   for j in [-1,1]:
    P.cyl(root,steel,d+Vector3(1.24*s,.39,j*.88),.395,.36).rotation.x=PI/2
 P.quads(root,blocks,[paint,white,steel,facade,glass,light,red])
 for j in 4:
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
  for i in 1051:
   var a=i*TAU/1050
   var ht=14+j*9+sin(7*a+j*4)*11+5*cos(28*a+j*8)+1.6*sin(a*85)+rng.randf_range(0,2.2)
   var v=Vector3(sin(a),0,cos(a))*(350+j*64)
   st.add_vertex(v+Vector3.DOWN*13)
   st.add_vertex(v+Vector3.UP*ht)
  var m=P.mat("354556")
  m.cull_mode=BaseMaterial3D.CULL_DISABLED
  P.mesh(root,st.commit(),m)
 var blob=Image.create(128,128,false,Image.FORMAT_RGBA8)
 for i in 128:
  for j in 128:
   var fade=maxf(0,1.0-Vector2(i-64,j-64).length()/64.0)
   blob.set_pixel(i,j,Color(.022,.034,.048,fade*.83))
 var shade=P.mat("ffffff")
 shade.albedo_texture=ImageTexture.create_from_image(blob)
 shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for size in [Vector2(10,24),Vector2(18,9)]:
  var pl=PlaneMesh.new()
  pl.size=size
  P.mesh(root,pl,shade,Vector3(0,.03,1)).cast_shadow=0

func build_course():
 routes=[Vector3(0,620,5430),Vector3(0,620,4100),Vector3(175,684,2740),Vector3(570,750,1360),Vector3(880,728,-120),Vector3(875,580,-1480),Vector3(490,490,-2840),Vector3(-195,420,-4080),Vector3(-850,510,-5470),Vector3(-1000,760,-6990),Vector3(-680,1100,-8500),Vector3(0,980,-9800)]
 gate_mat=P.mat("ff9717",0,.6,1.05)
 future_mat=P.mat("57eaff",0,.6,.62)
 lightmat=P.mat("ffe6aa",0,.55,1.1)
 for i in routes.size():
  var gate=P.node(island,routes[i])
  if i<routes.size()-1:gate.look_at(routes[i+1])
  var g=TorusMesh.new()
  g.outer_radius=160
  g.inner_radius=148
  g.rings=90
  g.ring_segments=8
  P.mesh(gate,g,gate_mat).rotation.x=PI/2
  for j in 12:
   var a=j*TAU/12
   P.box(gate,lightmat,Vector3(sin(a),cos(a),0)*154,Vector3(16,14,11)).rotation.z=-a
  gates.append(gate)

func at(i,j):
 return heights[posmod(j,N)*N+posmod(i,N)]

func floor_y(p):
 if heights.is_empty():return 0.
 var x=p.x/STEP+N*.5
 var z=p.z/STEP+N*.5
 var i=floori(x)
 var j=floori(z)
 x-=i
 z-=j
 var ht=at(i,j)*(1-x-z)+at(i+1,j)*x+at(i,j+1)*z if x+z<=1 else at(i+1,j+1)*(x+z-1)+at(i+1,j)*(1-z)+at(i,j+1)*(1-x)
 return maxf(ht,0)


func generate(which):
 if map==which:return
 map=which
 for tile in tiles:tile.free()
 tiles.clear()
 if city:city.free()
 var f=FastNoiseLite.new()
 f.seed=6743+which*7111
 f.frequency=.00044
 f.fractal_octaves=6
 f.fractal_gain=.53
 f.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
 heights.resize(N*N)
 land.set_shader_parameter("snowline",1030. if map==0 else 510.)
 for j in N:
  for i in N:
   var x=(i-N*.5)*STEP
   var z=(j-N*.5)*STEP
   var ridge=absf(x-720*sin(z*.00044))
   var coast=absf(ridge-3570.-550.*sin(z*.00075))
   var hill=maxf(1.-coast/3450.,.54-absf(ridge-11000.)/5000.)
   var n=f.get_noise_2d(x,z)
   var h=hill*1090+n*1010-424.
   if map==1:h=h*1.37+215
   h=minf(h, maxf(-110.,(ridge-1090)*.73))
   h=minf(h,(WIDTH*.5-900.-maxf(absf(x),absf(z)))*.69)
   # The airfield occupies a low artificial island in the northern channel.
   var outside=maxf(absf(x)-286.,absf(z-9600.)-1170.)
   h=lerpf(minf(h,-40.),h,smoothstep(0.,490.,outside))
   heights[j*N+i]=h
 for tz in 8:
  for tx in 8:
   var positions=PackedVector3Array()
   var normals=PackedVector3Array()
   var indices=PackedInt32Array()
   for v in 49:
    for u in 49:
     var x=tx*48+u
     var z=tz*48+v
     positions.append(Vector3((u-24)*STEP,at(x,z),(v-24)*STEP))
     normals.append(Vector3(at(x-1,z)-at(x+1,z),STEP*2,at(x,z-1)-at(x,z+1)).normalized())
     var k=v*49+u
     if u and v: indices.append_array(PackedInt32Array([k-50,k-49,k-1,k-49,k,k-1]))
   var arrays=[]
   arrays.resize(Mesh.ARRAY_MAX)
   arrays[Mesh.ARRAY_VERTEX]=positions
   arrays[Mesh.ARRAY_NORMAL]=normals
   arrays[Mesh.ARRAY_INDEX]=indices
   var geo=ArrayMesh.new()
   geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   var tile=P.mesh(island,geo,land,Vector3((tx-3.5)*48*STEP,0,(tz-3.5)*48*STEP))
   tile.custom_aabb=AABB(Vector3(-2000,-2500,-2000),Vector3(4000,6000,4000))
   tile.cast_shadow=0
   tile.set_meta("base",tile.position)
   tiles.append(tile)
 city=P.node(island)
 var stack=[[],[],[],[],[]]
 var mats=[P.mat("646f77"),P.mat("97a1ac"),P.mat("33485f"),lightmat,P.mat("343d49")]
 for district in [Vector2(-2050,3250),Vector2(2270,-900),Vector2(-2650,-7110),Vector2(2950,5360)]:
  for x in range(-7,8):
   for z in range(-9,10):
    var p=Vector3(district.x+x*69,0,district.y+z*69)
    p.y=floor_y(p)
    if p.y<2 or p.y>400:continue
    var h=rng.randf_range(32,159)
    var w=rng.randf_range(18,39)
    P.block(stack[rng.randi_range(0,2)],p+Vector3.UP*(h*.5-18),Vector3(w,h+36,w))
    for floor_index in range(12,int(h),15):
     P.block(stack[3 if rng.randf()>.6 else 2],p+Vector3.UP*floor_index,Vector3(w+.3,2.6,w+.3))
    P.block(stack[4],p+Vector3.UP*h,Vector3(w*.65,6,w*.65))
 # A highway bridge and lit spans across the channel.
 for i in range(-29,30):
  var p=Vector3(i*94,93,-2090)
  P.block(stack[4],p,Vector3(94,6,26))
  P.block(stack[0],p+Vector3.DOWN*54,Vector3(7,104,21))
  for s in [-1,1]:
   P.block(stack[3],p+Vector3(0,4,12*s),Vector3(14,1,1))
  if abs(i)==4:
   for s in [-1,1]:
    P.block(stack[1],p+Vector3(0,60,12*s),Vector3(10,131,5))
    for t in [-1,1]:
     for k in range(1,6):
      P.rod(city,mats[1],p+Vector3(0,121,12*s),p+Vector3(k*t*56,4,12*s),1.1)
 P.quads(city,stack,mats)
 var canopy=CylinderMesh.new()
 canopy.top_radius=.035
 canopy.bottom_radius=.5
 canopy.height=1.
 canopy.radial_segments=5
 canopy.rings=1
 var trees=[[],[]]
 var dice=RandomNumberGenerator.new()
 dice.seed=529+which
 for grove in 265:
  var gx=dice.randf_range(1600.,4700.)*(1 if grove%2 else -1)
  var gz=dice.randf_range(-10800.,11200.)
  for i in 52:
   var loc=Vector3(gx+dice.randfn(0,98),0,gz+dice.randfn(0,94))
   var ht=floor_y(loc)
   if ht<48 or ht> (410 if map else 710) or absf(ht-floor_y(loc+Vector3(14,0,0)))>8:continue
   var length=dice.randf_range(15,35)
   loc.y=ht+length*.32
   P.block(trees[grove%2],loc,Vector3(length*.58,length,length*.58))
 for i in 2:
  if trees[i].size()>0:P.multi(city,canopy,P.mat("1e533e" if i else "244735"),trees[i]).cast_shadow=0
 if clouds.is_empty():build_clouds()

func build_clouds():
 var img=Image.create(256,100,false,Image.FORMAT_RGBA8)
 for k in 55:
  var x=rng.randi_range(32,224)
  var y=56-26*sin(PI*x/256.)*rng.randf()
  var r=rng.randf_range(15,34)
  for j in range(maxi(0,int(y-r)),mini(100,int(y+r))):
   for i in range(maxi(0,int(x-r)),mini(256,int(x+r))):
    var v=maxf(0.,1.-Vector2(i-x,j-y).length()/r)
    var a=img.get_pixel(i,j).a
    img.set_pixel(i,j,Color(1,1,1,minf(1.,a+v*.56)))
 var tex=ImageTexture.create_from_image(img)
 for i in 125:
  var c=Sprite3D.new()
  c.texture=tex
  c.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  c.pixel_size=rng.randf_range(4.2,12.)
  c.position=Vector3(rng.randf_range(-15000,15000),rng.randf_range(1420,3350),rng.randf_range(-15000,15000))
  c.set_meta("base",c.position)
  c.shaded=false
  c.modulate=Color(.94,.962,.99,.39)
  island.add_child(c)
  clouds.append(c)

func update_world(delta,pos,gate):
 clock+=delta
 if not flying:return
 for i in gates.size():
  var o=gates[i]
  o.visible=gate>=0 and i>=gate and i<=gate+2
  if o.visible:o.get_child(0).material_override=gate_mat if i==gate else future_mat
 for tile in tiles:
  var b=tile.get_meta("base")
  tile.position.x=b.x+round((pos.x-b.x)/WIDTH)*WIDTH
  tile.position.z=b.z+round((pos.z-b.z)/WIDTH)*WIDTH
  tile.visible=tile.position.distance_squared_to(pos)<260000000.
 for cloud in clouds:
  var b=cloud.get_meta("base")
  cloud.position.x=pos.x+wrapf(b.x+clock*12-pos.x,-WIDTH/2,WIDTH/2)
  cloud.position.z=pos.z+wrapf(b.z-pos.z,-WIDTH/2,WIDTH/2)
 city.position=Vector3(round(pos.x/WIDTH)*WIDTH,0,round(pos.z/WIDTH)*WIDTH)
 if weather==3 and float(sky.get_shader_parameter("parade"))<.01:
  lightning=maxf(0,lightning-delta*4.)
  if rng.randf()<.043*delta:lightning=1.
  sun.light_energy=.49+lightning*3.
  env.ambient_light_energy=.36+lightning*.8


