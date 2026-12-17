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
scene.name = '雄猫  |  Skyward'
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
        pic.image=bpy.data.images.load(str(ART/f'Paint4_{texture}.png'))
        pic.image.pack()
        pic.image.packed_files[0].filepath='//'+pic.image.name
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

skin=finish('01 | 海军灰','929da6',.51,.19,0)
wingpaint=finish('02 | 外翼','a4aeb5',.52,.17,1)
belly=skin
tailpaint=finish('03 | 垂尾编号','5a6470',.45,.23,2)
nose=finish('04 | 石墨灰','a4acaf',.4,.16)
edge=finish('05 | 浅色镶边','acb5bb',.41,.28)
metal=finish('06 | 拉丝金属','71727a',.35,.81)
steel=finish('07 | 钛灰','373944',.32,.74)
highlight=finish('08 | 亮银','b0b6bb',.28,.72)
rubber=finish('09 | 炭黑','11161c',.79,.03)
shadow=finish('10 | 暗部','080b10',.89,0)
seal=finish('11 | 接缝','303945',.55,.12)
glass=finish('12 | 烟色舱盖','718394',.072,.09)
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
            uv.data[li].uv=uvfn(x,y,z,po,ma) if uvfn else ((x+6)/12,(y+11)/22)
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


def wing(name,stations,kind='wing',side=1):
    vertical=kind in ('fin','ventral')
    ts=[0,.019,.053,.16,.35,.65,.8,.932,.982,1]
    profile=[.065,.286,.542,.896,1,.84,.621,.32,.14,.075]
    rows=[]
    for x,y,z,end,d in stations:
        row=[]
        for face in (1,-1):
            for j in (range(10) if face==1 else reversed(range(10))):
                r=d*face*profile[j]
                row.append((side*(x+(r if vertical else 0)),y+(end-y)*ts[j],z+(0 if vertical else r)))
        rows.append(row)
    def color(i,j):
        if kind=='outer':return wingpaint
        if kind=='ventral':return nose
        if kind=='boom':return skin if j<10 else belly
        if kind=='skirt':return gasket
        if kind=='fin':return tailpaint
        return skin if j<10 else belly
    def uv(x,y,z,p,ma):
        if kind=='outer':return ((x+10.5)/21,(y+6)/8)
        if kind=='fin':
            return ((-y-2.8)/6.4,1-((3.9-z)/4.3+int(p.normal.x>0))/2)
        return ((x+6)/12,(y+11)/22)
    obj=net(name,aft if kind in ['fin','ventral','boom'] else planes,rows,color,
            paired=kind!='outer',across=True,cap=True,levels=2,uvfn=uv,
            crease=lambda i,j,u,v: .89 if i==u==len(rows)-1 else .72 if j==v and j in (0,9,10,19) else 0)
    if kind=='fin':
        # Offset the mirrored face by half a texture so its lettering reads forward.
        obj.modifiers[0].offset_v=.5
    elif kind!='outer':
        obj.modifiers[0].use_mirror_u=True
    return obj



# F-14: the forward pod narrows to a long dorsal ridge on a wide flat deck.
gasket=finish('18 | 翼根衬垫','505965',.72,.11)
band=finish('19 | 机背饰条','525d65',.56,.21)
ink=finish('20 | 深色字样','233040',.48,.14)
amber=finish('21 | 检修标记','b78c39',.47,.25)
brick=finish('22 | 红色饰边','af3d37',.48,.24)
profiles=[
 (10.597,.004,-.011,-.016,-.019),(10.477,.095,.056,-.015,-.086),
 (10.055,.309,.23,-.012,-.281),(9.537,.465,.359,.009,-.427),
 (8.883,.58,.467,.031,-.56),(8.277,.654,.538,.046,-.627),
 (7.956,.678,.568,.055,-.656),(7.747,.697,.598,.064,-.693),
 (7.155,.738,.663,.083,-.732),(6.249,.776,.694,.094,-.774),
 (5.225,.805,.725,.089,-.785),(4.413,.818,.779,.067,-.757),
 (3.91,.844,.883,.047,-.688),(3.396,.836,1.008,.048,-.614),
 (2.953,.792,1.047,.068,-.54),(2.393,.717,.993,.082,-.446),
 (1.416,.616,.893,.1,-.331),(.218,.533,.77,.125,-.243),
 (-.884,.463,.655,.145,-.172),(-1.798,.409,.529,.161,-.111),
 (-2.726,.313,.407,.161,-.074),(-3.534,.228,.338,.142,-.051),
 (-4.343,.09,.244,.12,-.016)]
