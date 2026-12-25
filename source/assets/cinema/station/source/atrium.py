"""The Chiming Hall / northern banks. Blender 4.3, right-handed metres E/N/up.
Run in Blender with -b --factory-startup -P atrium.py in a full source checkout.
Uses the same editable trim board as the existing districts, no image duplication.
"""
from pathlib import Path
import os
here=Path(__file__).resolve().parent
root=here.parent
assets=Path(os.environ.get('V7_ASSETS',here.parents[2]))
prefix=assets/'v7/station/source/works.py'
kit=prefix.read_text().split('for part in ')[0]
kit=kit.replace("here=Path(__file__).resolve().parent","here=prefix.parent")
exec(compile(kit,str(prefix),'exec'))
here=Path(__file__).resolve().parent;root=here.parent
rng=random.Random(6821996)
south=Matrix.Rotation(pi/2,3,'X')
cold=mix(ZINC,'538a85')
patina=mix(ZINC,'3b6f68')
night=mix(IRON,'566354')
bronze=mix(BELL,.57)
enamel=mix(ZINC,'d4bd8a')
lamp=mix(LIT,.93)
slate=mix(IRON,.48)
glass=mix(PANE,.63)
Warm=mix(LIT,.4)
iron=mix(IRON,.215)
ivory=mix(ZINC,'f5e2b7')
pitch=6.4
bord=-5.6
yEnd=bord+pitch*6
span=24.5
N=40
spring=12.35
rise=8.07
def arc(i,y,scale=1.,lift=0.):
    a=pi*i/N
    return V((-span*cos(a)*scale,y,spring+rise*sin(a)*scale+lift))
def arcstrip(start,end,y,scale,depth,thick,paint,lift=0.):
    for i in range(start,end):
        a,b=arc(i,y,scale,lift),arc(i+1,y,scale,lift)
        beam(a,b,depth,paint,thick)
