"""ORIGINAL ROOFLINE asset workshop: Yanhui props in SI units.
Run Blender 4.3+ with -b --factory-startup --python-exit-code 1 --python this_file.
No external fonts, textures, stock models or render passes are required.
"""
from mathutils import Vector
from math import sin, cos, tau, pi
from pathlib import Path
import bpy, random, numpy as np
S=Path(__file__).resolve().parent
P=S.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
scene.unit_settings.scale_length=1.
rng=random.Random(74413)
font_path=S.parents[2]/"ui-font.otf"
FONT_CN=bpy.data.fonts.load(str(font_path)) if font_path.is_file() else None
M={}
def mat(name, hex, r=.56, metal=0.,em=0.):
    a=bpy.data.materials.new(name)
    col=tuple(int(hex[j:j+2],16)/255. for j in (0,2,4))
    col=tuple((x+.055)**2.4/1.055**2.4 if x>.04045 else x/12.92 for x in col)
    a.diffuse_color=(*col,1.)
    a.use_nodes=True
    p=a.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=(*col,1.)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=r
    p.inputs['Emission Color'].default_value=(*col,1.)
    p.inputs['Emission Strength'].default_value=em
    M[name]=a
for a in [
    ('wood','ae7755',.67,.0),('edge','533832',.79,0),('rail','394751',.42,.63),
    ('railblack','23272a',.56,.1),('sheet','e5d5b1',.80,0),('note','f0e3c5',.83,0),
    ('folder','9d664b',.76,0),('paperblue','8d9e9d',.78,0),('ink','303e45',.69,0),
    ('ash','b1b7aa',.31,.35),('pam','755c4e',.36,.55),('amber','d79b62',.38,.32),
    ('rust','784a39',.79,.30),('rust2','a05f3f',.84,.20),('silk','593337',.72,0),
    ('copper','b88360',.38,.76),('linen','beaa8b',.84,0),('ivory','ded7bd',.28,.0),
    ('latte','e3cfaa',.47,0),('spill','a27f49',.41,0),('painter','264f50',.54,.12),
    ('glass','284951',.19,.32),('analog','94c1b6',.34,.15,.08),('red','d46c48',.43,.12,.07),
    ('soft','34504a',.58,0),('leaf','4c7257',.59,0),('fresh','718b53',.61,0),
    ('cream','f4ecdb',.67,0),('gold','d6ac63',.44,.57),('soil','4a3932',.86,0),
 ]:mat(*a)
# Baked color maps are packed into the editable Blender file and exported
# in glTF. Fine wear follows each prop's UV without external texture files.
def grain_map(key, label, rgb, mode):
    nx=256
    y,x=np.meshgrid(np.linspace(0,1,nx,endpoint=False),np.linspace(0,1,nx,endpoint=False),indexing='ij')
    seeded=np.random.default_rng({'wood':886,'ash':912,'folder':393}[key])
    long=seeded.normal(0,1,(nx,nx))
    fre=np.fft.fftfreq(nx)
    filt=np.exp(-(fre[:,None]**2*(42 if mode=='wood' else 10)+fre[None,:]**2*(1166 if mode=='wood' else 620))*4)
    soft=np.fft.ifft2(np.fft.fft2(long)*filt).real
    soft/=max(soft.std(),1e-6)
    fingers=np.sin(tau*(19*y+.38*np.sin(tau*(x*2.6+y*3.1))+.22*soft))
    noise=seeded.uniform(-1,1,(nx,nx))
    if mode=='wood':
        dark=(np.maximum(fingers,0.)**5)*.14
        stria=.046*soft+.035*np.sin(tau*(94*y+.53*np.sin(tau*x)))+.024*noise-dark
        scale=np.clip(.93+stria,.65,1.06)
    elif mode=='metal':
        scale=np.clip(.96+.026*soft+.039*noise,.81,1.07)
    else:
        scale=np.clip(.94+.024*soft+.050*noise,.80,1.07)
    col=np.array(rgb,dtype=np.float32)/255
    values=np.empty((nx,nx,4),np.float32)
    values[:,:,:3]=np.clip(scale[:,:,None]*col,0,1)
    values[:,:,3]=1
    img=bpy.data.images.new(label,nx,nx,alpha=False)
    img.pixels.foreach_set(values.ravel())
    img.update()
    img.pack()
    nodes=M[key].node_tree.nodes
    tex=nodes.new('ShaderNodeTexImage')
    tex.label=label;tex.image=img;tex.interpolation='Linear'
    M[key].node_tree.links.new(tex.outputs['Color'],nodes.get('Principled BSDF').inputs['Base Color'])
