"""Nine small press-fit enamel pins, one per optional handwritten reply.
Use Blender 4.3+, next to instruments.py:
blender -b --factory-startup -t 2 --python receipt_pins.py -- ../
"""
from pathlib import Path
import sys,math
import bpy,bmesh
sys.path.insert(0,str(Path(__file__).parent.resolve()))
import instruments as kit
from instruments import OUT,MAT,V,box,cyl,Z,hoop,sin,cos,pi,tau
labels=['Steam','Tern','Star','Pipes','Fish','Knot','Ticket','Ginkgo','Night']
inks=['cherry','pine','slate','glass','sea','wine','slate','pine','violet']
def spot(x,y,r,c,h=.0008,z=.005):
    cyl((x,y,z),r,h,c,n=16)
def line(x,y,xx,yy,t,c,z=.005):
    v=V((xx-x,yy-y,0))
    box(((x+xx)/2,(y+yy)/2,z),(v.length,t,.0008),c,Z(math.atan2(v.y,v.x)),b=0)
def part(points,c,z=.005):
    # Raised cloisonne inlay, 0.7 mm.
    m=bmesh.new()
    verts=[m.verts.new((x*.001,y*.001,z)) for x,y in points]
    f=m.faces.new(verts)
    bmesh.ops.triangulate(m,faces=[f])
    m.normal_update()
    for f in m.faces:
        if f.normal.z<0:f.normal_flip()
    kit.merge(m,V((0,0,0)),c)
def cut(i):
    if i==0: # morning buns
        part([(-21,-4),(-16,-15),(16,-15),(21,-4)],'cream')
        for s in [-1,0,1]:
            x=s*.011
            line(x,.000,x-.003,.008,.004,'yellow')
            line(x-.003,.008,x+.001,.016,.004,'yellow',.0057)
    elif i==1:
        part([(-24,11),(-11,8),(0,2),(11,8),(24,11),(8,-2),(3,-5),(7,-19),(0,-13),(-7,-19),(-3,-5),(-8,-2)],'pearl')
    elif i==2:
        part([(sin(-a*pi/5)*(22 if a%2==0 else 10),cos(-a*pi/5)*(22 if a%2==0 else 10)) for a in range(10)],'yellow')
    elif i==3:
        for j in range(4):
            xx=(j-1.5)*.009
            line(xx,-.012,xx,.004+j*.004,.005,'cream')
        line(-.018,-.005,.018,-.005,.004,'pale',.0059)
    elif i==4:
        part([(-22,0),(-11,-9),(2,-10),(13,-4),(21,-12),(19,0),(21,12),(13,4),(2,10),(-11,9)],'pearl')
        spot(-.009,.002,.0025,'ink',z=.0059)
    elif i==5:
        for j in range(2):
            hoop((.009*(2*j-1),0,.005+j*.001),.009,.0024,'cream',n=14,sub=5)
        line(-.018,-.009,.018,.009,.003,'yellow',.0085)
    elif i==6:
        part([(-20,11),(-20,4),(-16,0),(-20,-4),(-20,-11),(20,-11),(20,-4),(16,0),(20,4),(20,11)],'pearl')
        for x in [-.008,.008]:spot(x,0,.0046,'cherry',z=.0059)
    elif i==7:
        part([(-20,7),(-14,13),(-5,16),(0,8),(4,16),(13,14),(20,7),(11,-3),(0,-12),(-11,-3)],'yellow')
        line(0,-.010,.003,-.018,.003,'yellow')
    else:
        spot(0,0,.019,'ink')
        box((0,0,.0058),(.020,.027,.0008),'yellow',b=0)
        line(-.016,.011,.016,.011,.005,'pearl',.0065)
        line(-.016,-.011,.016,-.011,.005,'pearl',.0065)
for i,name in enumerate(labels):
    kit.begin(name)
    cyl((0,0,-.0022),.034,.008,'copper',n=24)
    cyl((0,0,.0022),.0344,.002,'gold',n=24)
    cyl((0,0,.0036),.0298,.0012,inks[i],n=24)
    cut(i)
    for v in kit.bm.verts:
        x,y,z=v.co
        v.co=(-x,z,y)
    kit.bm.normal_update()
    mesh=bpy.data.meshes.new(name)
    kit.bm.to_mesh(mesh)
    kit.bm.free()
    mesh.update()
    mesh.materials.append(MAT)
    mesh.color_attributes.active_color=mesh.color_attributes["Enamel"]
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    mesh.calc_loop_triangles()
    print("RECEIPT PIN",name,len(mesh.loop_triangles),"triangles")
bpy.ops.export_scene.gltf(filepath=str(OUT/"LetterPins.glb"),use_selection=True,export_format="GLB",export_texcoords=False,export_materials='EXPORT',export_attributes=False,export_vertex_color='ACTIVE',export_cameras=False,export_lights=False,export_animations=False,export_extras=False,export_yup=True)
for i,label in enumerate(labels):bpy.data.objects[label].location=((i%3-1)*.09,0,(1-i//3)*.09)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"source"/"Yanhui-pins.blend"),compress=True)
