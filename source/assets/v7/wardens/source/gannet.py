"""ROOFLINE V7 • 雁回航务 / GANNET-07.
Original fictional city collection craft, visual assets only.
Blender 4.3, millimetres in game axes X,Y up,-Z forward.
Run blender -b --factory-startup -t 2 -P gannet.py
"""
from pathlib import Path
from math import cos,sin,tau,pi,copysign,sqrt
from mathutils import Euler, Vector as V
from mathutils.bvhtree import BVHTree
import bpy,bmesh
D=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
bpy.context.scene.unit_settings.system='METRIC'
collection=bpy.data.collections.new('雁回航务 / GANNET • painted service hull')
bpy.context.scene.collection.children.link(collection)
def c(v):
    return tuple((int(v[j:j+2],16)/255.)**2.2 for j in (0,2,4))
def world(v):return V((v[0],-v[2],v[1]))*.001
def expn(a,n):return copysign(abs(a)**n,a)
ink='15202A';film='122E40';graphite='283841';steel='8599A8';zinc='B2BCBB'
coal='07151F';oxide='993423';red='D14B30';paper='E5E5D6';cream='ECE0BC'
brass='DF9F52';weather='DAB984';orange='EE7325';lamp='FF432C'
codes={ink:1,steel:1,zinc:1,film:2,coal:3,brass:4,weather:4,lamp:5}
mat=bpy.data.materials.new('Gannet enamel and rolled brass')
mat.use_nodes=True;mat.use_backface_culling=True
tree=mat.node_tree
vc=tree.nodes.new('ShaderNodeVertexColor');vc.layer_name='Enamel'
p=tree.nodes.get('Principled BSDF')
p.inputs['Roughness'].default_value=.42
tree.links.new(vc.outputs[0],p.inputs['Base Color'])
def ringplane(a,rx,rz,cy=0.,cx=0.,cz=0.,e=1.):
    return V((cx+rx*expn(sin(a),e),cy,cz-rz*expn(cos(a),e)))
class Cut:
    def __init__(self,k):
        self.name=k;self.v=[];self.f=[];self.colors=[];self.smooth=[]
    def wrap(self,rows,shade,smooth=True,loop=False,caps=True):
        first=len(self.v)
        n=len(rows[0]);last=first+(len(rows)-1)*n
        def face(idx,material,s):
            self.f.append(idx)
            self.colors.append(material)
            self.smooth.append(s)
        for row in rows:self.v.extend([world(x) for x in row])
        for i,row in enumerate(rows if loop else rows[:-1]):
            a=first+i*n
            b=first+((i+1)%len(rows))*n
            for j in range(n):
                k=(j+1)%n
                face([a+j,b+j,b+k,a+k],shade(i,j) if callable(shade) else shade,smooth)
        if caps and not loop:
            face(list(range(first,first+n)),shade(0,0) if callable(shade) else shade,False)
            face(list(reversed(range(last,last+n))),shade(len(rows)-2,0) if callable(shade) else shade,False)
    def loft(self,rows,m,n=28,e=.8):
        self.wrap([[ringplane(tau*j/n,rx,rz,y,x[0] if x else 0,z,e) for j in range(n)]
                   for y,rx,rz,z,*x in rows],m)
    def rail(self,points,r,m,n=6,loop=False,normal=(0,1,0),aspect=1.):
        a=V(normal)
        points=list(map(V,points))
        rows=[]
        for i,p in enumerate(points):
            tangent=points[(i+1)%len(points) if loop else min(len(points)-1,i+1)]-points[(i-1)%len(points) if loop else max(i-1,0)]
            tangent.normalize()
            if abs(a.dot(tangent))>.98:a=V((1,0,0)) if abs(tangent.x)<.97 else V((0,0,1))
            b=tangent.cross(a).normalized();a=b.cross(tangent).normalized()
            w=r[i] if isinstance(r,list) else r
            rows.append([p+w*(a*cos(tau*j/n)*aspect+b*sin(tau*j/n)) for j in range(n)])
        self.wrap(rows,m,True,loop)
    def baking(self):
        d=bpy.data.meshes.new(self.name+'_V7')
        d.from_pydata(self.v,[],self.f);d.materials.append(mat)
        d.polygons.foreach_set('use_smooth',self.smooth)
        bm=bmesh.new();bm.from_mesh(d)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        for edge in bm.edges:
            if edge.calc_face_angle(0.)>1.12:edge.smooth=False
        bm.to_mesh(d);bm.free();d.update()
        self.obj=bpy.data.objects.new(self.name,d)
        collection.objects.link(self.obj)
        print(self.name,len(d.vertices),'v',sum(len(x)-2 for x in self.f),'triangles')
    def shade(self):
        d=self.obj.data
        tree=BVHTree.FromPolygons(self.v,self.f)
        rays=[]
        for i in range(26):
            r=sqrt((i+.5)/26.);a=i*2.3999632297
            rays.append(V((r*cos(a),r*sin(a),sqrt(1-r*r))))
        ao=[]
        for v in d.vertices:
            n=v.normal.normalized()
            q=n.to_track_quat('Z','Y')
            p=v.co+n*.0014
            blocked=0
            for r in rays:
                hit=tree.ray_cast(p,q@r,.115)[3]
                if hit is not None:blocked+=(1.-hit/.115)**1.38
            ao.append(max(.51,1-.68*blocked/len(rays)))
        attr=d.color_attributes.new(name='Enamel',type='FLOAT_COLOR',domain='CORNER')
        data=[]
        for i,poly in enumerate(d.polygons):
            h=self.colors[i];rgb=c(h)
            for idx in poly.vertices:
                data.extend([v*ao[idx] for v in rgb]+[(codes.get(h,0)+1)/8.])
        attr.data.foreach_set('color',data)
        d.update()
