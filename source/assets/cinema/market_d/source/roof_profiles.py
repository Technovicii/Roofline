"""Original measured roof architecture, Bell Market. Coordinates in game metres.
Usage: blender -b --threads 2 -P roof_profiles.py -- PROJECT_WITH_EXISTING_PBR
"""
from pathlib import Path
from math import ceil, atan2, hypot, sin, cos, pi
from collections import defaultdict
import bpy,sys,random,json
from mathutils import Vector
R=random.Random(143)
ROOT=Path(__file__).resolve().parent
PROJECT=Path(sys.argv[-1]).resolve()
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
COLLISIONS=[]
M={
'ApothBrick':('#9a978c','cinema/surfaces/grey',1.05,.82),
'WarehouseBrick':('#a27d63','cinema/surfaces/brick',2.15,.79),
'WarmLime':('#c5ba9e','materials/concrete_floor_02',1.78,.85),
'DarkLime':('#948c7c','materials/concrete_floor_02',2.25,.88),
'ShadedOak':('#6f594a','materials/weathered_planks',1.24,.82),
'SilverOak':('#aa9180','materials/weathered_planks',1.35,.78),
'Oxblood':('#83544c','materials/weathered_planks',1.25,.82),
'Iron':('#676d64','cinema/surfaces/oxide',1.43,.65),
'GreenCopper':('#718274','cinema/surfaces/oxide',1.72,.55),
'Slate':('#727874','materials/concrete_floor_02',1.3,.8),
'Clay':('#8b7269','materials/concrete_floor_02',1.14,.84),
'Blackened':('#392e26','',1.12,.81),
'Glazing':('#a6baad','',1.25,.54),
'IndigoPaint':('#4a6970','materials/weathered_planks',1.31,.79),
}
D=defaultdict(lambda:([],[],[]))
label=''
def draw(mat,points,faces,q=None):
    verts=[Vector((x,-z,y)) for x,y,z in points]
    pv=[p-verts[0] for p in verts]
    vol=sum(pv[f[0]].dot(pv[f[i]].cross(pv[f[i+1]])) for f in faces for i in range(1,len(f)-1))
    if vol<-.000001:faces=[tuple(reversed(f)) for f in faces]
    V,F,C=D[label+'_'+mat];start=len(V);V.extend(verts)
    F.extend(tuple(k+start for k in f) for f in faces)
    C.extend([R.uniform(.83,.99) if q is None else q for _ in faces])
def prism(axis,a,b,profile):
    return [tuple([c,y,u] if axis=='x' else [u,y,c]) for c in (a,b) for u,y in profile]
def part(axis,a,b,profile,mat,q=None):
    ps=prism(axis,a,b,profile)
    n=len(profile)
    draw(mat,ps,[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],q)
def box(x0,x1,y0,y1,z0,z1,mat,q=None):
    if min(x1-x0,y1-y0,z1-z0)<.002:return
    part('x',x0,x1,[(z0,y0),(z1,y0),(z1,y1),(z0,y1)],mat,q)
def hull(name,axis,a,b,profile):
    points=prism(axis,a,b,profile)
    origin=[round((min(p[i] for p in points)+max(p[i] for p in points))/2,4) for i in range(3)]
    vertices=[[round(p[i]-origin[i],4) for i in range(3)] for p in points]
    COLLISIONS.append([name,origin,vertices])
def tube(A,B,r,mat,seg=8,q=.86):
    p,q0=Vector(A),Vector(B)
    n=(q0-p).normalized()
    v=n.cross(Vector((0,1,0)))
    if v.length<.001:v=n.cross(Vector((0,0,1)))
    v.normalize();w=n.cross(v)
    ps=[tuple(t+v*r*cos(i*2*pi/seg)+w*r*sin(i*2*pi/seg)) for t in (p,q0) for i in range(seg)]
    draw(mat,ps,[tuple(range(seg-1,-1,-1)),tuple(range(seg,seg*2))]+[(i,(i+1)%seg,(i+1)%seg+seg,i+seg) for i in range(seg)],q)
