extends Node3D
const Jet=preload("res://dogfight_jet.gd")
const P=preload("res://parts.gd")
const LOCK=.85
const BULLET=1160.
const RANGE=3200.
const CONE=.90
var sim
var player
var foe
var rival
var model=6
var tactic=""
var evasion=0.
var response=0.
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
 report=AudioStreamPlayer3D.new()
 report.stream=p.shot_sounds[1]
 report.unit_size=230.
 add_child(report)

func start():
 clear()
 model=0 if sim.selected==6 else 6
 rival=sim.game.make_rival(model)
 add_child(rival)
 player=Jet.new(Vector3(0,3100,5350),0.)
 player.missiles=sim.crew.size()
 foe=Jet.new(player.pos+Vector3(115,42,-4250),PI)
 if not burst:burst=sim.game.Burst.new().make(self,sim.vapor.smoke_tex)
 tactic="迎头接敌"
 evasion=0.
 response=0.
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
 incoming=null
 if report:report.stop()
 capture(false)

func capture(active):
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
 rival.transform=Transform3D(foe.basis(),foe.pos)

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
 if message!="":sim.show_note(message)
 else:sim.beep(490,.1,840)

func handle_key(k):
 if outcome!="":return
 match k:
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:start_move(k-KEY_1+1)
  KEY_R,KEY_J,KEY_TAB:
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
  return
 var rudder=sim.key(KEY_E)-sim.key(KEY_Q)
 if absf(steer)<.1:held_side=0.
 if player.move and (absf(nose)+absf(rudder)>.12 or absf(steer)>.15 and signf(steer)!=held_side or mouse.length()>.22):
  player.cancel()
  sim.show_note("手动接管",.6)
 if player.move and (player.speed<Jet.STALL or player.pitch<-.16 and clearance(player)<260.):
  sim.show_note("机动中止 · 检查速度和高度")
 player.step(dt,clampf(steer+mouse.x,-1.,1.),clampf(nose+mouse.y,-1.,1.),rudder,sim.thrust+sim.boost*(1.42-sim.thrust),sim.key(KEY_CTRL)>0.,clearance(player))
 mouse=mouse.lerp(Vector2.ZERO,1.-exp(-dt*3.8))
 pilot(dt)
 sync_models()

func lead(shooter,target):
 var offset=target.pos-shooter.pos
 var v=target.velocity()
 var speed=shooter.speed+BULLET
 var a=speed*speed-v.length_squared()
 var dot=offset.dot(v)
 return target.pos+v*((dot+sqrt(dot*dot+a*offset.length_squared()))/a)

func pilot(dt):
 var delta=player.pos-foe.pos
 var distance=delta.length()
 var aspect=foe.forward().dot(delta.normalized())
 var pursued=player.forward().dot(-delta.normalized())>.84 and aspect<-.25
 var desired=lead(foe,player)-foe.pos
 var throttle=.68
 var brake=false
 var danger=false
 for shot in sim.game.shots:
  if not shot.hostile and not shot.gun and shot.guided and shot.o.position.distance_to(foe.pos)<1450.:
   danger=true
 if danger:
  response+=dt
  var reaction=1.48 if sim.elapsed<9. else .79
  if response>reaction and foe.flares and foe.flare_time<=0.:flare(foe)
 else:response=0.
 evasion=maxf(0.,evasion-dt)
 if (danger or pursued and distance<1300.) and evasion<=0. and not foe.move:
  var direction=1. if delta.dot(foe.basis().x)>0. else -1.
  var id=1
  if pursued:
   if distance<460. and player.speed>foe.speed+16.:id=5
   elif player.pos.y<foe.pos.y-300.:id=4
   elif player.pos.y>foe.pos.y+380.:id=3
   elif distance<650.:id=2
  if foe.begin(id,direction,clearance(foe))!="":foe.begin(1,direction,clearance(foe))
  evasion=10.
 if foe.move:
  tactic="规避 · "+Jet.MOVES[foe.move]
  throttle=1.
  brake=foe.move==5 and foe.speed>200.
 elif foe.speed<160.:
  tactic="加速恢复"
  desired.y=-distance*.32
  throttle=1.4
 elif aspect<.25:
  tactic="转向追击"
  throttle=.87
 elif distance>1500.:
  tactic="迎头接敌" if player.forward().dot(foe.forward())<-.5 else "追击"
  throttle=1.28 if tactic=="追击" else .62
 else:
  tactic="咬尾" if player.forward().dot(foe.forward())>.56 else "拦截"
  throttle=clampf(.63+(player.speed-foe.speed)*.009+(distance-550.)*.0005,.24,1.2)
  brake=distance<315. and foe.speed>player.speed
 # Break the merge laterally. Look ahead for rising ground before a dive.
 if distance<335. and player.forward().dot(foe.forward())<-.55:desired+=foe.basis().x*420.
 var ahead=foe.pos+foe.velocity()*2.3
 if minf(clearance(foe),ahead.y-floor_at(ahead))<340.:
  if foe.move:foe.cancel()
  desired.y=maxf(distance*.76,550.)
  throttle=1.25
  tactic="拉起"
 var heading=atan2(desired.x,-desired.z)
 var error=wrapf(heading-foe.yaw,-PI,PI)
 var angle=asin(clampf(desired.normalized().y,-1.,1.))
 var steering=clampf(error*1.8,-1.,1.)
 var nose=clampf((angle+1.9*(angle-foe.pitch))/1.16,-1.,1.)
 foe.step(dt,steering,nose,clampf(error*2.,-1.,1.),throttle,brake,clearance(foe))

