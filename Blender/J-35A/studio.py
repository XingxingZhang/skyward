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
scene.name = '苍鹰  |  Skyward'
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
        pic.image=bpy.data.images.load(str(ART/f'Paint1_{texture}.png'))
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

skin=finish('01 | 雾蓝灰','747e89',.51,.19,0)
belly=finish('02 | 下表面','858f9a',.54,.16,1)
tailpaint=finish('03 | 垂尾编号','5a6470',.45,.23,2)
nose=finish('04 | 石墨灰','99a3b6',.4,.16)
edge=finish('05 | 浅色镶边','98a6b6',.41,.28)
metal=finish('06 | 拉丝金属','71727a',.35,.81)
steel=finish('07 | 钛灰','373944',.32,.74)
highlight=finish('08 | 亮银','b0b6bb',.28,.72)
rubber=finish('09 | 炭黑','11161c',.79,.03)
shadow=finish('10 | 暗部','080b10',.89,0)
seal=finish('11 | 接缝','303945',.55,.12)
glass=finish('12 | 烟色舱盖','698ca9',.084,.1)
bs=glass.node_tree.nodes.get('Principled BSDF')
bs.inputs['Transmission Weight'].default_value=.84
bs.inputs['IOR'].default_value=1.46
bs.inputs['Coat Weight'].default_value=.36
bs.inputs['Coat Roughness'].default_value=.074
# Keep some sky reflection but let the cockpit read through the tinted shell.
clear=glass.node_tree.nodes.new('ShaderNodeBsdfTransparent')
clear.location=(-20,-390)
clear.inputs[0].default_value=(.83,.9,.98,1)
mix=glass.node_tree.nodes.new('ShaderNodeMixShader')
mix.location=(390,120)
outnode=glass.node_tree.nodes.get('Material Output')
outnode.location=(645,120)
mix.inputs[0].default_value=.54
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
            return ((-y-3)/6,1-((3.6-z)/4+int(p.normal.x>0))/2)
        return ((x+7.5)/15,(y+11)/22.5)
    obj=net(name,aft if kind in ['fin','ventral','boom'] else planes,rows,color,
            paired=True,across=True,cap=True,levels=2,uvfn=uv,
            crease=lambda i,j,u,v: .89 if i==u==len(rows)-1 else .72 if j==v and j in (0,9,10,19) else 0)
    if kind=='fin':
        # Offset the mirrored face by half a texture so its lettering reads forward.
        obj.modifiers[0].offset_v=.5
    else:
        obj.modifiers[0].use_mirror_u=True
    return obj

# Continuous fuselage, from the faceted nose through the broad back.
# Each cage row describes one side. Y points forward in the Blender scene.
profiles=[
 (9.29,.004,.021,.019,.016),(9.16,.104,.074,.03,-.049),
 (8.82,.302,.176,.042,-.231),(8.216,.506,.329,.061,-.457),
 (7.88,.579,.377,.082,-.538),(7.75,.596,.399,.088,-.566),
 (7.206,.681,.506,.099,-.645),(6.68,.733,.542,.109,-.686),
 (6.112,.777,.583,.128,-.716),(5.457,.832,.621,.142,-.752),
 (4.693,.914,.695,.166,-.791),(4.291,.978,.761,.199,-.82),
 (3.88,1.089,.898,.224,-.844),(3.437,1.207,1.006,.243,-.871),
 (2.834,1.371,1.074,.225,-.894),(2.22,1.54,1.058,.201,-.94),
 (1.165,1.649,.951,.173,-.944),(.039,1.762,.83,.159,-.949),
 (-1.11,1.844,.688,.123,-.951),(-2.198,1.912,.542,.132,-.919),
 (-3.13,1.862,.452,.12,-.797),(-4.215,1.742,.39,.13,-.628),
 (-5.368,1.648,.316,.136,-.449),(-6.115,1.532,.236,.122,-.359),
 (-6.653,1.392,.149,.078,-.259),(-6.928,1.315,.114,.019,-.195)]
