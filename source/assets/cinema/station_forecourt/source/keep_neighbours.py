"""Recreate only the original south-central static art batch minus the two
ticket pavilion walls. Building footprints and original COL_ nodes stay in the game."""
from pathlib import Path
import os, bpy, bmesh
here=Path(__file__).resolve().parent
assets=Path(os.getenv("V7_ASSETS",here.parents[2]))
bpy.ops.wm.open_mainfile(filepath=str(assets/'v63/station/source/station_terminal.blend'))
skip=('Restored','NightLocal','LastLocal','LastGlass','HillFlats','Esplanade','AmberWhistles')
orig=[o for o in bpy.context.scene.objects if o.type=='MESH' and not o.name.startswith(skip) and -19<=o.location.x<=19 and o.location.y<0]
for o in orig:
 if o.name not in ("CabinetWest","CabinetEast"):continue
 # Keep south-facing enamel signs and their brackets in original position,
 # not actual faces and glazing of either pavilion.
 m=bmesh.new();m.from_mesh(o.data)
 bmesh.ops.delete(m,geom=[f for f in m.faces if max((o.matrix_world @ v.co).y for v in f.verts)>-24.085 or min((o.matrix_world @ v.co).z for v in f.verts)<2.665 or max((o.matrix_world @ v.co).z for v in f.verts)>3.38],context='FACES')
 # Preserve board, beading and glyphs as one object against the new piers.
 for v in m.verts:v.co.y-=.17
 m.to_mesh(o.data);m.free()
bpy.ops.object.select_all(action='DESELECT')
for o in orig:o.select_set(True)
bpy.context.view_layer.objects.active=orig[0]
bpy.ops.object.join()
kg=orig[0];kg.name='ForecourtNeighbours';kg.data.name=kg.name
for m in kg.data.materials:
 if m:m.use_nodes=False
bpy.ops.export_scene.gltf(filepath=str(here.parent/'ForecourtNeighbours.glb'),export_format='GLB',use_selection=True,export_materials='EXPORT',export_image_format='NONE',export_vertex_color='ACTIVE',export_normals=True,export_texcoords=True,export_cameras=False,export_lights=False,export_animations=False,export_yup=True)
