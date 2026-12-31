extends Node3D
const ShotVisual=preload("res://shot_visual.gd")
const P=preload("res://parts.gd")
var sim
var targets=[]
var shots=[]
var effects=[]
var practice=false
var wave=0
var hp=5
var ammo=4
var heat=0.
var jam=false
var lock=-1
var pulse=0.
var delay=0.
var refill=0.
var shield=0.
var cooldown=0.
var warn=0.
var incoming=0.
var alarm=0.
var next=0.
var count=0
var timer=0.
var tint
var gold
var red
var tracer
const Burst=preload("res://airburst.gd")
var rivals=[]
var roster={}
var warmed_duels={}
var hits=[]
var last_foe=-1
var last_model=-1
var last_shot=0
var last_axis=Basis.IDENTITY
var boom
var burst_pool=[]
var fx_slot=0
var gems=[]
var id_counter=0
var bank_time=0.
var last_burst=Vector3.ZERO
var pending=null

# Fixed casts make a rematch consistent, while each new wave changes the lead.
static func lineup(player,round_index):
 var casts=[
  [6,3,5,4,7], [3,5,6,7,4], [5,4,3,6,7],
  [0,1,7,2], [2,7,0,1], [1,2,7,0], [0,7,1,2],
  [3,0,6,1,4,2,5], [7,6,0,3,1,5,2,4]
 ]
 var pool=casts[player]
 var ids=[]
 for j in 3:ids.append(pool[posmod((round_index-1)*2+j,pool.size())])
 return ids

func make_rival(id):
 var jet=sim.victory.escort_assets[id].instantiate()
 sim.FactoryGray.apply(jet,id)
 for part in jet.get_children():
  if part.name=="Gear" or part.name.begins_with("Charm"):part.hide()
 # Retain the original surface textures, camouflage, silhouettes and canopy.
 jet.scale=Vector3.ONE*1.63
 jet.set_meta("model",id)
 var burn=jet.get_node("Burn")
 var box=burn.get_aabb()
 for side in ([0] if id==6 else [-1,1]):
  var light=Sprite3D.new()
  light.texture=sim.vapor.smoke_tex
  light.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  light.modulate=Color(1.,.55,.17,.88)
  light.shaded=false
  light.pixel_size=.043
  light.cast_shadow=0
  burn.add_child(light)
  light.position=box.get_center()+Vector3(side*(box.size.x*.5-.45),0,.23)
 return jet

# Prepare hidden actors while loading the sortie. Only spawn() starts combat.
func prepare_duel():
 if burst_pool.is_empty():
  for i in 3:burst_pool.append(Burst.new().make(self,sim.vapor.smoke_tex))
 var planes=[]
 for round_index in range(1,4):
  for id in lineup(sim.selected,round_index):
   if not roster.has(id):
    var o=make_rival(id)
    o.hide()
    add_child(o)
    roster[id]=o
   if not roster[id] in planes:planes.append(roster[id])
 if not sim.runway_start or DisplayServer.get_name()=="headless":return
 var key=Vector3i(sim.selected,sim.region,sim.quality)
 if warmed_duels.has(key):return
 warmed_duels[key]=true
 warm_rivals(planes)
 if sim.quality>0 and not RenderingServer.frame_pre_draw.is_connected(warm_flight):
  RenderingServer.frame_pre_draw.connect(warm_flight,CONNECT_ONE_SHOT)

# The first stationary frame also needs the flight shaders without runway
# shadows. Restore the sun before taxiing; do not change the recorded HUD.
func warm_flight():
 if sim.departure.phase!=sim.Departure.Phase.ROLL or not sim.world.sun.shadow_enabled:return
 sim.world.sun.shadow_enabled=false
 RenderingServer.frame_post_draw.connect(restore_shadows,CONNECT_ONE_SHOT)

func restore_shadows():
 if sim.departure.phase==sim.Departure.Phase.ROLL:sim.world.sun.shadow_enabled=true

# Hidden nodes don't upload their geometry on the compatibility renderer.
# Draw shared meshes once offscreen, without touching the runway or replay.
func warm_rivals(planes):
 var preview=SubViewport.new()
 preview.size=Vector2i(96,96)
 preview.msaa_3d=get_viewport().msaa_3d
 preview.scaling_3d_scale=get_viewport().scaling_3d_scale
 preview.world_3d=World3D.new()
 preview.world_3d.environment=sim.world.env
 preview.render_target_update_mode=SubViewport.UPDATE_ONCE
 add_child(preview)
 var sun=DirectionalLight3D.new()
 preview.add_child(sun)
 var camera=Camera3D.new()
 preview.add_child(camera)
 camera.fov=62.
 camera.position.z=60.
 for plane in planes:
  var copy=plane.duplicate(0)
  preview.add_child(copy)
  copy.show()
 RenderingServer.frame_post_draw.connect(preview.queue_free,CONNECT_ONE_SHOT)

func cast_wave():
 for rival in rivals:rival.hide()
 rivals=[]
 for id in lineup(sim.selected,wave):rivals.append(roster[id])