grain_map('wood','Old oak · lacquer and worn grain',(166,112,78),'wood')
grain_map('ash','Tape deck · satin aluminum',(185,192,185),'metal')
grain_map('folder','Municipal archive · pressed fiber',(149,101,81),'paper')
bits=[]
def done(o,m,bev=0,smooth=False):
    if bev:
        b=o.modifiers.new('Subtle manufactured edge','BEVEL');b.width=bev;b.segments=3
        b.limit_method='ANGLE';b.angle_limit=.42
        n=o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
        n.keep_sharp=True
    if smooth:
        for f in o.data.polygons:f.use_smooth=True
    o.data.materials.append(M[m])
    bits.append(o)
    return o
def cube(at, size, m, b=0, tilt=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at)
    o=bpy.context.object
    for v in o.data.vertices:
        for a in range(3):v.co[a]*=size[a]
    o.rotation_euler.z=tilt
    return done(o,m,b)
def cyl(at,r,h,m,b=.001,n=24,axis=(0,0,1)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n,radius=r,depth=h,location=at)
    o=bpy.context.object;o.rotation_euler=Vector(axis).to_track_quat('Z','Y').to_euler()
    return done(o,m,b,True)
def orb(at,size,m,seg=12,rings=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=rings,radius=1,location=at)
    o=bpy.context.object
    for v in o.data.vertices:
        for a in range(3):v.co[a]*=size[a]
    return done(o,m,0,True)
def pipe(a,b,r,m,n=12):
    v=Vector(b)-Vector(a)
    return cyl((Vector(a)+Vector(b))*.5,r,v.length,m,0,n,v)
def torus(at,r,thick,m):
    bpy.ops.mesh.primitive_torus_add(major_segments=32,minor_segments=8,major_radius=r,minor_radius=thick,location=at)
    return done(bpy.context.object,m,0,True)
def plate(vertices,faces,m,depth=0):
    mesh=bpy.data.meshes.new('Hand-shaped detail')
    mesh.from_pydata(vertices,[],faces);mesh.update()
    o=bpy.data.objects.new('shaped',mesh);scene.collection.objects.link(o)
    if depth:
        s=o.modifiers.new('Substrate','SOLIDIFY');s.thickness=depth
    return done(o,m)
def label(text,at,scale,m='ink',upright=False):
    cu=bpy.data.curves.new('Letterpress','FONT')
    cu.body=text;cu.size=scale;cu.resolution_u=3;cu.extrude=.00016
    if FONT_CN is not None and any(ord(ch)>127 for ch in text):cu.font=FONT_CN
    o=bpy.data.objects.new('Imprint',cu);scene.collection.objects.link(o)
    o.location=at
    if upright:o.rotation_euler.x=pi/2
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o
    bpy.ops.object.convert(target='MESH')
    return done(bpy.context.object,m)

def table():
    cube((0,0,.79),(.72,.50,.055),'wood',.013)
    cube((0,0,.742),(.65,.43,.053),'edge',.007)
    for x in (-.292,.292):
        for y in (-.191,.191):
            cube((x,y,.366),(.045,.044,.719),'rail',.005)
            cube((x,y,.022),(.068,.064,.032),'railblack',.006)
        pipe((x,-.194,.33),(x,.194,.33),.014,'rail',10)
    for y in (-.199,.199):cube((0,y,.15),(.59,.021,.043),'rail',.003)
    for j in range(6):
        cube((0,-.215+j*.084,.8177),(.664,.0016,.00055),'edge',0)
    for x in (-.29,.29):
        for y in (-.202,.202):
            cyl((x,y,.8187),.008,.003,'pam',.0006,12)

