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

model='Su-57'
idx=7
HERE=Path(__file__).resolve().parent
ART = HERE
DRAFT = 'draft' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.name = model+'  |  SKYWARD'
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
        pic.image=bpy.data.images.load(str(ART/f'Paint{idx}_{texture}.png'))
        pic.image.pack()
        pic.image.packed_files[0].filepath='//'+pic.image.name
        pic.image.filepath_raw='//'+pic.image.name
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

skin=finish('01 | 机背涂装','747e89',.51,.19,0)
belly=finish('02 | 下表面','858f9a',.54,.16,1)
tailpaint=finish('03 | 垂尾编号','5a6470',.45,.23,2)
nose=finish('04 | 珍珠灰','dfdfd9',.42,.16)
edge=finish('05 | 浅色镶边','d7dedf',.43,.28)
metal=finish('06 | 拉丝金属','71727a',.35,.81)
steel=finish('07 | 钛灰','373944',.32,.74)
highlight=finish('08 | 亮银','b0b6bb',.28,.72)
rubber=finish('09 | 炭黑','11161c',.79,.03)
shadow=finish('10 | 暗部','080b10',.89,0)
seal=finish('11 | 接缝','303945',.55,.12)
glass=finish('12 | 烟色舱盖','5796b1',.077,.24)
bs=glass.node_tree.nodes.get('Principled BSDF')
bs.inputs['Transmission Weight'].default_value=.84
bs.inputs['IOR'].default_value=1.46
bs.inputs['Coat Weight'].default_value=.36
bs.inputs['Coat Roughness'].default_value=.074
# Keep some sky reflection but let the cockpit read through the tinted shell.
clear=glass.node_tree.nodes.new('ShaderNodeBsdfTransparent')
clear.location=(-20,-390)
clear.inputs[0].default_value=(.759,.894,.968,1)
mix=glass.node_tree.nodes.new('ShaderNodeMixShader')
mix.location=(390,120)
outnode=glass.node_tree.nodes.get('Material Output')
outnode.location=(645,120)
mix.inputs[0].default_value=.68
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
            uv.data[li].uv=uvfn(x,y,z,po,ma) if uvfn else ((x+8)/16,(y+11)/22)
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
        if kind=='ventral':return nose
        if kind=='boom':return skin if j<10 else belly
        if j in [9,19] and kind!='fin':return edge
        if kind=='fin':return tailpaint
        return skin if j<10 else belly
    def uv(x,y,z,p,ma):
        if kind=='fin':
            return ((-y-1.5)/7.5,1-((4-z)/4.5+int(p.normal.x>0))/2)
        return ((x+8)/16,(y+11)/22)
    obj=net(name,aft if kind in ['fin','ventral','boom'] else planes,rows,color,
            paired=True,across=True,cap=True,levels=2,uvfn=uv,
            crease=lambda i,j,u,v: .88 if i==u and (i==len(rows)-1 or kind!='boom') else .77 if j==v and j in (0,9,10,19) else 0)
    if kind=='fin':
        # Offset the mirrored face by half a texture so its lettering reads forward.
        obj.modifiers[0].offset_v=.5
    else:
        obj.modifiers[0].use_mirror_u=True
    return obj



