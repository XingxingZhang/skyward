extends Node3D
const P=preload("res://parts.gd")
const Departure=preload("res://departure.gd")
var departure
var runway_start=true
var records=[0.,0.]
const DisplayBay=preload("res://bay.gd")
var bay
var examining=false
var orbit_height=.252
var orbit_zoom=1.
const World=preload("res://world.gd")
const Cockpit=preload("res://cockpit.gd")
const UI=preload("res://interface.gd")
const Vapor=preload("res://vapor.gd")
var vapor
const Highlights=preload("res://highlights.gd")
var reel
var movie=preload("res://video_export.gd").new()
const Homecoming=preload("res://homecoming.gd")
var victory
const Arcade=preload("res://arcade.gd")
const names=["J-20","J-35A","J-16","F-22","F-14","F-18","F-35","Su-57","X-9"]
const origins=["中国","中国","中国","美国","美国","美国","美国","俄罗斯","原创"]
const nick=["威龙","苍鹰","潜龙","猛禽","雄猫","大黄蜂","闪电 II","苏霍伊","朱雀"]
const english=["MIGHTY DRAGON","GYRFALCON","HIDDEN DRAGON","RAPTOR","TOMCAT","HORNET","LIGHTNING II","FELON","FIREBIRD"]
const agility=[1.,1.12,.88,1.16,.86,1.2,1.04,1.25,1.17]
const pace=[1.07,.97,1.04,1.06,1.08,.94,.92,1.02,1.10]
const views=["跟随视角","远景视角","立体座舱","无遮挡","翼尖视角","环绕镜头"]
const DOGFIGHT=3
const modes=["自由飞行","穿环挑战","空中对战","狗斗"]
var dog=preload("res://dogfight.gd").new()
const styles=["晴空","黄昏","夜航","雷雨"]
const maps=["碧海群岛","雪岭峡湾"]
const paints=["原厂涂装","极夜蓝","沙漠金","金色纪念","黑金幽灵","远海蓝"]
const FactoryGray=preload("res://factory_gray.gd")
const J16=2
const OCEAN=5
const levels=["流畅","均衡","精细","极致"]
var world
var camera
var jet
var cockpit
var ui
var game
var selected=0
var preview_plane=-1
var mode=0
var style=0
var region=0
var shared_paint=0
var j16_ocean=false
var paint:int:
 get:return OCEAN if selected==J16 and j16_ocean else shared_paint
 set(value):
  if selected==J16:j16_ocean=value==OCEAN
  if value!=OCEAN:shared_paint=value
var quality=1
var motion_blur=false
var blur_pass
var sound=true
var state="menu"
var dialog=""
var result=""
var view=0
var drag=false
var auto_spin=false
# Three-quarter overhead composition shared by startup and camera reset.
const HANGAR_AZIMUTH=-2.099
const HANGAR_ELEVATION=1.001
var az=HANGAR_AZIMUTH
var elevation=HANGAR_ELEVATION
var zoom=1.
var around=.62
var look=Vector2.ZERO
var stick=Vector2.ZERO
var stick_x=0.
var stick_y=0.
# One scalar per moving control, sampled with the cockpit in every camera mode.
var trigger_pull=0.
var missile_push=0.
var hat_tilt=0.
var thumb_reach=0.
var gun_at=-1.
var burst_start=-1.
var missile_at=-1.
var release_start=0.
var select_at=-1.
var pos=Vector3(0,620,6660)
var speed=360.
var thrust=.56
var pitch=0.
var yaw=0.
var bank=0.
var turn=0.
var elapsed=0.
var gate=0
var boost=0.
var sweep=0.
var fold=false
# Mirrors the Blender wing origins and the open-to-swept animation.
const F14_PIVOT=Vector3(3.08,0,1.03)
const F14_ARC=.855
var roll_angle=0.
var roll=0
var spin_time=0.
var stunt=""
var stunt_t=0.
var slow=0.
var time_scale=1.
var rest=[0.,0.]
var leaf_roll=0.
var leaf_yaw=0.
var lift=0.
var arrival=0.
var ready_jet=false
var window_suspended=false
var saved_frame_cap=0
var saved_render_loop=true
var clock=0.
var crew=[]
var best=0.
var voice
var cue
var shot_sounds=[]
var notice=""
var notice_time=0.
var mouse_last=Vector2.ZERO
var opt=ConfigFile.new()
var pc=preload("res://pc/controls.gd").new()


func _ready():
 pc.setup(self)
 runway_start=opt.get_value("game","runway_start",true)
 records=[opt.get_value("game","best",0.),opt.get_value("game","runway_best",0.)]
 best=records[int(runway_start)]
 victory=Homecoming.new()
 add_child(victory)
 victory.init(self)
 selected=clampi(opt.get_value("game","plane",0),0,fleet_size()-1)
 shared_paint=clampi(opt.get_value("game","paint",0),0,shared_paint_count()-1)
 j16_ocean=opt.get_value("game","j16_ocean",false)
 if "--j16-ocean" in OS.get_cmdline_user_args():
  selected=J16
  paint=OCEAN
 if "--f22-preview" in OS.get_cmdline_user_args():preview_plane=3
 elif "--f35-preview" in OS.get_cmdline_user_args():preview_plane=6
 elif "--su57-preview" in OS.get_cmdline_user_args():preview_plane=7
 elif "--f18-preview" in OS.get_cmdline_user_args():preview_plane=5
 elif "--f14-preview" in OS.get_cmdline_user_args():preview_plane=4
 elif "--j16-preview" in OS.get_cmdline_user_args():preview_plane=2
 elif "--j35a-preview" in OS.get_cmdline_user_args():preview_plane=1
 elif "--j20-preview" in OS.get_cmdline_user_args():preview_plane=0
 if preview_plane>=0:
  selected=preview_plane
  paint=0
  az=-2.14
  elevation={0:.32,1:.39,2:.335,3:.445,4:.51,5:HANGAR_ELEVATION,6:HANGAR_ELEVATION,7:.46}[selected]
  if selected==6:az=HANGAR_AZIMUTH
  if selected==4:az=-2.03
 quality=initial_quality(opt,RenderingServer.get_video_adapter_name(),OS.get_memory_info().get("physical",0))
 sound=opt.get_value("game","sound",true)
 world=World.new()
 add_child(world)
 camera=Camera3D.new()
 add_child(camera)
 camera.near=.1
 camera.far=36000
 camera.current=true
 reel=Highlights.new()
 add_child(reel)
 vapor=Vapor.new()
 add_child(vapor)
 movie.sim=self
 add_child(movie)
 reel.init(self)
 game=Arcade.new()
 add_child(game)
 game.init(self)
 motion_blur=opt.get_value("game","motion_blur",false)
 blur_pass=ColorRect.new()
 blur_pass.material=P.shader("res://speed_blur.gdshader")
 blur_pass.mouse_filter=Control.MOUSE_FILTER_IGNORE
 blur_pass.hide()
 add_child(blur_pass)
 blur_pass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 ui=UI.new()
 ui.sim=self
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(ui)
 ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 make_audio()
 add_child(dog)
 dog.setup(self)
 departure=Departure.new()
 world.island.add_child(departure)
 departure.build(self)
 choose(selected)
 apply_quality()
 update_port()
 if "--tour" in OS.get_cmdline_user_args() or OS.has_feature("editor") and "--shots" in OS.get_cmdline_user_args():
  arrival=0.
  screenshots()
 elif "--dogfight" in OS.get_cmdline_user_args():action("mode3")

