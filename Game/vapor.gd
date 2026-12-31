extends Node3D
const P=preload("res://parts.gd")
const TIPS=[Vector2(6.85,7.25),Vector2(6.82,4.64),Vector2(7.63,5.98),Vector2(6.654,3.785),Vector2(9.817,3.106),Vector2(6.58,3.89),Vector2(5.501,2.57),Vector2(7.37,3.02),Vector2(9.26,3.79)]
var ribbon=ImmediateMesh.new()
var trail
var trails=[]
var streaks=[]
var colors=[Color("88fbf2"),Color("ffc275")]
var halo
var lights=[]
var smoke_tex
var puff=[]
var prev=""
var random=RandomNumberGenerator.new()
func _ready():
 random.seed=172
 var img=Image.create(96,96,false,Image.FORMAT_RGBA8)
 for y in 96:
  for x in 96:
   var u=maxf(0.,1.-Vector2(x-47.5,y-47.5).length()/48.)
   img.set_pixel(x,y,Color(1.,1.,1.,u*u))
 img.generate_mipmaps()
 smoke_tex=ImageTexture.create_from_image(img)
 var mat=P.mat("ffffff")
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 trail=P.mesh(self,ribbon,mat)
 trail.cast_shadow=0
 for j in 2:
  trails.append([])
  lights.append(sprite())
 for j in 22:puff.append(sprite())
 var hoop=TorusMesh.new()
 hoop.outer_radius=1.
 hoop.inner_radius=.982
 hoop.rings=96
 hoop.ring_segments=6
 var glowing=P.mat("69eaff",0,.4,1.)
 glowing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glowing.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 halo=P.mesh(self,hoop,glowing)
 halo.cast_shadow=0
 hide()

func sprite():
 var light=Sprite3D.new()
 light.texture=smoke_tex
 light.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 light.shaded=false
 add_child(light)
 return light

func reset():
 hide()
 for a in trails:a.clear()
 prev=""

# Store only active trails, packed to avoid retaining nested arrays per frame.
func snapshot():
 var result=[]
 if not visible:return result
 for trail_points in trails:
  var packed=PackedVector4Array()
  for entry in trail_points:
   var v=entry[0]
   packed.append(Vector4(v.x,v.y,v.z,entry[1]))
  result.append(packed)
 return result

func update(p,dt,recorded=null):
 var name_fx=p.stunt if p.stunt else "roll" if p.roll else ""
 if name_fx=="" or not p.jet.visible or (recorded!=null and recorded.is_empty()):
  if prev!="":reset()
  return
 if name_fx!=prev:reset()
 prev=name_fx
 show()
 var s=p.slow if p.stunt else sin(PI*p.spin_time)
 var center=TIPS[p.selected]
 ribbon.clear_surfaces()
 for i in 2:
  var sign2=i*2-1
  var tip=Vector3(center.x*sign2,[.01,.01,-.025,.033,.034,.11,.046,.11,.11][p.selected],center.y)
  if p.selected==4:
   tip=p.jet.get_node("Swing%d"%i).transform*tip
  var v=p.jet.basis*tip
  var color=colors[i]
  var buf=trails[i]
  var span=.58 if name_fx=="roll" else .85
  var follow=Basis.from_euler(Vector3(p.pitch,-p.yaw,0)).z
  if recorded!=null:
   buf.clear()
   for point in recorded[i]:buf.append([Vector3(point.x,point.y,point.z),point.w])
  else:
   buf.push_front([v,0.])
   for j in range(1,buf.size()):
    buf[j][1]+=dt
    buf[j][0]+=follow*dt*(29. if name_fx=="roll" else 44.)
   if buf.back()[1]>span:buf.pop_back()
  lights[i].position=p.pos+v
  lights[i].modulate=Color(color,s*.91)
  lights[i].pixel_size=.032
  if buf.size()>1:
   ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
   for elem in buf:
    var u=clampf(elem[1]/span,0,1)
    var n=(elem[0]-follow*elem[0].dot(follow)).normalized()
    ribbon.surface_set_color(Color(color,(1.-u)*(1.-u)*s*.85))
    ribbon.surface_add_vertex(elem[0]-n*(.066+.23*u))
    ribbon.surface_set_color(Color(color,(1.-u)*(1.-u)*s*.85))
    ribbon.surface_add_vertex(elem[0]+n*(.066+.23*u))
   ribbon.surface_end()
 trail.position=p.pos
 for i in puff.size():
  var o=puff[i]
  var f=fmod(i*.618+p.stunt_t*1.72,1.)
  var j=i%2
  var v=Vector3((j*2-1)*(1+f*6),sin(i*9+p.stunt_t*7)*.7,1+f*6)
  o.position=p.pos+p.jet.basis*v
  o.pixel_size=.028+f*.054
  o.modulate=Color(.81,.93,1.,sin(PI*f)*.28*s)
  o.visible=p.stunt!=""
 halo.visible=name_fx=="眼镜蛇"
 if halo.visible:
  var f=clampf((p.stunt_t-.28)*2.16,0,1)
  var follow=Basis.from_euler(Vector3(p.pitch,-p.yaw,0))
  halo.transform=Transform3D(follow.scaled(Vector3.ONE*(5+15*f)),p.pos+follow.z*(1+f*10))
  halo.material_override.albedo_color=Color(.45,.87,1.,sin(f*PI)*.44)

