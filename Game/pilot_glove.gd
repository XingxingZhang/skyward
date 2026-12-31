extends RefCounted
# Ring centres and radii in millimetres relative to the grip. A continuous
# surface through each knuckle avoids ball-joint gaps when seen from the side.
const P=preload("res://parts.gd")
var surfaces={}
var fabric=P.mat("82866a",.02,.8,.16)
var seam=P.mat("a6a58b",.02,.76,.055)
var leather=P.mat("454a42",.06,.58,.12)
var rubber=P.mat("1c2122",.04,.62,.055)
var pad=P.mat("4a534c",.03,.67,.075)
var sleeve=P.mat("525e4a",.01,.87,.075)

func sweep(mat,rows,guide=Vector3.UP,sides=16):
 if not surfaces.has(mat):
  var st=SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  surfaces[mat]=st
 var mesh=surfaces[mat]
 var centers=[]
 for row in rows:centers.append(Vector3(row[0],row[1],row[2]))
 var rings=[]
 var normals=[]
 for i in rows.size():
  var tangent=(centers[mini(i+1,rows.size()-1)]-centers[maxi(0,i-1)]).normalized()
  var u=guide.slide(tangent).normalized()
  var v=tangent.cross(u)
  var a=rows[i][3]
  var b=rows[i][4] if rows[i].size()>4 else a
  var ring=[]
  var ns=[]
  for k in sides:
   var angle=k*TAU/sides
   ring.append((centers[i]+a*u*cos(angle)+b*v*sin(angle))*.001)
   ns.append((u*cos(angle)/a+v*sin(angle)/b).normalized())
  rings.append(ring)
  normals.append(ns)
 for i in range(rows.size()-1):
  for j in sides:
   for pair in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
    var x=i+pair.x
    var y=(j+pair.y)%sides
    mesh.set_normal(normals[x][y])
    mesh.add_vertex(rings[x][y])

func build(parent):
 var hand=P.node(parent)
 hand.name="PilotGlove"
 # Thumb-side view of a right hand. Fingertips wrap behind the switch head
 # and back towards the pilot on the left of the grip.
 sweep(sleeve,[[384,-238,759,111,104],[322,-158,612,104,97],[251,-36,418,94,92],[198,46,286,91,83],[159,88,210,80,76],[141,112,179,86,72],
  [129,131,154,76,69],[123,139,147,81,71],[117,152,126,63,58]])
 sweep(fabric,[[133,127,167,70,66],[118,147,139,71,66],[106,161,117,63,59],
  [95,175,96,55,53],[89,184,85,52,49]])
 sweep(rubber,[[120,145,140,77,73],[104,165,113,69,67],[98,172,103,65,63]])
 sweep(pad,[[111,156,126,76,72],[106,163,115,72,69],[102,168,108,70,68]])
 sweep(leather,[[104,160,120,40,44],[84,181,85,55,47],[62,201,57,65,41],
  [49,219,30,71,37],[44,228,3,72,32],[41,235,-20,64,26],[34,236,-39,44,15]])
 sweep(fabric,[[93,172,96,48,38],[79,191,72,53,38],[74,208,46,64,32],
  [66,223,18,66,26],[57,228,-13,61,22],[49,231,-30,53,14]])
 for i in range(1,4):
  var y=278.-i*32.
  var r=[16.9,15.9,14.1][i-1]
  var reach=[3.,0.,-5.][i-1]
  sweep(fabric,[[66,y-8,24,r*.87,20],[60,y,-6,r,20],[52,y+1,-25,r*1.04,19],
   [34,y,-44,r,18],[11,y,-51,r,16],[-12,y,-51,r,16],[-31,y-1,-43,r,15],
   [-43,y-3,-26,r,15],[-46,y-5,-5,r,15],[-43,y-7,14+reach,r*.96,15],
   [-34,y-10,29+reach,r*.85,14],[-25,y-12,35+reach,r*.65,10],[-21,y-12,38+reach,2,2]])
  sweep(leather,[[-44,y-4,-27,r*.89,14],[-48,y-6,-8,r*.95,15],[-45,y-8,14+reach,r,15],
   [-35,y-10,30+reach,r*.92,15],[-26,y-12,38+reach,r*.69,11],[-20,y-12,40+reach,2,3]])
  sweep(pad,[[85,y-6,17,r*.52,3],[80,y,1,r*.77,9],[68,y,-21,r*.71,11],[60,y,-29,r*.44,5]])
  sweep(rubber,[[-58,y-6,-7,1.4],[-60,y-7,8,1.9],[-54,y-10,24+reach,1.55],[-43,y-12,38+reach,1.3]],Vector3.UP,8)
  sweep(seam,[[-56,y-7,21+reach,1],[-48,y-8,37+reach,1.1],[-34,y-10,48+reach,1.1],[-27,y-12,48+reach,1]],Vector3.UP,8)
 # The last three fingers stay wrapped around the grip. Index and thumb
 # have their own joint paths, independent of the palm and each other.
 sweep(fabric,[[89,178,86,37,37],[71,202,76,44,38],[50,228,62,42,33],
  [37,249,58,34,27],[32,263,59,27,22],[31,276,61,14,13],[30,280,61,2,3]],Vector3.BACK)
 sweep(seam,[[65,219,94,1.3],[49,242,88,1.3],[33,264,82,1.3]],Vector3.BACK,8)
 for h in [0,7]:
  sweep(seam,[[47,201+h,99,1.15],[60,200+h,109,1.15],[74,196+h,113,1.15],[91,195+h,107,1.15]],Vector3.UP,8)
 finish(hand)
 digit(hand,"Index",["Pull"],index_pose)
 digit(hand,"Thumb",["Release","Select"],thumb_pose)
 return hand