def section(y,w,h,e,k):
    return [(w*sin(t*pi/28),y,e+((h-e) if t<=14 else (e-k))*cos(t*pi/28)) for t in range(29)]
rows=[section(*s) for s in profiles]
body=net('机身  |  Forward pod',hull,rows,lambda i,j:nose if i<5 else skin,paired=True,flip=True,levels=2)
for i,s in ((0,'鼻尖'),(-1,'脊背收口')):
    net(s,hull,[rows[i],[(0,y,z*.006) for x,y,z in rows[i]]],nose,paired=True,flip=i==0)
curve('机头拼缝',trim,[(x*1.003,y,z*1.003) for x,y,z in rows[5]],seal,.009,True)
curve('鼻尖细节',hull,[(0,10.45,-.02),(0,10.857,-.023)],metal,.014)
oval('下颌整流罩',hull,(0,7.141,-.683),(.153,.584,.147),skin)
oval('深色覆面',trim,(0,7.518,-.723),(.103,.201,.083),visor)

# Fixed fuselage bridge between the engine fairings.
deckrows=[]
for y,w,z,b in [(3.92,.805,.189,-.359),(3.256,.86,.243,-.392),
 (2.709,.923,.275,-.401),(2.571,1.727,.307,-.403),(2.38,2.043,.32,-.407),
 (1.05,2.321,.381,-.37),(-.488,2.54,.42,-.332),(-1.71,2.606,.43,-.311),
 (-2.912,2.497,.389,-.288),(-3.82,2.277,.311,-.245),
 (-5.141,2.158,.283,-.22),(-6.905,1.83,.251,-.177),
 (-7.422,1.385,.223,-.126),(-8.269,.963,.181,-.103),
 (-8.682,.825,.109,-.067),(-8.719,.744,.055,-.035)]:
    a=[(0,1),(.297,.995),(.528,.957),(.788,.89),(.942,.693),(.997,.304)]
    deckrows.append([(x*w,y,z*r) for x,r in a]+[(w,y,.012)]+[(w*x,y,b*r) for x,r in a[::-1]])
deck=net('机身  |  Central deck',hull,deckrows,skin,paired=True,levels=2,flip=True)
oval('尾部整流罩',aft,(0,-8.438,.011),(.309,1.187,.154),skin)
block('尾端盖',aft,(0,-9.289,.017),(.55,.596,.212),nose,.084)
oval('尾灯',trim,(0,-9.576,.089),(.049,.073,.048),red)

# Shoulders: two straight dark walkways, flat glove covers and flexible seals.
def boxrow(x,y,z,w,h,exp=.29,slant=0):
    def power(v):return (-1 if v<0 else 1)*abs(v)**exp
    return [(x+w*power(cos(j*pi/16)),y+slant*power(sin(j*pi/16)),z+h*power(sin(j*pi/16))) for j in range(32)]
spec=[(1.5,2.86,-.339,.002,.002,1,0),(1.5,3.333,-.328,.532,.479,.289,.351),
 (1.5,3.52,-.314,.572,.538,.228,.418),(1.5,3.553,-.314,.587,.544,.206,.424),
 (1.5,3.567,-.314,.632,.593,.205,.43),(1.503,3.479,-.314,.642,.6,.213,.43),
 (1.526,2.036,-.311,.688,.645,.234,.349),(1.618,.411,-.294,.741,.741,.281,.226),
 (1.714,-1.376,-.239,.816,.794,.401,.112),(1.793,-2.852,-.203,.857,.832,.457,0),
 (1.838,-4.245,-.168,.875,.829,.614,0),(1.832,-5.895,-.136,.863,.819,.764,0),
 (1.793,-6.84,-.117,.824,.798,.911,0),(1.739,-7.472,-.106,.774,.757,1,0),
 (1.722,-7.687,-.103,.739,.725,1,0)]
