extends SceneTree
var s
var folder=""
var label="after"
var errors=[]
func _initialize():call_deferred("run")
func check(ok,item):
 if not ok:errors.append(item)
func shot(name):
 if folder=="":return
 s.ui.queue_redraw()
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/"+label+"-"+name+".png")

func run():
 if DisplayServer.get_name()!="headless":folder=OS.get_environment("SKY_CAPTURE")
 if "--before" in OS.get_cmdline_user_args():label="before"
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 s.quality=1
 s.apply_quality()
 s.runway_start=false
 for id in [5,1,2]:
  s.choose(id)
  s.arrival=0.
  s.paint=0
  s.set_finish()
  s._process(.016)
  if id in [1,2]:
   var body=s.jet.get_node("Body")
   var gray=0
   for slot in body.mesh.get_surface_count():
    var mat=body.get_active_material(slot)
    if mat.albedo_texture and mat.albedo_texture.resource_path.contains("factory_%d_"%id):gray+=1
   check(gray==3,"factory finish "+str(id))
   s.paint=1
   s.set_finish()
   for slot in body.mesh.get_surface_count():
    var mat=body.get_active_material(slot)
    if mat.albedo_texture:check(not mat.albedo_texture.resource_path.contains("factory_"),"other livery")
   s.paint=0
   s.set_finish()
  await shot("factory"+str(id))
 s.mode=2
 s.launch()
 s.set_view(0)
 s.yaw=deg_to_rad(277.)
 s.pitch=.33
 s.bank=.97
 s.pos=Vector3(0,2400,4560)
 s.speed=549
 s.game.bank_time=s.yaw
 s.update_flight(.001)
 s.reel.capture(true)
 var west_at=s.reel.duration()
 await shot("west")
 s.world.island.hide()
 s.jet.hide()
 s.game.hide()
 s.ui.hide()
 await shot("sky")
 s.world.island.show()
 s.jet.show()
 s.game.show()
 s.ui.show()
 s.yaw=deg_to_rad(270.)
 s.game.bank_time=s.yaw
 s.pitch=.01
 s.bank=0.
 s.set_view(2)
 s.update_flight(.05)
 check(s.cockpit.displays.size()==4,"three MFD and annunciator")
 check(s.cockpit.displays.all(func(d):return d.get_parent().render_target_update_mode==SubViewport.UPDATE_ALWAYS),"active instruments")
 var cockpit_at=s.reel.duration()
 await shot("cockpit")
 s.look=Vector2(.38,.27)
 s.update_flight(.05)
 await shot("detail")
 s.finish("QA")
 if s.reel.active:s.reel.leave()
 check(s.reel.start(true),"replay")
 s.reel.seek(west_at)
 await shot("replay-west")
 s.reel.seek(cockpit_at)
 check(s.cockpit.visible and s.reel.hud.game.targets.size()==3,"replay contacts")
 await shot("replay-cockpit")
 s.reel.leave()
 s.hangar()
 check(s.cockpit.displays.all(func(d):return d.get_parent().render_target_update_mode==SubViewport.UPDATE_DISABLED),"parked instruments")
 s.mode=s.DOGFIGHT
 s.launch()
 s.set_view(2)
 for i in 92:s._process(.05)
 await shot("dogfight")
 s.finish("QA")
 s.reel.start(true)
 s.reel.seek(4.45)
 await shot("dogfight-replay")
 s.reel.leave()
 s.hangar()
 s.mode=0
 s.runway_start=true
 s.launch()
 s.update_flight(.05)
 await shot("runway")
 s.hangar()
 s.mode=1
 s.runway_start=false
 s.style=2
 s.choose(1)
 s.launch()
 s.set_view(2)
 s.pitch=.11
 s.bank=-.66
 s.update_flight(.016)
 await shot("rings")
 s.hangar()
 print("Flight deck QA ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