def skin(axis,a,b,left,right,mat,style):
    # Base sheet and lapped tiles/seams follow the top of the measured convex roof.
    l,yl=left;r,yr=right
    part(axis,a,b,[(l,yl-.075),(r,yr-.075),(r,yr),(l,yl)],mat,.83)
    def top(u): return yl+(yr-yl)*(u-l)/(r-l)
    def point(u,c,y):return (c,y,u) if axis=='x' else (u,y,c)
    if style=='seam':
        for i in range(ceil((b-a)/.38)):
            p=a+.062+i*.38
            if p>b-.01:break
            q=min(p+.026,b)
            part(axis,p,q,[(l,yl),(r,yr),(r,yr+.041),(l,yl+.041)],'GreenCopper' if mat=='GreenCopper' else 'Iron',R.uniform(.76,.96))
    else:
        grid=.23 if style=='rolled' else .356
        pitch=.30 if style=='rolled' else .410
        low_sign=1 if yl<yr else -1
        count=ceil((r-l)/pitch)
        cols=ceil((b-a)/grid)
        for i in range(count):
            u0=(l+i*pitch) if low_sign>0 else max(l,r-(i+1)*pitch)
            u1=min(r,u0+pitch+.045) if low_sign>0 else r-i*pitch
            if u1-u0<.016:continue
            for j in range(cols+1):
                va=max(a,a+(j-.5*(i%2))*grid+.007)
                vb=min(b,a+(j+1-.5*(i%2))*grid-.007)
                if vb-va<.014:continue
                y0,y1=top(u0),top(u1)
                part(axis,va,vb,[(u0,y0),(u1,y1),(u1,y1+(.010 if low_sign>0 else .035)),(u0,y0+(.035 if low_sign>0 else .010))],mat,R.uniform(.73,.98))
        if style=='rolled':
            for i in range(ceil((b-a)/.46)):
                c=a+.08+i*.46
                if c>b-.04:break
                tube(point(l,c,yl+.012),point(r,c,yr+.010),.033,mat,8)
    lo=left if yl<yr else right
    lu,ly=lo
    tube(point(lu,a,ly-.046),point(lu,b,ly-.046),.053,'GreenCopper',8,.73)
    for i in range(ceil((b-a)/.61)):
        c=min(b-.08,a+.12+.61*i)
        tube(point(lu,c,ly-.103),point(lu+.14*low_side(yl,yr),c,ly-.145),.031,'ShadedOak',6,.84)
def low_side(yl,yr):return 1 if yl<yr else -1
def terrace(x0,x1,y,z0,z1,mat):
    # Transfer between old and new volumes. Surface almost level with old deck.
    box(x0,x1,y-.022,y+.009,z0,z1,mat,.94)
    for a in (x0,x1):
        box(a-.032,a+.032,y-.033,y+.015,z0,z1,'Slate',.87)
    for b in (z0,z1):
        box(x0,x1,y-.033,y+.015,b-.032,b+.032,'Slate',.87)
