extends Node3D
const P=preload("res://parts.gd")
const TRACK=preload("res://audio/home.wav")
const CALL=preload("res://audio/radio.wav")
const PALETTE=[Color("ff4846"),Color("30bcff"),Color("ffb638"),Color("56ffe2"),Color("ec68ff"),Color("8eff6c"),Color("fff7d3")]
const TITLES=["金色纪念","黑金幽灵","七机编队","极光之夜","X-9  朱雀"]
var sim
var active=false
var summary=false
var night=false
var t=0.
var duration=30.
var saved_time=0.
var hp=0
var score=0
var rank="S"
var wins=0
var streak=0
var medal_mask=0
var roster_mask=0
var earned=[]
var squad=[]
var ribbons=[]
var shells=[]
var smoke
var sparks
var trail_material
var star_material
var music
var radio
var radio_started=false
var fanfare=false
var last_burst=-1.
var roll_fx=0.
var roll_used=false
var formation_axis=Basis.IDENTITY
var rng=RandomNumberGenerator.new()
var start_light
var start_fog
var start_color
var start_ambient
var sun_dir
var fragments=[]
var flash
var escort_assets=[]
var focal=Vector3.ZERO
var shade=0.


func init(s):
 sim=s
 wins=maxi(0,int(sim.opt.get_value("honors","wins",0)))
 streak=maxi(0,int(sim.opt.get_value("honors","streak",0)))
 medal_mask=int(sim.opt.get_value("honors","medals",0))&31
 roster_mask=int(sim.opt.get_value("honors","planes",0))&255
 music=AudioStreamPlayer.new()
 music.stream=TRACK
 radio=AudioStreamPlayer.new()
 radio.stream=CALL
 add_child(music)
 add_child(radio)
 trail_material=StandardMaterial3D.new()
 trail_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 trail_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 trail_material.vertex_color_use_as_albedo=true
 trail_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 star_material=trail_material.duplicate()
 star_material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 smoke=ImmediateMesh.new()
 sparks=ImmediateMesh.new()
 for pair in [[smoke,trail_material],[sparks,star_material]]:
  var o=P.mesh(self,pair[0],pair[1])
  o.cast_shadow=0
  o.extra_cull_margin=2000.
 hide()

func unlocked(i):return (medal_mask & (1<<i))!=0
func store():
 sim.opt.set_value("honors","wins",wins)
 sim.opt.set_value("honors","streak",streak)
 sim.opt.set_value("honors","medals",medal_mask)
 sim.opt.set_value("honors","planes",roster_mask)
func loss():
 if streak>0:
  streak=0
  sim.save_options()

func award():
 wins+=1
 streak+=1
 if sim.selected<8:roster_mask|=1<<sim.selected
 earned=[]
 var conditions=[true,hp==5,streak>=3,night,roster_mask==255]
 for i in conditions.size():
  if conditions[i] and not unlocked(i):
   medal_mask|=1<<i
   earned.append(TITLES[i])
 sim.save_options()

func prepare():
 # Load lightweight shared scenes before the final burst to avoid a hitch.
 if not escort_assets.is_empty():return
 for i in 8:escort_assets.append(load("res://art/jet%d.glb"%i))

