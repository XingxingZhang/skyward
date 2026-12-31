extends SceneTree

var s
var errors=[]

func _initialize():call_deferred("run")

func check(ok,label):
 if not ok:errors.append(label)

func snap(label):
 var folder=OS.get_environment("SKY_CAPTURE")
 if DisplayServer.get_name()=="headless" or folder=="":return
 s.ui.queue_redraw()
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(folder+"/"+label+".png")

func inspect_finish(ocean):
 var body=s.jet.get_node("Body")
 var seen=0
 for i in body.mesh.get_surface_count():
  var base=body.mesh.surface_get_material(i)
  if not base or not base.albedo_texture:continue
  var actual=body.get_active_material(i).albedo_texture
  var original=base.albedo_texture.resource_path.get_file()
  check(original.begins_with("jet2_Paint2_"),"factory texture preserved")
  var expected=original.replace("jet2_Paint2_","j16_ocean_") if ocean else original
  if not ocean and s.paint==0:expected=original.replace("jet2_Paint2_","factory_2_")
  check(actual.resource_path.get_file()==expected,"texture "+expected)
  seen+=1
 check(seen==3,"upper, lower and fin")

func run():
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 if "--j16-ocean" in OS.get_cmdline_user_args():
  check(s.selected==2 and s.paint==5,"direct launch")
  inspect_finish(true)
 s.choose(2)
 s.paint=0
 s.set_finish()
 inspect_finish(false)
 for mask in [0,1,3]:
  s.victory.medal_mask=mask
  var cycle=[0,5,1,2]
  if mask>0:cycle.append(3)
  if mask==3:cycle.append(4)
  check(s.paint_count()==cycle.size(),"J-16 choices")
  for choice in cycle:
   check(s.paint==choice,"cycle "+str(choice))
   s.action("paint")
  check(s.paint==0,"wrap")
  inspect_finish(false)
 s.action("paint")
 check(s.paints[s.paint]=="远海蓝","label")
 inspect_finish(true)
 s.arrival=0.
 s._process(.016)
 await snap("hangar")
 s.runway_start=false
 s.launch()
 s.set_view(0)
 for i in 90:s._process(.016)
 inspect_finish(true)
 await snap("flight")
 s.ui.visible=false
 s.set_view(5)
 s.orbit_height=1.18
 s.orbit_zoom=.87
 s.around=1.97
 s.update_flight(.016)
 await snap("ocean")
 s.ui.visible=true
 s.hangar()
 for id in [1,0,3,4,5,6,7,8]:
  s.victory.medal_mask=31
  s.choose(id)
  check(s.paint==0 and s.paint_count()==5,"other aircraft "+str(id))
  for paint in 5:
   check(s.paint==paint,"unchanged cycle "+str(id))
   s.action("paint")
 s.choose(2)
 check(s.paint==5,"remember J-16")
 inspect_finish(true)
 s.action("paint")
 check(s.paint==1,"next common paint")
 inspect_finish(false)
 print("J-16 ocean QA ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
