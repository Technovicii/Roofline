# ROOFLINE / Yanhui. Cut the common tray out of the original pharmacy prop.
# cd assets/v64/post/source && blender -b --factory-startup --python empty_tray.py
import bpy,bmesh,pathlib
src=pathlib.Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
with bpy.data.libraries.load(str(src/'Yanhui-post.blend'),link=False) as (original,local):
    assert 'Pharmacy' in original.objects
    local.objects=['Pharmacy']
obj=local.objects[0]
bpy.context.scene.collection.objects.link(obj)
obj.name='EmptyTray'
obj.location=(0.,0.,0.)
obj.data.name=obj.name
bm=bmesh.new()
bm.from_mesh(obj.data)
# Top of the four cream anchor heads is 0.138 m. Delete complete connected
# components touching the parcel; preserve every other original bevel and UV.
drop=set(v for v in bm.verts if v.co.z>.139)
front=list(drop)
while front:
    v=front.pop()
    for e in v.link_edges:
        u=e.other_vert(v)
        if u not in drop: drop.add(u); front.append(u)
bmesh.ops.delete(bm,geom=list(drop),context='VERTS')
bm.to_mesh(obj.data)
bm.free()
obj.data.update()
assert abs(max(v.co.z for v in obj.data.vertices)-.138)<.0001
assert abs(min(v.co.z for v in obj.data.vertices))<.0001
bpy.context.view_layer.objects.active=obj
obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(src.parent/'EmptyTray.glb'),use_selection=True,export_format='GLB',export_texcoords=False,export_materials='EXPORT',export_attributes=False,export_vertex_color='ACTIVE',export_cameras=False,export_lights=False,export_animations=False,export_extras=False,export_yup=True)
bpy.ops.wm.save_as_mainfile(filepath=str(src/'Yanhui-tray.blend'),compress=True)
obj.data.calc_loop_triangles()
print('Removed parcel, retained tray:',len(obj.data.loop_triangles),'triangles')