def roof_house():
    global label
    label='WestBath_GabledResidence'
    # Primary clay/silver slate volume and smaller north wash/drying shed.
    # Base y=6, eaves y=7.43, max y=9.30. Diagonal strip from old ramp remains unobstructed.
    a,b=-45.60,-36.83
    z0,z1,ridge=-8.87,-2.16,-5.94
    y0,y1,y2=5.99,7.42,9.18
    cp=[(z0,y0),(z1,y0),(z1,y1),(ridge,y2),(z0,y1)]
    hull('Bath_MainGabledHouse','x',a,b,cp)
    part('x',a+.027,b-.033,cp,'WarmLime',.88)
    skin('x',a,b,(z0,y1),(ridge,y2),'Slate','rolled')
    skin('x',a,b,(ridge,y2),(z1,y1),'Slate','rolled')
    tube((a,y2+.059,ridge),(b,y2+.059,ridge),.105,'Clay',9,.8)
    for u in (a,b):
        border=[(u+.11,y1,z0),(u+.11,y2,ridge),(u+.11,y1,z1)]
        for A,B in zip(border,border[1:]):
            tube(A,B,.060,'DarkLime',7,.92)
    # Click readable firebreak end on east street side; real polygon follows steps.
    piece=[(z0,y0),(z1,y0),(z1,7.61),(-3.35,7.61),(-3.35,8.12),(-4.55,8.12),(-4.55,8.64),(-5.40,8.64),(-5.4,9.30),(-6.49,9.30),(-6.49,8.80),(-7.50,8.80),(-7.50,8.27),(z0,8.27)]
    part('x',b-.14,b+.04,piece,'WarmLime',.97)
    for j,(p,q) in enumerate(zip(piece,piece[1:])):
        if p[1]>7.4 and abs(p[1]-q[1])<.001:
            box(b-.176,b+.085,p[1],p[1]+.046,min(p[0],q[0]),max(p[0],q[0]),'Slate',.92)
    # Divide into convex piers instead of a single full rectangle over the roof.
    for j,(p,q) in enumerate(zip(piece,piece[1:])):
        if p[1]>7.4 and abs(p[1]-q[1])<.001:
            low,high=sorted((p[0],q[0]))
            # Underlying roof already includes the part below x side. Thin side
            # wall runs from deck at the outside gable; every step is also solid.
            hull('Bath_FireBreak_%d'%j,'x',b-.14,b+.04,[(low,y0),(high,y0),(high,p[1]+.046),(low,p[1]+.046)])
    # Recessed family drying screens and soffit-resting dark timber. Not a second route.
    for face in (z0,z1):
        dir=1 if face==z1 else -1
        x=a+.33
        while x<b-.40:
            fa,fb=sorted((face-.024*dir,face+.032*dir))
            box(x-.047,x+.047,y0,y1-.085,fa,fb,'ShadedOak',.89)
            x+=1.41
        for x in (-44.9,-42.08,-39.25):
            fa,fb=sorted((face-.074*dir,face+.017*dir))
            box(x,x+1.14,y0+.42,y0+1.16,fa,fb,'Blackened',.80)
            fc,fd=sorted((face+.022*dir,face+.07*dir))
            for i in range(9):
                u=x+.04+.125*i
                box(u,u+.026,y0+.43,y0+1.15,fc,fd,'SilverOak',.93)
            for y in (y0+.42,y0+.76,y0+1.16):
                box(x-.045,x+1.17,y,y+.05,fc,fd,'ShadedOak',.90)
    terrace(a-.26,b+.22,y0+.01,z0-.30,z1+.30,'DarkLime')
def loom():
    global label
    label='Loom_NorthLightRoom'
    # Fits 2.6m back from climbable west edge; southern approach centered x=-22
    # still has minimum 2.67m of clear freestanding deck before the first solid.
    a,b=-25.24,-17.35
    floors=5.89
    for j,(n0,n1,n2) in enumerate(((-24.55,-20.62,8.66),(-20.62,-17.70,8.00))):
        e=6.73 if j==0 else 6.44
        cp=[(n0,floors),(n1,floors),(n1,e),(n0,n2)]
        hull('Loom_NorthLightPrism_%d'%j,'x',a,b,cp)
        part('x',a+.016,b-.017,cp,'DarkLime',.92)
        # The dark volume is behind glazing; frame line and specular glazier
        # never suggest an open route. 9 glazing panes, deep timber sills.
        stop=7.22 if j==0 else floors+.2
        box(a,b,floors,stop,n0-.005,n0+.067,'ApothBrick',.90)
        box(a,b,stop+.06,n2-.10,n0-.010,n0+.002,'Blackened',.85)
        for i in range(9):
            x=a+.061+(b-a-.19)*i/9
            gap=(b-a-.19)/9
            box(x+.007,x+gap-.023,stop+.071,n2-.14,n0-.064,n0-.050,'Glazing',.92)
            box(x+.017,x+.044,stop+.075,n2-.09,n0-.088,n0-.057,'Iron',.91)
            box(x+.065,x+.077,stop+.085,n2-.112,n0-.091,n0-.064,'Iron',.88)
        for y in (stop+.037,(stop+n2)/2,n2-.086):
            box(a,b,y,y+.044,n0-.075,n0-.037,'IndigoPaint',.97)
        skin('x',a,b,(n0,n2),(n1,e),'GreenCopper','seam')
        for x in (a,b-.10):
            part('x',x,x+.10,[(n0,n2-.17),(n1,e-.17),(n1,e-.09),(n0,n2-.09)],'ShadedOak',.81)
            for i in range(3):
                nz=n0+.25+(.93*i)
                ceiling=n2+(e-n2)*(nz-n0)/(n1-n0)
                box(x-.007,x+.106,floors,ceiling-.17,nz,nz+.089,'ShadedOak',.87)
    terrace(a-.18,b+.18,floors+.009,-24.86,-17.51,'Slate')
