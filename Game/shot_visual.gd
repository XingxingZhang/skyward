extends Node3D
# Visual layer only. Its parent stays at the original arcade game's position.
const P=preload("res://parts.gd")
var body
var plume
var flame
var light
var jet_length=0.
var socket=Vector3.ZERO
var pulse_start=Vector3.ZERO
var flash
var beam
var pulse=false
var incoming=false
var internal=false
var source_art
var puffs=[]
var wake=[]
var model_origin=Vector3.ZERO
var artwork_scale=1.0


func sprite(parent,tex,hue):
 var v=Sprite3D.new()
 v.texture=tex
 v.modulate=hue
 v.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 v.shaded=false
 v.cast_shadow=0
 parent.add_child(v)
 return v

func build(p,s,side):
 pulse=s.gun
 incoming=s.hostile
 top_level=true
 if pulse:
  # The leading edge of the imported artwork is different on each jet.
  var front=p.jet.get_node("Body").get_aabb().position.z
  pulse_start=Vector3(.42*side,.06,front-.28)
  var bright=P.mat("fff7cb",0.,.3,1.6)
  bright.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  beam=P.cyl(self,bright,Vector3.ZERO,.044,1.,.025,8)
  var aura=P.mat("ff972f",0.,.3,.8)
  aura.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  aura.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  aura.albedo_color=Color(1.,.49,.14,.48)
  P.cyl(beam,aura,Vector3.ZERO,.097,1.02,.043,8)
  flash=sprite(self,p.vapor.smoke_tex,Color(1.,.65,.22,.88))
  light=sprite(self,p.vapor.smoke_tex,Color(1.,.89,.44,.95))
  return
 # Use exactly the same low-poly artwork as the disappearing inventory item.
 var src=p.crew[0 if incoming else p.game.ammo]
 source_art=src
 var bounds=src.get_aabb()
 jet_length=bounds.size.z
 model_origin=bounds.get_center()
 model_origin.y=-.53
 socket=src.transform*model_origin
 internal=p.bay!=null and not incoming
 if internal:socket=p.bay.slot(p.game.ammo)
 body=P.node(self)
 var art=P.mesh(body,src.mesh,null,-model_origin)
 var hidden=P.mat("ffffff")
 hidden.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 hidden.albedo_color=Color.TRANSPARENT
 art.set_surface_override_material(0,hidden)
 art.cast_shadow=0
 light=sprite(body,p.vapor.smoke_tex,Color("ff9e40"))
 light.position.z=jet_length*.5
 plume=P.node(body,Vector3.BACK*jet_length*.48)
 flame=P.shader("res://exhaust.gdshader")
 for i in 2:
  var plane=QuadMesh.new()
  plane.size=Vector2(1.12,4.5)
  var card=P.mesh(plume,plane,flame,Vector3.BACK*2.25)
  card.basis=Basis(Vector3.BACK,i*PI*.5)*Basis(Vector3.RIGHT,-PI*.5)
  card.cast_shadow=0
 for i in 15:
  var puff=sprite(self,p.vapor.smoke_tex,Color(1.,.96,.88,0.))
  puff.top_level=true
  puffs.append(puff)


func orient(obj,dir,up):
 var right=dir.cross(up)
 if right.length_squared()<.000001:
  right=dir.cross(Vector3.RIGHT if absf(dir.x)<.8 else Vector3.UP)
 right=right.normalized()
 obj.global_basis=Basis(right,right.cross(dir).normalized(),-dir)