h=Cut('GannetEnamel');sig=Cut('GannetPulse')
# Belly, graphite waist, rain-gutter lip, upper vermilion fairing and dorsal cover.
h.loft([(-293,121,126,83),(-271,185,208,70),(-248,250,328,32),(-223,292,409,-10),(-193,333,455,-37),(-146,344,488,-53),(-124,346,501,-62),(-112,355,504,-63),
        (-82,362,507,-59),(31,375,508,-38),(98,386,503,-27),(124,375,494,-24),(154,354,485,-22),(191,326,450,-21),(225,272,369,-26),(241,217,312,-14)],
       lambda i,j: [red,ink,graphite,zinc,paper,paper,ink,paper,ink,graphite,ink,zinc,red,red,oxide][i],32,.67)
h.loft([(94,343,453,31),(128,382,519,17),(143,381,521,18),(178,361,503,25),(225,339,462,35),(248,298,414,46),(265,262,353,68),(277,173,277,83),(283,68,233,97)],
       lambda i,j:[oxide,ink,red,red,red,red,paper,zinc][i],36,.67)
h.loft([(247,145,287,119),(268,156,319,121),(285,148,303,141),(305,133,272,152),(324,111,241,170),(335,85,174,194)],
       lambda i,j: ink if i<2 else paper,24,.67)
# Rounded nose. Signal slit is one swept luminous arc fitted into the glass.
def lens(rows,m):
    path=[]
    for z,x,y,cy in rows:
        path.append([(x*expn(sin(tau*j/32),.66),cy+y*expn(cos(tau*j/32),.66),z) for j in range(32)])
    h.wrap(path,m)
lens([(-444,252,88,8),(-507,306,132,12),(-533,313,133,15),(-551,313,128,19),(-594,285,119,23),(-631,246,106,27),(-652,181,84,24),(-662,132,48,24)],
      lambda i,j:[graphite,zinc,ink,coal,film,film,film][i])
for s in [-1,1]:
    h.rail([(0,101,-641),(s*115,100,-644),(s*200,92,-628),(s*256,85,-596),(s*288,71,-572)],[3,5.4,5.8,4.6,2.8],steel)
    h.rail([(0,-60,-654),(s*115,-56,-648),(s*200,-38,-635),(s*262,-32,-610),(s*287,-21,-585)],[6.1,6.4,6.7,7.,4.8],ink)
    sig.rail([(0,21,-667),(s*83,23,-665),(s*151,27,-658),(s*225,37,-635),(s*270,55,-601),(s*280,66,-593)],[19,24,22,19,9,2],lamp,10,False,(0,1,0),1.13)
    for j in range(3):
        x=s*(96+j*45)
        h.rail([(x,-154,-561),(x+13*s,-199,-516)],9,ink,6,False,(0,1,-1))
    # Painted ribs and fasteners in the fairing. Side code broken by the
    # wheel arches, with a short brass return line and cream arc.
    h.rail([(s*24,197,-481),(s*129,195,-460),(s*226,185,-414),(s*298,178,-338),(s*336,193,-250),(s*342,195,-181)],
        [4,6,7,7,6,3],cream,6,False,(0,1,0),1.21)
    for k in range(3):
        off=62*k
        h.rail([(s*176,267,21+off),(s*218,267,17+off),(s*273,257,-1+off)],[6,11,5],ink,8)
        h.rail([(s*185,272,28+off),(s*232,269,23+off),(s*269,260,12+off)],[2,4,2],oxide,5)
    # Wing-root arches. Each sector has its own folded return and soft edge.
    h.loft([(-73,138,106,34,s*386),(-40,202,164,31,s*431),(24,241,172,32,s*469),(94,228,139,47,s*501),(123,198,124,49,s*516),(136,137,98,54,s*537)],lambda i,j:[graphite,ink,zinc,paper,cream][i],18,.75)
    h.rail([(s*329,-23,-160),(s*368,11,-198),(s*401,44,-204),(s*465,79,-164),(s*543,102,-104)],[39,56,51,39,28],brass,10)
    # Swept tail patches. Inset return lines remain below the wing tips.
    fin=[(-73,42,121,405,s*303),(0,47,192,424,s*336),(87,48,202,464,s*379),(189,39,170,529,s*424),(289,32,123,584,s*470),(360,24,95,621,s*505),(384,13,64,648,s*516)]
    h.loft(fin,lambda i,j:[ink,oxide,red,red,cream,red][i],14,.79)
    h.rail([(s*379,-24,466),(s*418,79,504),(s*459,181,524),(s*494,257,586),(s*525,334,617)],[7,12,12,10,4.],ink,6)
    sig.rail([(s*514,364,681),(s*521,370,637),(s*516,369,587)],[5.,11.,8.],lamp,6)
