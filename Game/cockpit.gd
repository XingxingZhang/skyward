extends Node3D
const P=preload("res://parts.gd")
const Dials=preload("res://instruments.gd")
var displays=[]
var stick
var throttle
var black=P.mat("141c24",.31,.37)
var shell=P.mat("34414a",.4,.43)
var trim=P.mat("515e64",.54,.39)
var bright=P.mat("aab3aa",.47,.3)
var led=P.mat("7cffe0",.05,.4,1.35)
var amber=P.mat("ffc055",.14,.32,1.)
var danger=P.mat("da502d")
var frames=[]
var sim
var buttons=[[],[],[],[],[],[]]

func build(s):
 sim=s
 var type=s.selected%3
 shell.albedo_color=[Color("3b4e53"),Color("273745"),Color("384149")][type]
 var width=1.08+type*.042
 if s.selected in [2,4,5]:
  for side in [-1,1]:
   P.rod(self,black,Vector3(.59*side,.475,-.87),Vector3(.84*side,.2,-.39),.025)
   P.rod(self,trim,Vector3(.60*side,.495,-.87),Vector3(.85*side,.21,-.39),.009)
 if s.selected in [1,3,6]:
  for side in [-1,1]:
   for i in 6:
    P.box(self,led if i%3 else amber,Vector3(side*(.35+i*.033),-.273-i*.005,-.727),Vector3(.024,.013,.01))
 # Outer canopy hoop, headliner, seal, cross bolts and the two sill rails.
 var prev=[]
 for j in 37:
  var a=PI*(j/36.0-.5)
  var pt=Vector3(sin(a)*width,cos(a)*1.04-.37,-.93+.18*absf(sin(a)))
  var inside=pt+Vector3(-sin(a)*.045,-cos(a)*.045,.018)
  if j>0:
   P.rod(self,black,prev[0],pt,.044)
   P.rod(self,trim,prev[1],inside,.012)
  if j%3==0:P.sphere(self,bright,pt+Vector3(0,0,.045),.008)
  prev=[pt,inside]
 var windows=P.mat("93ceea",.17,.15)
 windows.albedo_color=Color(.43,.74,.93,.045)
 windows.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 windows.cull_mode=BaseMaterial3D.CULL_DISABLED
 var glass=P.sphere(self,windows,Vector3(0,-.24,0),1.5)
 glass.scale=Vector3(.91,.85,1.25)
 glass.cast_shadow=0
 for side in [-1,1]:
  var x=side*width
  P.rod(self,shell,Vector3(x,-.37,-.75),Vector3(.66*side,-.29,.93),.079)
  P.rod(self,trim,Vector3(x,-.3,-.77),Vector3(.67*side,-.22,.86),.02)
  P.rod(self,black,Vector3(x,-.37,-.75),Vector3(.398*side,-.358,-1.019),.085)
  P.box(self,black,Vector3(.85*side,-.79,-.5),Vector3(.52,.72,1.6))
  P.box(self,shell,Vector3(.64*side,-.53,-.61),Vector3(.41,.045,.89))
  for i in 8:
   for j in 3:
    var q=Vector3((.54+.088*j)*side,-.49,-.35-i*.075)
    P.block(buttons[1],q,Vector3(.05,.025,.035))
    P.block(buttons[4 if (i+j)%6 else 5],q+Vector3.UP*.014,Vector3(.026,.005,.012))
  # Faceted ledges above the displays.
  var hood=P.box(self,black,Vector3(.541*side,-.323,-.93),Vector3(.574,.095,.38))
  hood.rotation.y=-side*.23
  hood.rotation.z=-side*.17
  var corner=P.box(self,shell,Vector3(.82*side,-.374,-.83),Vector3(.155,.095,.225))
  corner.rotation.z=-side*.2
  for j in 3:P.block(buttons[4 if j!=1 else 5],Vector3((.747+.045*j)*side,-.359,-.712),Vector3(.031,.012,.007))
 P.box(self,shell,Vector3(0,-.615,-1.09),Vector3(1.72,.658,.375))
 P.box(self,black,Vector3(0,-.275,-1.027),Vector3(.602,.12,.378))
 for i in 3:screen(i)
 # HUD combiner with luminous bevel and two supports.
 var pane=P.mat("8deeff",.01,.13)
 pane.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 pane.albedo_color=Color(.25,.85,.81,.078)
 P.box(self,pane,Vector3(0,-.066,-.975),Vector3(.48,.326,.007)).rotation.x=-.22
 for side in [-1,1]:
  P.rod(self,trim,Vector3(side*.241,-.213,-.937),Vector3(side*.241,.094,-1.008),.0045)
  P.rod(self,black,Vector3(side*.26,-.24,-.893),Vector3(side*.24,-.112,-.955),.017)
  P.sphere(self,led,Vector3(side*.24,-.113,-.949),.005)
 P.rod(self,trim,Vector3(-.24,.094,-1.008),Vector3(.24,.094,-1.008),.0045)
 P.box(self,led,Vector3(0,-.211,-1.035),Vector3(.236,.008,.033))
 for sgn in [-1,1]:
  for j in 5:
   var q=Vector3(sgn*(.075+.037*j),-.277,-.828)
   P.block(buttons[1],q,Vector3(.032,.036,.042))
   P.block(buttons[4 if j!=3 else 5],q+Vector3(0,0,.022),Vector3(.019,.005,.004))
 stick=P.node(self,Vector3(.179,-.816,-.54))
 P.cyl(stick,trim,Vector3.UP*.16,.029,.32)
 P.cyl(stick,black,Vector3.UP*.38,.049,.17,.057)
 P.box(stick,black,Vector3(0,.48,0),Vector3(.12,.091,.104))
 P.sphere(stick,danger,Vector3(.022,.502,.058),.014)
 P.sphere(stick,bright,Vector3(-.023,.47,.057),.012)
 throttle=P.node(self,Vector3(-.48,-.51,-.46))
 P.rod(throttle,black,Vector3(-.083,0,0),Vector3(.083,0,0),.052)
 P.box(throttle,trim,Vector3.UP*.029,Vector3(.105,.06,.062))
 P.quads(self,buttons,[black,shell,trim,bright,led,amber])