Z=.821
def letter():
    cube((-.073,.028,Z+.005),(.225,.145,.0065),'note',.004,-.135)
    cube((-.006,.009,Z+.0076),(.224,.149,.0072),'sheet',.003,-.05)
    plate([(-.118,-.065,Z+.012),(.106,-.059,Z+.012),(-.008,.025,Z+.017)],[(0,1,2)],'note',.001)
    plate([(-.116,.077,Z+.013),(.105,.071,Z+.013),(-.006,-.015,Z+.016)],[(0,1,2)],'note',.001)
    cyl((-.006,-.012,Z+.018),.018,.006,'silk',.0014,20)
    cyl((-.006,-.012,Z+.021),.010,.002,'rust2',.0007,20)
    label('给我们的家' if FONT_CN else 'FOR OUR HOME',(-.095,.044,Z+.020),.018,'ink')
    label('HUIWAN / 07',(.025,-.045,Z+.020),.009,'pam')
    cyl((.158,-.074,Z+.005),.017,.006,'copper',.0008,24)
    torus((.158,-.074,Z+.009),.012,.0009,'gold')

def cas():
    cube((0,.019,Z+.033),(.343,.243,.061),'railblack',.014)
    cube((0,.019,Z+.064),(.327,.227,.012),'ash',.010)
    cube((0,.031,Z+.071),(.214,.111,.008),'railblack',.008)
    cube((0,.031,Z+.076),(.201,.095,.004),'glass',.003)
    for x in (-.059,.057):
        cyl((x,.033,Z+.079),.022,.003,'pam',.0005)
        torus((x,.033,Z+.083),.017,.0025,'amber')
        for i in range(6):
            a=i*tau/6
            cyl((x+.012*cos(a),.033+.012*sin(a),Z+.084),.0026,.003,'ink',0,9)
        cyl((x,.033,Z+.086),.0051,.0041,'ash',.0005,12)
    for i in range(6):
        cube((-.124+.040*i,-.067,Z+.072),(.031,.026,.011),'railblack' if i<5 else 'red',.003)
    for i in range(8):
        cube((-.139,.058+.006*i,Z+.071),(.028,.0021,.002),'railblack',.0004)
    cyl((.146,.055,Z+.078),.012,.015,'pam',.0013,24)
    label('YH / 06  REMOTE',(-.098,-.091,Z+.0718),.012,'ink')
    cube((.012,-.010,Z+.078),(.038,.004,.0014),'gold',.0005)
    pipe((-.13,.137,Z+.031),(-.19,.159,Z+.027),.0021,'railblack',8)
    pipe((-.19,.159,Z+.027),(-.23,.127,Z+.013),.0021,'railblack',8)

def archives():
    cube((-.034,.025,Z+.019),(.277,.213,.031),'folder',.005,.094)
    for i in range(4):
        cube((-.032+i*.0018,.015,Z+.035+i*.0019),(.245,.185,.0021),'note' if i%2 else 'sheet',.001,.059+.01*i)
    cube((-.030,.013,Z+.054),(.251,.195,.005),'paperblue',.003,.05)
    titles=['六年前风暴口述目录','调度原件 / 06','档案窗口 / 02'] if FONT_CN else ['YH / ARCHIVE','STORM / 06','READ ROOM 02']
    for k,t in enumerate(titles):
        label(t,(-.119,.064-k*.034,Z+.058),.014+(.003 if k==0 else 0),'ink')
    for k in range(7):
        cube((.082,-.020+.0104*k,Z+.058),(.039,.0011,.0004),'ink')
    cube((.074,-.073,Z+.061),(.066,.039,.005),'silk',.003,.04)
    label('R-06',(.044,-.079,Z+.065),.012,'note')
    cyl((.147,.017,Z+.077),.009,.104,'copper',.001,12,(0,1,.22))
    cyl((.147,-.026,Z+.068),.006,.013,'railblack',.001,12,(0,1,.22))

def transit():
    cube((0,.028,Z+.019),(.311,.149,.031),'edge',.008)
    for x in (-.128,.128): cube((x,.023,Z+.102),(.020,.083,.174),'rust',.003)
    cube((0,-.014,Z+.132),(.345,.027,.135),'painter',.009)
    for x in (-.142,.142):
        for z in (Z+.183,Z+.081):
            cyl((x,-.030,z),.0061,.004,'copper',.0008,12,(0,-1,0))
    label('回湾旧站' if FONT_CN else 'HUIWAN',(-.117,-.031,Z+.137),.033,'cream',True)
    label('OLD PLATFORM / 03',(-.118,-.031,Z+.102),.013,'latte',True)
    for i in range(19):
        x=rng.uniform(-.155,.155);z=rng.choice([Z+.068,Z+.194])+rng.random()*.002
        orb((x,-.030,z),(rng.uniform(.0009,.0042),.0013,rng.uniform(.001,.0045)),rng.choice(['rust','rust2','pam']),8,5)

