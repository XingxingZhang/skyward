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

RAPTOR='F-22' in sys.argv
if not RAPTOR and 'F-35' not in sys.argv:raise ValueError('Pass -- F-22 or -- F-35')
model='F-22' if RAPTOR else 'F-35'
idx=3 if RAPTOR else 6
HERE = Path(__file__).resolve().parent/model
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
nose=finish('04 | 石墨灰','68717d' if RAPTOR else '505663',.42,.16)
edge=finish('05 | 浅色镶边','adb2b5' if RAPTOR else '646c77',.43,.28)
metal=finish('06 | 拉丝金属','71727a',.35,.81)
steel=finish('07 | 钛灰','373944',.32,.74)
highlight=finish('08 | 亮银','b0b6bb',.28,.72)
rubber=finish('09 | 炭黑','11161c',.79,.03)
shadow=finish('10 | 暗部','080b10',.89,0)
seal=finish('11 | 接缝','303945',.55,.12)
glass=finish('12 | 烟色舱盖','bd985a' if RAPTOR else '665978',.077,.24)
bs=glass.node_tree.nodes.get('Principled BSDF')
bs.inputs['Transmission Weight'].default_value=.84
bs.inputs['IOR'].default_value=1.46
bs.inputs['Coat Weight'].default_value=.36
bs.inputs['Coat Roughness'].default_value=.074
# Keep some sky reflection but let the cockpit read through the tinted shell.
clear=glass.node_tree.nodes.new('ShaderNodeBsdfTransparent')
clear.location=(-20,-390)
clear.inputs[0].default_value=(.986,.905,.721,1) if RAPTOR else (.891,.801,.879,1)
mix=glass.node_tree.nodes.new('ShaderNodeMixShader')
mix.location=(390,120)
outnode=glass.node_tree.nodes.get('Material Output')
outnode.location=(645,120)
mix.inputs[0].default_value=.69 if RAPTOR else .76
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


# Model-specific control cages. Positive Y is forward, local Z is up.
if RAPTOR:
    sections=[
        (9.817,.003,-.074,-.077,-.08),(9.664,.158,.007,-.061,-.185),
        (9.249,.372,.175,-.037,-.347),(8.763,.523,.324,.004,-.507),
        (8.49,.591,.388,.026,-.553),(8.35,.617,.42,.03,-.578),
        (7.873,.676,.514,.065,-.63),(7.335,.744,.588,.105,-.703),
        (6.581,.823,.643,.132,-.745),(5.826,.917,.683,.158,-.784),
        (5.158,1.009,.734,.199,-.832),(4.67,1.067,.827,.229,-.863),
        (4.312,1.114,.961,.257,-.884),(3.811,1.207,1.058,.273,-.911),
        (3.421,1.404,1.109,.256,-.928),(2.794,1.562,1.073,.211,-.947),
        (2.019,1.732,.99,.19,-.958),(1.084,1.909,.936,.17,-.957),
        (.253,2.072,.822,.145,-.957),(-.972,2.225,.723,.117,-.953),
        (-2.04,2.208,.647,.109,-.946),(-3.081,2.201,.531,.107,-.883),
        (-4.387,2.083,.458,.067,-.78),(-5.829,1.984,.366,.064,-.619),
        (-6.524,1.806,.272,.026,-.512),(-6.968,1.637,.208,.012,-.416),
        (-7.129,1.522,.186,.01,-.381)]
else:
    sections=[
        # Fine forebody, low chine, continuous spine into the nozzle collar.
        (8.39,.003,-.053,-.055,-.056),(8.21,.105,.027,-.047,-.149),
        (7.86,.291,.171,-.028,-.306),(7.41,.431,.317,-.01,-.449),
        (7.06,.507,.39,.012,-.513),(6.93,.526,.413,.019,-.525),
        (6.52,.576,.474,.044,-.562),(6.04,.65,.52,.063,-.601),
        (5.51,.716,.555,.087,-.643),(4.91,.771,.59,.115,-.687),
        (4.32,.836,.694,.147,-.724),(3.98,.903,.862,.169,-.744),
        (3.69,.973,1.007,.19,-.761),(3.36,1.108,1.075,.214,-.787),
        (2.79,1.248,1.067,.218,-.863),(2.1,1.382,1.042,.207,-.918),
        (.98,1.498,1.006,.177,-.944),(-.24,1.617,.957,.15,-.931),
        (-1.34,1.654,.916,.133,-.913),(-2.33,1.552,.86,.112,-.868),
        (-3.23,1.372,.807,.082,-.812),(-4.14,1.168,.766,.048,-.803),
        (-4.85,.94,.729,.028,-.819),(-5.32,.839,.724,-.003,-.828),
        (-5.55,.796,.729,-.02,-.833),(-5.72,.769,.729,-.05,-.832)]