func begin(point):
 if active:return
 active=true
 summary=false
 night=sim.style==2
 t=0.
 roll_fx=0.
 roll_used=false
 saved_time=sim.elapsed
 hp=sim.game.hp
 score=sim.game.count
 rank="S" if hp>=4 else "A" if hp>=2 else "B"
 award()
 sim.result="对战胜利"
 sim.notice_time=0.
 sim.game.clear()
 sim.game.warn=0.
 sim.game.incoming=0.
 sim.cue.stop()
 sim.stunt=""
 sim.drag=false
 sim.stick=Vector2.ZERO
 sim.turn=0.
 sim.boost=0.
 sim.look=Vector2.ZERO
 radio_started=false
 fanfare=false
 last_burst=18.55
 shade=0.
 rng.seed=908+sim.selected
 formation_axis=Basis(Vector3.UP,-sim.yaw)
 focal=point
 prepare()
 var w=sim.world
 start_light=w.sun.light_energy
 start_color=w.sun.light_color
 start_fog=w.env.fog_light_color
 start_ambient=w.env.ambient_light_energy
 sun_dir=formation_axis*Vector3(-.27,.115,-1.).normalized()
 w.sky.set_shader_parameter("parade_sun",sun_dir)
 w.land.set_shader_parameter("parade_sun",sun_dir)
 for j in (6 if unlocked(2) else 4):
  var id=posmod(sim.selected+[1,3,5,7,2,4][j],8)
  var o=escort_assets[id].instantiate()
  add_child(o)
  for item in o.get_children():
   if item.name.begins_with("Charm") or item.name=="Gear":item.hide()
  o.hide()
  squad.append(o)
  ribbons.append([])
 ribbons.append([])
 show()
 burst(point,Color("ff9f35"),true)
 flash=Sprite3D.new()
 flash.texture=sim.vapor.smoke_tex
 flash.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 flash.shaded=false
 flash.position=point
 flash.cast_shadow=0
 add_child(flash)
 var hot=P.mat("ff752d",.24,.4,1.9)
 var dark=P.mat("27202c")
 for i in 28:
  var v=Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()*rng.randf_range(24.,82.)
  var o=P.box(self,hot if i%3 else dark,point,Vector3(rng.randf_range(.5,2.5),1.,rng.randf_range(1.4,5.2)))
  fragments.append([o,v])
 audio()

func audio():
 for player in [music,radio]:
  player.stream_paused=sim.dialog!=""
  player.volume_db=(-4. if player==music else -1.) if sim.sound else -80.

func cleanup():
 if not active:return
 active=false
 summary=false
 music.stop()
 radio.stop()
 smoke.clear_surfaces()
 sparks.clear_surfaces()
 if is_instance_valid(flash):flash.queue_free()
 for pair in fragments:pair[0].queue_free()
 fragments.clear()
 for o in squad:o.queue_free()
 squad.clear()
 ribbons.clear()
 shells.clear()
 sim.world.sky.set_shader_parameter("parade",0.)
 sim.world.land.set_shader_parameter("parade",0.)
 sim.world.sky.set_shader_parameter("aurora",0.)
 sim.world.land.set_shader_parameter("aurora",0.)
 hide()

func skip():
 if not active or summary:return
 t=duration
 radio.stop()
 radio_started=true
 if DisplayServer.get_name()!="headless":music.play(29.)
 fanfare=true
 finish()

func finish():
 summary=true
 sim.roll=0
 sim.roll_angle=0.
 sim.stick=Vector2.ZERO
 sim.drag=false
 sim.look=Vector2.ZERO
 sim.turn=0.
 sim.around=.66
 last_burst=t
 for a in ribbons:a.clear()
 smoke.clear_surfaces()

func continue_free():
 cleanup()
 sim.mode=0
 sim.world.set_view(true,sim.style)
 sim.game.reset()
 sim.update_pods()
 sim.elapsed=0.
 sim.drag=false
 sim.stick=Vector2.ZERO
 sim.show_note("自由飞行  ·  欢迎回家")
 sim.save_options()

func special_roll():
 if active and not summary and t>=15. and t<25. and not roll_used:
  roll_used=true
  roll_fx=3.8
  sim.beep(720,.6,145.)

func roll_scale():
 return 1.-.69*smoothstep(0.,.55,roll_fx)*(1.-smoothstep(3.16,3.8,roll_fx))

func advance(delta):
 t+=delta
 roll_fx=maxf(0.,roll_fx-delta)
 if t>=duration and not summary:finish()
 if not fanfare and t>=.56:
  fanfare=true
  if DisplayServer.get_name()!="headless":music.play()
 if not radio_started and t>=5.45:
  radio_started=true
  if DisplayServer.get_name()!="headless":radio.play()
 audio()
 # A separate clock keeps the soundtrack and the flypast in sync with the slow roll.
 sim.time_scale=(.2+.8*smoothstep(3.4,5.,t))*roll_scale()
 return sim.time_scale*delta