func screen(i):
 var cockpit=P.node(self,Vector3((i-1)*.547,-.524 if i!=1 else -.496,-.824 if i!=1 else -.871))
 cockpit.rotation.y=-(i-1)*.223
 cockpit.rotate_object_local(Vector3.RIGHT,-.175)
 P.box(cockpit,black,Vector3.ZERO,Vector3(.534,.427,.09))
 P.box(cockpit,shell,Vector3(0,0,.049),Vector3(.497,.39,.017))
 var vp=SubViewport.new()
 vp.size=Vector2i(480,330)
 vp.disable_3d=true
 vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(vp)
 var dial=Dials.new()
 dial.sim=sim
 dial.channel=i
 vp.add_child(dial)
 dial.size=Vector2(480,330)
 displays.append(dial)
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.albedo_texture=vp.get_texture()
 var quad=QuadMesh.new()
 quad.size=Vector2(.414,.286)
 P.mesh(cockpit,quad,m,Vector3(0,0,.059)).cast_shadow=0
 for s in [-1,1]:
  for j in 7:
   var p=Vector3((j-3)*.053,.169*s,.064)
   P.box(cockpit,black,p,Vector3(.038,.028,.013))
   P.box(cockpit,led if (i+j)%4==0 else bright,p+Vector3.BACK*.0076,Vector3(.016,.003,.002))
  for j in 5:
   var pt=Vector3(s*.231,(j-2)*.051,.065)
   P.box(cockpit,black,pt,Vector3(.024,.032,.013))
   P.box(cockpit,bright,pt+Vector3.BACK*.008,Vector3(.007,.013,.003))
  for k in [-1,1]:
   var knob=P.cyl(cockpit,trim,Vector3(.223*s,k*.164,.076),.022,.037)
   knob.rotation.x=PI/2
   P.box(cockpit,bright,knob.position+Vector3(0,.01,.019),Vector3(.0028,.014,.002))

func update():
 stick.rotation.z=sim.bank*.25
 stick.rotation.x=sim.pitch*.31-.29
 throttle.position.z=-.46-sim.thrust*.175
 for d in displays:d.queue_redraw()

