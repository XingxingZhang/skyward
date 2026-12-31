extends RefCounted
# Standard Godot joypad events also accept a Steam Input gamepad layout.
const CAPS=[60,90,120,144,0]
const ROOT="user://steam"
const PROGRESS=["best","runway_best"]
var sim
var steam=false
var testing=false
var device=-1
var active=false
var focus=""
var context=""
var axes={}
var held={}
var volume=8
var cap=0
var deadzone=3
var invert=false
var save_error=false
var unreadable=false
var focus_lost=false

func setup(p):
 sim=p
 var args=OS.get_cmdline_user_args()
 testing="--tour" in args or "--test" in args or "--shots" in args
 steam=OS.has_feature("steam_pc") or (OS.has_feature("editor") and "--steam-qa" in args)
 if not testing:
  if steam:read_profile(ROOT,p.opt)
  else:p.opt.load("user://pilot.cfg")
 volume=clampi(p.opt.get_value("pc","volume",8),0,10)
 cap=clampi(p.opt.get_value("pc","cap",0),0,CAPS.size()-1)
 deadzone=clampi(p.opt.get_value("pc","deadzone",3),1,6)
 invert=p.opt.get_value("pc","invert",false)
 if not testing:
  apply()
  if p.opt.get_value("pc","fullscreen",false):p.get_window().mode=Window.MODE_FULLSCREEN
 Input.joy_connection_changed.connect(connection)

func apply():
 Engine.max_fps=CAPS[cap]
 AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,volume*.10)))

func read_profile(root,settings):
 settings.load(root+"/device.cfg")
 var progress=ConfigFile.new()
 if progress.load(root+"/progress.cfg")!=OK:
  if FileAccess.file_exists(root+"/progress.cfg"):
   unreadable=true
   save_error=true
   push_warning("Could not load flight progress. Keeping the existing file.")
  return
 for section in progress.get_sections():
  for field in progress.get_section_keys(section):
   if section=="honors" or (section=="game" and field in PROGRESS):
    settings.set_value(section,field,progress.get_value(section,field))

func write_profile(root,settings):
 if unreadable:return false
 if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(root))!=OK:return false
 var progress=ConfigFile.new()
 var local=ConfigFile.new()
 for section in settings.get_sections():
  for field in settings.get_section_keys(section):
   var cloud=section=="honors" or (section=="game" and field in PROGRESS)
   var dest=progress if cloud else local
   dest.set_value(section,field,settings.get_value(section,field))
 for pair in [[local,"device.cfg"],[progress,"progress.cfg"]]:
  var file=root+"/"+pair[1]
  if pair[0].save(file+".tmp")!=OK:return false
  if DirAccess.rename_absolute(ProjectSettings.globalize_path(file+".tmp"),ProjectSettings.globalize_path(file))!=OK:return false
 return true

func save():
 if testing:return
 sim.opt.set_value("pc","cap",cap)
 sim.opt.set_value("pc","volume",volume)
 sim.opt.set_value("pc","deadzone",deadzone)
 sim.opt.set_value("pc","invert",invert)
 sim.opt.set_value("pc","fullscreen",sim.get_window().mode==Window.MODE_FULLSCREEN)
 if steam:save_error=not write_profile(ROOT,sim.opt)
 else:save_error=sim.opt.save("user://pilot.cfg")!=OK
 if save_error:push_warning("Could not save settings or flight progress.")

func clear_input():
 axes.clear()
 held.clear()

func connection(id,connected):
 if connected or device!=id:return
 clear_input()
 active=false
 device=-1
 if sim.reel.active:
  sim.reel.paused=true
  sim.reel.audio()
 elif sim.state=="flying" and sim.dialog=="" and not sim.movie.busy and not sim.victory.summary:
  sim.action("pause")

func display_text(id,text):
 if not active:return text
 if id=="start" and sim.state=="menu" and sim.mode==sim.DOGFIGHT:return "开始狗斗    ≡"
 return {"start":"开始飞行    ≡" if sim.state=="menu" and not sim.runway_start else "进入跑道    ≡" if sim.state=="menu" else "重新飞行",
  "settings":"游戏设置","exit":"退出   B","view":sim.views[sim.view]+"   Y","pause":"暂停   ≡",
  "honors":"飞行荣誉","blur":"动态模糊  "+("开" if sim.motion_blur else "关"),
  "full":"切换全屏","bay":"关闭弹舱" if sim.examining else "查看弹舱","reset":"复位",
  "paint":sim.paints[sim.paint]+"   X","departure":("跑道起飞" if sim.runway_start else "空中开局")+"   Y",
  "left":"LB   左滚","right":"RB   右滚","skip":"跳过演出   视图键","recording":"完整录像   X",
  "replay":"精彩瞬间   Y","continue":"继续飞行","back":"返回机库   B",
  "reel_pause":"继续   A" if sim.reel.paused else "暂停   A","reel_exit":"结束回放   B",
  "cancel_export":"取消导出   B","dismiss_export":"返回结算   B"}.get(id,text)

