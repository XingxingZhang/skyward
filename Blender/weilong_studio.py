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
ART = HERE.parent/'Game'/'art'
DRAFT = 'draft' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.name = '威龙  |  Skyward'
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
        pic.image=bpy.data.images.load(str(ART/f'jet0_Paint0_{texture}.png'))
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

skin=finish('01 | 云灰迷彩','747e89',.51,.19,0)
belly=finish('02 | 下表面','858f9a',.54,.16,1)
tailpaint=finish('03 | 垂尾编号','5a6470',.45,.23,2)
nose=finish('04 | 石墨灰','616d79',.4,.16)
edge=finish('05 | 浅色镶边','c7ced1',.41,.28)
metal=finish('06 | 拉丝金属','71727a',.35,.81)
steel=finish('07 | 钛灰','373944',.32,.74)
highlight=finish('08 | 亮银','b0b6bb',.28,.72)
rubber=finish('09 | 炭黑','11161c',.79,.03)
shadow=finish('10 | 暗部','080b10',.89,0)
seal=finish('11 | 接缝','303945',.55,.12)
glass=finish('12 | 烟色舱盖','738999',.108,.21)
bs=glass.node_tree.nodes.get('Principled BSDF')
bs.inputs['Transmission Weight'].default_value=.68
bs.inputs['IOR'].default_value=1.46
bs.inputs['Coat Weight'].default_value=.75
bs.inputs['Coat Roughness'].default_value=.074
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
            uv.data[li].uv=uvfn(x,y,z,po,ma) if uvfn else ((x+7.5)/15,(y+11)/22.5)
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


# One half of a longitudinal shell, with a continuous crown and a sharp chine.
# Stations use Blender coordinates. Only the outside appearance is represented.
stations=[
 (10.92,.002,-.125,-.128,-.131),(10.8,.111,-.036,-.108,-.202),
 (10.36,.368,.173,-.078,-.407),(9.68,.625,.366,-.015,-.615),
 (9.06,.752,.489,.023,-.686),(8.57,.816,.552,.054,-.71),
 (8.44,.83,.566,.062,-.714),(7.99,.873,.602,.075,-.742),
 (7.22,.917,.665,.121,-.768),(6.47,.956,.738,.153,-.797),
 (5.86,1.013,.829,.202,-.82),(5.4,1.097,.95,.237,-.856),
 (5.11,1.153,1.015,.254,-.876),(4.63,1.273,1.074,.282,-.896),
 (4.08,1.48,1.086,.272,-.91),(3.25,1.634,1.047,.24,-.932),
 (2.22,1.704,.972,.216,-.951),(.55,1.794,.861,.19,-.951),
 (-.96,1.943,.784,.181,-.944),(-2.07,1.974,.701,.148,-.93),
 (-3.48,1.962,.56,.137,-.83),(-4.76,1.93,.428,.11,-.677),
 (-6.06,1.852,.296,.103,-.48),(-7.25,1.764,.191,.076,-.314),
 (-8.35,1.632,.126,.026,-.196),(-8.64,1.541,.079,.01,-.145)]
def section(y,w,h,e,k):
    # crown, shoulder, crease, lower bevel and keel
    upper=[(0,1),(.17,.983),(.32,.942),(.50,.829),(.686,.647),
           (.82,.39),(.943,.133),(1,0)]
    lower=[(.967,.11),(.82,.565),(.691,.828),(.54,.941),(.32,.988),(0,1)]
    row=[(w*u,y,e+(h-e)*v) for u,v in upper]+[(w*u,y,e+(k-e)*v) for u,v in lower]
    if y<3.3:
        a=min(1,(3.3-y)/3.6)
        crown=[h,h+.09*max(0,1-h/.66),.71-.014*max(0,-y-3),.744-.018*max(0,-y-3),
               .64-.02*max(0,-y-3),.462-.013*max(0,-y-3),.252-.016*max(0,-y-3),e]
        for j,z in enumerate(crown):
            x,_,old=row[j]
            row[j]=(x,y,old*(1-a)+z*a)
        for j in range(8,14):
            x,_,old=row[j]
            z=[e-.13,-.527,-.789,-.914,-.94,k][j-8]
            b=min(1,max(0,(y+5)/3.65))*min(1,(3.3-y)/.95)
            row[j]=(x,y,old*(1-b)+z*b)
    return row
