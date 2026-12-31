extends SceneTree
var s
var folder=""
var failures=[]

func _initialize():call_deferred("run")

func check(ok,what):
 if not ok:
  print("FAILED ",what)
  failures.append(what)

func step(frames):
 for i in frames:s._process(.025)

func shot(label):
 if folder=="":return
 s.ui.queue_redraw()
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/"+label+".png")

func run():
 if DisplayServer.get_name()!="headless":folder=OS.get_environment("SKY_CAPTURE")
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 if "--f18-preview" in OS.get_cmdline_user_args():check(s.selected==5,"preview")
 else:s.choose(5)
 s.arrival=0.
 s.quality=2
 s.apply_quality()
 step(2)
 var body=s.jet.get_node("Body")
 var gear=s.jet.get_node("Gear")
 var burn=s.jet.get_node("Burn")
 var bounds=body.get_aabb()
 check(absf(bounds.size.z-18.6)<.25 and absf(bounds.size.x-13.39)<.12,"outline")
 check(gear.visible and not burn.visible and s.crew.size()==4 and not s.bay,"hangar rig")
 check(burn.get_child_count()==2,"two engines")
 for light in burn.get_children():
  check(light.position.distance_to(Vector3(signf(light.position.x)*.63,-.102,8.263))<.012,"exhaust centers")
 await shot("hangar")
 s.ui.clean=true
 s.elevation=.26
 step(2)
 await shot("low")
 for i in 5:
  s.paint=i
  s.set_finish()
  var paints=0
  var clear=0
  for k in body.mesh.get_surface_count():
   var m=body.get_active_material(k)
   if m.albedo_texture:paints+=1
   if m.albedo_color.a<.97:clear+=1
  check(paints==3 and clear==1,"materials "+str(i))
  if i==4:await shot("black")
 s.paint=0
 s.set_finish()
 s.runway_start=true
 s.launch()
 s.set_view(0)
 step(2)
 check(s.departing() and gear.visible,"runway gear")
 await shot("runway")
 s.hangar()
 s.runway_start=false
 s.mode=0
 s.launch()
 step(4)
 check(not gear.visible and burn.visible,"airborne")
 for i in 6:
  s.set_view(i)
  step(2)
  check(s.camera.global_transform.is_finite() and s.jet.visible==(i not in [2,3]),"view "+str(i))
  if i==0:await shot("chase")
 s.ui.visible=false
 s.jet.show()
 s.pos.y=2980.
 s.jet.position=s.pos
 var shots=[Vector3(-.83,.96,.78),Vector3(-1,.78,-.54),Vector3(0,.045,1),Vector3(-.42,-.94,-.52)]
 for i in shots.size():
  s.camera.position=s.pos+shots[i].normalized()*44.
  s.camera.look_at(s.pos,Vector3.UP)
  s.camera.fov=22.5
  if i<2:s.camera.rotate_object_local(Vector3.BACK,-.3)
  await shot("pass"+str(i))
 s.ui.visible=true
 s.hangar()
 s.mode=2
 s.launch()
 s.game.key(KEY_J)
 s.game.key(KEY_K)
 step(48)
 check(s.game.count==1 and s.game.ammo==3 and s.crew.filter(func(item):return item.visible).size()==3,"arcade release")
 s.hangar()
 s.mode=s.DOGFIGHT
 s.launch()
 s.dog.player.yaw=.27
 step(145)
 check(s.dog.player.lock_time>=s.dog.LOCK,"dogfight lock")
 s.dog.request_missile()
 step(26)
 check(s.dog.player.missiles==3 and s.game.ammo==3,"dogfight release")
 s.finish("QA")
 check(s.reel.start(true),"full replay")
 s.reel.seek(4.)
 check(s.reel.lead.get_node("Body").get_aabb().size.is_equal_approx(bounds.size),"replay shell")
 s.reel.leave()
 s.hangar()
 s.choose(0)
 s.mode=2
 s.launch()
 check(s.game.targets.any(func(t):return t.model==5 and t.o.visible),"F-18 opponent")
 s.hangar()
 print("F-18 QA ",failures)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if failures.is_empty() else 1)
