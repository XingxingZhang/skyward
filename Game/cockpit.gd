extends Node3D
const P=preload("res://parts.gd")
const Dials=preload("res://instruments.gd")
var sim
var displays=[]
var stick
var throttle
var graphite=P.mat("20262b",.36,.52)
var shell=P.mat("39434a",.39,.44)
var alloy=P.mat("78838b",.67,.37)
var rubber=P.mat("101417",.09,.77)
var cap=P.mat("323a3e",.24,.42)
var ivory=P.mat("ccdad3",.22,.52,.17)
var amber=P.mat("ffae40",.08,.42,.46)
var red=P.mat("bd3e29",.22,.52)
var green=P.mat("79e8b1",.08,.45,.6)
var bins={}

# Batch repeated hardware (fasteners, rubber keys and their painted legends).
func instance(geo,mat,loc,scale,axis=Basis.IDENTITY):
 var key=[geo,mat]
 if not bins.has(key):bins[key]=[]
 bins[key].append(Transform3D(axis.scaled_local(scale),loc))

func flush(parent):
 for key in bins:
  var mesh=BoxMesh.new() if key[0]==0 else CylinderMesh.new()
  if key[0]!=0:
   mesh.radial_segments=16
   mesh.rings=1
  P.multi(parent,mesh,key[1],bins[key]).cast_shadow=0
 bins.clear()

func bar(p,dim,m,rot=0.):
 instance(0,m,p,dim,Basis(Vector3.BACK,rot))

func disc(p,r,depth,m):
 instance(1,m,p,Vector3(r*2,depth*.5,r*2),Basis(Vector3.RIGHT,PI*.5))

func screw(p,r=.008):
 disc(p,r*1.32,.003,rubber)
 disc(p+Vector3.BACK*.002,r,.003,alloy)
 var a=p.x*58+p.y*113
 bar(p+Vector3.BACK*.004,Vector3(r*1.55,.002,.001),rubber,a)
 bar(p+Vector3.BACK*.004,Vector3(r,.0015,.001),rubber,a+PI*.5)

func knob(p,r):
 disc(p,r*1.25,.011,rubber)
 disc(p+Vector3.BACK*.008,r,.019,alloy)
 disc(p+Vector3.BACK*.019,r*.94,.026,graphite)
 for j in 16:
  var a=j*TAU/16.
  var d=Vector3(sin(a),cos(a),0)
  bar(p+d*r*.93+Vector3.BACK*.019,Vector3(.003,.003,.022),rubber,-a)
  if j%2==0:bar(p+d*r*1.43,Vector3(.002,.006,.004),ivory,-a)
 disc(p+Vector3.BACK*.032,r*.81,.004,cap)
 bar(p+Vector3(.004,.006,.035),Vector3(.003,r*.83,.001),ivory,-.56)

# Chamfered solids use flat face normals to catch edge light without a
# separate draw call for every bevel.
func plate(parent,loc,width,height,depth,corner,lip,mat):
 var mesh=SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 mesh.set_smooth_group(-1)
 var rings=[]
 for inset in [0.,lip]:
  var x=width*.5-inset
  var y=height*.5-inset
  var z=depth*.5 if inset>0. else depth*.5-lip
  var c=maxf(.001,corner-inset*.5)
  var ring=[]
  for pt in [Vector2(-x+c,y),Vector2(x-c,y),Vector2(x,y-c),Vector2(x,-y+c),Vector2(x-c,-y),Vector2(-x+c,-y),Vector2(-x,-y+c),Vector2(-x,y-c)]:
   ring.append(Vector3(pt.x,pt.y,z))
  rings.append(ring)
 var back=[]
 for pt in rings[0]:back.append(Vector3(pt.x,pt.y,-depth*.5))
 rings.push_front(back)
 for i in 8:
  var j=(i+1)%8
  for k in 2:
   var a=rings[k]
   var b=rings[k+1]
   for v in [a[i],a[j],b[j],a[i],b[j],b[i]]:mesh.add_vertex(v)
  for v in [Vector3.BACK*depth*.5,rings[2][i],rings[2][j],Vector3.FORWARD*depth*.5,back[j],back[i]]:mesh.add_vertex(v)
 mesh.generate_normals()
 var obj=P.mesh(parent,mesh.commit(),mat,loc)
 obj.cast_shadow=0
 return obj

