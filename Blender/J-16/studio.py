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
scene.name = '潜龙  |  Skyward'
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
        pic.image=bpy.data.images.load(str(ART/f'Paint2_{texture}.png'))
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

skin=finish('01 | 深海灰','747e89',.51,.19,0)
belly=finish('02 | 下表面','858f9a',.54,.16,1)
tailpaint=finish('03 | 垂尾编号','5a6470',.45,.23,2)
nose=finish('04 | 石墨灰','75869b',.4,.16)
edge=finish('05 | 浅色镶边','8896a4',.41,.28)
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
        if kind=='stabilizer' and i>=len(rows)-3:return nose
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


# Central loft, soft rounded nose, raised spine and broad blended shoulders.
# The centre of the mesh is the aircraft datum used by the flight scene.
profiles=[
 (11.434,.004,-.342,-.345,-.349),(11.33,.066,-.289,-.329,-.375),
 (11.01,.205,-.104,-.286,-.478),(10.557,.366,.087,-.212,-.597),
 (9.994,.507,.252,-.159,-.677),(9.38,.587,.361,-.104,-.711),
 (8.726,.638,.43,-.061,-.72),(8.614,.651,.447,-.047,-.726),
 (8.169,.687,.516,-.012,-.733),(7.716,.716,.569,.039,-.744),
 (7.122,.765,.585,.074,-.729),(6.595,.839,.594,.103,-.684),
 (5.971,.947,.627,.131,-.631),(5.161,1.098,.71,.166,-.558),
 (4.66,1.169,.771,.184,-.48),(4.267,1.238,.889,.181,-.415),
 (3.925,1.303,1.068,.175,-.38),(3.532,1.396,1.137,.165,-.353),
 (2.818,1.561,1.091,.147,-.323),(2.078,1.778,.997,.138,-.294),
 (1.277,2.103,.911,.132,-.277),(1.085,2.137,.888,.127,-.269),
 (.759,2.127,.857,.125,-.249),(.288,2.099,.843,.123,-.219),
 (-.127,2.302,.804,.125,-.208),(-1.296,2.488,.709,.121,-.189),
 (-2.48,2.442,.611,.118,-.17),(-3.428,2.374,.556,.102,-.151),
 (-4.024,2.331,.519,.087,-.146),(-4.681,2.241,.487,.081,-.136),
 (-5.002,2.111,.458,.068,-.134),(-5.39,1.926,.416,.047,-.128)]
def section(y,w,h,e,k):
    row=[]
    nose_x=[0,.18,.345,.497,.656,.781,.894,.974,1]
    nose_z=[1,.986,.939,.866,.757,.625,.449,.227,0]
    flat_x=[0,.216,.375,.53,.727,1.022,1.336,1.804,2.13]
    flat_z=[1,.958,.827,.581,.367,.229,.151,.091,0]
    t=min(1,max(0,(7.813-y)/3.17))
    for i,(u,v) in enumerate(zip(nose_x,nose_z)):
        x=w*(u*(1-t)+flat_x[i]/2.13*t)
        z=e+(h-e)*(v*(1-t)+flat_z[i]*t)
        if y<.6:
            a=min(1,(.6-y)/3.5)
            crest=[h,h*.968,h*.735,h*.59,.343,.436,.423,.29,e]
            z+=(crest[i]-z)*a
        row.append((x,y,z))
    for x,v in [(.984,.193),(.928,.397),(.764,.675),(.61,.821),(.45,.918),(.223,.986),(0,1)]:
        d=v*(1-t)+min(1,(1-x)*2.93)*t
        # A narrow lower spine joins the two intake shoulders.
        tuck=min(1,max(0,(4.27-y)/1.48),max(0,(y+1.41)/1.82))
        z=e+(k-e)*d
        z+=(max(z,-.043)-z)*tuck*min(1,max(0,(w*x-.473)/.244))
        row.append((w*x,y,z))
    return row
sections=[section(*s) for s in profiles]
body=net('机身  |  Rounded loft',hull,sections,lambda i,j:nose if i<6 else skin if j<8 else belly,
         paired=True,flip=True,levels=2,crease=lambda i,j,u,v:.78 if j==v==8 and 12<=i<=29 else 0)
for i,label in [(0,'鼻尖'),(-1,'后部收口')]:
    row=sections[i]
    net(label,hull,[row,[(0,y,.123 if i else -.345) for x,y,z in row]],nose,paired=True,flip=i==0)
