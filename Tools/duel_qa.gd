extends SceneTree
var s
var path
var graphics
var film
var errors=[]
var n=0
func _initialize():call_deferred("run")
func check(ok,msg):
 if not ok and not errors.has(msg):errors.append(msg)
func step(count):
 for i in count:
  if s.dialog=="" and not s.reel.active:s._process(.025)
func shot(filename):
 if not graphics:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 var img=root.get_texture().get_image()
 if film:
  img.save_jpg(path+"/f%04d.jpg"%n,.962)
  n+=1
 else:img.save_png(path+"/"+filename+".png")
func in_view(pos):
 var camera=s.reel.cam
 var point=camera.unproject_position(pos)/s.get_viewport().get_visible_rect().size
 return not camera.is_position_behind(pos) and point.x>.05 and point.x<.95 and point.y>.13 and point.y<.86
func run():
 path=OS.get_environment("SKY_CAPTURE")
 graphics=DisplayServer.get_name()!="headless"
 film="--film" in OS.get_cmdline_user_args()
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.runway_start=false
 s.sound=false
 s.victory.medal_mask=31
 s.mode=2
 for player in 9:
  for wave in [1,2,3]:
   var ids=s.game.lineup(player,wave)
   var seen=[]
   for id in ids:
    check(s.origins[id]!=s.origins[player] and id<8 and not id in seen,"cast "+str(player))
    seen.append(id)
 s.choose(0)
 s.style=1
 s.launch()
 var r=s.reel
 s.set_view(0)
 check(s.game.targets.front().model==6,"F35 lead")
 step(63)
 if not film:await shot("cast")
 for j in 3:
  if j==1:s.set_view(2)
  step(8)
  s.game.key(KEY_J)
  s.game.key(KEY_K)
  step(60)
  if not film and j==0:
   await shot("live")
   step(22)
   await shot("smoke")
 step(63)
 check(s.game.wave==2,"wave 2")
 s.stick.x=.45
 step(22)
 s.stick.x=0.
 s.game.key(KEY_J)
 s.game.key(KEY_K)
 step(57)
 for i in 20:
  if r.active or s.dialog!="":break
  if s.game.targets.is_empty():
   step(65)
   continue
  if s.game.lock<0:s.game.key(KEY_J)
  for j in 4:
   s.game.key(KEY_G)
   step(6)
  step(20)
 print("Actual victory ",s.game.count," clips ",r.clips.size())
 if not r.active:
  print("No highlights")
  quit(1)
  return
 check(not r.full and not r.original_view and r.hud.is_empty(),"automatic cinematic highlights")
 var missile_plays=0
 for i in r.clips.size():
  r.play(i)
  var e=r.current
  print(e.name," ",e.model," wave ",e.wave," bay ",e.get("bay_shot",false))
  var tracked=0
  var both=0
  for j in 108:
   r.phase=j/24.
   r.show_frame()
   if e.type=="impact":
    var foe=r.actors[e.model]
    if j>=26 and j<=89:
     var target=foe.position if j<72 else e.impact
     check(in_view(r.lead.position) and in_view(target),"framing "+str(i)+" frame "+str(j))
     if j<72:check(foe.visible and foe.get_meta("model")==e.model,"wrong plane "+str(i))
     if r.flight_visible:
      check(in_view(r.hot_end),"path "+str(i)+" frame "+str(j))
      tracked+=1
     if j>72 and r.blast.visible and in_view(r.lead.position):both+=1
    if film or j in [17,33,40,45,49,53,58,63,69,71,73,76,80,86,91,99]:
     await shot("c%d_%03d"%[i,j])
   elif film:await shot("other")
  if e.get("missile",false):
   missile_plays+=1
   check(tracked>12 and both>12,"missing flight path or impact follow-through")
  if e.type=="impact":check(both>12,"missing burst")
  print("travel frames ",tracked," aftermath ",both)
 check(missile_plays>0,"no missile clip")
 check(r.clips[0].model==6,"opening F-35 not retained")
 r.leave()
 step(40)
 if not film:await shot("home")
 s.hangar()
 print("Duel QA ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