func build(s):
 sim=s
 var type=s.selected%3
 shell.albedo_color=[Color("394548"),Color("303e49"),Color("3d4549")][type]
 canopy(1.18+.022*type)
 # Recessed support behind the three displays.
 plate(self,Vector3(0,-.754,-1.103),2.19,.821,.18,.128,.016,rubber)
 P.box(self,rubber,Vector3(0,-1.11,-.23),Vector3(2.23,.13,1.97))
 P.box(self,graphite,Vector3(0,-.716,-1.201),Vector3(3.35,.637,.1))
 P.box(self,graphite,Vector3(0,-.93,-.844),Vector3(1.98,.355,.271))
 for i in 3:screen(i)
 combiner()
 for side in [-1,1]:
  var base=P.node(self,Vector3(side*1.008,-.555,-.666))
  base.rotation.y=-side*.79
  base.rotate_object_local(Vector3.RIGHT,-.24)
  plate(base,Vector3.ZERO,.37,.577,.139,.047,.012,graphite)
  plate(base,Vector3(0,.268,.012),.402,.063,.165,.018,.005,rubber)
  plate(base,Vector3(0,.047,.067),.32,.416,.038,.022,.006,shell)
  for row in 4:
   for col in 3:
    var p=Vector3((col-1)*.091,.201-row*.102,.092)
    if row==1:
     knob(p,.024)
    else:
     bar(p,Vector3(.068,.065,.012),rubber)
     bar(p+Vector3.BACK*.008,Vector3(.057,.049,.014),red if col==0 and row==0 else cap)
     bar(p+Vector3(0,.01,.016),Vector3(.024,.005,.002),amber if col==1 else ivory)
  for j in 8:bar(Vector3((j-3.5)*.035,-.196,.073),Vector3(.019,.061,.009),rubber)
  flush(base)
  P.rod(self,rubber,Vector3(1.07*side,-.357,-.776),Vector3(.661*side,-.333,.59),.081)
  P.rod(self,shell,Vector3(1.073*side,-.305,-.776),Vector3(.651*side,-.271,.59),.029)
  P.rod(self,alloy,Vector3(1.062*side,-.292,-.776),Vector3(.642*side,-.269,.59),.008)
  plate(self,Vector3(.836*side,-.83,-.041),.434,.638,.996,.04,.008,graphite)
  for j in 9:
   var pos=Vector3(.702*side,-.507,-.505+j*.069)
   bar(pos,Vector3(.136,.011,.042),rubber)
   bar(pos+Vector3.UP*.009,Vector3(.087,.014,.027),cap)
   bar(pos+Vector3.UP*.017,Vector3(.043,.002,.007),ivory if j%3 else amber)
 flush(self)
 # Place controls below the line of sight. They appear when looking down.
 stick=P.node(self,Vector3(.183,-.984,-.437))
 P.cyl(stick,alloy,Vector3.UP*.116,.03,.26)
 P.cyl(stick,rubber,Vector3.UP*.296,.038,.154,.047)
 for j in 4:P.cyl(stick,graphite,Vector3.UP*(.242+j*.032),.044,.014)
 plate(stick,Vector3(0,.389,0),.133,.11,.096,.027,.009,graphite)
 P.sphere(stick,red,Vector3(.025,.41,.048),.017)
 P.sphere(stick,cap,Vector3(-.026,.377,.052),.02)
 throttle=P.node(self,Vector3(-.59,-.61,-.425))
 for j in 2:
  P.rod(throttle,rubber,Vector3(-.11+.105*j,0,0),Vector3(-.012+.105*j,0,0),.046)
  plate(throttle,Vector3(-.063+.105*j,.033,0),.09,.04,.091,.009,.004,shell)
 visibility_changed.connect(toggle_displays)
 toggle_displays()

