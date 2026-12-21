extends Node3D
const P=preload("res://parts.gd")
const Route=preload("res://vertical/route.gd")
const Vessel=preload("res://vertical/Meridian.glb")
const Fighter=preload("res://vertical/Sunrunner.glb")
const START=13000.
const BRIDGE=11100.
const CORE=22400.
const DECK=20.
var w
var mats=[]
var blocks=[]
var forest=[]
var dice=RandomNumberGenerator.new()
var scouts=[]
var patrol=[]
var hoops=[]
var hazard=[]
var spray=[]
var center
var portal
var sparks=[]
var blast_light
var pilot
var steam=[]
var vapor=[]
var shock
var tree_mat
var energy
var lead_mesh

func block(k,pos,dims,angle=0.):
 P.block(blocks[k],pos,dims,angle)
func beam(k,a,b,r):
 var basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 blocks[k].append(Transform3D(basis.scaled_local(Vector3(r,(b-a).length(),r)),(a+b)*.5))

func build(world):
 w=world
 dice.seed=8512
 mats=[P.mat("485765",.22),P.mat("959f9e"),P.mat("293945",.54),P.mat("d4d8ce"),P.mat("e9a833"),P.mat("ff5142",0,.33,3.),P.mat("79ffef",0,.33,3.),P.mat("e3ecf1")]
 for i in mats.size():blocks.append([])
 var art=Fighter.instantiate()
 lead_mesh=art.get_node("Hornet").mesh
 art.free()
 var ship=Vessel.instantiate()
 add_child(ship)
 ship.position=Vector3(0,DECK,START-65)
 for s in [-1,1]:
  for j in 5:
   var plane=P.mesh(self,lead_mesh,null,Vector3(20*s,DECK+1.6,START-40+j*25))
   plane.rotation.y=s*1.23
   block(2,plane.position-Vector3.UP*1.2,Vector3(5.3,.81,2.4))
  for i in 2:
   var pos=Vector3(s*(192+i*140),0,START+142.-i*580.)
   block(0,pos,Vector3(21,14,151))
   block(1,pos+Vector3.UP*11,Vector3(14,15,48))
   block(2,pos+Vector3.UP*19,Vector3(16,4,24))
   block(1,pos+Vector3.UP*28,Vector3(2,21,2))
   block(5,pos+Vector3.UP*39,Vector3(1.2,1.2,1.2))
  for j in 36:
   var t=j/35.
   block(3,Vector3((24+t*44)*s,.19,START-56+8*j),Vector3(1+dice.randf()*7*t,.11,8),s*.11)
 for i in 3:
  var o=P.mesh(self,lead_mesh,null)
  scouts.append(o)
 for i in 2:
  var rival=P.mesh(self,lead_mesh,null)
  patrol.append(rival)
  rival.hide()
 for j in 28:
  var mist=puff(self)
  mist.modulate=Color(.82,.94,1.,.35)
  steam.append(mist)
 for j in 26:
  var mist=puff(self)
  mist.hide()
  vapor.append(mist)
 build_pilot()
 build_bridge()
 build_forest()
 build_core()
 for i in range(3300,18220,980):
  var line=Route.at(i)
  for sign_x in [-1,1]:
   var p=Vector3(line.x+sign_x*(line.z+63),0,START-i)
   p.y=w.floor_y(p)
   block(2,p+Vector3.UP*14,Vector3(6,35,6))
   block(5,p+Vector3.UP*33,Vector3(5,6,5))
   block(1,p+Vector3.UP*9,Vector3(8,3,8))
   var orb=P.sphere(self,mats[5],p+Vector3.UP*234,5.)
   hazard.append(orb)
 for j in [6650,9270,14400,17100]:
  waterfall(j,1 if j<10000 else -1)
 P.quads(self,blocks,mats)
 blocks.clear()
 set_level(w.quality)

func puff(parent):
 var o=Sprite3D.new()
 o.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 o.shaded=false
 o.cast_shadow=0
 o.texture=w.get_parent().vapor.smoke_tex
 parent.add_child(o)
 return o

