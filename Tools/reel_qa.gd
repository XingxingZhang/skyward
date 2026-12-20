extends SceneTree
var s
var r
var errors=[]
var path
var render
var filming
func _initialize():call_deferred("run")
func check(ok,msg):
 if not ok:errors.append(msg)
func tick(n):
 for i in n:
  if s.dialog=="" and not r.active:s.update_flight(.05)
func shot(name):
 if not render or (not name.begins_with("full_") and "--full-check" in OS.get_cmdline_user_args()):return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/"+name+".png")
func press(key):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=key
 s._input(e)

func check_shot_audio():
 for i in r.shot_tracks.size():
  var track=r.shot_tracks[i]
  check(not track.times.is_empty(),"record shot audio "+str(i))
  if track.times.is_empty():continue
  check(track.player.stream==s.shot_sounds[i],"use live cue "+str(i))
  var at=track.times[0]
  r.seek(at-.05)
  check(track.cursor==0,"seek before cue")
  press(KEY_UP)
  r.update(.02)
  check(track.cursor==0,"not early")
  r.update(.02)
  check(track.cursor==1 and not track.player.playing,"advance muted cue")
  s.sound=true
  r.audio()
  r.seek(at-.05)
  r.update(.04)
  check(track.cursor==1,"cue at playback speed")
  if render:check(track.player.playing,"audible cue")
  press(KEY_SPACE)
  if render:check(track.player.stream_paused,"pause cue")
  r.seek(r.duration())
  check(not track.player.playing and track.cursor==track.times.size(),"no skipped cues")
  press(KEY_SPACE)
  press(KEY_DOWN)
  s.sound=false
  r.audio()
 r.seek(0.)

func check_export(whole,abort=false):
 var key="export_full" if whole else "export_clips"
 var pos=s.pos
 var wins=s.victory.wins
 var result=s.dialog
 await shot("full_export_menu")
 check(s.ui.taps.has(key),"export button")
 if not s.ui.taps.has(key):return
 s.ui.click(s.ui.taps[key].get_center())
 var m=s.movie
 check(m.busy,"start video "+m.message)
 check(r.original_view==whole,"export uses correct camera")
 var tested=false
 while m.busy:
  await process_frame
  s.ui.queue_redraw()
  if m.progress>.05 and not tested:
   tested=true
   if abort:press(KEY_ESCAPE)
   else:await shot("full_progress")
 print("Movie ",m.path," ",m.message," progress ",m.progress)
 check(s.pos==pos and wins==s.victory.wins and result==s.dialog and not r.active and s.camera.current,"restore after export")
 if abort:check(m.path=="" and m.message=="","cancel video")
 else:
  check(m.path!="" and FileAccess.file_exists(m.path),"saved video")
  await shot("full_saved")
  press(KEY_ENTER)

