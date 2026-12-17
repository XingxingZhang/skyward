extends Node3D
# Deterministic, time-sampled effects so a paused or replayed frame matches.
const P=preload("res://parts.gd")
const END=2.92
static var turbulence
var billows=ImmediateMesh.new()
var traces=ImmediateMesh.new()
var haze
var core
var light
var flare
var vectors=[]
var flecks=[]
var forward=Vector3.FORWARD
var variation=0.
var particles=[]
var time=0.

static func noise_map():
 if turbulence:return turbulence
 var f=FastNoiseLite.new()
 f.frequency=.036
 f.fractal_octaves=5
 f.seed=301
 var image=Image.create(256,256,false,Image.FORMAT_RGB8)
 for i in 3:
  f.seed+=385
  var layer=f.get_seamless_image(256,256,false,false,.2)
  for y in 256:
   for x in 256:
    var c=image.get_pixel(x,y)
    c[i]=layer.get_pixel(x,y).r
    image.set_pixel(x,y,c)
 image.generate_mipmaps()
 turbulence=ImageTexture.create_from_image(image)
 return turbulence

func make(parent,texture):
 parent.add_child(self)
 var additive=StandardMaterial3D.new()
 additive.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 additive.vertex_color_use_as_albedo=true
 additive.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 additive.cull_mode=BaseMaterial3D.CULL_DISABLED
 additive.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 additive.render_priority=4
 haze=P.shader("res://ember.gdshader",{"turbulence":noise_map()})
 for pair in [[billows,haze],[traces,additive]]:
  var m=P.mesh(self,pair[0],pair[1])
  m.cast_shadow=0
  m.custom_aabb=AABB(Vector3.ONE*-300.,Vector3.ONE*600.)
 core=sprite(texture)
 flare=sprite(texture)
 light=OmniLight3D.new()
 light.light_color=Color("ff9c48")
 light.omni_range=115.
 add_child(light)
 var metal=P.mat("372e2a",.64,.57)
 var ember=P.mat("ff6324",.17,.36,1.2)
 for i in 17:
  var piece=P.box(self,metal if i%4 else ember,Vector3.ZERO,Vector3(.38+(i%3)*.41,.21,1.75+(i%5)*.7))
  piece.cast_shadow=0
  flecks.append(piece)
 hide()
 return self

func sprite(texture):
 var o=Sprite3D.new()
 o.texture=texture
 o.shaded=false
 o.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 o.cast_shadow=0
 o.render_priority=5
 add_child(o)
 return o

func locate(point,axis,id):
 position=point
 forward=-axis.z.normalized()
 var rand=RandomNumberGenerator.new()
 rand.seed=5289+id*107
 variation=rand.randf()
 vectors.clear()
 particles.clear()
 for j in 24:
  var v=Vector3(rand.randfn(),rand.randfn(),rand.randfn()).normalized()
  var radius=rand.randf_range(4.,24.)
  var seed=rand.randf()
  particles.append([v*radius,Color(0. if j<3 else rand.randf(),rand.randf(),seed),rand.randf_range(24.,50.)])
 for j in 86:
  var v=Vector3(rand.randfn(),rand.randfn()*.78,rand.randfn()).normalized()
  vectors.append(v*rand.randf_range(31.,116.)+forward*rand.randf_range(3.,23.))
 haze.set_shader_parameter("variant",variation)
 time=0.
 show()

func puff(point,diameter,c):
 for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
  billows.surface_set_color(c)
  billows.surface_set_uv(uv)
  billows.surface_set_uv2(Vector2(diameter,0.))
  billows.surface_add_vertex(point)

func line_glow(a,b,cam,col,width):
 var off=(b-a).cross(cam-a).normalized()*width
 for i in [0,1,2,1,3,2]:
  traces.surface_set_color(Color(col,col.a if i<2 else .01))
  traces.surface_add_vertex((a if i<2 else b)+(off if i%2==0 else -off))

func seek(age,camera):
 time=age
 visible=age>=0. and age<END
 if not visible:return
 var eye=camera.global_position-position
 var dir=eye.normalized()
 var t=maxf(.002,age)
 var growth=1.-exp(-t*4.)
 var drift=forward*22.*growth
 var fade=1.-smoothstep(1.4,2.85,t)
 var fire=1.-smoothstep(.025,.46,t)
 core.modulate=Color(1.,.89,.58,fire*.94)
 core.pixel_size=(1.02+growth*1.64)
 core.position=drift+dir*21.
 flare.modulate=Color(1.,.57,.22,fire*.48)
 flare.pixel_size=3.8
 flare.position=drift+dir*23.
 light.light_energy=fire*9.+(1.-smoothstep(.2,.84,t))*1.35
 light.position=drift
 haze.set_shader_parameter("seconds",t)
 billows.clear_surfaces()
 billows.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 var clouds=[]
 for e in particles:
  var dt=maxf(.005,t-e[1].r*.23)
  var radius=1.-exp(-dt*5.)
  var v=drift+e[0]*radius+Vector3.UP*(dt*dt*(6.+e[1].b*5.))
  var wobble=Vector3(sin(e[1].b*5.+dt*3.),.0,cos(e[1].g*6.+dt))*dt*3.2
  clouds.append([v+wobble,e[2]*(.14+.79*radius+.43*dt),e[1]])
 # Small clouds trailing the larger fragments.
 for j in 7:
  var ray=vectors[j]
  for k in 7:
   var at=maxf(.001,t-.047*k)
   var pos=ray*(1.-exp(-at*1.75))+Vector3.DOWN*24.*at*at
   clouds.append([pos,7.8+k*1.58,Color(.055,.02,float(j)/7.)])
 clouds.sort_custom(func(a,b):return a[0].dot(dir)<b[0].dot(dir))
 for entry in clouds:puff(entry[0],entry[1],entry[2])
 billows.surface_end()
 traces.clear_surfaces()
 traces.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in vectors.size():
  var v=vectors[i]
  var q=v*(1.-exp(-1.75*t))+Vector3.DOWN*24.*t*t
  var u=maxf(0.,t-.091)
  var tail=v*(1.-exp(-1.75*u))+Vector3.DOWN*24.*u*u
  var life=1.-smoothstep(.25+(i%4)*.16,1.18+(i%6)*.165,t)
  var width=.17+(i%6)*.074
  var c=Color("ff8b2a" if i%3 else "ffe99c")
  c.a=life
  line_glow(q,tail,eye,c,width)
  if i<flecks.size():
   var piece=flecks[i]
   piece.position=q
   piece.rotation=v*.12*t
   piece.scale=Vector3.ONE*maxf(.001,fade)
   piece.visible=fade>.01 and (i%4!=0 or life>.01)
 traces.surface_end()
