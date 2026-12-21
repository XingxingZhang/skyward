extends SceneTree
var s
var m
var errors=[]
var render
var path
var inputs=[]
func _initialize():call_deferred("run")
func check(condition,message):
 if not condition:
  print("FAILED ",message)
  errors.append(message)
func snap(name):
 if not render:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 img.save_jpg(path+"/"+name+".jpg",.97)
func advance(frames,dt=.05):
 for i in frames:s._process(dt)
func press(k):
 var e=InputEventKey.new()
 e.pressed=true
 e.keycode=k
 s._input(e)
func test_flight(level):
 m.difficulty=level
 s.launch()
 await snap("carrier")
 advance(48)
 await snap("engine")
 advance(40)
 await snap("pilot")
 press(KEY_ENTER)
 m.catapult()
 await snap("catapult")
 check(m.phase==1,"deck controls")
 var last=0
 var taken={}
 var started=0.
 var over=0.
 var digital="--keys" in OS.get_cmdline_user_args()
 for i in 3800:
  if s.dialog!="":break
  var d=m.d
  if d>1800 and d<2850:s.set_view(2)
  if d>3100 and d<3300:s.set_view(0)
  if d>8900 and d<9090:s.set_view(2)
  if d>11600 and d<11900:s.set_view(0)
  if m.phase>=2 and m.phase<7:
   if digital:
    if i%6==0:
     var dy=m.height_goal(m.d+160.)-s.pos.y
     s.stick=Vector2(-signf(m.lane) if absf(m.lane)>45 else 0.,signf(dy) if absf(dy)>66. else 0.)
   else:
    var aim=m.height_goal(m.d+105.)
    s.stick=Vector2(clampf(-m.lane*.016, -1.,1.),clampf((aim-s.pos.y)*.013,-1.,1.))
  advance(1)
  over=maxf(over,m.gray)
  if m.phase!=last:
   print("stage ",m.phase," at ",round(m.d)," y ",round(s.pos.y)," time ",m.time_left)
   last=m.phase
   if m.phase==2 and started==0.:
    started=s.elapsed
    var before=m.time_left
    s.action("pause")
    advance(16)
    check(m.time_left==before,"freeze")
    s.action("resume")
   if m.phase==7:check(absf(m.SECONDS[level]-m.time_left-(s.elapsed-started)*1.5)<.1,"scaled timer")
  if render:
   for mark in [88,450,2100,4140,6200,8120,10300,10810,11020,11440,13330,17000,18800,19800,20450,21100,21600,22060,22480,23000,23600,24400,24640,24830,25130,25550]:
    if m.d>=mark and not taken.has(mark):
     taken[mark]=true
     await snap("stage"+str(mark))
 print("end ",s.result," d=",m.d," height=",s.pos.y," gray=",over," clips=",s.reel.clips.size())
 await snap("end")
 check(m.cleared and over>.2,"finish and gray-out "+str(level))
 if not m.cleared:return
 var score=m.medals
 check(s.reel.start(true),"full replay")
 for fraction in [0.,.44,.86,.93,.975]:
  s.reel.seek(s.reel.duration()*fraction)
  await snap("replay"+str(int(fraction*1000)))
 s.reel.leave()
 check(s.reel.start(),"campaign highlights")
 for i in s.reel.clips.size():
  s.reel.play(i)
  for k in 33:s.reel.update(.08)
  await snap("clip"+str(i))
 s.reel.leave()
 check(score==m.medals and s.camera.current and s.dialog=="end","replay state")
 if render and "--video-check" in OS.get_cmdline_user_args():
  for action in ["export_clips","export_full"]:
   s.action(action)
   while s.movie.busy:await process_frame
   check(s.movie.path!="" and FileAccess.file_exists(s.movie.path),"movie "+action)
   print("Saved ",s.movie.path)
   s.movie.dismiss()
 s.hangar()
 check(not m.in_stage and s.departure.visible,"hangar")
func run():
 path=OS.get_environment("SKY_CAPTURE")
 render=DisplayServer.get_name()!="headless"
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 s.choose(5)
 m=s.mission
 await snap("menu")
 press(KEY_4)
 check(s.dialog=="vertical","brief")
 await snap("brief")
 s.quality=3
 s.apply_quality()
 await test_flight(1)
 if not render and errors.is_empty() and not "--keys" in OS.get_cmdline_user_args():
  for diff in [0,2]:
   s.mode=3
   s.choose(7 if diff==0 else 0)
   await test_flight(diff)
  s.mode=3
  m.difficulty=1
  s.launch()
  m.intro=0.
  m.catapult()
  for step in 500:
   if m.phase>=2 or s.dialog!="":break
   advance(1)
  check(m.phase==2,"entry")
  s.stick=Vector2(0,1)
  advance(90)
  check(s.dialog=="end" and m.alarm>=1.,"warning")
  press(KEY_R)
  check(m.phase==2 and s.dialog=="" and m.alarm==0.,"retry")
  m.time_left=.03
  advance(1)
  check(s.dialog=="end" and m.time_left==0.,"timeout")
  s.hangar()
  s.mode=0
  s.region=0
  s.runway_start=true
  s.launch()
  check(s.world.map==0 and s.departing(),"regular mode")
  s.hangar()
 for player in [s.voice,s.cue,s.departure.wheel_sound,s.reel.music,s.mission.music]:player.stop()
 await create_timer(.26).timeout
 s.queue_free()
 await process_frame
 await process_frame
 print("Campaign QA ",errors)
 quit(0 if errors.is_empty() else 1)
