"""Original Blender workshop model for ROOFLINE / North Works.
Run with Blender 4.3: blender -b -t 2 -P works.py
X east, Y north, Z metres above paving. Editable and nondestructive.
"""
import bpy,os,ast,re,sys,math,random
from mathutils import Vector as V, Matrix
from math import cos,sin,sqrt,pi,tau,floor
from pathlib import Path
here=Path(__file__).resolve().parent
root=here.parent
assets=Path(os.environ.get('V7_ASSETS',here.parents[2]))
neighborhood=ast.parse((assets/'v64/station/source/neighborhood.py').read_text())
tables={n.targets[0].id:ast.literal_eval(n.value) for n in neighborhood.body if isinstance(n,ast.Assign)}
survey=ast.literal_eval(re.search(r'const SURVEY := (\[.*?\n\])',(assets.parent/'game/openstory/station.gd').read_text(),re.S)[1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
scene.unit_settings.system='METRIC'
rng=random.Random(8204)
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
S=(-1,1)
I=Matrix.Identity(3)
def R(angle):return Matrix.Rotation(angle,3,'Z')
BRICK,IRON,BELL,LIME,PANE,LIT,VENT,ZINC,FELT,TREAD,INSPECT,FIRE,CITY,ICE,WEST,EAST=range(16)
def mix(i,t=1):return (i,t) if type(t)!=str else (i,tuple((x/255.)**2.2 for x in bytes.fromhex(t)))
DRAB=mix(IRON,.34); STEEL=mix(IRON,.68); GOLD=mix(BELL,.87); ANTIQUE=mix(BELL,.55); WHITE=mix(ZINC,.86)
GREEN=mix(ZINC,'649392');RED=mix(ZINC,'c2644a'); BLACK=mix(ZINC,.068); COAL=mix(IRON,.21)
# Live Blender material uses the same physical maps as the imported game model.
mat=bpy.data.materials.new('Railway | Patinated steel, masonry and glass')
mat.use_nodes=True
nodes=mat.node_tree.nodes; links=mat.node_tree.links
shader=nodes.get('Principled BSDF')
for n,name in enumerate(('Pigment','NormalGL','ORM','Afterglow')):
    im=nodes.new('ShaderNodeTexImage')
    im.image=bpy.data.images.load(str(root/('NorthWorks_'+name+'.png')))
    if n in (1,2): im.image.colorspace_settings.name='Non-Color'
    im.location=(-1070,500-n*310)
    if n==0:
        tint=nodes.new('ShaderNodeVertexColor');tint.layer_name='Alloy';tint.location=(-794,690)
        mul=nodes.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY';mul.inputs[0].default_value=1.;mul.location=(-450,475)
        links.new(im.outputs['Color'],mul.inputs[1]);links.new(tint.outputs[0],mul.inputs[2]);links.new(mul.outputs[0],shader.inputs['Base Color'])
    elif n==1:
        nm=nodes.new('ShaderNodeNormalMap');nm.location=(-410,170);nm.inputs['Strength'].default_value=.75
        links.new(im.outputs[0],nm.inputs['Color']);links.new(nm.outputs[0],shader.inputs['Normal'])
    elif n==2:
        orm=nodes.new('ShaderNodeSeparateColor');orm.location=(-460,-131)
        links.new(im.outputs[0],orm.inputs[0]);links.new(orm.outputs[1],shader.inputs['Roughness']);links.new(orm.outputs[2],shader.inputs['Metallic'])
    else:
        links.new(im.outputs[0],shader.inputs['Emission Color']);shader.inputs['Emission Strength'].default_value=.56
def section(name):
    global coll
    coll=bpy.data.collections.new(name);scene.collection.children.link(coll)
def obj(name,data=None,position=(0,0,0),parent=None):
    o=bpy.data.objects.new(name,data)
    coll.objects.link(o);o.location=position
    if parent:o.parent=parent
    return o
def begin(name,origin=(0.,0.,0.),parent=None):
    global C,VV,FF,UU,TT,num,base,anchor,spin
    C=name;VV=[];FF=[];UU=[];TT=[];base=V(origin);num=parent;anchor=V((0.,)*3);spin=I
def local(p=(0.,0.,0.),q=I):
    global anchor,spin
    anchor=V(p);spin=q
def quad(a,b,c,d,tile,cut=(0,0,1,1)):
    i=len(VV)
    VV.extend((spin@V(p)+anchor-base for p in (a,b,c,d)))
    FF.append((i,i+1,i+2,i+3))
    if isinstance(tile,tuple):tile,tint=tile
    else:tint=1.
    if type(tint)!=tuple:tint=(float(tint),)*3
    TT.extend((*tint,1.)*4)
    u,v,w,h=cut
    x=(tile%4*256+9.5)/1024
    y=1-(tile//4*256+246.5)/1024
    m=237/1024
    UU.extend((x+u*m,y+v*m,x+w*m,y+v*m,x+w*m,y+h*m,x+u*m,y+h*m))
def finish():
    if not FF:raise ValueError(C+' is empty')
    m=bpy.data.meshes.new(C)
    m.from_pydata(VV,[],FF)
    uv=m.uv_layers.new(name='Quarter')
    uv.data.foreach_set('uv',UU)
    vc=m.color_attributes.new(name='Alloy',type='FLOAT_COLOR' if C=='NorthWorksSaltRoof' else 'BYTE_COLOR',domain='CORNER')
    vc.data.foreach_set('color',TT)
    m.color_attributes.active_color=vc
    m.materials.append(mat)
    m.update()
    ob=obj(C,m,base,num)
    return ob
def box(p,size,t,q=I,limit=None):
    p=V(p);v=q@X*(size[0]*.5);w=q@Y*(size[1]*.5);z=q@Z*(size[2]*.5)
    for k,(c,a,b) in enumerate([(-w,v,z),(v,w,z),(w,-v,z),(-v,-w,z),(z,v,w),(-z,v,-w)]):
        if limit is None or k in limit:
            o=p+c
            quad(o-a-b,o+a-b,o+a+b,o-a+b,t)
def beam(a,b,d,t,w=None,hint=Z):
    a,b=V(a),V(b);f=(b-a).normalized()
    if abs(f.dot(hint))>.98:hint=Y if abs(f.dot(Y))<.95 else X
    q=f.cross(hint).normalized();rot=Matrix((q,f,q.cross(f))).transposed()
    box((a+b)*.5,(d,(b-a).length,w or d),t,rot)
def lathe(p,profile,t,steps=16,q=I,cut=False):
    p=V(p)
    pts=[]
    for z,r in profile:
        pts.append([p+q@V((r*cos(tau*i/steps),r*sin(tau*i/steps),z)) for i in range(steps)])
    for j,(a,b) in enumerate(zip(pts,pts[1:])):
        for i in range(steps):
            k=(i+1)%steps
            quad(a[i],a[k],b[k],b[i],t if type(t)!=list else t[j],(i/steps,0,(i+1)/steps,1) if cut else (0,0,1,1))
def ring(p,r,width,d,t,n=24,q=I):
    a=r-width*.5;b=r+width*.5;v=d*.5
    lathe(p,[(-v,b),(v,b),(v,a),(-v,a),(-v,b)],t,n,q)
def pipe(a,b,r,t,n=8,closed=True):
    a,b=V(a),V(b);q=(b-a).normalized().to_track_quat('Z','Y').to_matrix();length=(b-a).length
    lathe(a,[(0.,r),(length,r)],t,n,q)
    if closed:
        # Flat caps via paired strips. Even n >= 4.
        assert n%2==0
        for c,s in ((a,-1),(b,1)):
            P=lambda i:c+q@V((r*cos(tau*i/n),r*sin(tau*i/n)*s,0.))
            for i in range(n//2-1):quad(P(i+1),P(i+2),P(-1-i),P(-i),t)
def post(p,r,h,t,n=8):
    p=V(p)
    pipe(p-Z*h*.5,p+Z*h*.5,r,t,n)
def row(y,x0,x1,z0,z1,t,f=1,cut=(0,0,1,1)):
    if f>0:quad((x0,y,z0),(x1,y,z0),(x1,y,z1),(x0,y,z1),t,cut)
    else:quad((x1,y,z0),(x0,y,z0),(x0,y,z1),(x1,y,z1),t,cut)
def wall(w,z,h=0,style=BRICK):
    row(0,-w/2,w/2,h,z,style)
def trim(x,z,w,h,t,depth=.13,y=.0):
    box((x,y-depth*.5,z),(w,depth,h),t,limit=(0,1,3,4,5))
def tag(x,z,t=INSPECT,w=.6,y=0):
    trim(x,z,w+.086,w+.086,COAL,.041,y)
    row(y-.046,x-w*.5,x+w*.5,z-w*.5,z+w*.5,t)
def grid(cx,y,z,w,h,pitch,t):
    n=max(1,round(w/pitch))
    for i in range(1,n):
        x=cx-w*.5+w*i/n
        trim(x,z,.061,h,t,.075,y)
def drain(x,top,front=-.13,low=.19):
    pipe((x,front,low),(x,front,top),.077,STEEL,8)
    for j in range(max(1,int((top-low)/3.1))):
        z=top-.63-j*3.1
        post((x,front,z),.099,.126,BELL)
        box((x,front*.5,z),(.22,abs(front),.075),IRON)
    pipe((x,front,low),(x,front-.092,low-.099),.078,ANTIQUE,8)
def pier(x,z,h,w=.42,fin=ZINC,y=0):
    trim(x,z,w,h,STEEL,.109,y)
    for s in S:trim(x+s*(w*.5-.031),z,.067,h,fin,.153,y)
def brace(p,q,r,width,t):
    p,q,r=V(p),V(q),V(r);a=(q-p).cross(r-p).normalized()*width*.5
    # Chamfered gusset; not a loose triangle or an extra climbable plane.
    u=[p,q,q.lerp(r,.531)+(p-(q+r)*.5)*.187,r]
    quad(*(pt+a for pt in u),t);quad(*(pt-a for pt in reversed(u)),t)
    for i,v in enumerate(u):
        n=u[(i+1)%4];quad(v-a,n-a,n+a,v+a,t)
def truss(p,q,upper,count,d,t,diag):
    p,q=V(p),V(q);h=V(upper)
    beam(p,q,d*1.36,t,d)
    beam(p+h,q+h,d*1.36,t,d)
    for i in range(count):
        a=p.lerp(q,i/count);b=p.lerp(q,(i+1)/count)
        beam(a+h*(i%2),b+h*(1-i%2),d*.68,diag)
        if not i%2:beam(a,a+h,d*.84,t)
    beam(q,q+h,d*.94,t)
for part in ['tenements','terminal','halls','signal']:
    if (here/(part+'.py')).exists():exec(compile((here/(part+'.py')).read_text(),part+'.py','exec'))
# Preserve relative image references in the editable file, not absolute workstation paths.
target=root/'NorthWorks.glb'
src=here/'NorthWorks.blend'
for im in bpy.data.images:
    if im.filepath:im.filepath='//../'+Path(im.filepath).name
bpy.ops.wm.save_as_mainfile(filepath=str(src),compress=True,relative_remap=False)
bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_image_format='NONE',export_cameras=False,export_lights=False,export_animations=False,export_normals=True,export_texcoords=True,export_yup=True)
print('NW',len(scene.objects),'nodes',len(bpy.data.meshes),'unique meshes',sum(len(a.polygons)*2 for a in bpy.data.meshes),'unique faces',sum(len(o.data.polygons)*2 for o in scene.objects if o.type=='MESH'),'instanced faces')