func finish(parent):
 for mat in surfaces:
  var obj=P.mesh(parent,surfaces[mat].commit(),mat)
  obj.cast_shadow=0
 surfaces.clear()

# Bake matching rings once. Only the shape weights change during flight.
func digit(parent,label,shapes,pose):
 var mesh=ArrayMesh.new()
 mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
 for shape in shapes:mesh.add_blend_shape(shape)
 var parts={}
 for i in shapes.size()+1:
  pose.call(i)
  for mat in surfaces:
   if not parts.has(mat):parts[mat]=[]
   parts[mat].append(surfaces[mat].commit_to_arrays())
  surfaces.clear()
 for mat in parts:
  var arrays=parts[mat]
  var base=arrays.pop_front()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,arrays)
  mesh.surface_set_material(mesh.get_surface_count()-1,mat)
 var obj=P.mesh(parent,mesh,null)
 obj.name=label
 obj.cast_shadow=0

func index_pose(pose):
 var pull=float(pose)
 # Hook around the forward trigger. The pad follows the lever toward the palm.
 var bend=18.*pull
 var tip=22.*pull-10.
 sweep(fabric,[[68,264,26,13,18],[65,280,2,18,20],[62,290,-28,18,19],
  [49,294,-55+bend*.4,18,18],[30,292,-77+bend,17,18],
  [6,288,-87+bend,17,16],[-22,285,-85+bend,17,16],[-49+tip*.5,283,-75+bend,16,16],
  [-62+tip,281,-55+bend,16,15],[-65+tip,280,-36+bend,14,14],
  [-62+tip,278,-22+bend,9,10],[-59+tip,278,-18+bend,2,2]])
 sweep(leather,[[-46+tip*.5,283,-74+bend,14,14],[-62+tip,281,-55+bend,17,16],
  [-66+tip,280,-36+bend,16,15],[-62+tip,278,-22+bend,13,12],[-58+tip,273,-15+bend,7,9],[-55+tip,271,-12+bend,2]])
 sweep(pad,[[83,278,11,6,3],[81,282,-4,13,7],[75,293,-30,13,9],[62,296,-47+bend*.4,7,5]])
 sweep(seam,[[-68+tip,292,-61+bend,1.1],[-76+tip,289,-40+bend,1.3],[-73+tip,285,-25+bend,1.2],[-64+tip,282,-14+bend,1.1]],Vector3.UP,8)