# A single longitudinal loft gives the narrow nose and broad shoulders the same chine.
# y, half breadth, crown, chine, keel
sections=[
 (10.47,.002,-.143,-.146,-.15),(10.35,.058,-.094,-.128,-.197),
 (10.03,.19,.035,-.09,-.306),(9.47,.375,.209,-.046,-.443),
 (8.91,.524,.345,-.013,-.543),(8.64,.579,.392,.009,-.575),
 (8.51,.604,.414,.016,-.584),(8.21,.662,.452,.033,-.602),
 (7.85,.729,.489,.041,-.615),(7.37,.797,.513,.052,-.618),
 (6.7,.873,.54,.071,-.596),(6.22,.928,.575,.085,-.553),
 (5.61,1.018,.627,.103,-.493),(5.23,1.083,.689,.114,-.451),
 (4.95,1.132,.791,.123,-.408),(4.66,1.183,.944,.137,-.372),
 (4.21,1.296,.968,.158,-.325),(3.82,1.47,.958,.167,-.309),
 (3.27,1.759,.93,.166,-.324),(2.51,2.213,.888,.161,-.402),
 (1.81,2.487,.839,.153,-.514),(.711,2.749,.769,.129,-.567),
 (-.444,2.911,.711,.12,-.578),(-1.66,2.988,.65,.111,-.576),
 (-2.74,3.023,.55,.088,-.514),(-3.69,3.038,.474,.073,-.442),
 (-4.77,2.943,.397,.062,-.348),(-5.16,2.781,.374,.049,-.326),
 (-5.27,2.638,.368,.04,-.319),(-5.37,1.74,.361,.018,-.301),
 (-5.57,1.45,.345,.015,-.279),(-6.46,1.294,.325,.016,-.218),
 (-7.87,1.007,.281,.015,-.198),(-8.16,.826,.263,.015,-.206),
 (-8.23,.616,.258,.016,-.215),(-8.35,.568,.249,.014,-.212),
 (-8.9,.414,.21,.002,-.195),(-9.25,.297,.155,-.015,-.166),
 (-9.56,.106,.054,-.036,-.114),(-9.68,.008,-.046,-.051,-.058)]
def section(y,w,h,e,k):
    t=max(0,min(1,(7-y)/3.8,(y+8.5)/3.45))
    row=[]
    for u,v,p,q in zip([0,.22,.41,.57,.699,.807,.902,.965,.994,1],
                       [1,.975,.9,.801,.675,.516,.351,.186,.06,0],
                       [0,.107,.202,.284,.381,.51,.678,.854,.976,1],
                       [1,.978,.853,.656,.47,.361,.298,.204,.068,0]):
        x=w*(u+(p-u)*t)
        z=e+(h-e)*(v+(q-v)*t)
        if 3.25>y>-5.4:
            a=max(0,min(1,(3.25-y)/2.99,(y+5.4)/1.8))
            z+=a*.161*max(0,1-abs(x-1.56)/.76)
        row.append((x,y,z))
    for u,v in [(.993,.093),(.934,.307),(.802,.534),(.657,.723),(.501,.852),(.35,.937),(.19,.986),(0,1)]:
        x=w*u
        z=e+(k-e)*(v+(min(1,2.55*(1-u))-v)*t)
        a=max(0,min(1,(4.38-y)/1.19,(y-.66)/1.82,(x-.49)/.292))
        row.append((x,y,z+(max(z,-.028)-z)*a))
    return row

rows=[section(*s) for s in sections]
body=net('机身  |  Blended centre body',hull,rows,
         lambda i,j:nose if i<6 or i>=36 else skin if j<9 else belly,paired=True,levels=2,flip=True,
         crease=lambda i,j,u,v:.85 if j==v==9 and 3<i<34 else 0)
body.modifiers[0].use_mirror_u=True
for i in (0,-1):
    net('端面',hull,[rows[i],[(0,y,sections[i][3]) for x,y,z in rows[i]]],nose,paired=True,flip=(i==0))

# Fine leading shoulders ahead of the clipped swept planform.
ledge=wing('边条翼  |  Fore shoulders',[(.87,4.37,.11,-.83,.168),
 (1.045,4.568,.121,-.77,.161),(1.344,4.516,.145,-.81,.157),
 (2.29,2.994,.163,-1.2,.142),(2.36,2.876,.16,-1.19,.13),
 (2.85,1.034,.118,-1.23,.113),(2.934,.698,.108,-1.32,.079)])
delta=wing('主翼  |  Cranked panels',[(1.948,1.75,.114,-5.17,.203),
 (2.734,1.138,.116,-5.37,.198),(3.03,.855,.114,-5.45,.186),
 (4.57,-.615,.078,-5.543,.138),(6.58,-2.557,.041,-5.437,.083),
 (6.931,-2.892,.028,-5.246,.071),(7.042,-3.01,.018,-4.968,.056),
 (7.06,-3.027,.016,-4.91,.048)])
stabs=wing('平尾  |  Tailplanes',[(2.042,-4.822,-.028,-7.62,.119),
 (2.221,-5.288,-.046,-8.872,.136),(2.294,-5.393,-.055,-9.024,.133),
 (4.234,-7.316,-.11,-8.869,.078),(4.579,-7.643,-.119,-8.845,.067),
 (4.717,-7.731,-.124,-8.124,.045),(4.723,-7.762,-.125,-8.091,.039)],'stabilizer')
