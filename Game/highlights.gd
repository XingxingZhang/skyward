extends Node3D
# Frame data is copied from the finished simulation, never replayed as input.
# The live world, score and player camera are parked during playback.
const P=preload("res://parts.gd")
const SCORE=preload("res://audio/reel.wav")
const LENGTH=4.5
const PEAK=3.0
const SAMPLE=1./30.
const LIMIT=12
var sim
var active=false
var paused=false
var clips=[]
var recent=[]
var candidates=[]
var last_sample=-1.
var last_event=-10.
var last_turn=-10.
var last_action=""
var last_count=0
var last_wave=0
var last_shield=false
var index=0
var phase=0.
var timecode=0.
var rate=1.
var frame_cursor=0
var flash=0.
var cut=0.
var label=""
var shot_name=""
var current
var backup={}
var stage
var lead
var fleet=[]
var parts=[]
var music
var cam
var glints=[]
var blaze=[]
var lines
var material
var smoke_tex

func init(s):
 sim=s
 music=AudioStreamPlayer.new()
 music.stream=SCORE
 add_child(music)
 cam=Camera3D.new()
 cam.near=.23
 cam.far=36000.
 add_child(cam)
 cam.current=false
 sim.camera.current=true
 material=StandardMaterial3D.new()
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.vertex_color_use_as_albedo=true
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 material.render_priority=2
 smoke_tex=s.vapor.smoke_tex

func reset():
 if active:leave()
 if is_instance_valid(stage):
  stage.hide()
  stage.queue_free()
  stage=null
 clips.clear()
 candidates.clear()
 recent.clear()
 last_sample=-1.
 last_count=0
 last_event=-10.
 last_wave=0
 last_turn=-10.
 last_action=""
 last_shield=false
 current=null

func snapshot():
 var p=sim
 var a=p.game
 var enemies={}
 for e in a.targets:
  if e.o.visible:enemies[e.i]=e.o.global_transform
 var trails={}
 for s in a.shots:
  var v=s.visual
  if s.age<=0 or not v.visible:continue
  var end=v.light.global_position if s.gun else v.global_position
  var from=v.beam.global_position*2.-end if s.gun else end+v.body.global_basis.z*4.2
  trails[s.o.get_instance_id()]=[from,end,s.hostile,s.gun]
 var moving=[]
 for part in parts:moving.append(part.transform)
 return {"time":p.elapsed,"plane":p.jet.global_transform,"moving":moving,
  "axis":Basis.from_euler(Vector3(p.pitch,-p.yaw,0)),
  "wave":a.wave,"count":a.count,"ammo":a.ammo,"boost":p.boost,
  "enemies":enemies,"trails":trails,"shield":a.shield>0.}

func save_moment(frame,title,points,kind,enemy=-1):
 var record={"name":title,"pts":points,"type":kind,"at":frame.time,"wave":frame.wave,
  "foe":enemy,"impact":sim.game.last_burst,"frames":recent.duplicate()}
 candidates.append(record)
 if candidates.size()>LIMIT:
  var weakest=0
  for i in candidates.size()-1:
   if candidates[i].pts<candidates[weakest].pts:weakest=i
  candidates.remove_at(weakest)

func capture(force=false):
 var p=sim
 if active or p.mode!=2 or p.departing() or p.victory.active:return
 var a=p.game
 var hit=a.count>last_count
 var move_name=""
 if p.roll and p.spin_time>.30 and p.spin_time<.81:move_name="凌空横滚"
 if p.stunt!="" and p.stunt_t>.36 and p.stunt_t<.66:move_name=p.stunt+"机动"
 var deflect=a.shield>0. and not last_shield
 var stunt_peak=move_name!="" and move_name!=last_action
 if not (force or hit or deflect or stunt_peak) and p.elapsed-last_sample<SAMPLE-.0001:return
 if last_sample<0:
  parts=[]
  for child in p.jet.get_children():
   if child.name.begins_with("Swing") or child.name.begins_with("Charm"):parts.append(child)
 var previous=recent.back() if not recent.is_empty() else null
 var sample=snapshot()
 last_sample=p.elapsed
 last_action=move_name
 last_shield=a.shield>0.
 recent.append(sample)
 while recent.size()>104 or recent.front().time<p.elapsed-2.15:recent.pop_front()
 for entry in candidates:
  if sample.time-entry.at<.80 and sample.time>entry.frames.back().time:entry.frames.append(sample)
 if hit:
  var rapid=p.elapsed-last_event<2.7 and last_wave==a.wave
  var title="终局一击" if a.count==9 else "连击时刻" if rapid else "首度交锋" if a.count==1 else "空中交锋"
  var id=-1
  if previous:
   var dist=INF
   for j in previous.enemies:
    var d=previous.enemies[j].origin.distance_to(a.last_burst)
    if not sample.enemies.has(j) and d<dist:
     dist=d
     id=j
  save_moment(sample,title,200 if a.count==9 else (86 if rapid else 70)+absf(p.bank)*13.+(12 if p.roll else 0),"impact",id)
  last_event=p.elapsed
  last_wave=a.wave
  last_count=a.count
 elif stunt_peak:
  save_moment(sample,move_name,102 if p.stunt!="" else 96,"trick")
 elif deflect and p.elapsed>1.:
  save_moment(sample,"护盾闪耀",68,"pass")
 elif p.elapsed-last_turn>4. and p.elapsed>1.25:
  var agl=p.pos.y-p.world.floor_y(p.pos)
  if absf(p.bank)>.88 or agl<155. or p.boost>.83:
   save_moment(sample,"低空掠影" if agl<155. else "急速压弯" if absf(p.bank)>.88 else "极速飞越",75 if agl<155. else 63,"pass")
   last_turn=p.elapsed

