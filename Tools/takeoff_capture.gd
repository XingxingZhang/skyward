extends SceneTree
var s
func _initialize():call_deferred("run")
func run():
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 s.choose(0)
 s.style=1
 var path=OS.get_environment("SKY_CAPTURE")
 s.launch()
 s.set_view(0)
 for j in 213:
  if j==31:s.set_view(2)
  if j==109:s.set_view(0)
  if j==127:s.set_view(5);s.around=1.09
  if j==161:s.set_view(0)
  if j>11 and j<118:s.thrust=minf(1.,s.thrust+.38*.065)
  if j==115:s.stick=Vector2(0,1)
  if j==130:s.stick=Vector2.ZERO
  s._process(.065)
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(path+"/f%03d.jpg"%j,.94)
 print("Airborne ",not s.departing()," altitude ",s.pos.y," dialog ",s.dialog)
 quit()