func adjust(name,step=1):
 match name:
  "pc_volume":volume=clampi(volume+step,0,10)
  "pc_fps":cap=posmod(cap+step,CAPS.size())
  "pc_dead":deadzone=clampi(deadzone+step,1,6)
  "pc_invert":invert=not invert
  "pc_quality":
   sim.quality=posmod(sim.quality+step,sim.levels.size())
   sim.apply_quality()
  "pc_blur":sim.motion_blur=not sim.motion_blur
  "pc_full":
   var win=sim.get_window()
   win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
  _:return
 apply()
 sim.save_options()

func context_name():
 if sim.movie.busy:return "encoding"
 if sim.movie.message!="":return "saved"
 if sim.reel.active:return "reel"
 if sim.dialog!="":return sim.dialog
 if sim.state=="menu":return "clean" if sim.ui.clean else "menu"
 if sim.victory.summary:return "summary"
 if sim.victory.active:return "parade"
 return "flight"

func sync_focus():
 var now=context_name()
 if context!=now:
  focus={"menu":"start","clean":"clean","settings":"pc_quality","pause":"resume","end":"start",
   "confirm_exit":"cancel_exit","summary":"continue","saved":"dismiss_export","encoding":"cancel_export"}.get(now,"dismiss")
  context=now
 var taps=sim.ui.taps
 if not taps.has(focus) and not taps.is_empty():focus=taps.keys()[0]

func navigate(dir):
 sync_focus()
 var taps=sim.ui.taps
 if not taps.has(focus):return
 if context=="settings" and focus.begins_with("pc_") and dir.x!=0.:
  adjust(focus,int(dir.x))
  return
 var p=taps[focus].get_center()
 var best=INF
 var pick=focus
 for id in taps:
  var delta=taps[id].get_center()-p
  var forward=delta.dot(dir)
  if forward<1.:continue
  var side=absf(delta.cross(dir))
  var score=forward+side*2.8+side*side/forward
  if score<best:
   best=score
   pick=id
 focus=pick

func activate():
 sync_focus()
 if not sim.ui.taps.has(focus):return
 if focus=="clean":sim.ui.clean=not sim.ui.clean
 else:sim.action(focus)

func direction(b):
 return {JOY_BUTTON_DPAD_LEFT:Vector2.LEFT,JOY_BUTTON_DPAD_RIGHT:Vector2.RIGHT,
  JOY_BUTTON_DPAD_UP:Vector2.UP,JOY_BUTTON_DPAD_DOWN:Vector2.DOWN}.get(b,Vector2.ZERO)

func press(b):
 var now=context_name()
 if now=="encoding" or now=="saved":
  if b==JOY_BUTTON_B:sim.action("cancel_export" if now=="encoding" else "dismiss_export")
  elif b==JOY_BUTTON_A:activate()
  elif direction(b)!=Vector2.ZERO:navigate(direction(b))
  return
 if now=="reel":
  var keys={JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_START:KEY_SPACE,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_H,JOY_BUTTON_Y:KEY_C,
   JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN}
  if keys.has(b):sim.reel.control(keys[b])
  return
 if now=="flight" and sim.mode==sim.DOGFIGHT:
  match b:
   JOY_BUTTON_START:sim.action("pause")
   JOY_BUTTON_Y:sim.action("view")
   JOY_BUTTON_LEFT_SHOULDER:sim.dog.start_move(1,-1.)
   JOY_BUTTON_RIGHT_SHOULDER:sim.dog.start_move(1,1.)
   JOY_BUTTON_DPAD_UP:sim.dog.start_move(3)
   JOY_BUTTON_DPAD_DOWN:sim.dog.start_move(4)
   JOY_BUTTON_DPAD_LEFT:sim.dog.start_move(2)
   JOY_BUTTON_DPAD_RIGHT:sim.dog.start_move(5)
   JOY_BUTTON_X:sim.dog.handle_key(KEY_R)
   JOY_BUTTON_A:sim.dog.handle_key(KEY_K)
   JOY_BUTTON_B:sim.dog.handle_key(KEY_X)
  return
 if now in ["flight","parade"]:
  match b:
   JOY_BUTTON_START:sim.action("pause")
   JOY_BUTTON_Y:if not sim.stunt:sim.action("view")
   JOY_BUTTON_LEFT_SHOULDER:sim.action("left")
   JOY_BUTTON_RIGHT_SHOULDER:sim.action("right")
   JOY_BUTTON_BACK:if now=="parade":sim.action("skip")
   JOY_BUTTON_DPAD_UP:sim.action("cobra")
   JOY_BUTTON_DPAD_DOWN:sim.action("leaf")
   JOY_BUTTON_DPAD_LEFT:if sim.selected==4 and now=="flight":sim.action("sweep")
   JOY_BUTTON_X,JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_DPAD_RIGHT:
    if now=="flight" and not sim.departing() and sim.mode!=1 and not sim.stunt:
     sim.game.key({JOY_BUTTON_X:KEY_J,JOY_BUTTON_A:KEY_K,JOY_BUTTON_B:KEY_F,JOY_BUTTON_DPAD_RIGHT:KEY_L}[b])
  return
 if direction(b)!=Vector2.ZERO:
  navigate(direction(b))
  return
 if b==JOY_BUTTON_A:activate();return
 if b==JOY_BUTTON_B:
  match now:
   "pause":sim.action("resume")
   "settings","help","honors":sim.action("dismiss")
   "confirm_exit":sim.action("cancel_exit")
   "end","summary":sim.action("back")
   "clean":sim.ui.clean=false
   "menu":
    if sim.examining:sim.inspect_bay(false)
    else:sim.action("exit")
  return
 if now=="menu":
  match b:
   JOY_BUTTON_START:sim.action("start")
   JOY_BUTTON_BACK:sim.action("settings")
   JOY_BUTTON_LEFT_SHOULDER:sim.choose(sim.selected-1)
   JOY_BUTTON_RIGHT_SHOULDER:sim.choose(sim.selected+1)
   JOY_BUTTON_X:sim.action("paint")
   JOY_BUTTON_Y:sim.action("difficulty" if sim.mode==sim.DOGFIGHT else "departure")
 elif now=="pause" and b==JOY_BUTTON_START:sim.action("resume")
 elif now in ["summary","end"]:
  if b==JOY_BUTTON_X and sim.reel.available():sim.action("recording")
  if b==JOY_BUTTON_Y and not sim.reel.clips.is_empty():sim.action("replay")