duct=net('肩部与进气口  |  Intake fairings',hull,[boxrow(*a) for a in spec],
         lambda i,j:shadow if i<2 else steel if i<3 else edge if i==3 else skin,
         paired=True,levels=2,across=True)
glove=wing('固定翼套  |  Glove',[(.65,4.016,.167,-3.722,.219),
 (1.112,4.088,.282,-3.424,.213),(1.929,4.048,.311,-2.973,.184),
 (2.024,3.89,.317,-2.924,.176),(2.679,2.239,.314,-2.562,.144),
 (3.298,.752,.288,-2.005,.121),(3.655,.078,.266,-1.492,.095),
 (3.791,-.262,.245,-1.085,.082),(3.798,-.375,.24,-.952,.076)],'boom')
seal_plate=wing('翼根衬垫  |  Seal',[(1.159,-1.788,.012,-3.661,.079),
 (1.398,-1.786,.013,-3.807,.073),(2.472,-.241,.011,-5.225,.065),
 (3.017,.049,.003,-5.226,.055),(3.106,-.028,.003,-4.987,.047),
 (3.35,-.337,.003,-1.885,.03)],'skirt')
wing('机腹翼套',[(1.224,2.475,-.098,-3.88,.155),(1.988,2.974,-.054,-3.664,.108),
 (2.28,3.103,.004,-3.228,.076),(3.31,.673,.038,-2.236,.048),
 (3.67,-.14,.058,-1.487,.032),(3.744,-.481,.063,-.801,.027)],'boom')
# A thin dark lip around the mouth of the fixed wing pockets.
for a,b in [(2.081,3.07),(3.07,3.614)]:
    path=[]
    for k in range(12):
        x=a+(b-a)*k/11
        y=3.914-(x-2.004)*2.521
        z=.134 if x<3.09 else .158
        path.append([(x,y+.014,.305),(x,y+.049,z),(x,y-.215,.062),(x,y-.447,.073)])
    net('翼套前缘',hull,path,skin,paired=True,levels=1)
# Moving parts share their origins with the game's Swing0 and Swing1 nodes.
PIVOT=(3.08,-1.03)
SWEEP=.855
scene.frame_start=1
scene.frame_end=128
scene.render.fps=30
for frame,name in [(1,'展开 · OPEN'),(24,'后掠开始'),(64,'后掠 · SWEPT'),(88,'展开开始'),(128,'展开')]:
    scene.timeline_markers.new(name,frame=frame)
def animate(part,s):
    pivot=Vector((s*PIVOT[0],PIVOT[1],0))
    part['flight_mesh']='Swing0' if s<0 else 'Swing1'
    part.data.transform(Matrix.Translation(part.location-pivot))
    part.location=pivot
    for f,value in ((1,0),(24,0),(64,1),(88,1),(128,0)):
        part.rotation_euler.z=-s*SWEEP*value
        part.keyframe_insert(data_path='rotation_euler',index=2,frame=f)
    part.rotation_euler.z=0
outer=[(2.061,-.235,.134,-2.547,.092),(2.228,-.04,.135,-3.041,.097),
 (2.813,-.196,.14,-3.331,.111),(3.164,-.312,.139,-3.393,.111),
 (3.773,-.548,.123,-3.48,.101),(5.274,-1.104,.096,-3.694,.09),
 (7.422,-1.904,.055,-4.009,.074),(9.22,-2.574,.036,-4.27,.051),
 (9.523,-2.727,.031,-4.31,.048),(9.781,-2.939,.03,-4.121,.04),
 (9.841,-3.106,.029,-3.736,.039),(9.836,-3.247,.029,-3.351,.031)]
wings=[]
for s,label,ma in [(-1,'左',red),(1,'右',green)]:
    panel=wing('主翼  |  '+label+'外翼',outer,'outer',s)
    animate(panel,s)
    wings.append(panel)
    lamp=oval(label+'翼尖灯',planes,(s*9.817,-3.106,.034),(.043,.079,.041),ma)
    animate(lamp,s)
