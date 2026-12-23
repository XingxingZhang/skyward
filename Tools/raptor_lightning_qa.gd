extends SceneTree

# Exercise each new preview entry and switch among the three new airframes.
var s
var failures=[]
var path=""
var id
func _initialize():
 call_deferred("run")
func check(ok,message):
 if not ok:failures.append(str(id)+" "+message)
func step(n):
 for j in n:s._process(1./60.)
func snap(label):
 if path=="":return
 s.ui.queue_redraw()
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/"+str(id)+"-"+label+".png")
func photos():
 s.set_view(5)
 s.elapsed=8.
 s.pos.y=3520.
 s.ui.visible=false
 s.update_flight(.015)
 var distance={22:62.,35:52.,57:68.}[id]
 for i in 8:
  var yaw=[2.5,2.827,2.903,3.162,2.521,1.494,3.249,3.324][i]
  var rot=Basis(Vector3.UP,yaw)
  var d=rot*Vector3(-1,-.286,[-.41,.44,.19,.01,-.52,-.645,.81,-.179][i]).normalized()
  s.jet.basis=rot*Basis(Vector3.BACK,[1.076,1.046,1.311,-1.211,-.762,.91,.592,1.275][i])
  s.camera.fov=15
  s.camera.position=s.pos+d*distance
  s.camera.look_at(s.pos,Vector3.UP)
  s.camera.rotate_object_local(Vector3.BACK,[.056,-.34,-.111,.01,-.271,-.054,-.201,.382][i])
  await snap("pass"+str(i))
 s.jet.basis=Basis.IDENTITY
 s.camera.position=s.pos+Vector3(0,-.046,1)*distance*.84
 s.camera.look_at(s.pos,Vector3.UP)
 await snap("exhaust")
 s.ui.visible=true
func run():
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.quality=2
 s.apply_quality()
 s.sound=false
 if DisplayServer.get_name()!="headless":path=OS.get_environment("SKY_CAPTURE")
 var first=7 if "--su57-preview" in OS.get_cmdline_user_args() else 6 if "--f35-preview" in OS.get_cmdline_user_args() else 3
 if s.preview_plane>=0:check(s.selected==first and s.paint==0,"shortcut")
 var order=[3,6,7]
 order.erase(first)
 order.push_front(first)
 for selection in order:
  id={3:22,6:35,7:57}[selection]
  s.choose(selection)
  s.arrival=0.
  s.paint=0
  s.az=-2.14
  s.elevation={3:.445,6:.412,7:.46}[selection]
  step(3)
  check(s.jet.visible and s.jet.get_node("Gear").visible,"hangar")
  await snap("hangar")
  if selection==6:
   var exhaust=s.jet.get_node("Burn").get_aabb().get_center()
   check(exhaust.distance_to(Vector3(0,-.05,6.49))<.02,"nozzle alignment")
   check(s.bay.closed_body.visible and not s.bay.open_body.is_visible_in_tree(),"flush belly")
   s.bay.set_pose(.5,4)
   check(not s.bay.closed_body.visible and s.bay.open_body.is_visible_in_tree(),"open bay")
   s.bay.set_pose(0.,4)
   s.az=s.HANGAR_AZIMUTH
   s.elevation=s.HANGAR_ELEVATION
   step(3)
   await snap("default")
  for paint in 5:
   s.paint=paint
   s.set_finish()
   var part=s.jet.get_node("Body")
   var textured=0
   var glass=0
   for k in part.mesh.get_surface_count():
    var m=part.get_active_material(k)
    if m.albedo_texture:textured+=1
    if m.albedo_color.a<.95:glass+=1
   check(textured>=3 and glass>0,"paint "+str(paint))
   if paint==4:await snap("dark")
  s.paint=0
  s.set_finish()
  s.runway_start=false
  s.action("start")
  step(4)
  check(not s.jet.get_node("Gear").visible and s.jet.get_node("Burn").visible,"air start")
  if selection==s.preview_plane:check(s.view==0,"shortcut camera")
  for v in 6:
   s.set_view(v)
   step(4)
   check(s.camera.global_transform.is_finite() and s.jet.visible==(v not in [2,3]),"camera "+str(v))
   if v==0:await snap("chase")
  if path!="":await photos()
  s.hangar()
  s.runway_start=true
  s.launch()
  s.set_view(0)
  step(2)
  check(s.departing() and s.jet.get_node("Gear").visible,"runway")
  await snap("runway")
  s.hangar()
 print("F-22 / F-35 / Su-57 QA ",failures)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if failures.is_empty() else 1)