func level_out(dt):
 var p=sim
 var goal=0.
 var forward=Vector3(sin(p.yaw),0.,-cos(p.yaw))
 # Keep a completed run safe while the pilot looks around or reads the result.
 for d in [0.,.28,.65,1.2,1.85]:
  var q=p.pos+forward*p.speed*d
  goal=maxf(goal,p.world.floor_y(q)+180.)
 goal=maxf(goal,650.)
 p.pos.y=maxf(p.pos.y,p.world.floor_y(p.pos)+35.)
 if p.pos.y<goal:
  p.pos.y=move_toward(p.pos.y,goal,dt*minf(490.,(goal-p.pos.y)*1.55+8.))
  p.pitch=maxf(p.pitch,-.09)
 if summary:
  p.pitch=lerpf(p.pitch,0.,1.-exp(-4.*dt))
  p.bank=lerpf(p.bank,0.,1.-exp(-4.*dt))

func frame_camera():
 var p=sim
 if p.view in [2,3]:return
 var first=1.-smoothstep(2.35,4.7,t)
 var follow=Basis.from_euler(Vector3(p.pitch,-p.yaw,0))
 var high=lerpf(.3,.19,smoothstep(6.,11.,t))
 var widen=smoothstep(3.,10.,t)
 var d=lerpf(32.,65.,widen)+smoothstep(14.,19.,t)*24.
 var angle=.19*sin(t*.45)*widen
 if t>23.:
  var end=smoothstep(23.,29.7,t)
  d=lerpf(d,35.,end)
  angle=lerpf(angle,1.84+.25*sin((t-30.)*.31),end)
  high=lerpf(high,.13,end)
 if roll_fx>0.:
  angle+=(1.-roll_scale())*1.3
  d=lerpf(39.,d,roll_scale())
 var arm=follow.z.rotated(Vector3.UP,angle)
 var focus=p.pos+Vector3.UP*d*.078
 if first>.0:
  var delta=focal-p.pos
  first*=smoothstep(18.,114.,delta.dot(-follow.z))
  var dest=delta.normalized()
  arm=arm.lerp(-dest,first).normalized()
  focus=focus.lerp(p.pos+dest*55.,first)
  high=lerpf(high,.16,first)
 if t>=28.:
  var shift=smoothstep(28.,30.,t)
  var right=(focus-(p.pos+arm*d)).normalized().cross(Vector3.UP).normalized()
  focus+=right*d*.29*shift
 p.camera.position=p.pos+(arm+Vector3.UP*high)*d
 p.camera.position.y=maxf(p.camera.position.y,p.world.floor_y(p.camera.position)+5.)
 p.camera.look_at(focus,Vector3.UP)
 p.camera.fov=lerpf(47.,57.,widen)-10.*smoothstep(23.,30.,t)

func light_show():
 var w=sim.world
 var k=smoothstep(7.,17.,t)
 # Quantize the sky change to avoid rebuilding environment reflections on every frame.
 var next=floorf(k*40.)/40.
 if shade==next:return
 shade=next
 var param="aurora" if night else "parade"
 w.sky.set_shader_parameter(param,shade)
 w.land.set_shader_parameter(param,shade)
 w.sun.light_color=start_color.lerp(Color("85ddff" if night else "ffca83"),shade)
 w.sun.light_energy=lerpf(start_light,.98 if night else 1.15,shade)
 w.env.ambient_light_energy=lerpf(start_ambient,.49 if night else .55,shade)
 w.env.fog_light_color=start_fog.lerp(Color("18354e" if night else "ffbb86"),shade)

