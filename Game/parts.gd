extends RefCounted

static func mat(color, metal=0.0, rough=.68, glow=0.0):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.roughness=rough
 m.metallic=metal
 if glow>0:
  m.emission_enabled=true
  m.emission=Color(color)
  m.emission_energy_multiplier=glow
 return m

static func node(parent,pos=Vector3.ZERO):
 var n=Node3D.new()
 parent.add_child(n)
 n.position=pos
 return n

static func mesh(parent,geo,material,pos=Vector3.ZERO):
 var m=MeshInstance3D.new()
 m.mesh=geo
 if material: m.material_override=material
 parent.add_child(m)
 m.position=pos
 return m

static func box(parent,material,pos,dims):
 var geo=BoxMesh.new()
 geo.size=dims
 return mesh(parent,geo,material,pos)

static func cyl(parent,material,pos,r,h,top=-1.0,sides=20):
 var geo=CylinderMesh.new()
 geo.radial_segments=sides
 geo.rings=1
 geo.bottom_radius=r
 geo.top_radius=top if top>0 else r
 geo.height=h
 return mesh(parent,geo,material,pos)

static func rod(parent,material,a,b,r):
 var m=cyl(parent,material,(a+b)*.5,r,a.distance_to(b),-1.0,10)
 m.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 return m

static func sphere(parent,material,pos,r):
 var geo=SphereMesh.new()
 geo.radius=r
 geo.height=r*2
 geo.radial_segments=16
 geo.rings=8
 return mesh(parent,geo,material,pos)

static func multi(parent,geo,material,xforms):
 var all=MultiMesh.new()
 all.transform_format=MultiMesh.TRANSFORM_3D
 all.mesh=geo
 all.instance_count=xforms.size()
 for i in xforms.size():
  all.set_instance_transform(i,xforms[i])
 var m=MultiMeshInstance3D.new()
 m.multimesh=all
 parent.add_child(m)
 m.material_override=material
 return m

static func block(stack,pos,dims,yaw=0.0):
 stack.append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(dims),pos))

static func quads(parent,stacks,mats):
 for i in stacks.size():
  if not stacks[i].is_empty():
   multi(parent,BoxMesh.new(),mats[i],stacks[i])

static func shader(path,params={}):
 var m=ShaderMaterial.new()
 m.shader=load(path)
 for k in params:
  m.set_shader_parameter(k,params[k])
 return m

