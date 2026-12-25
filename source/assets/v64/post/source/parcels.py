"""Portable items for the seven field deliveries. Blender 4.3.2, metres.
Use next to instruments.py: blender -t 2 -b --factory-startup --python parcels.py -- <output-dir>
The same metre-space frame mounts on all four pre-existing suits. Local X is
left/right; local Z is up. Blender -Y is the back facing the game camera.
The thin rear clamps anchor into the pack. This kit is visual only.
"""
import sys,pathlib
sys.dont_write_bytecode=True
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
from instruments import *
import instruments as rig
MAT.name="Dispatch sleeve / enamel and linen"
base_mat=MAT.node_tree.nodes.get("Principled BSDF")
base_mat.inputs["Roughness"].default_value=.64
base_mat.inputs["Metallic"].default_value=.045
def B(x,h,t,w,d,l,m,r=I,b=.005):
    box((x,-t,h),(w,l,d),m,r,b)
def H(x,h,t,r,thick,m,n=20,sub=6):
    hoop((x,-t,h),r,thick,m,X(pi/2),n,sub)
def D(x,h,t,r,l,m,n=12):
    cyl((x,-t,h),r,l,m,rot=X(pi/2),n=n)
def L(x,h,u,v,t,r,m,n=7):
    rod((x,-t,h),(u,-t,v),r,m,n=n)
def clasp(color="coal",wide=.12):
    global yoke_boundary
    # Double yoke passes through the existing webbing over the lumbar panels.
    for x in (-wide*.5,wide*.5):
        B(x,-.011,-.050,.018,.098,.058,color)
        B(x,-.006,-.022,.020,.116,.014,"ink")
        B(x,.038,-.016,.024,.017,.012,"gold")
        B(x,.038,-.010,.015,.006,.006,"coal")
    for h in (.017,-.040):
        B(0,h,-.016,wide+.035,.014,.016,color)
    yoke_boundary=len(rig.bm.verts)