func init(s):
 sim=s
 boom=AudioStreamPlayer.new()
 boom.stream=preload("res://audio/burst.wav")
 boom.volume_db=-5.
 add_child(boom)
 tint=P.mat("3bdccd",.23,.26,.75)
 gold=P.mat("ffb234",.07,.4,.85)
 red=P.mat("f12d46",.31,.38,.35)
 for i in 3:
  var gem=P.node(self)
  var hoop=TorusMesh.new()
  hoop.outer_radius=23
  hoop.inner_radius=21
  hoop.rings=36
  P.mesh(gem,hoop,tint if i!=2 else gold).rotation.x=PI*.5
  for signum in [-1,1]:
   P.cyl(gem,gold if i==2 else tint,Vector3.UP*signum*8.,11.,16.,.01,5).rotation.z=0 if signum==1 else PI
  gems.append(gem)
 clear()

func clear():
 pending=null
 if sim.bay:sim.bay.reset(sim.crew.size())
 for o in rivals+gems:o.hide()
 for s in shots+effects:s.o.queue_free()
 targets.clear()
 shots.clear()
 effects.clear()
 lock=-1
 hits.clear()
 for fx in burst_pool:fx.hide()
 if boom.playing:boom.stop()

func reset():
 clear()
 practice=sim.mode==0
 hp=5
 wave=0
 ammo=sim.crew.size()
 heat=0.
 jam=false
 pulse=0.
 delay=0.
 refill=0.
 shield=0.
 cooldown=0.
 warn=0.
 incoming=0.
 next=4.
 count=0
 timer=0.
 alarm=0.
 bank_time=sim.yaw
 if sim.mode==2:spawn()

func spawn():
 wave+=1
 timer=0.
 next=3.6-(wave-1)*.8
 if not practice:cast_wave()
 targets=[]
 for i in 3:
  var o=gems[i] if practice else rivals[i]
  o.visible=true
  targets.append({"o":o,"lane":[0,-1,1][i],"life":4,"i":i,"model":-1 if practice else o.get_meta("model")})
 move_objects()

func move_objects():
 var p=sim
 for e in targets:
  var lane=e.lane
  var a=timer*(.5+.06*wave)+lane*1.75
  var side=lane*152 if practice else lane*(206+54*cos(a))+86*sin(a)
  var h=lane*39+13*sin(timer+lane) if practice else lane*62+42*sin(a*1.8)
  var z=-480.-absf(lane)*65 if practice else -455.-absf(lane)*192-115*sin(a*1.45)
  var local=Vector3(side,h,z)
  e.o.position=p.pos+Basis.from_euler(Vector3(p.pitch*(.74 if practice else .24),-bank_time,0))*local
  e.o.position.y=maxf(e.o.position.y,p.world.floor_y(e.o.position)+70)
  if practice:
   e.o.look_at(p.pos)
   e.o.rotate_y(.42*sin(timer*2))
  else:e.o.rotation=Vector3(.1*sin(a),-bank_time-.28*cos(a),.58*cos(a)+p.bank*.27)

func key(k):
 if sim.state!="flying" or sim.mode==1 or sim.stunt or sim.dialog!="" or sim.reel.active or sim.victory.active or sim.departing():return
 if k==KEY_J:
  sim.select_target()
  if practice and targets.is_empty():spawn()
  lock=lock+1 if lock<targets.size()-1 else -1
  if practice and lock<0:
   for e in targets:e.o.hide()
   targets=[]
  sim.beep(470,.17,930)
 if k==KEY_F and cooldown<=0 and not practice:
  shield=2.65
  cooldown=6.5
  sim.beep(290,.28,960)
 var gun=k==KEY_G
 if gun:
  if pulse>0. or jam:return
  pulse=.105
  heat=minf(1,heat+.078)
  if heat>=1:jam=true
 elif k==KEY_K or k==KEY_L:
  if delay>0:return
  if ammo<=0:sim.show_note("练习弹补充中" if practice else "导弹已用完 · G 机炮",1.);return
  if sim.bay:
   if pending!=null:return
   pending=targets[lock] if k!=KEY_L and lock>=0 and lock<targets.size() else {}
   delay=.32
   sim.bay.requested=true
   if sim.bay.amount==0.:sim.beep(265.,.17,460.)
   return
 else:return
 emit_item(gun,targets[lock].o if lock>=0 and lock<targets.size() and k!=KEY_L else null)

func emit_item(gun,chosen):
 if not gun:
  ammo-=1
  if practice and ammo==0:refill=5.
  if not sim.bay:delay=.32
  sim.update_pods()
 var side=1 if id_counter%2==0 else -1
 id_counter+=1
 var offset=sim.jet.basis*Vector3(side*3.6,-.5,-5.)
 var o=P.node(self,sim.pos+offset)
 shots.append({"o":o,"target":chosen,"offset":offset,"age":0.,"gun":gun,"dir":-sim.jet.basis.z,"hostile":false})
 add_art(shots.back(),side)
 sim.player_shot(gun)