wing('尾梁  |  Tail shoulders',[(1.84,-2.84,.063,-6.263,.177),
 (2.143,-3.096,.064,-7.497,.244),(2.317,-3.246,.079,-7.366,.268),
 (2.483,-3.602,.061,-6.48,.192),(2.707,-4.16,.037,-5.624,.095)],'boom')
wing('外倾垂尾  |  Canted fins',[(2.301,-3.723,.072,-7.442,.138),
 (2.383,-3.976,.304,-7.433,.131),(2.714,-4.962,1.239,-7.412,.107),
 (3.119,-6.161,2.432,-7.363,.069),(3.141,-6.231,2.478,-7.353,.054),
 (3.152,-6.266,2.497,-7.345,.039)],'fin')
for s,ma in [(-1,red),(1,green)]:
    oval('翼尖灯',trim,(s*7.047,-3.231,.016),(.047,.116,.041),ma)
def roundrow(x,y,z,w,h,n=24):
    return [(x+w*cos(a*2*pi/n),y,z+h*sin(a*2*pi/n)) for a in range(n)]
def nacelle_row(cx,y,z,w,h,power=1,slope=0,cant=0):
    def sg(a):return (-1 if a<0 else 1)*abs(a)**power
    def pt(a):
        u,v=sg(cos(a)),sg(sin(a))
        return (cx+w*u+cant*v,y+slope*(v+.27*u),z+h*v+.22*cant*u)
    return [pt(i*pi/16) for i in range(32)]
lip=[(1.495,1.651,-.478,.001,.001),(1.49,2.093,-.481,.541,.393,.31,.305,.11),
     (1.49,2.366,-.481,.56,.429,.22,.444,.142),
     (1.49,2.428,-.481,.582,.445,.2,.474,.154),
     (1.49,2.448,-.481,.615,.477,.206,.481,.161),
     (1.49,2.437,-.481,.649,.517,.215,.479,.161),
     (1.49,2.379,-.481,.659,.525,.221,.477,.157),
     (1.524,1.861,-.468,.681,.559,.304,.356,.121),
     (1.568,.961,-.394,.716,.651,.382,.248,.093),
     (1.603,-.353,-.323,.752,.756,.506,.083,.054),
     (1.598,-1.483,-.214,.781,.816,.726),
     (1.546,-2.502,-.159,.778,.832,.88),
     (1.48,-3.64,-.114,.764,.797,.981),
     (1.415,-4.463,-.086,.744,.751),
     (1.382,-4.953,-.066,.73,.729),(1.38,-5.246,-.063,.714,.718)]
def ductmat(i,j):
    if i<2:return shadow
    if i==2:return steel
    if i in [3,4]:return edge
    return belly if i<8 or j>=16 else skin
fairing=net('肩部与进气口  |  Twin fairings',hull,[nacelle_row(*r) for r in lip],ductmat,
            paired=True,levels=2,across=True)
fairing.modifiers[0].use_mirror_u=True
frames=[(7.937,.063,.455,.491),(7.826,.211,.459,.573),
 (7.531,.332,.465,.747),(7.229,.388,.469,.899),
 (6.816,.441,.482,1.067),(6.665,.454,.487,1.116),
 (6.611,.457,.488,1.129),(6.54,.461,.49,1.149),
 (6.221,.466,.513,1.223),(5.969,.468,.533,1.241),
 (5.735,.461,.56,1.227),(5.474,.447,.598,1.18),
 (5.271,.417,.641,1.106),(5.213,.403,.656,1.084),
 (5.136,.391,.677,1.051),(4.878,.34,.777,.971),(4.567,.214,.878,.939)]

def arch(frame,delta=0):
    y,w,z,h=frame
    return [((w+delta)*sin(t*pi/32),y,z+(h-z+delta)*cos(t*pi/32)) for t in range(-16,17)]
