extends SceneTree
# Run with the editor binary and -- --test. The store reel uses normal gameplay
# camera modes and frame stepping, without a personal save or desktop capture.
var s
var path
var frame_id=0
var dt=1./30.
func _initialize():call_deferred("run")
func setup(id,region,style,mode,view,runway=false):
 if s.state!="menu":s.hangar()
 s.choose(id)
 s.style=style
 s.region=region
 s.mode=mode
 s.runway_start=runway
 s.launch()
 s.set_view(view)
 s.notice_time=0.
 s.ui.show()
func capture(label=""):
 s.ui.queue_redraw()
 await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 assert(im.get_size()==Vector2i(1920,1080))
 if label!="":
  im.save_png(path+"/"+label+".png")
 else:
  im.save_jpg(path+"/frames/F%04d.jpg"%frame_id,.98)
  frame_id+=1
func film(n,picks):
 for j in n:
  if s.dialog!="":
   print("Unexpected stop ",s.dialog," ",s.result)
   quit(1)
   return
  s._process(dt)
  await capture()
  if picks.has(j):await capture(picks[j])
 print("Rendered ",frame_id)
func run():
 if not OS.has_feature("editor") or not "--test" in OS.get_cmdline_user_args():quit(1);return
 path=OS.get_environment("SKY_CAPTURE")
 root.size=Vector2i(1920,1080)
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=true
 s.quality=3
 s.apply_quality()
 s.pc.focus_lost=false
 setup(7,0,0,0,0)
 s.pos=Vector3(0,820,5710)
 s.thrust=.95
 s.stick=Vector2(-.69,-.12)
 await film(30,{22:"isles"})
 s.stick=Vector2(.24,.12)
 s.start_roll(-1)
 await film(60,{21:"roll"})
 setup(0,0,1,0,0,true)
 s.thrust=1.
 for i in 164:s._process(dt)
 s.stick=Vector2(0,1)
 await film(90,{26:"runway",66:"departure"})
 setup(4,1,0,0,5)
 s.pos=Vector3(95,1220,5200)
 s.orbit_zoom=.72
 s.orbit_height=.62
 s.around=-2.73
 s.stick=Vector2(.36,.02)
 await film(30,{22:"tomcat"})
 s.action("sweep")
 await film(60,{39:"wings"})
 setup(0,0,0,1,2)
 s.pos=Vector3(0,620,6160)
 s.thrust=.83
 await film(90,{12:"cockpit",22:"gate"})
 setup(7,1,0,1,0)
 s.pos=Vector3(0,620,4880)
 s.gate=1
 s.thrust=.75
 await film(90,{16:"course",33:"rings"})
 setup(3,0,1,0,0)
 s.pos=Vector3(140,1170,5070)
 s.start_stunt("眼镜蛇")
 await film(90,{46:"cobra",70:"stunt"})
 setup(4,1,0,2,2)
 s.game.key(KEY_J)
 await film(30,{18:"duel"})
 s.game.key(KEY_K)
 await film(30,{18:"action"})
 s.set_view(0)
 s.game.key(KEY_J)
 s.game.key(KEY_K)
 await film(60,{28:"burst"})
 setup(7,1,1,0,5)
 s.pos=Vector3(-30,1880,5110)
 s.around=1.77
 s.orbit_height=.42
 s.orbit_zoom=.69
 s.stick=Vector2(-.43,.24)
 await film(90,{13:"dusk",68:"evening"})
 setup(0,1,0,0,0)
 s.pos=Vector3(220,910,4970)
 s.stick=Vector2(.54,-.3)
 await film(90,{31:"fjord",59:"summit"})
 setup(3,0,2,0,0)
 s.pos=Vector3(10,513,5230)
 s.stick=Vector2(-.34,-.11)
 await film(60,{45:"night"})
 setup(7,0,0,0,5)
 s.pos=Vector3(-120,1060,3930)
 s.orbit_zoom=.73
 s.orbit_height=.6
 s.around=2.15
 await film(90,{39:"coast"})
 print("Capture finished ",frame_id)
 s.voice.stop()
 s.cue.stop()
 s.departure.wheel_sound.stop()
 s.queue_free()
 await process_frame
 await process_frame
 quit()