def kiln():
    global label
    label='Roastery_TallKiln'
    # Distinct high kiln bay and low warped loading roof; keep 2.7m clear along
    # eastern WestBridge and at least 2.25m of deck behind Courier south ledge.
    a,b=-42.78,-34.99 # axis z, smaller negative in north
    x0,x1,ridge=-28.02,-20.80,-24.08
    y0,y1,y2=5.985,8.06,10.55
    cp=[(x0,y0),(x1,y0),(x1,y1),(ridge,y2),(x0,7.22)]
    hull('Roastery_OffsetKilnPrism','z',a,b,cp)
    part('z',a+.024,b-.023,cp,'WarehouseBrick',.89)
    for p,q in (((x0,7.22),(ridge,y2)),((ridge,y2),(x1,y1))):
        skin('z',a,b,p,q,'Slate','flat')
    tube((ridge,y2+.046,a),(ridge,y2+.046,b),.087,'Clay',8,.86)
    # South gable framed stack of drying louvres, brick relieving arch and jamb cut.
    for z,direction in ((a,-1),(b,1)):
        znear,zfar=sorted((z,z+direction*.063))
        for i in range(3):
            xa=x0+.94+1.58*i;xb=xa+1.06;lo=7.05
            hi=8.35 if i==1 else 7.58
            box(xa,xb,lo,hi,znear,zfar,'Blackened',.78)
            for j in range(ceil((hi-lo)/.164)):
                y=min(hi-.065,lo+.046+j*.164)
                box(xa+.034,xb-.025,y,y+.054,znear-.008,zfar+.008,'Oxblood',.94)
            for k in (xa,xb-.060):box(k,k+.06,lo,hi,znear-.012,zfar+.012,'ShadedOak',.90)
            box(xa-.11,xb+.13,hi,hi+.115,znear-.035,zfar+.025,'ApothBrick',.99)
    label='Roastery_SpillRoof'
    xa,xb=-20.85,-18.26
    cp=[(xa,y0),(xb,y0),(xb,7.20),(xa,8.35)]
    hull('Roastery_LowLoadingSpill','z',a+.16,b+.27,cp)
    part('z',a+.16,b+.266,cp,'WarehouseBrick',.90)
    skin('z',a+.16,b+.27,(xa,8.35),(xb,7.20),'GreenCopper','seam')
    # Roof-level kiln extractor. Cap is modeled solid and its convex shape
    # spans the cap slopes only; no empty upper box stops a player.
    label='Roastery_Cowl'
    c,d=-40.26,-38.64
    p,q=-24.72,-23.40
    ystart,peak=10.12,12.02
    shell=[(p,ystart),(q,ystart),(q,11.33),(-24.08,peak),(p,11.33)]
    hull('Roastery_ClosableCowl','z',c,d,shell)
    part('z',c,d,shell,'GreenCopper',.88)
    for h in range(5):
        y=10.49+h*.155
        box(p-.028,q+.028,y,y+.083,c-.044,c+.018,'Iron',.80)
        box(p-.028,q+.028,y,y+.083,d-.015,d+.044,'Iron',.82)
    for a0,b0 in (((p,11.33),(-24.08,peak)),((-24.08,peak),(q,11.33))):
        skin('z',c,d,a0,b0,'GreenCopper','seam')
    terrace(x0-.19,xb+.16,y0+.014,a-.15,b+.47,'DarkLime')
def street_portals():
    global label
    label='Roastery_FreightArchivolts'
    # Closed doors remain at the original full solid wall. Raised brick
    # casing casts real shadows but never implies a new pass-through.
    for zc in (-35.072,-41.1512):
        for j in range(19):
            a=.018+j*pi/19;b=(j+1)*pi/19-.018
            arc=[(zc+1.252*cos(a),2.106+.641*sin(a)),(zc+1.252*cos(b),2.106+.641*sin(b)),
                (zc+1.423*cos(b),2.106+.814*sin(b)),(zc+1.423*cos(a),2.106+.814*sin(a))]
            part('x',-16.016,-15.865,arc,'WarehouseBrick',R.uniform(.88,.99))
        for k in (-1,1):
            z=zc+k*1.315
            for i in range(6):
                y=.12+i*.321
                box(-16.021,-15.883,y,y+.302,z-.109,z+.109,'WarehouseBrick',.89+.011*i)
            box(-16.020,-15.840,1.98,2.107,z-.142,z+.142,'ApothBrick',.94)
        box(-16.037,-15.804,2.909,3.052,zc-.100,zc+.102,'Ashlar' if 'Ashlar' in M else 'ApothBrick',.93)
    label='WestBath_EntranceHood'
    # The two-leaf braced wooden hood only projects inside the existing
    # capsule tolerances. It dresses the actual shut family entrance.
    za,zb=-6.62,-4.38
    lip=[(-34.055,2.888),(-33.779,2.668),(-33.779,2.743),(-34.055,3.015)]
    part('z',za,zb,lip,'ShadedOak',.88)
    for i in range(11):
        z=za+.105+.195*i
        tube((-34.035,2.993,z),(-33.788,2.744,z),.035,'Slate',8,.90)
    for z in (za+.115,zb-.115):
        tube((-34.024,2.388,z),(-33.803,2.687,z),.041,'SilverOak',6)
        box(-34.028,-33.891,2.04,2.82,z-.054,z+.054,'ShadedOak',.87)