def plant():
    cyl((0,.024,Z+.033),.076,.061,'rust',.009)
    torus((0,.024,Z+.066),.067,.008,'rust2')
    cyl((0,.024,Z+.069),.061,.008,'soil',.002)
    for j in range(5):
        a=(j+.1)*tau/5; rad=.038+.012*(j%2)
        x=cos(a)*rad;y=.025+sin(a)*rad
        h=Z+.195+.025*(j%3)
        bend=(x*.39,y*.54+.009,Z+.147)
        pipe((0,.023,Z+.065),bend,.0033,'soft')
        pipe(bend,(x,y,h),.0027,'fresh')
        for i in range(4):
            k=(1 if i%2 else -1)
            pos=(x*.65+k*.018,y*.84+k*.018,Z+.12+i*.011)
            leaf=orb(pos,(.034,.014,.006),['leaf','fresh'][i%2])
            leaf.rotation_euler.z=a+k*.61
        orb((x,y,h+.006),(.012,.012,.007),'gold',12)
        for j2 in range(6):
            t=j2*tau/6
            petal=orb((x+.019*cos(t),y+.019*sin(t),h+.007),(.019,.009,.005),'cream',10,6)
            petal.rotation_euler.z=t

def cups():
    for x,y in [(-.096,-.011),(.099,.040)]:
        cyl((x,y,Z+.010),.072,.012,'ivory',.0035,28)
        torus((x,y,Z+.018),.064,.0025,'painter')
        cyl((x,y,Z+.051),.046,.060,'ivory',.0045,28)
        torus((x,y,Z+.081),.043,.004,'painter')
        cyl((x,y,Z+.079),.041,.006,'latte',.0008)
        torus((x,y,Z+.083),.028,.0013,'spill')
        handle=torus((x+.050,y,Z+.055),.021,.0062,'ivory')
        handle.rotation_euler.x=pi/2
    cube((-.153,-.139,Z+.007),(.114,.085,.0038),'linen',.0017,.22)
    pipe((-.189,-.133,Z+.011),(-.119,-.122,Z+.012),.0024,'ash',9)

def recorder():
    cube((0,.008,Z+.015),(.161,.091,.027),'railblack',.011,.24)
    cube((0,.008,Z+.031),(.151,.088,.009),'pam',.008,.24)
    cube((-.029,.009,Z+.036),(.057,.036,.003),'glass',.003,.24)
    for j in range(9):
        cube((-.049+.004*j,.009+.006*sin(j),Z+.039),(.0018,.009,.0012),'analog',0)
    for j in range(5):
        cyl((.017+j*.012,-.017+.002*j,Z+.038),.0041,.003,'red' if j==0 else 'railblack',.0005,13)
    for j in range(6):
        pipe((-.068+j*.005,.042-.0015*j,Z+.038),(-.065+j*.005,.047-.0015*j,Z+.039),.0018,'ash',8)
    pipe((.061,.039,Z+.017),(.091,.056,Z+.013),.0022,'ink')
    pipe((.091,.056,Z+.013),(.117,.045,Z+.008),.0022,'ink')

def combine(name,fn):
    bits.clear();fn()
    bpy.ops.object.select_all(action='DESELECT')
    for o in bits:
        bpy.context.view_layer.objects.active=o
        o.select_set(True)
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        for mod in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=mod.name)
        o.select_set(False)
    for o in bits:o.select_set(True)
    bpy.context.view_layer.objects.active=bits[0]
    bpy.ops.object.join()
    out=bpy.context.object
    out.name=name
    out.data.name='Yanhui/'+name
    return out
objs=[combine(name,fn) for name,fn in [('Table',table),('Letter',letter),('Tape',cas),('Archive',archives),
               ('StationSign',transit),('Flowers',plant),('Breakfast',cups),('Recorder',recorder)]]
for i,o in enumerate(objs):
    o.location.x=(i%4)*1.03;o.location.y=(i//4)*1.22
bpy.ops.wm.save_as_mainfile(filepath=str(S/'Yanhui_Relics.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(P/'YanhuiRelics.glb'),export_format='GLB',export_cameras=False,export_lights=False,
                         export_normals=True,export_texcoords=True,export_apply=False)
print('Yanhui Blender archive',P/'YanhuiRelics.glb')
