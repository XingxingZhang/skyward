extends Node
const Route=preload("res://vertical/route.gd")
const Valley=preload("res://vertical/valley.gd")
const HUD=preload("res://vertical/overlay.gd")
const START=Valley.START
const BRIDGE=Valley.BRIDGE
const CORE=Valley.CORE
const ENTRY=3500.
const EXIT=24500.
const STAGES=["甲板待命","弹射离舰","雪谷穿越","穿越桥洞","翻越山脊","俯冲穿环","紧急拉升","冲出峡谷","任务完成"]
const TITLES=["初次出击","峡谷幽灵","分秒必争","绝境逢生","天空传奇"]
const LEVELS=["新手","标准","王牌"]
const SECONDS=[210.,150.,150.]
const RATE=1.5
var s
var difficulty=1
var medals=0
var earned=[]
var best=0.
var checkpoint={}
var d=0.
var phase=0
var intro=0.
var time_left=150.
var alarm=0.
var clean=true
var linked=false
var burst=-1.
var gray=0.
var load_g=1.
var vertical=0.
var lateral=0.
var lane=0.
var warning_time=0.
var reverse=false
var cleared=false
var guide={}
var music
var in_stage=false
var original_body
var shot_time=-1.
var gray_pass
var score_start=0.
var jet_height=2.
var marks=[]

func init(p):
 s=p
 medals=s.opt.get_value("vertical","medals",0)
 best=s.opt.get_value("vertical","best",0.)
 difficulty=clampi(s.opt.get_value("vertical","difficulty",1),0,2)
 music=AudioStreamPlayer.new()
 music.stream=preload("res://vertical/score.wav")
 music.volume_db=-10.
 add_child(music)
func create_gray(parent):
 var rect=ColorRect.new()
 rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rect.material=ShaderMaterial.new()
 rect.material.shader=preload("res://vertical/gray.gdshader")
 parent.add_child(rect)
 rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 rect.hide()
 return rect
func shade(rect,frame):
 rect.visible=not frame.is_empty() and frame.gray>.01 and frame.burst<0.
 if rect.visible:rect.material.set_shader_parameter("stress",frame.gray)
func store():
 s.opt.set_value("vertical","medals",medals)
 s.opt.set_value("vertical","best",best)
 s.opt.set_value("vertical","difficulty",difficulty)
func earn(i):
 if (medals & (1<<i))==0:
  medals|=1<<i
  earned.append(TITLES[i])
  s.save_options()
func audio():
 music.stream_paused=s.dialog!="" or s.reel.active
 music.volume_db=-9. if s.sound else -80.
func cleanup():
 if not in_stage:return
 music.stop()
 gray_pass.hide()
 s.world.city.pilot.hide()
 if original_body:
  s.jet.get_node("Body").mesh=original_body
  original_body=null
  s.set_finish()
 s.departure.show()
 in_stage=false
func brief():
 if s.examining:s.inspect_bay(false)
 s.mode=3
 s.ui.clean=false
 s.dialog="vertical"
 s.drag=false
 s.stick=Vector2.ZERO
 s.ui.taps.clear()
