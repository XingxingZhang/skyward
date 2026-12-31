extends SceneTree
var s
var d
var errors=[]
var graphics=false

func _initialize():call_deferred("run")

func check(ok,label):
 if not ok:
  errors.append(label)
  print("FAIL ",label)

func step(frames):
 for i in frames:
  if s.dialog=="":s._process(1./60.)

func snap(label):
 if not graphics:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("SKY_CAPTURE")+"/"+label+".png")

func press(code):
 var event=InputEventKey.new()
 event.pressed=true
 event.keycode=code
 s._input(event)

func hold(code,down):
 var event=InputEventKey.new()
 event.keycode=code
 event.pressed=down
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func maneuvers():
 for i in range(1,6):
  var jet=d.Jet.new(Vector3.UP*3100.,0.)
  check(jet.begin(i,1.,3100.)=="","start move "+str(i))
  var n=0
  var peak=0.
  while jet.move and n<1800:
   jet.step(1./60.,0.,0.,0.,.59,false,jet.pos.y)
   peak=maxf(peak,jet.load_g)
   n+=1
  print("Move ",i," duration ",n/60.," height ",jet.pos.y," speed ",jet.speed," yaw ",jet.yaw," G ",peak)
  check(n<1800 and peak<9.1 and jet.pos.y>300.,"move envelope "+str(i))
  if i in [1,3,4]:check(jet.forward().z>.95,"reverse "+str(i))
  if i==3:check(jet.pos.y>3650.,"climb")
  if i==4:check(jet.pos.y<2550.,"dive")
  if i==2:check(absf(jet.bank)<.1 and jet.forward().z<-.96,"barrel")
 var low=d.Jet.new(Vector3.UP*250.,0.)
 check(low.begin(4,1.,250.)!="" and not low.move,"unsafe split S")
 low.speed=125.
 check(low.begin(3,1.,4000.)!="" and not low.move,"slow Immelmann")

func replay_checks(won):
 var r=s.reel
 var result=s.result
 var final_pos=s.pos
 var final_hp=d.player.hp
 var final_eye=s.camera.global_transform
 check(r.available() and not r.clips.is_empty(),"both replay options")
 check(r.events.size()==1 and r.clips.back().type=="impact","last impact selected")
 check(r.recording.front().stamp==0. and is_equal_approx(r.duration(),s.elapsed),"whole flight archived")
 await snap("win" if won else "loss")
 if graphics:check(s.ui.taps.has("recording") and s.ui.taps.has("replay"),"replay buttons")
 press(KEY_H)
 check(r.active and not r.full and not d.visible,"H plays highlights alone")
 if not r.active:return
 for i in r.clips.size():
  r.play(i)
  for j in 91:
   r.phase=j*.05
   r.show_frame()
   check(r.cam.position.is_finite() and r.cam.basis.is_finite(),"finite cinematic camera")
   if j==60 and r.current.type=="cross":
    check(r.cam.is_position_in_frustum(r.lead.position) and r.cam.is_position_in_frustum(r.fleet[0].position),"both planes at merge")
    await snap("merge-cut")
   if j==62 and r.current.type=="impact":
    check(r.blast.visible,"highlight burst")
    await snap("victory-cut" if won else "defeat-cut")
 r.update(.1)
 check(not r.active and s.dialog=="end" and d.visible,"return at end of last cut")
 press(KEY_F)
 check(r.active and r.full and r.original_view and not d.visible,"F plays complete match")
 if not r.active:return
 press(KEY_SPACE)
 check(r.paused,"pause")
 press(KEY_UP)
 check(r.rate==1.5,"change speed")
 r.seek(r.duration())
 check(r.hud.dog.player.hp==final_hp and r.hud.dog.foe.hp==d.foe.hp,"final health")
 check(r.replay_fx.size()==1 and r.replay_fx[0].visible,"full burst")
 r.seek(0.)
 check(not r.replay_fx[0].visible and r.hud.dog.player.hp==5 and r.hud.dog.foe.hp==5,"rewind live state")
 check(r.fleet[0].visible and r.fleet[0].global_transform.is_equal_approx(r.recording[0].enemies[0]),"enemy restored")
 if graphics:
  await snap("timeline")
  var bar=s.ui.taps.timeline
  var click=InputEventMouseButton.new()
  click.position=bar.get_center()
  click.button_index=MOUSE_BUTTON_LEFT
  click.pressed=true
  s._input(click)
  check(r.scrubbing and is_equal_approx(r.phase,r.duration()*.5),"click timeline")
  click.pressed=false
  s._input(click)
  check(not r.scrubbing,"release timeline")
 press(KEY_C)
 check(not r.original_view and r.lead.visible,"chase view")
 press(KEY_C)
 check(r.original_view,"pilot view")
 press(KEY_ESCAPE)
 check(not r.active and d.visible and s.dialog=="end" and s.result==result and s.pos==final_pos and d.player.hp==final_hp and s.camera.global_transform==final_eye,"return to results")
 press(KEY_F)
 r.update(r.duration()+1.1)
 check(not r.active and s.dialog=="end","whole replay finishes")