def station(row,j):
    y,w,c,e,k=row
    xs=(0,.155,.303,.502,.672,.818,.94,1)
    upper=(1,.978,.921,.795,.602,.353,.124,0)
    lower=(0,.131,.491,.758,.882,.956,.994,1)
    lowxs=(1,.968,.837,.711,.566,.419,.231,0)
    a=max(0,min(1,(3.97-y)/3.74))
    ring=[]
    for i,x in enumerate(xs):
        z=e+upper[i]*(c-e)
        if RAPTOR:
            heights=[c,.94*c+.058,.865-.039*max(0,-y-2.25),.867-.053*max(0,-y-2.44),
                     .691-.033*max(0,-y-2),.426-.028*max(0,-y-2),.203-.021*max(0,-y-2),e]
        else:
            heights=[c,c*.984,c*.915,c*.643,c*.388,c*.274,c*.19,e]
            tail=max(0,min(1,(-y-2.63)/2.9))
            heights=[v*(1-tail)+tail*(-.05+.783*max(0,1-u*u)**.5) for v,u in zip(heights,xs)]
        ring.append((x*w,y+(0.054 if i%2 and j==4 and RAPTOR else 0),z*(1-a)+a*heights[i]))
    for i,x in enumerate(lowxs[1:],1):
        z=e+(k-e)*lower[i]
        flat=min(1,max(0,(3.011-y)/1.351),max(0,(4.147+y)/1.61))
        z+=(max(k,-.954) - z)*flat*min(1,(1-x)*3.73)
        if not RAPTOR:
            b=max(0,min(1,(-y-2.73)/2.8))
            z=z*(1-b)+b*(-.05-.783*max(0,1-x*x)**.5)
        ring.append((x*w,y,z))
    return ring
rows=[station(s,j) for j,s in enumerate(sections)]
body=net('机身  |  '+model,hull,rows,lambda i,j:nose if i<4 else skin if j<7 else belly,
    paired=True,levels=2,flip=True,crease=lambda i,j,u,v:.885 if j==v==7 and i<18 else .35 if j==v==9 and 11<i<19 else 0)
for i,label in [(0,'鼻尖'),(-1,'后部收口')]:
    net(label,hull,[rows[i],[(0,y,z*.001) for x,y,z in rows[i]]],seal,paired=True,flip=i==0)
curve('机头分界线',trim,[(x*1.001,y,z*1.001) for x,y,z in rows[4]],seal,.008,True)
# Each side lip turns into an uninterrupted shoulder crease.
if RAPTOR:
    lip=[(.913,4.958,.198),(1.047,4.853,.305),(1.464,4.435,.367),
         (1.877,4.034,.329),(1.946,3.968,.277),(1.903,4.001,.126),
         (1.589,4.283,-.659),(1.514,4.346,-.803),(1.398,4.418,-.846),
         (.853,4.801,-.765),(.721,4.922,-.514),(.865,4.971,-.237)]
    cheeks=[(3.618,1.995,.637,.281,-.893),(2.826,2.027,.719,.231,-.914),
        (1.564,2.083,.787,.213,-.93),(1.123,2.178,.818,.172,-.931),
        (.887,2.392,.817,.151,-.926),(.528,2.398,.821,.151,-.921),
        (-.86,2.557,.803,.139,-.919),(-2.12,2.558,.774,.12,-.893),
        (-3.691,2.416,.733,.127,-.761),(-4.871,2.184,.691,.077,-.703),
        (-5.646,1.925,.622,.044,-.621),(-6.244,1.691,.566,.027,-.532),
        (-6.894,1.577,.461,.017,-.398),(-7.254,1.452,.343,.004,-.317)]
