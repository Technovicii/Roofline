"""Yanhui / folded companion. Blender 4.3.2. No rig, textures, lights or clips.
One folded sheet, expressed by nine letterpress-ink shape targets. Its poses
are visual approximations; game input, timers and collisions never depend on
them. Authoring coordinates are lateral / altitude / forward, in metres.
Run: blender -b --factory-startup --python paper.py -- <folder>
"""
import sys,pathlib,bpy,math
from mathutils import Vector as V
from math import sin,cos,pi,tau
OUT=pathlib.Path(sys.argv[sys.argv.index("--")+1]) if "--" in sys.argv else pathlib.Path(__file__).parent.parent
OUT.mkdir(parents=True,exist_ok=True); (OUT/"source").mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.edit.use_global_undo=False
bpy.context.preferences.filepaths.save_version=0
POSES=("Still","StrideL","StrideR","Leap","Tuck","Hold","Mantle","Glide","Brake","Slide")
def build(name):
    xyz=[]; faces=[]; pigment=[]
    def add(p,t):
        xyz.append(V((p[0],p[2],p[1])))
        pigment.append(t)
        return len(xyz)-1
    def fold(a,b,r,t=0.,taper=.71,n=4):
        a,b=V(a),V(b)
        w=(b-a).normalized()
        ref=V((1,0,0)) if abs(w.x)<.85 else V((0.,0.,1.))
        side=w.cross(ref).normalized()
        other=w.cross(side)
        def rim(o,d):
            return [add(o + (cos(tau*i/n)*side+sin(tau*i/n)*other)*d,t) for i in range(n)]
        lo=rim(a,r)
        hi=rim(b,taper*r)
        faces.append(lo)
        faces.append(hi[::-1])
        for i in range(n):
            faces.append([lo[i-1],hi[i-1],hi[i],lo[i]])
    def diamond(a,b,c,d,kind):
        # Two offset faces keep the sheet visible from either side. Opposite
        # faces never share the same indices or occupy exactly the same plane.
        for sign in (-1,1):
            pts=[add(p+V((0,.00085*sign,0)),kind) for p in (a,b,c,d)]
            for tr in ([0,1,2],[2,1,3]):
                v=[pts[i] for i in tr]
                faces.append(v if sign>0 else v[::-1])
    ratio=1
    if name=="Still":
        low=(.91,0);high=(1.38,.02)
        legs=[(.51,.032,.121,.015),(.51,.001,.121,-.041)]
        arms=[(1.07,.009,.847,.103),(1.07,.008,.84,.03)]
    elif name.startswith("Stride"):
        low=(.96,0);high=(1.395,.123)
        legs=[(.683,.306,.167,.171),(.532,-.139,.309,-.51)]
        arms=[(1.145,-.172,.982,.025),(1.094,.279,1.31,.465)]
        if name=="StrideR": legs.reverse();arms.reverse()
    elif name=="Leap":
        low=(1.04,0);high=(1.41,.18)
        legs=[(.92,.39,.56,.105),(.723,-.215,.496,-.528)]
        arms=[(1.32,-.188,1.11,-.352),(1.49,.361,1.71,.461)]
    elif name=="Tuck":
        low=(.437,-.045);high=(.595,.235)
        legs=[(.389,.281,.106,-.006),(.420,.232,.127,-.238)]
        arms=[(.329,.341,.244,.094),(.278,.355,.241,.121)]
    elif name=="Hold":
        low=(.823,-.021);high=(1.227,.043)
        legs=[(.474,.171,.126,.019),(.56,.195,.241,.170)]
        arms=[(1.434,.144,1.69,.228),(1.434,.144,1.69,.228)]
    elif name=="Mantle":
        low=(.93,-.011);high=(1.256,.313)
        legs=[(.53,-.126,.105,-.241),(.91,.331,.762,.559)]
        arms=[(1.114,.238,1.016,.478),(1.103,.347,1.026,.579)]
    elif name in ("Glide","Brake"):
        brake=name=="Brake"
        low=(.968,-.047);high=(1.346,.191) if brake else (1.234,.312)
        legs=[(.612,-.222,.345,-.492),(.586,-.185,.271,-.439)]
        arms=[(1.13,.106,1.061,.163)]*2 if brake else [(1.20,.166,1.26,.276)]*2
        ratio=2.35
    else:
        low=(.286,-.087);high=(.583,-.327)
        legs=[(.292,.262,.107,.673),(.446,.239,.128,.551)]
        arms=[(.285,-.383,.076,-.456),(.55,-.045,.41,.243)]
    a=V((0,*low));b=V((0,*high))
    forward=(b-a).normalized()
    fold(a,b,.156,.1,1.21,6)
    fold(a+V((0,-.042,.0)),a+V((0,.11,.0)),.19,.26,.78,5)
    fold(b-V((0,.083,0)),b+V((0,.002,0)),.224,.80,.87,6)
    # The hood and satchel are unmistakable even at low screen coverage.
    face=(b+V((0,.065,.079))) if name in ("Tuck","Slide") else b+V((0,.055,.034))
    fold(face,face+V((0,.213,.019)),.145,.13,.732,6)
    fold(face+V((0,.096,.063)),face+V((0,.115,.139)),.133,.63,.975,4)
    fold(a.lerp(b,.19)+V((0,0,-.104)),a.lerp(b,.83)+V((0,0,-.106)),.149,.95,1.07,4)
    for i,s in enumerate((-1,1)):
        ky,kf,fy,ff=legs[i];ey,ef,wy,wf=arms[i]
        hip=a+V((s*.097,.0,.0))
        knee=V((s*.102,ky,kf))
        foot=V((s*.139,fy,ff))
        upper=b+V((s*.182,-.031,.0))
        elbow=V((s*.219*ratio,ey,ef))
        palm=V((s*.294*ratio,wy,wf))
        if name=="Hold":palm.x=s*.188
        fold(hip,knee,.091,.12,.724)
        fold(knee,foot,.066,.04,.70)
        fold(foot+V((0,-.032,-.055)),foot+V((0,-.033,.14)),.074,.62,.73)
        fold(upper,elbow,.092,.19,.74)
        fold(elbow,palm,.064,.13,.7)
        if name in ("Glide","Brake"):
            rise=.31 if name=="Brake" else .027
            A=b+V((s*.021,.071,-.136));B=b+V((s*1.17,rise,-.368))
            C=a+V((s*.063,.038,-.328));D=a+V((s*.75,rise-.079,-.597))
        else:
            A=b+V((s*.035,.014,-.188));B=b+V((s*.142,-.050,-.182))
            C=a+V((s*.083,.1,-.187));D=a+V((s*.179,.046,-.157))
        diamond(A,B,C,D,.57)
    return xyz,faces,pigment
