extends SceneTree
var s
func _initialize():call_deferred("run")
func run():
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.runway_start=false
 s.sound=false
 s.choose(2)
 var path=OS.get_environment("SKY_CAPTURE")
 var frame=0
 for i in 4:
  s.launch()
  s.set_view(5 if i==0 else 2)
  s.elapsed=10.
  s.around=1.04
  s.notice_time=0.
  if i==2:s.start_stunt("眼镜蛇")
  if i==3:s.start_stunt("落叶飘")
  for j in [37,38,56,64][i]:
   if i<2:
    if j==4:s.game.key(KEY_L)
    if j in [23,27,31,35]:s.game.key(KEY_G)
   s.update_flight([.022,.022,.083,.095][i])
   s.ui.queue_redraw()
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(path+"/f%03d.jpg"%frame,.94)
   frame+=1
 print("Recorded ",frame)
 quit()