else:
    lip=[(.686,3.32,.195),(.87,3.39,.359),(1.107,3.61,.401),
         (1.437,3.882,.342),(1.553,3.938,.281),(1.511,3.792,.093),
         (1.287,3.294,-.476),(1.174,3.156,-.583),(1.08,3.127,-.612),
         (.737,3.207,-.607),(.679,3.331,-.407),(.763,3.358,-.102)]
    cheeks=[(3.049,1.615,.537,.249,-.715),(2.645,1.642,.54,.23,-.794),
        (1.783,1.682,.539,.208,-.889),(.967,1.719,.507,.179,-.931),
        (.623,1.869,.488,.148,-.924),(.353,1.985,.473,.124,-.919),
        (-.692,2.008,.451,.107,-.907),(-2.236,2.021,.411,.096,-.871),
        (-3.399,1.981,.381,.074,-.73),(-4.235,1.844,.338,.052,-.556),
        (-4.773,1.698,.295,.04,-.445),(-5.286,1.556,.246,.021,-.332),
        (-6.009,1.431,.179,-.008,-.217),(-6.637,1.313,.096,-.029,-.124)]
def loop(k,d):
    cx=1.326 if RAPTOR else 1.136
    return [(cx+k*(x-cx),y-d,-.169+k*(z+.169)) for x,y,z in lip]
side=[loop(.003,.943),loop(.79,.514),loop(.852,.134),loop(.93,.018),loop(.966,-.003),loop(1,0),loop(1.002,.051)]
for y,w,h,e,k in cheeks:
    row=[(.39,h*.875),(.711,h),(.998,h*.966),(w-.253,e+.179),
         (w,e),(w-.079,e-.165),(1.522,k+.176),(1.361,k+.025),(1.156,k-.017),
         (.674,k+.049),(.525,k*.634),(.446,-.177)]
    if not RAPTOR:
        # Shoulder highlights break outwards from the spine. Keep a distinct valley
        # between the afterbody and the fin roots in the rear three-quarter view.
        a=min(1,max(0,(-y-2.8)/2.7))
        root=.46+.356*a
        row=[(root,h*.84),(.958,h),(1.149,h*.965),(w-.167,e+.138),
             (w,e),(w-.058,e-.145),(w-.251,k*.685),(w-.411,k*.923),
             (1.01,k),(.713+.08*a,k+.048),(root,k*.626),(root,-.089)]
    if y<(-5 if RAPTOR else -4.86):
        row=[(min(x,w*(1-.033*max(0,j-5))) if j>=5 else x,z) for j,(x,z) in enumerate(row)]
    side.append([(x,y,z) for x,z in row])
fairing=net('肩部与进气口  |  Cheeks',hull,side,
    lambda i,j:shadow if i<2 else steel if i<3 else edge if i<5 else skin if j<5 else belly,
    paired=True,across=True,levels=2,flip=True,
    crease=lambda i,j,u,v:.867 if j==v and j in (4,7) else 0)
if RAPTOR:
    main=[(1.34,1.77,.134,-5.875,.211),(2.158,1.065,.121,-5.916,.177),
          (2.477,.822,.109,-5.814,.169),(4.319,-.934,.087,-5.263,.12),
          (5.69,-2.235,.051,-4.856,.083),(6.636,-3.148,.033,-4.021,.049),
          (6.756,-3.263,.021,-3.339,.04)]
    aftplanes=[(1.409,-5.316,-.051,-8.105,.151),(1.783,-5.4,-.064,-8.654,.124),
        (2.416,-5.942,-.074,-9.113,.109),(2.657,-6.186,-.08,-9.334,.087),
        (4.366,-7.795,-.128,-8.958,.056),(4.396,-7.846,-.131,-8.901,.043)]
    fins=[(1.568,-2.94,.163,-6.777,.136),(1.734,-3.347,.602,-7.076,.129),
          (1.943,-3.814,1.015,-7.969,.112),(2.873,-4.822,3.167,-7.715,.061),
          (2.902,-4.88,3.223,-7.665,.044)]
    booms=[(1.272,-2.646,.063,-8.359,.217),(1.702,-3.081,.073,-9.001,.213),
           (2.013,-3.616,.082,-8.578,.119),(2.348,-4.32,.033,-6.44,.083),
           (2.382,-4.521,.031,-5.867,.044)]