func save_options():
 if "--tour" in OS.get_cmdline_user_args() or OS.has_feature("editor") and ("--shots" in OS.get_cmdline_user_args() or "--test" in OS.get_cmdline_user_args()):return
 records[int(runway_start)]=best
 opt.set_value("game","best",records[0])
 opt.set_value("game","runway_best",records[1])
 opt.set_value("game","runway_start",runway_start)
 opt.set_value("game","quality",quality)
 opt.set_value("game","motion_blur",motion_blur)
 opt.set_value("game","plane",selected)
 opt.set_value("game","paint",shared_paint)
 opt.set_value("game","j16_ocean",j16_ocean)
 victory.store()
 opt.set_value("game","sound",sound)
 dog.save_preferences(opt)
 pc.save()

static func initial_quality(settings:ConfigFile,adapter:String,ram:int)->int:
 if settings.has_section_key("game","quality"):
  return clampi(settings.get_value("game","quality"),0,3)
 var gpu=adapter.to_lower()
 if (ram>0 and ram<6*1024*1024*1024) or "intel(r) hd" in gpu or "uhd graphics" in gpu or "basic render" in gpu:
  return 0
 if "geforce rtx" in gpu or "radeon rx" in gpu:
  return 2
 return 1

func apply_quality():
 get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X,Viewport.MSAA_4X][quality]
 get_viewport().scaling_3d_scale=[.76,1.,1.,1.][quality]
 world.set_quality(quality)
 world.sun.shadow_enabled=state=="menu" and quality!=0

func heading(angle=yaw):return posmod(roundi(rad_to_deg(angle)),360)
func stamp(t):return "%02d:%02d.%01d"%[int(t/60.),int(t)%60,int(t*10)%10]
func show_note(msg,duration=1.6):
 notice=msg
 notice_time=duration

func make_audio():
 # Keep the original live cues and reuse the same samples during playback.
 shot_sounds=[tone(850.,.41,80.),tone(580.,.1,80.)]
 voice=AudioStreamPlayer.new()
 cue=AudioStreamPlayer.new()
 add_child(voice)
 add_child(cue)
 var wave=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=22050
 wave.loop_mode=AudioStreamWAV.LOOP_FORWARD
 wave.loop_end=44100
 var samples=PackedByteArray()
 samples.resize(88200)
 var old=0.
 for i in 44100:
  old=lerpf(old,randf_range(-1.,1.),.16)
  var v=old+.053*sin(TAU*119*i/22050.)+.08*sin(TAU*63*i/22050.)
  samples.encode_s16(i*2,int(v*21000))
 wave.data=samples
 voice.stream=wave
 voice.volume_db=-80.
 if DisplayServer.get_name()!="headless":voice.play()

func beep(freq=620.,duration=.14,finish=0.):
 if not sound or DisplayServer.get_name()=='headless':return
 cue.stream=tone(freq,duration,finish)
 cue.play()

func tone(freq,duration,finish):
 var wave=AudioStreamWAV.new()
 wave.format=AudioStreamWAV.FORMAT_16_BITS
 wave.mix_rate=22050
 var samples=PackedByteArray()
 var n=int(22050*duration)
 samples.resize(n*2)
 var phase=0.
 for i in n:
  var v=float(i)/n
  phase+=TAU*lerpf(freq,finish if finish>0 else freq,v)/22050.
  samples.encode_s16(i*2,int(sin(phase)*6200*(1.-v)))
 wave.data=samples
 return wave

func select_target():
 select_at=elapsed

func player_shot(gun):
 # Called only on successful release, including shots from an internal bay.
 if gun:
  if elapsed-gun_at>.17:burst_start=elapsed
  gun_at=elapsed
 else:
  release_start=maxf(.27,thumb_reach)
  missile_at=elapsed
 update_switches()
 if cockpit.visible:cockpit.pose_switches(self)
 var kind=int(gun)
 if mode in [2,DOGFIGHT]:reel.record_shot(kind)
 if sound and DisplayServer.get_name()!="headless":
  cue.stream=shot_sounds[kind]
  cue.play()

func update_switches():
 # Keep the trigger down between rounds of a burst. Leave enough time for
 # a single tap to be visible even at low frame rates.
 var age=elapsed-missile_at
 trigger_pull=(.44+.56*smoothstep(0.,.042,elapsed-burst_start))*(1.-smoothstep(.146,.24,elapsed-gun_at))
 missile_push=(.4+.6*smoothstep(0.,.048,age))*(1.-smoothstep(.155,.28,age))
 var pending=dog.player.release>0. if mode==DOGFIGHT else game.pending!=null
 var reach=0.
 if pending:
  var remaining=dog.player.release if mode==DOGFIGHT else (1.-bay.amount)*bay.OPEN_TIME
  reach=.86*(1.-smoothstep(.05,.23,remaining))
 thumb_reach=maxf(reach,lerpf(release_start,1.,smoothstep(0.,.047,age))*(1.-smoothstep(.17,.33,age)))
 age=elapsed-select_at
 hat_tilt=smoothstep(0.,.065,age)*(1.-smoothstep(.16,.28,age))*(1.-thumb_reach)

func fleet_size():return 9 if victory.unlocked(4) else 8
func shared_paint_count():return 5 if victory.unlocked(1) else 4 if victory.unlocked(0) else 3
func paint_count():return shared_paint_count()+int(selected==J16)