sections=[section(*v) for v in stations]
def hull_crease(i,j,u,v):
    if j==v==7:return .84 if i<13 else .55
    if j==v==10 and 12<i<21:return .37
    return 0
body=net('机身  |  Continuous loft',hull,sections,
         lambda i,j:nose if i<5 else skin if j<7 else belly,
         paired=True,levels=2,flip=True,crease=hull_crease)
# End patches on the closed flight pose.
for j,label in [(0,'鼻尖'),(-1,'后缘封口')]:
    row=sections[j]
    net(label,hull,[row,[(0,y,z*.012) for x,y,z in row]],nose,paired=True,flip=j==0)
body['编辑提示']='编辑半侧控制笼，保留镜像与细分即可同步两侧。'
# Sloped cheek fairings. The dark recess has its own continuous inner edge.
lip=[(.788,5.29,.226),(1.02,5.24,.319),(1.33,5.172,.395),
     (1.832,5.022,.336),(2.085,4.952,.285),(2.024,4.866,.131),
     (1.599,4.58,-.723),(1.54,4.531,-.817),(1.317,4.571,-.853),
     (.778,4.805,-.789),(.679,4.991,-.595),(.806,5.14,-.265)]
def liprow(scale,dy):
    return [(1.33+(x-1.33)*scale,y+dy,-.175+(z+.175)*scale) for x,y,z in lip]
def cheek(y,w,h,c,k):
    return [(x,y,z) for x,z in [(.68,h*.94),(.976,h),(1.31,h*.88),
          (w-.24,c+.128),(w,c),(w-.084,c-.165),(1.585,k+.169),
          (1.441,k+.012),(1.267,k-.023),(.724,k-.018),(.629,-.508),(.695,-.221)]]
rows=[liprow(.001,-.447),liprow(.827,-.311),liprow(.864,-.12),liprow(.89,-.054),
      liprow(.91,-.009),liprow(.96,.007),liprow(1,0),liprow(1.002,-.038)]
rows+=[cheek(*s) for s in [(4.14,2.08,.679,.286,-.86),(3.29,2.158,.74,.265,-.928),
 (2.13,2.248,.722,.215,-.929),(.66,2.468,.646,.186,-.913),(-.87,2.765,.579,.135,-.914),
 (-2.09,2.634,.573,.129,-.885),(-3.33,2.497,.56,.128,-.763),(-5.27,2.266,.513,.133,-.601),
 (-6.78,2.028,.412,.117,-.53),(-7.91,1.837,.271,.084,-.424)]]
def cheekmat(i,j):
    if i<3:return shadow
    if i<4:return steel
    if i<6:return edge
    return skin if j<5 else belly
fairing=net('肩部与进气口  |  Cheeks',hull,rows,cheekmat,paired=True,across=True,levels=2,
    flip=True,crease=lambda i,j,u,v:.81 if j==v and j in (4,7) else .29 if j==v and j==2 else 0)
# Curved wing skins meet at a rounded edge. The last two stations hold the tips.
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
        if j in [9,19]:return edge
        if kind=='fin':return tailpaint
        return skin if j<10 else belly
    def uv(x,y,z,p,ma):
        if kind=='fin':
            return ((-y-5)/6,1-((3.1-z)/3.4+int(p.normal.x>0))/2)
        return ((x+7.5)/15,(y+11)/22.5)
    obj=net(name,aft if kind in ['fin','ventral','boom'] else planes,rows,color,
            paired=True,across=True,cap=True,levels=2,uvfn=uv,
            crease=lambda i,j,u,v: .89 if i==u==len(rows)-1 else .72 if j==v and j in (0,9,10,19) else 0)
    if kind=='fin':
        # Offset the mirrored face by half a texture so its lettering reads forward.
        obj.modifiers[0].offset_v=.5
    return obj