else:
    main=[(1.375,.658,.119,-4.762,.168),(1.938,.16,.11,-4.714,.134),
          (2.293,-.047,.087,-4.634,.115),(4.898,-1.756,.019,-4.038,.061),
          (5.502,-2.152,.004,-3.902,.041),(5.594,-2.221,0,-3.876,.03)]
    aftplanes=[(.945,-4.856,-.048,-7.219,.113),(1.102,-4.967,-.053,-8.259,.098),
          (1.786,-5.096,-.066,-8.112,.09),(3.529,-6.214,-.097,-7.71,.045),
          (3.611,-6.272,-.101,-7.693,.028)]
    fins=[(1.169,-3.523,.031,-6.805,.105),(1.273,-3.721,.267,-6.832,.101),
          (1.451,-4.064,.651,-6.939,.089),(2.235,-5.557,2.303,-7.002,.048),
          (2.265,-5.62,2.355,-6.991,.032)]
    booms=[(.797,-3.105,.029,-6.257,.18),(.984,-3.489,.052,-6.918,.172),
           (1.28,-3.85,.081,-6.794,.143),(1.659,-4.232,.039,-5.816,.086),
           (1.815,-4.483,.038,-5.121,.034)]
delta=wing('主翼  |  '+model,main)
stabs=wing('平尾  |  Stabilators',aftplanes,'stabilizer')
wing('外倾垂尾  |  Fins',fins,'fin')
wing('尾梁  |  Side rails',booms,'boom')
for s,ma in [(-1,red),(1,green)]:
    oval('翼尖灯',trim,(s*6.654,-3.785,.033) if RAPTOR else (s*5.574,-2.523,.013),
         (.046,.093,.047),ma)
    if not RAPTOR:
        block('翼尖面板',planes,(s*5.517,-3.05,.001),(.15,1.645,.061),nose,.019)


# Convex single-seat glazing. The Raptor dome has no central transverse bar.
if RAPTOR:
    frames=[(7.528,.044,.537,.573),(7.386,.218,.518,.72),(7.149,.337,.51,.864),
            (6.885,.418,.498,1.047),(6.608,.464,.491,1.23),(6.281,.506,.511,1.374),
            (6.023,.532,.527,1.461),(5.896,.537,.54,1.49),(5.597,.546,.568,1.531),
            (5.272,.542,.61,1.527),(4.908,.516,.697,1.458),(4.629,.467,.744,1.311),
            (4.407,.412,.803,1.177),(4.251,.362,.888,1.108),(4.094,.244,.963,1.046),
            (3.917,.042,1.035,1.065)]
else:
    frames=[(6.752,.049,.47,.494),(6.63,.187,.445,.596),(6.411,.308,.423,.756),
            (6.24,.361,.401,.883),(6.076,.416,.398,.991),(5.927,.455,.398,1.104),
            (5.812,.478,.402,1.175),(5.785,.482,.404,1.19),(5.548,.515,.432,1.277),
            (5.19,.534,.466,1.333),(4.79,.528,.487,1.334),(4.349,.51,.516,1.296),
            (4.061,.485,.535,1.241),(3.938,.467,.565,1.203),(3.895,.454,.59,1.182),
            (3.592,.307,.793,1.049)]
def arch(frame,delta=0):
    y,w,z,h=frame
    return [((w+delta)*sin(t*pi/32),y,z+(h-z+delta)*cos(t*pi/32)) for t in range(-16,17)]
hood=[arch(f) for f in frames]
can=net('整体透明舱盖  |  Glazing',cockpit,hood,lambda i,j:glass if i<14 else skin,flip=True,levels=2)
wall=can.modifiers.new('玻璃厚度','SOLIDIFY')
wall.thickness=.009
for i,j in ([(14,15)] if RAPTOR else [(6,7),(13,14)]):
    net('弧形窗框',cockpit,[arch(f,.014) for f in frames[i:j+1]],edge,levels=2,flip=True)
    curve('窗框压条',cockpit,arch(frames[i],.019),metal,.008)
