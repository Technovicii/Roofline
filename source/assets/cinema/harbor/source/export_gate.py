# Ported from the project Quayside material exporter. Run via tidal_gate.py only.
def ship():
 material=bpy.data.materials.new('PORT 07 · enamel / mineral / weather seal')
 material.use_nodes=True;material.use_backface_culling=True
 tree=material.node_tree; nodes=tree.nodes
 b=nodes.get("Principled BSDF")
 b.location=(345,65);nodes.get("Material Output").location=(715,55)
 def node(type,x,y):
  n=nodes.new(type);n.location=(x,y);return n
 def texture(name,y):
  t=node('ShaderNodeTexImage',-425,y)
  t.image=bpy.data.images.load(str(v7_path.parent/('HarbourCoats_'+name+'.png')))
  if name!='Base':t.image.colorspace_settings.name='Non-Color'
  t.image.pack()
  t.image.filepath_raw='//../../../v7/harbor/HarbourCoats_'+name+'.png'
  return t
 def link(a,o,b,i):tree.links.new(a.outputs[o],b.inputs[i])
 al=texture('Base',330);v=node('ShaderNodeVertexColor',-415,538);v.layer_name='Patina'
 comp=node('ShaderNodeMixRGB',-53,365);comp.blend_type='MULTIPLY';comp.inputs[0].default_value=1.
 link(al,0,comp,1);link(v,0,comp,2);link(comp,0,b,'Base Color')
 orm=texture('ORM',-33);split=node('ShaderNodeSeparateColor',-53,0)
 link(orm,0,split,0);link(split,1,b,'Roughness');link(split,2,b,'Metallic')
 norm=texture('Normal',-406);mapn=node('ShaderNodeNormalMap',-53,-281)
 mapn.inputs[0].default_value=.72;link(norm,0,mapn,1);link(mapn,0,b,'Normal')
 # Expose all fixed panels as editable Blender polygons, not a flat texture bake.
 light=bpy.data.materials.new('Filament | Brass and amber')
 light.use_nodes=True
 light.use_backface_culling=True
 bs=light.node_tree.nodes.get("Principled BSDF")
 bs.inputs['Emission Color'].default_value=(1.,.487,.179,1.)
 bs.inputs['Emission Strength'].default_value=1.6
 layers={}
 info=collections.defaultdict(lambda:[0,0,0])
 total=0
 for name,(vs,fs,tex,col,idx) in groups.items():
  if not vs:continue
  idx.clear()
  prefix=name[:2]
  if prefix not in layers:
   c=bpy.data.collections.new({'C8':'Load paths & principal silhouettes','L8':'Lamps & lenses','P8':'Portal masonry & districts','W8':'Near pier and gallery finishes','E8':'Pendant lenses','T7':'Harbour signal cloth','H7':'Hero / signal silhouettes','M7':'Arcades / bays and buildings','N7':'Near / drains and industry','D7':'Surface / access and sealant','V7':'Horizon / across the bay'}[prefix])
   layers[prefix]=c;scene.collection.children.link(c)
  centre=V(tuple(round((min(a)+max(a))*.5,2) for a in zip(*vs)))
  m=bpy.data.meshes.new(name);m.from_pydata([tuple(V(v)-centre) for v in vs],[],fs)
  assert len(m.loops)==len(tex)==len(col),name
  uv=m.uv_layers.new(name="Patina UV")
  uv.data.foreach_set("uv",list(itertools.chain.from_iterable(tex)))
  vc=m.color_attributes.new(name="Patina",type='BYTE_COLOR',domain='CORNER')
  m.color_attributes.active_color=vc
  vc.data.foreach_set('color',list(itertools.chain.from_iterable(col)))
  m.materials.append(light if prefix in ['L8','E8'] else material)
  if m.validate(verbose=True):raise AssertionError(name)
  m.update()
  o=bpy.data.objects.new(name,m);layers[prefix].objects.link(o)
  o.location=centre
  o['note']='SURFACE ONLY • 1m • preserves all V6.4 anchors'
  tri=sum(len(f)-2 for f in fs);total+=tri
  k=info[name.split('_',2)[1]];k[0]+=1;k[1]+=len(vs);k[2]+=tri
  vs.clear();fs.clear();tex.clear();col.clear()
 print('GATE',len(scene.objects),'mesh objects',total,'triangles')
 for k,counts in sorted(info.items()):print('GROUP',k,*counts)
 # Tangents are emitted as part of the glTF and regenerated along native seams by the importer if needed.
 scene['Readme']='Tidal Gate | place at the same origin as quay.glb and Quayside.glb. 1 unit = 1 metre. W8 / E8 indicate near fittings.'
 bpy.ops.wm.save_as_mainfile(filepath=str(home_gate/'TidalGate.blend'),compress=True)
 light.use_nodes=False;light.diffuse_color=(1.,1.,1.,1.);material.use_nodes=False
 material.diffuse_color=(1.,1.,1.,1.)
 bpy.ops.export_scene.gltf(filepath=str(home_gate.parent/'TidalGate.glb'),export_format='GLB',
   export_extras=False, export_yup=True, export_normals=True, export_tangents=True,
   export_vertex_color='ACTIVE', export_animations=False, export_cameras=False, export_lights=False,
   export_apply=False, export_materials='EXPORT',export_image_format='NONE')
ship()