func check_recording(won):
 var label="win" if won else "loss"
 var elapsed=s.elapsed
 var position=s.pos
 var wins=s.victory.wins
 var old_time=s.world.clock
 var clips=r.clips.size()
 var score=s.game.count
 check(r.available() and is_equal_approx(r.duration(),r.record_time),label+" complete duration")
 check(is_equal_approx(r.duration(),elapsed) if won else r.duration()>elapsed,label+" original stunt speed")
 check(r.events.size()==score,label+" events")
 await shot("full_"+label)
 if render:
  check(s.ui.taps.has("recording"),label+" button")
 press(KEY_F)
 check(r.active and r.full and r.phase==0. and r.shown.count==0,label+" start at opening")
 if not r.active or not r.full:return
 check(r.shown.wave==1 and r.shown.hp==5,label+" initial state")
 if won:check_shot_audio()
 r.control(KEY_SPACE)
 r.update(.05)
 check(r.paused and r.phase==0.,"paused")
 r.control(KEY_RIGHT)
 check(r.phase==5.,"forward")
 r.control(KEY_END)
 check(r.shown.count==score and r.shown.hp==s.game.hp,"last frame")
 if won:check(r.shown.wave==3 and r.shown.count==9 and r.replay_fx.back().visible,"final event")
 r.control(KEY_LEFT)
 check(is_equal_approx(r.phase,r.duration()-5.),"rewind")
 r.control(KEY_HOME)
 check(r.shown.wave==1 and r.shown.count==0,"back to first wave")
 if won:
  for event in r.events:
   r.seek(event.stamp)
   check(r.shown.count==event.seq and r.replay_fx[0].visible,"event "+str(event.seq))
  r.seek(r.events[0].stamp+.13)
  await shot("full_seek")
  if render:
   var track=s.ui.taps.timeline
   s.ui.click(track.get_center())
   check(is_equal_approx(r.phase,r.duration()*.5),"timeline click")
   var motion=InputEventMouseMotion.new()
   motion.position=track.position+track.size*.25
   s._input(motion)
   var release=InputEventMouseButton.new()
   release.button_index=MOUSE_BUTTON_LEFT
   s._input(release)
   check(not r.scrubbing and r.paused and is_equal_approx(r.phase,r.duration()*.25),"scrub while paused")
 r.control(KEY_HOME)
 press(KEY_SPACE)
 press(KEY_UP)
 r.update(.04)
 check(is_equal_approx(r.phase,.06) and r.rate==1.5,"speed")
 press(KEY_H)
 check(s.ui.hide_reel,"hide")
 press(KEY_H)
 r.seek(2.1)
 await shot("full_play_"+label)
 press(KEY_ESCAPE)
 check(not r.active and r.available() and s.camera.current,"exit to summary")
 if render:
  await shot("full_return_"+label)
  s.ui.click(s.ui.taps.recording.get_center())
 else:s.action("recording")
 check(r.full and r.rate==1. and r.phase==0.,"repeated playback")
 for j in int(ceil((r.duration()+1.1)/.08)):
  if not r.active:break
  r.update(.08)
  check(r.cam.global_transform.is_finite(),"camera")
 check(not r.active and r.available() and s.camera.current,"auto return")
 check(s.pos==position and s.elapsed==elapsed and s.world.clock==old_time and s.game.count==score,"simulation parked")
 check(s.victory.wins==wins and r.clips.size()==clips,"keep result and clips")
 print("Full replay ",label," ",r.duration(),"s / ",r.recording.size()," samples")