sill=[[(w-.011,y,z+.051),(w+.03,y,z+.015),(w+.066,y,z-.016),
       (w+.099,y,z-.102),(w+.098,y,z-.278)] for y,w,z,h in frames]
net('座舱底框  |  Sill',cockpit,sill,lambda i,j:seal if j<2 else nose,levels=2,paired=True,flip=True)
curve('橡胶密封条',cockpit,[(w,y,z+.016) for y,w,z,h in frames],rubber,.016,True)
net('座舱底板',cockpit,[[(-w,y,z+.018),(0,y,z+.055),(w,y,z+.018)] for y,w,z,h in frames],
    rubber,levels=1,flip=True)


block('靠背',cockpit,(0,5.079,1.006),(.567,.222,.655),rubber,.052,-.161)
block('头枕',cockpit,(0,5.042,1.233),(.357,.239,.284),seal,.053,-.15)
block('座舱遮光罩',cockpit,(0,6.273,.796),(.589,.651,.248),seal,.068)
block('仪表板',cockpit,(0,5.965,.906),(.377,.033,.169),visor,.012,-.154)
oval('飞行服',cockpit,(0,5.496,.887),(.342,.265,.284),suit)
oval('头盔',cockpit,(0,5.543,1.207),(.184,.213,.214),helmet if RAPTOR else seal)
oval('护目镜',cockpit,(0,5.661,1.207),(.181,.158,.123),visor)
oval('耳罩',cockpit,(.174,5.519,1.16),(.039,.09,.089),seal,True)
oval('面罩',cockpit,(0,5.69,1.096),(.111,.118,.097),rubber)
curve('肩带',cockpit,[(.144,5.39,1.09),(.159,5.528,1.117),(.156,5.681,1.025),(.15,5.723,.934)],edge,.024,True)

if not RAPTOR:
    for item in cockpit.objects:
        if item.name in ('靠背','头枕','座舱遮光罩','仪表板','飞行服','头盔','护目镜','耳罩','面罩','肩带'):
            item.location.y-=.395
            item.location.z-=.231
            item.scale.x=.91
# Profiled tail panels. The flat pair and circular single use separate meshes.
bronze=finish('18 | 暖钛色','625852',.35,.77)
pewter=finish('19 | 银灰色','807d7e',.32,.79)
darkmetal=finish('20 | 深钢色','393943',.35,.71)
if RAPTOR:
    def flatrow(y,w,z,h,ridge):
        outline=[(-1,.91),(-.963,1),(0,1+ridge),(.963,1),(1,.91),
                 (1,-.91),(.963,-1),(0,-1-ridge),(-.963,-1),(-1,-.91)]
        return [(.895+x*w,y+(.254*abs(x) if y<-7.2 else .0),z+b*h) for x,b in outline]
    layers=[(-5.41,.724,-.044,.602,.25),(-6.357,.784,-.045,.541,.217),
            (-6.769,.783,-.049,.499,.196),(-7.166,.774,-.046,.428,.185),
            (-7.573,.778,-.049,.39,.221),(-8.174,.739,-.05,.339,.147),
            (-8.851,.669,-.05,.307,.204),(-8.87,.649,-.05,.284,.211),
            (-8.622,.634,-.05,.283,.113),(-8.19,.608,-.05,.268,.089),
            (-7.714,.605,-.05,.252,.021),(-7.672,.003,-.05,.002,.01)]
    palette=[skin,skin,nose,bronze,steel,darkmetal,pewter,steel,shadow,shadow,shadow]
    net('扁平双喷口  |  Twin rectangular outlets',aft,[flatrow(*v) for v in layers],
        lambda i,j:palette[i],across=True,paired=True,levels=1,flip=True,
        crease=lambda i,j,u,v:.9 if j==v else .83 if i==u and i in (2,3,4,6,7,8) else 0)
    for k,(y,w,z,h,c) in enumerate([(-7.194,.782,-.05,.442,.174),(-7.629,.788,-.05,.402,.17),(-8.11,.755,-.05,.358,.151)]):
        net('金属接缝 '+str(k),aft,[flatrow(y,w,z,h,c),flatrow(y-.033,w,z,h,c)],
            metal if k!=1 else pewter,paired=True,across=True,flip=True)
    for s in (-1,1):
        for u in (-.73,-.46,-.21,.21,.46,.73):
            path=[(.895+u*w,y+.254*abs(u),z+s*(h*(1+b*(1-abs(u)))+.006)) for y,w,z,h,b in layers[4:7]]
            curve('尾部细分缝',trim,path,metal,.009,True)
    wing('尾部侧壁',[(1.317,-4.761,.065,-8.13,.347),(1.548,-5.089,.053,-8.572,.399),
          (1.69,-5.443,.007,-8.944,.371),(1.906,-5.797,.008,-8.361,.19)],'boom')
    oval('中央尾脊',aft,(0,-7.753,-.036),(.142,1.554,.334),nose)
    for i in range(2):
        y=-4.863-i*.588
        curve('尾脊分缝',trim,[(.321,y,.421-i*.024),(.742,y-.323,.626-i*.038),(1.017,y,.704-i*.041)],seal,.008,True)