curve('机头拼缝',trim,[(x*1.002,y,z*1.002) for x,y,z in sections[6]],seal,.008,True)

# Tapered box-shaped recesses under the wing shoulders, blending into the two nacelles.
def nacelle_row(cx,y,z,w,h,power=1.,slope=0):
    def sgn(v):return (-1 if v<0 else 1)*abs(v)**power
    return [(cx+w*sgn(cos(a*pi/16)),y+slope*sgn(sin(a*pi/16)),z+h*sgn(sin(a*pi/16))) for a in range(32)]
lip=[(1.394,1.604,-.587,.023,.021,.9,.019),
     (1.394,1.921,-.587,.503,.422,.33,.471),
     (1.394,2.047,-.587,.548,.461,.244,.541),
     (1.394,2.118,-.587,.578,.491,.233,.559),
     (1.394,2.151,-.587,.61,.521,.228,.565),
     (1.394,2.143,-.587,.643,.551,.232,.568),
     (1.394,2.073,-.587,.646,.557,.241,.562),
     (1.398,1.574,-.573,.658,.59,.264,.504),
     (1.42,.497,-.502,.692,.693,.33,.264),
     (1.426,-.769,-.383,.716,.775,.432,.157),
     (1.413,-2.185,-.306,.745,.769,.66,0),
     (1.387,-3.475,-.263,.756,.742,.853,0),
     (1.364,-4.799,-.235,.72,.705,.969,0),
     (1.36,-5.082,-.228,.709,.702,1.,0),
     (1.36,-5.24,-.221,.706,.694,1.,0)]
def ductmat(i,j):
    if i<2:return shadow
    if i==2:return steel
    if i in (3,4):return edge
    return belly if j>=16 or i<8 else skin
fairing=net('肩部与进气口  |  Paired nacelles',hull,[nacelle_row(*r) for r in lip],ductmat,
            paired=True,levels=2,across=True)
# Main panels and clipped stabilisers carry a subtle droop towards the tips.
delta=wing('主翼  |  Swept panels',[(1.344,1.443,.112,-4.227,.196),
 (2.081,.83,.119,-4.47,.181),(2.319,.626,.12,-4.521,.177),
 (3.91,-.741,.076,-4.971,.143),(5.602,-2.21,.044,-5.421,.103),
 (7.402,-3.777,-.019,-5.911,.066),(7.611,-3.966,-.022,-5.974,.048),
 (7.635,-3.998,-.023,-5.98,.04)])
stabs=wing('平尾  |  Clipped tailplanes',[(1.611,-4.986,-.037,-8.193,.135),
 (2.009,-5.381,-.054,-8.929,.137),(2.182,-5.576,-.072,-9.077,.123),
 (3.818,-7.124,-.131,-9.167,.103),(4.419,-7.671,-.154,-9.192,.088),
 (4.522,-7.769,-.157,-9.171,.076),(5.018,-8.248,-.186,-8.445,.047),
 (5.056,-8.29,-.189,-8.357,.033)],'stabilizer')
wing('尾梁  |  Fin fairings',[(1.797,-2.684,.008,-7.366,.147),
 (2.072,-3.454,.027,-7.423,.249),(2.216,-3.654,.039,-7.342,.261),
 (2.412,-4.129,.055,-7.123,.193),(2.465,-4.343,.051,-6.837,.125)],'boom')
wing('双垂尾  |  Upright fins',[(2.191,-3.224,.021,-7.461,.146),
 (2.199,-3.535,.238,-7.461,.145),(2.223,-4.169,1.078,-7.424,.127),
 (2.273,-5.63,3.37,-7.301,.079),(2.284,-5.792,3.583,-7.233,.056),
 (2.287,-5.839,3.633,-7.19,.047)],'fin')
wing('腹鳍  |  Lower vanes',[(2.173,-4.861,-.052,-7.172,.074),
 (2.251,-5.161,-.243,-7.201,.068),(2.623,-6.598,-1.305,-7.322,.035),
 (2.631,-6.637,-1.324,-7.319,.031)],'ventral')
oval('垂尾根部过渡',aft,(2.2,-5.505,.147),(.207,2.373,.23),skin,True)
# Sculpted wingtip housings, with complementary coloured position lights.
def roundrow(x,y,z,w,h,n=24):
    return [(x+w*cos(a*2*pi/n),y,z+h*sin(a*2*pi/n)) for a in range(n)]
