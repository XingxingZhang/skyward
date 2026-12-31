extends SceneTree
func _initialize():call_deferred("run")
func run():
 var v=SubViewport.new()
 v.size=Vector2i(1280,640)
 v.transparent_bg=true
 v.msaa_3d=Viewport.MSAA_4X
 v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(v)
 var id=1 if "--j35a-preview" in OS.get_cmdline_user_args() else 0
 if "--j16-preview" in OS.get_cmdline_user_args():id=2
 if "--f14-preview" in OS.get_cmdline_user_args():id=4
 if "--f22-preview" in OS.get_cmdline_user_args():id=3
 if "--f18-preview" in OS.get_cmdline_user_args():id=5
 if "--f35-preview" in OS.get_cmdline_user_args():id=6
 if "--su57-preview" in OS.get_cmdline_user_args():id=7
 var jet=load("res://art/jet%d.glb"%id).instantiate()
 v.add_child(jet)
 preload("res://factory_gray.gd").apply(jet,id)
 for o in jet.get_children():o.visible=o.name in ["Body","Swing0","Swing1"]
 var cam=Camera3D.new()
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 cam.size=14.2 if id==4 else 13.1 if id==2 else 12.2
 if id==3:cam.size=11.2
 if id==5:cam.size=11.9
 if id==6:cam.size=9.8
 v.add_child(cam)
 cam.position=Vector3(-30,20,-6)
 cam.look_at(Vector3(0,.25,0))
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("bccce4")
 env.ambient_light_energy=1.35
 cam.environment=env
 var key=DirectionalLight3D.new()
 key.light_energy=1.75
 v.add_child(key)
 key.look_at(Vector3(.52,-1,.32))
 for j in 4:await process_frame
 await RenderingServer.frame_post_draw
 var img=v.get_texture().get_image()
 img.resize(320,160,Image.INTERPOLATE_LANCZOS)
 img.save_png("res://art/thumb%d.png"%id)
 quit()