else:
    def circle(y,r):
        return [(r*cos(a*pi/32),y,-.05+r*sin(a*pi/32)) for a in range(64)]
    def ring(name,sec,ma,levels=1):
        net(name,aft,[circle(y,r) for y,r in sec],ma,across=True,levels=levels)
    ring('圆形尾罩',[(-4.94,.754),(-5.28,.791),(-5.55,.798),(-5.775,.79)],skin)
    ring('暗钛环',[(-5.714,.781),(-5.834,.769),(-6.275,.681),(-6.449,.616)],steel)
    ring('装饰内衬',[(-6.501,.602),(-6.34,.59),(-6.117,.559),(-5.941,.315),(-5.93,.003)],shadow)
    ring('亮边',[(-6.422,.626),(-6.506,.609),(-6.492,.586),(-6.4,.58)],pewter)
    for j in range(18):
        a=j*pi/9
        shell=[]
        for y,r,c in [(-5.736,.792,.013),(-5.818,.791,.012),(-6.08,.743,.027),(-6.397,.659,.055),(-6.459,.641,.123)]:
            shell.append([((r+.012*(1-abs(t)))*cos(a+t*.171),y-c*(1-abs(t)),-.05+(r+.012*(1-abs(t)))*sin(a+t*.171)) for t in (-1,-.87,-.1,0,.1,.87,1)])
        p=net('尾部饰片 %02d'%j,aft,shell,lambda i,k:darkmetal if k in (0,5) else bronze if j%3==1 else metal,levels=1)
        p.modifiers.new('饰片厚度','SOLIDIFY').thickness=.012
    serrations=[]
    for dy,rad in [(0,.8),(-.047,.801)]:
        serrations.append([(rad*cos(t*pi/54),-5.683+dy-.094*(t%2),-.05+rad*sin(t*pi/54)) for t in range(108)])
    net('锯齿形外缘',aft,serrations,steel,across=True)
    sapphire=finish('21 | 蓝色玻璃','17466c',.116,.66)
    net('机鼻下菱形饰面',trim,[[(w*x,y,z+abs(x)*d) for x in (-1,0,1)]
         for w,y,z,d in [(.018,7.34,-.446,.01),(.153,7.065,-.629,.097),
            (.165,6.835,-.647,.09),(.017,6.49,-.542,.015)]],sapphire,flip=False)
    curve('舱盖镀膜反光',cockpit,[(0,y,h+.004) for y,w,z,h in frames[1:14]],bronze,.004)
    # Port fairing tapers into the shoulder instead of sitting above the skin.
    net('左肩长整流罩',hull,[
        [(-1.325+w*cos(t*pi/8),y,z+d*sin(t*pi/8)) for t in range(16)]
        for y,w,z,d in [(3.121,.022,.364,.011),(2.857,.109,.392,.096),(2.535,.138,.411,.12),
                        (1.638,.147,.389,.111),(.64,.113,.356,.086),(.26,.029,.271,.012)]
        ],skin,across=True,levels=2,cap=True)
    oval('左肩端盖',trim,(-1.325,2.837,.47),(.067,.123,.037),seal)
    oval('背部凸起',hull,(1.478,-2.793,.305),(.056,.185,.089),nose,True)