func run():
 graphics=DisplayServer.get_name()!="headless"
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 s.runway_start=true
 d=s.dog
 maneuvers()
 s.action("mode3")
 await snap("menu")
 if graphics:check(s.ui.taps.has("mode3") and s.ui.taps.has("mode2"),"mode buttons")
 press(KEY_ENTER)
 check(not s.departing() and s.runway_start and d.model==6 and s.selected==0,"air start")
 check(d.level==0 and d.foe.yaw!=PI,"beginner default")
 step(10)
 await snap("training")
 d.player.yaw=.27
 step(150)
 await snap("lock")
 check(d.player.lock_time>=d.LOCK,"acquired")
 press(KEY_K)
 d.player.yaw=PI
 step(25)
 check(d.player.missiles==4 and d.player.release==0.,"lost lock during release")
 s.launch()
 d.player.yaw=.27
 step(150)
 press(KEY_K)
 step(36)
 check(d.player.missiles==3 and s.game.shots.size()>0,"valid launch")
 await snap("launch")
 # Observe an actual rear attack after an independently verified player launch.
 d.level=1
 d.ai=d.Pilot.new()
 d.foe.pos=d.player.pos+Vector3(0,0,1040).rotated(Vector3.UP,-d.player.yaw)
 d.foe.yaw=d.player.yaw
 d.foe.pitch=0.
 d.foe.bank=0.
 d.foe.speed=d.player.speed
 d.foe.rounds=0
 for i in 330:
  step(1)
  if d.incoming!=null:break
 print("Rear shot ",s.elapsed," ",d.threat.streak," ",d.foe.lock_time," ",d.foe.pos-d.player.pos)
 step(4)
 check(d.incoming!=null,"enemy fires when facing player")
 var warning_at=s.reel.duration()
 press(KEY_X)
 step(24)
 var flare_at=s.reel.duration()
 step(76)
 print("Countermeasure result ",d.player.hp," / ",d.foe.hp)
 check(d.player.flares==11 and d.player.hp==5 and d.incoming==null,"flare breaks guidance")
 press(KEY_1)
 step(48)
 await snap("turn")
 check(d.player.move==1 and s.view==0,"number keys")
 s.stick.y=.8
 step(2)
 s.stick.y=0.
 check(d.player.move==0,"manual override")
 press(KEY_ESCAPE)
 await snap("pause")
 press(KEY_ESCAPE)
 check(s.dialog=="","resume")
 s.set_view(2)
 step(12)
 var inside=s.reel.duration()
 hold(KEY_SPACE,true)
 step(35)
 var padlock_at=s.reel.duration()
 hold(KEY_SPACE,false)
 step(32)
 s.finish("测试结束")
 press(KEY_F)
 var r=s.reel
 r.seek(padlock_at)
 check(r.lead.visible and not s.cockpit.visible and r.cam.global_transform.is_equal_approx(r.shown.hud.camera),"padlock from cockpit")
 r.seek(inside)
 check(not r.lead.visible and s.cockpit.visible,"recorded cockpit")
 await snap("recorded-cockpit")
 r.seek(flare_at)
 check(r.hud.dog.player.flares==11 and r.flare_pool.size()>=8 and r.flare_pool[0].visible,"flare replay")
 await snap("recorded-flare")
 r.seek(warning_at)
 check(r.hud.dog.incoming!=null and not r.flare_pool[0].visible and r.hud.dog.player.flares==12,"missile warning on rewind")
 check(r.shot_tracks[0].times.size()>=2 and r.hud.dog.player.missiles==3,"both launches")
 await snap("recorded-threat")
 press(KEY_ESCAPE)
 s.launch()
 check(r.clips.is_empty() and r.events.is_empty() and r.duration()==0.,"new match clears previous replay")
 var passed=false
 var behind=false
 for i in 40:
  step(60)
  var rel=d.foe.pos-d.player.pos
  if rel.z>0.:passed=true
  if passed and d.foe.forward().dot(-rel.normalized())>.96:behind=true
  if i%4==0:print("Pursuit t=",i+1," ",rel," heading=",d.foe.yaw," ",d.tactic," HP=",d.player.hp)
  if s.dialog!="":break
 check(passed and behind,"cross then pursue")
 check(s.reel.clips.any(func(c):return c.type=="cross"),"crossing picked")
 await replay_checks(false)
 s.launch()
 d.foe.missiles=0
 d.foe.rounds=0
 step(670)
 hold(KEY_SPACE,true)
 step(50)
 var line=(d.foe.pos-s.camera.position).normalized()
 check(-s.camera.basis.z.dot(line)>.99 and line.dot(d.player.forward())<0.,"padlock behind")
 await snap("padlock")
 hold(KEY_SPACE,false)
 step(25)
 check(d.tracking==0. and -s.camera.basis.z.dot(d.player.forward())>.96,"release padlock")
 press(KEY_G)
 check(s.game.shots.size()==1 and s.game.shots[0].has("speed") and d.player.rounds==319,"ballistic G key")
 step(10)
 press(KEY_R)
 check(not d.player.armed,"R toggles lock")
 press(KEY_V)
 check(s.view==1,"view change")
 s.launch()
 d.foe.pos=d.player.pos+Vector3(0,0,-1350)
 d.foe.yaw=0.
 d.foe.lock_time=d.LOCK
 d.foe.release=.01
 step(100)
 check(d.foe.missiles==4 and d.foe.rounds==320 and not d.can_lock(d.foe,d.player),"no backward weapons")
 s.launch()
 d.foe.pos=d.player.pos+Vector3(0,0,600)
 d.foe.yaw=0.
 step(156)
 check(d.foe.rounds<320 and d.player.hp<5,"enemy cannon")
 step(180)
 check(s.dialog=="end" and d.player.hp==0,"loss")
 press(KEY_ENTER)
 d.foe.pos=d.player.pos+Vector3(0,0,-215)
 d.foe.yaw=0.
 d.evasion=5.
 d.firing=true
 step(180)
 check(s.dialog=="end" and d.foe.hp==0 and not s.reel.active,"victory results")
 await replay_checks(true)
 s.hangar()
 check(d.rival==null and s.game.shots.is_empty() and s.game.effects.is_empty(),"clean up")
 s.choose(6)
 s.launch()
 check(d.model==0 and s.selected==6,"reverse pairing")
 step(95)
 d.player.pos.y=1.
 step(1)
 check(s.dialog=="end" and r.available() and not r.clips.is_empty(),"terrain loss has both replays")
 press(KEY_H)
 check(r.active and r.current.model==0,"opponent in terrain loss")
 press(KEY_ESCAPE)
 s.hangar()
 s.action("mode2")
 s.launch()
 check(s.departing() and s.game.targets.is_empty(),"arcade runway unchanged")
 s.hangar()
 s.runway_start=false
 s.launch()
 check(s.game.targets.size()==3 and s.game.wave==1,"arcade wave unchanged")
 s.hangar()
 print("Dogfight QA ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
