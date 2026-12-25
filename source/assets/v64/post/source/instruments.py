# ROOFLINE / Yanhui street furniture. Blender 4.3, metres, X east, Y north, Z up.
# blender -t 2 -b --factory-startup --python instruments.py -- <where-to-put-glbs>
# Original meshes; the .blend collection keeps each prop separately editable.
import bpy,bmesh,math,sys,pathlib
from mathutils import Vector as V, Matrix as M, Euler
from math import sin,cos,pi,tau,sqrt
OUT=pathlib.Path(sys.argv[sys.argv.index("--")+1]) if "--" in sys.argv else pathlib.Path(__file__).parent.parent
OUT.mkdir(parents=True,exist_ok=True)
(OUT/"source").mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.edit.use_global_undo=False
bpy.context.preferences.filepaths.save_version=0
pal={"coal":"1e323a","slate":"385868","ink":"16252d","warm":"845544","ochre":"c08143","gold":"f9bd5d","yellow":"f9dc7d","pale":"ffe8b2","cream":"ffeed1","pearl":"f3f2de","copper":"b46639","red":"c64d35","wine":"81373a","salmon":"ed7660","sea":"3c807b","foam":"96dcba","sage":"72a66c","sky":"94d5dd","glass":"468dae","cherry":"a32742","violet":"9b75c2","lilac":"dbb7fb","ceramic":"dae7df","pine":"407153","rain":"68819b"}
def lin(t):
    v=t/255
    return v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4
def rgb(name):
    code=pal.get(name,name)
    return tuple(lin(int(code[i:i+2],16)) for i in (0,2,4))+(1.,)
I=M.Identity(3)
def R(axis,angle):return M.Rotation(angle,3,axis)
X=lambda a:R("X",a)
Y=lambda a:R("Y",a)
Z=lambda a:R("Z",a)
MAT=bpy.data.materials.new("Maritime enamel / aged brass")
MAT.use_nodes=True
tree=MAT.node_tree
base=tree.nodes.get("Principled BSDF")
color=tree.nodes.new("ShaderNodeVertexColor")
color.layer_name="Enamel"
tree.links.new(color.outputs["Color"],base.inputs["Base Color"])
base.inputs["Roughness"].default_value=.56
base.inputs["Metallic"].default_value=.12
pieces=[]
def begin(name):
    global NAME,bm,pigments,PAINT
    NAME=name;bm=bmesh.new();pigments=[]
    PAINT=bm.loops.layers.color.new("Enamel")
def merge(part,p,tint,r=I,sm=False):
    # Bevel geometry is resolved in local metres before transformation.
    verts={v:bm.verts.new(V(p)+r@v.co) for v in part.verts}
    shade=rgb(tint)
    for face in part.faces:
        normal=r@face.normal
        factor=.84+.16*max(normal.z,0)+.035*normal.x
        if normal.z<-.5: factor=.7
        f=bm.faces.new([verts[v] for v in face.verts])
        f.smooth=sm and abs(face.normal.z)<.98
        # ByteColor custom data stores sRGB components.
        for loop in f.loops:
            loop[PAINT]=tuple((12.92*v if v<=.0031308 else 1.055*pow(v,1/2.4)-.055) for v in (shade[0]*factor,shade[1]*factor,shade[2]*factor))+(1.,)
    part.free()
def box(p,d,m,r=I,b=.008):
    part=bmesh.new()
    bmesh.ops.create_cube(part,size=1,matrix=M.Diagonal(tuple(d)+(1.,)))
    if b and min(d)>.012:bmesh.ops.bevel(part,geom=list(part.edges),offset=min(b,min(d)*.18),segments=1,affect="EDGES",profile=.5)
    part.normal_update()
    merge(part,p,m,r)
def cyl(p,r,h,m,top=None,rot=I,n=16):
    part=bmesh.new()
    bmesh.ops.create_cone(part,cap_ends=True,cap_tris=False,segments=n,radius1=r,radius2=top if top is not None else r,depth=h)
    part.normal_update()
    merge(part,p,m,rot,True)
def rod(a,b,r,m,n=10):
    v=V(b)-V(a)
    if v.length<1.e-6:return
    cyl((V(a)+V(b))*.5,r,v.length,m,rot=v.to_track_quat('Z','Y').to_matrix(),n=n)