def freight_lantern():
    global label
    # Daylit high outward loading lantern. The slanted projection is above
    # player jump headroom and below the old, untouched roof/bridge edge.
    # The two street posts stay within the measured original exterior seam.
    label='Roastery_CutawayFreightLantern'
    Z0,Z1=-36.62,-33.52
    X0,X1=-16.063,-15.126
    Y0,Y1=4.82,3.91
    skin('z',Z0,Z1,(X0,Y0),(X1,Y1),'GreenCopper','seam')
    for end in (Z0,Z1-.076):
        part('z',end,end+.076,[(X0,4.594),(X1,3.805),(X1,3.929),(X0,4.827)],'Oxblood',.96)
        part('z',end+.027,end+.055,[(X0,4.302),(X1,3.838),(X1,3.907),(X0,4.438)],'Blackened',.78)
    for i in range(7):
        z=Z0+.135+(Z1-Z0-.23)*i/6
        tube((X0,4.644,z),(X1,3.809,z),.046,'ShadedOak',8,.90)
    box(X1-.093,X1+.042,3.78,3.909,Z0,Z1,'Blackened',.92)
    box(X0-.029,X0+.056,4.564,4.720,Z0,Z1,'Oxblood',.90)
    for z in (Z0+.177,Z1-.177):
        box(X0-.038,X0+.155,3.57,4.589,z-.058,z+.058,'ApothBrick',.97)
        tube((X0+.151,3.662,z),(X1-.045,3.873,z),.050,'Iron',10,.87)
        tube((X0+.141,3.679,z),(X1-.047,3.851,z-.019),.029,'GreenCopper',8,.89)
        for y in (3.63,4.34):
            tube((X0+.147,y,z),(X0+.167,y,z),.045,'Iron',8,.80)
    # Behind the awning, a punched clerestory casing reused from kiln ventilation:
    # upper filtered windows have layered louvres and a genuine deep sill with shadow.
    label='Roastery_LoadingClerestory'
    zc=-35.073
    box(-16.122,-16.024,3.435,4.24,zc-1.426,zc+1.426,'Blackened',.86)
    for z in (zc-1.466,zc-.49,zc+.49,zc+1.466):
        box(-16.113,-15.943,3.405,4.255,z-.045,z+.045,'ApothBrick',.96)
    for y in (3.394,4.245):
        box(-16.131,-15.927,y,y+.099,zc-1.526,zc+1.526,'ApothBrick',.98)
    for i in range(13):
        z=zc-1.36+.216*i
        box(-16.094,-15.967,3.546,4.22,z-.033,z+.030,'Oxblood',.89)
        for y in (3.57,3.71,3.85,4,4.14):
            part('z',z+.023,z+.180,[(-16.079,y),(-15.963,y+.061),(-15.971,y+.081),(-16.079,y+.024)],'GreenCopper',.87)
    # Central closed twin leaf: six raised weathered panels and broad frame
    # lie inside the original solid, with a perceptible inset at the edge.
    label='Roastery_ShutLoadingDoors'
    for j in (-1,1):
        for n in range(6):
            cz=zc+j*(.064+n*.176)
            box(-16.15,-16.082,.13,2.035,cz-.079,cz+.080,'ShadedOak',R.uniform(.81,.98))
            box(-16.080,-16.049,.251,1.94,cz-.064,cz+.061,'Oxblood',R.uniform(.83,.96))
        for h in (.46,1.52):
            a,b=sorted((zc+j*.053,zc+j*1.117))
            box(-16.085,-16.029,h,h+.069,a,b,'Iron',.92)
        for h in (.52,1.62):
            z=zc+j*.248
            tube((-16.048,h,z-.075),(-16.022,h,z+.084),.031,'Iron',10,.95)
    box(-16.086,-16.001,.08,.150,zc-1.25,zc+1.25,'ApothBrick',.95)