scene.frame_set(1)
# Clipped, radiused tail tips and twin gently canted fins.
stabs=wing('平尾  |  Stabilators',[(2.159,-4.431,-.078,-8.281,.157),
 (2.419,-4.861,-.092,-9.019,.15),(2.652,-5.147,-.112,-9.109,.144),
 (3.873,-6.798,-.178,-9.307,.107),(4.713,-7.939,-.239,-9.471,.088),
 (4.92,-8.247,-.26,-9.45,.073),(5.185,-8.627,-.281,-9.292,.062),
 (5.271,-8.832,-.292,-9.142,.047),(5.287,-8.949,-.295,-9.036,.038)],'stabilizer')
wing('双垂尾  |  Fin',[(1.448,-3.101,.379,-7.76,.169),(1.479,-3.327,.556,-7.879,.165),
 (1.612,-4.649,1.813,-8.32,.121),(1.786,-6.122,3.173,-8.746,.078),
 (1.823,-6.381,3.416,-8.749,.055),(1.83,-6.531,3.483,-8.679,.046)],'fin')
wing('腹鳍  |  Lower vanes',[(2.026,-4.326,-.493,-7.635,.062),
 (2.124,-4.658,-.675,-7.657,.063),(2.504,-6.045,-1.285,-7.411,.039),
 (2.525,-6.129,-1.326,-7.329,.029)],'ventral')
oval('垂尾根部',aft,(1.486,-5.567,.568),(.19,2.432,.197),skin,True)
oval('垂尾灯',aft,(1.827,-8.634,3.468),(.061,.106,.052),red,True)


# A tall windscreen with two narrow canopy bows and staggered seats.
frames=[(7.248,.046,.561,.598),(7.131,.271,.55,.75),(6.916,.389,.545,.932),
 (6.669,.465,.536,1.132),(6.478,.49,.531,1.236),(6.363,.502,.525,1.268),
 (6.333,.505,.525,1.291),(6.252,.514,.529,1.332),(5.908,.531,.536,1.401),
 (5.576,.541,.541,1.437),(5.206,.551,.549,1.452),(4.944,.55,.555,1.458),
 (4.853,.549,.557,1.461),(4.773,.546,.56,1.463),(4.446,.541,.571,1.468),
 (4.034,.536,.59,1.461),(3.673,.529,.608,1.421),(3.396,.523,.637,1.367),
 (3.288,.514,.651,1.326),(3.221,.508,.661,1.303),(3.03,.484,.711,1.233),
 (2.705,.39,.81,1.143),(2.164,.302,.851,1.054),(1.875,.176,.884,.961)]
def arch(frame,delta=0):
    y,w,z,h=frame
    return [((w+delta)*sin(t*pi/32),y,z+(h-z+delta)*cos(t*pi/32)) for t in range(-16,17)]
hood=[arch(f) for f in frames]
can=net('整体透明舱盖  |  Glazing',cockpit,hood,lambda i,j:glass if i<18 else skin,flip=True,levels=2)
wall=can.modifiers.new('玻璃厚度','SOLIDIFY')
wall.thickness=.009
for i,j in [(6,7),(12,13),(18,19)]:
    net('弧形窗框',cockpit,[arch(f,.014) for f in frames[i:j+1]],edge,levels=2,flip=True)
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

crew_member('前座',5.516,1.127)
crew_member('后座',3.927,1.169)
for s in [-1,1]:
    curve('风挡镶边',cockpit,[(s*w*.523,y,z+(h-z)*.865) for y,w,z,h in frames[:7]],edge,.021)
# Metallic bands and subtly different patina on the two exposed aft fairings.
bronze=finish('18 | 烧蚀棕','685e58',.41,.76)
pewter=finish('19 | 银灰色','8b8582',.36,.79)
darkmetal=finish('20 | 深钢色','4f535b',.35,.85)
def ring(name,spec,ma,n=56,lv=1):
    rows=[[(1.723+r*cos(a*pi*2/n),y,-.105+r*sin(a*pi*2/n)) for a in range(n)] for y,r in spec]
    return net(name,aft,rows,ma,paired=True,levels=lv,across=True)

