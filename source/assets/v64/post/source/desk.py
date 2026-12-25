"""Desk light photo booth for the original delivery items.
Render from actual editable models at build time. No extra game render passes.
Blender 4.3.2: blender -b -t 2 --python desk.py -- <output-dir> [FoldedRed DoctorBag ...]
Keep beside Yanhui-carry.blend and Yanhui-post.blend. Use 'Switch' alone for the dispatch proof. The actual playable models are never overwritten.
"""
import bpy,bmesh,sys,pathlib
from mathutils import Vector as V
from math import radians
args=sys.argv[sys.argv.index('--')+1:]
out=pathlib.Path(args[0]).resolve()
out.mkdir(parents=True,exist_ok=True)
relay_still=args[1:]==['Switch']
source=pathlib.Path(__file__).resolve().parent/('Yanhui-post.blend' if relay_still else 'Yanhui-carry.blend')
bpy.ops.wm.open_mainfile(filepath=str(source))
scene=bpy.context.scene
scene.render.engine='CYCLES'
scene.cycles.device='CPU'
scene.cycles.samples=48
scene.cycles.use_denoising=False
scene.cycles.use_adaptive_sampling=True
scene.cycles.adaptive_threshold=.033
scene.cycles.max_bounces=3
scene.cycles.transparent_max_bounces=4
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=-0.28
scene.render.film_transparent=True
scene.render.resolution_x=scene.render.resolution_y=300
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.image_settings.color_mode='RGBA'
scene.render.image_settings.color_depth='8'
scene.render.image_settings.compression=68
scene.render.use_file_extension=True
world=bpy.data.worlds.new("Warm window")
world.use_nodes=True
scene.world=world
world.node_tree.nodes.get("Background").inputs[0].default_value=(.77,.875,1.,1.)
world.node_tree.nodes.get("Background").inputs[1].default_value=.46
def create(name,light,at,energy=0.,hue=None,width=.4):
    obj=bpy.data.objects.new(name,light)
    scene.collection.objects.link(obj)
    obj.location=V(at)
    obj.rotation_euler=(-V(at)).to_track_quat('-Z','Y').to_euler()
    if hue:
        light.energy=energy
        light.color=hue
        light.shape='DISK'
        light.size=width
    return obj
create("Daylight",bpy.data.lights.new("North window",'AREA'),(-.41,-.32,.39),4.4,(1.,.91,.78),.46)
create("Water",bpy.data.lights.new("Reflection",'AREA'),(.37,-.32,.10),2.25,(.69,.84,1.),.56)
create("High edge",bpy.data.lights.new("Warm kick",'AREA'),(.15,.32,.35),5.7,(1.,.82,.55),.27)
lens=bpy.data.cameras.new("Product orthographic")
lens.type='ORTHO'
lens.clip_start=.02
cam=create("Desk",lens,(0,-1,.24))
scene.camera=cam
angles={"DoctorBag":(.32,-1.,.26),"FoldedRed":(.21,-1.,.24),"WaterKey":(-.43,-1.,.34),"ColdStore":(.39,-1.,.23),"BuoyKit":(.25,-1.,.34),"CountSheets":(.29,-1.,.24),"FerryPass":(-.27,-1.,.16)}
def capture(name):
    item=bpy.data.objects[name]
    item.location=(0,0,0)
    if relay_still:
        # Keep only the enamel head, not the fixed roof pedestal.
        angles[name]=(-.27,-1.,.19)
        mesh=bmesh.new()
        mesh.from_mesh(item.data)
        bmesh.ops.delete(mesh,geom=[v for v in mesh.verts if v.co.z<.495],context='VERTS')
        # Printed only after successful commissioning: II / III / I.
        # Move each complete front switch rather than shearing the cap.
        layer=mesh.loops.layers.color.get('Enamel')
        for k,slot in enumerate((1,2,0)):
            x=(k-1)*.129
            todo=[v for v in mesh.verts if v.co.y<-.217 and abs(v.co.x-x)<.041]
            done=set()
            while todo:
                v=todo.pop()
                if v in done: continue
                done.add(v)
                todo.extend(e.other_vert(v) for e in v.link_edges)
            if not 8<=len(done)<64:raise ValueError('Switch island changed: '+str(len(done)))
            for v in done:v.co.z+=.040*(slot-k)
        if layer:
            for f in mesh.faces:
                if all(v.co.y<-.162 and abs(v.co.z-.788)<.015 for v in f.verts):
                    for loop in f.loops:loop[layer]=(.43,.97,.78,1.)
        for v in mesh.verts:
            v.co=(v.co-V((0.,0.,.712)))*.295
        mesh.to_mesh(item.data)
        mesh.free()
    # Only the external harness is left behind when a parcel is handed over.
    if item.vertex_groups.get("MountOnly"):
        group=item.vertex_groups["MountOnly"].index
        omit={v.index for v in item.data.vertices if any(g.group==group for g in v.groups)}
        if name=="BuoyKit":
            # Its blue quick-release button belongs to the removed harness.
            omit.update(v.index for v in item.data.vertices if v.co.x**2+(v.co.z+.004)**2<.03**2)
        mesh=bmesh.new()
        mesh.from_mesh(item.data)
        bmesh.ops.delete(mesh,geom=[v for v in mesh.verts if v.index in omit],context="VERTS")
        mesh.to_mesh(item.data)
        mesh.free()
    for ob in scene.objects:
        if ob.type=='MESH':ob.hide_render=(ob!=item)
    ray=V(angles[name]).normalized()
    rotation=(-ray).to_track_quat('-Z','Y')
    cam.rotation_euler=rotation.to_euler()
    bpy.context.view_layer.update()
    cloud=[rotation.inverted()@(item.matrix_world@v.co) for v in item.data.vertices]
    lo=V([min(w[k] for w in cloud) for k in range(3)])
    hi=V([max(w[k] for w in cloud) for k in range(3)])
    centre=rotation@((lo+hi)*.5)
    cam.location=centre+ray*.85
    lens.ortho_scale=max(hi.x-lo.x,hi.y-lo.y)*1.115
    scene.render.filepath=str(out/(name+".png"))
    bpy.ops.render.render(write_still=True)
    print("DESK",name,lens.ortho_scale)
for name in args[1:] or angles:capture(name)

