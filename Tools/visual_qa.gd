extends SceneTree
var s
var path
var failures=[]
func _initialize():
 call_deferred("run")
func check(ok,label):
 if not ok:failures.append(label)
func step(n):
 for j in n:s.update_flight(.01)
func shot(label):
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/"+label+".png")
func run():
 path=OS.get_environment("SKY_CAPTURE")
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.runway_start=false
 s.sound=false
 s.choose(2)
 s.launch()
 s.elapsed=10.
 await process_frame
 for view in [0,1,2,3,4,5]:
  s.launch()
  s.elapsed=10.
  s.set_view(view)
  s.notice_time=0.
  step(2)
  s.game.key(KEY_L)
  step(24)
  var gfx=s.game.shots[0].visual
  check(gfx.body!=null and gfx.plume.visible and gfx.plume.scale.z>.2,"3D projectile")
  await shot("launch"+str(view))
  step(5)
  await shot("trail"+str(view))
  step(147)
  s.game.key(KEY_G)
  step(3)
  if s.game.shots.is_empty():check(false,"shot missing");continue
  var bolt=s.game.shots[0].visual
  check(s.jet.to_local(bolt.beam.global_position).z<s.jet.get_node("Body").get_aabb().position.z,"pulse front "+str(view))
  await shot("pulse"+str(view))
 for view in [2,3,0]:
  for stunt in ["眼镜蛇","落叶飘"]:
   s.launch()
   s.elapsed=10.
   s.set_view(view)
   step(1)
   var start=s.camera.fov
   s.start_stunt(stunt)
   for i in 130:
    s.update_flight(.05)
    check(s.view==view,"view changed")
    if view in [2,3]:
     check(s.pos.distance_to(s.camera.position)<.1 and not s.jet.visible and s.cockpit.visible==(view==2) and is_equal_approx(s.camera.fov,start),"perspective changed "+str(i))
     check(s.jet.basis.z.dot(s.camera.basis.z)>.98,"orientation")
    if i==43:await shot(("cobra" if stunt=="眼镜蛇" else "leaf")+str(view))
   check(not s.stunt,"end")
 print("Visual tests: ",failures)
 quit(0 if failures.is_empty() else 1)