def section(y,w,h,e,k):
    upper=[(0,1),(.178,.983),(.333,.932),(.526,.81),(.713,.552),(.867,.23),(.958,.066),(1,0)]
    lower=[(.96,.115),(.786,.629),(.637,.809),(.49,.934),(.263,.99),(0,1)]
    row=[(x*w,y,e+v*(h-e)) for x,v in upper]+[(x*w,y,e+v*(k-e)) for x,v in lower]
    a=min(1,max(0,(4.31-y)/4.26))
    crown=[h,h*.93+.046,.736-.031*max(0,-y-2),.752-.029*max(0,-y-2),
           .626-.031*max(0,-y-2),.411-.034*max(0,-y-2),.214-.019*max(0,-y-2),e]
    for j,z in enumerate(crown):
        x,_,old=row[j]
        row[j]=(x,y,old+(z-old)*a)
    b=min(1,max(0,(3.691-y)/1.33),max(0,(y+4.188)/2.19))
    for j,z in enumerate([-.061,-.782,-.941,-.945,-.949,-.951],8):
        x,_,old=row[j]
        row[j]=(x,y,old+(z-old)*b)
    return row
sections=[section(*p) for p in profiles]
body=net('机身  |  J-35A',hull,sections,lambda i,j:nose if i<4 else skin if j<7 else belly,
         paired=True,levels=2,flip=True,crease=lambda i,j,u,v:.87 if j==v==7 else .38 if j==v==10 else 0)
for ix,label in [(0,'机鼻尖端'),(-1,'机尾收口')]:
    row=sections[ix]
    net(label,hull,[row,[(0,y,z*.015) for x,y,z in row]],nose,paired=True,flip=ix==0)
curve('机鼻拼缝',trim,[(x,y,z) for x,y,z in sections[4]],seal,.007,True)

# Angular upper shoulders flare above the darker recessed side faces.
rim=[(.794,3.581,.225),(.982,3.624,.31),(1.229,3.746,.335),
     (1.592,3.978,.318),(1.725,4.051,.288),(1.689,3.972,.133),
     (1.325,3.441,-.716),(1.257,3.368,-.816),(1.11,3.366,-.833),
     (.597,3.596,-.76),(.577,3.614,-.535),(.785,3.545,-.274)]
def loop(k,dy):
    return [(1.181+(x-1.181)*k,y+dy,-.187+(z+.187)*k) for x,y,z in rim]
def shoulder(y,w,c,e,k):
    return [(x,y,z) for x,z in [(.437,c*.984),(.713,c),(1.155,c*.907),
      (w-.151,e+.162),(w,e),(w-.038,e-.138),(1.414,k+.155),
      (1.29,k+.022),(1.077,k-.007),(.711,k+.023),(.51,-.492),(.55,-.198)]]
side=[loop(.002,-.725),loop(.821,-.396),loop(.872,-.107),loop(.93,-.014),
      loop(.963,.008),loop(1,0),loop(1.002,-.041)]
side += [shoulder(*s) for s in [
 (3.205,1.789,.51,.243,-.861),(2.51,1.852,.616,.209,-.901),
 (1.61,1.928,.679,.177,-.933),(.679,2.012,.709,.166,-.94),
 (-.632,2.091,.741,.143,-.94),(-1.904,2.094,.73,.139,-.913),
 (-3.32,1.995,.674,.133,-.749),(-4.59,1.819,.631,.128,-.667),
 (-5.793,1.609,.566,.114,-.556),(-6.384,1.481,.497,.082,-.466),
 (-6.785,1.387,.385,.056,-.353)]]
def sidepaint(i,j):
    if i<2:return shadow
    if i==2:return steel
    if i<5:return nose
    return skin if j<5 else belly