def fan(y,first):
    title="South" if first else "North"
    outer=-1 if first else 1
    begin("Rose_"+title,(0,y,15))
    for side in S:
        a=side*(span-.01)
        box((a,y,12.23),(.875,1.13,1.65),slate)
        box((a,y,12.98),(.99,1.24,.262),bronze)
        box((a,y,13.19),(.887,1.19,.167),patina)
        post((a,y,13.65),.32,1.,bronze,12)
        lathe((a,y,13.65),[(0,.39),(.25,.41),(.77,.15),(.95,.05)],patina,12)
    truss((-span,y,11.03),(span,y,11.03),(0.,0.,1.32),44,.22,night,bronze)
    for z,w,h,t in [(10.887,.91,.19,cold),(11.049,.98,.081,GOLD),(12.313,1.,.131,GOLD),(12.51,.93,.225,night),(12.71,.87,.1,bronze)]:
        box((0,y,z),(2*span,w,h),t)
    for i in range(2,N-1,2):
        p=arc(i,y)
        beam((p.x,y,12.4),p,.104,slate)
    for d,depth,t,offset in ((.31,.69,night,.18),(.136,.88,bronze,.4),(.108,.81,cold,.592),(.15,.55,cold,-.188)):
        arcstrip(0,N,y,1,depth,d,t,offset)
    # Scale the inner rings elliptically. This preserves the rolled arch silhouette.
    for f,th in [(.27,.176),(.423,.058),(.54,.13),(.693,.11),(.82,.166),(.92,.084)]:
        arcstrip(0,N,y+.286*outer,f,.137,th,bronze)
    for i in range(1,N):
        a=arc(i,y+.311*outer,.128)
        b=arc(i,y+.311*outer)
        beam(a,b,.17 if i%2==0 else .093,patina if i%2 else GOLD)
        if i%2==0:beam(arc(i,y+.415*outer,.793),arc(i,y+.415*outer,1.012),.089,enamel)
    if not first:
        finish(); begin("Glass_North",(0,y,15))
    # Palette changes in the two rows of prismatic transoms. No emissive gain on the roof itself.
    for i in range(N):
        for j,(a,b) in enumerate([(.086,.27),(.27,.54),(.54,.82),(.82,.92),(.92,1.)]):
            palette=[glass,glass,Warm,ICE,Warm] if first else [PANE,glass,glass,PANE,ICE]
            tile=palette[j]
            if j==2 and i%6 in (0,):tile=mix(ICE,.62)
            if j==4 and i%3==0:tile=glass
            pts=[arc(i,y+.167*outer,a),arc(i+1,y+.167*outer,a),arc(i+1,y+.167*outer,b),arc(i,y+.167*outer,b)]
            quad(*pts,tile)
            if first:quad(*reversed(pts),tile)
    if not first:
        finish(); begin("Rose_Coping",(0,y,15))
    for side in S:
        # Pendent keystone and carved metal wings above the boarding legend.
        for i in range(8):
            width=4.17-.319*i
            box((side*(3.91+width*.5),y+.52*outer,12.473+.169*i),(width,.195,.143),bronze)
        for i in range(14):
            x=side*(1.71+i*1.59)
            box((x,y+.511*outer,11.732),(.284,.226,.76),patina)
            box((x,y+.644*outer,11.737),(.158,.084,.48),LIT if i%2==0 else ICE)
    for j in range(3,N-2,2):
        button=arc(j,y+.455*outer,.703)
        pipe(button,button+Y*(.232*outer),.081,ivory,8)
    finish()
    if not first:return
    begin("Rose_Mechanical",(0,y-1.,13.788))
    # The fixed clock beside the active eastern one marks the 21:42 memorial service.
    center=V((0,y-.791,13.788))
    pipe(center+Y*.53,center-Y*.22,2.38,night,56)
    for radius,width,depth,metal in [(2.43,.166,.65,bronze),(2.31,.109,.71,cold),(2.53,.052,.583,GOLD),(2.21,.058,.747,ivory),(1.839,.036,.101,bronze),(1.407,.043,.108,bronze)]:
        ring(center,radius,width,depth,metal,60,south)
    pipe(center-Y*.175,center-Y*.325,2.227,LIT,60)
    for r in (1.57,1.86,2.142):ring(center-Y*.358,r,.029,.044,slate,60,south)
    def dial(theta,r,z=.391):
        return center+V((sin(theta)*r,-z,cos(theta)*r))
    for h in range(60):
        a=tau*h/60
        major=h%5==0
        beam(dial(a,1.583 if major else 1.942),dial(a,2.079),.14 if major else .044,COAL)
        if major:
            v=dial(a,2.362)
            pipe(v+Y*.17,v-Y*.04,.081,enamel,8)
    for angle,r,d,l in [(tau*(9.+42./60)/12,1.446,.17,.493),(tau*.7,1.872,.1,.577)]:
        beam(dial(angle,-.366,l),dial(angle,r,l),d,COAL)
        beam(dial(angle,.207,l+.05),dial(angle,r*.667,l+.05),d*.35,bronze)
    pipe(center-Y*.412,center-Y*.692,.192,night,16)
    pipe(center-Y*.684,center-Y*.724,.111,GOLD,16)
    finish()