func render_pulse(p,s):
 var age=s.age
 var src=p.pos+p.jet.basis*pulse_start
 var forward=-p.jet.basis.z
 if s.has("origin"):
  src=s.origin
  forward=s.dir
 var d=s.o.position-src
 # A short, depth-tested streak replaces the old multi-frame HUD polyline.
 # Discard stale samples behind the visible nose, especially during a roll.
 visible=d.dot(forward)>0.01 and not p.camera.is_position_behind(s.o.position)
 if not visible:return
 var t=1. if s.has("origin") else smoothstep(0.,.12,age)
 var end=src.lerp(s.o.position,.14+.86*t)
 var start=end.move_toward(src,minf(23.,(end-src).length()*.83))
 start=start.lerp(src,1.-smoothstep(.015,.057,age))
 var delta=end-start
 if delta.length_squared()<.00001:
  visible=false
  return
 var dcam=p.camera.position.distance_to(end)
 var width=clampf(dcam/57.,.86,8.)
 beam.global_position=(start+end)*.5
 beam.global_basis=Basis(Quaternion(Vector3.UP,delta.normalized())).scaled_local(Vector3(width,delta.length(),width))
 flash.global_position=src
 flash.pixel_size=.021
 flash.modulate.a=.97*(1.-smoothstep(.01,.083,age))
 light.global_position=end
 light.pixel_size=.011*width

func render_shot(p,s,dt):
 if pulse:
  render_pulse(p,s)
  return
 var age=s.age
 var src=p.pos+p.jet.basis*socket
 var point=s.o.position
 var direction=-p.jet.basis.z
 if s.has("origin"):
  direction=s.dir
 elif incoming:
  direction=(p.pos-point).normalized()
  if direction.length_squared()<.001:direction=p.jet.basis.z
 else:
  # Brief visual release beat, independent of game scoring and collision.
  var u=smoothstep(.275,.665,age)
  var show_position=src+p.jet.basis*Vector3(signf(socket.x)*smoothstep(0.,.27,age)*1.85,-smoothstep(0.,.22,age)*1.32,-age*age*134.)
  if internal:
   var fall=smoothstep(0.,.18,age)
   var exit_time=maxf(0.,age-.135)
   show_position=src+p.jet.basis*Vector3(signf(socket.x)*smoothstep(.18,.39,age)*1.25,-fall*2.9,-exit_time*exit_time*211.)
   u=smoothstep(.34,.69,age)
  point=show_position.lerp(point,u)
  var line=point-src
  if line.length_squared()>.01 and not internal:
   direction=direction.lerp(line.normalized(),smoothstep(.14,.39,age)).normalized()
  if direction.length_squared()<.001:direction=-p.jet.basis.z

 global_position=point
 orient(body,direction,p.jet.basis.y)
 # A modest minimum screen size keeps the model readable at distance.
 var distance=p.camera.global_position.distance_to(point)
 artwork_scale=clampf(distance/38.,1.,6.5)
 body.scale=Vector3.ONE*artwork_scale
 if internal:body.scale=p.bay.SCALE.lerp(Vector3.ONE*artwork_scale,smoothstep(.14,.32,age))
 var ignition=smoothstep(.02,.098,age) if not incoming else 1.
 if internal:ignition=smoothstep(.16,.225,age)
 var shimmer=.92+.08*sin(age*81.)+.055*cos(age*133.)
 plume.scale=Vector3(1.,1.,maxf(.01,shimmer*ignition))
 flame.set_shader_parameter("phase",age)
 flame.set_shader_parameter("heat",ignition*.82)
 light.pixel_size=.015*shimmer
 light.modulate.a=ignition*.79
 var rear=point-direction*(jet_length*.49+3.7*ignition)*artwork_scale
 # Keep the wake local to the shot, with a short fading curl. The view can move freely.
 if dt>0:
  wake.push_front(direction)
  if wake.size()>puffs.size():wake.pop_back()
 var anchor=rear
 for i in puffs.size():
  var puff=puffs[i]
  var u=(i+1.)/puffs.size()
  var axis=wake[i] if i<wake.size() else direction
  anchor-=axis*(.79+u*.24)*artwork_scale
  puff.global_position=anchor+Vector3.UP*(u*u*.96*artwork_scale)
  puff.pixel_size=(.012+u*.044)*artwork_scale
  puff.modulate.a=.24*ignition*pow(1.-u,1.65)
