extends Node3D
const P=preload("res://parts.gd")
const DECK=8.0
const CENTER=9600.
const START=10580.
const END=8520.
const HALF_WIDTH=26.
const READY=82.
enum Phase { AIR, ROLL, CLIMB }
var phase=Phase.AIR
var strip
var retract=0.
var height=0.
var rumble=0.
var transition=0.
var pull=0.
var runway_left=0.
var sim
var gear_base=2.08
var wheel_sound

func build(s):
 sim=s
 position=Vector3(0,DECK,CENTER)
 strip=P.shader("res://strip.gdshader",{"grit":s.world.grit,"pavement":preload("res://landscape/asphalt.png"),"turf":preload("res://landscape/turf.jpg")})
 s.world.strip=strip
 var tarmac=PlaneMesh.new()
 tarmac.size=Vector2(258,2160)
 var surface=P.mesh(self,tarmac,strip)
 surface.cast_shadow=0
 var ash=P.mat("737e85",.08)
 var light_ash=P.mat("adb9c1",.24)
 var dark=P.mat("25364a",.4)
 var window=P.mat("19364b",.48,.17)
 var steel=P.mat("556370",.43)
 var yellow=P.mat("f8a938")
 var white=P.mat("fff6dc",0,.7,1.45)
 var blue=P.mat("23baff",0,.55,2.25)
 var red=P.mat("ff4833",0,.5,2.)
 var mint=P.mat("25ffac",0,.45,2.)
 var concrete=P.mat("495358")
 var blocks=[[],[],[],[],[],[],[],[],[],[],[]]
 P.block(blocks[10],Vector3(0,-5.35,0),Vector3(450,10.2,2200))
 for side in [-1,1]:
  P.block(blocks[0],Vector3(side*174,-.31,0),Vector3(90,.54,2160))
  for i in 109:
   var z=-1080+i*20
   var id=6 if z> -780 else 5
   P.block(blocks[id],Vector3(side*27.15,.18,z),Vector3(.58,.27,.66))
   P.block(blocks[7],Vector3(side*77,.18,z),Vector3(.42,.2,.57))
   if i%2==0:P.block(blocks[6],Vector3(side*.92,.04,z),Vector3(.16,.07,.41))
   if i%10==0 and i>0 and i<108:
    var d=Vector3(side*38,0,z)
    P.block(blocks[2],d+Vector3.UP*.87,Vector3(3.,1.64,.43))
    P.block(blocks[5],d+Vector3(0,1.61,.245),Vector3(3.,.15,.03))
    var marker=Label3D.new()
    marker.text=str(i*20)
    marker.pixel_size=.022
    marker.font_size=42
    marker.modulate=Color("ffdd7e")
    marker.position=d+Vector3(0,.81,.24)
    marker.outline_size=0
    marker.shaded=false
    add_child(marker)
  for j in range(1,49):
   var z=-1080+j*44
   for offset in [132.,194.]:
    P.block(blocks[2],Vector3(side*offset,-.024,z),Vector3(46,.052,.11))
  for j in 9:
   var z=915-j*233+side*39
   var x=side*(145 if j%2 else 157)
   var h=12+j%3*3
   P.block(blocks[1],Vector3(x,h*.5,z),Vector3(56,h,83))
   P.block(blocks[2],Vector3(x,h,z),Vector3(58,1,86))
   P.block(blocks[4],Vector3(x,h+1.2,z),Vector3(43,1.54,80))
   P.block(blocks[3],Vector3(x-side*28.15,h*.422,z),Vector3(.4,h*.8,70.))
   for r in 14:
    P.block(blocks[2],Vector3(x-side*28.44,1.+r*(h*.052),z),Vector3(.25,.11,69.))
   for r in range(-4,5):
    P.block(blocks[0],Vector3(x,h+2.1,z+r*8.),Vector3(46,.29,.47))
   for u in range(-3,4):
    P.block(blocks[4],Vector3(x-side*28.6,h*.419,z+u*10),Vector3(.66,h*.84,.71))
    P.block(blocks[6],Vector3(x-side*28.65,h*.89,z+u*10),Vector3(.51,.28,4.2))
   for u in [-1,1]:
    P.block(blocks[3],Vector3(x,h*.68,z+u*41.68),Vector3(51,h*.21,.52))
    P.block(blocks[5],Vector3(x,h*.25,z+u*41.7),Vector3(55,.91,.52))
    P.block(blocks[8],Vector3(x-22*side,h+1,z+u*41.4),Vector3(.38,.51,.38))
  for j in 24:
   var z=j*90-1040
   P.block(blocks[4],Vector3(103*side,7.,z),Vector3(.28,14,.28))
   P.block(blocks[2],Vector3(103*side,14.15,z),Vector3(1.1,1.06,4.1))
   P.block(blocks[6],Vector3(102.4*side,14.15,z),Vector3(.2,.81,3.7))
  for j in 7:
   var p=Vector3(107*side,0,870-j*318+side*34)
   P.block(blocks[5],p+Vector3.UP*1.2,Vector3(2.3,1.31,5.2))
   P.block(blocks[1],p+Vector3(0,2.3,1.18),Vector3(2.1,1.29,2.21))
   P.block(blocks[3],p+Vector3(0,2.41,1.21),Vector3(2.24,.74,2.25))
   for u in [-1,1]:
    P.block(blocks[2],p+Vector3(0,.51,u*1.69),Vector3(2.42,1.,1.06))
    P.block(blocks[6],p+Vector3(u*.78,1.16,2.61),Vector3(.34,.32,.1))
    P.block(blocks[8],p+Vector3(u*.77,1.,-2.61),Vector3(.3,.21,.1))
   P.block(blocks[5],p+Vector3(0,3.14,1.18),Vector3(1.21,.34,.43))
   for k in 9:
    var q=p+Vector3(0,0,k*4.7+8.)
    P.block(blocks[8 if k%2 else 6],q+Vector3.UP*.55,Vector3(1.3,1.1,3.8))
    P.block(blocks[6],q+Vector3.UP*1.18,Vector3(.75,.22,3.4))
 for j in range(-12,13):
  P.block(blocks[8],Vector3(j*2.2,.17,-1078),Vector3(.61,.3,.7))
  P.block(blocks[9],Vector3(j*2.2,.17,1078),Vector3(.61,.3,.7))
 # Glazed airport tower, beacon and terminal.
 var tower=P.node(self,Vector3(101,0,702))
 P.cyl(tower,light_ash,Vector3.UP*15,5.3,30.,3.9,12)
 P.cyl(tower,dark,Vector3.UP*29.4,7.85,2.1,8.2,12)
 P.cyl(tower,window,Vector3.UP*33,6.62,5.7,8.35,12)
 P.cyl(tower,dark,Vector3.UP*36.25,8.84,.94,8.84,12)
 P.cyl(tower,light_ash,Vector3.UP*37.3,7.85,1.1,5.,12)
 for i in 12:
  var a=i*TAU/12
  var axis=Vector3(sin(a),0,cos(a))
  P.rod(tower,steel,axis*6.62+Vector3.UP*30.21,axis*8.35+Vector3.UP*35.8,.14)
  P.cyl(tower,steel,axis*3+Vector3.UP*39.,.075,4.2+i%3)
 P.cyl(tower,steel,Vector3.UP*41.,.19,11.)
 P.sphere(tower,red,Vector3.UP*46.6,.37)
 for i in 3:
  var p=Vector3(-127,0,584+39*i)
  P.cyl(self,light_ash,p+Vector3.UP*7,14.,14.)
  P.cyl(self,yellow,p+Vector3.UP*11.5,14.08,1.1)
  P.cyl(self,steel,p+Vector3.UP*14,14.2,1.,11.)
 P.quads(self,blocks,[ash,light_ash,dark,window,steel,yellow,white,blue,red,mint,concrete])
 var number=Label3D.new()
 number.text="3 6"
 number.pixel_size=.126
 number.font_size=102
 number.rotation.x=-PI/2
 number.position=Vector3(0,.034,939)
 number.modulate=Color("deded7")
 number.outline_size=0
 number.shaded=true
 add_child(number)
 wheel_sound=AudioStreamPlayer.new()
 add_child(wheel_sound)
 wheel_sound.stream=s.voice.stream
 wheel_sound.volume_db=-80
 if DisplayServer.get_name()!="headless":wheel_sound.play()

