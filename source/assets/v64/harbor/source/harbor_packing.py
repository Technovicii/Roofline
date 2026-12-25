"""Batch feature colours and bevel metal while keeping local survey boundaries.
Keeps all emission intensities and roughness values independent. No re-welding
across chunks: moving ferries, milestone relays and kites must remain animatable.
Inputs: active Pigment layer, one material per feature before packing.
"""
import bpy
import numpy as np
import math
from pathlib import Path

LABELS=['Filament '+ch for ch in ('~','!','*','+')]+['Enamel and linen','Brushed alloy','Wet lacquer']
PWR=2.65
def gamma(linear):
    def srgb(x):
        return min(1.,max(0.,12.92*x if x<.0031308 else 1.055*x**(1./2.4)-.055))
    return [srgb(a) for a in linear]
def pixels(name,rows,scalar=False):
    # Pad an entire stripe around each sample. Each triangle reads one UV only,
    # so there are no minification gradients or seams across stripe boundaries.
    px=np.ones((16,32*len(rows),4),dtype=np.float32)
    for i,cell in enumerate(rows):
        px[:,32*i:32*i+32,0:3]=cell
    im=bpy.data.images.new(name,width=px.shape[1],height=px.shape[0],alpha=False)
    if scalar:im.colorspace_settings.name='Non-Color'
    im.pixels.foreach_set(px.ravel())
    im.update()
    im.pack()
    return im
def palette():
    base=[];emission=[];params=[]
    for label in LABELS:
        panel=bpy.data.materials[label].node_tree.nodes.get('Principled BSDF')
        assert panel
        port=panel.inputs['Base Color']
        base.append(gamma((1.,1.,1.) if port.is_linked else port.default_value[:3]))
        watts=panel.inputs['Emission Strength'].default_value/PWR
        emission.append(gamma([x*watts for x in panel.inputs['Emission Color'].default_value[:3]]))
        params.append([1.,panel.inputs['Roughness'].default_value,panel.inputs['Metallic'].default_value])
    m=bpy.data.materials.new('共岸 | enamel / wet metal / navigation filaments')
    m.use_nodes=True
    n=m.node_tree.nodes; bind=m.node_tree.links.new; p=n['Principled BSDF']
    def texture(key,rows,y,scalar=False):
        t=n.new('ShaderNodeTexImage')
        t.image=pixels(key,rows,scalar)
        t.location=(-920,y)
        return t.outputs['Color']
    vertex=n.new('ShaderNodeVertexColor')
    vertex.layer_name='Pigment'; vertex.location=(-850,746)
    mul=n.new('ShaderNodeMixRGB');mul.blend_type='MULTIPLY'
    mul.location=(-395,411);mul.inputs[0].default_value=1.
    bind(texture('Port_Spectra',base,481),mul.inputs[1])
    bind(vertex.outputs['Color'],mul.inputs[2])
    bind(mul.outputs[0],p.inputs['Base Color'])
    bind(texture('Port_Phosphor',emission,-281),p.inputs['Emission Color'])
    p.inputs['Emission Strength'].default_value=PWR
    channels=n.new('ShaderNodeSeparateColor')
    channels.mode='RGB';channels.location=(-390,2)
    bind(texture('Port_Metal',params,104,True),channels.inputs[0])
    bind(channels.outputs['Green'],p.inputs['Roughness'])
    bind(channels.outputs['Blue'],p.inputs['Metallic'])
    return m
def pack():
    packed=palette(); idx={m:i for i,m in enumerate(LABELS)}
    before=0;after=0
    for me in bpy.data.meshes:
        old=[m.name for m in me.materials]
        before+=len(old)
        slots=[j for j,m in enumerate(old) if m in idx]
        if len(slots)<2:
            after+=len(old)
            continue
        table=np.array([(idx[m]+.5)/len(LABELS) if m in idx else -1. for m in old],dtype=np.float32)
        mat=np.empty(len(me.polygons),dtype=np.int32)
        span=np.empty_like(mat)
        me.polygons.foreach_get("material_index",mat)
        me.polygons.foreach_get("loop_total",span)
        old_t=np.repeat(table[mat],span)
        view=me.uv_layers.active.data
        uv=np.empty((len(view),2),dtype=np.float32)
        view.foreach_get('uv',uv.ravel())
        mask=old_t>=0.
        uv[mask,0]=old_t[mask]
        uv[mask,1]=.5
        view.foreach_set('uv',uv.ravel())
        mat[table[mat]>=0]=slots[0]
        me.polygons.foreach_set("material_index",mat)
        me.materials[slots[0]]=packed
        for j in reversed(slots[1:]):me.materials.pop(index=j)
        me.update()
        after+=len(me.materials)
    print("HARBOR BATCH",before,"->",after,"surfaces;",len(bpy.data.meshes),"untouched spatial partitions.")
if __name__=='__main__':
    import sys
    pack()
    target=Path(sys.argv[sys.argv.index('--')+1])
    bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_vertex_color='ACTIVE',
        export_normals=True,export_texcoords=True,export_animations=False,export_cameras=False,export_lights=False,export_yup=True,export_extras=False)
