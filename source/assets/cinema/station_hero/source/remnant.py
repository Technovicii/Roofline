"""Extract the unchanged neighbours from the editable V6.4 input blend.
Reproduces V6.4's original batching without changing the base project or its colliders.
"""
from pathlib import Path
import os, bpy, bmesh, json
here=Path(__file__).resolve().parent
assets=Path(os.environ.get('ROOFLINE_BASE_ASSETS',here.parents[2]))
source=assets/'v63/station/source/station_terminal.blend'
bpy.ops.wm.open_mainfile(filepath=str(source))
head=('Restored','NightLocal','LastLocal','LastGlass','HillFlats','Esplanade','AmberWhistles')
obs=[ob for ob in bpy.context.scene.objects if ob.type=='MESH' and not ob.name.startswith(head) and ob.location.x>19 and ob.location.y>=0 and ob.name!='ClockBalcony']
keeper=next(ob for ob in obs if ob.name=='ClockOffice')
# All north-facing geometry and retained interactive coordinates stay put.
bm=bmesh.new();bm.from_mesh(keeper.data)
bmesh.ops.delete(bm,geom=[f for f in bm.faces if min((keeper.matrix_world @ v.co).y for v in f.verts)<41.93],context='FACES')
bm.to_mesh(keeper.data);bm.free()
bpy.ops.object.select_all(action='DESELECT')
for ob in obs:ob.select_set(True)
bpy.context.view_layer.objects.active=obs[0]
bpy.ops.object.join()
obj=obs[0]
obj.name='DistrictWithoutOffice'
obj.data.name=obj.name
# The new packed mesh keeps named glTF material slots but no duplicate texture files.
for m in obj.data.materials:
    if m:m.use_nodes=False
bpy.ops.export_scene.gltf(filepath=str(here.parent/'DistrictWithoutOffice.glb'),export_format='GLB',use_selection=True,export_materials='EXPORT',export_image_format='NONE',export_vertex_color='ACTIVE',export_normals=True,export_texcoords=True,export_cameras=False,export_lights=False,export_animations=False,export_yup=True)