func canopy(width):
 # A continuous laminated arch with two recessed seal strips.
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var previous=[]
 for i in 81:
  var a=(i-40)*PI/80.
  var normal=Vector3(sin(a),cos(a),0.)
  var pt=Vector3(width*sin(a),1.089*cos(a)-.356,-.947+.137*absf(sin(a)))
  var section=[]
  for b in [Vector2(-.071,-.008),Vector2(-.062,.022),Vector2(-.054,.027),Vector2(.004,.027),Vector2(.018,.015),Vector2(.025,-.018)]:
   section.append(pt+normal*b.x+Vector3.BACK*b.y)
  if i:
   for k in 5:
    for v in [previous[k],section[k],section[k+1],previous[k],section[k+1],previous[k+1]]:st.add_vertex(v)
  if i:
   for edge in [2,3]:
    var fillet=previous[edge]
    var end=section[edge]
    var axis=Basis(Quaternion(Vector3.UP,(end-fillet).normalized()))
    instance(1,alloy if edge==2 else rubber,(end+fillet)*.5+Vector3.BACK*.002,Vector3(.008,end.distance_to(fillet)*.51,.008),axis)
  if i%4==0:screw(pt-normal*.022+Vector3.BACK*.028,.007)
  previous=section
 st.generate_normals()
 graphite.cull_mode=BaseMaterial3D.CULL_DISABLED
 P.mesh(self,st.commit(),graphite).cast_shadow=0
 flush(self)
 for side in [-1,1]:
  var p=Vector3(1.006*side,.268,-.854)
  P.rod(self,rubber,p,Vector3(side*.84,.19,-.32),.024)
  P.rod(self,alloy,p+Vector3.UP*.006,Vector3(side*.84,.203,-.32),.008)
  P.rod(self,shell,Vector3(width*side,-.34,-.81),Vector3(.925*side,-.291,-.74),.071)

func combiner():
 var glass=P.mat("7ddad1",.08,.18)
 glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glass.albedo_color=Color(.16,.62,.57,.083)
 glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 glass.cull_mode=BaseMaterial3D.CULL_DISABLED
 var hud=P.node(self,Vector3(0,-.037,-1.034))
 hud.rotation.x=-.222
 var outline=[Vector2(-.314,-.189),Vector2(-.314,.137),Vector2(-.253,.202),Vector2(.253,.202),Vector2(.314,.137),Vector2(.314,-.189)]
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in outline.size():
  var a=Vector3(outline[i].x,outline[i].y,0)
  var b=Vector3(outline[(i+1)%outline.size()].x,outline[(i+1)%outline.size()].y,0)
  for v in [Vector3.ZERO,a,b]:st.add_vertex(v)
  P.rod(hud,alloy,a,b,.0024)
 st.generate_normals()
 P.mesh(hud,st.commit(),glass).cast_shadow=0
 for side in [-1,1]:
  var leg=P.node(hud,Vector3(.317*side,-.147,0))
  plate(leg,Vector3.ZERO,.033,.159,.047,.009,.005,rubber)
  plate(leg,Vector3(0,.01,.019),.023,.121,.013,.008,.003,shell)
  for j in [-1,1]:screw(Vector3(0,.01+.041*j,.028),.005)
  flush(leg)
  P.rod(self,graphite,Vector3(side*.353,-.29,-.885),Vector3(side*.318,-.143,-.994),.018)
 plate(self,Vector3(0,-.243,-1.02),.602,.046,.254,.02,.006,rubber)
 plate(self,Vector3(0,-.216,-.988),.334,.009,.144,.004,.003,alloy)
 plate(self,Vector3(0,-.21,-.988),.311,.006,.12,.003,.002,graphite)