ring('拉丝金属段',[(-7.412,.751),(-7.628,.758),(-7.662,.752),(-7.788,.731),(-7.97,.71),(-8.231,.697),(-8.33,.684)],
     lambda i,j:[metal,highlight,pewter,steel,darkmetal,steel][i])
for j,(y,r) in enumerate([(-7.735,.748),(-7.82,.734),(-7.851,.727),(-8.23,.698)]):
    ring('金属接缝 %02d'%j,[(y,r),(y-.019,r)],steel if j!=2 else pewter,48,0)
ring('金属内衬',[(-7.723,.658),(-7.942,.638),(-8.849,.53),(-8.897,.507)],steel)
ring('内壁',[(-8.921,.496),(-8.716,.471),(-8.384,.414),(-8.049,.308),(-8.04,.001)],shadow)
ring('窄边',[(-8.846,.54),(-8.916,.531),(-8.935,.498),(-8.838,.481)],pewter)
for i in range(3):
    y=-8.811+i*.143
    ring('暗色环带',[(y,.476-i*.024),(y+.027,.472-i*.024)],darkmetal,lv=0)
for index in range(18):
    a=pi*index/9
    rows=[]
    for y,r,width in [(-8.175,.702,.168),(-8.235,.697,.168),(-8.334,.682,.166),
                      (-8.763,.598,.168),(-8.869,.576,.168),(-8.888,.562,.167)]:
        rows.append([(1.723+(r-.016*abs(t)**6)*cos(a+t*width),y-.035*(1-t*t),
                      -.105+(r-.016*abs(t)**6)*sin(a+t*width)) for t in (-1,-.92,-.75,0,.75,.92,1)])
    petal=net('尾部饰片 %02d'%(index+1),aft,rows,
              lambda i,j:steel if j in (0,5) else darkmetal if index%3 else metal,paired=True,levels=1)
    petal.modifiers.new('饰片厚度','SOLIDIFY').thickness=.008

# Paint details conform to the fixed shoulder surfaces.
bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
bvh={o:BVHTree.FromObject(o,dg) for o in (body,deck,glove,duct,stabs,*wings)}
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



for x,front_y,end_y in [(1.132,1.058,-2.99),(2.433,1.637,-2.302)]:
    path=[]
    for j in range(37):
        fac=j/36
        y=front_y+(end_y-front_y)*fac
        hits=[bvh[o].ray_cast((x,y,4),(0,0,-1))[0] for o in (glove,duct,deck)]
        z=max(h.z for h in hits if h is not None)
        h=.109*(sin(pi*fac)**.4)
        path.append([(x-.019,y,z-.013),(x-.013,y,z+h),(x+.013,y,z+h),(x+.019,y,z-.013)])
    net('翼套导流条',trim,path,skin,paired=True,levels=1,across=True)
surface_line('肩部弧形铰接缝',[(1.296,-3.146),(2.24,-2.758),(2.843,-2.362),
     (3.39,-1.787),(3.627,-.822),(3.681,-.307)],[glove,duct,deck],width=.013,paint=band)
surface_line('中央背板线',[(.105,-4.235),(.797,-4.269),(.929,-4.749),(.92,-6.587),
    (.725,-6.833),(.035,-6.84)],[deck],width=.009,paint=band)
surface_line('平尾分界',[(2.723,-8.516),(4.671,-8.97),(5.06,-8.921)],[stabs],width=.008,paint=band)
for x,y in [(1.37,1.926),(1.488,-4.408),(1.524,-4.592),(.522,-6.529)]:
    surface_line('短色标',[(x,y),(x+.21,y)],[duct,glove,deck],width=.023,paint=edge)
# Paired nose codes, with the same orientation when viewed from either side.
digits=[[(.013,.292),(.103,.361),(.103,0)],[(0,0),(0,.355),(.188,.355),(.188,0),(0,0)],
        [(.147,0),(.147,.354),(0,.109),(.21,.109)]]
for side in (-1,1):
    for k,digit in enumerate(digits):
        path=[]
        for a,b in zip(digit,digit[1:]):
            for n in range(11):
                if path and n==0:continue
                u,v=Vector(a).lerp(Vector(b),n/10)
                y=7.698+side*(k*.266+u-.354)
                z=v-.171
                h=bvh[body].ray_cast((side*3,y,z),(-side,0,0))[0]
                path.append((h.x+side*.003,y,z))
        curve('104 · 机号',trim,path,ink,.023)