func build_pilot():
 pilot=P.node(self)
 var helmet=P.mat("ec6838",.4,.23)
 var visor=P.mat("112834",.86,.11)
 var suit=P.mat("304a4c")
 P.box(pilot,mats[2],Vector3(0,-.12,.23),Vector3(.61,.86,.18))
 P.sphere(pilot,suit,Vector3(0,-.49,0),.47).scale=Vector3(1.09,.85,.62)
 P.sphere(pilot,helmet,Vector3.ZERO,.252).scale=Vector3(.97,1.1,1.11)
 P.sphere(pilot,visor,Vector3(0,.012,-.118),.24).scale=Vector3(.995,.61,.93)
 P.sphere(pilot,mats[2],Vector3(0,-.14,-.24),.14).scale=Vector3(1.,.92,.84)
 for j in 15:
  P.sphere(pilot,mats[0] if j%2 else mats[2],Vector3(-.11*sin(j*.2),-.195-.025*j,-.313-.048*sin(j*.25)),.053)
 for s in [-1,1]:
  P.cyl(pilot,mats[0],Vector3(.237*s,-.012,0),.095,.062).rotation.z=PI*.5
  P.rod(pilot,mats[1],Vector3(.23*s,.027,-.006),Vector3(.093*s,-.14,-.275),.019)
  P.rod(pilot,mats[1],Vector3(.17*s,-.167,-.08),Vector3(.28*s,-.61,-.238),.061)
  P.box(pilot,mats[4],Vector3(.078*s,.223,-.104),Vector3(.043,.017,.175)).rotation.x=-.45
 for k in range(-2,3):
  P.box(pilot,mats[1],Vector3(k*.031,-.145,-.376),Vector3(.016,.073,.022))
 for k in range(5):
  P.box(pilot,mats[2],Vector3(0,-.115-.014*k,-.394),Vector3(.138,.006,.02))
 for s in [-1,1]:
  P.rod(pilot,mats[4],Vector3(.163*s,.158,-.113),Vector3(.196*s,.042,.036),.014)
  P.box(pilot,mats[2],Vector3(.258*s,-.42,-.214),Vector3(.112,.111,.053))
  P.box(pilot,mats[4],Vector3(.258*s,-.42,-.248),Vector3(.061,.073,.022))
 var last=Vector3.ZERO
 for j in 33:
  var a=PI*(j/32.-.5)
  var p=Vector3(.71*sin(a),.69*cos(a)-.25,.47)
  if j:P.rod(pilot,mats[2],p,last,.034)
  last=p
 pilot.hide()

func build_bridge():
 var origin=Vector3(Route.at(BRIDGE).x,0,START-BRIDGE)
 for i in range(-4,4):
  var pt=origin+Vector3(i*148+74,0,0)
  block(0,pt+Vector3.UP*215,Vector3(148,14,40))
  block(1,pt+Vector3.UP*223,Vector3(148,2,42))
  for side in [-1,1]:
   var base=pt+Vector3(0,225,side*18)
   block(2,base+Vector3.UP*28,Vector3(148,4.,3.))
   for j in range(6):
    var p=base+Vector3(-74+j*24.67,0,0)
    beam(2,p,p+Vector3.UP*28,2.3)
    beam(2,p+Vector3.UP*(28 if j%2 else 0),p+Vector3(24.67,0 if j%2 else 28,0),2.4)
 for i in range(-3,4,2):
  var foot=origin+Vector3(148*i,0,0)
  for s in [-1,1]:
   block(1,foot+Vector3(0,95,s*11),Vector3(25,230,15))
   for j in 5:block(0,foot+Vector3(0,j*45+13,s*11),Vector3(27,3,17))
  block(1,foot+Vector3.UP*195,Vector3(47,26,41))
  block(5,foot+Vector3.UP*255,Vector3(5,5,5))
  for side in [-1,1]:
   for k in 12:
    var a=k*PI/24
    var b=(k+1)*PI/24
    for z in [-13,13]:
     beam(1,foot+Vector3(side*(67-58*cos(a)),141+61*sin(a),z),foot+Vector3(side*(67-58*cos(b)),141+61*sin(b),z),13.)
 for x in [-105,105]:
  for y in [47,99,151]:block(6,origin+Vector3(x,y,23),Vector3(4,15,4))
 for i in range(-12,13):block(4,origin+Vector3(9*i,211,21),Vector3(5,5,1),.27)

func build_forest():
 tree_mat=P.shader("res://woodland.gdshader",{"tree":preload("res://landscape/pine.png"),"leaf":Vector3(.044,.107,.088),"limit":5200.})
 for band in 27:
  var trees=[]
  for j in 5600:
   var d=3050.+band*800.+dice.randf_range(0,800)
   var a=Route.at(d)
   var x=a.x+(-1 if j%2 else 1)*(a.z+dice.randf_range(14,970))
   var p=Vector3(x,0,START-d)
   p.y=w.floor_y(p)
   if p.y<1 or p.y>840 or absf(p.y-w.floor_y(p+Vector3.RIGHT*12))>10:continue
   var h=dice.randf_range(13,35)
   P.block(trees,p+Vector3.UP*h*.26,Vector3(.64*h,h,h))
  if trees.is_empty():continue
  var o=P.multi(self,QuadMesh.new(),tree_mat,trees)
  o.cast_shadow=0
  forest.append(o)

