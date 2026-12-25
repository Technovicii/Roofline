# Six replies from optional neighbours; seventh card marks the runner's own
# reply only after their explicit choice. Blender 4.3, all dimensions metres.
# blender -b --factory-startup --python reply_cards.py -- ../
# Shared meter-scale modelling helpers and palette live in instruments.py.
from pathlib import Path
import sys, bpy, bmesh
sys.path.insert(0,str(Path(__file__).resolve().parent))
import instruments as kit
from instruments import M,V,box,cyl,Z,Y,X,hoop,rod,rgb,pi,cos,sin,tau,OUT,MAT
labels=["Spring","Parasol","Lifering","Frost","Gauze","Lantern","Runner"]
inks=["pine","cherry","red","glass","wine","warm","cherry"]
objects=[]
def spot(x,y,r,col,h=.005,z=.005):
    cyl((x,y,z),r,h,col,n=18)
def stroke(ax,ay,bx,by,brush,col,z=.009):
    direction=V((bx-ax,by-ay,0))
    from math import atan2
    box(((ax+bx)*.5,(ay+by)*.5,z),(direction.length,brush,.002),col,Z(atan2(by-ay,bx-ax)),b=0)
def ellipse(x,y,w,h,angle,col,z=.011):
    part=bmesh.new()
    bmesh.ops.create_cone(part,cap_ends=True,cap_tris=False,segments=12,radius1=1,radius2=1,depth=1,matrix=M.Diagonal((w,h,.002,1.)))
    part.normal_update()
    kit.merge(part,V((x,y,z)),col,Z(angle))
def emblem(k):
    dark=inks[k]
    if k==0: # valve and drop
        spot(0,-.007,.021,dark,.002,.009)
        ellipse(-.005,.007,.009,.024,-.469,dark,.010)
        ellipse(.005,.007,.009,.024,.469,dark,.011)
        stroke(-.012,-.004,-.011,-.013,.004,"cream",.014)
    elif k==1:
        stroke(.001,.004,.001,-.022,.005,"ink")
        stroke(.001,-.022,-.007,-.024,.005,"ink")
        stroke(-.007,-.024,-.013,-.017,.005,"ink")
        spot(0,.004,.026,dark,.003,.011)
        box((0,-.014,.014),(.055,.033,.002),"pearl",b=0)
        stroke(0,.02,0,-.023,.004,"warm",.017)
        stroke(.001,-.022,-.009,-.024,.004,"warm",.018)
        stroke(-.009,-.024,-.012,-.016,.005,"warm",.019)
        stroke(-.009,.006,-.003,.024,.004,"salmon",.015)
    elif k==2:
        spot(0,0,.029,dark,.002,.009)
        for j in range(4):
            a=.785+j*pi/2
            box((.022*cos(a),.022*sin(a),.011),(.014,.013,.002),"cream",Z(a),b=0)
        spot(0,0,.015,"slate",.002,.013)
        spot(0,0,.012,"pearl",.002,.015)
    elif k==3:
        for j in range(6):
            a=j*pi/3
            stroke(0,0,.030*cos(a),.030*sin(a),.005,dark,.009+j*.00035)
            for sign in [-1,1]:
                stroke(.017*cos(a),.017*sin(a),.027*cos(a+.37*sign),.027*sin(a+.37*sign),.0032,dark,.012+j*.00035)
    elif k==4:
        for j in range(2):
            box((0,0,.01+j*.003),(.054,.019,.002),"cherry",Z(j*pi/2),b=0)
    elif k==5:
        spot(0,0,.024,"warm",.002,.009)
        ellipse(0,0,.017,.025,.03,"yellow",.011)
        box((0,0,.014),(.004,.05,.002),"ochre",b=0)
        for m in [-1,1]:
            box((0,m*.024,.014),(.029,.006,.002),"warm",b=0)
    else:
        spot(0,0,.031,"cherry",.002,.009)
        stroke(-.021,.002,-.007,-.012,.008,"cream",.011)
        stroke(-.007,-.012,.022,.015,.008,"cream",.013)
def card(k):
    dark=inks[k]
    kit.begin(labels[k])
    # Edges of each slip are doubled. Rounded brass spring clips hook to the lip.
    box((0,-.003,-.001),(.193,.150,.003),dark,b=0)
    box((0,.0,.001),(.190,.146,.003),"pearl",b=0)
    for side in [-1,1]:
        box((side*.088,0,.004),(.003,.131,.002),dark,b=0)
        box((0,.065*side,.004),(.178,.003,.002),dark,b=0)
    for y in [-.014,.004,.022]:
        box((.035,y,.004),(.083,.0017,.001),"ceramic",b=0)
    # Stamp on the left, engine text fits the actual signature block at right.
    old=set(kit.bm.verts)
    emblem(k)
    for vert in kit.bm.verts:
        if vert not in old:
            vert.co.x-=.048
            vert.co.y+=.009
    for row in [0,1]:
        line=-.040-row*.011
        for t in range(4):
            x=-.069+t*.036
            stroke(x,line,x+.021+.007*sin(k+t),line+sin(k+t*1.2)*.003,.003,"rain" if k!=6 else "red",.005)
    box((0,.068,.005),(.042,.028,.009),"gold",b=0)
    box((0,.075,-.001),(.043,.012,.017),"copper",b=0)
    cyl((0,.064,.011),.006,.002,"warm",n=8)
    mesh=bpy.data.meshes.new(labels[k])
    kit.bm.to_mesh(mesh)
    kit.bm.free()
    mesh.update()
    mesh.materials.append(MAT)
    mesh.color_attributes.active_color=mesh.color_attributes["Enamel"]
    obj=bpy.data.objects.new(labels[k],mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    mesh.calc_loop_triangles()
    print("REPLY",labels[k],len(mesh.loop_triangles),"tri",len(mesh.vertices),"vertices")
    return obj
for i in range(7):
    objects.append(card(i))
bpy.ops.export_scene.gltf(filepath=str(OUT/"ReplyCards.glb"),use_selection=True,export_format="GLB",export_texcoords=False,export_materials='EXPORT',export_attributes=False,export_vertex_color='ACTIVE',export_cameras=False,export_lights=False,export_animations=False,export_extras=False,export_yup=True)
for k,obj in enumerate(objects):
    obj.location=((k-3)*.231,0,0)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"source"/"Yanhui-replies.blend"),compress=True)

