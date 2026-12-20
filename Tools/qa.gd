extends SceneTree
var s
var errors=[]
func check(ok,info):
 if not ok:
  errors.append(info)
  print("FAILED ",info)

func _initialize():
 call_deferred("run")
func advance(n):
 for j in n:
  if s.dialog=="":s.update_flight(.05)

func run():
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 var cfg=ConfigFile.new()
 var ram=8*1024*1024*1024
 check(s.initial_quality(cfg,"Intel(R) UHD Graphics 620",ram)==0,"integrated GPU")
 check(s.initial_quality(cfg,"Qualcomm Adreno",ram)==1,"balanced default")
 check(s.initial_quality(cfg,"NVIDIA GeForce RTX 4070",ram)==2,"discrete GPU")
 check(s.initial_quality(cfg,"AMD Radeon RX 6600",ram/2)==0,"low RAM")
 cfg.set_value("game","quality",0)
 check(s.initial_quality(cfg,"NVIDIA GeForce RTX 4070",ram)==0,"saved quality")
 s.quality=0
 s.action("style")
 check(not s.world.sun.shadow_enabled,"low quality after weather change")
 s.style=0
 for level in [1,2,3,0,1]:
  s.action("quality")
  check(s.quality==level and s.world.sun.shadow_enabled==(level!=0),"quality switch")
 s.runway_start=false
 s.sound=false
 var initial_view=Vector3(s.az,s.elevation,s.zoom)
 check(initial_view.is_equal_approx(Vector3(-2.099,1.001,1.)),"initial hangar framing")
 s.az=.1
 s.elevation=.08
 s.zoom=.7
 s.auto_spin=true
 s.action("reset")
 check(initial_view.is_equal_approx(Vector3(s.az,s.elevation,s.zoom)) and not s.auto_spin,"hangar camera reset")
 # The J-16 shortcut and normal selection must show the same external artwork.
 s.preview_plane=2
 s.choose(2)
 for stage in ["hangar","free flight"]:
  if stage=="free flight":s.launch()
  check(s.crew.size()==6 and s.crew.all(func(part):return part.is_visible_in_tree()),"J-16 preview "+stage)
 s.hangar()
 s.preview_plane=-1
 for i in 8:
  s.choose(i)
  check(s.jet.get_node("Body").mesh.get_surface_count()>0,"asset "+str(i))
  s.mode=0
  s.launch()
  for j in 6:
   s.set_view(j)
   advance(2)
   check(s.camera.global_transform.is_finite() and s.cockpit.visible==(j==2),"view "+str(j))
  if i==4:
   s.fold=true
   s.wings(2.)
   check(s.sweep==1. and absf(s.jet.get_node("Swing1").rotation.y)>.5,"sweep")
   s.fold=false
   s.wings(2.)
  s.start_roll(1)
  advance(20)
  check(s.roll!=0 and s.roll_angle>1.5,"roll")
  advance(22)
  check(s.roll==0 and s.roll_angle==0.,"finish roll")
  s.start_stunt("眼镜蛇")
  advance(42)
  check(s.lift>1.7 and s.time_scale<.19,"cobra")
  advance(55)
  var y=s.pos.y
  s.start_stunt("落叶飘")
  advance(124)
  check(s.pos.y<y-24 and s.stunt=="","leaf")
  s.game.key(KEY_J)
  s.game.key(KEY_K)
  advance(22)
  check(s.game.count==1,"practice "+str(i))
  s.hangar()
  print("Airframe ",i," OK")
 for j in 2:
  s.region=j
  s.mode=1
  s.launch()
  var floor_min=99999.
  for i in 2000:
   var delta=s.world.routes[s.gate]-s.pos
   var diff=wrapf(atan2(delta.x,-delta.z)-s.yaw,-PI,PI)
   s.stick=Vector2(clampf(diff*2.4,-1.,1.),clampf(1.35*atan2(delta.y,Vector2(delta.x,delta.z).length())-.37*s.pitch,-1.,1.))
   s.update_flight(.05)
   floor_min=minf(floor_min,s.pos.y-s.world.floor_y(s.pos))
   if s.dialog!="":break
  print("Map ",j," gates=",s.gate," time=",s.elapsed," clearance=",floor_min)
  check(s.gate==12,"route "+str(j))
  s.hangar()
 s.mode=2
 s.launch()
 advance(124)
 check(s.game.incoming>0,"warning")
 s.game.key(KEY_F)
 advance(25)
 check(s.game.hp==5,"shield")
 for i in 22:
  if s.dialog!="":break
  if s.game.lock<0:s.game.key(KEY_J)
  if s.game.ammo>0:
   s.game.key(KEY_K)
   advance(24)
  else:
   for j in 4:
    s.game.key(KEY_G)
    advance(4)
   advance(9)
 print("Game score ",s.game.count," ",s.result)
 check(s.game.count==9,"arcade win")
 s.hangar()
 s.mode=0
 s.launch()
 s.pos.y=.1
 s.update_flight(.01)
 check(s.dialog=="end","land")
 s.hangar()
 print("QA result: ",errors)
 s.voice.stop()
 s.queue_free()
 await process_frame
 await process_frame
 await create_timer(.12).timeout
 quit(0 if errors.is_empty() else 1)