func wing_offset(i):
 var side=-1. if i%2==0 else 1.
 var j=floorf(i*.5)
 var arrive=smoothstep(4.3+j*.8,9.6+j*.74,t)
 var pass_by=sin(PI*arrive)
 var x=lerpf(128.+j*65.,21.+j*23.,arrive)
 var z=lerpf(72.+j*27.,-50.-j*11.,arrive)
 var y=lerpf(44.+j*14.,4.+j*9.,arrive)+sin(t*1.6+i*.56)*.82
 x-=pass_by*15.
 var dash=smoothstep(14.5+j*.47,18.9+j*.38,t)
 var fan=smoothstep(17.35+j*.41,24.8+j*.28,t)
 var return_to_wing=smoothstep(24.,30.,t)
 x+=(-12.*dash+fan*(130.+j*112.))*(1.-return_to_wing)
 if j==0:
  # The inner pair pass above the canopy at staggered heights before splitting.
  var cross=smoothstep(15.,17.4,t)*(1.-smoothstep(17.4,19.2,t))
  x-=cross*23.
  y+=cross*(29.+side*11.)
 z-=(dash*111.+fan*205.)*(1.-return_to_wing)
 y+=(dash*18.+fan*(116.-j*70.))*(1.-return_to_wing)
 if return_to_wing>0.:
  y+=return_to_wing*(4.+j*2.)
  x+=return_to_wing*(6.+j*3.)
 return Vector3(side*x,y,z)

func draw_parade(dt):
 var p=sim
 var basis=Basis.from_euler(Vector3(p.pitch*.8,-p.yaw,p.bank*.24))
 formation_axis=formation_axis.slerp(basis,1.-exp(-5.*dt)).orthonormalized()
 var first=p.view in [2,3]
 smoke.clear_surfaces()
 var show_trails=t>14.35 and t<26.4
 if show_trails:smoke.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in squad.size():
  var o=squad[i]
  o.visible=t>=4.2
  if not o.visible:continue
  var side=-1 if i%2==0 else 1
  var fan=sin(PI*smoothstep(16.9,25.,t))
  var v=wing_offset(i)
  if first and t>25.:
   v.z-=smoothstep(25.,29.,t)*16.
  o.position=p.pos+formation_axis*v
  o.position.y=maxf(o.position.y,p.world.floor_y(o.position)+30.)
  o.basis=formation_axis*Basis.from_euler(Vector3(fan*(.35-.14*floorf(i/2.)),-side*fan*.55,side*(.12*sin(t*1.1+i)-.96*fan)))
  if show_trails:
   var at=formation_axis.inverse()*(o.position-p.pos+o.basis.z*7.)
   ribbon(i,at,dt,PALETTE[i])
 if show_trails:
  ribbon(squad.size(),formation_axis.inverse()*(p.jet.basis.z*8.),dt,PALETTE[6])
  smoke.surface_end()

func ribbon(i,point,dt,col):
 var a=ribbons[i]
 var fade=smoothstep(14.35,15.4,t)*(1.-smoothstep(23.9,26.4,t))
 var rate=130.
 if a.size()==0:a.append([point+Vector3.BACK*.1,.001])
 if a.size()>1 and a[1][1]<.027:a[0][0]=point
 else:a.push_front([point,0.])
 while a.size()>88 or a.back()[1]>2.4:a.pop_back()
 for j in range(1,a.size()):
  a[j][1]+=dt
  a[j][0].z+=dt*rate
  a[j][0].y+=dt*(.7+sin(3.*a[j][1]+i))
 var prev=[]
 for j in a.size():
  var e=a[j]
  var center=sim.pos+formation_axis*e[0]
  var u=e[1]/2.4
  var radius=(1.16+u*4.2)*(.93+.07*sin(e[1]*11.-t*5.))
  var dir=(sim.camera.position-center).normalized().cross(formation_axis.z)
  if dir.length()<.01:dir=formation_axis.x
  dir=dir.normalized()*radius
  var a1=fade*pow(maxf(0.,1.-u),1.45)*smoothstep(12.,42.,sim.camera.position.distance_to(center))
  var row=[center-dir*1.48,center-dir*.56,center+dir*.56,center+dir*1.48]
  if j>0:
   for k in 3:
    for l in [0,1,2,1,3,2]:
     var idx=k+l%2
     var alpha=a1*(.95 if idx in [1,2] else .01)
     smoke.surface_set_color(Color(col,alpha))
     smoke.surface_add_vertex(row[idx] if l<2 else prev[idx])
  prev=row


