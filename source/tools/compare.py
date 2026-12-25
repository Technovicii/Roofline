#!/usr/bin/env python3
"""Audit unchanged gameplay and summarize matched engine comparisons."""
import argparse,difflib,hashlib,json
from pathlib import Path
p=argparse.ArgumentParser()
p.add_argument('--base',required=True,type=Path)
p.add_argument('--after',required=True,type=Path)
p.add_argument('--pre-contract',type=Path)
p.add_argument('--post-contract',type=Path)
p.add_argument('--pre-frames',type=Path)
p.add_argument('--post-frames',type=Path)
p.add_argument('--out',required=True,type=Path)
a=p.parse_args()
candidate_modifications={
    'game/openstory/vista/nightshift.gd','game/openstory/market.gd','game/openstory/harbor.gd','game/openstory/station.gd','game/openstory/asset_warm.gd',
    'game/beta3_runner.gdshader','game/v6_lindu.gdshader','game/hud.gd','game/v6_cast.gd','game/runner.gd','game/escape/pursuer.gd','game/city.gd','game/escape/beta3_art.gd',
    'game/escape/roof.gd','game/campaign/director.gd','game/dispatch/pads.gd','game/dispatch/director.gd',
}
old=[]
changed={}
for original in sorted((a.base/'game').rglob('*')):
    if not original.is_file() or original.suffix not in {'.gd','.gdshader','.tscn','.tres'}:continue
    rel=original.relative_to(a.base).as_posix()
    updated=a.after/rel
    assert updated.is_file(), 'Missing game asset '+rel
    u,v=(x.read_bytes() for x in [original,updated])
    if u!=v:
        if rel=='game/hud.gd':
            assert u.replace(b"F I E L D   N O T E S     /     V6.4",b"F I E L D   N O T E S     /     V7 BETA").replace(b"ROOFLINE    /    V6.4",b"ROOFLINE    /    V7 BETA")==v
        assert rel in candidate_modifications, 'Outside the declared visual hooks: '+rel
        changed[rel]=''.join(difflib.unified_diff(u.decode().splitlines(keepends=True),v.decode().splitlines(keepends=True),fromfile='V6.4/'+rel,tofile='V7/'+rel,n=2))
    else:old.append(rel)
for rel in ('game/player.gd','game/keybindings.gd','game/settings.gd','game/openstory/director.gd','game/escape/director.gd','game/escape/route.gd','game/escape/stream.gd','main.tscn'):
    assert (a.base/rel).read_bytes()==(a.after/rel).read_bytes(), 'Protected asset changed: '+rel
base_project=(a.base/'project.godot').read_text()
after_project=(a.after/'project.godot').read_text()
assert base_project.replace('config/version="6.4.0"','config/version="7.0.0-beta"')==after_project,'Engine/physics/settings changed'
stage={}
if a.pre_contract and a.post_contract:
    pre=json.loads(a.pre_contract.read_text())['stage_contracts']
    post=json.loads(a.post_contract.read_text())['stage_contracts']
    assert set(pre)==set(post)==set(str(i) for i in range(3))
    for k,v in pre.items():
        for field in ['anchors','atlas','fall','lifts','contacts','bounds']:
            assert v[field]==post[k][field],f'District {k}: {field} changed'
        stage[k]={key:len(v[key]) for key in ('anchors','contacts','lifts')}
performance={}
if a.pre_frames and a.post_frames:
    pd=json.loads(a.pre_frames.read_text())['measurements']
    qd=json.loads(a.post_frames.read_text())['measurements']
    for key,x in pd.items():
        if key in qd: performance[key]={'V6.4':x,'V7':qd[key]}
report={'unchanged_runtime_files':len(old),'allowed_files_to_review':changed,'stage':stage,'comparison':performance}
a.out.write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')
print('Unchanged',len(old),'changed',list(changed),'districts',stage,'A/B samples',list(performance))
