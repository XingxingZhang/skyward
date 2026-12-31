extends SceneTree
var s
var errors=[]
var path
var gpu=false
func check(ok,label):
 if not ok:errors.append(label)
func _initialize():call_deferred("test")
func advance(n):
 for j in n:s._process(.05)
func shot(label):
 if not gpu:return
 s.ui.queue_redraw()
 await process_frame
 await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/"+label+".png")
func win(idx,style,view,hp):
 if s.state!="menu":s.hangar()
 s.choose(idx)
 s.mode=2
 s.style=style
 s.launch()
 s.set_view(view)
 s.update_flight(.05)
 s.game.hp=hp
 s.elapsed=146.32
 s.game.wave=3
 s.game.count=8
 var last=s.game.targets[0]
 for e in s.game.targets.slice(1):e.o.hide()
 s.game.targets=[last]
 s.game.pop(last)
 s.update_flight(.01)
 check(s.victory.active and s.dialog=="" and s.victory.score==9,"handoff")
func test():
 path=OS.get_environment("SKY_CAPTURE")
 gpu=DisplayServer.get_name()!="headless"
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.runway_start=false
 s.sound=false
 var v=s.victory
 win(0,0,0,5)
 check(v.wins==1 and v.medal_mask==3 and v.squad.size()==4,"first")
 var ts=s.elapsed
 advance(44)
 await shot("mission")
 advance(105)
 await shot("arrival")
 advance(87)
 await shot("wing")
 s.action("pause")
 advance(40)
 check(absf(v.t-11.8)<.01,"pause")
 s.action("resume")
 advance(82)
 await shot("smoke")
 s.start_roll(1)
 advance(32)
 await shot("roll")
 check(v.roll_used and v.roll_fx>0,"roll")
 advance(61)
 await shot("fan")
 advance(69)
 await shot("sunset")
 advance(135)
 await shot("result")
 check(v.summary and s.elapsed==ts and v.wins==1,"summary")
 s.action("continue")
 advance(6)
 check(s.mode==0 and not v.active and s.game.practice,"continue")
 win(1,0,2,3)
 advance(214)
 await shot("inside")
 check(s.camera.position.distance_to(s.pos)<.1 and s.cockpit.visible,"cockpit")
 s.action("skip")
 advance(3)
 check(v.summary and v.wins==2 and s.cockpit.visible,"skip")
 s.action("start")
 check(not v.active and s.mode==2,"restart")
 win(2,2,2,4)
 check(v.unlocked(2) and v.unlocked(3) and v.squad.size()==6,"night")
 advance(214)
 await shot("nightcrew")
 advance(116)
 await shot("nightpass")
 advance(82)
 await shot("aurora")
 advance(49)
 await shot("lights")
 advance(148)
 await shot("nightresult")
 s.hangar()
 s.mode=2
 s.launch()
 s.finish("机体损毁")
 check(v.streak==0 and v.unlocked(2),"reset")
 for i in range(3,8):
  win(i,0,3,2)
  s.action("skip")
  advance(1)
  check(not s.jet.visible and not s.cockpit.visible,"hud")
 check(s.fleet_size()==9 and s.paint_count()==5 and v.roster_mask==255,"collection")
 s.hangar()
 s.choose(8)
 s.arrival=0.
 s.mode=0
 s.update_port()
 await shot("bonus")
 s.paint=4
 s.set_finish()
 s.action("honors")
 await shot("honors")
 s.action("dismiss")
 # Keep the temporary livery resources alive until Godot has disposed of the mesh.
 var materials=[]
 var bonus=s.jet.get_node("Body")
 for i in bonus.mesh.get_surface_count():materials.append(bonus.get_surface_override_material(i))
 s.choose(0)
 materials.clear()
 s.arrival=0.
 s.set_finish()
 await shot("ghost")
 s.paint=3
 s.set_finish()
 await shot("gold")
 s.choose(8)
 s.launch()
 s.set_view(0)
 s.start_roll(1)
 advance(45)
 check(s.jet.visible and not s.roll and s.crew.size()>0,"bonus play")
 v.store()
 var cfg=ConfigFile.new()
 check(cfg.parse(s.opt.encode_to_text())==OK,"cfg")
 check(cfg.get_value("honors","medals",0)==31 and cfg.get_value("honors","wins",0)==8,"persist")
 var temp=OS.get_environment("SKY_CAPTURE")+"/test_honors.cfg"
 if path!="":
  check(s.opt.save(temp)==OK,"write test profile")
  var shadow=load("res://Main.tscn").instantiate()
  # This off-tree profile check never runs Main._ready() to parent its helpers.
  shadow.add_child(shadow.movie)
  shadow.add_child(shadow.dog)
  check(shadow.opt.load(temp)==OK,"reload file")
  var honors=load("res://homecoming.gd").new()
  shadow.add_child(honors)
  shadow.victory=honors
  honors.init(shadow)
  check(shadow.victory.wins==8 and shadow.fleet_size()==9 and shadow.victory.streak==5 and shadow.paint_count()==5,"restore progress")
  shadow.free()
 print("Homecoming tests: ",errors," / Milestones: ",v.medal_mask)
 s.hangar()
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