func select_clips():
 clips.clear()
 if recent.size()<4 or recent.back().time-recent.front().time<.3:return
 if candidates.is_empty() or sim.elapsed-candidates.back().at>3.1:
  save_moment(recent.back(),"最后航迹",59,"pass")
 var pool=candidates.filter(func(e):return e.frames.size()>3 and e.at-e.frames.front().time>.28)
 while not pool.is_empty() and clips.size()<3:
  var best=null
  var value=-INF
  for e in pool:
   var score=e.pts+minf(1.6,e.at-e.frames.front().time)*7.
   for other in clips:
    var gap=absf(e.at-other.at)
    if gap<1.48:score-=300
    if e.wave==other.wave:score-=9
    if e.type==other.type:score-=13
    if e.name==other.name:score-=23
   if score>value:
    best=e
    value=score
  if value<0.:break
  clips.append(best)
  pool.erase(best)
 clips.sort_custom(func(a,b):return a.at<b.at)
 recent.clear()
 candidates.clear()

func sprite():
 var n=Sprite3D.new()
 n.texture=smoke_tex
 n.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 n.shaded=false
 n.cast_shadow=0
 n.double_sided=true
 stage.add_child(n)
 n.hide()
 return n

func build_stage():
 stage=P.node(self)
 lead=sim.jet.duplicate(0)
 stage.add_child(lead)
 lead.show()
 lead.get_node("Gear").hide()
 fleet=[]
 for rival in sim.game.rivals:
  var replica=rival.duplicate(0)
  stage.add_child(replica)
  fleet.append(replica)
 lines=ImmediateMesh.new()
 var strokes=P.mesh(stage,lines,material)
 strokes.cast_shadow=0
 strokes.extra_cull_margin=3500.
 glints=[]
 blaze=[]
 for i in 18:glints.append(sprite())
 for i in 33:blaze.append(sprite())

func start():
 if active or clips.is_empty():return false
 if not is_instance_valid(stage):build_stage()
 backup={"jet":sim.jet.visible,"cockpit":sim.cockpit.visible,"result":sim.dialog,
  "vapor":sim.vapor.visible,"victory":sim.victory.visible,"lights":sim.world.sun.light_energy,
  "sky":sim.world.env.ambient_light_energy,"clock":sim.world.clock,"lightning":sim.world.lightning}
 sim.dialog=""
 sim.drag=false
 sim.stick=Vector2.ZERO
 sim.jet.hide()
 sim.cockpit.hide()
 sim.vapor.hide()
 sim.game.hide()
 sim.victory.hide()
 sim.victory.music.stream_paused=true
 sim.victory.radio.stream_paused=true
 sim.cue.stop()
 if sim.victory.summary:
  sim.world.set_view(true,sim.style)
  sim.world.land.set_shader_parameter("parade",0.)
  sim.world.sky.set_shader_parameter("aurora",0.)
  sim.world.land.set_shader_parameter("aurora",0.)
 sim.ui.hide_reel=false
 active=true
 paused=false
 stage.show()
 cam.current=true
 play(0)
 return true

func play(i):
 if i>=clips.size():
  leave()
  return
 index=maxi(0,i)
 current=clips[index]
 phase=0.
 frame_cursor=0
 label=current.name
 if DisplayServer.get_name()!="headless":music.play(index*LENGTH)
 audio()
 show_frame()

func audio():
 music.volume_db=-3. if sim.sound else -80.
 music.stream_paused=paused

func leave():
 if not active:return
 music.stop()
 active=false
 paused=false
 stage.hide()
 sim.camera.current=true
 sim.jet.visible=backup.jet
 sim.cockpit.visible=backup.cockpit
 sim.vapor.visible=backup.vapor
 sim.victory.visible=backup.victory
 sim.game.show()
 sim.dialog=backup.result
 sim.world.clock=backup.clock
 sim.world.lightning=backup.lightning
 sim.world.update_world(0.,sim.pos,-1)
 if sim.victory.summary:
  sim.victory.shade=-1.
  sim.victory.light_show()
 sim.world.sun.light_energy=backup.lights
 sim.world.env.ambient_light_energy=backup.sky
 sim.victory.audio()
 sim.ui.queue_redraw()

