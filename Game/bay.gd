extends RefCounted
# Fictional display assembly shared by the hangar, live jet and replay.
const P=preload("res://parts.gd")
const INTERNAL=[0,1,3,6,7,8]
const SIDE_PANELS=[0,3,7]
const OPEN_TIME=.22
const HOLD=.44
const CLOSE_TIME=.34
const SCALE=Vector3(.52,.62,.87)
var retained=[]
var skin
var slot_z=0.
var front=-2.12
var back=2.12
var half=1.13
var doors=[]
var closed_body
var open_body
var tokens=[]
var amount=0.
var preview=false
var hold=0.
var requested=false
var detail_center=Vector3.ZERO
var azimuth=-1.15
var elevation=-1.17
var zoom=1.
var backup_spin=false

# Clip only the underside of the imported artwork. Each outside polygon
# keeps the original UVs and normals, so all paint schemes still work.
static func trim_body(body,box):
 var src=body.mesh
 var result=ArrayMesh.new()
 var planes=[Vector3.LEFT,Vector3.RIGHT,Vector3.DOWN,Vector3.UP,Vector3.FORWARD,Vector3.BACK]
 var limits=[-box.position.x,box.end.x,-box.position.y,box.end.y,-box.position.z,box.end.z]
 for idx in src.get_surface_count():
  var arrays=src.surface_get_arrays(idx)
  var vs=arrays[Mesh.ARRAY_VERTEX]
  var ns=arrays[Mesh.ARRAY_NORMAL]
  var uv=arrays[Mesh.ARRAY_TEX_UV]
  var tris=arrays[Mesh.ARRAY_INDEX]
  var keep=PackedInt32Array()
  for i in range(0,tris.size(),3):
   var poly=[tris[i],tris[i+1],tris[i+2]]
   for k in 6:
    var plane=planes[k]
    var edge=limits[k]
    var inside=[]
    var outside=[]
    var a=poly.back()
    var ca=plane.dot(vs[a])-edge
    for b in poly:
     var cb=plane.dot(vs[b])-edge
     if (ca>0.)!=(cb>0.):
      var u=ca/(ca-cb)
      var n=vs.size()
      vs.append(vs[a].lerp(vs[b],u))
      ns.append(ns[a].lerp(ns[b],u).normalized())
      uv.append(uv[a].lerp(uv[b],u))
      inside.append(n)
      outside.append(n)
     if cb>0:outside.append(b)
     else:inside.append(b)
     a=b
     ca=cb
    for j in range(2,outside.size()):
     keep.append(outside[0])
     keep.append(outside[j-1])
     keep.append(outside[j])
    poly=inside
    if poly.size()<3:break
  if keep.is_empty():continue
  var out=[]
  out.resize(Mesh.ARRAY_MAX)
  out[Mesh.ARRAY_VERTEX]=vs
  out[Mesh.ARRAY_NORMAL]=ns
  out[Mesh.ARRAY_TEX_UV]=uv
  out[Mesh.ARRAY_INDEX]=keep
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out)
  result.surface_set_material(result.get_surface_count()-1,src.surface_get_material(idx))
 body.mesh=result

