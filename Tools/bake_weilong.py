"""Bake the editable Blender shell onto the existing Skyward aircraft rig.
blender -b Blender/J-20.blend --python-exit-code 1 -P Tools/bake_weilong.py
blender -b Blender/J-35A/J-35A.blend --python-exit-code 1 -P Tools/bake_weilong.py
blender -b Blender/J-16/J-16.blend --python-exit-code 1 -P Tools/bake_weilong.py
blender -b Blender/F-14/F-14.blend --python-exit-code 1 -P Tools/bake_weilong.py
blender -b Blender/F-18/F-18.blend --python-exit-code 1 -P Tools/bake_weilong.py
blender -b Blender/F-22/F-22.blend --python-exit-code 1 -P Tools/bake_weilong.py
blender -b Blender/F-35/F-35.blend --python-exit-code 1 -P Tools/bake_weilong.py
blender -b Blender/Su-57/Su-57.blend --python-exit-code 1 -P Tools/bake_weilong.py
"""
from collections import defaultdict
from pathlib import Path
import json
import struct

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
airframe = Path(bpy.data.filepath).stem
plane_index = {'J-20':0,'J-35A':1,'J-16':2,'F-22':3,'F-14':4,'F-18':5,'F-35':6,'Su-57':7}[airframe]
TARGET = ROOT / f'Game/art/jet{plane_index}.glb'
source = TARGET.read_bytes()
length = struct.unpack_from('<I',source,12)[0]
gl = json.loads(source[20:20+length])
binary = source[28+length:]
views, accessors = gl['bufferViews'], gl['accessors']
gl['bufferViews'], gl['accessors'] = [], []
data = bytearray()


def append(blob):
    k = len(gl['bufferViews'])
    gl['bufferViews'].append(dict(buffer=0,byteOffset=len(data),byteLength=len(blob)))
    data.extend(blob)
    data.extend(bytes(-len(data)%4))
    return k


def copy_view(i):
    v = views[i]
    start = v['byteOffset']
    return append(binary[start:start+v['byteLength']])


def copy_acc(i,align_glow=False):
    acc = accessors[i].copy()
    if align_glow:
        # Anchor the existing glow sprites to the two Blender exhaust rings.
        view=views[acc['bufferView']]
        xyz=np.frombuffer(binary,dtype='<f4',count=3*acc['count'],
                          offset=view['byteOffset']).reshape(-1,3).copy()
        if plane_index==1:
            xyz[:,0]+=np.sign(xyz[:,0])*.752-xyz[:,0].mean()
        elif plane_index==2:
            xyz[:,1]+=-.226-(xyz[:,1].min()+xyz[:,1].max())*.5
            xyz[:,2]+=8.925-(xyz[:,2].min()+xyz[:,2].max())*.5
        elif plane_index==4:
            xyz[:,0]+=np.sign(xyz[:,0])*1.723-(xyz[:,0].min()+xyz[:,0].max())*.5
            xyz[:,1]+=-.105-(xyz[:,1].min()+xyz[:,1].max())*.5
        elif plane_index==5:
            # Place the two existing hot discs just inside the new exhaust liners.
            center=(xyz.min(0)+xyz.max(0))*.5
            xyz+=np.array([np.sign(center[0])*.63,-.102,8.263])-center
        elif plane_index==6:
            # The rebuilt single exhaust sits between the stabilators.
            xyz-=(xyz.min(0)+xyz.max(0))*.5
            xyz[:,:2]*=1.18/np.ptp(xyz[:,0])
            xyz+=np.array([0.,-.05,6.49])
        elif plane_index==7:
            center=(xyz.min(0)+xyz.max(0))*.5
            xyz+=np.array([np.sign(center[0])*1.38,-.063,8.90])-center
        return accessor(xyz)
    acc['bufferView']=copy_view(acc['bufferView'])
    gl['accessors'].append(acc)
    return len(gl['accessors'])-1


def accessor(arr,indices=False):
    acc = dict(bufferView=append(arr.astype('<u4' if indices else '<f4').tobytes()),
               componentType=5125 if indices else 5126,
               count=arr.size if indices else len(arr),
               type='SCALAR' if indices else 'VEC'+str(arr.shape[1]))
    if not indices and arr.shape[1]==3:
        acc.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
    gl['accessors'].append(acc)
    return len(gl['accessors'])-1


# Keep the original animated meshes and their material IDs stable across bakes.
for image in gl['images']:
    if plane_index!=0:
        packed=bpy.data.images[image['name']+'.png'].packed_file
        image['bufferView']=append(packed.data)
    else:
        image['bufferView']=copy_view(image['bufferView'])
replace={'Body','Swing0','Swing1'} if plane_index==4 else {'Body'}
targets={}
for mesh in gl['meshes']:
    if mesh['name'] in replace:
        targets[mesh['name']]=mesh
        mesh['primitives']=[]
        continue
    for p in mesh['primitives']:
        p['indices'] = copy_acc(p['indices'])
        p['attributes'] = {k:copy_acc(i,plane_index in (1,2,4,5,6,7) and mesh['name']=='Burn' and k=='POSITION')
                           for k,i in p['attributes'].items()}

# The original single-engine rig has one fewer glow material.
gl['materials']=gl['materials'][:15 if plane_index==6 else 16]
slots={1:1,2:4,3:6,16:7,17:8}
if plane_index==4:
    slots={1:1,2:4,3:7,16:5,17:8}