roof_house();loom();kiln();street_portals();freight_lantern()
def color(hex):
    u=[int(hex[i:i+2],16)/255 for i in (1,3,5)]
    return tuple(x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4 for x in u)+(1.,)
mats={}
for m,(h,t,r,q) in M.items():
    material=bpy.data.materials.new(m);material.use_nodes=True
    bs=material.node_tree.nodes.get("Principled BSDF")
    bs.inputs['Base Color'].default_value=material.diffuse_color=color(h)
    bs.inputs['Roughness'].default_value=q
    if m in ('GreenCopper','Iron'):bs.inputs['Metallic'].default_value=.48
    mats[m]=material
for obj,(vertices,faces,values) in D.items():
    name=obj.rsplit('_',1)[1]
    mesh=bpy.data.meshes.new(obj);mesh.from_pydata(vertices,[],faces);mesh.update()
    ob=bpy.data.objects.new(obj,mesh);bpy.context.scene.collection.objects.link(ob);mesh.materials.append(mats[name])
    mesh.uv_layers.new(name='UVMap')
    mesh.color_attributes.new(name='COLOR_0',type='BYTE_COLOR',domain='CORNER')
    for i,f in enumerate(mesh.polygons):
        rank=sorted(range(3),key=lambda j:abs(f.normal[j]))
        for l in f.loop_indices:
            v=vertices[mesh.loops[l].vertex_index];k=values[i]
            mesh.uv_layers[0].data[l].uv=(v[rank[0]]/M[name][2],v[rank[1]]/M[name][2])
            mesh.color_attributes['COLOR_0'].data[l].color=(k,k,k,1.)
    m=ob.modifiers.new("Tangent-safe triangulation","TRIANGULATE");m.keep_custom_normals=True
# Link existing scans in editable Blender source, with no duplicated images in export.
from os.path import relpath
for m,(_,t,_,_) in M.items():
    if not t:continue
    mat=mats[m];nd=mat.node_tree.nodes;links=mat.node_tree.links;bs=nd.get('Principled BSDF')
    for suffix,pin,raw in [('diff','Base Color',False),('nor_gl','Normal',True),('rough','Roughness',True)]:
        p=PROJECT/'assets'/(t+'_'+suffix+'.jpg')
        if not p.exists():continue
        im=bpy.data.images.load(str(p),check_existing=True)
        im.filepath='//'+relpath(PROJECT/'assets'/(t+'_'+suffix+'.jpg'),PROJECT/'assets/cinema/market_d/source')
        if raw:im.colorspace_settings.name='Non-Color'
        tex=nd.new('ShaderNodeTexImage');tex.image=im
        if pin=='Normal':
            norm=nd.new('ShaderNodeNormalMap');norm.inputs['Strength'].default_value=.45
            links.new(tex.outputs['Color'],norm.inputs['Color']);links.new(norm.outputs['Normal'],bs.inputs[pin])
        else:links.new(tex.outputs['Color'],bs.inputs[pin])
bpy.context.scene.unit_settings.system='METRIC'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'roof_profiles.blend'),compress=True,relative_remap=False)
for mat in mats.values():
    for node in list(mat.node_tree.nodes):
        if node.type in ('TEX_IMAGE','NORMAL_MAP'):mat.node_tree.nodes.remove(node)
bpy.ops.export_scene.gltf(filepath=str(ROOT.parent/'roof_profiles.glb'),export_apply=True,export_tangents=False,
    export_vertex_color='ACTIVE',export_image_format='NONE',export_materials='EXPORT',export_cameras=False,export_lights=False)
print('MARKET_D',len(D),sum(len(v[1]) for v in D.values()),'authored polygons; solid bodies',len(COLLISIONS))
collision_file=ROOT.parents[3]/'game/openstory/cinema_market_d_shapes.gd'
collision_file.write_text('extends RefCounted\n## Authored by roof_profiles.py from the same Blender volumes.\nconst SOLIDS := '+json.dumps(COLLISIONS,indent=0,ensure_ascii=True)+'\n')
