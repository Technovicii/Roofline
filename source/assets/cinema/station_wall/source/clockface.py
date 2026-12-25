"""North side of the broadcast clock. Blender 4.3.2; metric ENU.
This is a new keyed maintenance system, not a reuse of the old stair surfaces.
Run on the complete project: blender -b -t 2 --factory-startup -P clockface.py
"""
from pathlib import Path
import os
here=Path(__file__).resolve().parent
assets=Path(os.environ.get('V7_ASSETS',here.parents[2]))
prefix=assets/'v7/station/source/works.py'
kit=prefix.read_text().split('for part in ')[0]
kit=kit.replace('here=Path(__file__).resolve().parent','here=prefix.parent')
exec(compile(kit,str(prefix),'exec'))
here=Path(__file__).resolve().parent;root=here.parent
plan=Path(os.environ.get('VENT_PLAN',assets.parent/'game/v7/station_wall.gd'))
ledges=ast.literal_eval(re.search(r'const LEDGES := (\[.*?\n\])',plan.read_text(),re.S)[1])
green=mix(ZINC,'496e6e')
ox=mix(FIRE,'c49b72')
steel=mix(IRON,.571)
iron=mix(IRON,.174)
tread=mix(TREAD,.832)
ivory=mix(ZINC,'eadfc3')
yell=mix(BELL,.903)
light=mix(LIT,.921)
turn=Matrix.Rotation(-pi/2,3,'X')
section('01 • Load-bearing envelopes')
# Quads walk the contour in board direction. Worn front and side bends
# lie just under the bearing plane. No top crest higher than the survey.
def pressure(x,y,z,w,d,r):
    return [V((x+sx*(w/2-r),y+sy*(d/2-r),z)) for sx,sy in [(-1,-1),(1,-1),(1,1),(-1,1)]]
def outline(x,y,w,d,z0,z1,r0,r1,t):
    p=pressure(x,y,z0,w,d,r0);q=pressure(x,y,z1,w,d,r1)
    for i in range(4):quad(p[i-1],p[i],q[i],q[i-1],t)
def bearing(x,y,w,d,lo,hi,j):
    quad(*reversed(pressure(x,y,lo,w,d,.034)),steel)
    outline(x,y,w,d,lo,lo+.046,.034,0,green)
    outline(x,y,w,d,lo+.046,lo+.083,0,0,bronze)
    outline(x,y,w,d,lo+.083,hi-.145,0,0,green if j else ox)
    outline(x,y,w,d,hi-.145,hi-.093,0,0,iron)
    outline(x,y,w,d,hi-.093,hi-.041,0,0,ivory)
    outline(x,y,w,d,hi-.041,hi,0,.048,yell)
    outline(x,y,w,d,hi,hi-.009,.048,.083,iron)
    # Recessed weathered steel plate uses real-world UV coordinates below.
bronze=mix(BELL,.536)
for j,(nm,x0,x1,y0,y1,lo,hi) in enumerate(ledges):
    x=(x0+x1)*.5;y=(y0+y1)*.5;w=x1-x0;d=y1-y0
    begin(nm,(x,y,(lo+hi)*.5))
    bearing(x,y,w,d,lo,hi,j)
    finish()
section("02 • Drip edges, vents and brackets")
for j,(nm,x0,x1,y0,y1,lo,hi) in enumerate(ledges):
    x=(x0+x1)*.5;y=(y0+y1)*.5;w=x1-x0;d=y1-y0
    begin('Support_'+nm,(x,y,hi-.3))
    if j==0:
        for side in S:
            u=x+side*.483
            box((u,y1+.008,.591),(.89,.041,1.018),steel)
            box((u,y1+.031,.584),(.811,.021,.926),green)
            box((u,y1+.044,.722),(.697,.019,.393),iron)
            for k in range(7):
                box((u,y1+.063,.555+.056*k),(.659,.054,.028),bronze,Matrix.Rotation(.291,3,'X'))
            for k in [-.22,.22]:
                box((x+.122*side,y1+.069,.628+k),(.076,.053,.097),iron)
            post((x+.118*side,y1+.098,.628),.024,.505,bronze,8)
            cx=x+side*w*.5
            box((cx+side*.009,y,.57),(.016,d-.147,.906),iron)
            box((cx+side*.023,y,.563),(.024,d-.209,.82),green)
            for k in [-.431,.0,.431]:
                box((cx+side*.041,y+k,.564),(.027,.037,.726),bronze)
    else:
        for s in S:
            u=x+s*(w*.5-.211)
            hbrace=.696 if j==1 else 1.277
            box((u,y0+.103,lo-.5*hbrace),(.221,.182,hbrace+.083),green)
            for k in S:
                beam((u+.046*k,y0+.129,lo-hbrace+.044),(u+.046*k,y1-.196,lo-.021),.067,steel,.137)
            beam((u,y0+.208,lo-hbrace+.077),(u,y1-.183,lo-.033),.036,bronze,.144)
            for z in [lo-hbrace+.138,lo-.077]:
                pipe((u,y0+.178,z),(u,y0+.235,z),.066,yell,6)
            box((u,y,lo-.043),(.177,d-.076,.099),steel)
        truss((x0+.156,y1+.014,lo+.067),(x1-.156,y1+.014,lo+.067),(0.,0.,hi-lo-.207),7 if j==1 else 11,.04,iron,bronze)
        for s in S:
            u=x+s*(w*.5-.154)
            box((u,y1+.041,hi-.189),(.158,.069,.164),steel)
            box((u,y1+.088,hi-.175),(.113,.027,.076),light)
    finish()
    begin('Filigree_'+nm,(x,y,hi))
    for s in S:
        u=x+s*(w*.5-.128)
        for v in [y0+.124,y1-.124]:
            post((u,v,hi-.004),.044,.008,bronze,8)
        for k in range(7):
            box((u,y+(k-3)*.179,hi-.005),(.038,.112,.009),ivory)
        for k in range(3):
            box((x+.37*s,y1-.173-k*.064,hi-.005),(.421,.034,.009),GOLD)
    finish()
