extends Node3D
const Jet=preload("res://dogfight_jet.gd")
const P=preload("res://parts.gd")
const LOCK=preload("res://pursuit.gd").LOCK
const BULLET=1160.
const RANGE=3200.
const CONE=.971
const LEVELS=["新手","中级","高手"]
const Pursuit=preload("res://pursuit.gd")
const Coach=preload("res://dogfight_coach.gd")
const Pilot=preload("res://dogfight_ai.gd")
var level=0
var assist=true
var tail
var threat
var coach
var ai
var focus=0.
var signal_player
var missile_tone
var gun_time=0.
var effects
var sim
var player
var foe
var rival
var model=6
var tactic=""
var evasion=0.
var gun_burst=0.
var incoming=null
var alarm=0.
var mouse=Vector2.ZERO
var firing=false
var held_side=0.
var tracking=0.
var track_basis=Basis.IDENTITY
var horizon=0.
var zoom=1.
var outcome=""
var ending=0.
var burst
var report
var result_detail=""

func setup(p):
 sim=p
 effects=preload("res://dogfight_effects.gd").new()
 sim.add_child(effects)
 load_preferences(p.opt)
 signal_player=AudioStreamPlayer.new()
 add_child(signal_player)
 missile_tone=preload("res://missile_tone.gd").new()
 add_child(missile_tone)
 report=AudioStreamPlayer3D.new()
 report.stream=p.shot_sounds[1]
 report.unit_size=230.
 add_child(report)

func load_preferences(options):
 level=clampi(options.get_value("dogfight","level",0),0,2)
 assist=options.get_value("dogfight","assist",true)

func save_preferences(options):
 options.set_value("dogfight","level",level)
 options.set_value("dogfight","assist",assist)

func start():
 clear()
 model=0 if sim.selected==6 else 6
 rival=sim.game.make_rival(model)
 add_child(rival)
 player=Jet.new(Vector3(0,3100,5350),0.)
 player.missiles=sim.crew.size()
 foe=Jet.new(player.pos+Vector3(115,42,-4250),PI)
 tail=Pursuit.new()
 threat=Pursuit.new()
 coach=Coach.new()
 ai=Pilot.new()
 ai.spawn(level,foe,player.pos)
 focus=0.
 gun_time=0.
 if not burst:burst=sim.game.Burst.new().make(self,sim.vapor.smoke_tex)
 tactic="迎头接敌"
 evasion=0.
 gun_burst=0.
 alarm=0.
 held_side=0.
 tracking=0.
 horizon=0.
 zoom=1.
 ending=0.
 outcome=""
 result_detail=""
 sim.thrust=.59
 sync_models()
 capture(true)

func clear():
 if rival:
  rival.hide()
  rival.queue_free()
  rival=null
 if burst:burst.hide()
 effects.hide()
 incoming=null
 if report:report.stop()
 if signal_player:signal_player.stop()
 capture(false)

func capture(active):
 if not active:missile_tone.silence()
 mouse=Vector2.ZERO
 firing=false
 if DisplayServer.get_name()!="headless" and not sim.pc.testing:
  Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE

func floor_at(pos):
 return maxf(sim.world.floor_y(pos),sim.departure.floor_at(pos))

func clearance(jet):
 return jet.pos.y-floor_at(jet.pos)

func sync_models():
 sim.pos=player.pos
 sim.yaw=player.yaw
 sim.pitch=player.pitch
 sim.speed=player.speed
 sim.bank=player.bank
 sim.turn=player.turn
 sim.game.hp=player.hp
 sim.game.ammo=player.missiles
 # Preserve a readable silhouette without changing either collision sweep.
 var size_factor=1.+.90*smoothstep(95.,530.,foe.pos.distance_to(player.pos))
 rival.transform=Transform3D(foe.basis().scaled(Vector3.ONE*size_factor),foe.pos)

