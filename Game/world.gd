extends Node3D
const P=preload("res://parts.gd")
const Relief=preload("res://relief.gd")
const WIDTH=Relief.WIDTH
var terrain=Relief.new()
var water
var quality=1
var cloud_mats=[]
var layer
var cloud_shader
var port
var island
var sky
var env
var sun
var land
var grit
var clouds=[]
var rng=RandomNumberGenerator.new()
var map=-1
var weather=0
var clock=0.0
var flying=false
var routes=[]
var city
var lightmat
var strip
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
 var shared={"weather_map":preload("res://landscape/weather.jpg"),"coasts":preload("res://landscape/coasts.jpg")}
 land=P.shader("res://land.gdshader",shared)
 land.set_shader_parameter("rock",preload("res://landscape/strata.png"))
 land.set_shader_parameter("cliffs",preload("res://landscape/cliffs.jpg"))
 land.set_shader_parameter("turf",preload("res://landscape/turf.jpg"))
 water=P.shader("res://ocean.gdshader",shared)
 water.set_shader_parameter("swell",preload("res://landscape/swell.jpg"))
 cloud_shader=P.shader("res://cloud_layer.gdshader",{"noise_map":preload("res://landscape/weather.jpg")})
 var plane=QuadMesh.new()
 plane.size=Vector2(2.,2.)
 layer=P.mesh(island,plane,cloud_shader)
 layer.cast_shadow=0
 layer.ignore_occlusion_culling=true
 layer.extra_cull_margin=16384.
 layer.hide()
 build_apron()
 build_course()
 set_view(false,1)

func set_quality(level):
 quality=level
 for mat in [land,water]:mat.set_shader_parameter("detail",quality)
 env.glow_enabled=quality>=2
 env.glow_intensity=.48
 env.glow_strength=.72
 env.glow_bloom=.04
 env.glow_hdr_threshold=1.12
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 if city:city.set_level(quality)
 layer.visible=flying and quality==3

func set_view(in_air,style):
 flying=in_air
 weather=style
 port.visible=not flying
 island.visible=flying
 layer.visible=flying and quality==3
 var evening=(style==1)
 var night=(style==2)
 var storm=(style==3)
 var dir=Vector3(.55,.68,.32) if flying else Vector3(.78,.12,.62)
 if evening: dir=Vector3(-.28,.13,-.94) if flying else Vector3(.78,.09,.62)
 if night: dir=Vector3(-.5,.6,-.9)
 cloud_shader.set_shader_parameter("sun",dir)
 cloud_shader.set_shader_parameter("storm",float(storm))
 cloud_shader.set_shader_parameter("lit",[Vector3(1.1,1.14,1.19),Vector3(1.17,.765,.41),Vector3(.054,.083,.139),Vector3(.459,.52,.59)][style])
 cloud_shader.set_shader_parameter("shadow_tint",[Vector3(.32,.448,.573),Vector3(.32,.237,.326),Vector3(.012,.021,.041),Vector3(.084,.126,.195)][style])
 sky.set_shader_parameter("parade",0.)
 sky.set_shader_parameter("pano",preload("res://landscape/evening.jpg") if evening or night else preload("res://landscape/noon.jpg"))
 sky.set_shader_parameter("offset",.03 if not flying else .395 if evening or night else .23)
 sky.set_shader_parameter("twilight",float(evening or night))
 sky.set_shader_parameter("storm",float(storm))
 sky.set_shader_parameter("arctic",float(map>0 and in_air))
 sky.set_shader_parameter("sun",dir)
 sky.set_shader_parameter("night",1.0 if night else 0.0)
 sky.set_shader_parameter("tint",[Vector3(1.03,1.04,1.1),Vector3(1.02,.87,.74),Vector3(.043,.077,.16),Vector3(.4,.49,.6)][style])
 sky.set_shader_parameter("glow",[Vector3(.97,.92,.75),Vector3(1,.62,.26),Vector3(.3,.42,.6),Vector3.ZERO][style])
 sun.position=Vector3.ZERO
 var source=dir if flying else Vector3(-.15,.41,.92)
 sun.look_at(-source,Vector3.UP)
 sun.light_color=[Color("fff3dc"),Color("ffcb8c"),Color("94caff"),Color("d4e1ef")][style]
 sun.light_energy=[.84,.95,.36,.49][style]*(1. if flying else .73)
 sun.shadow_enabled=not flying and quality!=0
 sun.directional_shadow_max_distance=64.
 env.ambient_light_energy=[.38,.4,.24,.36][style]
 env.ambient_light_color=[Color("c6d6f0"),Color("bdcdec"),Color("6d8ebe"),Color("b3c2cf")][style]
 env.tonemap_exposure=[.91,.91,1.08,.97][style]
 env.fog_enabled=true
 env.fog_density=(.00003 if not storm else .000125) if flying else .00142
 var haze=[Color("aecbe0") if map==0 else Color("aac3d5"),Color("fac391"),Color("10223c"),Color("768598")][style]
 env.fog_light_color=haze
 sky.set_shader_parameter("horizon",Vector3(haze.r,haze.g,haze.b))
 env.fog_sky_affect=.035
 env.fog_light_energy=(.78 if flying else .63) if not night else .47
 env.fog_sun_scatter=.045
 for mat in [land,water]:
  mat.set_shader_parameter("winter_pass",map==2)
  mat.set_shader_parameter("haze",Vector3(haze.r,haze.g,haze.b))
  mat.set_shader_parameter("sun",dir)
  mat.set_shader_parameter("light",[1.06,.92,.15,.6][style])
  mat.set_shader_parameter("wet",float(storm))
  mat.set_shader_parameter("twilight",float(evening))
  mat.set_shader_parameter("dark",float(night))
  mat.set_shader_parameter("parade",0.)
  mat.set_shader_parameter("aurora",0.)
 if strip:
  strip.set_shader_parameter("wet",float(storm))
  strip.set_shader_parameter("winter",float(map==1))
 if city:city.weather(style)
 lightmat.emission_energy_multiplier=2.3 if night else .94
 for m in cloud_mats:
  m.set_shader_parameter("upper",[Vector3(1.1,1.1,1.1),Vector3(1.,.73,.49),Vector3(.055,.083,.13),Vector3(.42,.49,.58)][style])
  m.set_shader_parameter("lower",[Vector3(.34,.46,.60),Vector3(.37,.27,.29),Vector3(.013,.024,.053),Vector3(.10,.14,.21)][style])