func can_lock(source,target):
 var rel=target.pos-source.pos
 return source.armed and source.missiles>0 and rel.length()>=340. and rel.length()<=RANGE and source.forward().dot(rel.normalized())>=CONE

func update_lock(source,target,dt):
 var was=source.lock_time>=LOCK
 source.lock_time=minf(LOCK,source.lock_time+dt) if can_lock(source,target) else 0.
 if source==player and not was and source.lock_time>=LOCK:sim.beep(820,.12,1260)

func request_missile():
 if player.missiles<=0:sim.show_note("导弹已用完 · 左键机炮",.8)
 elif player.release>0. or player.cooldown>0.:sim.show_note("发射准备中",.6)
 elif player.lock_time<LOCK or not can_lock(player,foe):
  sim.show_note("按 R 开启锁定" if not player.armed else "保持机头对准 · 340 至 3200 米",1.)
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
 if not hostile:sim.shot_audio(gun)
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
 if sim.bay:sim.bay.step(dt,player.missiles)
 if firing or sim.key(KEY_G)>0.:shoot(player,true)
 if foe.lock_time>=LOCK and foe.cooldown<=0. and foe.release==0. and sim.elapsed>4. and incoming==null:
  foe.release=.4
 release(player,foe,dt)
 release(foe,player,dt)
 var aim=lead(foe,player)-foe.pos
 gun_burst=fposmod(gun_burst+dt,1.75)
 var closing=foe.forward().dot(player.forward())<-.55
 if aim.length()<1170. and foe.forward().dot(aim.normalized())>.99932 and gun_burst<(.067 if closing else .48):shoot(foe,true)
 move_shots(dt)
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
  result_detail="机炮发射 %d 发   ·   余弹 %d 枚"%[320-player.rounds,player.missiles]

# A recording owns its readings even after the pilot starts another sortie.
func readout():
 var sparks={}
 for fx in sim.game.effects:
  sparks[fx.o.get_instance_id()]=Vector4(fx.o.position.x,fx.o.position.y,fx.o.position.z,fx.o.scale.x)
 return {"player":player.readout(),"foe":foe.readout(),"incoming":incoming,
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
  if tracking==0.:track_basis=cam.basis
  var up=Vector3.RIGHT if absf(dest.y)>.985 else Vector3.UP
  var target=Basis.looking_at(dest,up)
  track_basis=track_basis.slerp(target,1.-exp(-dt*14.))
  tracking=move_toward(tracking,1. if follow else 0.,dt*5.)
  var mix_amount=smoothstep(0.,1.,tracking)
  cam.basis=cam.basis.slerp(track_basis,mix_amount)
  cam.position=cam.position.lerp(player.pos+cam.basis.z*32.+cam.basis.y*5.,mix_amount)
  cam.position.y=maxf(cam.position.y,floor_at(cam.position)+2.)
  sim.cockpit.visible=sim.view==2 and tracking==0.
  sim.jet.visible=cam.position.distance_to(player.pos)>15.
 cam.fov*=zoom
