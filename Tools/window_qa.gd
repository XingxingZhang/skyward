extends SceneTree
# Requires a real Windows display. Run with -- --test, optionally --video-check
# and SKY_CAPTURE pointing to a scratch directory to test MP4 export.
var sim
var failures=[]

func _initialize():
 call_deferred("run")

func check(ok,description):
 if not ok:failures.append(description)

func minimize_and_restore(label,seconds):
 var cap=Engine.max_fps
 var before=sim.pos
 root.mode=Window.MODE_MINIMIZED
 for i in 5:await process_frame
 check(sim.window_suspended and not RenderingServer.render_loop_enabled,label+" drawing while minimized")
 var progress=sim.movie.progress
 var drawn=Engine.get_frames_drawn()
 var until=Time.get_ticks_msec()+seconds*1000
 while Time.get_ticks_msec()<until:await process_frame
 check(Engine.get_frames_drawn()==drawn,label+" submitted frames")
 check(sim.pos==before and sim.movie.progress==progress,label+" state advanced")
 root.mode=Window.MODE_WINDOWED
 for i in 10:await process_frame
 check(not sim.window_suspended and RenderingServer.render_loop_enabled,label+" restore")
 check(Engine.max_fps==cap and Engine.get_frames_drawn()>drawn,label+" frame cap / redraw")
 print(label," restored at cap ",cap,", progress ",progress)

func run():
 var args=OS.get_cmdline_user_args()
 if OS.get_name()!="Windows" or DisplayServer.get_name()=="headless" or not "--test" in args or not OS.has_feature("editor"):
  print("Use the Windows Godot editor binary with -- --test")
  quit(1)
  return
 sim=load("res://Main.tscn").instantiate()
 root.add_child(sim)
 sim.sound=false
 for i in 8:await process_frame
 await minimize_and_restore("hangar",1)
 sim.choose(7)
 sim.mode=2
 sim.runway_start=false
 sim.launch()
 sim.set_view(0)
 for i in 60:sim.update_flight(.05)
 sim.game.count=9
 sim.victory.begin(sim.pos)
 sim.victory.skip()
 sim.action("pause")
 Engine.max_fps=60
 await minimize_and_restore("paused summary",12)
 sim.action("resume")
 if "--video-check" in args and OS.has_environment("SKY_CAPTURE"):
  sim.action("export_full")
  var until=Time.get_ticks_msec()+30000
  while sim.movie.busy and sim.movie.progress<.15 and Time.get_ticks_msec()<until:await process_frame
  check(sim.movie.busy and sim.movie.progress>0.,"export start")
  await minimize_and_restore("export",2)
  while sim.movie.busy and Time.get_ticks_msec()<until:await process_frame
  check(not sim.movie.busy and FileAccess.file_exists(sim.movie.path),"export completion")
  print("Movie ",sim.movie.path)
  sim.action("dismiss_export")
 check(sim.victory.summary and sim.victory.wins==1,"summary preserved")
 sim.hangar()
 sim.queue_free()
 await process_frame
 await process_frame
 print("Window QA ",failures)
 quit(0 if failures.is_empty() else 1)
