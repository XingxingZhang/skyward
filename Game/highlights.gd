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
# Keep three clocks: elapsed for highlight cuts, world time for weather
# and effects, and unscaled active play time for the original recording.
const MAX_FRAMES=9000
const SPEEDS=[.5,1.,1.5,2.,4.]
var recording=[]
var events=[]
var flight_sound=Vector4(1.,-80.,1.,-80.)
var shot_tracks=[]
var recorded_types={}
var scrubbing=false
var record_time=0.
var interval=SAMPLE
var full=false
var original_view=false
var hud={}
var controls_time=0.
const CONTINUOUS=["clock","speed","thrust","stick_x","stick_y","pitch","bank","yaw","lift","slow",
 "time_scale","leaf_roll","roll_angle","spin_time","stunt_t","boost",
 "trigger_pull","missile_push","hat_tilt","thumb_reach"]
var speed_index=1
var shown={}
var replay_fx=[]
var original_shots={}
var original_vapor
var flare_pool=[]
var end_hold=0.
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
var copy_bay
var flying_art=[]
var fleet=[]
var actors={}
var blast
var bloom_audio
var fx_fired=false
var hot_end=Vector3.ZERO
var flight_visible=false
var parts=[]
var music
var cam
var glints=[]
var lines
var material
var smoke_tex

func init(s):
 sim=s
 # Independent channels let short cues overlap each other and the interface.
 for i in 2:
  var player=AudioStreamPlayer.new()
  player.max_polyphony=4
  add_child(player)
  shot_tracks.append({"player":player,"times":PackedFloat64Array(),"cursor":0})
 music=AudioStreamPlayer.new()
 bloom_audio=AudioStreamPlayer.new()
 bloom_audio.stream=preload("res://audio/burst.wav")
 bloom_audio.volume_db=-4.
 add_child(bloom_audio)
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
 actors.clear()
 fleet.clear()
 copy_bay=null
 flying_art.clear()
 recording.clear()
 events.clear()
 for track in shot_tracks:
  track.times.clear()
  track.cursor=0
 recorded_types.clear()
 replay_fx.clear()
 original_shots.clear()
 original_vapor=null
 flare_pool.clear()
 parts.clear()
 shown={}
 hud={}
 record_time=0.
 interval=SAMPLE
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

# Value-only data for the same flight HUD and cockpit instruments used live.
# Interpolate relative to the airframe so a cut never travels through it.
func readout():
 var p=sim
 var a=p.game
 var d=p.departure
 var state={
  "camera":p.camera.global_transform,
  "fov":p.camera.fov,"near":p.camera.near,"view":p.view,"look":p.look,
  "sound":p.sound,"fold":p.fold,"roll":p.roll,"stunt":p.stunt,"rest":p.rest.duplicate(),
  "notice_time":p.notice_time,"notice":p.notice,"braking":p.departing() and p.key(KEY_S)>0.,
  "departure":{"phase":d.phase,"height":d.height,"runway_left":d.runway_left},
  "bay":{"requested":p.bay.requested,"hold":p.bay.hold} if p.bay else null,
  "game":{"lock":a.lock,"heat":a.heat,"jam":a.jam,"warn":a.warn,
   "incoming":a.incoming,"shield":a.shield,"cooldown":a.cooldown,"practice":false},
  "shadow":p.world.sun.shadow_enabled
 }
 if p.mode==p.DOGFIGHT:state.dog=p.dog.readout()
 for field in CONTINUOUS:state[field]=p.get(field)
 return state