side_mark('座舱边线',[(7.01,.394),(6.465,.373),(3.566,.408),(3.118,.517)],[body],.012,seal)
side_mark('座舱警示标记',[(6.079,.302),(5.916,.302),(5.996,.142),(6.079,.302)],[body],.019,brick)
side_mark('座舱警示标记',[(4.586,.308),(4.431,.308),(4.508,.154),(4.586,.308)],[body],.019,brick)
side_mark('色标',[(6.624,.202),(6.24,.202)],[body],.029,amber)
for j in range(4):
    x=2.05+j*.105
    y=3.348-.245*j
    surface_line('肩部红色装饰',[(x,y),(x+.071,y-.273)],[glove],width=.033,paint=brick)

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
env.image.packed_files[0].filepath='//studio.exr'
env.image.filepath_raw='//studio.exr'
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

hero=camera('01 · 左前上方',(-30,15,23),27.1,21)
rearview=camera('02 · 右后上方',(30,-20,20),26.4,1)
underside=camera('03 · 机腹',(-.01,0,-36),34.8)
front=camera('04 · 迎面',(0,38,2.7),23.4)
top=camera('05 · 正俯视',(0,-.001,36),34.5,90)
profile=camera('06 · 侧面',(-36,1,3),24.4,0)
scene.frame_set(1)
scene.camera=hero
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=4 if DRAFT else 16
scene.cycles.max_bounces=5
scene.cycles.use_denoising=True
scene.render.resolution_percentage=100
scene.render.resolution_x=960 if DRAFT else 1920
scene.render.resolution_y=600 if DRAFT else 1200
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.film_transparent=True
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=-.81
scene.render.filepath='//F14.png'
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
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'F-14.blend'),compress=True)
    # Convert the fine curve overlays only in memory for glTF.
    for item in list(bpy.data.objects):
        if item.type=='CURVE':
            item.select_set(True)
            bpy.context.view_layer.objects.active=item
    if bpy.context.selected_objects:
        bpy.ops.object.convert(target='MESH')
    # Keep the simple transmissive shader in the exchange file.
    glass.node_tree.links.new(bs.outputs[0],outnode.inputs['Surface'])
    bpy.ops.export_scene.gltf(filepath=str(HERE/'F-14.glb'),export_format='GLB',export_apply=True,
        export_lights=False,export_cameras=False,export_animations=True,export_animation_mode='SCENE',
        export_materials='EXPORT',export_yup=True)
    glass.node_tree.links.new(mix.outputs[0],outnode.inputs['Surface'])
    # A single clip keeps both wings and their navigation lights in step.
    import json, struct
    target=HERE/'F-14.glb'
    raw=target.read_bytes()
    end=20+struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:end])
    clip=dict(name='Wing sweep',samplers=[],channels=[])
    for track in doc['animations']:
        offset=len(clip['samplers'])
        clip['samplers'].extend(track['samplers'])
        for ch in track['channels']:
            ch['sampler']+=offset
            clip['channels'].append(ch)
    assert len({ch['target']['node'] for ch in clip['channels']})==4
    doc['animations']=[clip]
    desc=json.dumps(doc,separators=(',',':')).encode()
    desc+=b' '*(-len(desc)%4)
    target.write_bytes(struct.pack('<4sIII4s',b'glTF',2,len(raw)-end+20+len(desc),len(desc),b'JSON')+desc+raw[end:])

for cam,tag,f in [(hero,'open',1),(hero,'swept',64),(top,'top-open',1),(top,'top-middle',44),
                  (top,'top-swept',64),(rearview,'rear',64),(underside,'bottom',1),
                  (front,'front',1),(profile,'profile',1)]:
    if 'assets-only' in sys.argv:break
    if DRAFT and tag not in ('open','front','top-swept'):continue
    scene.frame_set(f)
    scene.camera=cam
    scene.render.filepath=str(HERE/f'{tag}.png')
    bpy.ops.render.render(write_still=True)