func key(k):
 if s.dialog=="vertical":
  match k:
   KEY_ESCAPE:s.action("cancel_brief")
   KEY_ENTER,KEY_KP_ENTER:s.action("start")
   KEY_LEFT,KEY_RIGHT:difficulty=posmod(difficulty+(1 if k==KEY_RIGHT else -1),3)
  return true
 if s.dialog in ["end","pause"] and k==KEY_R:
  retry()
  return true
 if s.dialog!="":return false
 if k in [KEY_W,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and phase==0:
  if k==KEY_W:intro=0.
  catapult()
  return true
 if k in [KEY_J,KEY_K,KEY_G,KEY_F,KEY_L,KEY_B,KEY_N,KEY_Z,KEY_X]:return true
 return false
func retry():
 if checkpoint.is_empty() or difficulty==2 or cleared:s.launch()
 else:s.launch(true)
func begin(rewind):
 in_stage=true
 s.jet.get_node("Gear").show()
 jet_height=-s.jet.get_node("Gear").get_aabb().position.y
 if s.selected==5:
  original_body=s.jet.get_node("Body").mesh
  s.jet.get_node("Body").mesh=s.world.city.lead_mesh
  s.set_finish()
 d=0.
 shot_time=-1.
 phase=0
 intro=-5.4
 time_left=SECONDS[difficulty]
 alarm=0.
 clean=true
 linked=false
 burst=-1.
 gray=0.
 load_g=1.
 lateral=0.
 vertical=0.
 lane=0.
 warning_time=0.
 reverse=false
 cleared=false
 marks=[]
 earned=[]
 s.yaw=0.
 s.bank=0.
 s.speed=0.
 s.thrust=.34
 s.game.ammo=0
 s.update_pods()
 s.pos=Vector3(0.,Valley.DECK+jet_height,START)
 s.set_view(0)
 s.jet.get_node("Burn").show()
 if rewind and not checkpoint.is_empty():
  d=checkpoint.d
  time_left=checkpoint.time
  clean=checkpoint.clean
  score_start=checkpoint.d
  phase=2
  intro=0.
  s.speed=258.
  s.thrust=.8
  s.pos=Vector3(Route.at(d).x,108.,START-d)
  s.jet.get_node("Gear").hide()
  s.jet.get_node("Burn").show()
  s.yaw=course(d)
  s.show_note("检查点重试",1.5)
 else:
  score_start=0.
  checkpoint={}
 if DisplayServer.get_name()!="headless":music.play(0.)
 audio()
 tick(0.)

func catapult():
 if phase!=0:return
 if intro<0.:
  intro=0.
  return
 phase=1
 s.thrust=1.
 s.jet.get_node("Burn").show()
 s.beep(255.,.38,825.)
func course(u):
 return atan((Route.at(u+65).x-Route.at(u-65).x)/130.)
func height_goal(u):
 if u<17800.:return 108.
 return Route.at(u).y+lerpf(125.,195.,smoothstep(17600.,18200.,u))
func cap():
 return [310.,240.,193.][difficulty]
func path_at(u):
 return Vector3(Route.at(u).x,height_goal(u),START-u)
func checkpoint_at(mark):
 if difficulty<2:
  checkpoint={"d":d,"time":time_left,"clean":clean}
  s.show_note("检查点   /   "+mark,1.9)
func frame():
 return {"d":d,"clock":s.elapsed,"intro":intro,"stage":phase,"timer":time_left,"alarm":alarm,
  "cap":cap(),"gray":gray,"g":load_g,"reverse":reverse,"burst":burst,"bank":s.bank,"lane":lane,
  "linked":linked,"difficulty":difficulty,"speed":s.speed,"pos":s.pos,"thrust":s.thrust,
  "yaw":s.yaw,"pitch":s.pitch,"view":s.view,"note":s.notice if s.notice_time>0. else "",
  "yaw_hint":course(d+340.)-course(d)}
func interpolate(a,b,u):
 var f=(a if u<1. else b).duplicate()
 for k in ["d","clock","intro","timer","alarm","gray","g","bank","lane","speed","thrust","yaw","pitch","pos","yaw_hint"]:
  f[k]=lerp(a[k],b[k],u)
 if a.burst>=0.:f.burst=lerpf(a.burst,b.burst,u)
 return f
func fail(reason):
 if s.dialog!="":return
 s.result=reason
 s.dialog="end"
 s.drag=false
 s.stick=Vector2.ZERO
 music.stop()
 s.beep(175.,.54,62.)
 s.save_options()
func finish():
 cleared=true
 earn(3)
 if clean:earn(1)
 if time_left>=15.:earn(2)
 if difficulty==2:earn(4)
 var used=(SECONDS[difficulty]-time_left)/RATE
 if difficulty==1 and score_start==0. and (best<=0 or used<best):best=used
 s.result="任务完成"
 s.dialog="end"
 s.drag=false
 s.stick=Vector2.ZERO
 music.stop()
 s.save_options()
 s.beep(430.,.64,890.)
func tick(dt):
 if s.dialog!="":return
 s.notice_time-=dt
 s.look=s.look.lerp(Vector2.ZERO,1.-exp(-dt*4.))
 if phase==0:
  intro=minf(0.,intro+dt)
  if intro==0. and s.key(KEY_W)>0:catapult()
  if phase==0:
   present(0.)
   return
 var prev_d=d
 var prev_phase=phase
 var old_speed=vertical
 s.elapsed+=dt
 s.reel.record_time+=dt
 if phase==1:
  s.speed=minf(253.,s.speed+dt*52.)
 else:
  s.thrust=clampf(s.thrust+(s.key(KEY_W)-s.key(KEY_S))*.55*dt,0.,1.)
  var target=lerpf(170.,270.,s.thrust)+s.key(KEY_SHIFT)*35.
  s.speed=lerpf(s.speed,target,1.-exp(-dt*1.48))
 s.boost=move_toward(s.boost,1. if phase==1 or s.key(KEY_SHIFT)>0. else 0.,dt*2.)
 d+=s.speed*dt
 var path=Route.at(d)
 if phase==1:
  s.pos.y=Valley.DECK+jet_height+(108.-Valley.DECK-jet_height)*smoothstep(183.,965.,d)
  s.pitch=.18*smoothstep(130.,355.,d)*(1.-smoothstep(490.,990.,d))
  s.bank=-.24*smoothstep(390.,965.,d)*(1.-smoothstep(1430.,2040.,d))
  var gear=s.jet.get_node("Gear")
  gear.scale.y=maxf(.05,1.-smoothstep(246.,490.,d))
  gear.visible=d<490.
  if prev_d<225. and d>=225.:earn(0)
  if d>=ENTRY:
   phase=2
   s.thrust=.81
   time_left=SECONDS[difficulty]
   s.beep(880.,.37,1330.)
   checkpoint_at("峡谷入口")
 else:
  # Arcade lane assist follows the bend. Banking moves within the channel.
  var input_x=clampf(maxf(s.key(KEY_D),s.key(KEY_RIGHT))-maxf(s.key(KEY_A),s.key(KEY_LEFT))+s.stick.x,-1.,1.)
  var input_y=clampf(s.key(KEY_DOWN)-s.key(KEY_UP)+s.stick.y,-1.,1.)
  var bend=course(d+240.)-course(d)
  var force=[.0,42.,95.][difficulty]
  lateral=lerpf(lateral,input_x*141.-bend*force-lane*[.76,.32,.13][difficulty],1.-exp(-dt*4.5))
  lane+=dt*lateral
  var climb=input_y*231.
  if difficulty==1 and d>17650. and d<EXIT and absf(input_y)<.08:
   # Damp small height errors after the player releases the controls.
   climb=clampf((height_goal(d+110.)-s.pos.y)*1.8,-65.,65.)
  if difficulty==0 and absf(input_y)<.03:
   climb=clampf((height_goal(d+143.)-s.pos.y)*1.82,-201.,201.)
  vertical=lerpf(vertical,climb,1.-exp(-dt*4.6))
  if phase!=7:s.pos.y+=vertical*dt
  s.pitch=lerpf(s.pitch,atan2(vertical,s.speed),1.-exp(-dt*5.5))
  s.bank=lerpf(s.bank,clampf(-input_x*.86-bend*.98,-1.25,1.25),1.-exp(-dt*4.7))
  if not cleared and phase<7:
   time_left=maxf(0.,time_left-dt*RATE)
   if time_left<=0.:fail("巡逻队抵达 · 时间耗尽")
  if d<18000.:
   phase=3 if d>=9720. and d<BRIDGE+120. else 2
   if s.pos.y>cap():
    clean=false
    alarm+=dt/[3.2,1.85,1.25][difficulty]
    if alarm>=1.:fail("越过警戒带 · 信号中断")
   else:alarm=maxf(0.,alarm-dt*.78)
   if prev_d<8900. and d>=8900.:checkpoint_at("翠松桥前")
   if prev_d<=BRIDGE+25 and d>=BRIDGE-25:
    if absf(lane)>108. or s.pos.y<18. or s.pos.y>181.:fail("未穿过中央桥洞")
   if prev_d<BRIDGE+34 and d>=BRIDGE+34:s.beep(590.,.24,970.)
   if prev_d<17000. and d>=17000.:checkpoint_at("冰脊前")
  elif d<20350.:
   phase=4
   alarm=0.
  elif d<CORE:
   phase=5
  elif d<EXIT:
   phase=6
   if not linked:
    if Vector2(lane,s.pos.y-259.).length()>[143.,133.,116.][difficulty]:fail("错过能量环")
    else:
     linked=true
     s.beep(1180.,.24,365.)
  elif phase<7 and s.dialog=="":
   phase=7
   burst=0.
   shot_time=s.elapsed
   s.beep(122.,.55,34.)
   if s.sound and DisplayServer.get_name()!="headless":s.game.boom.play()
  if phase==7:
   burst+=dt
   vertical=0.
   s.pos.y=maxf(s.pos.y,1340.+460.*smoothstep(.0,2.8,burst))
   s.pitch=lerpf(s.pitch,.08,1.-exp(-dt*3.))
   if burst>=5.4:finish()
  warning_time-=dt
  if (alarm>0. or (time_left<15. and phase<7)) and warning_time<=0.:
   s.beep(950.,.105,760.)
   warning_time=.4 if alarm>.52 else .76
  load_g=lerpf(load_g,1.+minf(8.6,maxf(0.,vertical-old_speed)/maxf(.001,dt)*.024+maxf(0.,vertical)*.025),1.-exp(-dt*5.))
  var stress=clampf((load_g-3.)/4.,0.,1.) if phase==6 or phase==7 else .0
  gray=move_toward(gray,stress*[.46,.84,.94][difficulty],dt*(1.43 if stress>gray else .49))
 s.yaw=course(d)+atan2(lateral,s.speed)*.45
 s.pos.x=path.x+lane
 s.pos.z=START-d
 if phase!=7 and (s.pos.y<=s.world.floor_y(s.pos)+4. or (d<17980. and absf(lane)>path.z+72.)):fail("触碰峡谷边界")
 if s.pos.y>1950. and phase<7:fail("飞离任务空域")
 present(dt)
 var event=prev_phase!=phase or s.dialog!=""
 s.reel.capture(event or prev_d<180. and d>=180. or prev_d<808. and d>=808.)
 if prev_d<310 and d>=310:mark("弹射离舰")
 if s.dialog=="" and prev_d<BRIDGE and d>=BRIDGE:mark("穿越翠松桥")
 if prev_d<20350 and d>=20350:mark("翻越冰脊")
 if prev_d<CORE and linked:mark("穿越能量环")
 if prev_phase<7 and phase==7:marks.append([s.elapsed+1.25,"极限撤离"])
 if s.dialog!="":make_clips()

func mark(label):
 marks.append([s.elapsed,label])
func make_clips():
 var r=s.reel
 r.clips.clear()
 if r.duration()<.6:return
 if marks.is_empty():mark("最后航迹")
 for m in marks:
  var frames=[]
  var point=minf(m[0],r.duration())
  for f in r.recording:
   if f.stamp>=point-2.35 and f.stamp<=point+2.4:frames.append(f)
  if frames.size()>=2:
   r.clips.append({"frames":frames,"at":point,"type":"vertical","wave":0,"name":m[1]})
func present(dt):
 s.render_flight(dt,dt)
 var c=s.camera
 reverse=false
 if phase==0:
  if intro< -3.35:
   var t=(intro+5.4)/2.05
   c.position=s.pos+Vector3(-87.+56.*t,60.-39.*t,153.-91.*t)
   c.look_at(s.pos+Vector3(0.,3.,-35.))
   c.fov=51.
  elif intro< -1.66:
   c.position=s.pos+Vector3(1.8+intro*.52,.1,12.+intro*.41)
   c.look_at(s.pos+Vector3(0.,0.,7.))
   c.fov=41.
   s.jet.get_node("Burn").show()
  elif intro<0.:
   reverse=true
  else:
   c.position=s.pos+Vector3(-6.,4.,26.)
   c.look_at(s.pos+Vector3(0,1.,-3.))
   c.fov=50.
  s.jet.show()
  s.cockpit.hide()
 if phase==1 and d<180. and s.view==0:reverse=true
 if reverse:
  c.position=s.jet.global_transform*Vector3(0,2.13,-4.63)
  c.look_at(s.jet.global_transform*Vector3(0,1.93,-3.65),s.jet.basis.y)
  c.near=.055
  c.fov=65.
 if phase==1 and d>=180. and d<808. and s.view==0:
  c.position=s.pos+Vector3(24.+d*.013,2.+d*.008,-36.)
  c.look_at(s.pos+Vector3(0,1.,0))
  c.fov=42.
 if phase==7:
  cine(c,s.jet.global_transform,frame())
  s.cockpit.hide()
  s.jet.show()
 if gray>.04 or (phase==1 and d<230.):
  c.rotate_object_local(Vector3.BACK,.006*sin(s.elapsed*62.)*(gray+.42))
 guide=frame()
 shade(gray_pass,guide)
 s.world.city.display(guide,c,s.jet.global_transform)

func cine(cam,craft,f):
 var p=craft.origin
 if f.burst>=0.:
  var age=f.burst
  var behind=(s.world.city.center+Vector3.UP*(1290.+age*103.)-p).normalized()
  var arm=Vector3(-behind.z,0,behind.x).normalized()
  cam.position=p-behind*(37.+1.8*age)+arm*(10.+1.35*age)+Vector3.UP*3.
  cam.look_at(p+behind*23.+Vector3.UP*1.45)
  cam.fov=37.+age*1.05
  cam.rotate_object_local(Vector3.BACK,.08*cos(age*.94))
 else:
  var basis=Basis.from_euler(Vector3(f.pitch,-f.yaw,0))
  var swing=sin(f.clock*1.9)*.71
  cam.position=p+(basis.z.rotated(Vector3.UP,swing)*34.+Vector3.UP*8.)
  cam.position.y=maxf(cam.position.y,s.world.floor_y(cam.position)+4.)
  cam.look_at(p+Vector3.UP*1.3)
  cam.fov=47.
 cam.near=.17