func snapshot():
 var p=sim
 var a=p.game
 var enemies={}
 var types={}
 for e in a.targets:
  if e.o.visible:
   enemies[e.i]=e.o.global_transform
   types[e.i]=e.model
   recorded_types[e.model]=true
 if p.mode==p.DOGFIGHT and p.dog.rival.visible:
  enemies[0]=p.dog.rival.global_transform
  types[0]=p.dog.model
  recorded_types[p.dog.model]=true
 var trails={}
 var releases={}
 var visuals={}
 for s in a.shots:
  var v=s.visual
  if s.age<=0 or (not v.visible and p.mode!=p.DOGFIGHT):continue
  var end=v.light.global_position if s.gun else v.global_position
  var from=v.beam.global_position*2.-end if s.gun else end+v.body.global_basis.z*4.2
  var id=s.o.get_instance_id()
  trails[id]=[from,end,s.hostile,s.gun]
  visuals[id]={"age":s.age,"position":s.o.position,"gun":s.gun,"hostile":s.hostile,
   "slot":0 if s.gun or s.hostile else sim.crew.find(v.source_art),
   "offset":v.pulse_start if s.gun else v.socket,"wake":PackedVector3Array(v.wake)}
  if p.mode==p.DOGFIGHT:
   visuals[id].origin=s.origin
   visuals[id].dir=s.dir
   if s.gun:trails[id]=[s.o.position-s.dir*23.,s.o.position,s.hostile,true]
  if not s.gun and (not s.hostile or p.mode==p.DOGFIGHT):
   releases[id]=[v.body.global_transform,s.age,sim.crew.find(v.source_art)]
 var moving=[]
 for part in parts:moving.append(part.transform)
 var gear=p.jet.get_node("Gear")
 return {"time":p.elapsed,"stamp":record_time,"world_time":p.world.clock,"plane":p.jet.global_transform,"moving":moving,
  "gear":gear.transform if gear.visible else null,"burn":p.jet.get_node("Burn").visible,
  "hud":readout(),"visuals":visuals,"vapor":p.vapor.snapshot(),"mix":p.flight_mix(p.view==2),"lightning":p.world.lightning,"hp":5 if p.departing() else a.hp,
  "axis":Basis.from_euler(Vector3(p.pitch,-p.yaw,0)),
  "wave":1 if p.mode==p.DOGFIGHT else 0 if p.departing() else a.wave,"count":a.count,"ammo":a.ammo,"boost":p.boost,
  "doors":p.bay.amount if p.bay else 0.,"releases":releases,"enemies":enemies,"types":types,"trails":trails,"shield":not p.departing() and a.shield>0.}

func save_moment(frame,title,points,kind,enemy=-1):
 var record={"name":title,"pts":points,"type":kind,"at":frame.time,"wave":frame.wave,
  "foe":enemy,"impact":sim.game.last_burst,"frames":recent.duplicate(),
  "model":sim.game.last_model,"shot":sim.game.last_shot,"axis":sim.game.last_axis,"seq":frame.count}
 if sim.mode==sim.DOGFIGHT:
  record.model=sim.dog.model
  record.foe=0
  if kind=="impact":
   var event=events.back()
   record.impact=event.point
   record.axis=event.axis
   record.seq=event.seq
   record["lost"]=frame.hud.dog.player.hp<=0
 candidates.append(record)
 if candidates.size()>LIMIT:
  var weakest=0
  for i in candidates.size()-1:
   if candidates[i].pts<candidates[weakest].pts:weakest=i
  candidates.remove_at(weakest)

func duration():
 return recording.back().stamp if not recording.is_empty() else 0.

func available():
 return recording.size()>1 and duration()>0. and (sim.dialog=="end" or sim.victory.summary)

func record_shot(kind):
 # Timestamp the cue itself, even if the shot disappears between snapshots.
 shot_tracks[kind].times.append(record_time)

func record_burst(point,orientation,seq):
 events.append({"stamp":record_time,"world_time":sim.world.clock,"point":point,"axis":orientation,"seq":seq})

func archive(sample,force):
 if not recording.is_empty():
  if sample.stamp<=duration():
   recording[-1]=sample
   return
  if not force and sample.stamp-duration()<interval-.0001:return
 # Thin exceptionally long sessions uniformly instead of dropping the opening.
 if recording.size()>=MAX_FRAMES:
  recording=recording.slice(0,recording.size(),2)
  interval*=2.
 recording.append(sample)

func capture(force=false):
 var p=sim
 if active or p.mode not in [2,p.DOGFIGHT] or p.victory.active:return
 if recording.is_empty():
  for child in p.jet.get_children():
   if child.name.begins_with("Swing") or child.name.begins_with("Charm"):parts.append(child)
 if not recording.is_empty():
  var prev=recording.back().hud
  force=force or p.missile_push>prev.missile_push or p.trigger_pull>prev.trigger_pull
  force=force or p.view!=prev.view or p.departure.phase!=prev.departure.phase or p.game.lock!=prev.game.lock
 if p.mode==p.DOGFIGHT:
  capture_dogfight(force)
  return
 if p.departing():
  if force or recording.is_empty() or record_time-duration()>=interval-.0001:
   archive(snapshot(),force)
  return
 var a=p.game
 var hit=a.count>last_count
 var move_name=""
 if p.roll and p.spin_time>.30 and p.spin_time<.81:move_name="凌空横滚"
 if p.stunt!="" and p.stunt_t>.36 and p.stunt_t<.66:move_name=p.stunt+"机动"
 var deflect=a.shield>0. and not last_shield
 var stunt_peak=move_name!="" and move_name!=last_action
 if not (force or hit or deflect or stunt_peak) and p.elapsed-last_sample<SAMPLE-.0001:
  if record_time-duration()>=interval-.0001:archive(snapshot(),false)
  return
 var sample=snapshot()
 archive(sample,force or hit or last_sample<0 or deflect or stunt_peak)
 last_sample=p.elapsed
 last_action=move_name
 last_shield=a.shield>0.
 remember(sample)
 if hit:
  var rapid=p.elapsed-last_event<2.7 and last_wave==a.wave
  var title="终局一击" if a.count==9 else "连击时刻" if rapid else "首度交锋" if a.count==1 else "空中交锋"
  var id=a.last_foe
  var value=(86 if rapid else 70)+absf(p.bank)*13.+(12 if p.roll else 0)
  if recent.back().time-recent.front().time>.32:
   for frame in recent:
    if frame.releases.has(a.last_shot):
     value+=38. if a.count==1 else 18.
     break
  save_moment(sample,title,200 if a.count==9 else value,"impact",id)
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

