extends SceneTree
var s
var path
var frame=0
func _initialize():call_deferred("run")
func record(n,dt):
 for j in n:
  s._process(dt)
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_jpg(path+"/bay%04d.jpg"%frame,.965)
  frame+=1
func run():
 path=OS.get_environment("SKY_CAPTURE")
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.runway_start=false
 s.sound=false
 s.choose(3)
 s.arrival=0.
 s.mode=2
 await record(26,.04)
 s.action("bay")
 await record(37,.007)
 await record(23,.04)
 s.action("bay")
 await record(33,.0098)
 s.launch()
 s.elapsed=10.
 s.set_view(5)
 s.notice_time=0.
 s.orbit_zoom=.515
 s.orbit_height=-1.35
 s.around=1.31
 await record(12,.022)
 s.game.key(KEY_L)
 await record(102,.0104)
 s.hangar()
 s.choose(0)
 s.launch()
 s.elapsed=10.
 s.set_view(5)
 s.orbit_height=-.78
 s.orbit_zoom=.5
 s.around=-1.25
 s.notice_time=0.
 await record(9,.02)
 s.game.key(KEY_L)
 await record(86,.012)
 print("CAPTURED ",frame)
 quit()
