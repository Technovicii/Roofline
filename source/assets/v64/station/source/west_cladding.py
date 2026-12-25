"""Blender 4.3+: the non-platform maintenance face of the Yuntai 21:42.
All parts are blind fittings, not new apertures or traversal geometry.
Coordinates local to LastLocal; metres east/north/up. No external files.
Run blender -b -t 2 --python-exit-code 1 -P west_cladding.py
"""
from pathlib import Path
from math import sin,cos,pi
import bpy

D=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
bpy.context.scene.name='YUNTAI  |  21:42   Brass & enamel service panels'
bpy.context.scene.unit_settings.system='METRIC'
verts=[];faces=[];shades=[]
HULL='25545c'; PINE='173942'; LIP='7caa9c'; TEAL='36746f'; DEEP='102531'
WASH='cfd3b2'; INK='122432'; BRASS='bf8147'; COPPER='a76940'; HONEY='f1bd76'
PEARL='fff0c9'; SEA='4d9290'; SHIM='93a192'; CLARET='813b37'

# x=-1.6295 is the existing sheet. LastLocal's standing collision surface
# is at -1.670. All relief here remains within that surface by >9 mm.
def face(points,paint):
    k=len(verts)
    for u,v,t in points:
        assert .002<=t<=.031 and abs(u)<=7.44 and .797<v<2.049
        verts.append((-1.6295-t,1.46+15.32*coach-u,v))
    faces.append(tuple(range(k,len(verts))))
    shades.append(paint)
def poly(coords,t,paint):
    face([(u,v,t) for u,v in coords],paint)
def rect(u,v,w,h,t,paint):
    l,r,b,a=u-w*.5,u+w*.5,v-h*.5,v+h*.5
    poly([(l,b),(r,b),(r,a),(l,a)],t,paint)
def coin(u,v,r,t,paint,n=8):
    poly([(u+r*cos((i+.5)*2*pi/n),v+r*sin((i+.5)*2*pi/n)) for i in range(n)],t,paint)
def lip(u,v,w,h,t,s,r,paint,bevels):
    l,r0,b,a=u-w*.5,u+w*.5,v-h*.5,v+h*.5
    inner=[(l+r,b+r,s),(r0-r,b+r,s),(r0-r,a-r,s),(l+r,a-r,s)]
    outer=[(l,b,t),(r0,b,t),(r0,a,t),(l,a,t)]
    for j in range(4):
        face([outer[j-1],outer[j],inner[j],inner[j-1]],bevels[j])
    face(inner,paint)
def sweep(u,v,x,y,thick,t,paint):
    h=thick*.5
    if x<u:u,x=x,u;v,y=y,v
    poly([(u,v-h),(x,y-h),(x,y+h),(u,v+h)],t,paint)
def crest():
    # The waiting-square compass rose and the three northbound services.
    # Two stamped wings, a mountain silhouette and the actual car index.
    for s in (-1,1):
        for i in range(3):
            sweep(s*.369,1.577-i*.115,s*(1.184-.126*i),1.577-i*.115+.064,.053,.018,HONEY if i==0 else BRASS)
    coin(0.,1.426,.411,.019,COPPER,24)
    coin(0.,1.426,.376,.023,HONEY,24)
    coin(0.,1.426,.348,.025,PINE,24)
    coin(.094,1.577,.093,.026,HONEY,12)
    poly([(-.283,1.431),(-.078,1.628),(.071,1.472),(.188,1.542),(.275,1.431)][::-1],.027,WASH)
    rect(0,1.402,.551,.018,.027,SEA)
    for i in range(coach+2):rect((i-(coach+1)*.5)*.084,1.267,.042,.164,.029,HONEY)
def grille(u):
    # Folding each vane in height and depth preserves the shadows and
    # bevel break at a grazing angle. No open hole behind these strips.
    lip(u,1.426,2.411,.724,.017,.01,.043,DEEP,(HULL,WASH,TEAL,PINE))
    for i in range(6):
        x=u-1.143;y=1.161+i*.105
        a=x+2.286
        face([(x,y-.027,.016),(a,y-.027,.016),(a,y+.008,.027),(x,y+.008,.027)],PINE)
        face([(x,y+.008,.027),(a,y+.008,.027),(a,y+.023,.027),(x,y+.023,.027)],LIP)
        face([(x,y+.023,.027),(a,y+.023,.027),(a,y+.047,.013),(x,y+.047,.013)],TEAL)
    for s in [-1,1]:
        rect(u+s*.657,1.426,.062,.626,.028,HULL)
        rect(u+s*.657,1.426,.018,.626,.029,SHIM)