func remember(sample):
 recent.append(sample)
 while recent.size()>104 or recent.front().time<sample.time-2.15:recent.pop_front()
 for entry in candidates:
  if sample.time-entry.at<.80 and sample.time>entry.frames.back().time:entry.frames.append(sample)

func capture_dogfight(force):
 var d=sim.dog
 var prev=recent.back().hud.dog if not recent.is_empty() else null
 var hit=prev!=null and (d.player.hp!=prev.player.hp or d.foe.hp!=prev.foe.hp)
 var decoy=prev!=null and d.player.flares<prev.player.flares
 var launch=prev!=null and (d.player.missiles<prev.player.missiles or d.foe.missiles<prev.foe.missiles)
 var cut_view=prev!=null and (prev.cockpit!=sim.cockpit.visible or prev.external!=sim.jet.visible)
 force=force or hit or decoy or launch or cut_view
 if not force and sim.elapsed-last_sample<SAMPLE-.0001:return
 var frame=snapshot()
 archive(frame,force)
 remember(frame)
 last_sample=sim.elapsed
 var move_name=d.player.MOVES[d.player.move] if d.player.move and d.player.progress>=.5 else ""
 var pass_by=prev!=null and d.player.pos.distance_to(d.foe.pos)<600. and (prev.foe.pos-prev.player.pos).dot(prev.player.forward())>0. and (d.foe.pos-d.player.pos).dot(d.player.forward())<=0.
 if hit and d.outcome!="":
  save_moment(frame,"终局一击" if d.player.hp>0 else "最后交锋",240,"impact")
 elif hit and frame.time-last_event>.7:
  save_moment(frame,"精准命中" if d.foe.hp<prev.foe.hp else "遭遇攻击",107,"exchange")
  last_event=frame.time
 elif decoy:
  save_moment(frame,"释放干扰弹",98,"pass")
 elif pass_by:
  save_moment(frame,"迎面交错",117,"cross")
 elif move_name!="" and move_name!=last_action:
  save_moment(frame,move_name,101,"trick")
 elif launch and d.player.missiles<prev.player.missiles:
  save_moment(frame,"导弹出舱",85,"pass")
 elif frame.time-last_turn>4. and d.player.load_g>7. and not d.player.move:
  save_moment(frame,"大过载转弯",72,"pass")
  last_turn=frame.time
 last_action=move_name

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
 for clip in clips:
  if clip.type!="impact":continue
  for frame in clip.frames:
   if frame.wave==clip.wave and frame.enemies.has(clip.foe):
    clip["entry"]=frame.enemies[clip.foe].origin-frame.plane.origin
    break
  for frame in clip.frames:
   if frame.releases.has(clip.shot):
    clip["missile"]=true
    clip["bay_shot"]=sim.bay!=null
    break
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
 original_vapor=sim.Vapor.new()
 stage.add_child(original_vapor)
 lead=sim.jet.duplicate(0)
 stage.add_child(lead)
 lead.show()
 lead.get_node("Gear").hide()
 if sim.bay:
  copy_bay=sim.DisplayBay.new()
  copy_bay.bind_copy(lead)
 for slot in sim.crew.size():
  var prop=P.node(stage)
  prop.hide()
  var example=sim.crew[slot]
  var center=example.get_aabb().get_center()
  center.y=-.53
  var art=P.mesh(prop,example.mesh,null,-center)
  var hide_base=P.mat("ffffff")
  hide_base.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  hide_base.albedo_color=Color.TRANSPARENT
  art.set_surface_override_material(0,hide_base)
  art.cast_shadow=0
  flying_art.append(prop)
 # A complete replay can include waves absent from all selected clips.
 for type_id in recorded_types:
  var replica=sim.game.make_rival(type_id)
  stage.add_child(replica)
  replica.hide()
  actors[type_id]=replica
 fleet.resize(3)
 blast=sim.game.Burst.new().make(stage,smoke_tex)
 lines=ImmediateMesh.new()
 var strokes=P.mesh(stage,lines,material)
 strokes.cast_shadow=0
 strokes.extra_cull_margin=3500.
 glints=[]
 for i in 18:glints.append(sprite())