func cycle_paint():
 # Keep old save IDs and award requirements. Ocean follows Factory only on J-16.
 var choices=range(shared_paint_count())
 if selected==J16:choices.insert(1,OCEAN)
 paint=choices[(choices.find(paint)+1)%choices.size()]
 set_finish()
 save_options()

func choose(i):
 if examining:inspect_bay(false)
 if jet:
  var keep=[]
  for part in jet.get_children():
   if part is MeshInstance3D:
    for j in part.get_surface_override_material_count():keep.append(part.get_surface_override_material(j))
  jet.free()
  keep.clear()
 bay=null
 if cockpit:cockpit.free()
 selected=posmod(i,fleet_size())
 jet=load("res://art/jet%d.glb"%selected).instantiate()
 add_child(jet)
 cockpit=Cockpit.new()
 add_child(cockpit)
 cockpit.build(self)
 arrival=1. if ready_jet else 0.
 cockpit.visible=false
 crew.clear()
 for child in jet.get_children():
  if child.name.begins_with("Charm"):
   crew.append(child)
   child.set_meta("home",child.get_aabb().get_center())
 jet.get_node("Gear").show()
 jet.get_node("Burn").hide()
 fold=false
 sweep=0.
 if selected in DisplayBay.INTERNAL:
  bay=DisplayBay.new()
  bay.build(jet,selected,crew)
 set_finish()
 update_pods()
 build_flame()
 ready_jet=true

func add_exhaust_light(root, flat, phase):
 # Two soft intersecting planes keep the plume visible from the side and above.
 for i in 3:
  var mat=ShaderMaterial.new()
  mat.shader=preload("res://jet_glow.gdshader")
  mat.set_shader_parameter("flat_nozzle",flat)
  mat.set_shader_parameter("plume",i>0)
  mat.set_shader_parameter("offset",phase)
  var quad=QuadMesh.new()
  quad.size=Vector2(1.29,.544) if flat else Vector2(1.254,1.254)
  if i>0:quad.size=Vector2(2.7 if i==1 or not flat else 1.34,4.6)
  var light=P.mesh(root,quad,mat,Vector3(0,0,2.31 if i>0 else .058))
  light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  if i>0:light.rotation.x=-PI/2
  if i==2:light.rotate_z(PI/2)

func build_flame():
 var g=jet.get_node("Burn")
 var bounds=g.get_aabb()
 var center=bounds.get_center()
 for side in ([-1,1] if selected!=6 else [0]):
  var x=0. if side==0 else side*(bounds.size.x*.5-.46)
  var root=P.node(g,Vector3(x,center.y,center.z))
  if selected in [3,5,6,7]:
   add_exhaust_light(root,selected==3,side*1.23)
   continue
  var glow=P.mat("ffba63",0,.34,3.)
  var flare=P.mat("68bffe",.12,.25,1.2)
  flare.albedo_color=Color(.25,.63,1.,.26)
  flare.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  var plume=Sprite3D.new()
  plume.texture=vapor.smoke_tex
  plume.pixel_size=.035
  plume.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  plume.modulate=Color(1.,.67,.28,.82)
  root.add_child(plume)
  plume.position=Vector3(0,0,.63)
  P.cyl(root,glow,Vector3(0,0,.19),.38,.45,.29).rotation.x=PI/2
  P.cyl(root,flare,Vector3(0,0,2),.45,4,.01).rotation.x=PI/2

func set_ocean_finish():
 var body=jet.get_node("Body")
 for i in body.mesh.get_surface_count():
  body.set_surface_override_material(i,null)
  var base=body.mesh.surface_get_material(i)
  if not base:continue
  var m
  if base.albedo_texture:
   var file=base.albedo_texture.resource_path.get_file()
   var slot=["jet2_Paint2_0.png","jet2_Paint2_1.png","jet2_Paint2_2.png"].find(file)
   if slot<0:continue
   m=base.duplicate()
   m.albedo_texture=load("res://art/j16_ocean_%d.png"%slot)
   m.albedo_color=Color.WHITE
   m.metallic=.22
   m.roughness=.55
  elif base.resource_name=="04 | 石墨灰":
   m=base.duplicate()
   m.albedo_color=Color("a3b1bd")
  else:continue
  body.set_surface_override_material(i,m)

func set_finish():
 if paint==OCEAN:
  set_ocean_finish()
  return
 if bay:bay.repaint(selected,paint)
 var tint=[Color.WHITE,Color("6887a2"),Color("ffc993"),Color("ffc252"),Color("171e30")][paint]
 var shine=.71 if paint>=3 else .26
 var polish=.30 if paint>=3 else .51
 var body=jet.get_node("Body")
 for i in body.mesh.get_surface_count():
  var base=body.mesh.surface_get_material(i)
  if not base:continue
  body.set_surface_override_material(i,null)
  if not base.albedo_texture:
   if paint>=3 and not base.emission_enabled and base.albedo_color.a>.98 and base.albedo_color.v>.36:
    var trim=base.duplicate()
    trim.albedo_color=Color("ffc154") if paint==4 else Color("ffe7a9")
    trim.metallic=.66
    trim.roughness=.28
    body.set_surface_override_material(i,trim)
   continue
  var m=base.duplicate()
  m.albedo_color=tint
  m.metallic=shine
  m.roughness=polish
  body.set_surface_override_material(i,m)
 if paint==0:FactoryGray.apply(jet,selected)
 if bay:bay.sync_finish()
 for id in ["Swing0","Swing1"]:
  if not jet.has_node(id):continue
  var wing=jet.get_node(id)
  for i in wing.mesh.get_surface_count():
   var base=wing.mesh.surface_get_material(i)
   if base and base.albedo_texture:
    var m=base.duplicate()
    m.albedo_color=tint
    m.metallic=shine
    m.roughness=polish
    wing.set_surface_override_material(i,m)

func inspect_bay(enable):
 if not bay or state!="menu":return
 if enable:
  if not examining:bay.backup_spin=auto_spin
  examining=true
  bay.preview=true
  bay.azimuth=-1.18
  bay.elevation=-1.19
  bay.zoom=1.
  auto_spin=false
  jet.position.y=16.
  jet.get_node("Gear").hide()
 else:
  examining=false
  auto_spin=bay.backup_spin
  bay.reset(crew.size())
  jet.position=Vector3.ZERO
  jet.get_node("Gear").show()

func update_pods():
 if bay:
  for item in crew:item.hide()
  bay.set_pose(bay.amount,crew.size() if state=="menu" else game.ammo)
  return
 for i in crew.size():
  crew[i].visible=(state=="menu" and (selected in [2,4,5] or mode==2)) or (state=="flying" and mode!=1 and i<game.ammo)