vertices,triangles,paints=build("Still")
mesh=bpy.data.meshes.new("Paper fold")
mesh.from_pydata(vertices,[],triangles)
mesh.update()
assert not mesh.validate(verbose=True),"invalid paper topology"
# Per-fold UV islands let the stock Godot importer calculate optional tangent
# channels on a fresh import, even though this ink shader only needs colours.
uv=mesh.uv_layers.new(name="Fold islands")
for poly in mesh.polygons:
    for i,idx in enumerate(poly.loop_indices):
        a=tau*i/poly.loop_total
        uv.data[idx].uv=(.5+.48*cos(a),.5+.48*sin(a))
c=mesh.color_attributes.new(name="Ink",type="FLOAT_COLOR",domain="POINT")
for i,t in enumerate(paints):c.data[i].color=(t,t,t,1.)
mesh.color_attributes.active_color=c
obj=bpy.data.objects.new("PaperCourier",mesh)
bpy.context.collection.objects.link(obj)
obj.select_set(True);bpy.context.view_layer.objects.active=obj
for pose in POSES:
    coords,faces,unused=build(pose)
    assert faces==triangles and len(coords)==len(vertices),pose
    shape=obj.shape_key_add(name=pose,from_mix=False)
    for i,p in enumerate(coords):shape.data[i].co=p
obj.data.shape_keys.use_relative=True
mesh.calc_loop_triangles()
print("PAPER",len(vertices),"vertices",len(mesh.loop_triangles),"triangles",len(POSES)-1,"folds")
bpy.ops.export_scene.gltf(filepath=str(OUT/"PaperCourier.glb"),export_format='GLB',use_selection=True,export_morph=True,export_morph_normal=False,export_texcoords=True,export_vertex_color="ACTIVE",export_animations=False,export_materials='NONE',export_cameras=False,export_lights=False,export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"source"/"Yanhui-paper.blend"),compress=True)