func start(whole=false):
 if active or (whole and not available()) or (not whole and clips.is_empty()):return false
 full=whole
 # Highlights always use the directed cut. Only full recordings follow the pilot.
 original_view=whole
 controls_time=0.
 sim.ui.taps.clear()
 if not is_instance_valid(stage):build_stage()
 backup={"cockpit_pose":sim.cockpit.global_transform,"shadow":sim.world.sun.shadow_enabled,
  "jet":sim.jet.visible,"cockpit":sim.cockpit.visible,"result":sim.dialog,
  "vapor":sim.vapor.visible,"victory":sim.victory.visible,"lights":sim.world.sun.light_energy,
  "sky":sim.world.env.ambient_light_energy,"clock":sim.world.clock,"lightning":sim.world.lightning}
 sim.dialog=""
 sim.drag=false
 sim.stick=Vector2.ZERO
 sim.jet.hide()
 sim.cockpit.hide()
 sim.vapor.hide()
 sim.game.hide()
 if sim.mode==sim.DOGFIGHT:
  sim.dog.hide()
  sim.dog.report.stop()
 sim.victory.hide()
 sim.victory.music.stream_paused=true
 sim.victory.radio.stream_paused=true
 sim.cue.stop()
 sim.game.boom.stop()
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
 if full:
  current={"type":"full","frames":recording}
  for i in shot_tracks.size():shot_tracks[i].player.stream=sim.shot_sounds[i]
  speed_index=1
  rate=SPEEDS[speed_index]
  frame_cursor=0
  blast.hide()
  audio()
  seek(0.)
 else:play(0)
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
 fx_fired=false
 blast.hide()
 bloom_audio.stop()
 if current.type=="impact":
  blast.locate(current.impact,current.axis,current.seq)
  blast.hide()
 if not sim.movie.busy and DisplayServer.get_name()!="headless":music.play(index*LENGTH)
 audio()
 show_frame()

func audio():
 music.volume_db=-3. if sim.sound else -80.
 music.stream_paused=paused
 bloom_audio.stream_paused=paused
 bloom_audio.volume_db=-4. if sim.sound else -80.
 for track in shot_tracks:
  track.player.stream_paused=paused
  if not sim.sound:track.player.stop()

func leave():
 if not active:return
 music.stop()
 bloom_audio.stop()
 for track in shot_tracks:track.player.stop()
 active=false
 paused=false
 full=false
 original_view=false
 hud={}
 sim.ui.taps.clear()
 scrubbing=false
 for fx in replay_fx:fx.hide()
 sim.departure.update_shadow()
 stage.hide()
 sim.camera.current=true
 sim.jet.visible=backup.jet
 sim.cockpit.global_transform=backup.cockpit_pose
 sim.cockpit.visible=backup.cockpit
 if backup.cockpit:sim.cockpit.update()
 sim.world.sun.shadow_enabled=backup.shadow
 sim.vapor.visible=backup.vapor
 sim.victory.visible=backup.victory
 sim.game.show()
 if sim.mode==sim.DOGFIGHT:
  sim.dog.show()
  sim.dog.effects.hide()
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

func seek(seconds):
 if not active or not full:return
 phase=clampf(seconds,0.,duration())
 end_hold=0.
 bloom_audio.stop()
 for track in shot_tracks:
  track.player.stop()
  track.cursor=track.times.bsearch(phase)
 # Jump in either direction without scanning all previous samples.
 var lo=0
 var hi=recording.size()-1
 while hi-lo>1:
  var mid=(lo+hi)>>1
  if recording[mid].stamp<=phase:lo=mid
  else:hi=mid
 frame_cursor=lo
 show_frame()

func change_speed(step):
 speed_index=posmod(speed_index+step,SPEEDS.size())
 rate=SPEEDS[speed_index]

func reveal_controls():
 if original_view and not sim.ui.hide_reel:controls_time=2.

func control(key):
 if key not in [KEY_H,KEY_C]:reveal_controls()
 match key:
  KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER:leave()
  KEY_P,KEY_SPACE:paused=not paused;audio()
  KEY_RIGHT,KEY_LEFT:
   var step=1 if key==KEY_RIGHT else -1
   if full:seek(phase+step*5.)
   else:play(index+step)
  KEY_HOME:if full:seek(0.)
  KEY_END:if full:seek(duration())
  KEY_UP,KEY_DOWN:if full:change_speed(1 if key==KEY_UP else -1)
  KEY_C:
   if not full:return
   original_view=not original_view
   controls_time=0.
   sim.ui.hide_reel=false
   sim.ui.taps.clear()
   show_frame()
   sim.ui.queue_redraw()
  KEY_H:
   sim.ui.hide_reel=not sim.ui.hide_reel
   reveal_controls()