# A folded rear hatch and route-handoff lights, not a box behind the visor.
for i in range(4):
    y=-131+52*i; z=[403,442,461,471][i]
    h.rail([(-198,y,z-26),(-121,y,z-6),(-31,y,z+5),(56,y,z+6),(135,y,z-6),(207,y,z-24)],15.,steel if i==3 else graphite,8,False,(0,1,0),.69)
for s in [-1,1]:
    sig.rail([(s*44,159,533),(s*119,153,525),(s*185,153,511)],[8,11,6],lamp)
    for k in range(3):
        h.rail([(s*(26+21*k),314,309),(s*(26+21*k),329,207)],4.,graphite)
h.rail([(-106,287,-129),(-39,286,-184),(0,278,-221),(32,289,-178),(109,279,-125)],10.,ink,8)
h.rail([(-63,290,-103),(0,290,-146),(69,290,-107)],6.6,orange)
# Each wheel is a separate local pivot. Parent pose supplies the tilt as in
# the original Gannet. Static shrouds and signal piping are folded into h/sig.
wheels=[]
for s in (-1,1):
    turn=Euler((.48,0,0)).to_matrix()
    origin=V((950*s,100,30))
    def worldrim(a,r,y):return origin+turn@V((r*sin(a),y,r*cos(a)))
    def orbit(C,rad,y,t,m,n=40):
        C.rail([worldrim(tau*i/n,rad,y) for i in range(n)],t,m,6,True,turn@V((0.,1.,0.)))
    rimprofile=[(355,0),(359,-53),(373,-76),(401,-84),(428,-80),(448,-58),(464,-16),(466,18),(458,49),(438,72),(417,81),(395,80),(369,62),(358,44)]
    rows=[[worldrim(tau*i/44,r,y) for r,y in rimprofile] for i in range(44)]
    def livery(i,j):
        if j in (0,1,13):return graphite
        if j in (2,7,11):return ink
        if j in (3,6,10):return zinc
        if i in (2,3,4,21,22,23,39,40,41):return red
        if i in (5,24,42):return brass
        return paper
    h.wrap(rows,livery,True,True)
    orbit(sig,365,59,11,lamp)
    orbit(sig,374,-72,6,lamp)
    orbit(h,457,-36,7,ink)
    orbit(h,422,80,5,steel)
    for j in range(10):
        a=tau*(j+.2)/10.
        h.rail([worldrim(a,443,-59),worldrim(a,469,-9),worldrim(a,473,15),worldrim(a,451,59),worldrim(a,431,75)], [4,7.,8.,7.,4],graphite,5)
    for j in range(4):
        a=tau*(j+.14)/4.
        h.rail([worldrim(a,367,-22),worldrim(a-.11*s,254,-40),worldrim(a-.21*s,101,-37),worldrim(a-.26*s,60,-27)],[16,17,15,10],graphite,7)
    wheel=Cut('GannetPort' if s<0 else 'GannetStarboard')
    wheels.append(wheel)
    wheel.loft([(-74,35,35,0),(-65,67,67,0),(-32,87,87,0),(4,98,98,0),(21,94,94,0),(53,72,72,0),(66,61,61,0),(89,50,50,0),(97,28,28,0)],lambda i,j:[ink,red,graphite,ink,red,brass,red,zinc][i],16,1.)
    for j in range(6):
        row=[]
        for radius,bias,height,wid in [(67,-.3,10,.21),(141,-.22,21,.26),(199,-.19,21,.23),(275,-.07,18,.13),(326,.17,24,.094),(331,.22,26,.06)]:
            rr=[]
            for dy,d in [(-7,-1),(-8,1),(8,.84),(8,-.88)]:
                a=tau*j/6.+s*(bias+wid*d)
                rr.append((radius*sin(a),height+dy,radius*cos(a)))
            row.append(rr)
        wheel.wrap(row,lambda i,j: zinc if i==4 else (graphite if j%2 else ink),False)
for piece in [h,sig]+wheels:
    piece.baking()
    piece.shade()
for i,w in enumerate(wheels):
    w.obj.location=world((950*(i*2-1),100,30))
    w.obj.rotation_euler.x=.48
bpy.context.view_layer.update()
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.shading.color_type='VERTEX'
        area.spaces.active.region_3d.view_distance=3.7
        area.spaces.active.overlay.show_floor=False
bpy.ops.wm.save_as_mainfile(filepath=str(D/'Gannet_07.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(D.parent/'gannet.glb'),export_format='GLB',export_animations=False,
    export_normals=True,export_texcoords=False,export_yup=True,export_vertex_color='ACTIVE',export_materials='EXPORT',
    export_image_format='NONE',export_copyright='ROOFLINE V7 | Yanhui Gannet 07')