func burst(origin,color,impact=false):
 var dirs=[]
 for j in (78 if impact else 70):
  var y=rng.randf_range(-1.,1.)
  var r=sqrt(1.-y*y)
  var a=rng.randf()*TAU
  dirs.append(Vector3(cos(a)*r,y,sin(a)*r)*rng.randf_range(.74,1.16))
 shells.append({"pos":origin,"color":color,"dirs":dirs,"start":t,"impact":impact})

func light_streak(a,b,col,radius):
 var v=(b-a).cross(sim.camera.global_position-a)
 if v.length_squared()<.00001:return
 v=v.normalized()*radius
 for i in [0,1,2,1,3,2]:
  sparks.surface_set_color(Color(col,col.a if i<2 else col.a*.11))
  sparks.surface_add_vertex((a if i<2 else b)+(v if i%2==0 else -v))

func fireworks():
 var p=sim
 var dt=t-last_burst
 if t>18.75 and dt>(1.65 if summary else .74):
  last_burst=t
  var cam=p.camera
  var away=cam.global_basis
  var x=rng.randf_range(-.84,.82)
  var y=rng.randf_range(.1,.34)
  if summary:x=rng.randf_range(-.81,-.16)
  var spot=cam.global_position+away*Vector3(x,y,-1.)*rng.randf_range(485.,735.)
  var airfield=sim.departure.global_position
  var local=cam.to_local(airfield)
  if not summary and local.z< -350 and absf(local.x/local.z)<.68 and rng.randf()<.58:
   spot=airfield+Vector3(x*255.,sim.pos.y+150.,y*315.)
  burst(spot,PALETTE[rng.randi_range(0,6)])
  if not summary:p.beep(95.,.42,35.)
 sparks.clear_surfaces()
 for e in shells.duplicate():
  if t-e.start>(4. if e.impact else 2.1):shells.erase(e)
 if shells.is_empty():return
 sparks.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for e in shells:
  var age=(t-e.start)*(.48 if e.impact else 1.)
  var alpha=1.-smoothstep(.55,1.96,age)
  var radius=(78. if e.impact else 114.)*(1.-exp(-age*2.2))
  var origin=e.pos
  if not e.impact:
   origin+=p.pos-e.base if e.has("base") else Vector3.ZERO
   if not e.has("base"):e["base"]=p.pos
  var c=e.color.lerp(Color.WHITE,.67*exp(-age*4.))
  var fall=Vector3.DOWN*age*age*19.
  for j in e.dirs.size():
   var u=e.dirs[j]
   var a=origin+u*radius+fall
   var b=a-u*maxf(4.,radius*.34/(1.+2.5*age))-fall*.37
   c.a=alpha*(.78+.21*sin(21.*age+j))
   light_streak(a,b,c,1.22)
   light_streak(a,a-u*3.,Color(1.,.93,.77,alpha),1.65)
  if age<.55:
   for j in 18:
    var ray=p.camera.basis*Vector3(cos(j*PI/9.),sin(j*PI/9.),0.)
    light_streak(origin,origin+ray*(62.-age*90.),Color(1.,.62,.27,(.55-age)*1.15),6.)
 sparks.surface_end()

func after_camera(dt):
 frame_camera()
 if is_instance_valid(flash):
  var age=t*.49
  var alpha=1.-smoothstep(.31,1.95,age)
  flash.visible=alpha>0.
  flash.modulate=Color(1.,.46,.12,alpha)
  flash.pixel_size=1.8+sin(minf(1.,age)*PI)*1.25
  for pair in fragments:
   var o=pair[0]
   o.visible=alpha>0.
   if not o.visible:continue
   o.position=focal+pair[1]*age+Vector3.DOWN*age*age*26.
   o.rotation=pair[1]*age*.075
   o.scale=Vector3.ONE*maxf(.01,alpha)
  if alpha<=0.:
   flash.queue_free()
   flash=null
   for pair in fragments:pair[0].queue_free()
   fragments.clear()
 light_show()
 draw_parade(dt)
 fireworks()