net('翼尖外形  |  Rounded ends',planes,[roundrow(7.631,y,-.025,w,h) for y,w,h in
    [(-2.084,.006,.009),(-2.151,.039,.069),(-2.316,.068,.143),(-2.61,.07,.141),
     (-3.694,.059,.107),(-4.514,.052,.096),(-5.746,.048,.077),(-5.991,.041,.061),
     (-6.012,.012,.053)]],nose,paired=True,across=True,levels=2)
oval('左翼灯',trim,(-7.684,-5.309,-.025),(.036,.078,.037),red)
oval('右翼灯',trim,(7.684,-5.309,-.025),(.036,.078,.037),green)
# Long centre fairing extends beyond both metal collars, with a narrow pointed end.
spine=[(-2.91,.509,.16,.283),(-3.74,.579,.145,.366),(-4.781,.621,.119,.357),
       (-5.088,.655,.096,.371),(-6.147,.65,.098,.371),(-7.283,.633,.094,.354),
       (-8.639,.572,.086,.292),(-9.253,.498,.067,.252),(-10.278,.377,.046,.194),
       (-10.571,.357,.041,.175),(-10.659,.277,.028,.163),(-10.962,.111,.015,.095),
       (-11.157,.009,.006,.01)]
centre=net('中央尾锥  |  Tail sting',aft,[roundrow(0,y,z,w,h,40) for y,w,z,h in spine],
           lambda i,j:skin if j<20 else belly,levels=2,across=True,cap=True)
wing('尾锥侧缘',[(.255,-4.531,.107,-10.58,.071),(.376,-4.678,.088,-10.554,.065),
                  (.576,-4.849,.057,-8.893,.052),(.884,-4.928,.032,-8.204,.043)],'boom')

# Raised second seat and separately framed glazing.
frames=[(8.173,.064,.488,.526),(8.099,.181,.483,.632),(7.98,.281,.482,.743),
 (7.649,.369,.481,.985),(7.368,.417,.488,1.153),(7.221,.436,.49,1.213),
 (7.166,.442,.492,1.231),(7.102,.451,.493,1.254),(6.865,.478,.506,1.329),
 (6.476,.493,.519,1.387),(6.16,.499,.537,1.404),(6.003,.501,.551,1.415),
 (5.932,.506,.559,1.423),(5.866,.506,.56,1.434),(5.587,.521,.574,1.483),
 (5.232,.519,.599,1.494),(4.829,.505,.625,1.452),(4.61,.485,.648,1.397),
 (4.514,.47,.668,1.366),(4.438,.454,.692,1.341),(4.203,.436,.774,1.271),
 (3.874,.394,.916,1.182),(3.503,.281,1.033,1.145)]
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
crew_member('前座',6.428,1.087)
crew_member('后座',5.063,1.233)
oval('右前整流罩',cockpit,(.397,8.004,.441),(.145,.381,.157),nose)
oval('前窗小盖',cockpit,(.407,8.206,.477),(.136,.176,.143),visor)
oval('左侧深色装饰',trim,(-.557,8.014,.281),(.044,.16,.039),seal)

# Metallic bands and subtly different patina on the two exposed aft fairings.
bronze=finish('18 | 烧蚀棕','685e58',.41,.76)
pewter=finish('19 | 银灰色','8b8582',.36,.79)
darkmetal=finish('20 | 深钢色','4f535b',.35,.85)
def ring(name,spec,ma,n=56,lv=1):
    rows=[roundrow(1.36,y,-.226,r,r,n) for y,r in spec]
    return net(name,aft,rows,ma,paired=True,levels=lv,across=True)