func wings(dt):
 if selected!=4:return
 sweep=move_toward(sweep,1. if fold else 0.,dt*.8)
 var angle=F14_ARC*smoothstep(0.,1.,sweep)
 for i in 2:
  var side=-1 if i==0 else 1
  var root=jet.get_node("Swing%d"%i)
  var pivot=Vector3(side*F14_PIVOT.x,0,F14_PIVOT.z)
  var basis=Basis(Vector3.UP,-side*angle)
  root.transform=Transform3D(basis,pivot-basis*pivot)
  for j in range(i,crew.size(),2):
   var off=crew[j].get_meta("home")-pivot
   crew[j].position=basis*off-off

func update_port():
 if examining:
  bay.aim(camera,jet)
  return
 var aspect=get_viewport().get_visible_rect().size.aspect()
 var orbit=az+.16*arrival*arrival
 # Preserve the 16:10 framing on wider screens and clear the bottom controls
 # with the outer wings of the two widest silhouettes.
 var overhead=smoothstep(.55,HANGAR_ELEVATION,elevation)
 var scale_factor=1.16 if selected==4 else 1.075 if selected==2 else 1.
 if selected==4:scale_factor+=.065*overhead
 if selected==8:scale_factor+=.12*overhead
 var radius=maxf(lerpf(19.,35./1.6,overhead),35./aspect)*zoom*scale_factor
 radius+=sin(elevation)*12*absf(cos(orbit))+.96*arrival
 camera.fov=44
 camera.near=.12
 camera.h_offset=-radius*.047
 camera.v_offset=-radius*(.02+.03*maxf(0,sin(elevation)))
 camera.position=Vector3(sin(orbit)*cos(elevation)*radius,maxf(-1.85,sin(elevation)*radius),cos(orbit)*cos(elevation)*radius)
 camera.look_at(Vector3(0,.16,-.5))
 camera.far=36000

func departing():return departure.phase!=Departure.Phase.AIR

func launch():
 if examining:inspect_bay(false)
 if bay:bay.reset(crew.size())
 reel.reset()
 victory.cleanup()
 ui.clean=false
 dialog=""
 state="flying"
 if mode==2:
  victory.prepare()
  game.prepare_duel()
 elif mode==DOGFIGHT:victory.prepare()
 drag=false
 look=Vector2.ZERO
 stick=Vector2.ZERO
 stick_x=0.
 stick_y=0.
 gun_at=-1.
 burst_start=-1.
 missile_at=-1.
 release_start=0.
 select_at=-1.
 thrust=.56
 speed=360.
 pos=Vector3(0,1460 if mode==2 else 620,6660)
 elapsed=0.
 pitch=0.
 bank=0.
 yaw=0.
 turn=0.
 roll=0
 roll_angle=0.
 slow=0.
 boost=0.
 gate=0
 notice_time=0.
 stunt=""
 rest=[0.,0.]
 time_scale=1.
 view=2
 world.generate(region)
 world.set_view(true,style)
 jet.get_node("Gear").hide()
 jet.get_node("Burn").show()
 var from_runway=runway_start and mode!=DOGFIGHT
 departure.begin(from_runway)
 if from_runway:
  game.clear()
  game.ammo=crew.size()
  game.warn=0.
  game.incoming=0.
  game.count=0
 else:game.reset()
 if mode==DOGFIGHT:dog.start()
 update_pods()
 camera.h_offset=0.
 camera.v_offset=0.
 set_view(0 if mode==DOGFIGHT or selected==preview_plane and mode==0 else 2)
 update_flight(0.)
 save_options()
 beep(475,.2,870)

func hangar():
 if mode==DOGFIGHT:dog.clear()
 if bay:bay.reset(crew.size())
 reel.reset()
 victory.cleanup()
 dialog=""
 state="menu"
 drag=false
 game.clear()
 departure.clear()
 vapor.reset()
 jet.global_transform=Transform3D.IDENTITY
 jet.get_node("Gear").show()
 jet.get_node("Burn").hide()
 jet.show()
 cockpit.hide()
 update_pods()
 world.set_view(false,style if style else 1)
 apply_quality()
 update_port()
 save_options()

func set_view(i):
 view=posmod(i,6)
 orbit_height=.252
 look=Vector2.ZERO
 around=.75
 camera.near=.035 if view==2 else .18
 if elapsed>.05:show_note(views[view],1.)

func finish(msg):
 if mode==DOGFIGHT:
  dog.capture(false)
  reel.capture(true)
  reel.select_clips()
 if mode==2 and not victory.active:
  victory.loss()
  if not departing():reel.capture(true)
 dialog="end"
 result=msg
 if mode==1 and gate==12 and (best<=0 or elapsed<best):
  best=elapsed
  save_options()
 beep(210,.42,76)
 if mode==2 and not departing() and not victory.active:
  reel.select_clips()
  reel.start()