func floor_at(p):
 if absf(p.x)<225 and absf(p.z-CENTER)<1100:return DECK
 return 0.

func begin(on_strip):
 var gear=sim.jet.get_node("Gear")
 gear_base=-gear.get_aabb().position.y
 gear.scale=Vector3.ONE
 gear.position=Vector3.ZERO
 gear.visible=on_strip
 phase=Phase.ROLL if on_strip else Phase.AIR
 retract=0.
 transition=0.
 height=0.
 pull=0.
 rumble=0.
 runway_left=START-END
 strip.set_shader_parameter("wet",1. if sim.style==3 else 0.)
 strip.set_shader_parameter("winter",float(sim.region))
 if on_strip:
  sim.pos=Vector3(0,DECK+gear_base,START)
  sim.speed=0.
  sim.thrust=0.
  sim.world.sun.shadow_enabled=sim.quality!=0
  sim.jet.get_node("Burn").hide()
 update_shadow()

func clear():
 phase=Phase.AIR
 rumble=0.
 transition=0.
 sim.jet.get_node("Gear").scale=Vector3.ONE
 sim.jet.get_node("Gear").position=Vector3.ZERO

func update_shadow():
 strip.set_shader_parameter("plane_pos",sim.pos-position if phase!=Phase.AIR else Vector3(0,12000,0))