def rainroof():
    section("01 • The 21:42 service / brass portals")
    fan(bord,True); fan(yEnd,False)
    section("02 • Bow-string roof / 49 m clear span")
    for k in range(7):
        y=bord+pitch*k
        begin("Vaulted_Section_%02d"%k,(0,y,15))
        arcstrip(0,N,y,1.,.34,.22,night,-.18)
        arcstrip(0,N,y,.936,.309,.173,patina,-.707)
        for j in range(N):
            a,b=arc(j,y,1.,-.18),arc(j+1,y,1.,-.18)
            c,d=arc(j,y,.936,-.707),arc(j+1,y,.936,-.707)
            beam(a if j%2 else b,d if j%2 else c,.126,bronze)
            if not j%2:beam(a,c,.151,night)
        finish()
        if k==6:break
        begin('Glaze_Bay_%02d'%k,(0,y+.5*pitch,17.65))
        for j in range(N):
            p,q=arc(j,y),arc(j+1,y)
            t=patina if (j in [0,1,2,19,20,37,38,39]) else ([mix(PANE,.798),mix(PANE,.66),mix(PANE,.89)][rng.randrange(3)] if j%6 else PANE)
            if j in (0,1,19,20,38,39):
                quad(p,q,q+Y*pitch,p+Y*pitch,t)
                quad(p+Y*pitch,q+Y*pitch,q,p,t)
            beam(p,p+Y*pitch,.111,cold,.224)
        for f in [.333,.666]:
            arcstrip(0,N,y+pitch*f,1.,.086,.174,night,-.042)
        finish()
        begin('Glass_Run_%02d'%k,(0,y+.5*pitch,17.65))
        for j in range(2,N-2):
            if j in (19,20):continue
            p,q=arc(j,y),arc(j+1,y)
            quad(p,q,q+Y*pitch,p+Y*pitch,mix(PANE,.69+((k+j)%4)*.071))
        finish()
        begin('Infill_Bay_%02d'%k,(0,y+.5*pitch,14))
        for s in S:
            edge=s*span
            for h,w,d,t in [(11.21,.57,.199,night),(11.58,.26,.127,bronze),(12.152,.46,.43,patina),(12.456,.68,.083,bronze)]:
                box((edge,y+pitch*.5,h),(w,pitch,d),t)
            for a in range(3):
                xx=edge-.109*s
                yy=y+pitch/3*a
                beam((xx,yy,11.17),(xx,yy+pitch/3,12.34),.11,night)
                beam((xx,yy,12.34),(xx,yy+pitch/3,11.17),.093,bronze)
            # Suspended globe lights clear the truss below.
            x=10.318*s
            post((x,y,16.872),.036,3.61,night,8)
            lathe((x,y,15.),[(-.21,.46),(-.127,.496),(.12,.193),(.231,.117)],cold,12)
            lathe((x,y,15.),[(-.746,.04),(-.671,.196),(-.514,.328),(-.193,.39)],LIT,12)
            ring((x,y,14.78),.488,.046,.068,bronze,12)
        finish()
    # Existing annex roofs receive leaf trusses along closed outer side only.
    # Avoid all transit runways, incl. the tracks and access to the overpass.
    section("03 • Brackets / billet and web")
    for s in S:
        begin("Vaulted_Brackets_"+("Left" if s<0 else "Right"),(s*span,12,9))
        anchors=[(-28.38,-5.6,4.1),(-30.42,7.2,5.),(-30.42,20.,5.),(-30.36,32.8,5.95)] if s<0 else [(25.39,-5.6,4.45),(28.42,7.2,5.15),(28.42,20.,5.15),(27.43,32.8,7.05)]
        for x,y,h in anchors:
            end=s*span
            for k in (-1,1):
                a=(x,y+k*.32,h-.07);b=(x,y+k*.32,12.75)
                beam(a,b,.198,patina)
                beam((x,y+k*.32,h+.917),(end,y+k*.32,11.19),.248,night)
                beam((x,y+k*.32,12.433),(end,y+k*.32,12.433),.252,bronze)
                beam((x,y+k*.32,10.65),(end*.87,y+k*.32,15.33),.16,bronze)
                for t in (.23,.52,.81):
                    beam((x,y+k*.32,h+1+(10.3-h)*t),(x*(1-t)+end*t,y+k*.32,12.383),.103,cold)
            box((x,y,h+.22),(.714,1.05,.608),slate)
            for hh in (h+.562,h+.727,10.564,11.937,12.677):
                box((x,y,hh),(.581,1.027,.097),bronze)
            for hh in range(4):
                z1=h+.492+(12.759-h-.492)*hh/4
                z2=h+.492+(12.759-h-.492)*(hh+1)/4
                beam((x,y-.298,z1),(x,y+.298,z2),.103,slate)
                beam((x,y+.298,z1),(x,y-.298,z2),.103,night)
            lathe((x,y,12.65),[(0,.388),(.35,.414),(.48,.307),(.89,.241),(1.06,.027)],patina,10)
        finish()
rainroof()
for ext in ('terrace','hillside','rise','gallery'):
    path=here/(ext+'.py')
    if path.is_file():exec(compile(path.read_text(),str(path),'exec'))
for im in bpy.data.images:
    if im.filepath:im.filepath='//../../../v7/station/'+Path(im.filepath).name
bpy.ops.wm.save_as_mainfile(filepath=str(here/'ChimingHall.blend'),compress=True,relative_remap=False)
bpy.ops.export_scene.gltf(filepath=str(root/'ChimingHall.glb'),export_format='GLB',export_materials='NONE',export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_image_format='NONE',export_cameras=False,export_lights=False,export_animations=False,export_normals=True,export_texcoords=True,export_yup=True)
print('ChimingHall',len(scene.objects),'nodes',len(bpy.data.meshes),'meshes',sum(len(a.polygons)*2 for a in bpy.data.meshes),'independent triangles')