func action(key):
 if key=="cancel_export":movie.cancel();return
 if movie.busy:return
 if movie.message!="":
  if key=="show_export" and movie.path!="":OS.shell_show_in_file_manager(movie.path)
  if key in ["dismiss_export","show_export"]:movie.dismiss()
  return
 if key in ["export_full","export_clips"]:
  movie.begin(key=="export_full")
  return
 match key:
  "settings":dialog="settings"
  "exit":dialog="confirm_exit"
  "cancel_exit":dialog=""
  "quit":
   save_options()
   get_tree().quit()
  "difficulty","rank0","rank1","rank2":
   if state!="menu" or mode!=DOGFIGHT:return
   dog.level=(dog.level+1)%3 if key=="difficulty" else int(key.right(1))
   save_options()
  "assist":
   if state!="menu" or mode!=DOGFIGHT or dog.level==2:return
   dog.assist=not dog.assist
   save_options()
  "departure":
   if mode==DOGFIGHT:return
   runway_start=not runway_start
   best=records[int(runway_start)]
   save_options()
  "start":launch()
  "back":hangar()
  "resume":
   dialog=""
   if mode==DOGFIGHT:dog.capture(true)
  "help":dialog="help"
  "dismiss":dialog="pause" if state=="flying" else ""
  "pause":
   dialog="pause";drag=false;stick=Vector2.ZERO
   if mode==DOGFIGHT:dog.capture(false)
  "sound":
   sound=not sound
   if not sound:cue.stop();game.boom.stop()
   if reel.active:reel.audio()
   else:victory.audio()
   save_options()
  "full":
   var win=get_window()
   win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
   save_options()
  "bay":
   if bay and state=="menu":
    if examining:bay.preview=not bay.preview
    else:inspect_bay(true)
  "spin":auto_spin=not auto_spin
  "reset":
   if examining:inspect_bay(false)
   else:az=HANGAR_AZIMUTH;elevation=HANGAR_ELEVATION;zoom=1.;auto_spin=false
  "blur":motion_blur=not motion_blur;save_options()
  "quality":quality=(quality+1)%levels.size();apply_quality();save_options()
  "paint":cycle_paint()
  "honors":dialog="honors"
  "skip":dialog="";victory.skip()
  "continue":reel.reset();victory.continue_free()
  "replay":reel.start()
  "recording":reel.start(true)
  "reel_speed":reel.control(KEY_UP)
  "reel_exit":reel.leave()
  "reel_pause":reel.control(KEY_SPACE)
  "reel_next":reel.control(KEY_RIGHT)
  "reel_prev":reel.control(KEY_LEFT)
  "style":style=(style+1)%4;world.set_view(false,style);apply_quality()
  "map":region=1-region
  "view":set_view(view+1)
  "sweep":fold=not fold
  "cobra":start_stunt("眼镜蛇")
  "leaf":start_stunt("落叶飘")
  "left":start_roll(1)
  "right":start_roll(-1)
  _:
   if key.begins_with("pc_"):pc.adjust(key)
   if key.begins_with("pick"):choose(int(key.trim_prefix("pick")))
   if key.begins_with("mode"):
    var next_mode=int(key.trim_prefix("mode"))
    if next_mode==DOGFIGHT and mode!=DOGFIGHT and selected!=0:choose(0)
    mode=next_mode
    update_pods()
 if not key in ["start","left","right","cobra","leaf"]:beep(600,.07)

func _input(e):
 if not ready_jet:return
 if pc.handle(e):return
 if movie.busy or movie.message!="":
  if e is InputEventKey and e.pressed and not e.echo:
   if e.keycode==KEY_ESCAPE:action("cancel_export" if movie.busy else "dismiss_export")
   elif e.keycode==KEY_ENTER and not movie.busy:action("dismiss_export")
  if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:ui.click(e.position)
  return
 if e is InputEventKey and e.pressed and not e.echo:
  var k=e.keycode
  if dialog=="confirm_exit":
   if k==KEY_ESCAPE:action("cancel_exit")
   elif k==KEY_ENTER:action("quit")
   return
  if dialog=="settings":
   if k in [KEY_ESCAPE,KEY_ENTER,KEY_F10]:action("dismiss")
   elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
    pc.active=true
    pc.navigate({KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[k])
   return
  if k==KEY_F11:action("full");return
  if k==KEY_M:action("sound");return
  if reel.active:
   reel.control(k)
   return
  if k==KEY_F and reel.available():
   action("recording")
   return
  if k==KEY_H and (victory.summary or dialog=="end") and not reel.clips.is_empty():
   action("replay")
   return
  if dialog=="honors":
   if k in [KEY_ESCAPE,KEY_ENTER,KEY_H]:dialog=""
   return
  if dialog!="":
   if k==KEY_ESCAPE or k==KEY_P:action("dismiss" if dialog=="help" else "back" if dialog=="end" else "resume")
   if k==KEY_ENTER:action("start" if dialog=="end" else "dismiss" if dialog=="help" else "resume")
   return
  if state=="flying" and mode==DOGFIGHT:
   if k in [KEY_ESCAPE,KEY_P]:action("pause")
   else:dog.handle_key(k)
   return
  if k==KEY_V and selected==4 and not victory.active:action("sweep")
  if state=="menu":
   match k:
    KEY_LEFT:choose(selected-1)
    KEY_RIGHT:choose(selected+1)
    KEY_ENTER,KEY_KP_ENTER:launch()
    KEY_F10:action("settings")
    KEY_T:action("difficulty" if mode==DOGFIGHT else "departure")
    KEY_G:action("assist")
    KEY_I:action("bay")
    KEY_U:action("honors")
    KEY_O:action("blur")
    KEY_H:ui.clean=not ui.clean
    KEY_0:action("reset")
    KEY_ESCAPE:
     if examining:inspect_bay(false)
     elif not ui.clean:action("exit")
     ui.clean=false
   return
  if victory.active:
   if victory.summary:
    if k in [KEY_ENTER,KEY_KP_ENTER]:action("continue")
    elif k==KEY_R:action("start")
    elif k==KEY_ESCAPE:action("back")
    return
   if k in [KEY_ENTER,KEY_KP_ENTER]:
    victory.skip()
    return
   if k in [KEY_J,KEY_G,KEY_K,KEY_L,KEY_F,KEY_B,KEY_N,KEY_R]:return
  match k:
   KEY_ESCAPE,KEY_P:action("pause")
   KEY_R:launch()
   KEY_C:if not stunt:set_view(view+1)
   KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6:if not stunt:set_view(k-KEY_1)
   KEY_Z:start_roll(1)
   KEY_X:start_roll(-1)
   KEY_B:action("cobra")
   KEY_N:action("leaf")
   KEY_J,KEY_K,KEY_L,KEY_F,KEY_G:
    if not departing() and mode!=1 and not stunt:game.key(k)
 if state=="flying" and mode==DOGFIGHT and dialog=="" and not reel.active and (e is InputEventMouseButton or e is InputEventMouseMotion):
  dog.handle_mouse(e)
  return
 if reel.active and e is InputEventMouseMotion:reel.reveal_controls()
 if reel.scrubbing and e is InputEventMouseMotion:
  ui.scrub(e.position.x)
  return
 if e is InputEventMouseButton:
  if not e.pressed:
   if e.button_index==MOUSE_BUTTON_LEFT:reel.scrubbing=false
   drag=false
   stick=Vector2.ZERO
   return
  if dialog=="settings" and e.button_index==MOUSE_BUTTON_RIGHT:
   for id in ui.taps:
    if id.begins_with("pc_") and ui.taps[id].has_point(e.position):pc.adjust(id,-1);return
  if e.button_index==MOUSE_BUTTON_LEFT and ui.click(e.position):return
  if dialog!="" or victory.summary or reel.active:return
  if state=="menu" and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   var step=.92 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.09
   if examining:bay.zoom=clampf(bay.zoom*step,.61,2.2)
   else:zoom=clampf(zoom*step,.56,1.6)
  if state=="flying" and view==5 and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   orbit_zoom=clampf(orbit_zoom*(.91 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.10),.5,1.45)
  if e.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_LEFT]:
   drag=true
   auto_spin=false
   mouse_last=e.position
 if e is InputEventMouseMotion and drag and dialog=="":
  if victory.summary or reel.active:return
  if state=="menu":
   if examining:
    bay.azimuth-=e.relative.x*.006
    bay.elevation=clampf(bay.elevation+.005*e.relative.y,-1.556,.05)
    return
   az-=e.relative.x*.006
   elevation=clampf(elevation+.005*e.relative.y,-.075,1.54)
  elif e.button_mask&MOUSE_BUTTON_MASK_RIGHT or view==5:
   if view==5:
    around-=e.relative.x*.008
    orbit_height=clampf(orbit_height+.007*e.relative.y,-1.85,1.7)
   else:look=(look+e.relative*.004).clamp(Vector2(-1.36,-.72),Vector2(1.36,.84))
  else:stick=((e.position-mouse_last)/105.).limit_length()