func start_move(id,direction=0.):
 if player.move:
  player.cancel()
  sim.show_note("手动接管",.7)
  return
 var axis=sim.key(KEY_D)-sim.key(KEY_A)
 held_side=signf(axis)
 if direction==0.:
  direction=held_side if held_side else (1. if (foe.pos-player.pos).dot(player.basis().x)>=0 else -1.)
 var message=player.begin(id,direction,clearance(player))
 mouse=Vector2.ZERO
 if message!="":sim.show_note(message.replace("Shift","左摇杆") if sim.pc.active else message)
 else:sim.beep(490,.1,840)

func handle_key(k):
 if outcome!="":return
 match k:
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:start_move(k-KEY_1+1)
  KEY_R,KEY_J,KEY_TAB:
   sim.select_target()
   player.armed=not player.armed
   player.lock_time=0.
   sim.show_note("自动锁定开启" if player.armed else "已解除锁定",.8)
  KEY_K:request_missile()
  KEY_G:shoot(player,true)
  KEY_F,KEY_X:flare(player)
  KEY_V:sim.set_view(sim.view+1)

func handle_mouse(e):
 if outcome!="":return
 if e is InputEventMouseMotion:
  if sim.key(KEY_C):
   if sim.view==5:
    sim.around-=e.relative.x*.007
    sim.orbit_height=clampf(sim.orbit_height+.005*e.relative.y,-1.5,1.5)
   else:sim.look=(sim.look+e.relative*.004).clamp(Vector2(-2.6,-1.),Vector2(2.6,1.))
  else:mouse=(mouse+Vector2(e.relative.x,-e.relative.y)*.008).limit_length()
 elif e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT:
   firing=e.pressed
   if firing:shoot(player,true)
  if e.pressed:
   match e.button_index:
    MOUSE_BUTTON_RIGHT:request_missile()
    MOUSE_BUTTON_WHEEL_UP:zoom=maxf(.58,zoom-.08)
    MOUSE_BUTTON_WHEEL_DOWN:zoom=minf(1.2,zoom+.08)

func fly(dt,steer,nose):
 if outcome!="":
  ending+=dt
  if burst.visible:burst.seek(ending,sim.camera)
  return Vector2.ZERO
 var rudder=sim.key(KEY_E)-sim.key(KEY_Q)
 if absf(steer)<.1:held_side=0.
 if player.move and (absf(nose)+absf(rudder)>.12 or absf(steer)>.15 and signf(steer)!=held_side or mouse.length()>.22):
  player.cancel()
  sim.show_note("手动接管",.6)
 if player.move and (player.speed<Jet.STALL or player.pitch<-.16 and clearance(player)<260.):
  sim.show_note("机动中止 · 检查速度和高度")
 var axes=coach.assist(self,dt,Vector2(steer,nose)+mouse)
 player.step(dt,clampf(axes.x,-1.,1.),clampf(axes.y,-1.,1.),rudder,sim.thrust+sim.boost*(1.42-sim.thrust),sim.key(KEY_CTRL)>0.,clearance(player))
 mouse=mouse.lerp(Vector2.ZERO,1.-exp(-dt*3.8))
 ai.step(self,dt)
 sync_models()
 # The autopilot's command replaces the manual axes during assisted moves.
 match player.move:
  1,5:return Vector2(-sin(player.bank),.35)
  2:return Vector2(player.side,.65)
  3,4:
   if player.phase==1:return Vector2(0.,1.)
   return Vector2(-player.side if player.move==4 else player.side,0.)
 return axes.clamp(-Vector2.ONE,Vector2.ONE)

func lead(shooter,target):
 var offset=target.pos-shooter.pos
 var v=target.velocity()
 var speed=shooter.speed+BULLET
 var a=speed*speed-v.length_squared()
 var dot=offset.dot(v)
 return target.pos+v*((dot+sqrt(dot*dot+a*offset.length_squared()))/a)

func can_lock(source,target):
 var rel=target.pos-source.pos
 return source.armed and source.missiles>0 and rel.length()>=340. and rel.length()<=RANGE and source.forward().dot(rel.normalized())>=CONE and target.forward().dot(rel.normalized())>.18