func control(key):
 match key:
  KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER:leave()
  KEY_P,KEY_SPACE:paused=not paused;audio()
  KEY_RIGHT:play(index+1)
  KEY_LEFT:play(index-1)
  KEY_H:sim.ui.hide_reel=not sim.ui.hide_reel

func update(dt):
 if paused:return
 phase+=dt
 if phase>=LENGTH-.000001:
  var carry=maxf(0.,phase-LENGTH)
  play(index+1)
  if not active:return
  phase=carry
 show_frame()

func show_frame():
 var frames=current.frames
 var span=minf(1.8,current.at-frames.front().time)
 var before=clampf(phase/PEAK,0.,1.)
 # Integral of a speed ramp into a 0.18x beat, with a short orbit on the last recorded pose.
 if phase<=PEAK:
  timecode=current.at-span*(1.-before)*(.30+.70*(1.-before))
  rate=span/PEAK*(.30+1.4*(1.-before))
 else:
  var out_time=phase-PEAK
  timecode=minf(frames.back().time,current.at+out_time*(.18+.21*out_time))
  rate=.18+.42*out_time if timecode<frames.back().time else 0.
 while frame_cursor<frames.size()-2 and frames[frame_cursor+1].time<=timecode:frame_cursor+=1
 var a=frames[frame_cursor]
 var b=frames[frame_cursor+1]
 var u=clampf((timecode-a.time)/maxf(.00001,b.time-a.time),0.,1.)
 var sample=a if u<.999 else b
 lead.global_transform=a.plane.interpolate_with(b.plane,u)
 var axis=a.axis.slerp(b.axis,u).orthonormalized()
 var p=lead.position
 for j in parts.size():
  var item=lead.get_node(str(parts[j].name))
  item.transform=a.moving[j].interpolate_with(b.moving[j],u)
 for i in sim.crew.size():lead.get_node(str(sim.crew[i].name)).visible=i<sample.ammo
 for n in lead.get_node("Burn").get_children():n.scale.z=.78+sample.boost*.9+.053*sin(timecode*31.)
 for j in fleet.size():
  var o=fleet[j]
  o.visible=sample.enemies.has(j)
  if not o.visible:continue
  o.global_transform=sample.enemies[j]
  if a.enemies.has(j) and b.enemies.has(j) and a.wave==b.wave:
   o.global_transform=a.enemies[j].interpolate_with(b.enemies[j],u)
 sim.world.clock=backup.clock-(sim.elapsed-timecode)
 sim.world.update_world(0.,p,-1)
 camera_shot(axis,p)
 lines.clear_surfaces()
 for o in glints:o.hide()
 for o in blaze:o.hide()
 lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 # Keep the mesh valid even on a frozen frame with no visible trails.
 streak(p,p+axis.x,Color.TRANSPARENT,.001)
 var n=0
 for id in a.trails:
  var x=a.trails[id]
  var y=b.trails.get(id,x)
  var tail=x[0].lerp(y[0],u)
  var end=x[1].lerp(y[1],u)
  var color=Color("ff6043" if x[2] else "ffe39b" if x[3] else "94eaff")
  var r=clampf(cam.position.distance_to(end)*.0022,.13,1.52)
  streak(end,tail,color,r)
  if n<glints.size():
   glints[n].show()
   glints[n].position=end
   glints[n].modulate=color
   glints[n].pixel_size=r*.16
   n+=1
 # Fade the recorded wing paths into twin, tapered light streaks.
 var prev=lead.global_transform
 var limit=maxi(0,frame_cursor-12)
 for j in range(frame_cursor,limit-1,-1):
  var old=frames[j].plane
  var fade=clampf(1.-(timecode-frames[j].time)/.34,0.,1.)
  for side in [-1,1]:
   var tip=Vector3(4.8*side,.15,4.2)
   var hue=Color("82eaff") if side<0 else Color("ffb84c")
   streak(prev*tip,old*tip,Color(hue,fade*.53),.11+.28*(1.-fade))
  prev=old
 if current.type=="impact" and phase>=PEAK:explosion(current.impact,phase-PEAK)
 if current.type=="pass" and sample.shield:
  var halo=glints.back()
  halo.show()
  halo.position=p
  halo.pixel_size=.46
  halo.modulate=Color(.16,.85,.99,.36)
 lines.surface_end()
 flash=exp(-pow((phase-PEAK)/.087,2.))*(.33 if current.type=="impact" else .13)
 cut=1.-smoothstep(0.,.17,phase)*smoothstep(0.,.29,LENGTH-phase)