# On Windows, the OpenGL translation layer can keep allocating frames while
# a minimized window cannot present them. Stop drawing, but keep pumping OS
# events so that restore, close and pending video exports still work.
func suspend_window(minimized):
 if window_suspended==minimized:return
 window_suspended=minimized
 if minimized:
  saved_frame_cap=Engine.max_fps
  saved_render_loop=RenderingServer.render_loop_enabled
  RenderingServer.render_loop_enabled=false
  Engine.max_fps=15 if saved_frame_cap==0 else mini(15,saved_frame_cap)
  voice.volume_db=-80.
  dog.effects.mix(false,null,false,0.)
  dog.missile_tone.silence()
  departure.wheel_sound.volume_db=-80.
 else:
  RenderingServer.render_loop_enabled=saved_render_loop
  Engine.max_fps=saved_frame_cap

func _exit_tree():
 suspend_window(false)
 if is_instance_valid(voice):voice.stop()
 if is_instance_valid(cue):cue.stop()

func _notification(what):
 if ready_jet and what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  pc.clear_input()
  pc.focus_lost=true
 if ready_jet and what==NOTIFICATION_APPLICATION_FOCUS_IN:pc.focus_lost=false
 if movie and (movie.busy or movie.message!=""):return
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and ready_jet and reel.active:
  reel.scrubbing=false
  if not ("--test" in OS.get_cmdline_user_args() or "--tour" in OS.get_cmdline_user_args()):reel.paused=true;reel.audio()
  return
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="flying" and dialog=="" and ready_jet and not (OS.has_feature("editor") and "--test" in OS.get_cmdline_user_args()) and not "--shots" in OS.get_cmdline_user_args() and not "--tour" in OS.get_cmdline_user_args():action("pause")

func key(k):return maxf(float(Input.is_key_pressed(k)),pc.value(k))

func start_roll(side):
 if departing() or stunt or roll:return
 roll=side
 spin_time=0.
 victory.special_roll()
 beep(345,.4,95)

func start_stunt(kind):
 var j=0 if kind=="眼镜蛇" else 1
 if victory.active or departing() or stunt or roll or rest[j]>0:return
 stunt=kind
 stunt_t=0.
 beep(597,.52,88)

func animate_stunt(dt):
 for i in 2:rest[i]=maxf(0.,rest[i]-dt)
 slow=0.
 time_scale=1.
 leaf_roll=0.
 leaf_yaw=0.
 lift=0.
 if not stunt:return
 var leaf=stunt=="落叶飘"
 stunt_t+=dt/(6. if leaf else 4.6)
 var t=stunt_t
 if t>=1.:
  rest[1 if leaf else 0]=7.
  stunt=""
  return
 slow=smoothstep(0.,.20,t)*(1.-smoothstep(.79,1.,t))
 if leaf:
  var ph=TAU*(t-.10)*2.5
  leaf_roll=sin(ph)*.97*slow
  leaf_yaw=slow*(.22*sin(ph)-.49*cos(ph))
  lift=slow*(.38+.22*cos(2*ph-.53))
  time_scale=1.-slow*(.51+.17*sin(ph)*sin(ph))
 else:
  lift=1.98*smoothstep(.035,.48,t)*(1.-smoothstep(.54,.92,t))
  leaf_roll=.24*slow
  time_scale=1.-.84*slow

func update_flight(delta):
 if reel.active:
  reel.update(delta)
  return
 if mode in [2,DOGFIGHT] and not victory.active:reel.record_time+=delta
 animate_stunt(delta)
 var dt=victory.advance(delta) if victory.active else delta*time_scale
 var ag=agility[selected]
 if not departing() and not victory.active:elapsed+=dt
 notice_time-=dt
 if not drag and not (mode==DOGFIGHT and key(KEY_C)) and (not pc.active or pc.device<0):look=look.lerp(Vector2.ZERO,1.-exp(-5.*dt))
 thrust=clampf(thrust+(key(KEY_W)-key(KEY_S))*dt*.38,0.,1.)
 boost=lerpf(boost,key(KEY_SHIFT) if not departing() else 0.,1.-exp(-4.5*dt))
 if departing() and key(KEY_SHIFT):thrust=move_toward(thrust,1.,dt*.78)
 var cruise=125+420*thrust*pace[selected]
 var ideal=lerpf(cruise,780*pace[selected],boost)*(1.+.22*sweep)

 var steering=clampf(maxf(key(KEY_D),key(KEY_RIGHT))-maxf(key(KEY_A),key(KEY_LEFT))+stick.x,-1,1)
 var nose=clampf(key(KEY_DOWN)-key(KEY_UP)+stick.y,-1.,1.)
 if victory.active:
  ideal=minf(260.,ideal)
  if victory.summary:
   steering=0.
   nose=0.
   ideal=175.
  else:
   nose=clampf(nose,-.26,.38)
 # Keep the grip and glove in sync with the recorded control inputs on seek.
 var deflection=Vector2(steering,nose)
 if mode==DOGFIGHT:
  deflection=dog.fly(dt,steering,nose)
 elif departing():
  departure.move(dt,steering,nose,key(KEY_S)>0.)
 else:
  departure.transition=move_toward(departure.transition,0.,dt*.32)
  var wanted=ideal*(1.-(.89 if stunt=="落叶飘" else .74)*slow)-sin(pitch)*40
  speed=lerpf(speed,wanted,1.-exp(-((2.5+3*slow)*(1.-.85*departure.transition))*dt))
  normal_motion(dt,ag,steering,nose)
 if victory.active:victory.level_out(dt)
 if roll:deflection.x=-roll
 if stunt:deflection.y=clampf(lift,-1.,1.)
 var response=1.-exp(-14.*dt)
 stick_x=lerpf(stick_x,deflection.x,response)
 stick_y=lerpf(stick_y,deflection.y,response)
 update_switches()
 render_flight(delta,dt)