func update(dt):
 controls_time=maxf(0.,controls_time-dt)
 if paused or scrubbing:return
 if full:
  var previous=phase
  phase=minf(duration(),phase+dt*rate)
  var audible=sim.sound and DisplayServer.get_name()!="headless"
  # Consume silent events too, so unmuting never replays a backlog.
  for track in shot_tracks:
   while track.cursor<track.times.size() and track.times[track.cursor]<=phase:
    if audible:track.player.play()
    track.cursor+=1
  if audible:
   for event in events:
    if previous<event.stamp and phase>=event.stamp:bloom_audio.play()
  if phase>=duration():
   end_hold+=dt
   if end_hold>=1.:
    leave()
    return
  show_frame()
  return
 phase+=dt
 if phase>=LENGTH-.000001:
  var carry=maxf(0.,phase-LENGTH)
  play(index+1)
  if not active:return
  phase=carry
 show_frame()

# Replay the same visual meshes as the live game without advancing game logic.
# Pool objects by recorded artwork, not by the total number of shots fired.
func restore_effects(a,b,u,sample):
 hud.selected=sim.selected
 original_vapor.update(hud,0.,sample.vapor)
 var used={}
 for id in sample.visuals:
  var info=sample.visuals[id]
  var key=Vector3i(int(info.gun),int(info.hostile),info.slot)
  var count=used.get(key,0)
  used[key]=count+1
  if not original_shots.has(key):original_shots[key]=[]
  var pool=original_shots[key]
  if count==pool.size():
   var fx=sim.Arcade.ShotVisual.new()
   stage.add_child(fx)
   fx.build({"jet":lead,"crew":sim.crew,"vapor":sim.vapor,"bay":sim.bay,"game":{"ammo":info.slot}},info,1)
   pool.append(fx)
  var visual=pool[count]
  visual.show()
  if info.gun:visual.pulse_start=info.offset
  else:
   visual.socket=info.offset
   visual.wake=Array(info.wake)
  var next=b.visuals.get(id,info)
  var data={"age":lerpf(info.age,next.age,u),"o":{"position":info.position.lerp(next.position,u)}}
  if info.has("origin"):
   data.origin=info.origin
   data.dir=info.dir.lerp(next.dir,u).normalized()
  visual.render_shot({"jet":lead,"pos":hud.pos,"camera":cam,"bay":sim.bay},data,0.)

func restore_flares(b,u,sample):
 var n=0
 if sample.hud.has("dog"):
  for id in sample.hud.dog.sparks:
   var start=sample.hud.dog.sparks[id]
   var v=start.lerp(b.hud.dog.sparks.get(id,start),u)
   if n==flare_pool.size():flare_pool.append(P.sphere(stage,sim.game.gold,Vector3.ZERO,.63))
   var ball=flare_pool[n]
   ball.position=Vector3(v.x,v.y,v.z)
   ball.scale=Vector3.ONE*v.w
   ball.show()
   n+=1
 for i in range(n,flare_pool.size()):flare_pool[i].hide()

func restore_view(a,b,u,sample):
 # Interpolate motion, keep discrete changes (view, lock, warnings) on their
 # recorded frames. Only the render copy is ever exposed to the UI.
 hud=sample.hud.duplicate()
 for field in CONTINUOUS:
  hud[field]=lerpf(a.hud[field],b.hud[field],u)
 if a.hud.roll!=b.hud.roll or b.hud.spin_time<a.hud.spin_time:
  hud.roll_angle=sample.hud.roll_angle
  hud.spin_time=sample.hud.spin_time
 if a.hud.stunt!=b.hud.stunt:hud.stunt_t=sample.hud.stunt_t
 hud.elapsed=lerpf(a.time,b.time,u)
 hud.pos=lead.global_position
 if sample.wave==0:
  hud.departure=sample.hud.departure.duplicate()
  for field in ["height","runway_left"]:
   hud.departure[field]=lerpf(a.hud.departure[field],b.hud.departure[field],u)
 hud.jet=lead
 hud.game=sample.hud.game.duplicate()
 hud.game.merge({"hp":sample.hp,"ammo":sample.ammo,"count":sample.count,"wave":sample.wave,"targets":[]})
 for id in sample.enemies:
  hud.game.targets.append({"model":sample.types[id],"o":fleet[id]})
 if hud.bay:
  hud.bay=hud.bay.duplicate()
  hud.bay.amount=sample.doors
 var pose=sample.hud.camera
 if u>0. and u<1.:
  var eye=a.plane.affine_inverse()*a.hud.camera
  if a.hud.view==b.hud.view:
   eye=eye.interpolate_with(b.plane.affine_inverse()*b.hud.camera,u)
   hud.fov=lerpf(a.hud.fov,b.hud.fov,u)
   hud.look=a.hud.look.lerp(b.hud.look,u)
  pose=lead.global_transform*eye
 cam.global_transform=pose
 cam.fov=hud.fov
 cam.near=hud.near
 sim.world.sun.shadow_enabled=hud.shadow
 lead.visible=hud.view not in [2,3]
 sim.cockpit.visible=hud.view==2
 if hud.has("dog"):
  hud.dog=sample.hud.dog.duplicate()
  lead.visible=hud.dog.external
  sim.cockpit.visible=hud.dog.cockpit
  for key in ["player","foe"]:
   var jet=hud.dog[key].readout()
   jet.pos=a.hud.dog[key].pos.lerp(b.hud.dog[key].pos,u)
   jet.yaw=lerp_angle(a.hud.dog[key].yaw,b.hud.dog[key].yaw,u)
   jet.pitch=lerpf(a.hud.dog[key].pitch,b.hud.dog[key].pitch,u)
   hud.dog[key]=jet
 if sim.cockpit.visible:
  sim.cockpit.update(hud)
 restore_effects(a,b,u,sample)

