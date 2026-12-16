extends SceneTree
var s
func _initialize():call_deferred("go")
func go():
 var path=OS.get_environment("SKY_CAPTURE")
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.runway_start=false
 s.sound=false
 s.choose(0)
 s.mode=2
 s.launch()
 s.set_view(0)
 s.update_flight(.05)
 s.game.wave=3
 s.game.count=8
 s.elapsed=146.32
 var last=s.game.targets[0]
 for e in s.game.targets.slice(1):e.o.hide()
 s.game.targets=[last]
 s.game.pop(last)
 s.update_flight(.01)
 for i in 816:
  if i==205:s.set_view(2)
  if i==313:s.set_view(0)
  if i==415:s.start_roll(-1)
  s._process(1./24.)
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(path+"/f%04d.jpg"%i,.95)
 print("Homecoming captured ",s.victory.summary)
 quit()