func normal_motion(dt,ag,steering,nose):
 var level=stunt!="" or Input.is_key_pressed(KEY_SPACE)
 bank=lerpf(bank,0. if level else -steering*1.21,1.-exp(-ag*4.25*dt))
 var up=selected==4 and nose>0
 var target=nose*(1.18-.53*sweep if up else 1.07)
 if departure.transition>0. and not stunt:
  target=lerpf(target,.18+clampf(nose,-1.,1.)*.12,departure.transition*departure.transition)
 var response=(.88-.34*sweep if up else .64)*ag
 pitch=lerpf(pitch,0. if level else target,1.-exp(-(5. if level else 1.62 if is_zero_approx(nose) else response)*dt))
 turn=lerpf(turn,(-sin(bank)*.59+(key(KEY_E)-key(KEY_Q))*.18)*ag,1.-exp(-5*dt))
 if victory.summary:turn=0.
 yaw+=turn*dt
 if roll:
  spin_time+=dt*sqrt(ag)/1.58
  if spin_time>=1.:
   if key(KEY_Z if roll>0 else KEY_X):spin_time-=1.
   else:roll=0;spin_time=0.
  roll_angle=roll*(spin_time*TAU-.72*sin(spin_time*TAU))
 var straight=Basis.from_euler(Vector3(pitch,-yaw,0))
 pos-=straight.z*speed*dt
 if stunt=="落叶飘":
  var ph=TAU*(stunt_t-.10)*2.5
  pos+=straight.x*slow*53*cos(ph)*dt
  pos.y-=slow*(31+15*cos(ph*2))*dt
 pos.y=minf(pos.y,8500.)

func render_flight(delta,dt):
 jet.transform=Transform3D(Basis.from_euler(Vector3(pitch+lift,-yaw+leaf_yaw,bank+roll_angle+leaf_roll)),pos)
 for fire in jet.get_node("Burn").get_children():fire.scale.z=(.28+thrust*.58+boost*.91+slow*.41)*(.98+.035*sin(elapsed*48))
 var first=view in [2,3]
 jet.visible=not first
 cockpit.visible=first and view==2
 if first:
  camera.transform=jet.transform
  camera.rotate_object_local(Vector3.UP,-look.x)
  camera.rotate_object_local(Vector3.RIGHT,-look.y)
  var ground=1.-smoothstep(0.,46.,pos.y-Departure.DECK-2.)
  camera.fov=(78 if view==2 else 70)+4*boost
  if departing():
   camera.position+=jet.basis*Vector3(0,ground*.046+.012*departure.rumble*sin(clock*91.),0.)
   camera.rotate_object_local(Vector3.RIGHT,-.038*ground)
  camera.near=.028
  if view==2:
   camera.rotate_object_local(Vector3.RIGHT,-.067)
   camera.position+=jet.basis*Vector3(turn*.032,sin(elapsed*5)*.002,-boost*.012)
   cockpit.update()
 else:
  camera.near=.16
  var follow=Basis.from_euler(Vector3(pitch*.86,-yaw,bank*.21))
  if mode==DOGFIGHT:follow=dog.chase_basis(dt)
  var d=46. if view==1 else 29.
  var a=0.
  var high=.32 if view==1 else .252
  if departing() and view==0:high-=.092*(1.-smoothstep(0.,28.,departure.height))
  var aim=follow.y*d*(.084 if departing() and view==0 else .106)
  if view==4 and not stunt:
   camera.position=pos+jet.basis*Vector3(-8.,1.4,5.)
   camera.look_at(pos-jet.basis.z*5.,jet.basis.y)
  else:
   if stunt:
    var t=stunt_t
    a=slow*(.87*cos(PI*t)+.12*sin(4*PI*t)) if stunt=="落叶飘" else -slow*(.77+.73*t)
    high=lerpf(high,.49+.36*sin(t*PI) if stunt=="落叶飘" else .23+.12*cos(t*TAU),slow)
    d=lerpf(d,39.,slow)
    aim*=1.-slow
   elif view==5:
    if not drag and not (mode==DOGFIGHT and key(KEY_C)):around+=dt*.32
    a=around
    high=orbit_height
    d=29.*orbit_zoom/sqrt(1.+high*high)
    aim=Vector3.ZERO
   else:
    a=-look.x
    high+=look.y
   camera.position=pos+(follow.z.rotated(Vector3.UP,a)+follow.y*high)*d
   camera.position.y=maxf(camera.position.y,maxf(world.floor_y(camera.position),departure.floor_at(camera.position))+2.)
   camera.look_at(pos+aim,follow.y)
   if stunt:camera.rotate_z(-leaf_roll*.09 if stunt=="落叶飘" else .18*slow)
  camera.fov=lerpf(62.+maxf(speed-320.,0.)*.018+6*boost,47.,slow)
 if mode==DOGFIGHT:dog.camera(dt)
 vapor.update(self,delta)
 world.update_world(dt,pos,gate if mode==1 and not departing() else -1)
 if victory.active:
  victory.after_camera(dt)
  return
 if departing():
  if mode==2:reel.capture(dialog=="end")
  return
 if pos.y<=maxf(world.floor_y(pos),departure.floor_at(pos))+3:finish("飞机触地");return
 if mode==1:
  var g=world.gates[gate].to_local(pos)
  if absf(g.z)<maxf(15,speed*dt) and Vector2(g.x,g.y).length()<154:
   gate+=1
   beep(710+gate*28,.21)
   show_note("通过第 %d 环"%gate,1.)
   if gate==12:finish("穿环完成")
 elif mode==DOGFIGHT:
  dog.tick(dt)
  if dog.ending>.9:finish(dog.outcome)
  else:reel.capture()
 else:
  game.tick(dt)
  if mode==2 and dialog=="" and not victory.active and not reel.active:
   reel.capture()
   if game.count==9:
    reel.select_clips()
    if bay:bay.reset(game.ammo)
    victory.begin(game.last_burst)
    reel.start()

# Pitch and volume (dB) for engine and wheels at the current viewpoint.
func flight_mix(inside):
 var pitch_scale=.59+speed/750.-slow*.33
 var engine_db=(-16. if inside else -11.)+boost*4.-slow*4.
 if departing():
  pitch_scale=.49+thrust*.44+speed*.0012
  engine_db=-26.+thrust*15.-(3. if inside else 0.)
 var rolling=-25.+departure.rumble*20. if departure.rumble>.01 else -80.
 return Vector4(pitch_scale,engine_db,.36+minf(speed,166.)*.003,rolling)