delta=wing('主翼  |  Delta',[(1.21,1.86,.093,-8.282,.209),(2.21,-.18,.115,-8.18,.172),
 (2.756,-.829,.118,-8.095,.156),(4.922,-3.365,.069,-7.684,.108),
 (6.567,-5.289,.015,-7.372,.066),(6.756,-5.523,.006,-7.335,.048),
 (6.887,-5.76,.001,-7.315,.041),(6.903,-5.799,0,-7.308,.037)])
canards=wing('鸭翼  |  Canards',[(1.305,4.984,.207,1.643,.095),(1.946,4.749,.296,1.539,.099),
 (2.408,4.167,.339,1.453,.092),(3.839,2.378,.489,1.202,.057),
 (3.986,2.158,.502,1.173,.046),(4.008,2.106,.504,1.17,.042)])
wing('尾梁  |  Booms',[(1.21,-3.41,.001,-9.18,.237),(1.76,-4.49,.08,-10.097,.242),
 (2.088,-5.153,.115,-10.461,.148),(2.18,-5.412,.125,-10.434,.117),
 (2.632,-6.105,.135,-9.721,.054),(2.664,-6.23,.131,-9.637,.045)],'boom')
wing('外倾垂尾  |  Fins',[(1.745,-5.374,.021,-9.402,.109),(1.983,-5.977,.496,-9.455,.115),
 (2.466,-7.147,1.503,-9.607,.091),(2.96,-8.307,2.557,-9.729,.064),
 (3.044,-8.571,2.73,-9.632,.044),(3.068,-8.63,2.776,-9.592,.033)],'fin')
wing('腹鳍  |  Lower fins',[(1.751,-5.922,.045,-9.096,.091),(1.91,-6.531,-.272,-9.131,.076),
 (2.39,-8.386,-1.211,-9.232,.037),(2.415,-8.477,-1.237,-9.219,.029)],'ventral')
oval('垂尾根部',aft,(1.858,-7.227,.201),(.249,2.169,.225),skin,True)
for i,(x,y) in enumerate([(2.995,-7.222),(5.316,-6.822)]):
    oval('翼下整流罩 '+str(i+1),planes,(x,y,-.105),(.148,.754,.148),nose,True)
oval('左翼灯',trim,(-6.892,-6.033,.002),(.036,.144,.039),red)
oval('右翼灯',trim,(6.892,-6.033,.002),(.036,.144,.039),green)


# The canopy is two thin glazed panels with a separate curved frame.
frames=[(8.15,.054,.59,.634),(8.019,.155,.598,.726),(7.836,.256,.608,.857),
 (7.433,.398,.633,1.143),(7.116,.458,.653,1.335),(6.973,.478,.66,1.399),
 (6.933,.485,.662,1.419),(6.876,.495,.669,1.44),(6.689,.528,.688,1.515),
 (6.319,.553,.723,1.563),(6.03,.541,.746,1.537),(5.692,.521,.797,1.471),
 (5.353,.482,.865,1.331),(5.004,.411,.937,1.178),(4.811,.315,.976,1.106),
 (4.573,.16,1.006,1.066)]
def arch(frame,delta=0):
    y,w,z,h=frame
    return [((w+delta)*sin(t*pi/32),y,z+(h-z+delta)*cos(t*pi/32)) for t in range(-16,17)]
hood=[arch(f) for f in frames]
can=net('整体透明舱盖  |  Glazing',cockpit,hood,lambda i,j:glass if i<13 else nose,flip=True,levels=2)
wall=can.modifiers.new('玻璃厚度','SOLIDIFY')
wall.thickness=.009
for i,j in [(6,7),(13,14)]:
    net('弧形窗框',cockpit,[arch(f,.014) for f in frames[i:j+1]],steel,levels=2,flip=True)
    curve('窗框压条',cockpit,arch(frames[i],.019),metal,.008)
sill=[[(w-.011,y,z+.051),(w+.03,y,z+.015),(w+.066,y,z-.016),
       (w+.099,y,z-.102),(w+.116,y,z-.159)] for y,w,z,h in frames]