func update_lock(source,target,dt):
 var position=tail if source==player else threat
 var rate=1. if position.steady else .42
 source.lock_time=minf(LOCK,source.lock_time+dt*rate) if can_lock(source,target) else 0.

func update_position(dt):
 var held=tail.steady
 tail.update(dt,player,foe,lead(player,foe))
 threat.update(dt,foe,player,lead(foe,player))
 if held!=tail.steady and sim.sound and DisplayServer.get_name()!="headless":
  signal_player.stream=sim.tone(480.,.28,990.) if tail.steady else sim.tone(510.,.23,240.)
  signal_player.play()

func request_missile():
 if player.missiles<=0:sim.show_note("导弹已用完 · 按右摇杆使用机炮" if sim.pc.active else "导弹已用完 · 左键机炮",.8)
 elif player.release>0. or player.cooldown>0.:sim.show_note("发射准备中",.6)
 elif player.lock_time<LOCK or not can_lock(player,foe):
  sim.show_note(("按 X 开启锁定" if sim.pc.active else "按 R 开启锁定") if not player.armed else "从侧后方对准 · 340 至 3200 米",1.)
 else:
  player.release=.23
  if sim.bay:sim.bay.requested=true

func release(source,target,dt):
 if source.release<=0.:return
 source.release=maxf(0.,source.release-dt)
 if source.release>0.:return
 if source==player and sim.bay:
  sim.bay.requested=false
  sim.bay.hold=sim.bay.HOLD
 if source.lock_time>=LOCK and can_lock(source,target):shoot(source,false)
 elif source==player:sim.show_note("锁定中断 · 取消发射",.8)

func flare(source):
 if source.flare_time>0.:return
 if source.flares<=0:
  if source==player:sim.show_note("干扰弹已用完",.7)
  return
 source.flares-=1
 source.flare_time=1.45
 if source==player:sim.beep(360,.15,145)
 for i in 8:
  var v=Vector3((1 if i%2 else -1)*(20+i*3),-i*4,90.)
  var o=P.sphere(sim.game,sim.game.gold,source.pos+source.basis().z*8.,.63)
  sim.game.effects.append({"o":o,"age":0.,"v":source.velocity()+source.basis()*v})

func shoot(source,gun):
 var hostile=source==foe
 if not gun and (source.cooldown>0. or source.lock_time<LOCK or not can_lock(source,player if hostile else foe)):return
 if gun:
  if source.gun_wait>0. or source.rounds<=0:return
  source.gun_wait=.075
  source.rounds-=1
 else:
  source.missiles-=1
  source.cooldown=5.
  source.lock_time=0.
  if not hostile:
   sim.game.ammo=player.missiles
   sim.update_pods()
 var side=1 if source.rounds%2 else -1
 var origin=source.pos+source.basis()*(Vector3(.42*side,0,-10) if gun else Vector3(0,-2.2,-4))
 var dir=source.forward()
 if gun:dir=(dir+source.basis()*Vector3(randf_range(-.004,.004),randf_range(-.004,.004),0)).normalized()
 var shot={"o":P.node(sim.game,origin),"origin":origin,"dir":dir,"gun":gun,"hostile":hostile,"guided":not gun,"age":0.,"speed":source.speed+(BULLET if gun else 185.)}
 sim.game.shots.append(shot)
 sim.game.add_art(shot,side)
 if not hostile:sim.player_shot(gun)
 else:sim.reel.record_shot(int(gun))
 if hostile and gun and sim.sound and DisplayServer.get_name()!="headless":
  report.position=source.pos
  report.play()

