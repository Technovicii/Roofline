"""Post-merge integration of the Beta 3 environment into a Beta 2 roof.
No changes to gameplay. Usage from Beta 3 root: python3 tools/apply_beta3_rim.py
Idempotent. Deliberately refuse changes on the wrong edition or architecture.
"""
from pathlib import Path
import sys
root=Path(__file__).resolve().parent.parent
path=root/'game'/'escape'/'roof.gd'
if not (root/'assets'/'beta3'/'escape'/'Cutwater.glb').is_file():sys.exit('Missing Cutwater.glb; not a Beta 3 tree.')
s=path.read_text()
if 'cutwater.setup(self)' in s:
    assert all(x in s for x in ('cutwater.begin','cutwater.seal()','cutwater.building','cutwater.gate','cutwater.set_economy'))
    if 'cutwater.begin(plan.zone)' in s:
        old='\t_box(METAL,Vector3(x,-.92,z),Vector3(w-.015,1.04,length),IRON)'
        assert old in s, 'Unknown soffit version'
        s=s.replace(old,'\t# Blender soffit batched with this cell in cutwater.begin().',1)
        s=s.replace('cutwater.begin(plan.zone)','cutwater.begin(plan.zone,plan.floors)',1)
        s=s.replace('rng.randf()<.53','rng.randf()<.39').replace('w*.5+.15','w*.513+.075')
        path.write_text(s)
        print('Cutwater soffit upgrade applied.')
    print('Cutwater already linked.')
    sys.exit(0)
def once(a,b):
    global s
    if s.count(a)!=1:sys.exit('Escape source differs at: '+a)
    s=s.replace(a,b,1)
once('const Route = preload("res://game/escape/route.gd")','const Route = preload("res://game/escape/route.gd")\nconst Cutwater = preload("res://game/escape/beta3_art.gd")\nvar cutwater := Cutwater.new()')
once('func init(mats: Array,box: BoxMesh) -> void:', 'func init(mats: Array,box: BoxMesh) -> void:\n\tcutwater.setup(self)')
once('func detail(city: Node,economy: bool) -> void:', 'func detail(city: Node,economy: bool) -> void:\n\tcutwater.set_economy(economy)')
once('\t_box(METAL,Vector3(x,-.92,z),Vector3(w-.015,1.04,length),IRON)', '\t# Blender soffit batched with this cell in cutwater.begin().')
once('func _skyline(rng: RandomNumberGenerator) -> void:', 'func _skyline(rng: RandomNumberGenerator) -> void:\n\tcutwater.begin(plan.zone,plan.floors)')
start = s.index('\t\t\t\t_box(CITY,Vector3(x,(alt-66)*.5,z)')
end = s.index('\t\t# A lower rail deck',start)
s=s[:start]+'''\t\t\t\tvar depth := rng.randf_range(10.,15.)
\t\t\t\t_box(CITY,Vector3(x,(alt-66)*.5,z),Vector3(w,alt+66,depth),c)
\t\t\t\tvar featured := ring==0 and rng.randf()<.39
\t\t\t\tcutwater.building(x,z,alt,w,depth,side,ring,featured)
\t\t\t\tif ring==0:
\t\t\t\t\t_box(TAPE,Vector3(x-side*(w*.513+.075),alt+.16,z),Vector3(.07,.18,depth-.16),accent)
'''+s[end:]
start=s.index('\t\tvar xp: float = plan.a',s.index('func _skyline('))
end=s.index('func _pickups()',start)
assert 'func _roofline(' in s[start:end]
assert s[start:end].count('func ')==1, 'Review additional roof hooks before integration.'
s=s[:start]+'''\t\tvar xp: float = plan.a
\t\tcutwater.gate(xp)
\t\tfor s: int in [-1,1]:
\t\t\t_box(TAPE,Vector3(xp+s*5.9,2.66,-1.603),Vector3(.115,3.29,.04),accent)
\t\t_box(TAPE,Vector3(xp,5.08,-1.56),Vector3(11.46,.053,.055),accent)
\tcutwater.seal()

'''+s[end:]
path.write_text(s)
print('Cutwater linked:',path)