def hoop(p,r,thick,m,rot=I,n=20,sub=7):
    part=bmesh.new();a=[]
    for i in range(n):
        a.append([part.verts.new(((r+thick*cos(j*tau/sub))*cos(i*tau/n),(r+thick*cos(j*tau/sub))*sin(i*tau/n),thick*sin(j*tau/sub))) for j in range(sub)])
    for i in range(n):
        for j in range(sub):part.faces.new([a[i-1][j-1],a[i][j-1],a[i][j],a[i-1][j]])
    part.normal_update()
    merge(part,p,m,rot,True)
def knot(p,r,m):
    part=bmesh.new()
    bmesh.ops.create_icosphere(part,subdivisions=1,radius=r)
    part.normal_update()
    merge(part,p,m)
def finish():
    global NAME,bm
    mesh=bpy.data.meshes.new(NAME)
    bm.to_mesh(mesh);bm.free();mesh.update()
    mesh.materials.append(MAT)
    mesh.color_attributes.active_color=mesh.color_attributes["Enamel"]
    obj=bpy.data.objects.new(NAME,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(NAME+".glb")),use_selection=True,export_format="GLB",export_texcoords=False,export_materials='EXPORT',export_attributes=False,export_vertex_color='ACTIVE',export_cameras=False,export_lights=False,export_animations=False,export_extras=False,export_yup=True)
    obj.select_set(False)
    offset=len(pieces)
    obj.location=(offset%5*3.4,offset//5*2.4,0)
    pieces.append(obj)
    mesh.calc_loop_triangles()
    print("RELIEF",NAME,len(mesh.loop_triangles),"tri",len(mesh.vertices),"vertices")
def base(tint="sea",h=.52):
    cyl((0,0,.047),.234,.094,"coal",.218,n=8)
    cyl((0,0,.102),.198,.024,"gold",n=8)
    box((0,0,.106+(h-.106)/2),(.225,.217,h-.106),tint,b=.015)
    for side in (-1,1):
        box((0,side*.114,.23),(.117,.016,.183),"coal")
        for i in range(4):box((0,side*.125,.177+.035*i),(.083,.012,.009),"slate")
        for hand in (-1,1):cyl((side*.108,hand*.105,.108+(h-.108)/2),.012,h-.108,"gold",n=8)
    box((0,0,h),(.475,.368,.043),"coal")
    box((0,0,h+.019),(.442,.353,.018),"gold")
def rail(y=-.171,h=.20):
    for side in (-1,1):
        for x in (-.195,.195):rod((x,y*side,.097),(x,y*side,h),.016,"coal")
        rod((-.195,y*side,h),(.195,y*side,h),.015,"gold")
def relay():
    for mode in ("Ledger","Receiver","Switch"):
        begin(mode)
        base("sea" if mode=="Ledger" else "warm")
        if mode=="Ledger":
            tilt=X(.19)
            box((0,.0,.644),(.49,.381,.046),"red",tilt)
            box((0,.115,.581),(.25,.068,.11),"coal")
            for side in (-1,1):
                box((side*.112,-.006,.678),(.211,.351,.03),"cream",tilt)
                for i in range(6):
                    y=-.122+.042*i
                    box((side*.112,y,.699+y*.192),(.15 if i!=5 else .103,.009,.002),"rain" if i<5 else "red",tilt,b=0)
            rod((-.206,-.143,.683),(-.069,.09,.727),.007,"gold")
            cyl((.125,-.096,.688),.016,.007,"red",rot=tilt,n=10)
            box((0,.146,.744),(.23,.028,.019),"gold",tilt)
        else:
            box((0,0,.70),(.476,.295,.346),"sea" if mode=="Switch" else "slate",b=.025)
            for side in (-1,1):
                box((0,side*.149,.70),(.414,.023,.276),"coal")
                if mode=="Switch":
                    for j in range(3):
                        x=-.129+.129*j
                        box((x,side*.162,.68),(.088,.026,.139),"ink")
                        for k in range(3):box((x+.037,side*.178,.635+.035*k),(.013,.012,.006),"pale",b=0)
                        box((x,side*.19,.637+j*.040),(.078,.066,.047),["salmon","gold","foam"][j])
                        cyl((x,side*.173,.788),.014,.017,"pale",rot=X(pi/2),n=10)
                else:
                    box((0,side*.16,.755),(.322,.019,.074),"foam")
                    for j in range(11):box((-.141+j*.028,side*.172,.745),(.006,.005,.035 if j%2==0 else .021),"coal",b=0)
                    for x in (-.143,.143):
                        cyl((x,side*.176,.63),.049,.046,"gold",rot=X(pi/2))
                        cyl((x,side*.204,.63),.034,.019,"ink",rot=X(pi/2))
                    for j in range(4):box((0,side*.165,.607+.016*j),(.132,.009,.005),"rain",b=0)
            for side in (-1,1):box((side*.215,0,.872),(.026,.225,.03),"copper")
            if mode=="Receiver":
                rod((-.161,.077,.866),(-.262,.087,1.315),.008,"coal")
                knot((-.262,.087,1.315),.022,"red")
                for x in (-.08,.08):rod((x,0,.87),(x,0,.928),.014,"ink")
                rod((-.08,0,.928),(.08,0,.928),.015,"gold")
            else:
                for x in (-.148,0,.148):cyl((x,0,.917),.025,.096,"cream",n=10)
        finish()
    begin("CopperMail")
    base("violet",.42)
    box((0,0,.638),(.405,.314,.385),"copper",b=.024)
    for side in (-1,1):
        box((0,side*.156,.718),(.314,.021,.059),"ink")
        box((0,side*.18,.754),(.357,.065,.013),"gold")
        box((0,side*.168,.587),(.243,.016,.134),"cream")
        for hand in (-1,1):
            rod((hand*.124,side*.181,.652),(0,side*.181,.575),.006,"violet",7)
            cyl((hand*.169,side*.165,.515),.012,.018,"pale",rot=X(pi/2),n=8)
        cyl((0,side*.185,.578),.02,.012,"cherry",rot=X(pi/2),n=10)
        box((0,side*.11,.892),(.495,.247,.033),"slate",X(-side*.345))
    rod((-.25,0,.938),(.25,0,.938),.021,"gold")
    finish()
    begin("Fresnel")
    base("red",.458)
    for i in range(5):cyl((0,0,.493+i*.028),.174,.023,"coal" if i%2==0 else "gold")
    for x in (-.19,.19):
        box((x,0,.704),(.048,.102,.259),"copper")
        cyl((x,0,.8),.075,.083,"gold",rot=Y(pi/2))
    for j in range(5):cyl((0,-.153+.073*j,.801),.155+.010*abs(j-2),.073,"coal" if j%2 else "sea",rot=X(pi/2),n=22)
    for s in (-1,1):
        hoop((0,s*.195,.801),.166,.019,"gold",X(pi/2))
        cyl((0,s*.199,.801),.149,.027,"sky",rot=X(pi/2),n=24)
        for i in range(1,4):hoop((0,s*(.213+.006*i),.801),.04*i,.007,"pale",X(pi/2),sub=5)
        cyl((0,s*.243,.801),.037,.027,"pale",rot=X(pi/2),n=12)
    finish()
def freight():
    for mode in ("Valve","Rescue","Parasol","Fuse","Pharmacy","Dock"):
        begin(mode)
        box((0,0,.052),(.529,.415,.104),"coal")
        box((0,0,.104),(.49,.37,.023),"gold")
        for x in (-.191,.191):
            for y in (-.13,.13):cyl((x,y,.124),.011,.028,"cream",n=8)
        if mode=="Valve":
            cyl((0,0,.324),.064,.4,"sea",n=12)
            for i in (0,1):cyl((0,0,.174+i*.31),.119,.056,"slate",n=10)
            for i in (0,1):cyl((-.176+i*.352,0,.312),.116,.05,"copper",rot=Y(pi/2),n=12)
            cyl((0,0,.312),.082,.353,"sea",rot=Y(pi/2))
            cyl((0,0,.537),.032,.111,"gold",n=12)
            hoop((0,0,.606),.191,.018,"red")
            for i in range(6):rod((0,0,.606),(.185*cos(i*pi/3),.185*sin(i*pi/3),.606),.008,"salmon")
        if mode=="Rescue":
            hoop((0,0,.357),.199,.054,"red",X(pi/2),n=24,sub=10)
            hoop((0,0,.357),.27,.007,"cream",X(pi/2))
            for i in range(4):
                a=pi*.25+i*pi*.5
                cyl((.198*cos(a),0,.357+.198*sin(a)),.058,.089,"cream",rot=Y(-a))
        if mode=="Parasol":
            cyl((0,0,.276),.139,.313,"sea",.167,n=10)
            for i in range(3):cyl((0,0,.137+.139*i),.177,.021,"copper",n=10)
            cyl((0,0,.599),.128,.49,"red",.046,n=10)
            for i in range(10):
                a=tau*i/10
                rod((.132*cos(a),.132*sin(a),.35),(.046*cos(a),.046*sin(a),.842),.004,"cherry",6)
            cyl((0,0,.637),.093,.047,"cream",n=10)
            cyl((0,0,.87),.017,.105,"gold")
            for i in range(9):rod((.055-.055*cos(i*pi/9),0,.922+.055*sin(i*pi/9)),(.055-.055*cos((i+1)*pi/9),0,.922+.055*sin((i+1)*pi/9)),.012,"warm",7)
        if mode=="Fuse":
            box((0,0,.268),(.415,.298,.304),"coal")
            for x in (-.122,0,.122):
                box((x,0,.38),(.080,.18,.068),"slate")
                cyl((x,0,.476),.036,.268,"ceramic",rot=X(pi/2))
                for y in (-.13,.13):cyl((x,y,.476),.048,.072,"gold",rot=X(pi/2))
                for i in range(4):cyl((x,-.056+.039*i,.476),.04,.011,"sea",rot=X(pi/2),n=12)
        if mode=="Pharmacy":
            box((0,0,.272),(.438,.263,.32),"ceramic",b=.023)
            box((0,0,.415),(.449,.288,.063),"sea")
            for side in (-1,1):
                box((side*.132,0,.375),(.04,.31,.076),"gold")
                box((side*.132,0,.484),(.021,.05,.108),"coal")
                box((0,side*.139,.262),(.192,.017,.04),"sea")
                box((.068,side*.139,.282),(.042,.017,.112),"sea")
            rod((-.132,0,.538),(.132,0,.538),.022,"coal")
        if mode=="Dock":
            rail(h=.605)
            box((0,0,.23),(.23,.225,.228),"sea")
            for side in (-1,1):
                for x in (-.138,.138):cyl((x,side*.13,.296),.027,.363,"coal")
                box((0,side*.13,.478),(.387,.04,.041),"copper")
                for i in range(4):box((-.13+.089*i,side*.144,.235),(.027,.024,.108),"cream",Y(.55))
        finish()
    begin("TeaBell")
    box((0,0,.061),(.505,.336,.122),"warm")
    for x in (-.188,.188):
        cyl((x,0,.492),.033,.893,"red")
        for z in (.114,.74):cyl((x,0,z),.04,.055,"gold")
    rod((-.286,0,.81),(.286,0,.81),.049,"warm")
    hoop((0,0,.712),.065,.012,"gold",X(pi/2))
    cyl((0,0,.572),.13,.161,"gold",.085)
    cyl((0,0,.493),.158,.03,"yellow")
    cyl((0,0,.581),.119,.022,"copper")
    rod((0,0,.506),(0,0,.347),.009,"coal")
    knot((0,0,.389),.042,"red")
    box((0,0,.259),(.063,.008,.17),"cream")
    finish()

def welcome():
    begin("Homecoming")
    for k,x in enumerate((-.877,0,.877)):
        box((x,0,.254),(.84,.606,.472),["ochre","copper","warm"][k],b=.02)
        for i in range(5):box((x,-.253+i*.128,.495),(.837,.12,.021),"ochre" if i%2 else "copper")
        for side in (-1,1):
            box((x,side*.304,.253),(.79,.016,.401),"warm")
            for j in range(3):box((x,side*.314,.127+j*.124),(.783,.021,.12),"copper" if j%2 else "ochre")
            for j in range(3):box((x,side*.327,.196+j*.042),(.224 if j<2 else .126,.006,.019),"warm",b=0)
            box((x+.16,side*.333,.308),(.119,.01,.13),"cream",Y(.09),b=0)
            cyl((x+.165,side*.339,.316),.043,.004,"red",rot=X(pi/2),n=10)
            for z in (.052,.446):box((x,side*.322,z),(.84,.031,.084),"warm")
            for hand in (-1,1):
                xx=x+hand*.302
                box((xx,side*.34,.255),(.049,.023,.491),"coal")
                for z in (.055,.451):cyl((xx,side*.356,z),.011,.013,"gold",rot=X(pi/2),n=8)
        for hand in (-1,1):box((x+hand*.302,0,.506),(.05,.69,.016),"coal")
    # Tinplate formula, folded relief blanket, stamped receipt.
    for ii in range(6):
        x=-1.081+(ii%3)*.188;y=-.142+int(ii/3)*.24
        cyl((x,y,.623),.081,.232,"cream",n=14)
        for z in (.521,.73):cyl((x,y,z),.084,.02,"sea",n=14)
        for z in (.585,.608):cyl((x,y,z),.082,.012,"glass",n=14)
        cyl((x,y-.079,.664),.024,.009,"ochre",rot=X(pi/2),n=8)
    for j in range(4):
        box((.824,.027,.554+j*.085),(.416,.451,.084),["sea","foam","sea","sky"][j],Z(.062*j),b=.023)
        box((.822-.004*j,-.188,.57+j*.085),(.299,.04,.011),"cream",Z(.062*j),b=0)
    for z in (.586,.754):box((.83,.021,z),(.471,.042,.021),"gold")
    box((1.177,-.06,.618),(.171,.228,.212),"pale")
    for p in (0,1):box((1.177,-.06,.727+p*.006),(.19 if p else .023,.023 if p else .242,.01),"red")
    # Leave two mismatched chopsticks, half an egg, hand-cut spring onions.
    box((-.03,-.006,.51),(.36,.367,.007),"ceramic",Z(.18),b=0)
    cyl((0,-.02,.538),.075,.042,"slate",n=24)
    cyl((0,-.02,.61),.084,.13,"ceramic",.152,n=30)
    hoop((0,-.02,.669),.149,.006,"glass",n=32)
    hoop((0,-.02,.645),.136,.004,"glass",n=30)
    cyl((0,-.02,.665),.144,.011,"ochre",n=32)
    for j in range(6):
        hoop((.003*sin(2*j),-.02+.013*cos(j),.673),.048+.014*j,.005,"pale",X(.02*j),n=22,sub=5)
    for j in range(11):
        a=j*tau/11
        hoop((.079*cos(a),-.02+.103*sin(a),.68),.01,.003,"sage" if j%2 else "pine",X(.22*j),n=8,sub=4)
    cyl((-.048,-.081,.685),.046,.017,"cream",n=18)
    cyl((-.045,-.078,.694),.023,.009,"gold",n=15)
    for j in range(2):
        rod((.053+j*.033,.053,.674),(.169+j*.075,.077,.912-j*.014),.006,"red" if j else "coal",n=7)
        knot((.169+j*.075,.077,.912-j*.014),.008,"gold")
    finish()
    begin("ReceiptLights")
    for i in range(10):
        a=(-1.28+i*.256,0,-.193*sin(i*pi/10))
        b=(-1.28+(i+1)*.256,0,-.193*sin((i+1)*pi/10))
        rod(a,b,.008,"coal",n=7)
        if i==0:continue
        x,y,z=a
        cyl((x,0,z-.066),.007,.126,"gold",n=7)
        for k in range(5):
            h=z-.19+.033*(k-2)
            cyl((x,0,h),.083-.007*abs(k-2),.032,("pale" if i%2 else "salmon") if k%2==0 else ("yellow" if i%2 else "gold"),n=12)
        for k in (-1,1):cyl((x,0,z-.19+k*.093),.048,.021,"copper",n=10)
        cyl((x,0,z-.326),.008,.076,"red",.006,n=6)
    finish()
if __name__=="__main__":
    relay()
    freight()
    welcome()
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"source"/"Yanhui-post.blend"),compress=True)