ring('拉丝金属段',[(-4.875,.69),(-5.066,.713),(-5.198,.728),(-5.859,.735),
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
        rows.append([(1.36+(r-.016*abs(t)**6)*cos(a+t*width),y-.035*(1-t*t),
                      -.226+(r-.016*abs(t)**6)*sin(a+t*width)) for t in (-1,-.92,-.75,0,.75,.92,1)])
    petal=net('尾部饰片 %02d'%(index+1),aft,rows,
              lambda i,j:steel if j in (0,5) else darkmetal if index%3 else metal,paired=True,levels=1)
    petal.modifiers.new('饰片厚度','SOLIDIFY').thickness=.008

# Fine painted seams follow the evaluated curved surface, never a flat decal.
bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
bvh={o:BVHTree.FromObject(o,dg) for o in (body,fairing,delta,stabs,centre)}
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


# Small details follow the actual evaluated skin.
surface_line('背部框线',[(0,1.811),(.625,1.811),(.549,-.688),(.453,-1.452),(0,-1.452)],[body],width=.0055)
surface_line('边条翼前缘',[(2.121,.313),(7.578,-4.4)],[body,delta],width=.009)
surface_line('翼面拼缝',[(2.363,-3.554),(5.571,-4.837),(5.57,-5.364)],[delta],width=.011)
surface_line('外翼接缝',[(2.621,-.236),(2.621,-3.622)],[delta],width=.005)
surface_line('平尾外缘',[(4.254,-7.766),(4.379,-8.595),(4.639,-8.887)],[stabs],width=.008)
surface_line('锥体饰条',[(.166,-7.247),(.166,-9.231)],[centre],width=.009)
for i in range(12):
    y=1.229-i*.105
    surface_line('腹部格栅 %02d'%i,[(.929,y),(1.779,y)],[fairing],False,.022,seal)
    surface_line('格栅浅边 %02d'%i,[(.929,y-.031),(1.779,y-.031)],[fairing],False,.012,edge)
for y in (6.137,4.779):
    side_mark('前机身标志',[(y+.087,.297),(y-.082,.281),(y,.146),(y+.087,.297)],[body],.011)
for x,y in ((.532,2.896),(1.547,-3.756),(.743,4.523),(1.731,-3.921)):
    surface_line('白色标记',[(x,y),(x+.132,y)],[body],width=.019,paint=edge)
    surface_line('深色标记',[(x,y-.068),(x+.123,y-.068)],[body],width=.009)
side_mark('浅色包边',[(1.046,-.413),(1.681,-.493),(1.207,-.789)],[fairing],.024,seal)
for y in (3.146,3.252,3.361,3.472,3.584):
    surface_line('细格栅',[(.859,y),(.998,y-.028)],[body],width=.013,paint=seal)
hit=bvh[body].ray_cast((0,-2.02,3),(0,0,-1))[0]
oval('机背整流罩',trim,(0,-2.02,hit.z-.021),(.101,.293,.083),nose)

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
hero=camera('01 · 左前上方',(-30,15,26),26.7,25)
rearview=camera('02 · 右后上方',(-30,-16,30),27.9,-8)
underside=camera('03 · 机腹',(-.01,0,-36),27.4)
front=camera('04 · 正面',(0,38,1.1),18.9)
back=camera('05 · 尾部',(1.2,-34,2.3),19)
top=camera('06 · 俯视',(0,-.001,36),27.5,-90)
low=camera('07 · 仰视',(-14,30,-13),22.7,13)
profile=camera('08 · 双座侧面',(-36,2,3.8),26,3)
bank=camera('09 · 侧倾',(32,-16,26),28.2,-6)
scene.camera=hero
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=4 if DRAFT else 18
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
scene.view_settings.exposure=-.48
scene.render.filepath='//J16.png'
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
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'J-16.blend'),compress=True)
    # Convert the fine curve overlays only in memory for glTF.
    for item in list(bpy.data.objects):
        if item.type=='CURVE':
            item.select_set(True)
            bpy.context.view_layer.objects.active=item
    if bpy.context.selected_objects:
        bpy.ops.object.convert(target='MESH')
    # Keep the simple transmissive shader in the exchange file.
    glass.node_tree.links.new(bs.outputs[0],outnode.inputs['Surface'])
    bpy.ops.export_scene.gltf(filepath=str(HERE/'J-16.glb'),export_format='GLB',export_apply=True,
        export_lights=False,export_cameras=False,export_materials='EXPORT',export_yup=True)
    glass.node_tree.links.new(mix.outputs[0],outnode.inputs['Surface'])
for cam,tag in [(hero,'hero'),(rearview,'rear'),(underside,'bottom'),(front,'front'),(back,'back'),(top,'top'),(low,'low'),(profile,'profile'),(bank,'bank')]:
    if DRAFT and tag not in ['hero','top','rear','low','front','bottom']:continue
    scene.camera=cam
    scene.render.filepath=str(HERE/f'{tag}.png')
    bpy.ops.render.render(write_still=True)
