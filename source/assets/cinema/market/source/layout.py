"""Optional editor helper, for Blender 4.3.2.
Open teabank.blend, then run this file in the script editor to pull the
shipping placements back into a collection as linked duplications. No game
scripts execute, no text blocks change and the file is not saved automatically.
Inspect one focus at a time to keep RAM low. Values are east/north in metres.
Set RANGE=-1 for the entire overlay (17k+ objects; not for low-memory systems).
"""
import base64,bpy,json,struct,zlib
from pathlib import Path
from mathutils import Matrix
FOCUS=(-30.0,20.0)
RANGE=22.
SRC=Path(bpy.data.filepath).resolve().parent
plan=(SRC.parents[3]/'game/openstory/cinema_teabank_layout.gd').read_text(encoding='utf-8')
table,raw=[json.loads(next(l.split(' = ',1)[1] for l in plan.splitlines() if l.startswith('const '+s+' = '))) for s in ('TABLE','ROWS')]
matrices=iter(struct.iter_unpack('<12f',zlib.decompress(base64.b64decode(raw))))
layer=bpy.data.collections.new('Bell Market / %.1f E %.1f N'%FOCUS)
bpy.context.scene.collection.children.link(layer)
for key,end,grade,n in table:
    for _ in range(n):
        a,b,c,x,d,e,f,z,g,h,i,v=next(matrices)
        if RANGE>0 and (x-FOCUS[0])**2+(-v-FOCUS[1])**2 > RANGE**2:continue
        ob=bpy.data.objects.new(key,bpy.data.objects[key].data)
        ob.matrix_world=Matrix(((a,-c,b,x),(-g,i,-h,-v),(d,-f,e,z),(0,0,0,1)))
        layer.objects.link(ob)
print('Preview collection:',layer.name,'/ linked objects:',len(layer.objects))