hood=[arch(f) for f in frames]
can=net('整体透明舱盖  |  Glazing',cockpit,hood,lambda i,j:glass if i<13 else skin,flip=True,levels=2)
wall=can.modifiers.new('玻璃厚度','SOLIDIFY')
wall.thickness=.009
for i,j in [(6,7),(13,14)]:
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

crew_member('飞行员',5.985,.975)
oval('右前整流罩',cockpit,(.358,7.871,.417),(.147,.352,.169),nose)
oval('前窗小盖',cockpit,(.36,8.032,.461),(.139,.171,.143),visor)
# Metallic bands and subtly different patina on the two exposed aft fairings.
bronze=finish('18 | 烧蚀棕','736e72',.41,.76)
pewter=finish('19 | 银灰色','9f9da1',.36,.79)
darkmetal=finish('20 | 深钢色','494f5d',.35,.85)
def ring(name,spec,ma,n=56,lv=1):
    rows=[roundrow(1.38,y,-.063,r,r,n) for y,r in spec]
    return net(name,aft,rows,ma,paired=True,levels=lv,across=True)
ring('拉丝金属段',[(-4.875,.729),(-5.066,.733),(-5.198,.734),(-5.859,.735),
     (-6.203,.723),(-6.978,.698),(-7.519,.679),(-7.769,.666),(-7.918,.648)],
     lambda i,j:[darkmetal,pewter,bronze,bronze,metal,metal,pewter,steel][i],lv=2)
for j,(y,r) in enumerate([(-5.166,.74),(-5.261,.74),(-5.464,.742),(-5.706,.741),
                         (-5.961,.739),(-6.163,.734),(-6.814,.715),(-7.068,.705),
                         (-7.469,.691),(-7.584,.687),(-7.688,.68)]):
    ring('金属接缝 %02d'%j,[(y,r),(y-.019,r)],darkmetal if j%3 else pewter,48,0)
ring('金属内衬',[(-7.723,.658),(-7.942,.638),(-8.849,.53),(-8.897,.507)],steel)
ring('内壁',[(-8.921,.496),(-8.716,.471),(-8.384,.414),(-8.049,.308),(-8.04,.001)],shadow)
ring('窄边',[(-8.846,.54),(-8.916,.531),(-8.935,.498),(-8.838,.481)],pewter)
for i in range(3):
    y=-8.811+i*.143
    ring('暗色环带',[(y,.476-i*.024),(y+.027,.472-i*.024)],darkmetal,lv=0)
for index in range(18):
    a=pi*index/9
    rows=[]
    for y,r,width in [(-7.779,.668,.168),(-7.913,.662,.168),(-8.029,.648,.166),
                      (-8.763,.563,.168),(-8.869,.546,.168),(-8.888,.544,.167)]:
        rows.append([(1.38+(r-.016*abs(t)**6)*cos(a+t*width),y-.035*(1-t*t),
                      -.063+(r-.016*abs(t)**6)*sin(a+t*width)) for t in (-1,-.92,-.75,0,.75,.92,1)])
    petal=net('尾部饰片 %02d'%(index+1),aft,rows,
              lambda i,j:steel if j in (0,5) else darkmetal if index%3 else metal,paired=True,levels=1)
    petal.modifiers.new('饰片厚度','SOLIDIFY').thickness=.008

# Fine painted seams follow the evaluated curved surface, never a flat decal.
bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
bvh={o:BVHTree.FromObject(o,dg) for o in (body,fairing,delta,stabs,ledge)}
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



# Project the outlined callsign onto both cheeks, keeping the digits upright on either side.
def marking(digit,cy,side):
    paths={'0':[(0,0),(0,1),(.68,1),(.68,0),(0,0)],
    '5':[(.68,1),(0,1),(0,.407),(.51,.407),(.51,.165),(0,.165),(0,0),(.68,0),(.68,.572),(.17,.572),(.17,.835),(.68,.835),(.68,1)],
      '4':[(.47,0),(.47,.195),(0,.195),(0,.37),(.395,1),(.664,1),(.664,.36),(.762,.36),(.762,.195),(.664,.195),(.664,0),(.47,0)]}
    contours=[paths[digit]]
    if digit=='0':contours.append([(.177,.166),(.177,.834),(.501,.834),(.501,.166),(.177,.166)])
    if digit=='4':contours.append([(.176,.361),(.47,.361),(.47,.826),(.176,.361)])
    for c in contours:
        pts=[]
        for a,b in zip(c,c[1:]):
            for k in range(6):
                x,y=Vector(a).lerp(Vector(b),k/6)
                p=bvh[body].ray_cast((3,cy+side*(x-.347+.15*y)*.344,.372+y*.212),(-1,0,0))[0]
                if p is not None:pts.append((side*(p.x+.006),p.y,p.z))
        if pts:
            curve('机号 054',trim,pts,edge,.009,cyclic=True)