def service(u):
    # Blind maintenance covers. Folded lip, replaceable catch, bottom
    # hinge, twin raised stiffeners. Not coloured as a passenger door.
    for s in (-1,1):
        x=u+s*.598
        lip(x,1.42,1.175,.751,.009,.016,.031,TEAL,(HULL,PINE,LIP,LIP))
        for y in (1.222,1.636):
            lip(x,y,.935,.069,.017,.025,.019,SEA,(PINE,HULL,LIP,LIP))
        for delta in [-.31,.31]:
            rect(x+delta,1.08,.146,.052,.018,PINE)
            rect(x+delta,1.087,.115,.028,.024,SHIM)
        latch=x-s*.348
        rect(latch,1.419,.237,.137,.018,PINE)
        rect(latch,1.448,.168,.062,.024,BRASS)
        rect(latch,1.47,.142,.016,.026,HONEY)
        coin(latch,1.392,.019,.024,SHIM,6)
        rect(x+s*.202,1.414,.228,.096,.02,CLARET if coach==0 else HULL)
        for k in range(coach+2):rect(x+s*.202+.058*(k-(coach+1)*.5),1.411,.027,.049,.024,PEARL)
for coach in (-1,0,1):
    rect(0.,1.42,14.844,1.237,.004,HULL)
    for v in (.866,1.978):
        rect(0.,v,14.844,.081,.006,PINE)
        rect(0.,v+.017,14.844,.019,.008,BRASS)
    for k in range(-2,3):
        u=k*2.816
        lip(u,1.426,2.716,.931,.006,.009,.037,PINE,(TEAL,INK,LIP,LIP))
        if abs(k)==2:grille(u)
        elif abs(k)==1:service(u)
        else:crest()
        for sx in [-1,1]:
            for sy in [-1,1]:
                coin(u+sx*1.279,1.426+sy*.387,.026,.016,BRASS,6)
    for i in range(-3,3):
        lip((i+.5)*2.816,1.426,.084,1.037,.013,.023,.017,SEA,(PINE,PINE,LIP,LIP))
    for s in [-1,1]:
        for u in (7.185,7.267):
            rect(s*u,1.412,.037,.846,.021,HONEY)
mesh=bpy.data.meshes.new('Pressed brass • 21:42')
mesh.from_pydata(verts,[],faces)
mesh.update()
obj=bpy.data.objects.new('AftSheet_2142',mesh)
bpy.context.scene.collection.objects.link(obj)
pig=mesh.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='CORNER')
for p,color in zip(mesh.polygons,shades):
    rgb=tuple(u/255. for u in bytes.fromhex(color))+(1.,)
    for j in p.loop_indices:pig.data[j].color_srgb=rgb
mesh.color_attributes.active_color=pig
mat=bpy.data.materials.new('North Shore Enamel')
mat.use_nodes=True
mat.use_backface_culling=True
bs=mat.node_tree.nodes['Principled BSDF']
vc=mat.node_tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Pigment'
mat.node_tree.links.new(vc.outputs['Color'],bs.inputs['Base Color'])
bs.inputs['Metallic'].default_value=.24
bs.inputs['Roughness'].default_value=.48
mesh.materials.append(mat)
mesh.calc_loop_triangles()
print('PRESSED',len(mesh.loop_triangles),'tris',sum(p.normal.x>=0 for p in mesh.polygons),'reversed')
assert not any(p.normal.x>=0 for p in mesh.polygons)
bpy.context.view_layer.objects.active=obj
obj.select_set(True)
bpy.ops.wm.save_as_mainfile(filepath=str(D/'west_cladding.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(D.parent/'WestService.glb'),export_format='GLB',export_vertex_color='ACTIVE',export_normals=True,export_texcoords=False,export_animations=False,export_cameras=False,export_yup=True)