func add_art(s,side):
 var art=ShotVisual.new()
 s.o.add_child(art)
 s["visual"]=art
 art.build(sim,s,side)
 art.render_shot(sim,s,0.)

func pop(e,shot_id=0):
 var o=e.o
 o.hide()
 var idx=targets.find(e)
 if lock==idx:lock=-1
 elif lock>idx:lock-=1
 targets.erase(e)
 count+=1
 last_burst=o.position
 sim.show_note("收集水晶  +1" if practice else "击落  "+sim.names[e.model],1.)
 if practice:
  sim.beep(550,.31,1250)
  for i in 14:
   effects.append({"o":P.sphere(self,gold if i%2==0 else red,o.position,3.6),"age":0.,"v":Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*69.})
 else:
  last_foe=e.i
  last_model=e.model
  last_shot=shot_id
  last_axis=o.basis.orthonormalized()
  var fx=burst_pool[fx_slot]
  fx_slot=(fx_slot+1)%burst_pool.size()
  hits.erase(fx)
  sim.reel.record_burst(last_burst,last_axis,count)
  fx.locate(last_burst,last_axis,count)
  hits.append(fx)
  fx.seek(0.,sim.camera)
  if sim.sound and DisplayServer.get_name()!="headless":boom.play()
 if not practice and targets.is_empty():
  warn=0.
  incoming=0.
  next=1.6

func tick(dt):
 for fx in hits.duplicate():
  fx.seek(fx.time+dt,sim.camera)
  if not fx.visible:hits.erase(fx)
 timer+=dt
 bank_time=lerpf(bank_time,sim.yaw,1.-exp(-dt*.64))
 move_objects()
 pulse=maxf(0,pulse-dt)
 cooldown=maxf(0,cooldown-dt)
 shield=maxf(0,shield-dt)
 delay=maxf(0,delay-dt)
 if sim.key(KEY_G)==0. or jam:heat=maxf(0,heat-dt*.45)
 if heat<.15:jam=false
 if sim.key(KEY_G)>0.:key(KEY_G)
 if refill>0.:
  refill-=dt
  if refill<=0:ammo=sim.crew.size();sim.update_pods();sim.show_note("练习弹已补满")
 if sim.bay:
  sim.bay.step(dt,ammo)
  if pending!=null and sim.bay.amount>=1.:
   var item=pending
   pending=null
   sim.bay.requested=false
   sim.bay.hold=sim.bay.HOLD
   if item.is_empty():emit_item(false,null)
   elif item in targets:emit_item(false,item.o)
   else:sim.show_note("目标已消失",.8)
 if not practice:
  next-=dt
  if targets.is_empty():
   if next<=0:
    if wave==3:return
    spawn()
  elif next<0 and warn<=0 and incoming<=0:
   warn=2.15
   alarm=0.
  if warn>0:
   warn-=dt
   alarm-=dt
   if alarm<=0:
    alarm=.29
    sim.beep(1070,.2,730)
   if warn<=0 and not targets.is_empty():
    incoming=1.32
    var start=targets[0].o.position
    shots.append({"o":P.node(self,start),"age":0.,"offset":start-sim.pos,"hostile":true,"target":null,"gun":false})
    add_art(shots.back(),1)
  elif incoming>0:
   incoming-=dt
   if incoming<=0:
    next=3.5-wave*.31
    if shield<=0:hp-=1;sim.show_note("机体受损")
    else:sim.show_note("护盾抵挡")
    if hp<=0:sim.finish("机体损毁");return
 for s in shots.duplicate():
  s.age+=dt
  var o=s.o
  var done=false
  var before=o.position
  if s.hostile:
   var u=minf(1,s.age/1.32)
   o.position=sim.pos+s.offset*(1-u)+Vector3.UP*sin(PI*u)*64
   done=u>=1 or incoming<=0
  elif s.target:
   if not s.target.visible:done=true
   else:
    var u=minf(1,s.age/(.24 if s.gun else .81))
    o.position=(sim.pos+s.offset).lerp(s.target.position,u)
    if not s.gun:o.position.y-=sin(u*PI)*21
    done=u>=1
  else:
   o.position+=s.dir*(sim.speed+(1950 if s.gun else 900))*dt
   done=s.age>(.64 if s.gun else 1.6)
  if not s.hostile and before.distance_squared_to(o.position)>.000001:
   for e in targets:
    if e.o==s.target and done or not s.target and Geometry3D.get_closest_point_to_segment(e.o.position,before,o.position).distance_to(e.o.position)<61:
     e.life-=1 if s.gun else 4
     if e.life<=0:pop(e,s.o.get_instance_id())
     done=true
     break
  if done:o.queue_free();shots.erase(s)
  else:s.visual.render_shot(sim,s,dt)
 for e in effects.duplicate():
  e.age+=dt
  e.o.position+=e.v*dt
  e.o.scale=Vector3.ONE*maxf(.01,1-e.age*1.27)
  if e.age>.8:e.o.queue_free();effects.erase(e)