func show_frame():
 var frames=current.frames
 var clock_key="stamp" if full else "time"
 if full:timecode=phase
 else:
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
 while frame_cursor<frames.size()-2 and frames[frame_cursor+1][clock_key]<=timecode:frame_cursor+=1
 var a=frames[frame_cursor]
 var b=frames[frame_cursor+1]
 var u=clampf((timecode-a[clock_key])/maxf(.00001,b[clock_key]-a[clock_key]),0.,1.)
 var sample=a if u<.999999 else b
 shown=sample
 var gear=lead.get_node("Gear")
 gear.visible=full and sample.gear!=null
 if gear.visible:
  gear.transform=a.gear.interpolate_with(b.gear,u) if a.gear!=null and b.gear!=null else sample.gear
 lead.get_node("Burn").visible=not full or sample.burn
 lead.global_transform=sample.plane if u==0. or u==1. else a.plane.interpolate_with(b.plane,u)
 var axis=a.axis.slerp(b.axis,u).orthonormalized()
 var p=lead.position
 for j in parts.size():
  var item=lead.get_node(str(parts[j].name))
  item.transform=a.moving[j].interpolate_with(b.moving[j],u)
 for i in sim.crew.size():lead.get_node(str(sim.crew[i].name)).visible=not copy_bay and i<sample.ammo
 if copy_bay:copy_bay.set_pose(lerpf(a.doors,b.doors,u),sample.ammo)
 for model in flying_art:model.hide()
 # Use the recorded identities and poses for the whole clip, even across wave changes.
 for o in actors.values():o.hide()
 for j in fleet.size():
  fleet[j]=null
  if not sample.enemies.has(j):continue
  var o=actors[sample.types[j]]
  fleet[j]=o
  o.show()
  o.global_transform=sample.enemies[j]
  if u>0. and u<1. and a.enemies.has(j) and b.enemies.has(j) and a.wave==b.wave:
   o.global_transform=a.enemies[j].interpolate_with(b.enemies[j],u)
  elif current.type=="impact" and j==current.foe and a.wave==current.wave and is_equal_approx(b.time,current.at):
   o.position=a.enemies[j].origin.lerp(current.impact,u)
 var flame=.78+sample.boost*.9+.053*sin(timecode*31.)
 if original_view:
  var h=sample.hud
  flame=(.28+h.thrust*.58+sample.boost*.91+h.slow*.41)*(.98+.035*sin(sample.time*48))
 for n in lead.get_node("Burn").get_children():n.scale.z=flame
 sim.world.clock=lerpf(a.world_time,b.world_time,u)
 if full:flight_sound=a.mix.lerp(b.mix,u)
 sim.world.lightning=lerpf(a.lightning,b.lightning,u)
 sim.world.update_world(0.,p,-1)
 if full:sim.departure.strip.set_shader_parameter("plane_pos",p-sim.departure.position if sample.wave==0 else Vector3(0,12000,0))
 for pool in original_shots.values():
  for visual in pool:visual.hide()
 original_vapor.hide()
 restore_flares(b,u,sample)
 if original_view:
  restore_view(a,b,u,sample)
 else:
  hud={}
  lead.visible=not (current.get("lost",false) and phase>=PEAK)
  sim.cockpit.hide()
  sim.world.sun.shadow_enabled=false
  cam.near=.23
  if full:follow_shot(axis,p)
  else:camera_shot(axis,p)
 if sim.mode==sim.DOGFIGHT:
  sim.dog.effects.trace(sim,frames,frame_cursor,lerpf(a.time,b.time,u),lead,fleet[0],cam.position,lead.visible)
 lines.clear_surfaces()
 for o in glints:o.hide()
 lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 # The camera can coincide with the jet origin. Avoid a zero-length normal.
 lines.surface_set_color(Color.TRANSPARENT)
 for offset in [Vector3.ZERO,axis.x,axis.y]:lines.surface_add_vertex(p+offset)
 flight_visible=false
 var n=0
 var models_used=0
 for id in a.trails:
  if original_view:break
  if current.type=="impact" and id==current.shot and phase>=PEAK:continue
  var x=a.trails[id]
  var y=b.trails.get(id,x)
  var tail=x[0].lerp(y[0],u)
  var end=x[1].lerp(y[1],u)
  var hero=current.type=="impact" and id==current.shot and phase<PEAK
  if hero and is_equal_approx(b.time,current.at):
   end=x[1].lerp(current.impact,u)
   if x[3]:tail=tail.lerp(end+(x[0]-x[1]),u)
  var size_factor=cam.position.distance_to(end)*.0017
  if a.releases.has(id):
   var src=a.releases[id]
   var dst=b.releases.get(id,src)
   var base=src[0].interpolate_with(dst[0],u)
   var model=flying_art[models_used%flying_art.size()]
   models_used+=1
   var prop=model.get_child(0)
   var art=sim.crew[src[2]]
   prop.mesh=art.mesh
   var center=art.get_aabb().get_center()
   center.y=-.53
   prop.position=-center
   base.origin=end
   model.global_transform=base
   model.show()
   if hero:
    hot_end=end
    flight_visible=true
   if lerpf(src[1],dst[1],u)<(.16 if sim.bay else .025):
    n+=1
    continue
   var aft=base.basis.z
   tail=end+aft*4.9
   end+=aft*1.79
   if hero:draw_wake(id,end,frames)
  var color=Color("ff6043" if x[2] else "fff3af" if x[3] else "ffa535")
  var radius=clampf(size_factor,.13,1.78)
  streak(end,tail,color,radius)
  if n<glints.size():
   glints[n].show()
   glints[n].position=end
   glints[n].modulate=color
   glints[n].pixel_size=radius*.22
   n+=1
 if not full:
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
 if current.type=="impact" and phase>=PEAK:
  if current.get("missile",false) and phase<PEAK+.84:
   draw_wake(current.shot,current.impact,frames)
  if not fx_fired:
   fx_fired=true
   if not sim.movie.busy and sim.sound and DisplayServer.get_name()!="headless":bloom_audio.play()
  blast.seek(.028+(phase-PEAK)*.83,cam)
 else:blast.hide()
 if not original_view and (full or current.type=="pass") and sample.shield:
  var halo=glints.back()
  halo.show()
  halo.position=p
  halo.pixel_size=.46
  halo.modulate=Color(.16,.85,.99,.36)
 lines.surface_end()
 if full:
  flash=0.
  cut=0.
  show_bursts()
  return
 flash=exp(-pow((phase-PEAK)/.087,2.))*(.115 if current.type=="impact" else .11)
 cut=1.-smoothstep(0.,.17,phase)*smoothstep(0.,.29,LENGTH-phase)