func build_apron():
 var tile=P.shader("res://apron.gdshader",{"grit":grit,"pavement":preload("res://landscape/asphalt.png")})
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

func floor_y(p):
 return terrain.sample(p)

func generate(which):
 if map==which:return
 map=which
 terrain.select_map(map,self)
 if city:city.free()
 rng.seed=4709+map
 city=preload("res://vertical/valley.gd").new() if map==2 else preload("res://coast_towns.gd").new()
 island.add_child(city)
 city.build(self)
 if clouds.is_empty():build_clouds()

func build_clouds():
 var banks=[preload("res://landscape/cloud0.png"),preload("res://landscape/cloud1.png"),preload("res://landscape/cloud2.png")]
 var seeds=RandomNumberGenerator.new()
 seeds.seed=3312
 var quad=QuadMesh.new()
 for texture in banks:cloud_mats.append(P.shader("res://cumulus.gdshader",{"bank":texture}))
 for i in 94:
  var c=P.mesh(island,quad,cloud_mats[i%3])
  var size=seeds.randf_range(1060.,3450.)
  c.scale=Vector3(size,size*seeds.randf_range(.29,.51),size)
  c.position=Vector3(seeds.randf_range(-15360,15360),seeds.randf_range(1720.,3800.),seeds.randf_range(-15360.,15360.))
  if i<8:
   c.position=Vector3([3400.,-5350.,4250.,-3250.,-3720.,2120.,1630.,-4900.][i],1960.+(i%3)*247,4250.-i*1340.)
  c.extra_cull_margin=size*.22
  c.cast_shadow=0
  c.set_meta("base",c.position)
  clouds.append(c)

func update_world(delta,pos,gate):
 clock+=delta
 if not flying:return
 for i in gates.size():
  var o=gates[i]
  o.visible=gate>=0 and i>=gate and i<=gate+2
  if o.visible:o.get_child(0).material_override=gate_mat if i==gate else future_mat
 terrain.update(pos,quality)
 for mat in [land,water]:mat.set_shader_parameter("seconds",fposmod(clock,10000.))
 for key in ["parade","aurora","parade_sun"]:
  var value=land.get_shader_parameter(key)
  if value!=null:water.set_shader_parameter(key,value)
 # Adapt gradually above the cloud deck. Keep the dark and daylight
 # palettes distinct and drive replay frames from the same world clock.
 var height=smoothstep(1150.,3600.,pos.y)
 if quality>=2:
  var near_ground=pos.y-maxf(floor_y(pos),8.)
  sun.shadow_enabled=near_ground<75.
  sun.directional_shadow_max_distance=135. if quality==3 else 86.
 env.tonemap_exposure=[.91,.91,1.08,.97][weather]-.089*height
 if layer.visible:
  layer.position=pos
  cloud_shader.set_shader_parameter("seconds",fposmod(clock,10000.))
 var cloud_count=[24,58,78,94][quality]
 var index=0
 for cloud in clouds:
  cloud.visible=index<cloud_count
  index+=1
  if not cloud.visible:continue
  var b=cloud.get_meta("base")
  cloud.position.x=pos.x+wrapf(b.x+clock*12-pos.x,-WIDTH/2,WIDTH/2)
  cloud.position.z=pos.z+wrapf(b.z-pos.z,-WIDTH/2,WIDTH/2)
 city.advance(clock)
 city.position=Vector3(round(pos.x/WIDTH)*WIDTH,0,round(pos.z/WIDTH)*WIDTH)
 if weather==3 and float(sky.get_shader_parameter("parade"))<.01:
  lightning=maxf(0,lightning-delta*4.)
  if rng.randf()<.043*delta:lightning=1.
  sun.light_energy=.49+lightning*3.
  env.ambient_light_energy=.36+lightning*.8


