extends SceneTree
# Run with -- --test --f14-preview. Set SKY_CAPTURE to save optional GPU screenshots.
var s
var failures=[]
var path=""
func _initialize():
 call_deferred("run")
func expect(ok,description):
 if not ok:failures.append(description)
func step(n):
 for i in n:s._process(1./60.)
func toggle():
 var ev=InputEventKey.new()
 ev.keycode=KEY_V
 ev.pressed=true
 s._input(ev)
 ev.pressed=false
 s._input(ev)
func shot(label):
 if path=="" or DisplayServer.get_name()=="headless":return
 s.ui.queue_redraw()
 for i in 3:await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(path+"/"+label+".png")
func inspect_pose():
 var port=s.jet.get_node("Swing0")
 var starboard=s.jet.get_node("Swing1")
 var left=port.transform*Vector3(-9.817,.034,3.106)
 var right=starboard.transform*Vector3(9.817,.034,3.106)
 expect(Vector3(-left.x,left.y,left.z).distance_to(right)<.001,"wing symmetry")
 for sign_x in [-1,1]:
  var part=port if sign_x<0 else starboard
  var pivot=Vector3(sign_x*3.08,0,1.03)
  expect((part.transform*pivot).distance_to(pivot)<.001,"fixed root")
 expect(s.jet.get_node("Body").transform==Transform3D.IDENTITY,"stationary fuselage")
 return right.x*2.
func run():
 path=OS.get_environment("SKY_CAPTURE")
 s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 s.arrival=0.
 s.quality=2
 s.apply_quality()
 expect(s.selected==4,"preview selection")
 if s.selected!=4:s.choose(4)
 step(2)
 await shot("hangar-open")
 var full=inspect_pose()
 expect(full>19.5,"open span")
 toggle()
 step(25)
 var partial=inspect_pose()
 expect(full>partial and partial>15.,"partial sweep")
 toggle()
 step(5)
 expect(inspect_pose()>partial,"mid-motion reversal")
 toggle()
 step(80)
 var narrow=inspect_pose()
 expect(narrow<12.3 and narrow>10.5 and s.sweep==1.,"swept span")
 await shot("hangar-swept")
 for paint in 5:
  s.paint=paint
  s.set_finish()
  for name in ["Body","Swing0","Swing1"]:
   var part=s.jet.get_node(name)
   var painted=false
   for i in part.mesh.get_surface_count():
    var mat=part.get_active_material(i)
    if mat and mat.albedo_texture:painted=true
   expect(painted,"paint "+str(paint)+" on "+name)
 s.paint=0
 s.set_finish()
 s.runway_start=false
 s.action("start")
 step(2)
 expect(s.state=="flying" and s.view==0 and s.sweep==1.,"flight launch")
 await shot("chase")
 s.set_view(5)
 toggle()
 var prev=narrow
 for i in 80:
  step(1)
  var now=inspect_pose()
  expect(now+.001>=prev,"smooth opening")
  prev=now
 expect(is_equal_approx(full,prev),"back to open")
 await shot("orbit")
 s.ui.visible=false
 s.elapsed=8.
 s.pos.y=3200.
 s.render_flight(.01,.01)
 for pose in ["open","middle","swept"]:
  if pose=="middle":
   toggle()
   step(37)
  if pose=="swept":step(43)
  for j in 3:
   var yaw=[2.56,3.25,2.35][j]
   var rot=Basis(Vector3.UP,yaw)
   var dir=rot*Vector3(-1,-.39,[-.51,.48,.001][j]).normalized()
   s.jet.basis=rot*Basis(Vector3.BACK,[1.163,1.238,1.95][j])
   s.camera.fov=17
   s.camera.position=s.pos+dir*[69.,68.,76.][j]
   s.camera.look_at(s.pos,Vector3.UP)
   s.camera.rotate_object_local(Vector3.BACK,[.005,.005,0.][j])
   await shot("air-"+pose+str(j))
 s.ui.visible=true
 s.hangar()
 s.choose(2)
 s.choose(4)
 expect(not s.fold and is_equal_approx(inspect_pose(),full),"reseating resets sweep")
 s.runway_start=true
 s.action("start")
 step(3)
 await shot("runway")
 expect(s.departing() and s.jet.get_node("Gear").visible,"gear at runway start")
 print("F-14 open / swept spans ",full," / ",narrow,"; failures ",failures)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if failures.is_empty() else 1)