def kit(name):
    finish()
    ob=pieces[-1]
    ob.vertex_groups.new(name="MountOnly").add(list(range(yoke_boundary)),1.,"REPLACE")
    ob.location=((len(pieces)-1)%4*.34,0,-((len(pieces)-1)//4)*.34)
    verts=[v.co.copy() for v in ob.data.vertices]
    dims=lambda k:[round(w(v[k] for v in verts),4) for w in (min,max)]
    print("CARRY",name,"x",dims(0),"y",dims(2),"z",[-v for v in reversed(dims(1))])
def ledger():
    begin("CountSheets")
    clasp("wine")
    B(0,-.003,.0,.165,.126,.024,"warm")
    B(-.001,.001,.013,.151,.111,.005,"pale",Y(-.072))
    B(.0,-.003,.017,.147,.110,.006,"cream")
    B(0,.047,.022,.142,.010,.005,"red")
    for i in range(4):
        h=.026-i*.019
        B(-.051,h,.021,.013,.011,.002,"sea")
        B(-.051,h,.022,.007,.006,.002,"pearl")
        B(.014,h,.021,.096-.008*(i%2),.004,.003,"slate")
    B(.0,.055,.022,.057,.017,.009,"coal")
    B(.0,.055,.028,.041,.005,.004,"gold")
    D(.049,-.035,.024,.018,.005,"cherry",12)
    D(.049,-.035,.028,.011,.002,"salmon",12)
    for x in (-.079,.079):
        B(x,-.004,.012,.008,.135,.019,"wine")
        for h in [-.058,.049]: D(x,h,.022,.004,.004,"gold",6)
    kit("count")
def valve():
    begin("WaterKey")
    clasp("sea",.082)
    D(0,-.004,-.003,.030,.036,"copper",10)
    H(0,-.004,.014,.062,.010,"copper",24,7)
    for i in range(6):
        a=tau*i/6
        L(.015*cos(a),-.004+.015*sin(a),.058*cos(a+.138),-.004+.058*sin(a+.138),.011,.006,"gold")
        D(.062*cos(a),-.004+.062*sin(a),.019,.007,.012,"gold",8)
    D(0,-.004,.019,.022,.016,"gold",10)
    D(0,-.004,.028,.013,.009,"ink",6)
    D(0,-.004,.033,.008,.005,"pale",6)
    for j in (-1,1):
        B(j*.067,-.037,.012,.031,.022,.029,"sea",Y(j*.43))
        B(j*.067,-.037,.027,.025,.008,.004,"foam",Y(j*.43))
    kit("valve")
def umbrella():
    begin("FoldedRed")
    global yoke_boundary
    clasp("wine",.057)
    B(.025,-.040,-.003,.086,.017,.017,"wine")
    yoke_boundary=len(rig.bm.verts)
    tilt=Y(-.54)
    def p(x,t,h):return tilt@V((x,-t,h))
    def stick(a,b,r,m):
        rod(p(*a),p(*b),r,m,n=8)
    # Closed two-section rain umbrella, pleated waxed paper, gold ferrule.
    stick((0,.0,-.094),(0,.0,.089),.005,"warm")
    cyl(p(0,0,.009),.032,.130,"cherry",.008,rot=tilt,n=12)
    for i in range(10):
        a=tau*i/10
        stick((.032*cos(a),.032*sin(a),-.058),(.009*cos(a+.19),.009*sin(a+.19),.070),.003,"salmon" if i%2==0 else "e13128")
        knot(p(.032*cos(a),.032*sin(a),-.058),.003,"gold")
    cyl(p(0,0,-.022),.029,.018,"pale",.027,rot=tilt,n=10)
    cyl(p(0,0,-.023),.030,.006,"gold",.029,rot=tilt,n=10)
    cyl(p(0,0,.072),.011,.012,"gold",.008,rot=tilt,n=10)
    cyl(p(0,0,.084),.007,.013,"coal",.004,rot=tilt,n=9)
    for i in range(7):
        a=tau*i/14
        b=tau*(i+1)/14
        stick((-.019+.019*cos(a),.0,-.091-.019*sin(a)),(-.019+.019*cos(b),.0,-.091-.019*sin(b)),.006,"gold" if i==4 else "warm")
    # A Qī stitched the fork-tailed swallow back into the canopy. The
    # appliqué follows the taper of the pleats instead of floating on top.
    shape=[(-.019,.009),(-.007,.007),(-.003,.004),(0,.010),(.003,.004),(.007,.007),(.019,.009),(.011,.0),(.004,-.002),(.008,-.011),(0,-.006),(-.008,-.011),(-.004,-.002),(-.011,0.)]
    bird=bmesh.new()
    def edge(x,y,d):
        return bird.verts.new(p(x,.0310-y*.16-x*x*7.+d,y-.044))
    front=[edge(x,y,0) for x,y in shape]
    back=[edge(x,y,-.005) for x,y in shape]
    panels=[(0,1,13),(1,2,13),(2,12,13),(2,3,4),(6,7,5),(7,4,5),(7,8,4),(2,4,8,12),(8,9,10),(10,11,12),(8,10,12)]
    for panel in panels:
        bird.faces.new([front[i] for i in panel][::-1])
        bird.faces.new([back[i] for i in panel])
    for i in range(len(shape)):bird.faces.new([back[i],back[i-1],front[i-1],front[i]])
    bird.normal_update()
    bmesh.ops.triangulate(bird,faces=list(bird.faces))
    bmesh.ops.recalc_face_normals(bird,faces=list(bird.faces))
    bird.normal_update()
    merge(bird,(0.,0.,0.),"15202a")
    kit("umbrella")
def ring():
    begin("BuoyKit")
    clasp("ink",.095)
    # Compact orange horseshoe buoy folded in its white deployment sling.
    H(0,-.004,.007,.057,.019,"f55b23",32,8)
    for j in range(4):
        a=tau*j/4+.785398
        B(.056*cos(a),-.004+.056*sin(a),.006,.041,.023,.043,"pearl",Y(-a))
        for n in (-1,1):
            k=a+n*.21
            B(.057*cos(k),-.004+.057*sin(k),.006,.039,.003,.040,"gold",Y(-k))
    H(0,-.004,.011,.081,.0027,"pale",28,5)
    for j in (-1,1):
        B(j*.081,-.004,.009,.016,.022,.014,"coal")
        B(j*.082,-.004,.018,.010,.013,.005,"sky")
    D(.003,-.004,.0,.019,.010,"glass",8)
    D(.003,-.004,.007,.012,.006,"sky",8)
    kit("ring")
def fuses():
    begin("ColdStore")
    clasp("slate")
    B(0,-.008,-.001,.170,.115,.034,"sea")
    B(0,-.007,.016,.153,.101,.009,"coal")
    for x in (-.050,-.015):
        cyl((x,-.019,-.009),.011,.075,"cream",n=9)
        for h in (-.041,.023):
            cyl((x,-.019,h),.013,.013,"gold",n=10)
            B(x,h,.021,.031,.006,.012,"copper")
        B(x,-.008,.030,.011,.012,.003,"salmon")
    B(.035,-.010,.023,.053,.084,.008,"gold")
    L(.045,.023,.024,-.009,.029,.004,"coal")
    L(.024,-.009,.043,-.006,.029,.004,"coal")
    L(.043,-.006,.025,-.040,.029,.004,"coal")
    for x in (-.072,.071):
        for h in (-.05,.032): D(x,h,.024,.004,.008,"pearl",6)
    B(.003,.053,.008,.054,.011,.021,"cherry")
    kit("fuses")
def medical():
    begin("DoctorBag")
    clasp("slate",.113)
    B(0,-.010,.002,.181,.113,.039,"foam",b=.010)
    B(0,-.013,.021,.160,.084,.017,"pearl",b=.006)
    for x in (-.067,.067):
        B(x,-.006,.010,.017,.121,.048,"sea",b=.002)
        B(x,.027,.031,.023,.019,.009,"gold")
        B(x,.027,.035,.015,.011,.002,"coal")
    # One extruded inlay. Two coplanar strips made the enamel turn black.
    h=.0255
    r=.008
    contour=[(r,h),(-r,h),(-r,r),(-h,r),(-h,-r),(-r,-r),(-r,-h),(r,-h),(r,-r),(h,-r),(h,r),(r,r)]
    part=bmesh.new()
    rows=[[part.verts.new((x,-depth,z-.014)) for x,z in contour] for depth in (.026,.0345)]
    for panel in ((0,1,2,11),(2,3,4,5),(5,6,7,8),(8,9,10,11),(11,2,5,8)):
        part.faces.new([rows[0][i] for i in panel][::-1])
        part.faces.new([rows[1][i] for i in panel])
    for i in range(len(contour)):part.faces.new([rows[0][i],rows[1][i],rows[1][i-1],rows[0][i-1]])
    part.normal_update()
    bmesh.ops.triangulate(part,faces=list(part.faces))
    bmesh.ops.recalc_face_normals(part,faces=list(part.faces))
    part.normal_update()
    merge(part,(0.,0.,0.),"pine")
    for j in (-1,1):
        L(j*.026,.042,j*.021,.066,.001,.006,"slate")
    L(-.022,.066,.022,.066,.001,.006,"slate")
    kit("medicine")
def ticket():
    begin("FerryPass")
    clasp("glass",.086)
    B(0,-.007,.000,.108,.134,.028,"glass")
    B(0,-.009,.016,.089,.111,.006,"pearl")
    B(0,.037,.022,.087,.015,.004,"sea")
    for j in range(3):
        B(-.032+j*.016,.037,.026,.007,.009,.002,"pale")
    B(.012,.005,.023,.042,.011,.005,"ink")
    L(.028,.004,-.003,-.047,.024,.006,"ink")
    D(-.026,-.043,.022,.010,.007,"red",12)
    B(0,-.069,.019,.112,.009,.008,"copper")
    for j in (-1,1):
        H(.043*j,.055,.01,.010,.004,"gold",12,5)
        L(.045*j,.054,.080*j,.036,.002,.005,"pale")
    kit("seven")
if __name__=="__main__":
    for fn in (ledger,valve,umbrella,ticket,ring,fuses,medical):fn()
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"source"/"Yanhui-carry.blend"),compress=True)