func follow_shot(axis,p):
 var floor_level=maxf(sim.world.floor_y(p),sim.departure.floor_at(p))
 var rise=5.4+3.*smoothstep(0.,38.,p.y-floor_level)
 cam.position=p+axis.z*34.+axis.y*rise
 cam.position.y=maxf(cam.position.y,maxf(sim.world.floor_y(cam.position),sim.departure.floor_at(cam.position))+2.)
 cam.look_at(p+axis.y*2.8,axis.y)
 cam.fov=59.

func show_bursts():
 # The same deterministic effect can be sampled again after scrubbing backward.
 var used=0
 for event in events:
  var age=sim.world.clock-event.world_time
  if age<0. or age>=sim.game.Burst.END:continue
  if used>=replay_fx.size():replay_fx.append(sim.game.Burst.new().make(stage,smoke_tex))
  var fx=replay_fx[used]
  if fx.get_meta("seq",-1)!=event.seq:
   fx.locate(event.point,event.axis,event.seq)
   fx.set_meta("seq",event.seq)
  fx.seek(age+end_hold,cam)
  used+=1
 for i in range(used,replay_fx.size()):replay_fx[i].hide()

# Stitch sampled visual positions into one continuous, tapering ribbon.
# This geometry is produced only in the replay scene.
func draw_wake(id,end,frames):
 var prev=end
 var age=0.
 var fade=1.-smoothstep(PEAK,PEAK+.84,phase)
 var after=maxf(0.,phase-PEAK)
 var previous_width=clampf(cam.position.distance_to(end)*.002,.12,1.92)
 var previous_fade=fade
 var last_normal=Vector3.ZERO
 var valid=false
 for j in range(frame_cursor,maxi(-1,frame_cursor-45),-1):
  var f=frames[j]
  if not f.releases.has(id):
   if not valid:continue
   break
  valid=true
  var v=f.releases[id]
  if v[1]<(.14 if sim.bay else .02):break
  age=minf(timecode,current.at)-f.time
  var q=v[0].origin+v[0].basis.z*2.65
  q.y+=age*age*3.7+after*7.
  if q.distance_to(prev)<.08:continue
  var opacity=(1.-smoothstep(.015,.49,age))*fade
  var width=clampf(cam.position.distance_to(q)*.0023,.15,1.89)*(1.+age*1.6+after*2.35)
  var normal=(prev-q).cross(cam.position-q).normalized()
  if last_normal.is_zero_approx():last_normal=normal
  if normal.dot(last_normal)<0:normal=-normal
  for layer in 3:
   var radius=[2.2,1.,.34][layer]
   var col=[Color(.68,.75,.84,.085),Color(.93,.96,1.,.28),Color(1.,.69,.27,.72)][layer]
   if layer==2:col.a*=1.-smoothstep(.0,.19,age+after)
   for corner in [0,1,2,1,3,2]:
    var at_front=corner<2
    var point=prev if at_front else q
    var arm=last_normal*previous_width if at_front else normal*width
    var alpha=previous_fade if at_front else opacity
    lines.surface_set_color(Color(col,col.a*alpha))
    lines.surface_add_vertex(point+arm*radius*(1. if corner%2==0 else -1.))
  prev=q
  previous_fade=opacity
  previous_width=width
  last_normal=normal
  if opacity<=0.:break