fairing=net('肩部与进气口  |  Shoulders',hull,side,sidepaint,across=True,paired=True,
            levels=2,flip=True,crease=lambda i,j,u,v:.87 if j==v and j in (4,7) else .31 if j==v==3 else 0)
# Trapezoidal main planes and the separate swept tailplanes.
delta=wing('主翼  |  Trapezoid',[(1.224,1.39,.103,-5.912,.202),(1.994,.729,.113,-5.725,.171),
 (2.665,.15,.103,-5.571,.147),(4.354,-1.291,.083,-5.223,.112),
 (5.979,-2.675,.04,-4.873,.082),(6.71,-3.29,.02,-4.724,.067),
 (6.842,-3.404,.01,-4.686,.049),(6.859,-3.44,.008,-4.676,.041)])
stabs=wing('平尾  |  Tailplanes',[(1.321,-5.235,.012,-8.943,.144),
 (1.538,-5.359,.031,-9.338,.14),(1.623,-5.429,.032,-9.323,.138),
 (2.537,-6.26,.021,-9.151,.108),(4.213,-7.633,-.015,-8.815,.074),
 (4.398,-7.795,-.018,-8.778,.048),(4.415,-7.832,-.018,-8.756,.041)])
wing('尾梁  |  Booms',[(1.019,-3.39,.101,-7.304,.218),(1.379,-3.925,.102,-7.892,.241),
 (1.637,-4.243,.11,-8.073,.207),(1.941,-4.912,.069,-7.801,.101),
 (2.132,-5.14,.06,-7.674,.063)],'boom')
wing('外倾垂尾  |  Canted fins',[(1.633,-3.507,.161,-6.895,.126),
 (1.737,-3.837,.458,-7.031,.128),(2.324,-5.505,1.869,-7.855,.098),
 (2.685,-6.532,2.688,-8.179,.062),(2.784,-6.851,2.92,-8.028,.044),
 (2.821,-6.973,2.984,-7.815,.035)],'fin')
oval('垂尾底座',aft,(1.548,-5.63,.227),(.238,1.87,.278),skin,True)
for i,x in enumerate((2.524,4.341,5.977)):
    oval('下翼面整流罩 '+str(i),planes,(x,-5.296+.209*(x-2.524),-.066),(.084,.416,.093),belly,True)
oval('左翼灯',trim,(-6.836,-4.192,.002),(.038,.103,.044),red)
oval('右翼灯',trim,(6.836,-4.192,.002),(.038,.103,.044),green)
oval('背部灯',trim,(0,3.019,1.063),(.044,.097,.052),red)

oval('尾部中央整流罩',aft,(0,-6.668,-.041),(.173,.959,.22),skin)


# The forward canopy has a narrow glazing bar and a tapered, V-shaped rear rim.
frames=[(7.104,.062,.483,.511),(7.008,.206,.473,.592),(6.889,.327,.47,.686),
 (6.74,.406,.466,.79),(6.512,.486,.46,.957),(6.32,.529,.473,1.091),
 (6.265,.536,.481,1.114),(6.22,.54,.487,1.142),(6.021,.566,.485,1.22),
 (5.757,.586,.494,1.273),(5.426,.581,.51,1.294),(5.108,.557,.542,1.261),
 (4.787,.508,.595,1.189),(4.616,.474,.655,1.116),(4.473,.343,.698,1.064),
 (4.287,.022,.796,1.013)]
def arch(frame,delta=0):
    y,w,z,h=frame
    return [((w+delta)*sin(t*pi/32),y,z+(h-z+delta)*cos(t*pi/32)) for t in range(-16,17)]
hood=[arch(f) for f in frames]
can=net('整体透明舱盖  |  Glazing',cockpit,hood,lambda i,j:glass if i<14 else skin,flip=True,levels=2)
wall=can.modifiers.new('玻璃厚度','SOLIDIFY')
wall.thickness=.009
for i,j in [(6,7),(14,15)]:
    net('弧形窗框',cockpit,[arch(f,.014) for f in frames[i:j+1]],steel,levels=2,flip=True)
    curve('窗框压条',cockpit,arch(frames[i],.019),metal,.008)
