"""Local u is metres west of x=-180, local v metres south of z=29."""
extent=(0,40,-10,29)
origin=(-180,0,29)
# name, minimum u, maximum u, minimum v, maximum v, bottom, top, footstep
# sound code 0 stone, 1 metal, 3 wood
stand=[
 ('SilkQuay',-.125,40,-10,29,-5.,0.,0),
 ('QuayWestCoping',39.56,40,-10,29,0,1.2,0),
 ('QuaySouthCoping',0,39.56,28.56,29,0,1.2,0),
 ('QuayNorthCoping',0,39.56,-10,-9.56,0,1.2,0),
 ('MillWestWall',36.65,37,-4.,21.7,0,7.45,0),
 ('MillInnerSpine',27.09,27.49,-4.,21.7,0,7.35,0),
 ('MillSouthWall',27.49,36.65,21.30,21.70,0,7.45,0),
 ('MillNorthWall',27.49,36.65,-4,-3.58,0,7.45,0),
 ('LowerLoading',24.00,26.65,22.2,24.45,0,1.08,3),
 ('CoveredGallery',22.2,27.1,-4,22.25,2.92,3.18,3),
 ('LiftCageLanding',24.,26.97,16.65,20.25,5.08,5.35,1),
 ('UpperWalk',22.46,27.10,-4,16.35,7.29,7.56,3),
 ('UpperWall',22.82,23.28,-4.,16.35,3.18,7.28,0),
 ('TopParapet',22.40,22.60,-4,13.65,7.56,8.36,0),
 ('TopNorthRailing',22.6,27.1,-4,-3.80,7.56,8.42,1),
 ('TopSkylightWall',27.1,27.5,-4.,16.35,7.45,8.56,0),
 ('RoofEdgeBlock',27.49,36.65,-3.58,21.30,7.40,8.8,0),
]
for i,v in enumerate((-3.88,1.18,6.25,11.32,16.39,21.45)):
    stand.append((f'MillArcadePier{i}',22.83,23.36,v-.25,v+.25,0,2.92,0))

if __name__=='__main__':
    import json,pathlib
    base=pathlib.Path(__file__).resolve().parents[4]
    lib=base/'game/openstory/cinema_silk_court.gd'
    s=lib.read_text()
    off=s.index('const PLOTS :=')
    end=s.index('\nstatic func ',off)
    rows=[f'    {json.dumps(item,ensure_ascii=False)},' for item in stand]
    lib.write_text(s[:off]+'const PLOTS := [\n'+'\n'.join(rows)+'\n]\n'+s[end:])
    round5=lambda r:round(r,5)
    manifest=[]
    for n,u0,u1,v0,v1,h0,h1,sound in stand:
        center=[round5(origin[0]-(u0+u1)*.5),round5((h0+h1)*.5),round5(origin[2]+(v0+v1)*.5)]
        size=[round5(u1-u0),round5(h1-h0),round5(v1-v0)]
        manifest.append(["StaticBody3D",1,1,False,[[1.0,0.0,0.0],[0.0,1.0,0.0],[0.0,0.0,1.0],center],size,sound])
    lib.parents[3].joinpath('additions.json').write_text(json.dumps({'0':manifest},ensure_ascii=False,indent=2)+'\n')
