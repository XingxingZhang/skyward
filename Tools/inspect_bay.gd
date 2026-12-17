extends SceneTree
var s
var path
func _initialize():call_deferred("run")
func snap(label):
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
 s.sound=false
 s.runway_start=false
 s.victory.medal_mask=31
 s.mode=2
 for i in [3,0,1,6,7,8]:
  s.choose(i)
  s.arrival=0.
  s._process(.03)
  if i==3:await snap("f22")
  s.action("bay")
  s._process(0.)
  await snap("closed"+str(i))
  for j in 5:s._process(.06)
  await snap("open"+str(i))
  s.bay.elevation=-.51
  s.bay.azimuth=.9
  s._process(.02)
  await snap("side"+str(i))
 s.choose(3)
 s.mode=0
 s.launch()
 s.set_view(5)
 s.around=.89
 s.orbit_height=-.68
 s.game.key(KEY_L)
 for i in 110:
  s._process(.01)
  if i in [9,22,34,47,73,95]:await snap("fire"+str(i))
 print("INSPECT END")
 quit()