func screen(i):
 var side=i-1
 var unit=P.node(self,Vector3(side*.591,-.528,-.904 if side else -.978))
 unit.rotation.y=-side*.253
 unit.rotate_object_local(Vector3.RIGHT,-.274)
 # Recessed glass, inner mask, beveled surround and overhanging glare shield.
 plate(unit,Vector3(0,-.092,-.06),.613,.748,.168,.052,.011,graphite)
 plate(unit,Vector3.ZERO,.583,.454,.086,.029,.009,shell)
 plate(unit,Vector3(0,0,.043),.563,.436,.021,.022,.004,graphite)
 plate(unit,Vector3(0,0,.054),.502,.327,.014,.011,.003,rubber)
 display(unit,i,Vector3(0,0,.071),Vector2(.483,.301))
 var hood=plate(unit,Vector3(0,.256,-.047),.616,.057,.285,.02,.008,rubber)
 hood.rotation.x=.085
 plate(unit,Vector3(0,.244,.082),.601,.032,.035,.009,.004,graphite)
 if i==1:
  plate(unit,Vector3(0,.237,.143),.483,.058,.031,.009,.003,rubber)
  display(unit,3,Vector3(0,.237,.168),Vector2(.461,.044))
 else:
  for j in 15:
   bar(Vector3((j-7)*.023,.25,.101),Vector3(.012,.018,.005),rubber)
  for j in [-1,1]:
   screw(Vector3(j*.258,.251,.101),.006)
   bar(Vector3(j*.212,.251,.101),Vector3(.04,.008,.003),alloy)
 for signum in [-1,1]:
  for j in 7:
   var p=Vector3((j-3)*.059,.188*signum,.057)
   bar(p,Vector3(.049,.039,.011),rubber)
   bar(p+Vector3.BACK*.007,Vector3(.041,.032,.01),cap)
   for row in 2:
    bar(p+Vector3(0,.003-row*.007,.013),Vector3(.012+.006*((j+row)%2),.003,.001),ivory)
   bar(p+Vector3(0,-.021*signum,.004),Vector3(.019,.003,.002),green if j==i+1 else alloy)
  for j in 5:
   var p=Vector3(signum*.265,(j-2)*.055,.058)
   bar(p,Vector3(.031,.042,.012),rubber)
   bar(p+Vector3.BACK*.009,Vector3(.025,.033,.012),cap)
   bar(p+Vector3.BACK*.016,Vector3(.009,.004,.002),ivory)
  for k in [-1,1]:
   knob(Vector3(.233*signum,k*.187,.061),.018)
   screw(Vector3(.271*signum,k*.205,.055),.005)
  knob(Vector3(.211*signum,-.277,.028),.032)
 for j in 7:
  var p=Vector3((j-3)*.044,-.276,.029)
  bar(p,Vector3(.037,.053,.021),rubber)
  bar(p+Vector3.BACK*.012,Vector3(.031,.036,.012),cap)
  bar(p+Vector3.BACK*.019,Vector3(.018,.006,.002),amber if j==1 else ivory)
 flush(unit)

func display(parent,channel,loc,dims):
 var vp=SubViewport.new()
 vp.size=Vector2i(720,448 if channel!=3 else 68)
 vp.disable_3d=true
 vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
 add_child(vp)
 var dial=Dials.new()
 dial.sim=sim
 dial.channel=channel
 vp.add_child(dial)
 dial.size=vp.size
 displays.append(dial)
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 m.albedo_texture=vp.get_texture()
 m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
 var quad=QuadMesh.new()
 quad.size=dims
 P.mesh(parent,quad,m,loc).cast_shadow=0

func toggle_displays():
 for dial in displays:
  dial.get_parent().render_target_update_mode=SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func update(p=sim):
 stick.rotation.z=p.bank*.21
 stick.rotation.x=p.pitch*.29-.22
 throttle.position.z=-.36-p.thrust*.142
 for d in displays:d.queue_redraw()