sill=[[(w-.011,y,z+.051),(w+.03,y,z+.015),(w+.066,y,z-.016),
       (w+.099,y,z-.102),(w+.116,y,z-.159)] for y,w,z,h in frames]
net('座舱底框  |  Sill',cockpit,sill,lambda i,j:seal if j<2 else nose,levels=2,paired=True,flip=True)
curve('橡胶密封条',cockpit,[(w,y,z+.016) for y,w,z,h in frames],rubber,.016,True)
net('座舱底板',cockpit,[[(-w,y,z+.018),(0,y,z+.055),(w,y,z+.018)] for y,w,z,h in frames],
    rubber,levels=1,flip=True)

block('靠背',cockpit,(0,5.199,.813),(.557,.233,.584),rubber,.055,-.19)
block('头枕',cockpit,(0,5.167,1.035),(.344,.237,.241),seal,.052,-.16)
block('仪表罩',cockpit,(0,6.323,.666),(.623,.447,.216),rubber,.058)
block('显示屏',cockpit,(0,6.171,.79),(.234,.036,.121),visor,.008,-.21)
oval('飞行服',cockpit,(0,5.599,.737),(.347,.24,.215),suit)
oval('飞行头盔',cockpit,(0,5.644,1.008),(.175,.191,.189),helmet)
oval('遮光镜',cockpit,(0,5.769,1.013),(.176,.124,.098),visor)
oval('耳罩',cockpit,(.162,5.597,.991),(.037,.092,.091),seal,True)
oval('面罩',cockpit,(0,5.803,.916),(.103,.095,.092),rubber)
curve('肩带',cockpit,[(.137,5.424,.917),(.171,5.581,.914),(.166,5.709,.864),(.127,5.791,.801)],seal,.027,True)
oval('机鼻下方整流罩',hull,(0,7.419,-.604),(.145,.297,.128),nose)
oval('深色覆面',trim,(0,7.509,-.674),(.117,.142,.067),visor)
# Layered tail collars, contrasting overlapping segments and fine inner rings.
def ring(name,spec,ma,n=64,flip=False,lv=1):
    rows=[[(.752+.853*r*cos(a*2*pi/n),-8.03+(y+9.94)*.895,-.05+.853*r*sin(a*2*pi/n)) for a in range(n)] for y,r in spec]
    return net(name,aft,rows,ma,paired=True,levels=lv,flip=flip,across=True)
ring('机尾双曲面',[(-3.05,.458),(-4.593,.661),(-6.49,.716),(-7.445,.702),
                  (-8.385,.699),(-8.724,.699)],belly,lv=2)