bpy.context.view_layer.update()
dg=bpy.context.evaluated_depsgraph_get()
bvh={o:BVHTree.FromObject(o,dg) for o in (body,fairing,delta,stabs)}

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


if RAPTOR:
    surface_line('翼缘压条',[(2.429,.426),(6.522,-3.43)],[delta,fairing],width=.012,paint=edge)
    surface_line('主翼拼缝',[(2.525,-4.726),(5.59,-3.847)],[delta],width=.012)
    surface_line('平尾拼缝',[(1.982,-6.37),(3.986,-8.034),(3.99,-8.653)],[stabs],width=.009)
    for i in range(4):
        surface_line('背部折线',[(.417+.139*n,.426-.23*i+.071*(-1)**n) for n in range(7)],[body,fairing],width=.008)
else:
    surface_line('翼尖拼缝',[(5.148,-2.093),(5.097,-3.95)],[delta],width=.009)
    surface_line('后缘分界',[(2.055,-3.903),(5.112,-3.203)],[delta],width=.011)
    surface_line('前缘分界',[(2.196,-.358),(5.555,-2.565)],[delta],width=.007,paint=nose)
    surface_line('尾翼边框',[(1.687,-5.342),(3.368,-6.416),(3.37,-7.386)],[stabs],width=.009,paint=nose)
for y in (3.681,3.821):
    surface_line('浅色小标',[(.72,y),(.827,y)],[body,fairing],width=.016,paint=edge)
for y in (-2.084,-2.294,-2.493):
    surface_line('机腹短线',[(.463,y),(.918,y)],[body],False,.008,seal)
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
hero=camera('01 · 左前上方',(-29,20,24) if RAPTOR else (-18,26,31),23.6 if RAPTOR else 21.6,13)
rearview=camera('02 · 右后上方',(26,-22,19),23.5 if RAPTOR else 20.5,-6)
underside=camera('03 · 机腹',(-.01,0,-36),24.6 if RAPTOR else 20.6)
front=camera('04 · 正面',(0,38,1.1),17.6 if RAPTOR else 14.8)
back=camera('05 · 尾部',(0,-34,-1.9),17.3 if RAPTOR else 14.4)
top=camera('06 · 俯视',(0,-.001,36),24.5 if RAPTOR else 20.7,90)
low=camera('07 · 仰视',(-13,30,-12),19.2 if RAPTOR else 16.7,6)
profile=camera('08 · 侧面',(-38,0,.62),20.1)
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
scene.view_settings.exposure=-.689 if RAPTOR else -.205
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
    # Convert the fine curve overlays only in memory for glTF.
    for item in list(bpy.data.objects):
        if item.type=='CURVE':
            item.select_set(True)
            bpy.context.view_layer.objects.active=item
    if bpy.context.selected_objects:
        bpy.ops.object.convert(target='MESH')
    # Keep the simple transmissive shader in the exchange file.
    glass.node_tree.links.new(bs.outputs[0],outnode.inputs['Surface'])
    bpy.ops.export_scene.gltf(filepath=str(HERE/(model+'.glb')),export_format='GLB',export_apply=True,
        export_lights=False,export_cameras=False,export_materials='EXPORT',export_yup=True)
    glass.node_tree.links.new(mix.outputs[0],outnode.inputs['Surface'])
for cam,tag in [(hero,'hero'),(rearview,'rear'),(underside,'bottom'),(front,'front'),(back,'back'),(top,'top'),(low,'low'),(profile,'profile')]:
    if 'assets-only' in sys.argv:break
    if tag=='profile' and RAPTOR:continue
    if DRAFT and tag not in ['hero','top','profile','front']:continue
    scene.camera=cam
    scene.render.filepath=str(HERE/f'{tag}.png')
    bpy.ops.render.render(write_still=True)
