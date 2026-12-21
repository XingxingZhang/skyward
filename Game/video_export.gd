extends Node
# Render at fixed timestamps without the playback controls. One frame is in
# transit at a time, so long matches never require a folder of raw images.
const FPS=30
const SIZE=Vector2i(1280,720)
const HELPER="Skyward-Encoder.exe"
var sim
var busy=false
var cancelled=false
var progress=0.
var title=""
var message=""
var path=""
var pipe={}
var shot_offsets=[0,0]
var impact_offset=0

func encoder_path():
 var folder=OS.get_executable_path().get_base_dir()
 if OS.has_feature("editor"):folder=ProjectSettings.globalize_path("res://").path_join("../Windows").simplify_path()
 return folder.path_join(HELPER)

func folder():
 if OS.has_feature("editor") and "--video-check" in OS.get_cmdline_user_args() and OS.has_environment("SKY_CAPTURE"):
  return OS.get_environment("SKY_CAPTURE")
 return OS.get_system_dir(OS.SYSTEM_DIR_MOVIES).path_join("Skyward II")

func dismiss():
 message=""
 sim.ui.taps.clear()
 sim.ui.queue_redraw()

func cancel():
 if busy:cancelled=true

func _exit_tree():
 if not pipe.is_empty():pipe.stdio.close()

func begin(whole):
 var r=sim.reel
 if busy or r.active or not (sim.victory.summary or sim.dialog=="end"):return
 if (whole and not r.available()) or (not whole and r.clips.is_empty()):return
 title="完整录像" if whole else "精彩瞬间"
 path=""
 message=""
 var dir=folder()
 if not FileAccess.file_exists(encoder_path()):
  message="缺少视频组件，请完整解压游戏后重试。"
  return
 if dir.is_empty() or DirAccess.make_dir_recursive_absolute(dir)!=OK:
  message="无法创建视频文件夹，请检查写入权限。"
  return
 var date=Time.get_datetime_string_from_system().replace(":","-").replace("T","_")
 var stem=dir.path_join("%s_%s_%s"%[date,sim.names[sim.selected],title])
 var target=stem+".mp4"
 var suffix=1
 while FileAccess.file_exists(target) or FileAccess.file_exists(target+".partial.mp4"):
  suffix+=1
  target=stem+"_%d.mp4"%suffix
 var frames=ceili((r.duration()+1. if whole else r.clips.size()*r.LENGTH)*FPS)
 var disk=DirAccess.open(dir)
 if not disk or (disk.get_space_left()>0 and disk.get_space_left()<frames*33000+4194304):
  message="视频文件夹空间不足，请腾出空间后重试。"
  return
 pipe=OS.execute_with_pipe(encoder_path(),[target])
 if pipe.is_empty():
  message="无法启动视频组件，请检查游戏安装。"
  return
 busy=true
 cancelled=false
 progress=0.
 shot_offsets=[0,0]
 impact_offset=0
 sim.ui.taps.clear()
 sim.ui.queue_redraw()
 var ok=r.start(whole)
 if ok:
  sim.voice.volume_db=-80.
  sim.departure.wheel_sound.volume_db=-80.
  ok=await render_movie(r,frames)
  r.leave()
 pipe.stdio.close()
 # Closing stdin on cancellation also tells the encoder to discard its partial file.
 while OS.is_process_running(pipe.pid):await get_tree().process_frame
 pipe={}
 busy=false
 sim.ui.taps.clear()
 if ok and FileAccess.file_exists(target):
  path=target
  message="已保存到「视频 / Skyward II」"
 elif not cancelled:
  message="导出失败，请检查磁盘空间和 Windows 媒体组件。"
 sim.ui.queue_redraw()

func write_header(r,frames):
 var out=pipe.stdio
 out.store_32(frames)
 out.store_32(2 if sim.mode==3 else int(not r.full))
 for wave in [sim.voice.stream,sim.shot_sounds[0],sim.shot_sounds[1],r.bloom_audio.stream,r.music.stream]:
  if wave.format!=AudioStreamWAV.FORMAT_16_BITS:return false
  var data=wave.data
  out.store_32(data.size())
  if not out.store_buffer(data):return false
 return true

func sound_flags(r,t):
 if sim.mode==3:
  if sim.mission.shot_time<0:return 0
  if r.full:return 8 if ceili(sim.mission.shot_time*FPS)==roundi(t*FPS) else 0
  if r.current.name!="极限撤离":return 0
  var start=r.current.frames.front().time
  var end=r.current.frames.back().time
  return 8 if ceili((sim.mission.shot_time-start)/(end-start)*r.LENGTH*FPS)==roundi(r.phase*FPS) else 0
 if not r.full:
  return 8 if r.current.type=="impact" and is_equal_approx(r.phase,r.PEAK) else 0
 var flags=0
 for i in 2:
  var times=r.shot_tracks[i].times
  while shot_offsets[i]<times.size() and times[shot_offsets[i]]<=t:
   flags|=2<<i
   shot_offsets[i]+=1
 while impact_offset<r.events.size() and r.events[impact_offset].stamp<=t:
  flags|=8
  impact_offset+=1
 return flags

func render_movie(r,frames):
 if not write_header(r,frames):return false
 var view=SubViewport.new()
 view.size=SIZE
 view.world_3d=sim.get_world_3d()
 view.msaa_3d=Viewport.MSAA_2X
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(view)
 var camera=Camera3D.new()
 view.add_child(camera)
 camera.near=r.cam.near
 camera.far=r.cam.far
 camera.current=true
 var hud
 var gray_pass
 if r.full:
  view.size_2d_override=Vector2i(1600,900)
  view.size_2d_override_stretch=true
  if sim.mode==3:gray_pass=sim.mission.create_gray(view)
  hud=sim.UI.new()
  hud.sim=sim
  hud.export_camera=camera
  view.add_child(hud)
  hud.size=Vector2(1600,900)
 var overlay=ColorRect.new()
 overlay.size=Vector2(SIZE)
 view.add_child(overlay)
 var sent=0
 var out=pipe.stdio
 for i in frames:
  if cancelled or not OS.is_process_running(pipe.pid):break
  var t=float(i)/FPS
  if r.full:
   r.phase=minf(t,r.duration())
   r.end_hold=t-r.phase
  else:
   var clip=floori(t/r.LENGTH)
   if r.index!=clip:r.play(clip)
   r.phase=t-clip*r.LENGTH
  r.show_frame()
  camera.global_transform=r.cam.global_transform
  camera.fov=r.cam.fov
  camera.near=r.cam.near
  if gray_pass:sim.mission.shade(gray_pass,r.hud.mission)
  if hud:hud.queue_redraw()
  overlay.color=Color(.01,.025,.045,r.cut) if r.cut>0. else Color(1.,.82,.51,r.flash)
  var mix=r.flight_sound if r.full else Vector4(.48+r.rate*.31,-24.,1.,-80.)
  var flags=sound_flags(r,t)
  await RenderingServer.frame_post_draw
  if cancelled:break
  var image=view.get_texture().get_image()
  if not image or image.get_size()!=SIZE:break
  image.convert(Image.FORMAT_RGBA8)
  for value in [mix.x,mix.y,mix.z,mix.w]:out.store_float(value)
  out.store_32(flags)
  if not out.store_buffer(image.get_data()):break
  sent+=1
  progress=float(sent)/frames
 view.queue_free()
 return sent==frames