ring('灰色收口',[(-7.674,.72),(-8.2,.738),(-8.648,.719),(-8.729,.709)],nose,lv=2)
ring('金属过渡环',[(-8.264,.691),(-8.613,.698),(-8.684,.691),(-9.08,.678),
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
            row.append((.752+.853*radius*cos(a+t*w),-8.03+(y+9.94)*.895-.027*(1-t*t),-.05+.853*radius*sin(a+t*w)))
        rows.append(row)
    petal=net('尾部饰片 %02d'%(index+1),aft,rows,
              lambda i,j:steel if j in (0,5) else metal,paired=True,levels=1,flip=False)
    petal.modifiers.new('薄板厚度','SOLIDIFY').thickness=.009

# Fine painted seams follow the evaluated curved surface, never a flat decal.
bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
bvh={o:BVHTree.FromObject(o,dg) for o in (body,fairing,delta,stabs)}
# Fit small raised details and outline markings to the evaluated curvature.
for x,y in [(1.482,2.834)]:
    hit=bvh[fairing].ray_cast((x,y,3),(0,0,-1))[0]
    oval('肩部小整流片',hull,(x,y,hit.z-.053),(.082,.315,.088),skin,True)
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
cy,cz=5.848,-.157
side_mark('机身星徽',[(cy+sin(j*pi/5)*(.163 if j%2==0 else .062),
                     cz+cos(j*pi/5)*(.163 if j%2==0 else .062)) for j in range(11)],[body],.007)
for sign in (-1,1):
    side_mark('机徽条带',[(cy+sign*.166,cz+.045),(cy+sign*.419,cz+.045),
                          (cy+sign*.419,cz-.045),(cy+sign*.122,cz-.045)],[body],.006)
side_mark('浅灰折线',[(3.836,.189),(3.176,-.179),(3.565,-.432)],[fairing],.026,nose)
side_mark('肩部短线',[(2.99,.095),(2.513,.09)],[fairing],.013,edge)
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

surface_line('机腹中缝',[(0,2.076),(0,-2.73)],[body],False,.009,seal,False)
surface_line('翼面横缝',[(2.187,-4.872),(5.961,-4.107)],[delta],width=.009)
for x,y in [(4.36,-4.432),(5.971,-4.12)]:
    surface_line('翼面拼缝',[(x,y),(x,y-.721)],[delta],width=.008)
surface_line('平尾接缝',[(2.23,-8.699),(4.265,-8.291)],[stabs],width=.006)
surface_line('前缘分界',[(2.118,.374),(6.774,-3.605)],[delta],width=.005)
surface_line('肩部接缝',[(1.048,3.544),(1.582,3.891),(1.683,3.561)],[fairing],width=.01,paint=edge)
for y in (2.63,2.523,-4.943,-5.156):
    surface_line('背部饰条',[(0,y),(.107,y)],[body],width=.019,paint=metal)
for xy in [(.793,4.575),(.499,2.874),(1.319,-3.214),(.789,-4.762)]:
    x,y=xy
    surface_line('浅色标记',[(x,y),(x+.102,y)],[body,fairing],width=.019,paint=edge)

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
hero=camera('01 · 左前上方',(-30,18,21),23.3,22)
rearview=camera('02 · 右后上方',(24,-26,14),23.2,0)
underside=camera('03 · 机腹',(-.01,0,-36),24.6)
front=camera('04 · 正面',(0,38,1.1),18)
back=camera('05 · 尾部',(1.2,-34,2.3),17)
top=camera('06 · 俯视',(0,-.001,36),24.8,-90)
low=camera('07 · 仰视',(-11,30,-12),19.2,6)
scene.camera=hero
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=5 if DRAFT else 18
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
scene.render.filepath='//J35A.png'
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
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'J-35A.blend'),compress=True)
    # Convert the fine curve overlays only in memory for glTF.
    for item in list(bpy.data.objects):
        if item.type=='CURVE':
            item.select_set(True)
            bpy.context.view_layer.objects.active=item
    if bpy.context.selected_objects:
        bpy.ops.object.convert(target='MESH')
    # Keep the simple transmissive shader in the exchange file.
    glass.node_tree.links.new(bs.outputs[0],outnode.inputs['Surface'])
    bpy.ops.export_scene.gltf(filepath=str(HERE/'J-35A.glb'),export_format='GLB',export_apply=True,
        export_lights=False,export_cameras=False,export_materials='EXPORT',export_yup=True)
    glass.node_tree.links.new(mix.outputs[0],outnode.inputs['Surface'])
for cam,tag in [(hero,'hero'),(rearview,'rear'),(underside,'bottom'),(front,'front'),(back,'back'),(top,'top'),(low,'low')]:
    if DRAFT and tag not in ['hero','top']:continue
    scene.camera=cam
    scene.render.filepath=str(HERE/f'{tag}.png')
    bpy.ops.render.render(write_still=True)
