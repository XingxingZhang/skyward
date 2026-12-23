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
 step(224)
 await snap("lock")
 check(d.player.lock_time>=d.LOCK,"acquired")
 press(KEY_K)
 d.player.yaw=PI
 step(25)
 check(d.player.missiles==4 and d.player.release==0.,"lost lock during release")
 s.launch()
 step(222)
 press(KEY_K)
 step(36)
 check(d.player.missiles==3 and s.game.shots.size()>0,"valid launch")
 await snap("launch")
 step(84)
 check(d.incoming!=null,"enemy fires when facing player")
 press(KEY_X)
 step(100)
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
 s.launch()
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
 step(108)
 check(d.foe.rounds<320 and d.player.hp<5,"enemy cannon")
 step(180)
 check(s.dialog=="end" and d.player.hp==0,"loss")
 press(KEY_ENTER)
 d.foe.pos=d.player.pos+Vector3(0,0,-215)
 d.foe.yaw=0.
 d.evasion=5.
 d.firing=true
 step(180)
 check(s.dialog=="end" and d.foe.hp==0 and not s.reel.active,"victory without reel")
 await snap("win")
 s.hangar()
 check(d.rival==null and s.game.shots.is_empty() and s.game.effects.is_empty(),"clean up")
 s.choose(6)
 s.launch()
 check(d.model==0 and s.selected==6,"reverse pairing")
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
