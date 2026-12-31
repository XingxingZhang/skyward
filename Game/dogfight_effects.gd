extends Node3D
# Use the existing samples for both live and replay trails, including seeks.
const P=preload("res://parts.gd")
var ribbon=ImmediateMesh.new()
var wind=AudioStreamPlayer.new()
var breath=AudioStreamPlayer.new()
var mist=[]

func _ready():
 var mat=P.mat("ffffff")
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 P.mesh(self,ribbon,mat).cast_shadow=0
 add_child(wind)
 add_child(breath)
 hide()

func noise(mask):
 var source=AudioStreamWAV.new()
 source.format=AudioStreamWAV.FORMAT_16_BITS
 source.mix_rate=16000
 source.loop_mode=AudioStreamWAV.LOOP_FORWARD
 source.loop_end=38400
 var data=PackedByteArray()
 data.resize(source.loop_end*2)
 var rng=RandomNumberGenerator.new()
 rng.seed=991 if mask else 427
 var mid=0.
 var low=0.
 for i in source.loop_end:
  var t=float(i)/source.loop_end
  mid=lerpf(mid,rng.randf_range(-1.,1.),.48 if mask else .23)
  low=lerpf(low,mid,.13 if mask else .06)
  var sweep=sin(PI*minf(1.,t/.34)) if t<.38 else .68*sin(PI*(t-.38)/.62)
  var sample=(mid-low)*sweep if mask else low*(.83+.15*sin(TAU*t*3.))
  data.encode_s16(i*2,int(clampf(sample,-1.,1.)*28000.))
 source.data=data
 return source

func mix(audible,p,inside,dt):
 if DisplayServer.get_name()=="headless":return
 if not audible:
  wind.stop()
  breath.stop()
  return
 if not wind.stream:
  wind.stream=noise(false)
  breath.stream=noise(true)
 var stress=smoothstep(4.5,8.5,p.load_g)
 if not wind.playing:
  wind.volume_db=-65.
  wind.play()
 wind.pitch_scale=clampf(p.speed/275.,.75,1.65)
 wind.volume_db=lerpf(wind.volume_db,-25.+stress*12.+smoothstep(200.,440.,p.speed)*7.-(5. if inside else 0.),1.-exp(-dt*4.))
 if not breath.playing and stress>.15:
  breath.volume_db=-55.
  breath.play()
 breath.volume_db=lerpf(breath.volume_db,(-9. if inside else -17.)+linear_to_db(maxf(.001,stress)),1.-exp(-dt*4.))
 if breath.volume_db< -54. and stress<.01:breath.stop()

func trace(sim,frames,index,now,own,enemy,eye,external):
 if DisplayServer.get_name()=="headless":return
 ribbon.clear_surfaces()
 if mist.is_empty():
  for i in 16:
   var puff=Sprite3D.new()
   puff.texture=sim.vapor.smoke_tex
   puff.billboard=BaseMaterial3D.BILLBOARD_ENABLED
   puff.shaded=false
   puff.cast_shadow=0
   add_child(puff)
   mist.append(puff)
 for puff in mist:puff.hide()
 show()
 for hostile in [false,true]:
  if not hostile and not external:continue
  var obj=enemy if hostile else own
  if not obj or not obj.visible:continue
  var model=sim.dog.model if hostile else sim.selected
  var tip=sim.vapor.TIPS[model]
  var history=[]
  var peak=0.
  for j in range(index,-1,-1):
   var frame=frames[j]
   var age=now-frame.time
   if age>.94:break
   if age<.001 or not frame.hud.has("dog"):continue
   if hostile and not frame.enemies.has(0):break
   var body=frame.hud.dog.foe if hostile else frame.hud.dog.player
   var amount=.18+.82*smoothstep(1.1,6.8,body.load_g) if hostile else smoothstep(2.8,6.8,body.load_g)
   peak=maxf(peak,amount)
   history.append([frame.enemies[0] if hostile else frame.plane,age,amount])
  if peak<.015 or history.is_empty():continue
  history.push_front([obj.global_transform,0.,history[0][2]])
  for i in 2:
   var offset=Vector3(tip.x*(2*i-1),.04,tip.y)
   if model==4:offset=obj.get_node("Swing%d"%i).transform*offset
   for j in 4:
    var puff=mist[int(hostile)*8+i*4+j]
    var t=fposmod(now*3.6+j*.25,.999)
    var amount=history[0][2]
    if amount<=.24:continue
    puff.position=obj.global_transform*(offset+Vector3(0.,.23*sin(t*PI),t*9.))
    puff.pixel_size=(.014+t*.048)*obj.scale.x
    puff.modulate=Color(.91,.98,1.,sin(PI*t)*amount*.39)
    puff.show()
   ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
   for point in history:
    var pose=point[0]
    var t=point[1]/.94
    var center=pose*offset+Vector3.UP*t*.8
    var width=clampf(eye.distance_to(center)*.00095,.105,1.3) if hostile else .09
    var normal=pose.basis.z.cross(eye-center).normalized()
    if normal.length_squared()<.1:normal=pose.basis.x.normalized()
    var half=normal*width*(1.+t*2.4)
    var alpha=(1.-t)*(1.-t)*point[2]*(.76 if hostile else .48)
    for sign2 in [-1.,1.]:
     ribbon.surface_set_color(Color(.88,.96,1.,alpha))
     ribbon.surface_add_vertex(center+half*sign2)
   ribbon.surface_end()