func move(dt,steer,nose,braking):
 var p=sim
 if phase==Phase.ROLL:
  var was_ready=p.speed>=READY
  if braking:
   p.thrust=move_toward(p.thrust,0.,dt*1.45)
   p.speed=move_toward(p.speed,0.,dt*36.)
  else:
   var a=p.thrust*19.7*p.pace[p.selected]-1.6-p.speed*.022
   p.speed=clampf(p.speed+a*dt,0.,166.)
  p.jet.get_node("Burn").visible=p.thrust>.13
  var rolling=clampf(p.speed/45.,0.,1.)
  p.yaw=lerpf(p.yaw,steer*.082*rolling,1.-exp(-4.2*dt))
  p.pos+=Vector3(sin(p.yaw),0.,-cos(p.yaw))*p.speed*dt
  runway_left=maxf(0.,p.pos.z-END)
  if absf(p.pos.x)>HALF_WIDTH:
   p.finish("偏离跑道")
  elif p.pos.z<=END:
   p.finish("滑跑超出跑道")
  elif p.speed>=READY and not braking:
   if not was_ready:p.beep(760,.24,1180.)
   pull=move_toward(pull,maxf(0.,nose),dt*2.75)
  else:pull=move_toward(pull,0.,dt*3.)
  p.pitch=.126*pull
  p.pos.y=DECK+gear_base*cos(p.pitch)+2.28*sin(p.pitch)
  rumble=rolling*(.23+.77*p.speed/166.)
  if pull>.72 and p.speed>=READY and not braking and p.dialog=="":
   phase=Phase.CLIMB
   p.jet.get_node("Burn").show()
   p.beep(460,.32,900.)
   rumble=0.
 else:
  retract+=dt
  p.speed=move_toward(p.speed,255.+p.thrust*100.,dt*(25.+p.thrust*22.))
  p.pitch=lerpf(p.pitch,.185+.104*maxf(0.,nose),1.-exp(-2.5*dt))
  p.yaw=lerpf(p.yaw,steer*.12,1.-exp(-2.5*dt))
  p.bank=lerpf(p.bank,-steer*.28,1.-exp(-3.5*dt))
  p.pos-=Basis.from_euler(Vector3(p.pitch,-p.yaw,0)).z*p.speed*dt
  height=p.pos.y-DECK-gear_base
  var t=smoothstep(.48,2.58,retract)
  var gear=p.jet.get_node("Gear")
  gear.scale.y=maxf(.02,1.-t*.96)
  gear.position.y=t*.13
  gear.visible=t<1.
  if height>=128. and t>=1.:
   phase=Phase.AIR
   transition=1.
   p.world.sun.shadow_enabled=false
   p.elapsed=0.
   p.show_note("起飞成功  ·  "+p.modes[p.mode],2.)
   p.game.reset()
   p.update_pods()
 update_shadow()