net('座舱底框  |  Sill',cockpit,sill,lambda i,j:seal if j<2 else nose,levels=2,paired=True,flip=True)
curve('橡胶密封条',cockpit,[(w,y,z+.016) for y,w,z,h in frames],rubber,.016,True)
net('座舱底板',cockpit,[[(-w,y,z+.018),(0,y,z+.055),(w,y,z+.018)] for y,w,z,h in frames],
    rubber,levels=1,flip=True)
block('靠背',cockpit,(0,5.947,1.017),(.533,.207,.643),rubber,.055,-.17)
block('头枕',cockpit,(0,5.892,1.251),(.356,.273,.271),seal,.059,-.17)
block('仪表罩',cockpit,(0,7.193,.831),(.541,.494,.304),rubber,.073)
block('内饰',cockpit,(0,6.92,.857),(.405,.039,.166),visor,.015,-.2)
oval('飞行服',cockpit,(0,6.282,.91),(.335,.281,.287),suit)
oval('飞行头盔',cockpit,(0,6.369,1.242),(.186,.209,.202),helmet)
oval('遮光镜',cockpit,(0,6.495,1.25),(.179,.149,.104),visor)
oval('耳罩',cockpit,(.168,6.393,1.208),(.039,.095,.095),seal,True)
oval('面罩',cockpit,(0,6.537,1.156),(.106,.104,.097),rubber)
curve('肩带',cockpit,[(.139,6.108,1.13),(.179,6.314,1.137),(.17,6.487,1.062),(.115,6.563,.962)],seal,.03,True)
oval('机鼻下方整流罩',hull,(0,8.08,-.685),(.16,.369,.159),nose)
oval('深色覆面',trim,(0,8.159,-.778),(.129,.18,.082),visor)
# Recessed pinstripe at the radome break and small contrasting surface accents.
curve('机头接缝',trim,[(x*1.002,y,z*1.002) for x,y,z in sections[5]],seal,.011,True)
for k,(x,y,z) in enumerate([(.63,7.884,.414),(.703,7.327,.392)]):
    oval('银灰标贴 '+str(k+1),trim,(x,y,z),(.018,.076,.028),highlight,True)
for y in (6.877,6.729,6.575,6.418,6.262,6.102,5.948,5.792,5.637):
    f=min(frames,key=lambda v:abs(v[0]-y))
    oval('窗沿铆钉',trim,(f[1]+.047,y,f[2]-.009),(.009,.013,.012),highlight,True)

# Layered tail collars, contrasting overlapping segments and fine inner rings.
def ring(name,spec,ma,n=64,flip=False,lv=1):
    rows=[[(.895+r*cos(a*2*pi/n),y,-.05+r*sin(a*2*pi/n)) for a in range(n)] for y,r in spec]
    return net(name,aft,rows,ma,paired=True,levels=lv,flip=flip,across=True)
ring('机尾双曲面',[(-3.05,.458),(-4.593,.661),(-6.49,.716),(-7.445,.702),
                  (-8.385,.684),(-8.655,.682)],belly,lv=2)
ring('金属过渡环',[(-8.472,.688),(-8.613,.699),(-8.684,.691),(-9.08,.678),
                 (-9.179,.661),(-9.88,.53),(-9.941,.536)],steel)
ring('拉丝环带',[(-8.684,.693),(-8.714,.703),(-8.747,.704),(-9.017,.696),(-9.059,.686)],metal)
for j in range(3):
    y=-8.755-.121*j
    ring('环形接缝 '+str(j),[(y,.705-.003*j),(y-.016,.705-.003*j)],steel,lv=0)
ring('内壁',[(-9.954,.514),(-9.77,.495),(-9.478,.463),(-9.156,.326),(-9.12,.001)],shadow,flip=False)
ring('内衬环',[(-9.883,.562),(-9.97,.548),(-9.972,.51),(-9.909,.499)],highlight)
for j in range(3):
    y=-9.864+j*.13
    ring('暗色环带',[(y,.491-j*.012),(y+.03,.485-j*.012)],steel,flip=False,lv=0)