func waterfall(d,side):
 var line=Route.at(d)
 var mat=P.shader("res://vertical/cascade.gdshader",{"ripples":preload("res://landscape/swell.jpg")})
 var mesh=ImmediateMesh.new()
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
 for j in range(65):
  var x=line.x+side*(line.z+424.-j*7.)
  var p=Vector3(x,0,START-d)
  for sign_z in [1,-1]:
   var v=p+Vector3(0,0,sign_z*(17.+.2*j))
   v.y=maxf(2.,maxf(w.floor_y(v),w.floor_y(p))+6.)
   mesh.surface_set_uv(Vector2(.5+sign_z*.5,j/64.))
   mesh.surface_add_vertex(v)
 mesh.surface_end()
 var water=P.mesh(self,mesh,mat)
 water.cast_shadow=0
 for j in 8:
  var o=puff(self)
  o.position=Vector3(line.x+side*(line.z-4.),dice.randf_range(0,24),START-d+dice.randf_range(-28,28))
  o.modulate=Color(.82,.93,1.,.35)
  o.pixel_size=.76

func build_core():
 center=Vector3(Route.at(CORE).x,90,START-CORE)
 portal=P.node(self,center)
 energy=P.node(portal,Vector3.UP*169)
 var gold=P.mat("ff9f21",.12,.37,3.2)
 for i in 3:
  var ring=TorusMesh.new()
  ring.outer_radius=145.+i*7
  ring.inner_radius=ring.outer_radius-(4 if i==1 else 2)
  ring.ring_segments=10
  ring.rings=100
  var hoop=P.mesh(energy,ring,gold if i==1 else mats[6])
  hoop.rotation.x=PI/2
  hoops.append(hoop)
 for j in 12:
  var a=TAU*j/12
  var cross=Vector3(cos(a)*151,sin(a)*151,0)
  P.box(energy,mats[1],cross,Vector3(20,14,14)).rotation.z=a
  P.box(energy,gold,cross+Vector3.BACK*9,Vector3(11,7,6)).rotation.z=a
 for side in [-1,1]:
  for k in 3:
   var b=Vector3(side*(205+29*k),0,-55+58*k)
   var h=280.-46.*k
   P.cyl(portal,mats[2],b+Vector3.UP*h*.44,23.,h*1.2,13.,8)
   P.cyl(portal,mats[1],b+Vector3.UP*h,22.,21.,22.,8)
   P.cyl(portal,gold,b+Vector3.UP*(h+13),19.,9.)
   for n in 8:P.cyl(portal,mats[0],b+Vector3.UP*(10+n*24),24.-n,4.)
   P.cyl(portal,mats[6],b+Vector3.UP*(h+45),3.,64.)
 var ripple=TorusMesh.new()
 ripple.inner_radius=.988
 ripple.outer_radius=1.
 ripple.rings=128
 ripple.ring_segments=6
 var material=P.mat("79e8ff",.1,.33,1.7)
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 shock=P.mesh(self,ripple,material,center+Vector3.UP*1650.)
 shock.rotation.x=.43
 shock.cast_shadow=0
 shock.hide()
 var sim=w.get_parent()
 for j in 7:
  var fx=sim.game.Burst.new().make(self,sim.vapor.smoke_tex)
  fx.locate(center+Vector3(114.*sin(5*j),94.+j*43.,37.*j),Basis.IDENTITY,j+14)
  fx.scale=Vector3.ONE*(3.8+j*.71)
  fx.hide()
  sparks.append(fx)
 blast_light=OmniLight3D.new()
 add_child(blast_light)
 blast_light.position=center+Vector3.UP*470.
 blast_light.omni_range=1750.
 blast_light.light_color=Color("ff8039")
 blast_light.hide()
 for j in 52:
  var plume=puff(self)
  plume.set_meta("offset",Vector3(dice.randfn(0,126),dice.randf_range(35.,630.),dice.randfn(0,114)))
  spray.append(plume)
  plume.hide()

