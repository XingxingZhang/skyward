extends SceneTree
var errors=[]
func _initialize():call_deferred("run")
func check(ok,what):
 if not ok:errors.append(what)

func run():
 var s=load("res://Main.tscn").instantiate()
 root.add_child(s)
 s.set_process(false)
 s.sound=false
 var conf=ConfigFile.new()
 for level in 4:
  conf.set_value("game","quality",level)
  check(s.initial_quality(conf,"Adreno",16000000000)==level,"quality "+str(level))
 s.runway_start=false
 var w=s.world
 var island_height=0.
 for idx in [0,1,0,1]:
  s.region=idx
  s.quality=3
  s.apply_quality()
  s.launch()
  var terrain=w.terrain
  check(terrain.tiles.size()==256 and terrain.patches.size()==4,"shared tiles")
  check(w.clouds.size()==94 and w.layer.visible,"cloud banks")
  check(terrain.data.size()==4*1536*1536,"height samples")
  check(w.floor_y(s.pos)==0. and w.floor_y(Vector3(0,0,10580))==0.,"airport and departure")
  var peak=Vector3(-3000,0,5400)
  check(w.floor_y(peak)>100.,"mountains")
  if idx==0:
   if island_height!=0.:check(island_height==w.floor_y(peak),"repeatable terrain")
   island_height=w.floor_y(peak)
  else:check(absf(w.floor_y(peak)-island_height)>150.,"different map")
  for pt in w.routes:
   check(pt.y-w.floor_y(pt)>160.,"route clearance")
  for level in 4:
   w.set_quality(level)
   check(w.layer.visible==(level==3),"volumes")
   var k=0
   for style in 4:
    w.set_view(true,style)
    var pos=Vector3(31300.,700.,-34500.)
    w.update_world(.01,pos,-1)
    check(is_equal_approx(w.floor_y(pos),w.floor_y(pos+Vector3(w.WIDTH,0,-w.WIDTH))),"wrap")
    for pair in terrain.tiles:
     if pair[0].visible and pair[0].mesh==terrain.patches[0]:k+=1
    check(w.water.get_shader_parameter("wet")==float(style==3),"storm")
   check(k>0,"near patch")
  w.set_quality(s.quality)
  s.set_view(0)
  s.motion_blur=true
  s.boost=.95
  s._process(.02)
  check(s.blur_pass.visible,"high-speed blur")
  s.motion_blur=false
  s._process(.02)
  check(not s.blur_pass.visible,"disable blur")
  s.hangar()
  check(not w.layer.visible,"menu")
  await process_frame
 print("Scenery QA ",errors)
 s.queue_free()
 await process_frame
 await process_frame
 quit(0 if errors.is_empty() else 1)