for s in (-1,1):
    for k,digit in enumerate('054'):marking(digit,4.233+s*(k-1)*.343,s)
for i in range(5):
    y=5.097-.083*i
    surface_line('舱后短线',[(.359,y),(.586-.026*i,y-.061)],[body],width=.023,paint=seal)
for i in range(8):
    y=1.204-i*.113
    surface_line('腹面槽纹',[(1.157,y),(1.848,y)],[fairing],False,.031,steel)
    surface_line('腹面亮边',[(1.157,y-.041),(1.848,y-.041)],[fairing],False,.009,edge)
for upper in (True,False):
    for label,pts,parts,width in [
        ('前缘接缝',[(2.841,.53),(6.515,-2.991),(7.02,-3.264)],[delta],.009),
        ('翼面分界',[(2.97,-4.3),(4.67,-4.25),(5.255,-4.236),(6.893,-4.88)],[delta],.011),
        ('分段线',[(5.255,-4.236),(5.493,-5.451)],[delta],.011),
        ('边条分界',[(1.214,4.19),(2.141,2.61),(2.625,1.019)],[ledge],.01),
        ('平尾接缝',[(2.469,-5.799),(4.532,-7.926),(4.48,-8.803)],[stabs],.007),
        ('机鼻拼缝',[(0,8.51),(.607,8.51)],[body],.006),
        ('尾锥拼缝',[(0,-8.86),(.411,-8.86)],[body],.007)]:
        surface_line(label,pts,parts,upper,width)
surface_line('背部拼缝',[(0,3.97),(.471,3.82),(.597,.72),(.561,-1.74),(.411,-2.42),(0,-2.42)],[body],width=.0055)
for x,y,r in [(.39,4.435,.129),(.64,3.372,.042),(1.22,-4.234,.067),(1.869,-4.628,.053),(2.327,-3.668,.051)]:
    hit=bvh[body].ray_cast((x,y,3),(0,0,-1))[0]
    loc=bvh[fairing].ray_cast((x,y,3),(0,0,-1))[0]
    if loc and loc.z>hit.z:hit=loc
    oval('浅色小盖',trim,(x,y,hit.z-.01),(r,r*1.25,r*.29+.011),edge,True)

# Studio environment and three pre-framed views.
world=bpy.data.worlds.new('天光  |  Studio')
scene.world=world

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

hero=camera('01 · 左前上方',(-33,16,23),23.7,18)
rearview=camera('02 · 右后上方',(27,-25,23),24.9,-5)
underside=camera('03 · 机腹',(-.01,0,-36),25.9)
front=camera('04 · 正面',(0,38,1.1),17.6)
back=camera('05 · 尾部',(0,-34,-1.9),17.3)
top=camera('06 · 俯视',(0,-.001,36),25.9,90)
low=camera('07 · 仰视',(-13,30,-12),20.6,6)
scene.camera=hero
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=4 if DRAFT else 12
scene.cycles.max_bounces=5
scene.cycles.use_denoising=True
scene.render.resolution_percentage=100
scene.render.resolution_x=960 if DRAFT else 1680
scene.render.resolution_y=600 if DRAFT else 1050
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.film_transparent=True
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=-.38
scene.render.filepath='//preview.png'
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
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/(model+'.blend')),compress=True)
for cam,tag in [(hero,'hero'),(rearview,'rear'),(underside,'bottom'),(front,'front'),(back,'back'),(top,'top'),(low,'low')]:
    if 'assets-only' in sys.argv:break
    if DRAFT and tag not in ['hero','top','rear']:continue
    scene.camera=cam
    scene.render.filepath=str(HERE/f'{tag}.png')
    bpy.ops.render.render(write_still=True)