func build(jet,id,inventory):
 var z={0:-.26,1:-.31,3:-.44,6:-.48,7:.16,8:-.16}
 slot_z=z[id]
 half=1.14 if id!=6 else 1.08
 front=slot_z-2.07
 back=slot_z+2.07
 detail_center=Vector3(0,-.79,slot_z)
 var root=P.node(jet)
 root.name="DisplayBay"
 var body=jet.get_node("Body")
 # Keep the sculpted, textured F-35 underside intact while the doors are closed.
 # The clipped hull shares the same paint overrides and only draws during opening.
 if id==6:
  closed_body=body
  open_body=body.duplicate(0)
  open_body.name="OpenBody"
  root.add_child(open_body)
  body=open_body
 trim_body(body,AABB(Vector3(-half,-1.6,front),Vector3(2*half,1.39,back-front)))
 var lining=P.mat("1b2735",.38,.56,.055)
 var frame=P.mat("485768",.44,.48,.08)
 var seam=P.mat("142231",.19)
 var rail=P.mat("8596a5",.35,.48,.08)
 var lamp=P.mat("83e4ff",.1,.3,1.9)
 var stripe=P.mat("f1ac39",.14,.43,.5)
 skin=P.mat("909faf",.3,.5)
 var len_z=back-front
 P.box(root,lining,Vector3(0,-.256,slot_z),Vector3(half*2+.05,.105,len_z+.05))
 for i in range(-4,5):
  P.box(root,frame,Vector3(0,-.326,slot_z+i*.44),Vector3(half*2,.063,.047))
 for sign_x in [-1,1]:
  var edge=sign_x*half
  P.box(root,lining,Vector3(edge,-.58,slot_z),Vector3(.07,.72,len_z+.03))
  P.box(root,frame,Vector3(edge,-.908,slot_z),Vector3(.083,.065,len_z+.045))
  var fairing=P.box(root,skin,Vector3(sign_x*(half+.129),-.794,slot_z),Vector3(.45,.054,len_z+.086))
  fairing.rotation.z=sign_x*.718
  for sign_z in [-1,1]:
   var zpos=slot_z+sign_z*(len_z*.5-.31)
   P.box(root,lamp,Vector3(sign_x*(half-.048),-.766,zpos),Vector3(.042,.044,.28))
  for j in range(-3,4):
   P.box(root,rail,Vector3(sign_x*(half-.039),-.558,slot_z+j*.55),Vector3(.038,.39,.038))
  var door=P.node(root,Vector3(edge,-.956,slot_z))
  door.name="DoorL" if sign_x<0 else "DoorR"
  doors.append(door)
  var mid=-sign_x*half*.5
  P.box(door,seam,Vector3(mid,0,0),Vector3(half-.006,.045,len_z-.015))
  P.box(door,skin,Vector3(mid,-.022,0),Vector3(half-.026,.033,len_z-.052))
  P.box(door,frame,Vector3(mid,.029,0),Vector3(half-.11,.025,len_z-.17))
  for j in range(-2,3):
   P.box(door,lining,Vector3(mid,.046,j*.742),Vector3(half-.22,.03,.58))
   P.box(door,rail,Vector3(mid,.067,j*.742),Vector3(half-.33,.017,.031))
   P.box(door,stripe,Vector3(mid-sign_x*.389,.057,j*.742),Vector3(.051,.021,.18))
  for end in [-1,1]:
   P.box(door,frame,Vector3(mid,-.041,end*1.54),Vector3(half-.055,.007,.013))
   P.box(door,frame,Vector3(mid+sign_x*.31,-.043,end*1.32),Vector3(.16,.008,.058))
  if id in SIDE_PANELS:
   var flank=P.node(root,Vector3(sign_x*(1.655 if id!=7 else 1.992),-.539,slot_z-.10))
   flank.rotation.z=sign_x*.97
   P.box(flank,seam,Vector3.ZERO,Vector3(.69,.045,3.28))
   P.box(flank,skin,Vector3(0,-.029,0),Vector3(.633,.031,3.21))
   for j in [-1,1]:
    P.box(flank,frame,Vector3(.18,-.05,j*1.21),Vector3(.115,.013,.063))
 for end in [-1,1]:
  P.box(root,lining,Vector3(0,-.58,slot_z+end*len_z*.5),Vector3(half*2,.746,.07))
  P.box(root,skin,Vector3(0,-.84,slot_z+end*(len_z*.5+.05)),Vector3(half*2+.065,.205,.081))
 for i in inventory.size():
  var o=inventory[i]
  var base=o.get_aabb().get_center()
  base.y=-.53
  var holder=P.node(root,slot(i))
  holder.name="Store"+str(i)
  var icon=P.mesh(holder,o.mesh,null,-base)
  holder.scale=SCALE
  var blank=P.mat("ffffff")
  blank.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  blank.albedo_color=Color.TRANSPARENT
  retained.append(blank)
  icon.set_surface_override_material(0,blank)
  icon.cast_shadow=0
  for k in range(1,o.mesh.get_surface_count()):
   var mat=o.mesh.surface_get_material(k).duplicate()
   mat.emission_enabled=true
   mat.emission=mat.albedo_color
   mat.emission_energy_multiplier=.32
   retained.append(mat)
   icon.set_surface_override_material(k,mat)
  tokens.append(holder)
  o.hide()
 set_pose(0.,inventory.size())

func bind_copy(copy):
 var root=copy.get_node("DisplayBay")
 open_body=root.get_node_or_null("OpenBody")
 if open_body:closed_body=copy.get_node("Body")
 doors=[root.get_node("DoorL"),root.get_node("DoorR")]
 for i in 4:tokens.append(root.get_node("Store"+str(i)))

func slot(i):
 return Vector3([-.26,.26,-.765,.765][i],-.57,slot_z)

func repaint(id,paint):
 var base=Color(["86919d","727e90","8196a7","737b84","acb4bb","98a3af","494f59","819ab0","cedde7"][id])
 if id==1 and paint==0:base=Color("adb6be")
 skin.albedo_color=base*[Color.WHITE,Color("6887a2"),Color("ffc993"),Color("ffc252"),Color("171e30")][paint]
 skin.metallic=.58 if paint>=3 else .24

func sync_finish():
 if not open_body:return
 for i in open_body.mesh.get_surface_count():
  var material=open_body.mesh.surface_get_material(i)
  for j in closed_body.mesh.get_surface_count():
   if closed_body.mesh.surface_get_material(j)==material:
    open_body.set_surface_override_material(i,closed_body.get_surface_override_material(j))
    break

func set_pose(value,ammo):
 amount=clampf(value,0.,1.)
 if open_body:
  closed_body.visible=amount==0.
  open_body.get_parent().visible=amount>0.
 for i in doors.size():
  doors[i].rotation.z=(-1 if i==0 else 1)*amount*1.68
 for i in tokens.size():tokens[i].visible=amount>.001 and i<ammo

func reset(ammo):
 preview=false
 requested=false
 hold=0.
 set_pose(0.,ammo)

func step(dt,ammo):
 var open=preview or requested or hold>0.
 hold=maxf(0.,hold-dt)
 var value=move_toward(amount,1. if open else 0.,dt/(OPEN_TIME if open else CLOSE_TIME))
 if value!=amount:set_pose(value,ammo)

func aim(cam,jet):
 var r=9.85*zoom
 var center=jet.position+detail_center
 var dir=Vector3(sin(azimuth)*cos(elevation),sin(elevation),cos(azimuth)*cos(elevation))
 cam.near=.06
 cam.h_offset=-.091*r
 cam.v_offset=-.086*r
 cam.fov=44
 cam.position=center+dir*r
 cam.look_at(center,Vector3.UP)