func thumb_pose(pose):
 # End points line up with the actual red cap and the four-way switch.
 var x=[6.,24.,-32.][pose]
 var y=[305.,370.,367.][pose]
 var z=[76.,78.,85.][pose]
 var knuckle=Vector3(.51*x+18.,.55*y+118.,.6*z+32.)
 var tip=Vector3(x,y,z)
 var mid=knuckle.lerp(tip,.56)+Vector3(1,0,5)
 sweep(fabric,[[62,207,76,23,29],[46,237,73,30,33],
  [knuckle.x+5,knuckle.y-15,knuckle.z-1,25,25],
  [knuckle.x,knuckle.y,knuckle.z,24,23],[mid.x,mid.y,mid.z,20,20],
  [x,y,z,16,16],[x-1,y+7,z,5,7]],Vector3.BACK)
 sweep(leather,[[knuckle.x,knuckle.y,knuckle.z,20,18],[mid.x,mid.y,mid.z,22,21],
  [x,y,z,20,19],[x-2,y+10,z-2,16,16],[x-3,y+15,z-4,10,11],
  [x-4,y+18,z-5,2,2]],Vector3.BACK)
 sweep(pad,[[mid.x+2,mid.y,mid.z+18,3,7],[x,y,z+19,4,13],[x-2,y+10,z+12,3,8]],Vector3.BACK)
 sweep(seam,[[mid.x-12,mid.y,mid.z+16,1.2],[x-13,y,z+15,1.25],[x-9,y+10,z+12,1.1],[x-2,y+14,z+9,1.1]],Vector3.BACK,8)

func build_left(parent):
 var hand=P.node(parent)
 hand.name="ThrottleGlove"
 # Forearm approaches from the left. Four fingers curl over the forward
 # edge of the paired levers, leaving the detent scale and thumb wheel free.
 sweep(sleeve,[[-263,-424,712,106,108],[-226,-320,545,101,103],[-206,-261,407,95,96],[-187,-198,297,81,89],[-148,-128,223,79,83],
  [-127,-89,191,70,80],[-112,-66,160,74,73],[-99,-46,148,67,66]])
 sweep(rubber,[[-123,-78,179,71,77],[-107,-56,154,78,79],[-92,-39,138,73,71]])
 sweep(fabric,[[-108,-57,155,70,73],[-88,-27,128,61,63],
  [-73,4,103,55,66],[-55,34,73,44,73],[-44,61,37,35,76],[-42,71,2,23,65],[-40,69,-13,14,53]])
 sweep(pad,[[-73,41,105,8,36],[-55,69,75,12,55],[-44,89,38,10,54],[-40,97,13,5,44]])
 for i in 4:
  var x=12.-i*34.
  var reach=[0.,9.,4.,-8.][i]
  var r=17.-i*.7
  sweep(fabric,[[x-5,56,50,r,18],[x,78,14,r,18],[x,78,-21,r,17],
   [x,66,-52-reach,r,17],[x,43,-68-reach,r,16],[x,19,-74-reach,r,15],[x,8,-71-reach,5,5]],Vector3.RIGHT)
  sweep(leather,[[x,60,-56-reach,r*.8,14],[x,42,-70-reach,r+1,17],[x,20,-75-reach,r,16],[x,7,-71-reach,9,11],[x,3,-69-reach,1,1]],Vector3.RIGHT)
  sweep(seam,[[x-11,89,-14,1],[x-11,85,-34,1],[x-11,73,-52-reach,1]],Vector3.RIGHT,8)
 for j in range(7):
  var x=-87.+13*j
  sweep(seam,[[x,91,45,1.1],[x+5,93,43,1.1]],Vector3.UP,6)
 sweep(fabric,[[-44,8,108,29,35],[-15,22,93,29,30],[11,23,84,25,24],[37,18,81,19,21],[48,15,78,8,10]])
 sweep(leather,[[12,21,85,20,18],[33,18,83,22,22],[52,14,78,19,19],[64,11,74,9,10],[67,9,73,1,1]])
 finish(hand)
 return hand
