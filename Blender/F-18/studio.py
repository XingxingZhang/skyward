"""Run in Blender 5.2 with --background --factory-startup --python.
Native subdivision model for illustration. Local Y points towards the nose.
Use -- draft for a quick lighting test, -- final for the packed deliverables.
"""
import bpy
import bmesh
from mathutils import Vector, Matrix
from math import sin, cos, pi, radians
from pathlib import Path
import sys
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
ART = HERE
DRAFT = 'draft' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.name = '大黄蜂 · F/A-18F  |  Skyward'
def group(name):
    c = bpy.data.collections.new(name)
    scene.collection.children.link(c)
    return c
hull = group('01   机身  ·  Fuselage')
planes = group('02   翼面  ·  Wings')
cockpit = group('03   座舱  ·  Cockpit')
aft = group('04   尾部  ·  Tail')
trim = group('05   蒙皮细节  ·  Trim')
studio = group('06   摄影棚  ·  Studio')

def rgb(hexcode):
    return tuple(((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(hexcode))+(1,)
def finish(name,color,rough=.43,metal=.24,texture=None):
    m=bpy.data.materials.new(name)

    m.diffuse_color=rgb(color)
    m.roughness=rough
    m.metallic=metal
    node=m.node_tree.nodes.new
    wire=m.node_tree.links.new
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=rgb(color)
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    if texture is not None:
        pic=node('ShaderNodeTexImage')
        pic.location=(-480,320)
        pic.image=bpy.data.images.load(str(ART/f'Paint5_{texture}.png'))
        pic.image.pack()
        wire(pic.outputs[0],bs.inputs['Base Color'])
        coord=node('ShaderNodeTexCoord')
        coord.location=(-1050,-160)
        grain=node('ShaderNodeTexNoise')
        grain.location=(-770,-160)
        grain.inputs['Scale'].default_value=155
        grain.inputs['Detail'].default_value=2.0
        wire(coord.outputs['Object'],grain.inputs[0])
        bump=node('ShaderNodeBump')
        bump.location=(-305,-220)
        bump.inputs['Strength'].default_value=.115
        bump.inputs['Distance'].default_value=.0014
        wire(grain.outputs['Fac'],bump.inputs['Height'])
        wire(bump.outputs[0],bs.inputs['Normal'])
        bs.inputs['Coat Weight'].default_value=.095
        bs.inputs['Coat Roughness'].default_value=.32
    return m

skin=finish('01 | 舰载灰','747e89',.51,.19,0)
belly=finish('02 | 下表面','858f9a',.54,.16,1)
tailpaint=finish('03 | 垂尾编号','5a6470',.45,.23,2)
nose=finish('04 | 石墨灰','8b969e',.4,.16)
edge=finish('05 | 浅色镶边','8896a4',.41,.28)
metal=finish('06 | 拉丝金属','71727a',.35,.81)
steel=finish('07 | 钛灰','373944',.32,.74)
highlight=finish('08 | 亮银','b0b6bb',.28,.72)
rubber=finish('09 | 炭黑','11161c',.79,.03)
shadow=finish('10 | 暗部','080b10',.89,0)
seal=finish('11 | 接缝','303945',.55,.12)
glass=finish('12 | 烟色舱盖','837791',.072,.09)
bs=glass.node_tree.nodes.get('Principled BSDF')
bs.inputs['Transmission Weight'].default_value=.84
bs.inputs['IOR'].default_value=1.46
bs.inputs['Coat Weight'].default_value=.36
bs.inputs['Coat Roughness'].default_value=.074
# Keep some sky reflection but let the cockpit read through the tinted shell.
clear=glass.node_tree.nodes.new('ShaderNodeBsdfTransparent')
clear.location=(-20,-390)
clear.inputs[0].default_value=(.91,.915,.99,1)
mix=glass.node_tree.nodes.new('ShaderNodeMixShader')
mix.location=(390,120)
outnode=glass.node_tree.nodes.get('Material Output')
outnode.location=(645,120)
mix.inputs[0].default_value=.649
glass.node_tree.links.new(bs.outputs[0],mix.inputs[1])
glass.node_tree.links.new(clear.outputs[0],mix.inputs[2])
glass.node_tree.links.new(mix.outputs[0],outnode.inputs['Surface'])
visor=finish('13 | 护目镜','101c28',.134,.54)
suit=finish('14 | 飞行服','465254',.79,.05)
helmet=finish('15 | 头盔','a5adb1',.34,.21)
def lightpaint(name,c):
    m=finish(name,c,.23,.32)
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Emission Color'].default_value=rgb(c)
    bs.inputs['Emission Strength'].default_value=2.8
    return m
red=lightpaint('16 | 左灯','ff3a24')
green=lightpaint('17 | 右灯','45f4bd')

def move(obj,col):
    for c in list(obj.users_collection): c.objects.unlink(obj)
    col.objects.link(obj)
def mirror(obj):
    mod=obj.modifiers.new('左右对称  |  X','MIRROR')
    mod.use_clip=True
    mod.merge_threshold=.0001
    return mod
def smooth(obj,n=2):
    if n:
        mod=obj.modifiers.new('细分曲面  |  Surface','SUBSURF')
        mod.levels=n
        mod.render_levels=n+1 if n<3 else 3
        mod.boundary_smooth='PRESERVE_CORNERS'
def bevel(obj,d):
    m=obj.modifiers.new('边缘倒角','BEVEL')
    m.width=d
    m.segments=3
    m.harden_normals=True
def normals(mesh):
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
def net(name,col,rows,material,*,across=False,cap=False,paired=False,levels=0,
        crease=None,uvfn=None,flip=False,closed=False):
    """Make a UV-mapped control cage with named, live modifiers."""
    h,w=len(rows),len(rows[0])
    vs=[p for row in rows for p in row]
    fs=[]
    slots=[]
    for i in range(h-1):
        for j in range(w if across else w-1):
            a,b=i*w+j,i*w+(j+1)%w
            f=(a,b,b+w,a+w)
            fs.append(f[::-1] if flip else f)
            slots.append(material(i,j) if callable(material) else material)
    if cap:
        for row in (0,h-1):
            fs.append(tuple(range(row*w,(row+1)*w)))
            slots.append(slots[0] if row==0 else slots[-1])
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vs,[],fs)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    col.objects.link(obj)
    if closed or cap: normals(mesh)
    mats=list(dict.fromkeys(slots))
    for m in mats: mesh.materials.append(m)
    uv=mesh.uv_layers.new(name='Paint')
    for po,ma in zip(mesh.polygons,slots):
        po.material_index=mats.index(ma)
        po.use_smooth=True
        for li in po.loop_indices:
            k=mesh.loops[li].vertex_index
            x,y,z=vs[k]
            uv.data[li].uv=uvfn(x,y,z,po,ma) if uvfn else ((x+8)/16,(y+12)/24)
    if crease:
        attr=mesh.attributes.new('crease_edge','FLOAT','EDGE')
        for e in mesh.edges:
            a,b=sorted(e.vertices)
            attr.data[e.index].value=crease(a//w,a%w,b//w,b%w)
    if paired: mirror(obj)
    smooth(obj,levels)
    return obj

def curve(name,col,points,ma,width,paired=False,cyclic=False):
    data=bpy.data.curves.new(name,'CURVE')
    data.dimensions='3D'
    data.bevel_depth=width
    data.bevel_resolution=2
    data.resolution_u=8
    s=data.splines.new('POLY')
    s.points.add(len(points)-1)
    for p,v in zip(s.points,points): p.co=(*v,1)
    s.use_cyclic_u=cyclic
    obj=bpy.data.objects.new(name,data)
    col.objects.link(obj)
    data.materials.append(ma)
    if paired: mirror(obj)
    return obj
def oval(name,col,loc,scale,ma,paired=False):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,location=loc)
    obj=bpy.context.object
    obj.name=name
    move(obj,col)
    obj.data.transform(Matrix.Diagonal((*scale,1)))
    for p in obj.data.polygons:p.use_smooth=True
    obj.data.materials.append(ma)
    if paired:
        obj.data.transform(Matrix.Translation(loc))
        obj.location=(0,0,0)
        mirror(obj)
    return obj
def block(name,col,loc,dims,ma,width=.023,angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    obj=bpy.context.object
    move(obj,col)
    obj.name=name
    obj.data.transform(Matrix.Diagonal((*dims,1)))
    obj.data.materials.append(ma)
    obj.rotation_euler.x=angle
    bevel(obj,width)
    return obj


def wing(name,stations,kind='wing'):
    vertical=kind in ('fin','ventral')
    ts=[0,.019,.053,.16,.35,.65,.8,.932,.982,1]
    profile=[.065,.286,.542,.896,1,.84,.621,.32,.14,.075]
    rows=[]
    for x,y,z,end,d in stations:
        row=[]
        for side in (1,-1):
            for j in (range(10) if side==1 else reversed(range(10))):
                r=d*side*profile[j]
                row.append((x+(r if vertical else 0),y+(end-y)*ts[j],z+(0 if vertical else r)))
        rows.append(row)
    def color(i,j):
        if kind=='ventral':return belly
        if kind=='boom':return skin if j<10 else belly
        if kind=='stabilizer' and i==len(rows)-2:return nose
        if kind=='fin':return tailpaint
        return skin if j<10 else belly
    def uv(x,y,z,p,ma):
        if kind=='fin':
            return ((-y-3)/6,1-((4.3-z)/4.5+int(p.normal.x>0))/2)
        return ((x+8)/16,(y+12)/24)
    obj=net(name,aft if kind in ['fin','ventral','boom'] else planes,rows,color,
            paired=True,across=True,cap=True,levels=2,uvfn=uv,
            crease=lambda i,j,u,v: .89 if i==u==len(rows)-1 else .72 if j==v and j in (0,9,10,19) else 0)
    if kind=='fin':
        # Offset the mirrored face by half a texture so its lettering reads forward.
        obj.modifiers[0].offset_v=.5
    else:
        obj.modifiers[0].use_mirror_u=True
    return obj


# F/A-18F. Model coordinates: +Y forward, +Z up. The chine, turtledeck,
# wing and each inlet have separate cages so their silhouettes stay editable.
def sp(x,n):
    return (-1 if x<0 else 1)*abs(x)**n
def loft(name,col,spec,mat,paired=False,levels=2):
    rows=[]
    for y,x,z,w,upper,lower,shape in spec:
        rows.append([(x+w*sp(cos(i*pi/20),shape),y,
                      z+(upper if i<20 else lower)*sp(sin(i*pi/20),shape)) for i in range(40)])
    obj=net(name,col,rows,mat,across=True,cap=True,levels=levels,paired=paired)
    # Reserve the black triangular walkway panels for the LEX, away from the nose sides.
    layer=obj.data.uv_layers.active
    for loop in obj.data.loops:
        x,y,z=obj.data.vertices[loop.vertex_index].co
        if 2.3<y<4.85:
            layer.data[loop.index].uv.x=.5+x*.65/16
    if paired:obj.modifiers[0].use_mirror_u=True
    return obj

body=loft('机身  |  Radome to beavertail',hull,[
 (9.63,0,-.208,.013,.016,.015,1),(9.55,0,-.2,.089,.084,.075,1),
 (9.24,0,-.165,.243,.203,.217,1),(8.75,0,-.11,.387,.361,.37,1),
 (8.11,0,-.066,.496,.49,.489,1),(7.57,0,-.03,.54,.555,.554,1),
 (7.51,0,-.026,.544,.56,.56,1),
 (7.487,0,-.024,.546,.562,.563,1),(7.427,0,-.022,.551,.568,.57,1),
 (7.31,0,-.018,.563,.578,.582,1),
 (6.8,0,.004,.606,.62,.635,.937),(6.06,0,0,.645,.663,.693,.85),
 (5.3,0,.023,.663,.641,.743,.78),(4.65,0,.058,.686,.595,.797,.76),
 (3.66,0,.068,.712,.589,.849,.739),(2.42,0,.068,.775,.626,.897,.747),
 (1.32,0,.06,.758,.669,.921,.712),(.56,0,.055,.794,.64,.93,.633),
 (-.23,0,.038,1.373,.56,.91,.597),(-1.26,0,.026,1.599,.496,.845,.543),
 (-2.45,0,.02,1.574,.47,.813,.535),(-3.7,0,.034,1.485,.457,.741,.575),
 (-4.67,0,.04,1.372,.461,.656,.627),(-5.55,0,.026,1.275,.46,.572,.726),
 (-6.35,0,.045,1.14,.356,.446,.764),(-6.89,0,.05,.899,.315,.384,.77),
 (-7.15,0,.07,.24,.186,.261,.875),(-7.45,0,.05,.158,.11,.141,.97),
 (-7.68,0,.033,.083,.06,.069,1)],
 lambda i,j: nose if i<6 else seal if i==6 else skin if j<20 else belly)
# A narrow, raised dorsal fairing blends the aft cockpit into the spine.
spine=loft('座舱后整流脊  |  Dorsal spine',hull,[
 (2.3,0,.51,.538,.26,.32,.84),(1.93,0,.54,.54,.379,.34,.79),
 (1.41,0,.552,.526,.409,.34,.831),(.51,0,.52,.51,.377,.34,.882),
 (-.55,0,.458,.476,.392,.35,.907),(-1.84,0,.42,.402,.34,.31,.94),
 (-3.48,0,.414,.343,.246,.22,.912),(-4.65,0,.411,.303,.169,.2,.943),
 (-5.53,0,.376,.263,.104,.16,.97),(-6.37,0,.302,.16,.051,.107,.99)],skin)
# Leading edge extensions: a long inward curve by the cockpit, rounded
# shoulders at the wing roots and a sharp, swept, thin outer lip.
rows=[]
for y,x,z,root,base in [
 (5.06,.55,.328,.382,.445),(4.765,.687,.308,.398,.478),
 (4.29,.924,.278,.42,.49),(3.67,1.22,.239,.43,.48),
 (2.97,1.467,.20,.42,.469),(2.06,1.681,.175,.418,.464),
 (1.01,1.806,.167,.41,.474),(.18,1.865,.161,.403,.494),
 (-.53,1.86,.16,.394,.512),(-1.78,1.795,.14,.36,.51),
 (-3.55,1.625,.117,.356,.485),(-4.44,1.504,.116,.333,.451),
 (-5.49,1.445,.094,.315,.405),(-6.29,1.373,.076,.275,.343),
 (-6.98,1.285,.044,.258,.303),(-7.15,1.137,.021,.2,.229)]:
    row=[]
    for u,q in [(0,1),(.24,.88),(.55,.56),(.87,.205),(.973,.097),(1,.02),
                (1,-.06),(.958,-.164),(.69,-.343),(.36,-.47),(0,-.66)]:
        row.append((root+(x-root)*u,y,z+q*max(.135,base-z)))
    rows.append(row)
lex=net('翼根边条  |  LEX',planes,rows,lambda i,j:skin if j<6 else belly,
        across=True,paired=True,cap=True,levels=2,crease=lambda i,j,u,v:.79 if j==v==5 else 0)
lex.modifiers[0].use_mirror_u=True

# Tilted rectangular intakes with a rolled lip, throat, fairings and
# transition from a trapezoidal section to the circular twin jet pipes.
rows=[]
for y,x,z,w,h,shape,tilt,skew in [
 (.894,1.259,-.394,.042,.048,.7,0,0),(1.038,1.237,-.4,.365,.346,.43,.105,.068),
 (1.323,1.234,-.41,.451,.424,.244,.186,.116),
 (1.436,1.235,-.41,.487,.461,.216,.197,.119),
 (1.483,1.235,-.41,.502,.473,.209,.203,.126),
 (1.49,1.235,-.41,.532,.489,.213,.213,.136),
 (1.458,1.235,-.41,.545,.511,.224,.22,.14),
 (1.25,1.235,-.409,.556,.517,.24,.212,.13),
 (.55,1.23,-.402,.584,.572,.332,.14,.09),
 (-.39,1.159,-.31,.608,.68,.41,.07,.05),
 (-1.77,1.071,-.233,.644,.748,.54,0,0),
 (-3.02,.946,-.176,.679,.738,.633,0,0),
 (-4.363,.817,-.132,.682,.691,.717,0,0),
 (-5.66,.716,-.112,.666,.656,.905,0,0),
 (-6.71,.644,-.103,.62,.614,.978,0,0),
 (-7.039,.63,-.102,.601,.59,1,0,0),(-7.131,.63,-.102,.593,.579,1,0,0)]:
    row=[]
    for i in range(40):
        a=i*pi/20
        u=sp(cos(a),shape);v=sp(sin(a),shape)
        row.append((x+w*u+skew*v,y+tilt*v-.78*tilt*u,z+h*v))
    rows.append(row)
fairing=net('肩部与进气口  |  Canted ducts',hull,rows,
    lambda i,j:shadow if i<2 else steel if i<4 else edge if i<6 else skin if j<20 and i>8 else belly,
    paired=True,levels=2,across=True,flip=False)
fairing.modifiers[0].use_mirror_u=True
delta=wing('主翼  |  Carrier wing',[
 (1.13,.469,.2,-4.51,.191),(1.67,.199,.167,-4.51,.176),(1.866,.126,.148,-4.5,.166),
 (2.01,.05,.134,-4.485,.158),(3.46,-.704,.074,-4.423,.137),
 (4.763,-1.402,.015,-4.369,.109),(4.812,-1.426,.015,-4.298,.104),
 (4.853,-1.389,.014,-4.295,.101),(6.429,-2.271,-.064,-4.158,.074),
 (6.542,-2.332,-.073,-4.149,.058),(6.554,-2.34,-.074,-4.147,.047)])
stabs=wing('平尾  |  All-moving stabilators',[
 (1.072,-4.974,.024,-7.606,.13),(1.335,-5.14,.01,-7.836,.136),
 (1.56,-5.38,-.024,-7.932,.133),(3.127,-7.018,-.241,-8.866,.096),
 (3.304,-7.203,-.272,-8.96,.09),(3.397,-7.304,-.286,-8.957,.083),
 (3.737,-7.65,-.341,-8.7,.066),(3.776,-7.697,-.351,-8.611,.046)],'stabilizer')
wing('尾梁  |  Stabilator housings',[
 (1.04,-2.868,.05,-6.95,.188),(1.33,-3.351,.08,-7.264,.243),
 (1.463,-4.59,.067,-7.129,.178),(1.506,-5.1,.032,-6.52,.094)],'boom')
fin=wing('外倾垂尾  |  Canted twin fins',[
 (1.098,-3.605,.156,-7.278,.123),(1.168,-3.76,.38,-7.321,.137),
 (1.289,-3.959,.747,-7.31,.131),(1.745,-4.866,2.086,-7.257,.108),
 (2.138,-5.699,3.237,-7.187,.069),(2.176,-5.783,3.341,-7.167,.047),
 (2.182,-5.802,3.361,-7.159,.041)],'fin')
for i in range(3):
    block('方向舵放电刷',aft,(2.11-i*.036,-7.235,3.147-i*.105),(.024,.208,.024),steel,.008)
    block('方向舵放电刷',aft,(-2.11+i*.036,-7.235,3.147-i*.105),(.024,.208,.024),steel,.008)
# Narrow wingtip launch rails with contrasting caps. Four removable
# underwing stores and the deployable gear are supplied by the game rig.
def roundrow(x,y,z,w,h,n=24):
    return [(x+w*cos(a*2*pi/n),y,z+h*sin(a*2*pi/n)) for a in range(n)]
net('翼尖导轨  |  Tip rails',planes,[roundrow(6.577,y,-.063,w,h) for y,w,h in [
 (-1.43,.024,.02),(-1.55,.054,.057),(-1.724,.078,.093),(-1.953,.08,.106),
 (-3.63,.076,.099),(-4.067,.07,.081),(-4.26,.042,.066),(-4.28,.039,.057)]],
 lambda i,j:steel if i in (0,1,6) else edge,paired=True,across=True,levels=1,cap=True)
for side in [-1,1]:
    block('翼尖导轨滑槽',planes,(side*6.648,-2.99,-.049),(.028,2.352,.043),steel,.009)
    oval('翼尖航行灯',trim,(side*6.65,-3.807,-.04),(.044,.129,.043),green if side>0 else red)
    for x,y,z in [(2.41,-3.202,-.035),(3.426,-3.312,-.054),(4.41,-3.49,-.093),(5.65,-3.708,-.117)]:
        oval('襟翼滑轨整流罩',planes,(side*x,y,z),(.069,.517,.097),edge)
    for x in [3.392,4.544]:
        block('翼下挂架接口',planes,(side*x,-(1.8 if x<4 else 2.09),-.079),(.21,1.43,.148),edge,.048)
    # Triangular LEX fences.
    net('边条翼小翼',trim,[[(side*x,y,z) for y,z in [(-.42,.232),(-.47,.373),(-.67,.456),(-.872,.228)]] for x in [1.466,1.503]],nose,cap=True,across=True)
# Framed tandem canopy. Windshield, two cockpits and rear turtledeck.
frames=[(6.045,.09,.589,.667),(5.951,.224,.58,.768),(5.799,.312,.571,.871),
 (5.47,.398,.568,1.049),(5.18,.444,.572,1.17),(5.041,.461,.579,1.209),
 (4.993,.469,.58,1.224),(4.906,.474,.581,1.249),(4.621,.503,.58,1.312),
 (4.19,.524,.585,1.37),(3.85,.531,.585,1.391),(3.605,.533,.602,1.396),
 (3.55,.534,.605,1.394),(3.475,.535,.608,1.397),(3.127,.537,.616,1.39),
 (2.739,.536,.622,1.356),(2.195,.501,.65,1.26),(1.977,.471,.674,1.191),
 (1.823,.445,.702,1.122),(1.737,.43,.731,1.085),(1.622,.399,.767,1.048),
 (1.393,.321,.844,1.005),(1.145,.261,.89,.964)]
def arch(frame,delta=0):
    y,w,z,h=frame
    return [((w+delta)*sin(t*pi/32),y,z+(h-z+delta)*cos(t*pi/32)) for t in range(-16,17)]
hood=[arch(f) for f in frames]
can=net('整体透明舱盖  |  Glazing',cockpit,hood,lambda i,j:glass if i<18 else skin,flip=True,levels=2)
wall=can.modifiers.new('玻璃厚度','SOLIDIFY')
wall.thickness=.009
for i,j in [(6,7),(12,13),(18,19)]:
    net('弧形窗框',cockpit,[arch(f,.014) for f in frames[i:j+1]],steel,levels=2,flip=True)
    curve('窗框压条',cockpit,arch(frames[i],.019),metal,.008)
sill=[[(w-.011,y,z+.051),(w+.03,y,z+.015),(w+.066,y,z-.016),
       (w+.074,y,z-.093),(w+.06,y,z-.301)] for y,w,z,h in frames]
net('座舱底框  |  Sill',cockpit,sill,lambda i,j:seal if j<2 else skin,levels=2,paired=True,flip=True)
curve('橡胶密封条',cockpit,[(w,y,z+.016) for y,w,z,h in frames],rubber,.016,True)
net('座舱底板',cockpit,[[(-w,y,z+.018),(0,y,z+.055),(w,y,z+.018)] for y,w,z,h in frames],
    rubber,levels=1,flip=True)


def crew_member(label,y,z):
    block(label+' · 靠背',cockpit,(0,y-.306,z-.159),(.551,.196,.644),rubber,.055,-.17)
    block(label+' · 头枕',cockpit,(0,y-.353,z+.021),(.374,.221,.311),seal,.048,-.14)
    block(label+' · 仪表台',cockpit,(0,y+.558,z-.257),(.646,.368,.239),rubber,.052)
    block(label+' · 显示面板',cockpit,(0,y+.412,z-.136),(.296,.027,.155),visor,.008,-.23)
    oval(label+' · 飞行服',cockpit,(0,y-.043,z-.29),(.305,.25,.236),suit)
    oval(label+' · 飞行头盔',cockpit,(0,y,z),(.183,.203,.204),helmet)
    oval(label+' · 遮光镜',cockpit,(0,y+.116,z+.014),(.179,.147,.109),visor)
    oval(label+' · 耳罩',cockpit,(.166,y-.018,z),(.04,.093,.097),seal,True)
    oval(label+' · 面罩',cockpit,(0,y+.153,z-.089),(.105,.113,.088),rubber)
    curve(label+' · 肩带',cockpit,[(.139,y-.228,z-.112),(.166,y-.028,z-.098),
          (.164,y+.147,z-.148),(.107,y+.187,z-.26)],seal,.027,True)
crew_member('前座',4.242,1.075)
crew_member('后座',2.753,1.087)
for side in [-1,1]:
    for y in [4.88,3.48]:
        block('后视镜',cockpit,(side*.281,y,1.148),(.114,.044,.082),steel,.012)
    # Low profile probes and fuselage rails.
    curve('攻角探头',trim,[(side*.536,7.399,-.098),(side*.71,7.47,-.114),(side*.738,7.652,-.094)],steel,.021)
    block('机腹导轨',trim,(side*.773,-.818,-.895),(.103,2.67,.093),edge,.026)
    block('进气口分流板',trim,(side*.766,1.45,-.288),(.041,.624,.842),belly,.014,.229)
# Spine antennas and the belly hook.
for y,z,w in [(-.747,.83,.262),(-3.04,.647,.23),(4.93,-.699,-.263)]:
    net('刀形天线',trim,[[(x,y+u,z+v*w) for u,v in [(.128,0),(-.073,1),(-.15,1),(-.185,0)]] for x in [-.021,.021]],steel,across=True,cap=True)
curve('着舰钩',trim,[(0,-5.35,-.59),(0,-6.6,-.501),(0,-8.145,-.453),(0,-8.204,-.492),(0,-8.10,-.552)],steel,.052)
for i in range(6):
    y=-6.53-.264*i
    curve('尾钩条纹',trim,[(0,y,-.505+.008*i),(0,y-.117,-.502+.008*i)],highlight,.054)
# Closely spaced twin nozzles, recessed liners and overlapping petals.
bronze=finish('18 | 焦褐钛合金','766961',.39,.77)
pewter=finish('19 | 冷灰钛合金','939499',.34,.81)
darkmetal=finish('20 | 深钢色','50505a',.34,.83)
def ring(name,spec,ma,n=48,lv=1):
    rows=[roundrow(.63,y,-.102,r,r,n) for y,r in spec]
    return net(name,aft,rows,ma,paired=True,levels=lv,across=True)
ring('拉丝金属段',[(-7.005,.584),(-7.106,.595),(-7.174,.596),(-7.26,.6),
    (-7.343,.587),(-7.502,.576),(-7.588,.561),(-8.144,.495),(-8.255,.481)],
    lambda i,j:[pewter,steel,pewter,metal,bronze,steel,steel,darkmetal][i])
for i in range(4):
    ring('金属接缝', [(-7.107-.095*i,.603-.006*i),(-7.124-.095*i,.603-.006*i)],steel,lv=0)
ring('内壁',[(-8.289,.484),(-8.235,.465),(-7.994,.447),(-7.648,.381),(-7.589,.001)],shadow)
ring('喷口镶边',[(-8.24,.49),(-8.295,.486),(-8.301,.464),(-8.23,.454)],metal)
for index in range(16):
    a=pi*index/8
    rows=[]
    for y,r,width in [(-7.32,.593,.193),(-7.38,.596,.193),(-7.5,.583,.192),
                      (-8.166,.521,.19),(-8.239,.507,.19),(-8.267,.503,.19)]:
        rows.append([(.63+(r-.012*abs(t)**4)*cos(a+t*width),y-.031*(1-t*t),
                      -.102+(r-.012*abs(t)**4)*sin(a+t*width)) for t in (-1,-.92,-.75,0,.75,.92,1)])
    petal=net('尾部饰片 %02d'%(index+1),aft,rows,
              lambda i,j:steel if j in (0,5) else darkmetal if index%3 else bronze,paired=True,levels=1)
    petal.modifiers.new('饰片厚度','SOLIDIFY').thickness=.009
    curve('喷口传动杆',aft,[(.63+r*cos(a),y,-.102+r*sin(a)) for r,y in [(.604,-7.36),(.603,-7.458),(.565,-7.77)]],pewter,.012,True)
# Fine painted seams follow the evaluated curved surface, never a flat decal.
bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
bvh={o:BVHTree.FromObject(o,dg) for o in (body,fairing,delta,stabs,spine,lex)}
def side_mark(label,points,parts,width=.009,ma=edge):
    path=[]
    for a,b in zip(points,points[1:]):
        n=max(2,int((Vector(a)-Vector(b)).length*35))
        for j in range(n+1):
            if j==0 and path:continue
            y,z=Vector(a).lerp(Vector(b),j/n)
            hits=[bvh[o].ray_cast((3,y,z),(-1,0,0))[0] for o in parts]
            hits=[h.x for h in hits if h!=None]
            if hits:path.append((max(hits)+.002,y,z))
    if path:curve(label,trim,path,ma,width,True)
def surface_line(name,points,parts,top=True,width=.008,paint=seal,paired=True):
    sign=1 if top else -1
    def surface(x,y):
        hits=[bvh[o].ray_cast((x,y,4*sign),(0,0,-sign))[0] for o in parts]
        hits=[h for h in hits if h is not None]
        if not hits:return None
        z=max(sign*h.z for h in hits)
        return (x,y,sign*(z+.0018))
    path=[]
    for a,b in zip(points,points[1:]):
        n=max(2,int((Vector(a)-Vector(b)).length*15))
        for j in range(n):
            p=surface(*Vector(a).lerp(Vector(b),j/n))
            if p:path.append(p)
    p=surface(*points[-1])
    if p:path.append(p)
    if len(path)>1:curve(name,trim,path,paint,width,paired)


# Surface-mounted markings are projected onto the subdivision surfaces.
for a,b in [
 ((1.86,-.47),(6.493,-2.743)),((1.539,-3.357),(6.51,-3.819)),
 ((4.785,-1.503),(4.786,-4.263)),((4.838,-1.504),(4.838,-4.255)),
 ((1.53,-3.46),(6.49,-3.928))]:
    surface_line('主翼分片', [a,b],[delta],width=.006)
    surface_line('翼下分片',[a,b],[delta],False,.007)
for j in range(5):
    x=.377+j*.105
    surface_line('发动机散热口',[(x,-4.773),(x-.035,-5.173)],[body,fairing,lex],width=.028,paint=seal)
    surface_line('散热口侧壁',[(x+.032,-4.785),(x-.003,-5.181)],[body,fairing,lex],width=.01,paint=edge)
for y in [6.919,6.807,6.695,6.583]:
    surface_line('机鼻排气口',[(.012,y),(.173,y)],[body],width=.023,paint=steel)
for off in (0,.71):
    surface_line('尾部菱形蒙皮',[(.63,-6.18-off),(.713,-6.254-off),(.63,-6.329-off),(.547,-6.254-off),(.63,-6.18-off)],[fairing],width=.019)
side_mark('舱门标线',[(5.6,.28),(5.391,.046),(5.193,.28),(5.6,.28)],[body],.012,seal)
side_mark('机身侧灯',[(7.48,.11),(7.047,.101)],[body],.025,pewter)
# Pair of low-visibility roundels on the forward fuselage.
insignia=finish('21 | 低可视度标志','576572',.49,.19)
outline=[(4.18+.164*sin(t*pi/5)*(.4 if t%2 else 1),-.131+.164*cos(t*pi/5)*(.4 if t%2 else 1)) for t in range(11)]
side_mark('机身星徽',outline,[body],.012,insignia)
side_mark('机身圆环',[(4.18+.183*sin(t*pi/24),-.131+.183*cos(t*pi/24)) for t in range(49)],[body],.012,insignia)
for direction in [-1,1]:
    side_mark('机身徽条',[(4.18+direction*u,-.131+v) for u,v in [(.171,.065),(.386,.065),(.386,-.065),(.171,-.065)]],[body],.011,insignia)
    side_mark('机身徽条',[(4.18+direction*u,-.131) for u in [.185,.38]],[body],.009,insignia)
# Stencilled nose codes follow both sides of the radome.
digits={'4':([(.77,0),(.77,1)],[(0,.34),(1,.34)],[(.64,1),(0,.34)]),
        '3':([(0,1),(1,1),(.53,.56),(1,.46),(1,.1),(.73,0),(.11,0),(0,.115)],),
        '7':([(0,1),(1,1),(.33,0)],)}
for index,char in enumerate("437"):
    for path in digits[char]:
        for side in [-1,1]:
            pts=[]
            for a,b in zip(path,path[1:]):
                for j in range(9):
                    u,v=Vector(a).lerp(Vector(b),j/8)
                    y=6.45+side*((index-1)*.266+(u-.5)*.18)
                    z=.31*v-.115
                    p=bvh[body].ray_cast((side*2,y,z),(-side,0,0))[0]
                    pts.append((p.x+side*.004,y,z))
            curve('机首编号',trim,pts,seal,.021)
# Studio environment and three pre-framed views.
world=bpy.data.worlds.new('天光  |  Studio')
scene.world=world
world.use_nodes=True
nodes=world.node_tree.nodes
links=world.node_tree.links
nodes.clear()
env=nodes.new('ShaderNodeTexEnvironment')
env.image=bpy.data.images.load(str(Path(bpy.utils.resource_path('LOCAL'))/'datafiles/studiolights/world/studio.exr'))
env.image.pack()
env.location=(-650,240)
bg=nodes.new('ShaderNodeBackground')
bg.location=(-320,240)
bg.inputs[1].default_value=.47
links.new(env.outputs[0],bg.inputs[0])
out=nodes.new('ShaderNodeOutputWorld')
out.location=(260,200)
links.new(bg.outputs[0],out.inputs[0])
def light(label,loc,energy,width,height,color):
    data=bpy.data.lights.new(label,'AREA')
    obj=bpy.data.objects.new(label,data)
    studio.objects.link(obj)
    data.energy=energy
    data.color=rgb(color)[:3]
    data.shape='RECTANGLE'
    data.size=width
    data.size_y=height
    obj.location=loc
    obj.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    obj.hide_set(True)
light('主光 · Key',(-7,5,13),2220,14,6,'fff1d6')
light('轮廓光 · Rim',(8,-6,8),3610,13,2,'d4e5ff')
light('侧光 · Fill',(-11,-9,4),1100,8,4,'bfddff')
light('舱盖高光',(4,11,6),1360,7,1.24,'ffffff')
light('下方柔光',(0,1,-10),1720,13,11,'e6efff')

def camera(label,loc,ortho,roll=0):
    data=bpy.data.cameras.new(label)
    obj=bpy.data.objects.new(label,data)
    studio.objects.link(obj)
    obj.location=loc
    obj.rotation_euler=((-Vector(loc)).to_track_quat('-Z','Y').to_matrix() @
                        Matrix.Rotation(radians(roll),3,'Z')).to_euler()
    data.type='ORTHO'
    data.ortho_scale=ortho
    data.lens=62
    obj.hide_set(True)
    return obj
hero=camera('01 · 左前上方',(-28,20,21),23.25,3)
rearview=camera('02 · 右后上方',(-26,-22,28),24.3,-4)
underside=camera('03 · 机腹',(0,-.01,-36),23.8,90)
front=camera('04 · 正面',(0,38,1.1),16.4)
back=camera('05 · 尾部',(1.2,-34,2.3),16.4)
top=camera('06 · 俯视',(0,-.001,36),22.5,-90)
low=camera('07 · 仰视',(-14,30,-13),22.7,13)
profile=camera('08 · 双座侧面',(-36,2,3.8),22.7,3)
bank=camera('09 · 侧倾',(32,-16,26),28.2,-6)
scene.camera=hero
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=3 if DRAFT else 10
scene.cycles.max_bounces=5
scene.cycles.use_denoising=True
scene.render.resolution_percentage=100
scene.render.resolution_x=864 if DRAFT else 1600
scene.render.resolution_y=540 if DRAFT else 1000
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.film_transparent=True
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=-.48
scene.render.filepath='//F18.png'
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active=body
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        space=area.spaces.active
        space.overlay.show_overlays=False
        space.shading.type='SOLID'
        space.shading.color_type='TEXTURE'
        space.shading.studio_light='paint.sl'
        space.shading.show_cavity=True
        space.shading.cavity_type='WORLD'
        space.region_3d.view_rotation=hero.rotation_euler.to_quaternion()
        space.region_3d.view_distance=23
        space.region_3d.view_perspective='ORTHO'
if not DRAFT:
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'F-18.blend'),compress=True)
    # Convert the fine curve overlays only in memory for glTF.
    for item in list(bpy.data.objects):
        if item.type=='CURVE':
            item.select_set(True)
            bpy.context.view_layer.objects.active=item
    if bpy.context.selected_objects:
        bpy.ops.object.convert(target='MESH')
    # Keep the simple transmissive shader in the exchange file.
    glass.node_tree.links.new(bs.outputs[0],outnode.inputs['Surface'])
    bpy.ops.export_scene.gltf(filepath=str(HERE/'F-18.glb'),export_format='GLB',export_apply=True,
        export_lights=False,export_cameras=False,export_materials='EXPORT',export_yup=True)
    glass.node_tree.links.new(mix.outputs[0],outnode.inputs['Surface'])
for cam,tag in [(hero,'hero'),(rearview,'rear'),(underside,'bottom'),(front,'front'),(back,'back'),(top,'top'),(low,'low'),(profile,'profile'),(bank,'bank')]:
    if 'assets-only' in sys.argv:break
    if 'boards' in sys.argv and tag not in ('top','hero','rear','bottom'):continue
    if DRAFT and tag not in ('hero','bottom','front','rear','profile'):continue
    scene.camera=cam
    scene.render.filepath=str(HERE/f'{tag}.png')
    bpy.ops.render.render(write_still=True)
