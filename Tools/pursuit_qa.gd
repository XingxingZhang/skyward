extends SceneTree
var s
var d
var failures=[]
var graphics=false

func _initialize():call_deferred("run")

func check(ok,label):
 if not ok:
  print("FAIL ",label)
  failures.append(label)

func step(count):
 for i in count:
  if s.dialog=="":s._process(1./60.)

func snap(label):
 if not graphics:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OS.get_environment("SKY_CAPTURE")+"/"+label+".png")

func pursuit_states():
 var a=d.Jet.new(Vector3.UP*2000.,0.)
 var b=d.Jet.new(a.pos+Vector3(0,0,-780),PI)
 var t=d.Pursuit.new()
 for i in 180:t.update(.016,a,b,d.lead(a,b))
 check(t.stage==t.CONTACT and not d.can_lock(a,b),"head-on pass is not a lock")
 b.yaw=0.
 b.speed=104.
 for i in 180:t.update(.016,a,b,d.lead(a,b))
 check(not t.steady,"overspeed blocks hold")
 b.speed=250.
 t.update(.016,a,b,d.lead(a,b))
 check(t.stage==t.BEHIND,"building advantage")
 for i in 85:t.update(.016,a,b,d.lead(a,b))
 check(t.steady and t.stage==t.SHOT and not a.lock_time,"guns independent of missiles")
 a.rounds=0
 t.update(.016,a,b,d.lead(a,b))
 check(t.stage==t.HOLD,"stable without a shot")
 a.yaw=PI
 t.update(.016,a,b,d.lead(a,b))
 check(not t.steady and t.lost>0. and t.progress==0.,"break and reset")

func run():
 graphics=DisplayServer.get_name()!="headless"
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=graphics
 d=s.dog
 s.action("mode3")
 pursuit_states()
 s.action("assist")
 check(not d.assist,"toggle")
 s.action("assist")
 s.pc.press(JOY_BUTTON_Y)
 check(d.level==1,"gamepad difficulty")
 var prefs=ConfigFile.new()
 s.action("assist")
 d.save_preferences(prefs)
 s.action("assist")
 s.action("rank2")
 var loaded=ConfigFile.new()
 check(loaded.parse(prefs.encode_to_text())==OK,"serialize preferences")
 d.load_preferences(loaded)
 check(d.level==1 and not d.assist,"restore rank and assist")
 s.action("assist")
 s.action("difficulty")
 check(d.level==2,"cycle")
 s.action("rank0")
 s.launch()
 step(4)
 check(not d.tail.steady and d.tail.stage==d.Pursuit.CLOSING and d.coach.current=="fly","learn by flying")
 await snap("first")
 s.pc.active=true
 step(2)
 check("摇杆" in d.coach.hint,"controller hint")
 s.pc.active=false
 var input=Vector2(.2,0.)
 var strong=d.coach.assist(d,.016,input).x
 d.level=1
 var light=d.coach.assist(d,.016,input).x
 d.level=2
 check(strong>light and light>.2 and d.coach.assist(d,.016,input)==input,"graded assist")
 d.level=0
 d.assist=false
 check(d.coach.assist(d,.016,input)==input,"manual override")
 d.assist=true
 s.stick.x=.76
 step(50)
 s.stick.x=0.
 step(135)
 print("Beginner turn: ",d.tail.stage," ",d.player.yaw," ",d.player.lock_time," ",d.coach.hint)
 check(d.tail.steady and d.player.lock_time>=d.LOCK,"one short turn builds advantage")
 await snap("held")
 step(73)
 await snap("shot")
 d.request_missile()
 step(139)
 print("Opening shot: ",d.foe.hp," missiles ",d.player.missiles)
 check(d.foe.hp==2 and d.player.missiles==3,"opening shot hits, opponent survives")
 check(d.tail.steady,"hold through the first shot")
 d.player.yaw+=1.
 step(3)
 check(d.tail.lost>0. and d.player.lock_time==0.,"actual break")
 s.finish("QA")
 check(s.reel.start(true),"recording")
 s.reel.seek(3.1)
 check(s.reel.hud.dog.tail.steady and s.reel.hud.dog.level==0,"recorded hold")
 s.reel.seek(.05)
 check(not s.reel.hud.dog.tail.steady and "鼠标" in s.reel.hud.dog.hint,"recorded coach")
 s.reel.leave()
 s.hangar()
 s.action("rank1")
 s.launch()
 step(410)
 check(d.player.lock_time==0. and d.foe.lock_time==0. and s.game.shots.is_empty(),"no frontal lock or missile")
 await snap("merge")
 step(124)
 s.dog.start_move(1,-1.)
 step(75)
 await snap("turning")
 for i in 30:
  step(60)
  if s.dialog!="":break
 print("Medium turn: t=",s.elapsed," HP ",d.player.hp," / ",d.foe.hp," tail ",d.tail.longest," threat ",d.threat.longest)
 check(s.elapsed>20.,"time to manoeuvre")
 s.hangar()
 s.action("rank2")
 var origins=[]
 for i in 3:
  s.launch()
  origins.append(d.foe.pos)
  step(65)
  check(d.coach.hint=="" and d.foe.hp==5 and d.player.hp==5,"expert manual")
  s.hangar()
 check(origins[0]!=origins[1] and origins[1]!=origins[2],"varied starts")
 s.launch()
 d.foe.pos=d.player.pos+Vector3(0,0,-690)
 d.foe.yaw=0.
 d.ai.think=0.
 d.ai.rng.seed=9
 step(80)
 print("Expert move ",d.tactic)
 check(d.foe.move!=0,"expert breaks")
 step(215)
 check(d.foe.move==1 or d.ai.counter>0.,"expert follow-up")
 await snap("expert")
 s.hangar()
 check(not d.effects.visible,"trails cleared")
 print("Pursuit QA ",failures)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if failures.is_empty() else 1)
