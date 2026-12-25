"""Read-only audit. python audit.py PATH_TO_ORIGINAL_V64 (writes market-survey.json here)."""
from pathlib import Path
import json,re,struct,hashlib,collections
import sys
root=Path(sys.argv[1]).resolve()  # run against a clean V6.4 copy
gd=lambda key: (root/'game/openstory'/key).read_text()
def survey(file,name):
    return json.loads(re.search(r'const '+name+r' := (\[.*?\n\])',gd(file),re.S).group(1))
lots=survey('market.gd','LOTS')
isles=survey('market_quays.gd','LOTS')
out={}
for grp,rows in [('inner',lots),('outer',isles)]:
    print(grp,len(rows),collections.Counter(r[-1] for r in rows))
    out[grp]=dict(count=len(rows),usage=dict(collections.Counter(r[-1] for r in rows)))
out['inventory']={}
for p in sorted((root/'assets/v63/market').glob('*.glb')):
    with open(p,'rb') as f:
        f.seek(12);n,typ=struct.unpack('<II',f.read(8));L=json.loads(f.read(n))
    o=dict(size=p.stat().st_size,nodes=len(L['nodes']),meshes=len(L['meshes']),vertices=sum(L['accessors'][p['attributes']['POSITION']]['count'] for m in L['meshes'] for p in m['primitives']),triangles=sum(L['accessors'][p['indices']]['count'] for m in L['meshes'] for p in m['primitives'])//3,materials=[m.get('name') for m in L['materials']])
    print(p.name, o)
    out['inventory'][p.name]=o
out['sha256']={str(p.relative_to(root)):hashlib.sha256(p.read_bytes()).hexdigest() for p in [root/'project.godot',*sorted((root/'game/openstory').glob('market*gd')),root/'game/openstory/stage.gd',root/'game/openstory/director.gd',root/'assets/v63/market/market.glb']}
Path('market-survey.json').write_text(json.dumps(out,indent=2,ensure_ascii=False)+'\n')
