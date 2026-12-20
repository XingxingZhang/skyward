extends SceneTree
var s
var r
var states=[]
var errors=[]
var folder
var render
func _initialize():call_deferred("run")
func check(ok,msg):
 if not ok:
  errors.append(msg)
  print("FAILED ",msg)
func frame(name):
 if not render:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 if folder!="":root.get_texture().get_image().save_png(folder+"/"+name+".png")
func remember(name):
 s._process(.05)
 var target=-1 if s.game.lock<0 else s.game.targets[s.game.lock].model
 states.append({"name":name,"at":r.duration(),"eye":s.camera.global_transform,"fov":s.camera.fov,
  "view":s.view,"speed":s.speed,"thrust":s.thrust,"count":s.game.count,"target":target,
  "warn":s.game.warn,"shield":s.game.shield,"ammo":s.game.ammo,"pilot":s.cockpit.global_transform})
 await frame(name+"_live")
func run():
 render=DisplayServer.get_name()!="headless"
 folder=OS.get_environment("SKY_CAPTURE")
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 r=s.reel
 s.choose(7)
 s.mode=2
 s.runway_start=false
 s.launch()
 s.set_view(2)
 s.game.key(KEY_J)
 s.thrust=.83
 s.stick=Vector2(.43,.15)
 for j in 10:s._process(.05)
 await remember("cockpit")
 s.game.key(KEY_F)
 s.game.key(KEY_K)
 await remember("shield")
 s.look=Vector2(.41,.09)
 await remember("look")
 for j in 9:s._process(.05)
 await remember("trail")
 for j in 16:s._process(.05)
 s.stick=Vector2.ZERO
 s.game.key(KEY_J)
 for id in [0,1,3,4,5,2]:
  s.set_view(id)
  s._process(.008)
  check(r.recording.back().hud.view==id,"sample on camera cut")
  await remember("view"+str(id))
 for j in 80:
  if s.game.warn>0.:break
  s._process(.05)
 await remember("warning")
 s.set_view(0)
 s.start_roll(1)
 for j in 8:s._process(.05)
 await remember("roll")
 s.set_view(2)
 s._process(.05)
 s.finish("测试结束")
 check(r.active and not r.full and not r.original_view,"highlights start in cinematic view")
 r.control(KEY_C)
 check(not s.cockpit.visible and r.lead.visible and r.hud.is_empty(),"no cockpit or reticle in highlights")
 r.leave()
 var final_pos=s.pos
 var final_eye=s.camera.global_transform
 var final_pilot=s.cockpit.global_transform
 var final_count=s.game.count
 check(r.start(true) and r.original_view,"full replay starts in recorded view")
 r.control(KEY_H) # Keep the transport hidden even if the mouse moves during QA.
 states.reverse()
 for item in states:
  r.seek(item.at)
  check(r.cam.global_transform.is_equal_approx(item.eye) and r.cam.fov==item.fov,item.name+" camera")
  check(s.cockpit.visible==(item.view==2) and r.lead.visible==(item.view not in [2,3]),item.name+" visible")
  check(r.hud.view==item.view and is_equal_approx(r.hud.speed,item.speed) and is_equal_approx(r.hud.thrust,item.thrust),item.name+" readings")
  check(r.hud.game.warn==item.warn and r.hud.game.shield==item.shield,item.name+" warnings")
  check(r.hud.game.count==item.count and r.hud.game.ammo==item.ammo,item.name+" score")
  var lock=r.hud.game.lock
  check((-1 if lock<0 else r.hud.game.targets[lock].model)==item.target,item.name+" marker")
  if item.name=="roll":check(r.original_vapor.visible,"roll trails")
  if item.view==2:check(s.cockpit.global_transform.is_equal_approx(item.pilot),item.name+" cockpit")
  await frame(item.name+"_replay")
  if render:check(s.ui.taps.is_empty(),"inert recorded buttons")
 r.control(KEY_C)
 check(not r.original_view and r.lead.visible and not s.cockpit.visible,"external follow")
 r.control(KEY_C)
 check(r.original_view and s.cockpit.visible and not r.lead.visible,"cockpit restored")
 r.leave()
 check(s.camera.current and s.pos==final_pos and s.game.count==final_count and s.dialog=="end","restore game")
 check(s.camera.global_transform==final_eye and s.cockpit.global_transform.is_equal_approx(final_pilot),"restore camera")
 if render and "--video-check" in OS.get_cmdline_user_args() and folder!="":
  s.action("export_full")
  while s.movie.busy:await process_frame
  check(s.movie.path!="","video")
  print("Export ",s.movie.path)
  s.movie.dismiss()
 s.hangar()
 s.queue_free()
 await process_frame
 await process_frame
 print("POV QA ",errors)
 quit(0 if errors.is_empty() else 1)
