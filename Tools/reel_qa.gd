extends SceneTree
var s
var r
var errors=[]
var path
var render
var filming
func _initialize():call_deferred("run")
func check(ok,msg):
 if not ok:errors.append(msg)
func tick(n):
 for i in n:
  if s.dialog=="" and not r.active:s.update_flight(.05)
func shot(name):
 if not render:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/"+name+".png")
func run():
 render=DisplayServer.get_name()!="headless"
 path=OS.get_environment("SKY_CAPTURE")
 filming="--film" in OS.get_cmdline_user_args()
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.runway_start=false
 s.sound=false
 s.choose(4)
 s.mode=2
 s.style=1
 s.launch()
 r=s.reel
 s.set_view(2)
 tick(18)
 s.start_roll(1)
 tick(36)
 s.action("sweep")
 s.wings(1.4)
 tick(10)
 for i in 25:
  if s.dialog!="" or r.active:break
  if s.game.targets.is_empty():
   tick(32)
   continue
  if s.game.lock<0:s.game.key(KEY_J)
  if s.game.ammo>0:
   s.game.key(KEY_K)
   tick(22)
  else:
   for j in 4:
    s.game.key(KEY_G)
    tick(4)
   tick(9)
 print("Handoff ",s.game.count," / ",s.victory.active," / ",s.elapsed," / ",r.clips.size())
 check(r.active and s.victory.active and s.victory.wins==1,"start")
 check(r.clips.size()==3 and r.clips.back().name=="终局一击","clips")
 if not r.active:
  print("FAILED ",errors)
  quit(1)
  return
 var elapsed=s.elapsed
 var p=s.pos
 var saved=s.view
 for entry in r.clips:print(entry.name," ",entry.at," count ",entry.frames.size())
 if filming:
  s.sound=false
  for j in 324:
   r.index=int(j/108)
   if j%108==0:r.play(r.index)
   r.phase=(j%108)/24.
   r.show_frame()
   s.ui.queue_redraw()
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(path+"/f%04d.jpg"%j,.96)
  print("FILMED ",errors)
  quit()
  return
 r.control(KEY_SPACE)
 var at=r.phase
 s._process(.07)
 check(r.paused and r.phase==at,"pause")
 r.control(KEY_SPACE)
 r.control(KEY_RIGHT)
 check(r.index==1,"next")
 r.control(KEY_LEFT)
 check(r.index==0,"previous")
 for j in 271:
  if r.active:
   check(r.cam.global_transform.is_finite(),"transform")
   if j%90 in [14,30,42,54,66,73,82]:await shot("win"+str(j))
  s._process(.05)
 check(not r.active and s.victory.active and s.victory.t<.2 and s.victory.wins==1,"victory")
 check(p.distance_to(s.pos)<12 and saved==s.view and s.elapsed==elapsed,"restore")
 s.action("skip")
 tick(2)
 await shot("score")
 s.action("replay")
 check(r.active,"again")
 r.control(KEY_ENTER)
 tick(2)
 check(s.victory.summary and s.victory.wins==1 and s.camera.current,"summary restored")
 s.action("continue")
 check(s.mode==0 and not r.active and r.clips.is_empty(),"free")
 tick(15)
 s.hangar()
 s.choose(0)
 s.style=2
 s.mode=2
 s.launch()
 tick(160)
 s.start_stunt("眼镜蛇")
 tick(660)
 print("Defeat ",s.game.hp," ",s.result," ",r.clips.size())
 check(r.active and s.result=="机体损毁","loss")
 if r.active:
  for j in 37:s._process(.05)
  await shot("loss")
  r.control(KEY_ESCAPE)
  check(s.dialog=="end" and s.camera.current,"loss dialog")
  await shot("loss_dialog")
  s.action("replay")
  check(r.active,"loss replay")
  r.control(KEY_ENTER)
 s.action("start")
 check(r.clips.is_empty() and s.game.count==0 and s.camera.current,"restart")
 s.hangar()
 print("Replay tests ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
