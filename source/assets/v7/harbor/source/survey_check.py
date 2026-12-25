"""Offline audit, no writes. Run from the complete source project, Python 3.10+.
Confirm that survey.json is derived from the V6.4 fixed envelopes, that every
shipped GLB primitive is UV/tangent mapped, and no animation, skin, camera,
light or collision locator slipped into the harbour art.
"""
from pathlib import Path
from collections import Counter
import json, struct
here=Path(__file__).resolve().parent
def read(path):
 with path.open('rb') as f:
  magic,version,size=struct.unpack('<4sII',f.read(12))
  assert magic==b'glTF' and version==2 and size==path.stat().st_size
  length,typ=struct.unpack('<I4s',f.read(8));assert typ==b'JSON'
  return json.loads(f.read(length))
survey=json.loads((here/'survey.json').read_text(encoding="utf-8"))
record={k:[] for k in survey}
for obj in read(here.parents[2]/'v64'/'harbor'/'quay.glb')['nodes']:
 name=obj['name']
 if not name.startswith('COL_'):continue
 key=name.split('_')[2]
 if key not in record:continue
 x,h,back=obj.get('translation',[0,0,0])
 w,t,d=obj.get('scale',[1,1,1])
 record[key].append([name,[x,-back,h],[w,d,t],obj.get('rotation',[0,0,0,1])])
assert record==survey, 'Survey drift: do not move anchors to fit a visual'
print('Verified',sum(map(len,record.values())),'surveyed volumes in',len(record),'classes')
scene=read(here.parent/'Quayside.glb')
assert len(scene['materials'])==1
for key in ('animations','skins','cameras','lights','textures','images'):assert not scene.get(key)
counts=Counter()
for obj in scene['nodes']:
 assert 'mesh' in obj and not obj['name'].startswith(('COL_','Power','Wind','Kite','F7_'))
 m=scene['meshes'][obj['mesh']]
 assert len(m['primitives'])==1
 p=m['primitives'][0]
 assert set(p['attributes'])=={'NORMAL','COLOR_0','TANGENT','TEXCOORD_0','POSITION'}
 counts[obj['name'][:2]]+=scene['accessors'][p['indices']]['count']//3
 if obj['name'].startswith('V7_'):
  t=obj['translation']
  a=scene['accessors'][p['attributes']['POSITION']]
  assert any(abs(t[i]+(a['max'][i]+a['min'][i])/2) - (a['max'][i]-a['min'][i])/2 > distance for i,distance in [(0,206),(2,188)])
print('Verified',len(scene['nodes']),'mesh clusters,',sum(counts.values()),'triangles',dict(sorted(counts.items())))