func move_shots(dt):
 incoming=null
 for shot in sim.game.shots.duplicate():
  var target=player if shot.hostile else foe
  var start=shot.o.position
  shot.age+=dt
  if not shot.gun:
   var delta=target.pos-start
   var distance=delta.length()
   shot.speed=move_toward(shot.speed,865. if shot.age<3.4 else 365.,dt*206.)
   if shot.guided and target.flare_time>.36 and distance<1580.:
    shot.guided=false
    shot["decoy"]=target.pos+target.basis()*Vector3(86,-38,75)
   if shot.dir.dot(delta.normalized())<.38:shot.guided=false
   if shot.has("decoy") and shot.dir.dot(shot.decoy-start)<=0.:shot.erase("decoy")
   if shot.guided or shot.has("decoy"):
    var aim=(delta+target.velocity()*minf(distance/shot.speed,.82)).normalized() if shot.guided else (shot.decoy-start).normalized()
    var angle=shot.dir.angle_to(aim)
    if angle>.0001:shot.dir=shot.dir.slerp(aim,minf(1.,dt*.77/angle)).normalized()
  var end=start+shot.dir*shot.speed*dt
  shot.o.position=end
  # Sweep both bodies over the frame so a fast round cannot skip a crossing jet.
  var relative=start-target.previous
  var travel=end-target.pos-relative
  var closest=relative+travel*clampf(-relative.dot(travel)/maxf(.00001,travel.length_squared()),0.,1.)
  var hit=closest.length()<(13. if shot.gun else 24.)
  if hit:
   sim.game.last_shot=shot.o.get_instance_id()
   target.hp=maxi(0,target.hp-(1 if shot.gun else 3))
   sim.show_note(("机体受损" if shot.hostile else "命中 "+sim.names[model])+(" · 机炮" if shot.gun else " · 导弹"),.68)
   sim.beep(154 if shot.hostile else 710,.09)
  if hit or shot.age>(1.15 if shot.gun else 6.) or end.y<=floor_at(end):
   sim.game.shots.erase(shot)
   shot.o.queue_free()
  else:
   shot.visual.render_shot(sim,shot,dt)
   if shot.hostile and shot.guided and (incoming==null or end.distance_to(player.pos)<incoming.distance_to(player.pos)):incoming=end
 for fx in sim.game.effects.duplicate():
  fx.age+=dt
  fx.o.position+=fx.v*dt
  fx.v*=exp(-dt*1.85)
  fx.o.scale=Vector3.ONE*maxf(.01,1.-fx.age*.75)
  if fx.age>1.3:
   fx.o.queue_free()
   sim.game.effects.erase(fx)

func tick(dt):
 if outcome!="":return
 update_lock(player,foe,dt)
 update_lock(foe,player,dt)
 update_position(dt)
 if sim.bay:sim.bay.step(dt,player.missiles)
 if firing or sim.key(KEY_G)>0.:shoot(player,true)
 if foe.lock_time>=LOCK and foe.cooldown<=0. and foe.release==0. and threat.streak>[3.8,1.65,.65][level] and incoming==null:
  foe.release=[.78,.49,.29][level]
 release(player,foe,dt)
 release(foe,player,dt)
 var aim=lead(foe,player)-foe.pos
 gun_burst=fposmod(gun_burst+dt,1.75)
 var closing=foe.forward().dot(player.forward())<-.55
 var lined_up=not closing and aim.length()<1170. and foe.forward().dot(aim.normalized())>.99932
 gun_time=gun_time+dt if lined_up else 0.
 if gun_time>[1.35,.62,.21][level] and gun_burst<[.10,.23,.42][level]:shoot(foe,true)
 move_shots(dt)
 coach.update(self)
 alarm-=dt
 if (incoming!=null or foe.lock_time>.34 and foe.cooldown<=0.) and alarm<=0.:
  alarm=.21 if incoming!=null else .52
  sim.beep(1130,.13,630)
 if clearance(foe)<3.:
  foe.hp=0
  sim.game.last_shot=0
 sim.game.hp=player.hp
 if player.hp<=0 or foe.hp<=0:
  outcome="双方坠毁" if player.hp<=0 and foe.hp<=0 else "战败 · 机体损毁" if player.hp<=0 else "胜利 · "+sim.names[model]+" 坠毁"
  var dead=foe if foe.hp<=0 else player
  if dead==foe:
   rival.hide()
   sim.game.count=1
  sim.reel.record_burst(dead.pos,dead.basis(),1)
  burst.locate(dead.pos,dead.basis(),1)
  burst.seek(0.,sim.camera)
  if sim.sound and DisplayServer.get_name()!="headless":sim.game.boom.play()
  result_detail=LEVELS[level]+"   ·   最长咬尾 %.1f 秒"%tail.longest

