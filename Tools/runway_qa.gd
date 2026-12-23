extends SceneTree
var s
var path
var errors=[]
var render=false

func _initialize():call_deferred("run")
func check(ok,info):
 if not ok:
  errors.append(info)
  print("FAILED ",info)

func tap(k,down=true):
 var event=InputEventKey.new()
 event.keycode=k
 event.pressed=down
 Input.parse_input_event(event)
 Input.flush_buffered_events()

func advance(n):
 for j in n:
  if s.dialog=="":s._process(.025)

func shot(label):
 if not render:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/"+label+".png")

func run():
 path=OS.get_environment("SKY_CAPTURE")
 render=DisplayServer.get_name()!="headless"
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 var d=s.departure
 check(s.runway_start,"default runway")
 s.arrival=0
 await shot("menu")
 s.launch()
 advance(20)
 check(s.speed==0. and s.jet.get_node("Gear").visible and s.elapsed==0.,"stopped")
 await shot("ready")
 s.set_view(0)
 advance(2)
 await shot("parked")
 tap(KEY_W)
 advance(162)
 await shot("taxi")
 check(s.speed>30 and s.pos.z<d.START-50.,"roll")
 tap(KEY_W,false)
 tap(KEY_S)
 advance(140)
 tap(KEY_S,false)
 check(s.speed==0. and s.dialog=="","brake")
 s.action("pause")
 var pos=s.pos
 s._process(.08)
 check(s.pos==pos,"pause")
 s.action("resume")
 s.launch()
 tap(KEY_W)
 advance(270)
 tap(KEY_W,false)
 check(s.speed>=d.READY and s.elapsed==0.,"ready cue")
 await shot("rotate")
 s.set_view(0)
 tap(KEY_DOWN)
 advance(18)
 tap(KEY_DOWN,false)
 check(d.phase==d.Phase.CLIMB,"lift")
 await shot("lift")
 advance(44)
 await shot("climb")
 advance(128)
 check(not s.departing() and not s.jet.get_node("Gear").visible,"gear")
 await shot("air")
 s.launch()
 s.thrust=1.
 advance(1050)
 check(s.result=="滑跑超出跑道" and s.dialog=="end","overrun")
 s.launch()
 s.thrust=1.
 s.stick=Vector2(1,0)
 advance(420)
 check(s.result=="偏离跑道" and s.dialog=="end","edge")
 s.hangar()
 for idx in 8:
  s.choose(idx)
  s.mode=2 if idx==6 else idx%3
  s.region=idx/4
  s.style=idx%4
  s.launch()
  var prepared=[]
  if s.mode==2:
   check(s.game.burst_pool.size()==3,"effects ready before takeoff")
   for model in s.game.lineup(idx,1):
    var rival=s.game.roster.get(model)
    check(rival!=null and not rival.visible,"hidden rival ready "+str(model))
    prepared.append(rival)
  elif idx<2:
   check(s.game.roster.is_empty() and s.game.burst_pool.is_empty(),"no duel loading outside combat")
  s.set_view(idx%6)
  s.thrust=1.
  advance(256)
  check(s.game.targets.is_empty() and s.elapsed==0.,"delayed "+str(idx))
  if idx==3:await shot("weather")
  if idx==2:await shot("night")
  s.stick=Vector2(0,1)
  advance(38)
  s.stick=Vector2.ZERO
  advance(175)
  check(not s.departing() and s.pos.y>130. and s.dialog=="","climb "+str(idx))
  check(s.jet.get_node("Gear").visible==false and s.elapsed>0.,"retracted "+str(idx))
  if s.mode==2:
   check(s.game.targets.size()==3,"deferred rivals")
   check(s.game.rivals==prepared and s.game.wave==1,"reuse prepared first wave")
   for target in s.game.targets:check(target.o.is_visible_in_tree(),"rival visible after climb")
  print(s.names[idx]," altitude ",s.pos.y," m, position ",s.pos.z," airborne time ",s.elapsed)
  if s.mode==1:
   for j in 1900:
    if s.dialog!="":break
    var delta=s.world.routes[s.gate]-s.pos
    var diff=wrapf(atan2(delta.x,-delta.z)-s.yaw,-PI,PI)
    s.stick=Vector2(clampf(diff*2.4,-1.,1.),clampf(1.35*atan2(delta.y,Vector2(delta.x,delta.z).length())-.37*s.pitch,-1.,1.))
    s.update_flight(.05)
   print("  Course after departure ",s.gate," / 12")
   check(s.gate==12,"gates after launch "+str(idx))
  s.hangar()
  check(s.jet.get_node("Gear").visible and is_equal_approx(s.jet.get_node("Gear").scale.y,1.),"restore gear")
 s.action("departure")
 s.launch()
 check(s.pos.z==6660. and not s.departing(),"air start")
 s.hangar()
 print("Departure QA ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