assert set(targets)==replace
for mat in sorted(bpy.data.materials,key=lambda m:m.name):
    if not mat.name[:2].isdigit(): continue
    key=int(mat.name[:2])
    if key in slots: continue
    tint=list(mat.diffuse_color)
    pbr=dict(baseColorFactor=tint,metallicFactor=mat.metallic,roughnessFactor=mat.roughness)
    desc=dict(name=mat.name,pbrMetallicRoughness=pbr,doubleSided=True)
    if key==12:
        # Single-sided smoked glass for Godot's mobile/compatibility renderer.
        pbr.update(baseColorFactor=[.029,.057,.089,.61],metallicFactor=.51,roughnessFactor=.12)
        if plane_index==3:
            pbr.update(baseColorFactor=[.39,.209,.053,.58],metallicFactor=.4,roughnessFactor=.137)
        elif plane_index==5:
            pbr.update(baseColorFactor=[.077,.067,.121,.46],metallicFactor=.39,roughnessFactor=.102)
        elif plane_index==6:
            pbr.update(baseColorFactor=[.076,.061,.103,.44],metallicFactor=.42,roughnessFactor=.12)
        elif plane_index==7:
            pbr.update(baseColorFactor=[.034,.128,.19,.53],metallicFactor=.36,roughnessFactor=.105)
        desc.update(alphaMode='BLEND',doubleSided=False)
    slots[key]=len(gl['materials'])
    gl['materials'].append(desc)

scene=bpy.context.scene
if plane_index==4:
    # Bake the open pose in aircraft space. Each wing is rotated once by the game.
    scene.frame_set(1)
objects=[]
for obj in scene.objects:
    if obj.type not in ('MESH','CURVE'): continue
    if obj.name.startswith(('机腹中缝','腹部折线','窗沿铆钉')): continue
    if obj.type=='CURVE':
        obj.data.bevel_resolution=0
        obj.data.resolution_u=2
    for mod in obj.modifiers:
        if mod.type=='SUBSURF':
            mod.levels=2 if obj.name.startswith(('机身 ','肩部与进气口')) else 1
            if plane_index in (2,3,4,5,6,7) and obj.name.startswith('肩部与进气口'):
                mod.levels=1
            # The F-14 fuselage cage already samples 28 segments per half section.
            if plane_index==4 and obj.name.startswith('机身 '):
                mod.levels=1
    if obj.type=='MESH':
        # Preserve silhouettes and spend fewer polygons on thin trim.
        ratio=.32
        if obj.name.startswith(('机身 ','肩部与进气口','整体透明舱盖')):
            ratio=.55
        elif obj.name.startswith(('主翼 ','鸭翼 ','平尾 ','外倾垂尾 ','双垂尾 ','腹鳍 ','尾梁 ')):
            ratio=.85
        elif obj.name.startswith(('尾部饰片','环形接缝','拉丝环带','暗色环带','内壁','内衬环','金属接缝','拉丝金属段')):
            ratio=.18
        elif plane_index in (2,3,4,5,6,7) and obj.data.name.startswith('Sphere'):
            ratio=.22
        # Keep the shared edge of the nose and paint intact in high-contrast liveries.
        if not (plane_index!=0 and obj.name.startswith('机身 ')):
            obj.modifiers.new('Game LOD','DECIMATE').ratio=ratio
    objects.append(obj)
bpy.context.view_layer.update()
deps=bpy.context.evaluated_depsgraph_get()
batches=defaultdict(list)
for obj in objects:
    part=obj.get('flight_mesh','Body')
    assert part in targets, (obj.name,part)
    inst=obj.evaluated_get(deps)
    mesh=inst.to_mesh()
    mesh.transform(inst.matrix_world)
    mesh.calc_loop_triangles()
    pos=np.array([(v.co.x,v.co.z,-v.co.y) for v in mesh.vertices],np.float32)
    n=np.array([(c.vector.x,c.vector.z,-c.vector.y) for c in mesh.corner_normals],np.float32)
    uv=np.zeros((len(mesh.loops),2),np.float32)
    if mesh.uv_layers.active:
        uv[:]=[(u.uv.x,1-u.uv.y) for u in mesh.uv_layers.active.data]
    tags=np.array([slots[int(m.name[:2])] for m in mesh.materials])
    loops=np.array([l.vertex_index for l in mesh.loops])
    triangles=np.array([t.loops[:] for t in mesh.loop_triangles if t.area>1e-10])
    if len(triangles):
        ids=np.array([tags[t.material_index] for t in mesh.loop_triangles if t.area>1e-10])
        for tag in np.unique(ids):
            ii=triangles[ids==tag].ravel()
            batches[part,int(tag)].append(np.column_stack((pos[loops[ii]],n[ii],uv[ii])))
    inst.to_mesh_clear()

total=0
for (part,slot),parts in sorted(batches.items()):
    corners=np.concatenate(parts)
    assert np.isfinite(corners).all()
    vs,idx=np.unique(corners,axis=0,return_inverse=True)
    attrs=dict(POSITION=accessor(vs[:,:3]),NORMAL=accessor(vs[:,3:6]),TEXCOORD_0=accessor(vs[:,6:]))
    targets[part]['primitives'].append(dict(material=slot,attributes=attrs,indices=accessor(idx,True)))
    total+=idx.size//3
assert {slots[1],slots[2],slots[3]}.issubset({slot for part,slot in batches}) and total>15000
assert all(mesh['primitives'] for mesh in targets.values())
if plane_index==4:
    assert all((part,4) in batches for part in ('Swing0','Swing1'))
gl['asset']['generator']=f'Skyward | Blender {airframe} flight model'
gl['buffers'][0]['byteLength']=len(data)
doc=json.dumps(gl,separators=(',',':')).encode()
doc+=b' '*(-len(doc)%4)
header=struct.pack('<4sIII4s',b'glTF',2,28+len(doc)+len(data),len(doc),b'JSON')
TARGET.write_bytes(header+doc+struct.pack('<I4s',len(data),b'BIN\0')+data)
print('Blender',airframe,total,'triangles,',len(batches),'surfaces')