func handle(e):
 if e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length()>2.):
  active=false
  return false
 if not (e is InputEventJoypadButton or e is InputEventJoypadMotion):return false
 if focus_lost:return true
 if e is InputEventJoypadMotion and absf(e.axis_value)<deadzone*.05:
  if device==e.device:axes[e.axis]=0.
  return true
 if device!=e.device:
  clear_input()
  device=e.device
 active=true
 if e is InputEventJoypadMotion:axes[e.axis]=e.axis_value
 else:
  held[e.button_index]=e.pressed
  if e.pressed:press(e.button_index)
 return true

func axis(id):
 var v=axes.get(id,0.)
 var dz=deadzone*.05
 return signf(v)*clampf((absf(v)-dz)/(1.-dz),0.,1.)

func value(k):
 if device<0 or focus_lost:return 0.
 match k:
  KEY_A:return maxf(0.,-axis(JOY_AXIS_LEFT_X))
  KEY_D:return maxf(0.,axis(JOY_AXIS_LEFT_X))
  KEY_DOWN:return maxf(0.,axis(JOY_AXIS_LEFT_Y)*(-1. if invert else 1.))
  KEY_UP:return maxf(0.,axis(JOY_AXIS_LEFT_Y)*(1. if invert else -1.))
  KEY_W:return maxf(0.,axis(JOY_AXIS_TRIGGER_RIGHT))
  KEY_S:return maxf(0.,axis(JOY_AXIS_TRIGGER_LEFT))
  KEY_SPACE:return float(held.get(JOY_BUTTON_BACK,false)) if sim.mode==sim.DOGFIGHT else 0.
  KEY_G:return float(held.get(JOY_BUTTON_RIGHT_STICK,false))
  KEY_SHIFT:return float(held.get(JOY_BUTTON_LEFT_STICK,false))
  KEY_Z:return float(held.get(JOY_BUTTON_LEFT_SHOULDER,false))
  KEY_X:return float(held.get(JOY_BUTTON_RIGHT_SHOULDER,false))
 return 0.

func look(dt):
 if not active or device<0 or focus_lost or sim.dialog!="" or sim.reel.active or sim.victory.summary:return
 var v=Vector2(axis(JOY_AXIS_RIGHT_X),axis(JOY_AXIS_RIGHT_Y))
 if sim.state=="menu":
  if v!=Vector2.ZERO:sim.auto_spin=false
  var factor=exp((value(KEY_S)-value(KEY_W))*dt)
  if sim.examining:
   sim.bay.azimuth-=v.x*dt*2.
   sim.bay.elevation=clampf(sim.bay.elevation+v.y*dt*1.2,-1.556,.05)
   sim.bay.zoom=clampf(sim.bay.zoom*factor,.61,2.2)
  else:
   sim.az-=v.x*dt*2.
   sim.elevation=clampf(sim.elevation+v.y*dt*1.2,-.075,1.54)
   sim.zoom=clampf(sim.zoom*factor,.56,1.6)
 elif sim.view==5:
  sim.around-=v.x*dt*2.
  sim.orbit_height=clampf(sim.orbit_height-v.y*dt*1.4,-1.85,1.7)
 else:sim.look=sim.look.lerp(v*Vector2(1.36,.72),1.-exp(-dt*16.))