func sample_wave_id():return current.frames[frame_cursor].wave

func camera_shot(axis,p):
 var u=phase/LENGTH
 var side=-1. if index%2==0 else 1.
 var eye
 var aim=p
 var tilt=0.
 var hit=current.type in ["impact","exchange"]
 if current.type=="cross":
  # Keep a fixed side of the flight path while the fighters exchange places.
  var opponent=actors[current.model]
  var gap=opponent.position-p
  var arm=clampf(gap.length()*1.12,88.,240.)
  aim=p+gap.limit_length(145.)*.5
  eye=aim+axis.x*side*arm+axis.y*arm*.43+axis.z*(48.-phase*13.)
  cam.fov=52.
  shot_name="交错慢放"
 elif hit:
  # Keep the leading jet on one third and its opponent on the other.
  # The bisector keeps both in frame through the entire release and burst.
  var target=current.impact
  var foe=actors.get(current.model)
  if (phase<PEAK or current.type=="exchange" or current.get("lost",false)) and foe and foe.visible and sample_wave_id()==current.wave:
   target=foe.position
  elif phase<PEAK and current.has("entry"):
   target=p+current.entry
  var gap=target-p
  var d=maxf(1.,gap.length())
  var dir=gap/d if gap.length()>1. else -axis.z
  var lateral=dir.cross(Vector3.UP).normalized()
  if lateral.length_squared()<.01:lateral=axis.x
  var top=lateral.cross(dir).normalized()
  var k=smoothstep(.48,3.67,phase)
  var bay=current.get("bay_shot",false)
  var during=smoothstep(.87,2.51,phase)
  var back=lerpf(46.,clampf(d*.34,100.,125. if current.get("lost",false) else 280.),k*k)
  var slant=lerpf(-.26 if bay else .19,.135,during)
  var off=(lateral*(side*.77)+top*slant).normalized()
  var arm=back*lerpf(.76,.92,k)
  eye=p-dir*back+off*arm
  eye.y=maxf(eye.y,sim.world.floor_y(eye)+7.)
  var a=(p-eye).normalized()
  var b=(target-eye).normalized()
  var framing=(a+b).normalized()
  var half=acos(clampf(a.dot(framing),-1.,1.))
  var aspect=maxf(1.,cam.get_viewport().get_visible_rect().size.aspect())
  var lens=rad_to_deg(2.*atan(tan(half)/(.555*aspect)))
  var punch=exp(-pow((phase-PEAK-.079)/.105,2.))
  cam.fov=clampf(lens,33.,68.)+punch*2.1
  aim=eye+framing*back
  tilt=side*(lerpf(.092,-.087,k)+.013*punch*sin(phase*66.))
  shot_name="双机同框" if phase<PEAK or current.type=="exchange" else "命中慢放"
  if phase>3.72 and not current.get("lost",false):
   var exit_k=smoothstep(3.72,4.52,phase)
   var portrait=p+axis.z.rotated(Vector3.UP,side*.94)*44.+Vector3.UP*8.
   eye=eye.lerp(portrait,exit_k)
   aim=eye+framing.slerp((p-eye).normalized(),exit_k)*back
   cam.fov=lerpf(cam.fov,45.,exit_k)
   tilt+=side*.14*exit_k
 else:
  shot_name="环绕"
  var arc=side*(2.46-1.97*u)
  eye=p+axis.z.rotated(Vector3.UP,arc)*(42.+4.8*cos(u*TAU))+Vector3.UP*(5.+6.*sin(u*PI))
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
