extends RefCounted
# Tile vertices are displaced in the shader. Heights and collision both
# sample the same two lossless channels, including at the periodic seam.
const N=1536
const STEP=20.
const WIDTH=N*STEP
const CELLS=96
const SPAN=CELLS*STEP
const TILES=N/CELLS
const P=preload("res://parts.gd")
const MAPS=[preload("res://landscape/isles_relief.png"),preload("res://landscape/fjord_relief.png"),preload("res://vertical/vertical_relief.png")]
const LIGHTS=[preload("res://landscape/isles_light.png"),preload("res://landscape/fjord_light.png"),preload("res://vertical/vertical_light.png")]
var data=PackedByteArray()
var patches=[]
var tiles=[]
var sea
var previous=Vector3.INF
var last_quality=-1

func height(x:int,z:int)->float:
 var offset=4*(posmod(z,N)*N+posmod(x,N))
 return (int(data[offset])*256+int(data[offset+1]))*.05-768.

func sample(p:Vector3)->float:
 if data.is_empty():return 0.
 var x=p.x/STEP+N*.5
 var z=p.z/STEP+N*.5
 var i=floori(x)
 var j=floori(z)
 x-=i
 z-=j
 if x+z<=1.:return maxf(0.,height(i,j)*(1.-x-z)+height(i+1,j)*x+height(i,j+1)*z)
 return maxf(0.,height(i+1,j+1)*(x+z-1.)+height(i+1,j)*(1.-z)+height(i,j+1)*(1.-x))

# Boundary cells fan out to a common 20 m edge on every LOD. This avoids
# cracks where neighboring patches use different interior tessellation.
func patch(stride:int):
 var positions=PackedVector3Array()
 var indices=PackedInt32Array()
 var ids={}
 for z in range(0,CELLS,stride):
  for x in range(0,CELLS,stride):
   var ring=PackedInt32Array()
   for edge in 4:
    var boundary=[z==0,x+stride==CELLS,z+stride==CELLS,x==0][edge]
    for k in range(0,stride,1 if boundary else stride):
     var u=x+[k,stride,stride-k,0][edge]
     var v=z+[0,k,stride,stride-k][edge]
     var key=v*(CELLS+1)+u
     if not ids.has(key):
      ids[key]=positions.size()
      positions.append(Vector3(u*STEP-SPAN*.5,0.,v*STEP-SPAN*.5))
     ring.append(ids[key])
   if ring.size()==4:
    indices.append_array(PackedInt32Array([ring[0],ring[1],ring[3],ring[1],ring[2],ring[3]]))
   else:
    var center=positions.size()
    positions.append(Vector3((x+stride*.5)*STEP-SPAN*.5,0.,(z+stride*.5)*STEP-SPAN*.5))
    for j in ring.size():indices.append_array(PackedInt32Array([center,ring[j],ring[(j+1)%ring.size()]]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=positions
 arrays[Mesh.ARRAY_INDEX]=indices
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return mesh

func select_map(which,world):
 var heightfield=MAPS[which]
 var image=heightfield.get_image()
 assert(image.get_size()==Vector2i(N,N) and image.get_format()==Image.FORMAT_RGBA8)
 data=image.get_data().slice(0,4*N*N)
 if patches.is_empty():
  for step in [1,2,4,8]:patches.append(patch(step))
  for z in TILES:
   for x in TILES:
    var origin=Vector3(x-7.5,0,z-7.5)*SPAN
    var tile=P.mesh(world.island,patches[2],world.land,origin)
    tile.custom_aabb=AABB(Vector3(-SPAN*.5,-770,-SPAN*.5),Vector3(SPAN,3000,SPAN))
    tile.cast_shadow=0
    tiles.append([tile,origin])
  var ocean=PlaneMesh.new()
  ocean.size=Vector2.ONE*48000.
  sea=P.mesh(world.island,ocean,world.water)
  sea.cast_shadow=0
 for mat in [world.land,world.water]:
  mat.set_shader_parameter("relief",heightfield)
  mat.set_shader_parameter("baked",LIGHTS[which])
  mat.set_shader_parameter("arctic",float(which!=0))
 previous=Vector3.INF

func update(pos:Vector3,quality:int):
 if not sea:return
 if previous.distance_squared_to(pos)<6400. and last_quality==quality:return
 previous=pos
 last_quality=quality
 sea.position=Vector3(round(pos.x/512.),0.,round(pos.z/512.))*512.
 var ranges=[Vector3(1600,3000,5400),Vector3(2550,4200,7500),Vector3(3600,5900,9750),Vector3(5200,8200,12800)][quality]
 for pair in tiles:
  var tile=pair[0]
  var b=pair[1]
  b.x+=round((pos.x-b.x)/WIDTH)*WIDTH
  b.z+=round((pos.z-b.z)/WIDTH)*WIDTH
  tile.position=b
  var d=Vector2(pos.x-b.x,pos.z-b.z).length()
  tile.visible=d<[11800.,14400.,15700.,16300.][quality]
  if not tile.visible:continue
  var level=0 if d<ranges.x else 1 if d<ranges.y else 2 if d<ranges.z else 3
  if tile.mesh!=patches[level]:tile.mesh=patches[level]