func _process(delta):
 # The headless display reports MINIMIZED even though no window exists.
 if DisplayServer.get_name()!="headless":
  suspend_window(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_MINIMIZED)
 if window_suspended:return
 if movie.busy:
  blur_pass.hide()
  ui.queue_redraw()
  return
 var dt=minf(.08,delta)
 pc.look(dt)
 if reel.active:
  reel.update(dt)
 elif dialog=="":
  clock+=dt
  wings(dt)
  if state=="menu":
   arrival=maxf(0.,arrival-dt*2.6)
   if bay:
    bay.step(dt,crew.size())
    if examining and not bay.preview and bay.amount==0.:inspect_bay(false)
   if auto_spin:
    if examining:bay.azimuth+=dt*.34
    else:az+=dt*.34
   update_port()
  else:update_flight(dt)
 var strength=boost if view in [0,1,3] else 0.
 blur_pass.visible=motion_blur and strength>.08 and state=="flying" and dialog=="" and not reel.active and not victory.active
 if blur_pass.visible:blur_pass.material.set_shader_parameter("amount",strength)
 var audible=sound and state=="flying" and dialog==""
 var mix=reel.flight_sound if reel.full else flight_mix(view==2)
 if reel.active:
  if not reel.full:
   mix.x=.48+reel.rate*.31
   mix.y=-24.
   mix.w=-80.
  audible=sound and not reel.paused and not reel.scrubbing
 elif victory.active:
  mix.y-=11. if not victory.summary else 6.
  victory.audio()
 var dog_audio=mode==DOGFIGHT and audible and (not reel.active or reel.original_view)
 var recorded=dog_audio and reel.active and reel.hud.has("dog")
 var duel=reel.hud.dog if recorded else dog
 dog.effects.mix(dog_audio,duel.player,reel.hud.view==2 if recorded else view==2,dt)
 var warning=dog_audio and (duel.incoming!=null or (duel.foe.lock_time>.34 and duel.foe.cooldown<=0.))
 dog.missile_tone.sync_cue(dog_audio,duel.player,duel.foe,dog.LOCK,warning)
 if not dog_audio:
  dog.signal_player.stop()
  dog.report.stop()
 game.boom.stream_paused=dialog!="" or reel.active
 voice.pitch_scale=mix.x
 voice.volume_db=lerpf(voice.volume_db,mix.y if audible else -80.,1. if reel.full else 1.-exp(-8.*dt))
 var wheels=departure.wheel_sound
 wheels.pitch_scale=mix.z
 wheels.volume_db=lerpf(wheels.volume_db,mix.w if audible else -80.,1. if reel.full else 1.-exp(-10.*dt))
 ui.queue_redraw()

func screenshots():
 await get_tree().process_frame
 await get_tree().process_frame
 var root=OS.get_environment("SKY_CAPTURE")
 var tour="--tour" in OS.get_cmdline_user_args()
 runway_start=false
 for i in 11:
  if i==1 and tour:
   choose(3)
   action("bay")
   await get_tree().create_timer(1.4).timeout
   print("TOUR bay preview ",bay.amount," / ",crew.size())
   action("bay")
   await get_tree().create_timer(.68).timeout
   launch()
   set_view(5)
   around=1.2
   orbit_height=-1.08
   orbit_zoom=.57
   game.key(KEY_L)
   await get_tree().create_timer(1.54).timeout
   print("TOUR bay closed ",bay.amount," ammo ",game.ammo)
   hangar()
   choose(0)
   runway_start=true
   launch()
   print("TOUR runway start ",pos)
   thrust=1.
   await get_tree().create_timer(3.).timeout
   set_view(0)
   await get_tree().create_timer(3.8).timeout
   stick=Vector2(0,1)
   await get_tree().create_timer(1.5).timeout
   stick=Vector2.ZERO
   await get_tree().create_timer(4.5).timeout
   print("TOUR runway airborne ",not departing()," height ",pos.y)
   runway_start=false
  if i==1:launch();elapsed=7.
  if i==2:set_view(0)
  if i==3:mode=2;launch();set_view(0)
  if i==4:hangar();choose(4);fold=true;sweep=1.;arrival=0.;wings(0.)
  if i==5:mode=1;region=1;style=1;launch();set_view(0)
  if i==6:style=2;launch()
  if i==7:hangar();choose(0);style=0;region=0;mode=0;launch();set_view(0);start_stunt("眼镜蛇");stunt_t=0. if tour else .39
  if i==8:launch();set_view(0);start_stunt("落叶飘");stunt_t=0. if tour else .40
  if i==9:style=3;launch();set_view(5)
  if i==10:style=0;launch();set_view(0);start_roll(1);spin_time=0. if tour else .18
  if tour:
   print("TOUR ",i,"  ",state,"  ",names[selected],"  ",views[view])
   await get_tree().create_timer(6.3 if i==8 else 5.0 if i==7 else 2.6).timeout
  else:
   for j in 7:await get_tree().process_frame
  await RenderingServer.frame_post_draw
  if OS.has_feature("editor") and root!="":get_viewport().get_texture().get_image().save_png(root+"/shot%d.png"%i)
 if tour:
  mode=2
  style=1
  launch()
  set_view(0)
  start_roll(1)
  await get_tree().create_timer(2.55).timeout
  game.key(KEY_J)
  game.key(KEY_K)
  await get_tree().create_timer(1.73).timeout
  print("TOUR first hit ",game.count," model ",game.last_model)
  var last=game.targets.front()
  for e in game.targets.slice(1):e.o.hide()
  game.targets=[last]
  game.count=8
  game.wave=3
  game.pop(last)
  await get_tree().process_frame
  await get_tree().process_frame
  print("TOUR highlights ",reel.clips.size())
  while reel.active:await get_tree().process_frame
  print("TOUR homecoming")
  await get_tree().create_timer(15.8).timeout
  start_roll(1)
  await get_tree().create_timer(16.8).timeout
  print("TOUR homecoming complete ",victory.summary)
 # Let the audio mixer release the last playbacks before the automated exit.
 set_process(false)
 for player in [voice,cue,departure.wheel_sound,reel.music,victory.music,victory.radio]:
  player.stop()
 await get_tree().create_timer(.25).timeout
 get_tree().quit()



