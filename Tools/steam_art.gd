extends SceneTree
func _initialize():call_deferred("run")
func run():
 var path=OS.get_environment("SKY_CAPTURE")
 var s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.quality=3
 s.apply_quality()
 s.sound=false
 s.choose(0)
 s.region=1
 s.style=1
 s.mode=0
 s.runway_start=false
 s.launch()
 s.set_view(0)
 s.jet.hide()
 s.cockpit.hide()
 s.ui.hide()
 var v=SubViewport.new()
 v.size=Vector2i(3840,2160)
 v.world_3d=s.get_world_3d()
 v.msaa_3d=Viewport.MSAA_4X
 v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(v)
 var c=Camera3D.new()
 v.add_child(c)
 c.current=true
 c.near=.1
 c.far=36000
 c.fov=52.
 for j in 5:
  var p=[Vector3(40,1270,5120),Vector3(70,1780,5110),Vector3(0,1300,4500),Vector3(0,1140,6200),Vector3(70,1720,3320)][j]
  var aim=[Vector3(-620,600,2100),Vector3(1550,480,425),Vector3(-3950,500,-700),Vector3(-670,265,2450),Vector3(980,840,1860)][j]
  s.world.set_view(true,1 if j<2 else 0)
  s.world.update_world(0.,p,-1)
  c.position=p
  c.look_at(aim)
  c.rotate_object_local(Vector3.BACK,[.30,-.34,.18,-.22,.44][j])
  for i in 4:await process_frame
  await RenderingServer.frame_post_draw
  var im=v.get_texture().get_image()
  im.save_jpg(path+"/terrain%d.jpg"%j,.983)
 s.world.hide()
 c.environment=Environment.new()
 c.environment.background_mode=Environment.BG_COLOR
 c.environment.background_color=Color.BLACK
 c.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 c.environment.ambient_light_color=Color("abcff7")
 c.environment.ambient_light_energy=.60
 v.transparent_bg=true
 for pair in [[Vector3(3.,5.,-2.),Color("ffce94"),1.5],[Vector3(-4.,1.,-3.),Color("51c4ff"),2.5],[Vector3(1.,0.,3.),Color("ffc381"),3.5]]:
  var l=DirectionalLight3D.new()
  s.add_child(l)
  l.look_at(-pair[0],Vector3.UP)
  l.light_color=pair[1]
  l.light_energy=pair[2]
 c.fov=40.
 for j in 6:
  s.choose([0,7,0,3,7,0][j])
  s.jet.show()
  s.jet.get_node("Gear").hide()
  s.jet.get_node("Burn").hide()
  for part in s.crew:part.hide()
  c.position=[Vector3(-18,12,-23),Vector3(-16,9,-21),Vector3(-21,8,-16),Vector3(-17,12,-21),Vector3(-14,12,-22),Vector3(-18,15,-21)][j]
  c.look_at(Vector3.ZERO)
  c.rotate_object_local(Vector3.BACK,[.19,.06,.46,.43,-.04,-.81][j])
  for i in 3:await process_frame
  await RenderingServer.frame_post_draw
  var im=v.get_texture().get_image()
  im.save_png(path+"/plane%d.png"%j)
  print("plane ",j,im.get_used_rect())
 s.voice.stop()
 s.departure.wheel_sound.stop()
 s.queue_free()
 v.queue_free()
 await process_frame
 await process_frame
 quit()