section("03 • Runoff / gutter and standoffs")
begin("Pipes",(34.,42.,3.45))
for x in [30.35,33.317,36.59,41.41]:
    def drain_axis(top):
        return (x,42.173,top)
    pipe(drain_axis(.392),drain_axis(6.721),.095,green,12)
    for level in [.466,1.477,2.764,4.211,5.474,6.401]:
        post(drain_axis(level),.122,.092,bronze,10)
        box((x,42.087,level),(.171,.192,.057),steel)
    lathe((x,42.173,6.412),[(0,.113),(.165,.121),(.329,.267),(.376,.284)],steel,12)
    pipe((x,42.173,.438),(x,42.089,.194),.112,iron,10)
    post((x,42.105,.282),.139,.133,steel,10)
for z,dz,t in [(6.752,.129,green),(6.828,.034,bronze)]:
    box((35.,42.135,z),(15.744,.238,dz),t)
finish()
section("04 • Measured weathering / two metre sheet and masonry detailing")
begin('Oxide_Walks',(35.,42.,3.2))
for j,(nm,x0,x1,y0,y1,lo,hi) in enumerate(ledges):
    x=(x0+x1)*.5;y=(y0+y1)*.5;w=x1-x0;d=y1-y0
    pts=pressure(x,y,hi-.009,w,d,.083)
    quad(*pts,tread)
    UU[-8:]=[v for p in pts for v in ((p.x-31.)*.5,(p.y-42.)*.5)]
finish()
begin('Brick_North',(35.,42.,3.4))
def reveal(x0,x1,z0,z1):
    # Face the maintenance lane. Leave all four pre-existing windows exposed.
    vertices=[(x1,42.017,z0),(x0,42.017,z0),(x0,42.017,z1),(x1,42.017,z1)]
    quad(*vertices,BRICK)
    UU[-8:]=[v for p in vertices for v in ((43.-p[0])/1.62,p[2]/1.62)]
for a,b in [(.485,.782),(2.927,3.573),(5.125,5.713),(6.337,6.484)]:
    reveal(27.034,42.966,a,b)
for a,b in [(.782,2.927),(3.573,5.125),(5.713,6.337)]:
    for x in (27.,31.,35.,39.,43.):
        reveal(max(27.034,x-.462),min(42.966,x+.462),a,b)
finish()
section('05 • Brass sashes / fireproof frame and rain drips')
begin('Filigree_Casements',(35.,42.,3.6))
for x in (29.,33.,37.,41.):
    for z in [.848,2.942,3.561,5.129,5.735,6.321]:
        box((x,42.081,z),(3.139,.098,.059),green)
        box((x,42.133,z+.026),(3.116,.049,.022),bronze)
    for a,b in [(.901,2.889),(3.589,5.087)]:
        for s in S:
            box((x+1.503*s,42.083,(a+b)*.5),(.062,.117,b-a),green)
            box((x+.728*s,42.075,(a+b)*.5),(.042,.072,b-a),bronze)
    for u in [-1.32,1.32]:
        box((x+u,42.129,3.482),(.134,.126,.162),bronze)
finish()
for im in bpy.data.images:
    if im.filepath:im.filepath='//../../../v7/station/'+Path(im.filepath).name
bpy.ops.wm.save_as_mainfile(filepath=str(here/'VentClock.blend'),compress=True,relative_remap=False)
bpy.ops.export_scene.gltf(filepath=str(root/'VentClock.glb'),export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_image_format='NONE',export_cameras=False,export_lights=False,export_animations=False,export_normals=True,export_texcoords=True,export_yup=True)
print('VentClock',len(scene.objects),'meshes',sum(len(a.polygons)*2 for a in bpy.data.meshes),'independent triangles')