# A recording owns its readings even after the pilot starts another sortie.
func readout():
 var sparks={}
 for fx in sim.game.effects:
  sparks[fx.o.get_instance_id()]=Vector4(fx.o.position.x,fx.o.position.y,fx.o.position.z,fx.o.scale.x)
 return {"player":player.readout(),"foe":foe.readout(),"incoming":incoming,
  "tail":tail.snapshot(),"threat":threat.snapshot(),"level":level,"hint":coach.hint,
  "sparks":sparks,"external":sim.jet.visible,"cockpit":sim.cockpit.visible,"pad":sim.pc.active}

func chase_basis(dt):
 # Keep some horizon in a normal bank, but let the camera follow vertical loops.
 var adjust=0. if player.move in [2,3,4] or absf(player.bank)>1.6 else -player.bank*.72
 horizon=lerpf(horizon,adjust,1.-exp(-dt*9.))
 return player.basis()*Basis(Vector3.BACK,horizon)

func camera(dt):
 var cam=sim.camera
 var rear=sim.key(KEY_B)>0.
 var follow=sim.key(KEY_SPACE)>0. or rear
 var dest=player.basis().z if rear else (foe.pos-player.pos).normalized()
 if dest.length_squared()<.5:dest=player.forward()
 if follow or tracking>.001:
  if tracking==0.:track_basis=cam.basis.orthonormalized()
  var up=Vector3.RIGHT if absf(dest.y)>.985 else Vector3.UP
  var target=Basis.looking_at(dest,up)
  track_basis=track_basis.slerp(target.orthonormalized(),1.-exp(-dt*14.)).orthonormalized()
  tracking=move_toward(tracking,1. if follow else 0.,dt*5.)
  var mix_amount=smoothstep(0.,1.,tracking)
  cam.basis=cam.basis.orthonormalized().slerp(track_basis,mix_amount).orthonormalized()
  cam.position=cam.position.lerp(player.pos+cam.basis.z*32.+cam.basis.y*5.,mix_amount)
  cam.position.y=maxf(cam.position.y,floor_at(cam.position)+2.)
  sim.cockpit.visible=sim.view==2 and tracking==0.
  sim.jet.visible=cam.position.distance_to(player.pos)>15.
 # Only bias the chase camera. The bore stays tied to the jet.
 var rel=foe.pos-player.pos
 var line=rel.normalized()
 var centered=smoothstep(.46,.92,line.dot(player.forward()))*(1.-smoothstep(1100.,2400.,rel.length()))
 if sim.look.length()>.07 or player.move in [2,3,4] or follow:centered=0.
 focus=lerpf(focus,centered,1.-exp(-dt*4.))
 if sim.view in [0,1] and tracking==0.:
  var local=cam.basis.inverse()*line
  cam.rotate_object_local(Vector3.UP,-clampf(local.x,-.6,.6)*focus*.39)
  cam.rotate_object_local(Vector3.RIGHT,clampf(local.y-.14,-.45,.45)*focus*.31)
  cam.fov-=focus*7.
 var shake=smoothstep(5.5,9.,player.load_g)
 if shake>0. and sim.view in [0,1,2,3]:
  cam.rotate_object_local(Vector3.RIGHT,.0017*shake*sin(sim.elapsed*53.))
  cam.rotate_object_local(Vector3.BACK,.0026*shake*sin(sim.elapsed*37.))
 cam.fov=clampf(cam.fov*zoom,28.,108.)
 var frames=sim.reel.recent
 effects.trace(sim,frames,frames.size()-1,sim.elapsed,sim.jet,rival,cam.position,sim.jet.visible)