func set_level(q):
 for o in forest:
  o.visibility_range_end=[2600.,4800.,6450.,8250.][q]
  o.visibility_range_end_margin=140.
 tree_mat.set_shader_parameter("limit",[1950.,3850.,5480.,7200.][q])
func weather(style):
 tree_mat.set_shader_parameter("haze",w.land.get_shader_parameter("haze"))
 tree_mat.set_shader_parameter("lighting",[1.03,.73,.15,.67][style])
func advance(time):
 energy.rotation.z=time*.21
 for i in 3:hoops[i].rotation.y=sin(time*1.2+i)*.077
func display(frame,camera,aircraft):
 var d=frame.d
 var clock=frame.clock
 var age=frame.burst
 pilot.visible=frame.reverse
 if pilot.visible:pilot.global_transform=aircraft*Transform3D(Basis(Vector3.UP,sin(clock*3.)*.08),Vector3(0,1.98,-3.65))
 var vapor_strength=smoothstep(.24,.73,absf(frame.pitch)+absf(frame.bank)*.82)
 for j in vapor.size():
  var mist=vapor[j]
  mist.visible=vapor_strength>.01 and frame.view not in [2,3] and age<0. and d>1700.
  if not mist.visible:continue
  var f=fposmod(j*.17+clock*1.21,1.)
  mist.global_position=aircraft*Vector3((-1. if j%2 else 1.)*(2.6+2.9*f),.48+.66*f,1.2+f*9.)
  mist.pixel_size=.038+.053*f
  mist.modulate=Color(.89,.97,1.,.31*vapor_strength*(1.-f))
 shock.visible=age>0. and age<2.72
 if shock.visible:
  shock.scale=Vector3.ONE*(63.+1310.*(1.-exp(-age*1.35)))
  shock.material_override.albedo_color=Color(.54,.92,1.,.58*(1.-smoothstep(.15,2.72,age)))
 for j in steam.size():
  var o=steam[j]
  o.visible=d>0 and d<560
  if not o.visible:continue
  var f=fposmod(j*.68+clock*.69,1.)
  o.position=Vector3((1 if j%2 else -1)*f*5.,DECK+.24+f*3.,START-minf(d*.9,210.)+f*83.)
  o.pixel_size=.035+.24*f
  o.modulate.a=(1.-f)*.42
 for i in 3:
  var o=scouts[i]
  o.visible=d>760 and d<18900
  if not o.visible:continue
  var distance=d+[98.,142.,244.][i]
  var route=Route.at(distance)
  var x=route.x+[-44.,49.,-8.][i]*smoothstep(760.,1560.,d)
  var y=clampf(aircraft.origin.y*.44+73.+13.*i,72.,148.)
  o.position=Vector3(x,maxf(y,w.floor_y(Vector3(x,0,START-distance))+29.),START-distance)
  o.rotation=Vector3(.03,-atan((Route.at(distance+75).x-route.x)/75.),frame.bank*.84+.08*sin(clock*2.5+i))
 for i in patrol.size():
  var other=patrol[i]
  other.visible=frame.timer<12 and frame.stage<7
  if other.visible:
   var rel=1. if i else -1.
   other.position=aircraft.origin+Vector3(rel*(40.+frame.timer*37.),31.+frame.timer*15.,-130.-i*50.)
   other.rotation=Vector3(-.09,PI+rel*.14,rel*.46)
 for j in hazard.size():hazard[j].visible=frame.d<18000. and frame.alarm>.18 and sin(clock*14)>-.4
 portal.visible=age<.15
 for i in sparks.size():
  var fx=sparks[i]
  var a=age-i*.26
  if a>=0. and a<4.4:
   var rise=1340.+minf(460.,a*390.)+i*35.
   fx.position=center+Vector3(143.*sin(i*5.),rise,51.*i)
   fx.seek(a*.64+.02,camera)
  else:fx.hide()
 blast_light.visible=age>=0 and age<2.3
 if blast_light.visible:blast_light.light_energy=12.*exp(-age*2.)
 for j in spray.size():
  var o=spray[j]
  var t=age-.38-j*.029
  o.visible=t>0.
  if not o.visible:continue
  var offset=o.get_meta("offset")
  o.position=center+offset*(1.-exp(-t*1.7))+Vector3.UP*(1140.+t*171.)+Vector3.RIGHT*t*65.
  o.pixel_size=1.7+minf(t,6.)*1.35
  o.modulate=Color(1.,.46,.14,.48).lerp(Color(.102,.122,.147,.64),smoothstep(.07,1.55,t))