for index in range(20):
    a=pi*index/10
    rows=[]
    for y,r,w in [(-9.041,.696,.145),(-9.076,.695,.149),(-9.205,.689,.152),
                  (-9.723,.599,.155),(-9.899,.566,.155),(-9.919,.562,.155)]:
        row=[]
        for t in [-1,-.925,-.741,0,.741,.925,1]:
            radius=r-.011*abs(t)**5
            row.append((.895+radius*cos(a+t*w),y-.033*(1-t*t),-.05+radius*sin(a+t*w)))
        rows.append(row)
    petal=net('尾部饰片 %02d'%(index+1),aft,rows,
              lambda i,j:steel if j in (0,5) else metal,paired=True,levels=1,flip=False)
    petal.modifiers.new('薄板厚度','SOLIDIFY').thickness=.009

# Fine painted seams follow the evaluated curved surface, never a flat decal.
bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
bvh={o:BVHTree.FromObject(o,dg) for o in (body,fairing,delta,canards)}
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
surface_line('机腹中缝',[(0,2.643),(0,-2.12)],[body],False,.014,seal,False)
surface_line('腹部折线',[(1.036,2.484),(1.154,2.286),(1.14,-1.917),(.86,-2.13)],
             [body,fairing],False,.009)
surface_line('翼面横缝',[(2.586,-6.925),(6.648,-6.201)],[delta],width=.011)
for i in (2.957,4.779,6.341):
    y=-7.411+.182*i
    surface_line('翼面纵缝',[(i,y),(i+.161,y-.795)],[delta],width=.009)
surface_line('翼根嵌条',[(2.422,-.868),(2.678,-2.061),(2.665,-6.911)],[delta,fairing],width=.008)
surface_line('前翼拼缝',[(2.161,1.838),(3.747,1.535)],[canards],width=.007)
surface_line('背部蒙皮分界',[(.282,4.696),(.64,4.319),(.898,3.90),(.898,1.712),(1.118,1.339)],
             [body,fairing],width=.006)
surface_line('机背轮廓',[(.368,-2.929),(.316,-4.432),(.185,-4.711),(.147,-7.746)],[body],width=.006)
for i in range(5):
    surface_line('机背灰色格栅',[(.547,-3.313-.085*i),(.924,-3.387-.085*i)],[body],width=.016)
for x,y in [(.744,5.156),(.946,2.727),(1.021,-2.029),(1.307,-4.974),(2.741,-4.242)]:
    surface_line('浅色小标',[(x,y),(x+.114,y)],[body,fairing,delta],width=.024,paint=edge)
    for i in (0,1):
        surface_line('深色小标',[(x,y-.066-.041*i),(x+.147-.045*i,y-.066-.041*i)],
                     [body,fairing,delta],width=.009)
# Rounded end under the tail, tucked between the two exhaust collars.
oval('尾部中央收口',aft,(0,-8.551,-.038),(.57,.268,.146),nose)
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
hero=camera('01 · 左前上方',(-30,15,26),25.5,24)
rearview=camera('02 · 右后上方',(24,-26,14),25,0)
underside=camera('03 · 机腹',(-.01,0,-36),25)
front=camera('04 · 正面',(0,38,2.7),18)
back=camera('05 · 尾部',(1.2,-34,2.3),17)
scene.camera=hero
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=4 if DRAFT else 20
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
scene.render.filepath='//J20.png'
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
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'J-20.blend'),compress=True)
    # Convert the fine curve overlays only in memory for glTF.
    for item in list(bpy.data.objects):
        if item.type=='CURVE':
            item.select_set(True)
            bpy.context.view_layer.objects.active=item
    if bpy.context.selected_objects:
        bpy.ops.object.convert(target='MESH')
    bpy.ops.export_scene.gltf(filepath=str(HERE/'J-20.glb'),export_format='GLB',export_apply=True,
        export_lights=False,export_cameras=False,export_materials='EXPORT',export_yup=True)
for cam,tag in [(hero,'hero'),(rearview,'rear'),(underside,'bottom'),(front,'front'),(back,'back')]:
    if DRAFT and tag!='hero':continue
    scene.camera=cam
    scene.render.filepath=str(HERE/f'{tag}.png')
    bpy.ops.render.render(write_still=True)