func run():
 render=DisplayServer.get_name()!="headless"
 path=OS.get_environment("SKY_CAPTURE")
 filming="--film" in OS.get_cmdline_user_args()
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.runway_start=false
 s.sound=false
 s.choose(4)
 s.mode=2
 s.style=1
 s.launch()
 r=s.reel
 s.set_view(2)
 tick(18)
 s.start_roll(1)
 tick(36)
 s.action("sweep")
 s.wings(1.4)
 tick(10)
 for i in 25:
  if s.dialog!="" or r.active:break
  if s.game.targets.is_empty():
   tick(32)
   continue
  if s.game.lock<0:s.game.key(KEY_J)
  if s.game.ammo>0:
   s.game.key(KEY_K)
   tick(22)
  else:
   for j in 4:
    s.game.key(KEY_G)
    tick(4)
   tick(9)
 print("Handoff ",s.game.count," / ",s.victory.active," / ",s.elapsed," / ",r.clips.size())
 check(r.active and s.victory.active and s.victory.wins==1,"start")
 check(r.clips.size()==3 and r.clips.back().name=="终局一击","clips")
 if not r.active:
  print("FAILED ",errors)
  quit(1)
  return
 var elapsed=s.elapsed
 var p=s.pos
 var saved=s.view
 for entry in r.clips:print(entry.name," ",entry.at," count ",entry.frames.size())
 if filming:
  s.sound=false
  for j in 324:
   r.index=int(j/108)
   if j%108==0:r.play(r.index)
   r.phase=(j%108)/24.
   r.show_frame()
   s.ui.queue_redraw()
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_jpg(path+"/f%04d.jpg"%j,.96)
  print("FILMED ",errors)
  quit()
  return
 r.control(KEY_SPACE)
 var at=r.phase
 s._process(.07)
 check(r.paused and r.phase==at,"pause")
 r.control(KEY_SPACE)
 r.control(KEY_RIGHT)
 check(r.index==1,"next")
 r.control(KEY_LEFT)
 check(r.index==0,"previous")
 for j in 271:
  if r.active:
   check(r.cam.global_transform.is_finite(),"transform")
   if j%90 in [14,30,42,54,66,73,82]:await shot("win"+str(j))
  s._process(.05)
 check(not r.active and s.victory.active and s.victory.t<.2 and s.victory.wins==1,"victory")
 check(p.distance_to(s.pos)<12 and saved==s.view and s.elapsed==elapsed,"restore")
 s.action("skip")
 tick(2)
 await shot("score")
 if render and "--video-check" in OS.get_cmdline_user_args():
  await check_export(true,true)
  await check_export(false)
  await check_export(true)
 await check_recording(true)
 s.action("replay")
 check(r.active and not r.original_view and not s.cockpit.visible and r.hud.is_empty(),"cinematic replay after full recording")
 r.control(KEY_ENTER)
 tick(2)
 check(s.victory.summary and s.victory.wins==1 and s.camera.current,"summary restored")
 s.action("continue")
 check(s.mode==0 and not r.active and r.clips.is_empty() and r.recording.is_empty(),"free")
 tick(15)
 s.hangar()
 s.choose(0)
 s.style=2
 s.mode=2
 s.launch()
 tick(160)
 s.start_stunt("眼镜蛇")
 tick(660)
 print("Defeat ",s.game.hp," ",s.result," ",r.clips.size())
 check(r.active and s.result=="机体损毁","loss")
 if r.active:
  for j in 37:s._process(.05)
  await shot("loss")
  r.control(KEY_ESCAPE)
  check(s.dialog=="end" and s.camera.current,"loss dialog")
  await shot("loss_dialog")
  if render and "--video-check" in OS.get_cmdline_user_args():await check_export(false)
  await check_recording(false)
  s.action("replay")
  check(r.active and not r.original_view and r.hud.is_empty(),"loss cinematic replay")
  r.control(KEY_ENTER)
 s.action("start")
 check(r.clips.is_empty() and s.game.count==0 and s.camera.current,"restart")
 s.hangar()
 check(r.recording.is_empty() and r.events.is_empty(),"clear on hangar")
 for track in r.shot_tracks:check(track.times.is_empty(),"clear shot audio")
 s.mode=2
 s.runway_start=true
 s.launch()
 s.thrust=1.
 tick(128)
 s.stick=Vector2(0,1)
 tick(19)
 s.stick=Vector2.ZERO
 tick(90)
 check(not s.departing() and not r.available(),"takeoff")
 s.finish("测试结束")
 if r.active:r.leave()
 s.action("recording")
 check(r.full and r.duration()>s.elapsed+7. and r.lead.get_node("Gear").visible,"runway recorded")
 var idle=r.flight_sound
 s.sound=true
 r.audio()
 r.seek(4.)
 s._process(.01)
 check(s.voice.volume_db>idle.y+10. and s.voice.pitch_scale>idle.x,"engine spools up")
 check(s.departure.wheel_sound.volume_db>-25.,"rolling sound")
 press(KEY_SPACE)
 s._process(.01)
 check(s.voice.volume_db<=-79. and s.departure.wheel_sound.volume_db<=-79.,"pause loops")
 press(KEY_SPACE)
 r.scrubbing=true
 s._process(.01)
 check(s.voice.volume_db<=-79. and s.departure.wheel_sound.volume_db<=-79.,"scrub loops")
 r.scrubbing=false
 s._process(.01)
 check(s.voice.volume_db>-20.,"resume engine")
 s.sound=false
 r.audio()
 await shot("full_runway")
 r.control(KEY_END)
 check(r.shown.wave==1 and not r.lead.get_node("Gear").visible,"transition to air")
 check(r.flight_sound.w<=-79.,"wheels quiet after takeoff")
 r.leave()
 s.runway_start=false
 s.launch()
 tick(2)
 s.finish("测试结束")
 check(r.clips.is_empty() and r.available() and r.duration()<.2,"short battle without highlights")
 if render and "--video-check" in OS.get_cmdline_user_args():
  await check_export(true)
  check(not s.ui.taps.has("export_clips"),"no empty montage")
 s.action("recording")
 check(r.full and r.shown.count==0,"short replay")
 r.leave()
 s.hangar()
 for i in r.MAX_FRAMES+10:r.archive({"stamp":i*.05},false)
 check(r.recording.size()<r.MAX_FRAMES and r.recording.front().stamp==0. and r.duration()>450.,"bounded long recording")
 r.reset()
 print("Replay tests ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
