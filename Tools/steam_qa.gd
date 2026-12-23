extends SceneTree
var s
var errors=[]
var capture_path
func _initialize():call_deferred("run")
func check(ok,label):
 if not ok:errors.append(label)
func press(id):
 for down in [true,false]:
  var e=InputEventJoypadButton.new()
  e.button_index=id
  e.device=11
  e.pressed=down
  s._input(e)
func move(id,value):
 var e=InputEventJoypadMotion.new()
 e.device=11
 e.axis=id
 e.axis_value=value
 s._input(e)
func snap(label):
 if DisplayServer.get_name()=="headless":return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 if capture_path!="":root.get_texture().get_image().save_png(capture_path+"/"+label+".png")

func run():
 if not OS.has_feature("editor") or not "--test" in OS.get_cmdline_user_args():
  quit(1)
  return
 capture_path=OS.get_environment("SKY_CAPTURE")
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 var pc=s.pc
 pc.focus_lost=false
 check(pc.steam and pc.testing,"test profile")
 var data=ConfigFile.new()
 data.set_value("game","quality",3)
 data.set_value("game","best",75.2)
 data.set_value("honors","wins",5)
 data.set_value("pc","cap",2)
 var dest="user://qa-"+str(Time.get_ticks_usec())
 check(pc.write_profile(dest,data),"first save")
 data.set_value("honors","wins",7)
 check(pc.write_profile(dest,data),"replace")
 var loaded=ConfigFile.new()
 pc.read_profile(dest,loaded)
 check(loaded.get_value("honors","wins",0)==7 and loaded.get_value("pc","cap",0)==2,"profile restored")
 var c=ConfigFile.new()
 check(c.load(dest+"/progress.cfg")==OK and not c.has_section("pc") and not c.has_section_key("game","quality"),"progress scope")
 c.clear()
 check(c.load(dest+"/device.cfg")==OK and not c.has_section("honors") and not c.has_section_key("game","best"),"device scope")
 for file in ["progress.cfg","device.cfg"]:
  DirAccess.remove_absolute(ProjectSettings.globalize_path(dest+"/"+file))
 DirAccess.remove_absolute(ProjectSettings.globalize_path(dest))
 await snap("hangar")
 press(JOY_BUTTON_RIGHT_SHOULDER)
 check(s.selected==1,"switch plane")
 press(JOY_BUTTON_BACK)
 check(s.dialog=="settings","open settings")
 await snap("settings")
 if DisplayServer.get_name()!="headless":
  var prev=s.quality
  press(JOY_BUTTON_DPAD_RIGHT)
  check(s.quality==posmod(prev+1,4),"focus change")
  press(JOY_BUTTON_DPAD_DOWN)
  check(pc.focus=="pc_full","move focus")
 press(JOY_BUTTON_B)
 check(s.dialog=="","dismiss settings")
 press(JOY_BUTTON_B)
 check(s.dialog=="confirm_exit","confirm before exit")
 press(JOY_BUTTON_B)
 check(s.dialog=="","keep playing")
 s.mode=2
 s.runway_start=false
 press(JOY_BUTTON_START)
 check(s.state=="flying","launch")
 move(JOY_AXIS_LEFT_X,.064)
 check(pc.value(KEY_D)==0.,"deadzone")
 move(JOY_AXIS_TRIGGER_RIGHT,.92)
 move(JOY_AXIS_LEFT_X,-.9)
 move(JOY_AXIS_LEFT_Y,.9)
 move(JOY_AXIS_RIGHT_X,.8)
 for j in 8:s._process(.03)
 check(s.bank>.12 and s.pitch>0. and s.thrust>.56 and s.look.x>.1,"analog")
 press(JOY_BUTTON_Y)
 check(s.view==3,"camera")
 press(JOY_BUTTON_X)
 check(s.game.lock>=0,"action")
 press(JOY_BUTTON_START)
 check(s.dialog=="pause","pause")
 press(JOY_BUTTON_START)
 pc.connection(11,false)
 check(s.dialog=="pause" and pc.device==-1 and pc.axes.is_empty(),"disconnect")
 press(JOY_BUTTON_START)
 for i in 35:s._process(.04)
 s.finish("测试")
 check(s.reel.active,"reel started")
 press(JOY_BUTTON_A)
 check(s.reel.paused,"replay paused")
 press(JOY_BUTTON_B)
 press(JOY_BUTTON_X)
 check(s.reel.active and s.reel.full,"recording")
 press(JOY_BUTTON_B)
 press(JOY_BUTTON_B)
 check(s.state=="menu" and s.dialog=="","back")
 print("PC QA ",errors)
 s.voice.stop()
 s.departure.wheel_sound.stop()
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