func sample_wave():return current.frames[frame_cursor].wave

func camera_shot(axis,p):
 var u=phase/LENGTH
 var side=-1. if index%2==0 else 1.
 var eye
 var aim=p
 var tilt=0.
 var hit=current.type=="impact"
 var close=hit and phase>1.82
 if current.name=="终局一击" and phase>3.65:
  shot_name="掠影"
  var k=clampf((phase-3.65)/.85,0.,1.)
  var arc=side*(2.08+.72*k)
  eye=p+axis.z.rotated(Vector3.UP,arc)*(34.+10.*k)+Vector3.UP*(3.+7.*k)
  aim=p-axis.z*2.4
  tilt=side*lerpf(.03,.24,k)
  cam.fov=44.+k*7.
 elif close:
  shot_name="追焦"
  var point=current.impact
  if phase<PEAK and current.foe>=0 and fleet[current.foe].visible and sample_wave()==current.wave:
   point=fleet[current.foe].position
  elif phase>PEAK:point+=Vector3.DOWN*5.*(phase-PEAK)
  var k=clampf((phase-1.82)/2.68,0.,1.)
  var ray=axis.z.rotated(Vector3.UP,side*((1.35-.81*k) if current.name!="终局一击" else (.55+1.44*k)))
  eye=point+ray*(107.+82.*smoothstep(PEAK,4.5,phase))+Vector3.UP*(39.-33.*k)
  aim=point+axis.x*(side*4.*(1.-k))+Vector3.UP*4.
  cam.fov=38.+6.*k
  tilt=side*lerpf(.24,-.095,k)
 elif hit:
  shot_name="跟拍"
  var k=phase/1.82
  var dir=(current.impact-p).normalized()
  if current.foe>=0 and fleet[current.foe].visible and sample_wave()==current.wave:dir=(fleet[current.foe].position-p).normalized()
  if dir.length_squared()<.01:dir=-axis.z
  var lateral=dir.cross(Vector3.UP).normalized()
  eye=p-dir*(32.+13.*k)+lateral*side*(10.-5.*k)+Vector3.UP*(6.+3.*k)
  aim=p+dir*27.+Vector3.UP*2.
  cam.fov=48.-6.*k
  tilt=side*.16*cos(k*2.8)
 else:
  shot_name="环绕"
  var a=side*(2.46-1.97*u)
  eye=p+axis.z.rotated(Vector3.UP,a)*(42.+4.8*cos(u*TAU))+Vector3.UP*(5.+6.*sin(u*PI))
  aim=p-axis.z*1.2
  cam.fov=51.-8.*sin(u*PI)
  tilt=-side*.205*cos(u*PI)
 eye.y=maxf(eye.y,sim.world.floor_y(eye)+4.)
 cam.position=eye
 var up=Vector3.UP if absf((aim-eye).normalized().dot(Vector3.UP))<.98 else Vector3.RIGHT
 cam.look_at(aim,up)
 cam.rotate_z(tilt)

func streak(a,b,color,radius):
 var normal=(b-a).cross(cam.position-a)
 if normal.length_squared()<.00001:return
 normal=normal.normalized()*radius
 for k in [0,1,2,1,3,2]:
  lines.surface_set_color(Color(color,color.a if k<2 else color.a*.07))
  lines.surface_add_vertex((a if k<2 else b)+normal*(1. if k%2==0 else -1.))

func explosion(point,seconds):
 var age=seconds
 var r=1.-exp(-age*2.5)
 for i in 83:
  var z=1.-2.*(i+.5)/83.
  var a=2.399963*i
  var dir=Vector3(cos(a)*sqrt(1.-z*z),z,sin(a)*sqrt(1.-z*z))
  var ray=dir*(26.+fposmod(i*.753,1.)*42.)
  var q=point+ray*r-Vector3.UP*age*age*6.
  var c=Color("ff8833") if i%3 else Color("fff1ab")
  c.a=1.-smoothstep(.46,1.67,age)
  streak(q,q-ray*(.25-.12*r)+Vector3.UP*age*age*2.,c,.14+.16*(i%3))
  if i<blaze.size():
   var o=blaze[i]
   o.show()
   var dt=maxf(0.,age-fposmod(i*.617,1.)*.32)
   o.position=point+ray*(.44*r)+Vector3.UP*dt*7.
   o.pixel_size=(.11+.43*r)*(.79+.21*sin(i*8.))
   var hue=Color("ffffc4").lerp(Color("ff5f0f"),smoothstep(.0,.64,dt))
   hue=hue.lerp(Color("241f26"),smoothstep(.23+.22*fposmod(i*.76,1.),.85,dt))
   o.modulate=Color(hue,smoothstep(0.,.097,dt)*.97)

