"""ROOFLINE V7 • 雁回 / WIND-CARVED   •   Four fitted costumes for Lin Du.
Original meshes; reuses ROOFLINE's ankle last, glove block and FK/IK pivots.
Blender 4.3.2, no add-ons or texture dependencies, local units mm (Y up).
Run four times: blender -b --factory-startup --python windcarved.py -- ferry
Replace ferry with foundry, summit or school. Front is -Z in the game.
"""
import math, sys
from pathlib import Path
from math import sin, cos, pi, tau, atan2
import bpy, bmesh
from mathutils import Vector, Matrix

SRC = Path(__file__).resolve().parent
ROOT = SRC.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
style=sys.argv[-1] if '--' in sys.argv else 'ferry'
assert style in ('ferry','foundry','summit','school')
bpy.context.scene.name='Lin Du - '+style
bpy.context.scene.unit_settings.system='METRIC'
lib={}
def material(name, code, color, rough=.75, metal=0):
    # Prefix is a stable shader panel ID, not an object-order dependency.
    m=bpy.data.materials.new('P%02d_%s'%(code,name))
    def linear(v):
        x=v/255
        return x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4
    rgb=[linear(int(color[i:i+2],16)) for i in (0,2,4)]
    m.use_nodes=True
    m.diffuse_color=(*rgb,1)
    m.roughness=rough
    m.metallic=metal
    bs=m.node_tree.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value=(*rgb,1)
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    lib[name]=m

material('Tyvek',17,'BFC6B5',.77)
material('Salt',1,'CFD5C5',.74)
material('Foam',1,'9FB8B2',.67)
material('Reef',1,'26515C',.70)
material('Wave',18,'296073',.68)
material('Seal',1,'192C38',.66)
material('Ink',0,'101A23',.66)
material('Buckle',0,'30424A',.38,.32)
material('Mica',8,'C3DAD5',.37,.27)
material('Sun',0,'FF782A',.50,.03)
material('Flare',1,'F6501B',.65)
material('Lava',1,'A63B24',.69)
material('Strap',20,'18232A',.83)
material('Hem',1,'101F2B',.78)
material('Neoprene',14,'1B2B35',.87)
material('Mistral',3,'35707C',.74)
material('Collar',19,'264757',.73)
material('Aurora',7,'1F4153',.19,.68)
material('Cuff',16,'223A49',.78)
material('Sleeve',12,'C3CABE',.80)
material('FlashLeft',10,'C7CFBB',.74)
material('FlashRight',11,'2F6170',.70)
material('Carbon',0,'24323D',.56,.06)
material('Trousers',15,'314452',.78)
material('Rib',13,'2C404D',.78)
material('Lab',2,'F56B25',.69)
material('Talus',1,'B74724',.72)
material('Edge',0,'7B301F',.72)
material('Bungee',0,'162632',.63)
material('Strobe',6,'FF641F',.61)
material('Grip',1,'1E3241',.73)
material('FingerLeft',4,'1C2B32',.79)
material('FingerRight',5,'1C2B32',.79)
material('Cool',0,'55DCD2',.36,.08)
material('Dial',9,'1B594F',.28,.40)
material('Rubber',0,'1B2732',.89)
material('Lug',0,'344654',.84)
material('EVA',0,'D4C8AB',.72)
material('Vent',21,'345263',.62)
material('Ridge',22,'2B454F',.60)
material('Geo',23,'416875',.63)
material('Lip',24,'CB5F2A',.58)
material('Lift',25,'355363',.66)
material('Smoke',0,'678986',.59,.12)

def g2b(x):
    return Vector((x[0]*.001,-x[2]*.001,x[1]*.001))
def powr(v,a):
    return math.copysign(abs(v)**a,v)
def axis(a,b):
    return (Vector(b)-Vector(a)).normalized()
def normal_of(p,q,r):
    return (Vector(q)-Vector(p)).cross(Vector(r)-Vector(p)).normalized()
class Cut:
    def __init__(self,name,parent,at):
        self.name=name; self.parent=parent; self.at=at
        self.verts=[]; self.faces=[]; self.fm=[]; self.uv=[]; self.smooth=[]
    def part(self,verts,faces,color,smooth=False,uvs=None):
        off=len(self.verts)
        self.verts.extend(g2b(v) for v in verts)
        for i,f in enumerate(faces):
            self.faces.append(tuple(j+off for j in f))
            self.fm.append(color[i] if type(color)==list else color)
            self.smooth.append(smooth)
            self.uv.extend(uvs[i] if uvs is not None else
                [(self.verts[off+j][0]*3.7 + self.verts[off+j][1]*.81,self.verts[off+j][2]*3.9+self.verts[off+j][1]*2.7) for j in f])
    def wrap(self,rows,cols,mat,smooth=True,caps=True):
        faces=[]; materials=[]; uv=[]
        for k in range(len(rows)-1):
            for j in range(cols):
                a=k*cols+j; b=k*cols+(j+1)%cols
                faces.append([a,a+cols,b+cols,b])
                materials.append(mat(k,j) if callable(mat) else mat)
                u=j/cols; v=k/(len(rows)-1)
                u1=(j+1)/cols; v1=(k+1)/(len(rows)-1)
                uv.append([(u,v),(u,v1),(u1,v1),(u1,v)])
        if caps:
            faces += [list(range(cols)),list(reversed(range((len(rows)-1)*cols,len(rows)*cols)))]
            materials += [materials[0],materials[-1]]
            for d in [1,-1]:
                uv.append([(.5+.5*sin(j*tau/cols),.5+.5*cos(j*tau/cols)) for j in (range(cols) if d>0 else reversed(range(cols)))])
        self.part([v for row in rows for v in row],faces,materials,smooth,uv)
    def profile(self,rows,mat,segments=16,ex=.88,warp=None,pos=(0,0,0)):
        # row: y, half-width, half-depth, forward offset[, lateral offset]
        shell=[]
        for k,row in enumerate(rows):
            y,rx,rz,z,*xx=row
            points=[]
            for j in range(segments):
                ang=j*tau/segments
                x=powr(sin(ang),ex)*rx+(xx[0] if xx else 0.)
                zz=-powr(cos(ang),ex)*rz+z
                p=(x,y,zz)
                if warp:p=warp(k,ang,*p)
                points.append(Vector(p)+Vector(pos))
            shell.append(points)
        self.wrap(shell,segments,mat)
    def tube(self,pts,rad,mat,sides=6):
        rings=[]
        for i,p in enumerate(pts):
            tangent=axis(pts[max(0,i-1)],pts[min(i+1,len(pts)-1)])
            if i==0:
                guess=Vector((0,1,0)) if abs(tangent.y)<.88 else Vector((0,0,1))
                left=tangent.cross(guess).normalized()
            else:
                left=(left-left.dot(tangent)*tangent).normalized()
            down=tangent.cross(left).normalized()
            r=rad[i] if type(rad)==list else rad
            rings.append([Vector(p)+r*(left*cos(tau*k/sides)-down*sin(tau*k/sides)) for k in range(sides)])
        self.wrap(rings,sides,mat)
    def block(self,p,size,mat,rot=(0,0,0)):
        from mathutils import Euler
        transform=Euler(rot).to_matrix()
        pts=[Vector(p)+transform@Vector((x*size[0]/2,y*size[1]/2,z*size[2]/2))
             for y in (-1,1) for x,z in ((-1,-1),(1,-1),(1,1),(-1,1))]
        self.wrap([pts[:4],pts[4:]],4,mat,False)
    def band(self,pts,width,deep,mat,n=(0,0,1)):
        rings=[]
        for i,p in enumerate(pts):
            tangent=axis(pts[max(0,i-1)],pts[min(i+1,len(pts)-1)])
            left=tangent.cross(Vector(n)).normalized()
            up=left.cross(tangent).normalized()
            r=width[i] if type(width)==list else width
            rings.append([Vector(p)+left*(s*r/2)+up*(v*deep/2) for s,v in ((-1,-1),(1,-1),(1,1),(-1,1))])
        self.wrap(rings,4,mat,False)
    def panel(self,poly,normal,mat,deep=2.5):
        # Low, shaped sewn-on applique, optional depth.
        n=Vector(normal).normalized()
        if normal_of(*poly[:3]).dot(n)<0: poly=poly[::-1]
        p=[Vector(x) for x in poly]
        V=p+[x-n*deep for x in p]
        l=len(poly)
        F=[list(range(l)),list(reversed(range(l,l*2)))]
        for j in range(l):
            i=(j+1)%l
            F.append([j,j+l,i+l,i])
        self.part(V,F,mat,False)
    def bake(self,collection,bones):
        data=bpy.data.meshes.new(self.name+'_TPL')
        data.from_pydata(self.verts,[],self.faces)
        mats=list(dict.fromkeys(self.fm))
        for m in mats: data.materials.append(lib[m])
        uv=data.uv_layers.new(name='Cut')
        for p,f,s in zip(data.polygons,self.fm,self.smooth):
            p.material_index=mats.index(f)
            p.use_smooth=s
        for i,t in enumerate(self.uv):
            uv.data[i].uv=t
        # Keep laminated foil edges crisp, cloth panel edges blended.
        bm=bmesh.new(); bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        for e in bm.edges:
            if e.calc_face_angle(0)>1.05:e.smooth=False
        bm.to_mesh(data);bm.free();data.update()
        o=bpy.data.objects.new(self.name,data);collection.objects.link(o)
        if self.parent: o.parent=bones[self.parent]
        o.location=g2b(self.at);o['mount']=self.name
        bones[self.name]=o
        return sum(len(x)-2 for x in self.faces)

parts=[]
def pivot(name,parent,at):
    p=Cut(name,parent,at);parts.append(p);return p
def fold(s,phase=0,stretch=1,side=0):
    def f(k,t,x,y,z):
        a=sin(3*t+y*.030+phase)+.54*cos(5*t-y*.077)
        bias=sin(y*.082+phase+1.8*sin(t)+.47*cos(t*3))
        add=stretch*(1.3*a+3.3*bias)
        return x+add*sin(t)+side*.012*y, y+stretch*(3*a+1.3*sin(y*.062+2*t)),z-add*cos(t)
    return f

from math import exp,sqrt
import random
rnd=random.Random(1052)
mechanic=style=='foundry'
climber=style=='summit'
school=style=='school'
ferry=style=='ferry'
make_panel=material
def style_colors(*spec):
    for name,tag,c,*rm in spec:material(name,tag,c,*rm)
ground,waist,bright,shade,cloth,skin,trim,accent,metal={
    'ferry':('20354B','385463','DEAA55','B16B3D','16495B','DC9773','E8D4AB','E95933','A96A38'),
    'foundry':('513E38','655645','B94D32','833725','21434D','CE8863','E7CD92','F7A32B','BF7147'),
    'summit':('2D4058','3E5162','F2E7D0','98ADA8','DCE2D6','D59370','AAD5D7','368991','937453'),
    'school':('1C3E73','305592','F0EEE0','809BB0','245499','EEAD86','FFFAEB','DD4F37','B7A38C')
}[style]
style_colors(('Trousers',15,ground),('Rib',13,ground),('Reef',1,cloth),('Sleeve',1,cloth),
 ('Seal',1,waist),('Piping',8,trim,.53),('Bright',1,bright),('Shade',1,shade),('Binder',20,accent),
 ('Fire',0,accent,.56),('Leather',26,'673E31',.69),('LeatherEdge',26,'9D5639',.64),('Chest',22,cloth,.73),
 ('Gusset',27,waist,.81),('Welt',28,bright,.83),('Gaiter',28,cloth,.75),('Rope',29,accent,.74),
 ('Sun',0,accent,.52),('Salt',1,trim),('Foam',1,trim),('Mica',8,'D3DFD6',.35,.22),
 ('Skin',30,skin,.69),('Suntan',30,'AD604F',.79),('Flush',30,'C77A63',.73),
 ('UpperLip',30,'984F41'),('LowerLip',30,'BE745D'),('Lash',0,'361E20'),('Eye',36,'D6C9B9',.44),('EyeLine',37,'332425',.61),('EyeLight',38,'EFF2E9',.3),
 ('Pupil',36,'0B131A',.32),('Iris',36,'543528',.31),('Sky',31,'D8F2F3',.23),
 ('Hair',32,'211D22',.69),('Lock',32,'2F2527',.65),('Tip',32,'49332D',.67),('Sideburn',32,'13171D',.75),
 ('Brass',33,metal,.39,.71),('Steel',33,'9EA7A7',.35,.82),('Oil',33,'34434B',.39,.63),
 ('Filament',31,'94F8E4',.18,.14),('Fatigue',26,'39474B',.63),
 ('Wind',34,'CA4426' if ferry else ('B5412F' if climber else '304854'),.87),('Fly',6,accent,.77),
 ('Rill',34,'AA311E' if (ferry or climber) else '253741',.85),
 ('WindWelt',34,'D85734' if ferry else ('C54B35' if climber else '3E5761'),.86),
 ('Belt',20,'342E31',.87),('Canvas',27,'27747A' if ferry else ('826045' if mechanic else '2E6082'),.79),
 ('Outer',27,'205765' if ferry else ('513E36' if mechanic else '294464'),.83),
 ('Tape',20,'CC884D' if ferry else ('C6934F' if mechanic else '67A4B6'),.67),
 ('Cuff',16,waist),('Inlay',21,ground),('Grip',1,'202936'),('Headband',28,'9A3929' if mechanic else 'D1D6C4'),
 ('Dawn',31,'FD9A4E',.36),('Hemline',35,cloth,.83),('Fleece',28,'EACAA1' if mechanic else 'F2E3C8'),
 ('Lace',29,trim,.81),('ScarfFly',39,'D94227',.83),('ScarfShadow',39,'AB3224',.87),('ScarfWelt',39,'E9AD65',.71),('CollarRib',28,shade),('Boot',1,ground),('Flare',1,accent))
# V7 / Suede, wax coatings, inside binding and tissue colours.
style_colors(('EyePink',36,'C48776',.49),('Limbus',36,'2B2022',.39),
 ('IrisWick',36,'895035',.34),('SkinLight',30,'E7A985' if not school else 'F3B690',.62),
 ('LidShadow',30,'AA5943',.77),('Nostril',30,'6A322B',.79),('LipWash',30,'C16F50',.67),
 ('SunDot',30,'BE7152' if not school else 'D28365',.77),('Swept',32,'372A29',.74),
 ('Burnish',26,'B27B4D',.61),('ShellCord',27,'384B5A' if not school else '42689C',.79),
 ('Wax',26,'592F26',.61),('Gunblue',33,'344450',.34,.71),('RingBrass',33,'D8A363',.41,.69),
 ('Thread',29,'D6C48D',.74),('PostTeal',27,'26686D',.74),('PostWhite',27,'F3DFB1',.72),
 ('PostRed',27,'D5522E',.74),('Lacquer',0,'CC4830',.56),('Binding',20,'1B242D',.85),
 ('Cinder',21,'2C3941',.73),('LeatherMate',26,'81543C',.71))
def ellipse(part,center,radius,mat,n=12,r=6,warp=None):
    x,y,z=center; a,b,c=radius
    part.profile([(y+b*sin(u),a*cos(u),c*cos(u),z,x) for u in
        [-1.51+3.02*i/r for i in range(r+1)]],mat,n,1,warp)
def seg(arm,center,rad,w,h,material,n=12,axis=(1,0,0)):
    d=Vector(axis).normalized();p=Vector(center)
    arm.tube([p-d*w*.5,p-d*w*.37,p+d*w*.37,p+d*w*.5],[rad-h,rad,rad,rad-h],material,n)
def loop(part,p,a,b,rx,ry,width,mat,n=28,ns=6):
    p=Vector(p);a=Vector(a);b=Vector(b)
    part.tube([p+a*(rx*cos(tau*j/n))+b*(ry*sin(tau*j/n)) for j in range(n+1)],width,mat,ns)
def wire(part,pts,rad=2.1,mat='Piping',n=6):
    part.tube(pts,rad,mat,n)
def buckle(p,pt,w,h,m='Brass',s=4):
    x,y,z=pt;r=3.8
    p.tube([(x+(w/2-r)*u,y+(h/2-r)*v,z) for u,v in ((-.9,-1),(.9,-1),(1,-.87),(1,.87),(.9,1),(-.9,1),(-1,.87),(-1,-.87),(-.9,-1))],s,m,7)
    p.tube([(x-w*.44,y,z),(x+w*.44,y,z)],s*.81,m,6)
def seam(part,start,end,count,mat='Salt',size=.82):
    a,b=Vector(start),Vector(end)
    for i in range(count):
        wire(part,[a.lerp(b,i/count),a.lerp(b,(i+.49)/count)],size,mat,4)
hip=pivot('Pelvis',None,(0,943,0))
hip.profile([(-89,91,72,9),(-68,145,92,14),(-29,156,101,9),(35,155,101,5),(82,133,97,0)],'Trousers',16,.82)
hip.profile([(-23,152,97,4),(-9,157,98,4),(26,155,97,4),(38,151,94,4)],'Strap',16,.79)
hip.block((0,3,-97),(52,29,14),'Buckle')
hip.block((1,4,-105),(36,18,4),'Ink')

body=pivot('Spine','Pelvis',(0,25,0))
def cut(k,t,x,y,z):
    u=sin(4*t+1.6*sin(y*.045)+.33*k)
    v=sin(y*.115+1.3*sin(t*2)+.55*cos(t*4))
    lift=6*u + sin(3*t)*5
    if y<60:lift+=cos(t)*5+5*sin(3*t+.34)
    if 92<y<250:lift+=12*sin(t-.14)*sin(3*t+1.8)
    r=(4.2*u+2.1*v)*min(1,max(.25,(400-y)/200))
    w=1.04 if climber else ((.91+.095*min(1.,max(0.,(y-290)/80))) if school else .975)
    return x*w+r*sin(t),y+lift,z*w-r*cos(t)
def coat(k,j):
    side= 8<=j<=12 or 27<=j<=31
    if k==0:return 'Belt'
    if k==1:return 'Piping' if school else 'Shade'
    if k<4: return 'Gaiter'
    if k<10:return 'Hemline'
    if side:return 'Gusset'
    if k==16:return 'Piping'
    if k>16: return 'Bright'
    return 'Chest'
body.profile([(-56,169,120,6),(-49,175,125,6),(-42,175,125,6),(-34,175,126,5),(-27,176,126,5),
    (-18,182,133,4),(4,185,134,6),(20,177,122,4),(37,184,128,4),(54,177,120,1),(76,163,119,-1),
    (91,166,122,-3),(112,159,117,-1),(146,160,121,-2),(180,170,124,-5),(225,185,127,-6),(257,193,131,-5),
    (265,194,132,-5),(305,208,134,-3),(354,213,121,1),(384,211,115,4),(408,190,102,5),(433,139,87,7),
    (446,101,74,5)],coat,40,.90,cut)
body.profile([(397,67,68,1),(444,65,65,-3),(486,60,61,-6),(512,54,58,-9),(545,48,50,-12),(594,54,56,-16)],
    lambda k,j:'Skin' if k>1 else 'Gaiter',24,.97)
# Zipper with offset weather flap and recessed teeth.
zipline=[(0,-49,-123),(1,-5,-132),(4,42,-131),(2,75,-127),(1,129,-125),(0,216,-135),(0,286,-142),
         (0,345,-132),(0,378,-121),(0,411,-104),(0,441,-91)]
if school:zipline=[(x,y,z*.92)for x,y,z in zipline]
body.band(zipline,21,6,'Shade' if not school else 'Salt')
wire(body,[(x-2,y,z-3)for x,y,z in zipline],3.1,'Belt')
wire(body,[(x+2,y,z-3)for x,y,z in zipline],1.8,'Steel')
for i in range(len(zipline)-1):
    a=Vector(zipline[i]);b=Vector(zipline[i+1]);v=Vector((7,0,-4))
    seam(body,a+v,b+v,int((a-b).length/9)+1,'Welt' if not school else 'Belt',.64)
body.block((0,377,-125),(10,19,6),'Steel')
body.tube([(0,378,-128),(-10,366,-136),(-9,328,-151),(1,368,-140),(0,378,-128)],2.4,'Fire')
for s in (-1,1):
    body.band([(s*54,130,-122),(s*93,105,-112),(s*139,69,-79)],13,7,'Inlay',(s*.4,0,-1))
    wire(body,[(s*60,128,-128),(s*96,104,-116),(s*137,75,-86)],1.9,'Shade')
    if not school:
        wire(body,[(s*69,431,-91),(s*73,397,-118),(s*76,371,-128),(s*72,338,-138)],3.1,'Belt')
        wire(body,[(s*72,338,-138),(s*71,320,-139)],4.4,'Brass')
        body.band([(s*64,-22,132),(s*128,0,111),(s*164,48,69)],8,5,'Piping',(s*.54,0,1))
if school:
    body.profile([(399,117,100,8),(425,124,102,8),(447,111,96,6),(476,91,87,3),(483,90,86,3),(495,83,76,3)],
                 lambda k,j:['Reef','Bright','Reef','Piping','Reef'][k],30,.91,fold(1))
    body.panel([(-86,345,-122),(-52,340,-135),(-57,299,-133),(-76,293,-129),(-90,306,-123)],(0,0,-1),'Reef')
    body.band([(-86,327,-126),(-71,307,-138),(-57,326,-137)],5,3,'Salt')
else:
    def throat(k,t,x,y,z):
        u=sin(3*t+1.3*k)+.54*cos(5*t-.4*k)+.6*sin(3*t+2*k)
        return x+4*u*sin(t),y-12*cos(t)+5*u+4.6*sin(2*t+k)+8*sin(t),z-4*u*cos(t)
    if not mechanic:
        body.profile([(386,114,101,28),(403,133,114,27),(419,149,128,30),(427,144,122,33),(435,154,130,32),
          (445,149,118,25),(449,147,111,23),(458,137,111,22),(470,116,100,22),(484,94,85,14),(490,79,76,6)],
            lambda k,j: ['Shade','Shade','Shade','Bright','Welt','Piping','Shade','Bright','Welt','Shade'][k],36,.92,throat)
    # A single folded scarf with a broad diagonal turn. No floating piping.
    def cashmere(k,t,x,y,z):
        r=(y-419.)/110.
        turn=sin(t+.31)*13.7*cos((r-.25)*3.22)
        pull=11.7*sin(2*t+.14)*(.44+r*.47)
        knot=8.3*sin(t+.72+3.*r)+3.1*cos(3*t-.71*k)
        rear=cos(t)
        dip=-17.*rear+turn+pull+2.9*sin(2*t-1.3*r)+1.8*cos(6*t+.43*k)
        delta=1.4*sin(2*t-.3*k)+1.67*cos(4*t-.21*k)
        return (x+sin(t)*(knot*.47+delta)+2.1,y+dip,z-rear*(knot+delta))
    body.profile([(408,72,68,2),(419,90,91,2),(428,103,106,2),(437,106,107,2),
                  (440,107,103,2),(442,108,102,2),(446,108,112,1),(453,111,114,1),
                  (468,107,108,1),(474,101,99,0),(477,102,97,0),(480,108,109,-1),
                  (484,111,112,-1),(489,110,112,0),(496,108,109,-1),(508,99,94,-1),
                  (519,91,84,-3),(523,87,79,-4),(528,85,75,-2),(532,80,71,-5),(535,63,64,-5)],
               lambda k,j:'Rill' if k in (3,4,9,10) else ('WindWelt' if k in (6,12,17) else 'Wind'),
               52,.92,cashmere)
    if ferry or mechanic:
        direction=-1 if ferry else 1
        # Cross-body load sling; padding compresses toward waist.
        def mirror(points):return [(direction*x,y,z)for x,y,z in points]
        sling=mirror([(-148,427,48),(-149,440,3),(-145,423,-69),(-133,381,-108),(-101,341,-129),(-53,292,-144),
                    (0,253,-149),(62,206,-138),(116,159,-113),(151,136,-79),(169,114,-24),(163,98,50),(130,83,93)])
        body.band(sling,[50,53,56,61,65,65,48,46,45,44,42,42,42],13,'Belt')
        pad=sling[2:7]
        body.band([(x,y,z-8) for x,y,z in pad],[45,49,47,42,35],8,'Leather' if mechanic else 'Outer')
        wire(body,[(x-9,y-5*direction,z-15) for x,y,z in pad],2.3,'Piping')
        body.band([(x,y,z-11) for x,y,z in pad[1:3]],13,5,'Tape')
        # A pair of hand-tacked webbing seams across the shoulder.
        for ja,jb in zip(pad[1:],pad[2:]):
            seam(body,(ja[0]+9,ja[1]+6*direction,ja[2]-14),(jb[0]+9,jb[1]+6*direction,jb[2]-14),11,'LeatherEdge',.7)
        body.band([(x,y,z-7)for x,y,z in sling[6:10]],15,6,'Tape')
        buckle(body,(25*direction,234,-155),48,40,'Steel')
        body.band(mirror([(130,426,-72),(147,377,-99),(133,321,-121),(106,260,-128),(62,203,-139)]),
                  [28,28,28,27,26],10,'Belt',(direction*.45,0,-1))
        body.band(mirror([(138,377,-108),(138,338,-123)]),12,8,'Binder')
        body.block((direction*125,298,-130),(30,25,13),'Buckle',(0,-direction*.48,-direction*.29))
    else:
        for s in (-1,1):
            body.band([(s*100,448,-39),(s*129,392,-104),(s*128,341,-132),(s*114,257,-137),(s*105,178,-118),(s*151,125,-69),
                  (s*172,112,-2),(s*163,97,67),(s*105,81,120)], [47,54,54,46,45,39,39,39,43],16,'Outer',(s*.42,0,-1))
            body.band([(s*125,381,-116),(s*128,336,-141),(s*115,267,-145)],17,6,'Tape')
            body.band([(s*105,454,57),(s*137,405,95),(s*132,343,107)],51,14,'Outer')
            buckle(body,(s*121,270,-148),29,33,'Oil',3.2)
        body.band([(-106,263,-145),(0,253,-156),(119,259,-138)],17,7,'Strap')
        body.block((25,256,-161),(35,25,9),'Buckle')
        body.block((25,256,-167),(22,9,5),'Fire')
if ferry:
    # Two cut ends, the long one pinched and turned at the knot on his left
    # shoulder. The attachment edge stays fixed when the wind picks up.
    ellipse(body,(-91,480,81),(38,32,46),'Wind',14,8)
    for ribbon in range(2):
        rings=[]
        count=32 if ribbon==0 else 24
        for j in range(count+1):
            u=j/count
            x=-89-82*u-43*u*u+ribbon*(3-38*u)-10*sin(4*u)
            y=484-u*(228-102*ribbon)+8*sin(6*u)
            z=89+114*min(1.,u*2.7)+31*sin(4*u)+12*u+19*ribbon*u
            width=(32+23*sin(2.2*u)) if ribbon==0 else 26+7*sin(2*u)
            def at(v,t):
                notch=13*(1-abs(v))*max(0,min(1,(u-.84)/.16))
                return (x+width*.5*v,y-14*v*u+notch,z+9*sin(v*2+7*u)+3.5*t)
            rings.append([at(v,1) for v in (-1,-.87,-.5,0,.5,.87,1)] + [at(v,0)for v in (1,.87,.5,0,-.5,-.87,-1)])
        body.wrap(rings,14,lambda k,j:'ScarfWelt' if k in (count-6,count-4) else ('ScarfShadow' if j in (0,5,6,7,12,13) else 'ScarfFly'))
# The backpack and its loose end are spring-mounted by the game.
bag=pivot('MessengerPack','Spine',(0,340,137))
tail=pivot('LooseWebbing','MessengerPack',(84,-172,74))
def pack_fold(k,t,x,y,z):
    v=sin(5*t+k*1.7)
    return x+2*v*sin(t),y+2.5*sin(2*t-1.7*k)+(x*.27 if ferry else 0),z-2.4*v*cos(t)
if school:
    # No backpack in the chase memory. Wind-blown school track jacket tab.
    bag.band([(-73,-48,-6),(0,-65,3),(75,-48,-6)],11,5,'Reef')
    tail.block((0,0,0),(17,11,5),'Mica')
    tail.band([(0,0,3),(2,-15,2),(0,-38,3)],10,3,'Fly')
elif ferry:
    bag.profile([(-266,96,29,-11),(-253,137,44,-1),(-231,162,58,3),(-218,170,60,5),(-197,171,58,5),(-184,170,63,4),
        (-152,173,63,6),(-122,174,68,7),(-114,171,66,8),(-102,174,69,7),(-68,172,65,6),(-46,167,62,7),(-27,148,52,7),(-21,118,34,8)],
        lambda k,j: 'Leather' if k<=2 else ('Outer' if k<6 or j in range(6,11) else 'Canvas'),32,.51,pack_fold)
    bag.profile([(-140,114,20,60),(-126,146,29,59),(-110,153,33,58),(-82,160,34,56),(-78,161,34,56),(-45,165,43,48),
        (-32,168,56,27),(-23,165,62,23),(-15,150,59,16),(-10,123,33,12)],
        lambda k,j:['Leather','Outer','Outer','Tape','Canvas','Canvas','Canvas','Canvas','Outer'][k],32,.5,pack_fold)
    # Embossed swallow with double chevron and bars on a stitched leather patch.
    bag.band([(-75,-100,95),(-10,-82,96),(54,-65,96)],59,4,'Leather')
    wire(bag,[(-67,-89,99),(-21,-102,99),(8,-61,100),(-21,-84,99),(-67,-89,99)],3.1,'Salt')
    wire(bag,[(-16,-102,99),(15,-63,99)],2.3,'Fire')
    for i in range(3):wire(bag,[(21,-70-7*i,99),(45,-63-7*i,99)],1.2,'Salt')
    seam(bag,(-74,-74,100),(49,-41,100),23,'Piping')
    wire(bag,[(-59,-31,10),(-54,1,15),(-28,19,17),(43,40,14),(55,36,15),(64,-8,8)],5,'Leather')
    for sign in (-1,1):
        d=27*sign;x=103*sign
        bag.band([(x,-24+d,78),(x,-73+d,92),(x,-123+d,87),(x,-150+d,72),(x,-194+d,65),(x,-243+d,51)],
            [25,26,27,25,23,22],7,'Belt')
        buckle(bag,(x,-137+d,84),36,39,'Brass')
        bag.band([(x,-151+d,83),(x,-186+d,77)],17,6,'Tape')
        seam(bag,(x-7,-45+d,97),(x-7,-115+d,96),11)
        wire(bag,[(x,-204+d,68),(sign*60,-214+d*.5,69),(0,-226,67)],2.2,'LeatherEdge')
    bag.band([(-157,-197,64),(-93,-178,75),(-2,-154,80),(85,-131,79)],10,6,'Belt')
    wire(bag,[(-151,-197,68),(-93,-178,80),(-2,-154,84),(85,-131,83)],1.8,'Brass')
    loop(bag,(-120,-204,81),(1,0,0),(0,1,0),9,19,2.8,'Brass',14)
    bag.band([(-122,-219,82),(-136,-270,76),(-135,-287,67)],12,4,'Binder')
    # Slim steel flask in leather cradle.
    bag.profile([(-212,17,22,0),(-200,29,30,0),(-183,32,33,0),(-84,32,33,0),(-66,27,25,0),(-61,17,17,0),(-44,17,17,0),(-40,19,19,0),(-31,19,19,0)],
       lambda k,j:['Oil','Leather','Steel','Steel','Steel','Ink','Belt','Fire'][k],16,.97,pos=(-159,0,24))
    bag.profile([(-214,21,27,0),(-206,32,34,0),(-153,37,37,0),(-144,37,37,0),(-136,37,37,0),(-112,35,35,0),(-101,35,35,0)],
       lambda k,j:'Tape' if k in (2,5) else 'Leather',16,.94,pos=(-159,0,24))
    bag.block((85,-172,74),(31,20,13),'Brass')
    # Paper delivery slip sealed inside a leather-edged slot.
    bag.band([(-65,-176,86),(-21,-166,89),(21,-155,88)],33,4,'Salt')
    bag.band([(-72,-184,88),(-27,-173,92),(22,-161,90)],26,5,'Leather')
    for j in range(3):
        wire(bag,[(-55+j*14,-166+j*3,90),(-45+j*14,-163+j*3,91)],.95,'Ink')
    seg(bag,(2,-166,97),6,4,1,'Brass',12,(0,0,1))
elif mechanic:
    # Padded X-harness and a rolled leather tool apron across the lumbar.
    for sg in [-1,1]:
        bag.band([(sg*121,90,-60),(sg*136,30,-38),(sg*100,5,-12),(0,-72,0),(-sg*97,-148,-19),(-sg*132,-231,-39)],
            [47,45,47,46,44,43],14,'Leather')
        wire(bag,[(sg*128,29,-24),(sg*100,8,-3),(0,-71,11),(-sg*81,-133,0)],2.2,'LeatherEdge')
    ellipse(bag,(0,-69,6),(48,48,13),'LeatherEdge')
    seg(bag,(0,-69,20),34,9,2.6,'Brass',24,(0,0,1))
    seg(bag,(0,-69,26),24,7,2,'Oil',16,(0,0,1))
    for t in range(8):
        a=t*tau/8
        wire(bag,[(13*sin(a),-69+13*cos(a),30),(23*sin(a),-69+23*cos(a),30)],2.1,'Brass')
    # Carved flat wrench silhouettes and spare sockets, not printed motifs.
    for n in range(5):
        x=-112+n*55; y=-113+41*cos(n*.85)
        wire(bag,[(x,-254,22),(x,-160,29),(x+6,y,34)],10,'Oil')
        loop(bag,(x+6,y,34),(1,0,0),(0,1,0),16,16,6,'Steel',14)
        wire(bag,[(x,-161,42),(x+4,y-18,44)],3.3,'Brass')
    bag.profile([(-304,134,26,1),(-293,163,39,9),(-271,183,48,10),(-222,187,51,12),(-202,184,49,13),(-171,181,43,17),
        (-168,182,44,18),(-159,183,45,17),(-147,177,41,18)],
        lambda k,j:'LeatherEdge' if k in(1,6) else ('Leather' if k<3 else 'Canvas'),28,.47,pack_fold)
    for n in range(5):
        x=-113+n*56
        bag.band([(x,-279,60),(x,-253,65),(x,-206,68),(x,-180,65)],52,8,'Leather')
        seam(bag,(x-22,-262,72),(x-22,-184,72),10)
        seg(bag,(x,-192,72),5,4,1,'Brass',8,(0,0,1))
    for sg in (-1,1):
        bag.band([(sg*145,-146,39),(sg*148,-191,67),(sg*146,-257,64),(sg*143,-296,27)],20,7,'Belt')
        buckle(bag,(sg*147,-224,70),32,43)
else:
    # Weatherproof high-altitude rucksack, snow roll, external coil of rope.
    bag.profile([(-300,96,29,-3),(-287,119,49,3),(-260,136,64,6),(-237,132,61,8),(-197,137,69,9),(-150,130,67,7),
     (-131,133,63,9),(-88,132,66,6),(-39,130,66,8),(0,139,69,9),(15,141,57,6),(49,119,42,6),(59,92,31,4)],
        lambda k,j:'Tape' if k in(3,8)else ('Outer' if k<3 or k>8 else 'Canvas'),28,.61,pack_fold)
    wire(bag,[(-156,42,52),(-143,42,52),(-103,42,52),(0,40,52),(106,42,52),(147,42,52),(156,42,52)],
        [34,45,46,43,46,45,34],'Welt',24)
    for sg in [-1,1]:
        for i in range(3):
            loop(bag,(sg*(72+i*9),42,52),(0,1,0),(0,0,1),45,46,5,'Belt' if i!=1 else 'Tape')
        loop(bag,(sg*157,42,52),(0,1,0),(0,0,1),20,21,4,'Shade')
        bag.band([(sg*101,25,85),(sg*106,-43,76),(sg*104,-169,78),(sg*93,-231,72)],
                  20,7,'Outer')
        buckle(bag,(sg*104,-111,79),31,42,'Steel')
    for i in range(5):
        loop(bag,(-13,-109,87+3*i),(1,.18,0),(.18,-1,0),54+i*7,83+i*6,5,'Fire' if i%2 else 'Tape',32,7)
    bag.band([(-38,-19,106),(-29,-49,114),(-17,-118,113),(-3,-195,112),(2,-224,97)],26,8,'Strap')
    buckle(bag,(-19,-124,123),38,46,'Steel')
    wire(bag,[(-99,-218,73),(0,-232,81),(100,-229,70)],5,'Piping')
if not school:
    # Woven tag, suspended from the right ladder lock.
    tail.wrap([[(-16+.016*t,-t,7),(16-.016*t,-t,7),(16-.016*t,-t,10),(-16+.016*t,-t,10)]
               for t in range(0,218 if ferry else 168,8)],4,'Fly',False)
    tail.block((0,-5,14),(40,20,9),'Oil')
    tail.block((0,-7,20),(22,6,4),'Steel')
# An unmasked face. The nasal bridge, eye sockets, cheek fat and mouth plane
# are part of the forehead-to-jaw shell; brows and lids hug that same surface.
head=pivot('Neck','Spine',(0,523,0))
jaw=[(24,13,19,-72),(29,27,35,-63),(35,38,46,-55),(43,49,57,-46),
    (53,58,69,-36),(66,63,75,-29),(78,64,80,-24),(93,69,84,-19),(106,73,88,-17),
    (115,76,91,-15),(124,77,92,-12),(135,77,93,-11),(149,78,95,-11),
    (158,79,97,-10),(179,79,96,-9),(194,76,92,-8),(208,71,83,-7),(221,62,75,-5),(232,46,54,-4),(240,24,32,-4),(243,7,11,-5)]
def radius(y):
    for a,b in zip(jaw,jaw[1:]):
        if a[0]<=y<=b[0]+1e-5:
            f=(y-a[0])/(b[0]-a[0]);rx,d,z=[q+(r-q)*f for q,r in zip(a[1:],b[1:])]
            if school:rx=rx*.95+4*exp(-((y-87)/36)**2)
            return rx,d,z
    return jaw[-1][1:]
def sculpt(x,y):
    a=abs(x)
    def oval(center,height,w,r):
        return exp(-((a-center)/w)**2-((y-height)/r)**2)
    eye=6.65*oval(32,132,21,13)+1.8*oval(17,131,7,13)
    brow=-4.5*oval(29,149,26,9) - 1.25*oval(8,142,9,13)
    cheek=-5.25*oval(41,111,24,17)-2.52*oval(47,94,21,23)+2.32*oval(37,78,14,15) + .97*oval(51,86,19,13) + .79*oval(24,73,5,5)
    nose=-14.5*oval(0,118,9,29)-14.15*oval(0,101,10,9)-9.63*oval(11,98,7,6)+2.13*oval(9,94,5,2.5)-2.6*oval(0,93,4,7)
    mouth=-3.1*oval(0,77,26,13)-2.1*oval(8,74,9,6)+1.5*oval(0,85,3,5)+1.7*oval(23,75,5,4)-1.22*oval(3,87,2.7,6)
    chin=-3.4*oval(0,45,25,12)+3.5*oval(0,58,19,7)
    return (eye+brow+cheek+mouth+chin+nose*(.89 if school else 1.))
def front(x,y):
    rx,d,z=radius(y)
    a=max(.01,1-(x/rx)**2)**.5
    return z-d*a+sculpt(x,y)*a
def shape(k,t,x,y,z):
    return (x,y,z+max(0,cos(t))*sculpt(x,y))
shell=[]
for i,(a,b) in enumerate(zip(jaw,jaw[1:])):
    steps=4 if 34<a[0]<165 else 2
    for j in range(steps):
        y=a[0]+(b[0]-a[0])*j/steps
        shell.append((y,*radius(y)))
shell.append(jaw[-1])
head.profile(shell,'Skin',104,1,shape)
def stroke(pts,r,mat,z=1.3,n=7):
    head.tube([(x,y,front(x,y)-z) for x,y in pts],r,mat,n)
for s in [-1,1]:
    # Dished ears and helix return.
    ellipse(head,(s*75,111,-8),(13,28,15),'Skin',14,10)
    ellipse(head,(s*85,112,-10),(4.3,18,11),'Flush',12,8)
    head.tube([(s*82,96,-8),(s*87,111,1),(s*87,128,0),(s*82,135,-8),(s*80,130,-17),(s*84,116,-18)],
        [2.7,3.3,3.9,3.6,3.7,2.6],'Skin',7)
    # V7. Keep a curved 24 mm globe *behind* the opening. Build the
    # visible corneal dome in fitted rows, never a stack of exposed beads.
    # Parametric values in millimetres, optical axes track the far horizon.
    inner = 14.6 if not school else 14.9
    width = 31.8 if not school else 31.5
    cx = inner + .497*width
    eyey = 130.82-(1.7 if school else 0)+.18*s
    def exam(k):
        a = max(0,1.-k*k)
        mid=eyey + 1.65*k + .36*sin(2.8*k)
        upper=mid+(5.04-.28*k)*a**.82
        lower=mid-(3.7+.35*k)*a**.8
        return cx+k*width*.5, lower, upper
    def ep(a,b,glaze=0.):
        k=(a-cx)/(width*.5)
        # The temporal corner recedes with the cheek. A shallow round
        # extension above the orbit is clipped to this real opening.
        boss=max(0.,1-k*k-((b-eyey)/9.9)**2)
        return (a*s,b,front(a*s,b)-.94-3.9*boss-glaze)
    rows=[]
    for i in range(27):
        t=-.9997+1.9994*i/26
        a,l,h=exam(t)
        rows.append([ep(a,l+q*(h-l),d) for q,d in [(0,0),(.19,0),(.46,0),(.75,0),(1.,0),(.8,-3),(.2,-3)]])
    head.wrap(rows,7,lambda i,j:'EyePink' if i<2 else 'Eye')
    # Light catches outside the iris at an oblique angle, under the
    # upper lid. The radial collarette is clipped into a shallow convex iris.
    def iris_point(i,r,glaze):
        t = tau*i/32
        x = cx-.7+r*cos(t)
        a,lo,hi = exam((x-cx)/(.5*width))
        z = max(lo+.22,min(hi-.36,eyey+.29+r*sin(t)))
        return ep(x,z,glaze)
    rows=[[iris_point(i,r,g) for i in range(32)] for r,g in [(5.95,.24),(5.38,.42),(4.02,.66),(3.68,.82),(2.68,.91),(.75,1.04)]]
    head.wrap(rows,32,lambda k,j: 'Limbus' if k==0 else 'Pupil' if k>=3 else 'IrisWick' if (j*7+k)%5<2 else 'Iris')
    a1,b1,c1=ep(cx-1.8*s,eyey+2.75,1.26)
    ellipse(head,(a1,b1,c1),(1.12,.86,.32),'EyeLight',10,4)
    a1,b1,c1=ep(cx+2.67*s,eyey-1.85,1.)
    ellipse(head,(a1,b1,c1),(.46,.35,.28),'EyeLight',8,3)
    for top in [True,False]:
        # Fleshy lid margins and the tarsal plate fold. Keep the upper
        # waterline on the blinking region, while the lid is attached.
        rows=[]; edge=[]; gloss=[]; weights=[]
        for i in range(23):
            k=-.999+1.998*i/22
            x,l,h=exam(k)
            z = h if top else l
            r=(1-k*k)**.62
            d = 1 if top else -1
            px,py,pz=ep(x,z,.3)
            edge.append(ep(x,z,(.5 if top else .37)*r+.32))
            gloss.append(ep(x,z+.38*d*r,.47))
            weights.append((.26+(1.03 if top else .28)*r))
            rows.append([(px,py,pz), (px,py+d*1.56*r,pz+.21), (px,py+d*3.9*r,front(px,py+d*3.9*r)-.74),
                         (px,py+d*6.2*r,front(px,py+d*6.2*r)+.46),(px,py,pz+1.15)])
        head.wrap(rows,5,lambda k,j:'Flush' if j==0 else 'Skin')
        head.tube(edge,weights,'EyeLine' if top else 'Suntan',7)
        if not top:head.tube(gloss,[.11+.36*sin(pi*i/22) for i in range(23)],'SkinLight',5)
    stroke([(s*17,139.7),(s*24,141.0),(s*32,141.9),(s*39,141.5),(s*46,138),(s*48,137)],
           [.18,.48,.57,.56,.42,.13],'LidShadow',1.35)
    stroke([(s*19,123.9),(s*26,121.5),(s*34,120.5),(s*41,121.8),(s*46,124.1)],
           [.14,.31,.42,.29,.15],'LidShadow',.57)
    # Small tapered broken strokes over a single continuous brow edge.
    stroke([(s*12,145.2),(s*18,146.6),(s*29,149.0),(s*39.1,150),(s*50,147.3),(s*54,146)],
           [.98,2.31,2.87,2.57,1.38,.33],'Hair',1.3)
    for j in range(14):
        x=12.7+2.6*j
        h=144.5+4.2*sin(pi*(j+.1)/17)
        stroke([(s*x,h),(s*(x+1.18+j*.10), h+3.1-.07*j),(s*(x+3.4+j*.21),h+4.36-.15*j)],
               [.24,.52,.09],'Sideburn' if j%3 else 'Lock',2.69,4)
    if s==1 and not school:stroke([(s*45,152),(s*42,146)],[.86,.48],'Skin',4.25)
    # Nasal ala and soft reflected edge, not paired disks on the nose.
    stroke([(s*4.6,94),(s*7.1,94.3),(s*9.5,94.7),(s*12,94.5),(s*13.2,94.8)],
           [.34,1.05,1.24,.81,.23],'Nostril',.95)
    stroke([(s*13.8,101),(s*16.,98.2),(s*15.3,94.7),(s*11.8,92.8)],
           [.27,.49,.52,.22],'LidShadow',.81,5)
    stroke([(s*2.7,90),(s*3.2,86),(s*5.5,80.2)],[.12,.44,.25],'SkinLight',.62,5)
    # Narrow helix recess and inner fold.
    wire(head,[(s*85.,108,-10),(s*86.7,117,-7),(s*86.3,122,-11),(s*84,126,-14)],
         [1.92,1.45,1.94,.63],'SkinLight',7)
# A continuous, slightly asymmetric vermilion bow and lower lip. Each
# tapered sheet folds behind the skin shell so there are no open seams.
def parted(x):return 72.65+1.64*(abs(x)/22.)**2+.48*x/23-.6*exp(-((abs(x)-10)/7)**2)
for top in [True,False]:
    rows=[]
    for j in range(29):
        u=j/14.-1.;x=22.85*u
        b=parted(x)
        p=(1.-u*u)**.69+.012
        h=(3.35+2.24*exp(-((abs(x)-5.9)/4.8)**2)) if top else -5.6
        rows.append([(x,b+q*h*p,front(x,b+q*h*p)-a*p-.24) for q,a in [(0,2.6),(.31,3.2),(.63,2.62),(1.,.34),(.85,-1.6),(.23,-1.6)]])
    head.wrap(rows,6,lambda k,j:'UpperLip' if top else 'LowerLip' if j<2 else 'LipWash')
stroke([(x,parted(x)) for x in range(-22,23,2)], [.32+.34*sin(pi*j/22)for j in range(23)],'Lash',2.98)
if not school:
    # Sun-exposed cheek and a faint notch below the right eye.
    for i,(x,y) in enumerate([(42,105),(39,107),(49,110),(46,106),(-42,108),(-38,104),(-41,110),(-49,109)]):
        ellipse(head,(x,y,front(x,y)-.56),(.53+.11*(i%3),.52,.47),'SunDot',6,3)


# Haircut: overlapping swept locks with taper and local highlight ridges.
def hairline(t):return 117+62*cos(t)+7*sin(3*t+.5)+9*max(0,cos(t))**2
def scalp(t,u,th=0):
    angle=1.47*u
    low=hairline(t)
    y=low+(250-low)*sin(angle)
    k=cos(angle)**.67
    if low<135:
        f=max(0,min(1,(y-65)/85))
        k=max(k,1-min(1,max(0,(y-154)/112))**1.8)
        k*=.84+.16*f
    if mechanic and y>125:
        k*=1.-.14*min(1,(y-125)/34)
        th*=max(0.,(185-y)/60.)
    return Vector((sin(t)*(86*k+th),y,-cos(t)*(103*k+th)-8+13*u))
head.wrap([[scalp(tau*i/48,j/13)for i in range(48)]for j in range(14)],48,'Sideburn')
def hermite(p):
    # Catmull interpolation smooths the sweep without rounding the lock tips.
    out=[]
    for i in range(len(p)-1):
        a,b,c,d=p[max(0,i-1)],p[i],p[i+1],p[min(len(p)-1,i+2)]
        out.extend([b,(b+c)*.5625-(a+d)*.0625])
    return out+[p[-1]]
def lock(points,widths,mat,normal,shine=False):
    points=hermite([Vector(pt)for pt in points])
    widths=hermite(widths)
    rings=[]
    for i,pt in enumerate(points):
        direction=axis(points[max(i-1,0)],points[min(i+1,len(points)-1)])
        lateral=direction.cross(Vector(normal)).normalized()
        if lateral.length<.01:lateral=Vector((1,0,0))
        up=lateral.cross(direction).normalized()
        p=Vector(pt);w=widths[i]
        rings.append([p+lateral*(u*w)+up*(v*w) for u,v in [(-1,0),(-.57,.49),(-.08,.63),(.41,.54),(1,0),(.5,-.41),(-.4,-.4)]])
    head.wrap(rings,7,mat)
    if shine:
        wire(head,[row[2] for row in rings[1:]], [min(1,w*.085)for w in widths[1:]],'Tip',4)
# Short nape tapers into collar, flyaways break the silhouette.
for j in range(26):
    t=tau*(j+.3*rnd.random())/26
    if cos(t)>.6:continue
    path=[scalp(t+.37*(1-u),.72*(1-u),2+5*sin(pi*u)) for u in (0,.25,.54,.77,1)]
    path.append(path[-1]+Vector((8*sin(t)-9,-rnd.uniform(4,17),-8*cos(t))))
    if mechanic:
        path=[Vector((p.x*.87,p.y,p.z*.85)) if p.y>118 else p for p in path]
    lock(path,[5,11,15,13,8,.7],rnd.choice(['Hair','Hair','Lock']),(sin(t),.23,-cos(t)),j%4==2)
for s in (-1,1):
    for i in range(3):
        lock([(s*47,211,-45),(s*70,185,-48+i*10),(s*(76+i),163,-56+i*13),
            (s*(70+i*3),139+i*6,-53+i*10),(s*(68+i*6),105+i*6,-42+i*8)],
            [7,13,11,9,.7],'Hair' if i==0 else 'Lock',(s,0,-.4))
if not mechanic:
    # Crown bends in the wind, with a shorter straight part in the memory.
    for layer in range(3):
        for i in range(11):
            dx=(i-5)/5.;tilt=1-abs(dx)
            p=dx*72;front_z=-115+42*(dx*dx)
            w=rnd.uniform(10,18)
            h=146+28*tilt+10*sin(i*1.7)+rnd.uniform(-14,10)
            if school:h-=9
            if layer==0:
                pts=[(-35+p*.41,232,23),(-34+p*.74,247-21*dx*dx,-42),(-17+p*.81,227-24*dx*dx,-85+26*dx*dx),
                 (p-4,207-13*dx*dx,front_z+8),(p+9,180+tilt*16,front_z-2),(p+9*sin(i+2)+18*tilt,h,front_z-4)]
                if abs(dx)<.33 and not school:pts[-1]=(p+22,h+5,front_z+1)
            elif layer==1:
                pts=[(p*.33-33,225,28),(p*.49-42,250-30*dx*dx,3),(p*.63-26,262-38*dx*dx,-41),
                 (p*.78-4,249-37*dx*dx,-73+22*dx*dx),(p*.89+20,217-30*dx*dx,front_z+11),
                 (p+25+2*dx,h+15,front_z-2+17*dx)]
            else:
                pts=[(p*.39-31,233,-45),(p*.72-15,250-21*dx*dx,-19),(p*.83-12,262-24*dx*dx,12),
                     (p*.86+5,242-33*dx*dx,48),(p+11,213-29*dx*dx,78-35*dx*dx),(p+17,169+rnd.uniform(-12,18),98-39*dx*dx)]
            if climber and layer>0:continue
            lift=rnd.uniform(-10,7)
            pts=[(x,y+lift*abs(sin(.71*j)),z) for j,(x,y,z) in enumerate(pts)]
            if school:
                pts=[(x*.95,221+(y-221)*.89,z*.975)for x,y,z in pts]
            lock(pts,[4,w*.82,w,w*.84,w*.57,.55],rnd.choice(['Hair','Lock','Hair','Lock','Tip']),
                 (0,.47,1 if layer==2 else -1),i%3==1)
    if not climber:
        for i in range(6):
            lock([(-51+6*i,230,9),(-39+7*i,259,-14),(-22+9*i,271,-31),(12+9*i,268-5*i,-43)],
                [1,6,5,.4],'Lock',(0,.7,-1))
        # A few fine sweeps over the broad locks.
        for i in range(6):
            x=-49+12*i
            lock([(x*.68-18,222,-39),(x*.77-14,238,-68),(x-2,213-4*i,-106+abs(x)*.4),
                  (x+15,193-i*3,-122+abs(x)*.22),(x+26,158+7*sin(i),-117+abs(x)*.16)],
                 [1.,7.,7.5,4.,.18],'Lock' if i%3 else 'Hair',(0,.3,-1),True)
# Secondary curls follow the crown, flat at the nape. Root-to-tip geometry
# changes the silhouette in the usual rear chase camera, not only in a portrait.
if not mechanic and not climber:
    for i in range(23):
        t=1.20+3.85*i/22+.074*sin(i*1.7)
        hp=5.0*sin(2.7*i)+3.5
        height=.83-.12*cos(i*2.41)
        path=[]
        for j in range(6):
            u=j/5
            w=.05+.13*sin(i*.78)-.075*cos(j*.84)
            r=1.+14*sin(pi*u*.84)**.71+hp*u*u
            a=t+w+.24*(1-u)
            loc=scalp(a,height*(1.-u)+.035,r*(.84 if school else 1))
            loc.x-=6.2*sin(pi*u)
            path.append(loc)
        path.append(path[-1]+Vector((5*sin(t)-6,-7-9*cos(i)**2,-4*cos(t))))
        scale=.97+.24*sin(i*1.81)
        lock(path,[scale*w for w in [2.4,6.1,10.7,9.2,8.5,4.1,.24]],
             ['Hair','Swept','Lock','Lock'][i%4],(sin(t),.12,-cos(t)),i%5==2)
        if i%3==0:
            hair=[p+Vector((sin(t)*2-2.1,.9,2.5-3.1*cos(t)))for p in path[2:]]
            hair[-1]=hair[-1]+Vector((-3.4,7,10.5))
            wire(head,hermite(hair),[.22,.77,1.24,1.75,1.84,1.42,.9,.54,.16],'Tip',5)
elif mechanic:
    # Beanie turned edge with a copper tag. Sunk into the ribbed welting.
    head.band([(-29,140,107),(-28,156,110),(-30,168,108),(-30,177,106)],27,5,'Leather')
    seam(head,(-40,146,110),(-39,172,110),5,'Thread',.72)
    wire(head,[(-33,165,115),(-27,156,115),(-22,166,115)],1.4,'RingBrass',6)

if not school:
    # Headset on the left, small comm bead on the right.
    seg(head,(-91,119,-11),24,12,3,'Oil',22)
    seg(head,(-99,119,-11),17,8,2,'Brass',18)
    seg(head,(-104,119,-11),11,4,1.3,'Ink',16)
    wire(head,[(-106,112,-11),(-106,125,-11)],1.8,'Filament')
    wire(head,[(-95,99,-12),(-91,90,-39),(-72,83,-76),(-51,78,-101),(-42,78,-110)],2.45,'Oil',8)
    wire(head,[(-51,78,-101),(-42,78,-110)],5.1,'Ink',9)
    seg(head,(88,109,-11),9,8,1.4,'Brass')
if mechanic:
    def hood(k,t,x,y,z):
        return x-11*max(0,(y-200)/70),y+14*cos(t)+2*cos(23*t),z+20*max(0,(y-200)/70)
    head.profile([(139,83,99,-9),(147,93,108,-8),(169,95,112,-8),(185,96,112,-8),(203,94,109,-6),(224,86,99,-3),
        (243,71,79,0),(258,50,62,2),(264,31,39,3),(268,13,21,7),(266,6,7,8)],'Headband',48,.96,hood)
    head.profile([(135,90,110,-6),(138,97,114,-6),(143,99,115,-6),(169,100,116,-6),(178,98,114,-5),(181,93,110,-4)],
         lambda k,j:'Shade' if k in(0,4) else 'Headband',48,.96,hood)
    for i in range(52):
        t=tau*i/52
        wire(head,[(99*sin(t),140+14*cos(t),-115*cos(t)-6),(101*sin(t),161+14*cos(t),-117*cos(t)-6),
                   (99*sin(t),176+14*cos(t),-114*cos(t)-5)],1.25,'Shade',4)
    # Industrial goggles raised above the brow.
    for s in [-1,1]:
        seg(head,(s*37,192,-122),34,19,4,'Leather',24,(s*.25,.21,-1))
        seg(head,(s*40,195,-131),31,9,2,'Brass',24,(s*.25,.21,-1))
        seg(head,(s*42,196,-135),26,6,2,'Aurora',24,(s*.25,.21,-1))
        head.band([(s*64,188,-108),(s*91,174,-70),(s*103,166,-20),(s*101,160,27),(s*72,153,81),(s*30,152,112),(0,152,115)],20,8,'Belt',(s,.1,0))
    wire(head,[(-15,185,-127),(0,190,-128),(15,185,-127)],7,'Oil')
    buckle(head,(0,152,120),37,24)
if climber:
    # Weather hood is open around the face: a 3D annulus of rings rolled
    # inside on itself. The pile trim has its own rounded cross section.
    hoodrows=[]
    for z,rx,ry,y in [(-104,82,109,126),(-125,89,113,126),(-131,101,121,126),(-114,114,134,128),
            (-95,124,149,129),(-73,126,149,130),(-49,124,147,132),(-18,126,150,130),(21,122,147,128),
            (38,121,142,126),(69,114,140,122),(91,104,122,122),(108,87,105,125),(129,68,83,128),(138,38,54,133),(141,19,28,134)]:
        hoodrows.append([(rx*sin(t)+1.3*sin(6*t),y+ry*cos(t)+2.8*sin(4*t+.02*z),
                      z-8*cos(t)+2.8*sin(5*t+.13*z))for t in [i*tau/40 for i in range(40)]])
    head.wrap(hoodrows,40,lambda k,j: 'Outer' if k<2 else ('Shade' if k in (3,8) or j in(8,31) else 'Bright'),True,False)
    for j in range(43):
        t=j*tau/43;rx=rnd.uniform(12,18)
        ellipse(head,(102*sin(t),128+128*cos(t),-123-10*cos(t)),(rx,rx*1.14,rx*1.09),'Fleece' if j%6 else 'Salt',8,4)
    for j in (9,31):
        wire(head,[row[j] for row in hoodrows[2:]],3,'Tape')
    wire(head,[row[0] for row in hoodrows[4:]],3,'Shade')
    head.band([(-73,109,125),(-45,109,140),(0,109,146),(45,109,140),(73,109,125)],16,6,'Tape')
    buckle(head,(0,109,152),26,24,'Steel')
# Reduce face-to-collar gap; the head remains pivoted at the cervical joint.
for v in head.verts:
    v.z-=.009 if not school else .013
for s,side in [(-1,'Left'),(1,'Right')]:
    leg=pivot(side+'Hip','Pelvis',(s*94,-18,0))
    leg.profile([(-466,55,60,-3),(-450,69,76,0),(-428,74,80,1),(-412,69,76,-2),(-389,77,86,-6),
        (-374,74,79,-5),(-354,82,92,-3),(-338,78,85,0),(-322,82,92,-1),(-306,81,87,-1),(-270,86,94,-1),(-242,88,96,-2),
        (-198,91,102,-2),(-174,96,108,2),(-157,96,103,5),(-132,103,111,5),(-118,102,108,8),(-106,108,115,7),(-79,103,108,6),(-60,109,112,7),(-25,104,104,10),(13,89,91,7),(24,73,80,6)],
        lambda k,j:'Seal' if k<3 or j in (5,6,17,18) else 'Trousers',24,.89,fold(s,.7+.85*s,1.13))
    if not school:
        # Knee gusset, edge-sealed front, prominent but low-profile cargo pocket.
        leg.profile([(-312,11,40,5),(-292,17,65,6),(-261,21,68,8),(-200,25,73,10),(-151,25,72,12),(-136,20,62,10)],
            lambda k,j:'Outer' if s==-1 else 'Seal',12,.43,pos=(s*92,0,-1))
        leg.profile([(-187,24,61,7),(-177,29,74,10),(-147,28,74,11),(-133,22,64,13)],
            lambda k,j:'Ink' if k==0 else 'Canvas',12,.53,pos=(s*95,0,0))
        leg.band([(s*123,-155,-37),(s*126,-161,13),(s*122,-168,63)],7,4,'Ink',(s,0,.0))
        leg.tube([(s*127,-162,31),(s*128,-179,42),(s*127,-198,45)],3.8,'Sun',5)
        leg.band([(s*108,-214,75),(s*111,-243,65),(s*110,-278,51)],11,5,'Ink',(s,.0,.8))
        leg.band([(s*115,-223,75),(s*115,-232,69)],17,4,'Mica',(s,0,.8))
        leg.band([(s*115,-191,75),(s*119,-200,70)],15,4,'Flare',(s,0,.8))
        leg.band([(s*68,-320,61),(s*62,-363,62),(s*53,-402,61)],8,4,'Ink',(s,0,.8))
        if s>0:
            leg.profile([(-343,86,91,-2),(-324,89,97,1)],'Strap',16,.88)
            leg.band([(s*50,-334,83),(s*76,-334,57)],11,6,'Sun',(s,0,1))
    else:
        for d in (-1,1):
            wire(leg,[(s*x,y,z+8*d)for x,y,z in [(89,-40,5),(107,-112,0),(103,-171,8),(96,-237,2),(91,-264,3),(83,-329,0),(75,-398,2),(70,-446,-1)]],4.1,'Piping')
    if mechanic:
        leg.profile([(-403,73,76,-3),(-392,81,87,-1),(-362,84,93,-1),(-357,82,95,-1)],'Leather',20,.9)
        for k in range(3):
            seg(leg,(s*84,-379,-23+23*k),5,7,1,'Brass')
    if climber:
        leg.band([(s*87,-127,86),(s*119,-155,70),(s*115,-240,64),(s*104,-308,50)],24,7,'Tape',(s,0,.5))
        loop(leg,(s*105,-272,62),(1,0,-.6),(0,1,0),13,28,3.4,'Steel',16)
    # Shaped rear pocket welt and embroidery.
    if not school:
        leg.profile([(-177,22,6,0),(-163,43,9,0),(-129,47,10,2),(-107,45,11,3),(-103,44,10,3),(-99,43,7,2)],
                    lambda k,j:'Belt' if k==3 else 'Gusset',14,.58,
                    lambda k,t,x,y,z:(x,y+.12*x,z-12*(x/48)**2),pos=(s*7,0,111))
        wire(leg,[(-28,-115,122),(1,-122,125),(33,-111,124)],1.65,'LeatherEdge')
        seg(leg,(s*7,-109,126),4.5,5,1,'Brass',10,(0,0,1))
    if not school:
        seam(leg,(-26,-113,121),(31,-105,123),8,'Edge',.81)
    shin=pivot(side+'Knee',side+'Hip',(0,-443,0))
    shin.profile([(-414,48,52,6),(-395,53,55,6),(-382,52,58,5),(-371,51,55,4),(-351,59,64,5),
        (-341,62,66,7),(-323,60,64,9),(-305,60,70,12),(-286,56,64,15),(-274,59,70,14),(-264,60,72,14),(-210,66,80,17),
        (-164,74,90,20),(-116,75,86,15),(-87,71,74,5),(-61,69,75,-4),(-34,74,80,-7),
        (-2,75,77,-13),(25,68,68,-13),(53,48,48,-13),(69,26,28,-9)],
        lambda k,j: 'Hem' if k<2 else ('Mica' if k==2 else ('Sun' if k==4 and s>0 else ('Reef' if k==4 else ('Rib' if k<14 else 'Rib' if school else 'Gusset')))),
        24,.90,fold(s,.9-s*.4,.91))
    if not school:
        shin.band([(s*56,-21,-63),(s*58,-42,-68),(s*48,-63,-64),(s*12,-88,-69)],8,6,'Ink',(s*.4,0,-1))
        shin.band([(s*61,-95,-45),(s*34,-130,-64),(s*14,-148,-74)],10,4,'Reef',(s*.6,0,-1))
        shin.band([(s*58,-79,48),(s*69,-132,48),(s*64,-199,50),(s*55,-257,41),(s*41,-323,52)],
                [9,13,14,13,8],6,'Strap',(s,0,.7))
        shin.band([(s*60,-197,64),(s*50,-229,69),(s*40,-274,78)],12,5,'Mica',(s*.3,0,1))
        shin.band([(s*45,-262,76),(s*41,-273,76)],13,7,'Sun')
        shin.band([(s*63,-25,-58),(s*57,-45,-71),(s*12,-57,-84)],8,6,'Geo',(s*.4,0,-1))
        shin.band([(s*68,-52,28),(s*66,-79,27)],9,4,'Foam',(s,0,.6))
    else:
        for d in (-1,1):
            wire(shin,[(s*x,y,z+8*d)for x,y,z in [(70,-14,-7),(74,-83,4),(75,-128,11),(69,-196,19),(64,-265,11),(62,-303,15),(60,-333,9),(56,-397,9)]],4.1,'Piping')
    if mechanic:
        shin.profile([(-95,31,29,-51),(-78,58,34,-52),(-38,67,36,-61),(10,64,43,-56),(44,45,28,-46)],
                     lambda k,j:'Leather' if k==0 else 'LeatherEdge',18,.68)
        for j in range(3):
            wire(shin,[(-34,-16-17*j,-96),(0,-20-17*j,-101),(34,-16-17*j,-96)],3,'Leather')
    if climber:
        shin.profile([(-390,53,59,5),(-369,57,65,6),(-344,64,69,6),(-306,67,75,9),(-278,65,74,14),(-258,70,79,13),
                     (-234,71,84,17),(-222,73,82,18)],lambda k,j:'Bright' if k<5 else 'Tape',20,.9,fold(s))
        wire(shin,[(s*54,-241,73),(s*60,-330,60),(s*44,-372,58)],4.5,'Leather')
    boot=pivot(side+'Ankle',side+'Knee',(0,-412,0))
    # An asymmetric curved last. The metatarsals flare towards the big toe;
    # toe rocker and a recessed midfoot prevent a rectangular shoe silhouette.
    def sole(k,t,x,y,z):
        toe=max(0,min(1.,(-z-150)/58))
        arch=max(0,1-abs(z+35)/60)
        x=x*(1-.22*arch-.12*max(0,(z-30)/60))
        return x-4*s*toe,y+11*toe*toe+6*arch,z
    boot.profile([(-76,57,137,-59),(-72,66,149,-61),(-62,69,150,-61),(-56,68,150,-61),(-39,68,147,-59),
        (-33,65,145,-56),(-19,64,140,-55),(-8,63,133,-51),(2,60,114,-36),(24,56,78,-11),
        (50,55,65,3),(63,53,55,6),(67,44,46,7)],
        lambda k,j:['Rubber','Rubber','EVA','EVA','Carbon','Reef','Inlay','Inlay','Bright','Boot','Hem','Ink'][k],28,.66,sole)
    for q in (-1,1):
        for k,z in enumerate([61,31,-69,-99,-130,-159,-183]):
            boot.block((q*(25 if k==6 else 30),-77 if k<6 else -72,z),(43 if k==6 else 49,8,19),
                    'Lug' if k in (0,1,2,3) else 'Rubber',(0,.23*q,0))
        boot.band([(q*42,-20,57),(q*56,-10,20),(q*58,21,-13),(q*55,24,-42)],13,7,'Salt',(q,0,0))
        boot.band([(q*58,-25,-66),(q*58,-2,-75),(q*47,4,-98)],10,5,'Sun',(q,0,-.32))
        boot.band([(q*64,-27,-102),(q*64,-18,-124),(q*55,-15,-169)],12,6,'Ink',(q,0,-.17))
    boot.panel([(-45,2,75),(-27,-24,88),(24,-24,88),(45,2,75),(23,36,65),(-24,36,65)],(0,.2,1),'Ink')
    boot.band([(0,-18,90),(0,13,83),(0,47,72),(0,76,63),(0,65,51)],21,8,'Sun')
    boot.band([(-37,-18,87),(0,-20,95),(37,-18,87)],10,4,'Mica')
    boot.band([(0,-10,-136),(0,12,-106),(0,42,-72),(0,61,-56)],46,5,'Reef',(0,1,-.65))
    for j in range(4):
        z=-128+16*j; y=2+13*j
        for q in (-1,1):
            boot.tube([(q*33,y-4,z),(-q*29,y+4,z+12)],2.8,'Foam',5)
    if climber or mechanic:
        boot.profile([(36,60,70,3),(48,62,73,6),(79,59,69,10),(90,59,70,10),(96,58,67,10)],
            lambda k,j:'Leather' if k<2 else 'LeatherEdge',20,.77)
        for j in range(2):
            wire(boot,[(-34,44+j*17,-58),(0,52+j*17,-69),(34,44+j*17,-58)],3.4,'Lace')
    arm=pivot(side+'Shoulder','Spine',(s*205,371,1))
    def sleeve(k,t,x,y,z):
        q=cos(t)
        a=sin(4*t-.056*y+.61*s)
        f=.94 if not climber else .99
        squeeze=exp(-((y+119.)/78.)**2)
        dart=1.84*sin(.065*y+3.5*t-.3*s)+1.58*cos(.106*y+2*t-.6*s)
        rake=(10.41*sin(t)*s+16.3*cos(t)+4.3*sin(2*t+.1))*exp(-((y+168.)/64.)**2)
        return x*f+s*3-2*s*k/8+(3.4*a+dart*squeeze)*sin(t),y+rake+cos(t)*6+sin(t)*2.5*s+4.1*sin(3*t+k*.43),z*f-(3.6*a+dart*squeeze)*q
    arm.profile([(-299,54,56,2),(-281,62,68,3),(-262,58,64,3),(-247,67,71,0),(-231,62,65,1),
        (-207,70,74,1),(-194,66,72,0),(-184,73,80,0),(-170,72,77,1),(-155,74,79,2),(-146,74,80,2),(-120,80,83,0),
        (-109,78,82,1),(-98,81,88,1),(-87,76,82,2),(-73,83,85,2),(-58,81,85,2),
        (-49,83,85,1),(-38,85,89,0),(-22,86,89,0),(-8,84,86,3),(16,73,78,3),(35,61,59,2),
        (46,47,48,2),(52,38,33,2),(56,18,20,3)],
        lambda k,j:'Shade' if k==1 and mechanic else 'Cuff' if k<2 else ('Reef' if k<8 else ('Piping' if k==8 else (('Shade' if (j in (12,13) and 10<=k<=19 and not school) else 'Bright') if k>8 else 'Gusset'))),
        26,.89,sleeve)
    if school:
        for d in (-1,1):
            wire(arm,[(s*x,y,z+8*d)for x,y,z in [(7,63,0),(49,47,0),(74,25,1),(89,-12,3),(88,-51,4),(83,-101,6),(79,-166,5),(69,-216,5),(63,-281,3)]],4.4,'Reef')
    else:
        # Seam runs over shoulder and under the sleeve, not a flat decal.
        wire(arm,[(s*58,-12,73),(s*48,6,79),(s*32,27,71),(s*24,36,63)],3.6,'Shade')
        arm.band([(s*62,-180,43),(s*61,-200,40),(s*49,-247,45)],11,5,'Gusset',(s,0,.56))
        wire(arm,[(s*29,-150,72),(s*47,-158,56),(s*58,-175,35),(s*69,-189,2)],2.2,'Shade')
        wire(arm,[(s*20,50,44),(s*56,25,51),(s*78,0,24),(s*80,-29,20)],1.9,'Shade')
        seam(arm,(s*79,-15,27),(s*82,-44,27),5,'Leather',.78)
        arm.band([(s*62,-180,43),(s*63,-193,42)],11,7,'Sun',(s,0,.56))
        arm.profile([(-124,17,34,0),(-113,21,41,0),(-67,22,45,0),(-47,19,40,0),(-41,15,38,0)],
                    lambda k,j:'Leather' if mechanic else 'Outer',18,.58,pos=(s*65,0,3))
        arm.band([(s*86,-70,31),(s*89,-96,0),(s*87,-70,-27)],8,3,'Piping',(s,0,0))
        arm.band([(s*88,-87,22),(s*89,-109,0),(s*89,-87,-19)],5,3,'Binder',(s,0,0))
        if mechanic:
            arm.profile([(-270,66,71,2),(-260,78,82,1),(-245,79,85,0),(-230,76,79,0),(-212,78,82,1),(-198,72,74,0)],
                        lambda k,j:'Shade' if k in(0,2) else 'Bright',24,.95,fold(s))
    fore=pivot(side+'Elbow',side+'Shoulder',(0,-282,3))
    fore.profile([(-247,39,41,4),(-234,43,47,4),(-223,49,53,1),(-216,51,54,0),(-203,53,57,0),
        (-191,51,54,-2),(-182,57,62,-2),(-165,51,55,-1),(-151,56,61,-2),(-137,53,56,-1),(-121,59,66,-1),(-94,60,69,0),
        (-72,60,66,0),(-57,57,64,3),(-34,67,70,6),(1,65,71,9),(26,56,59,12),(49,38,42,12),(59,21,22,8)],
        lambda k,j:'Gusset' if k<2 else ('Piping' if k==2 else ('Skin' if mechanic else ('Reef' if school else 'Sleeve'))),
        24,.92,fold(s,-.4*s,.24 if mechanic else .98))
    if school:
        for d in (-1,1):
            wire(fore,[(s*x,y,z+8*d)for x,y,z in [(65,-8,10),(67,-40,9),(64,-96,2),(59,-128,0),(56,-169,0),(51,-204,1)]],4.1,'Bright')
    elif s>0:
        fore.band([(s*48,-194,34),(s*56,-157,37),(s*60,-104,38)],10,5,'Shade',(s,0,.3))
        fore.band([(s*54,-160,44),(s*58,-125,43)],4,5,'Mica',(s*.8,0,.5))
        if not mechanic:wire(fore,[(s*53,-49,51),(s*28,-47,72),(0,-43,78),(-s*22,-40,75),(-s*42,-44,63)],3.5,'Gusset')
        fore.profile([(-224,50,53,0),(-215,53,59,0),(-209,54,59,0),(-192,56,60,0)],'Belt',18,.92)
        for k in range(3):
            wire(fore,[(s*54,-211+k*5,-24),(s*57,-211+k*5,5),(s*50,-211+k*5,35)],2.5,'Fire')
    else:
        # Lin Ran's shock-absorbing gauntlet, turned cylinders, clockwork
        # escutcheon, oil-darkened leather, cable and paired coil springs.
        fore.profile([(-233,46,49,1),(-222,53,59,0),(-213,54,60,1),(-183,60,63,1),(-148,62,69,0),(-107,66,72,-1),
            (-85,66,73,0),(-71,62,70,2)],lambda k,j:'LeatherEdge' if k in(0,6) else 'Leather',28,.86)
        for k in range(3):
            y=-209+k*58
            w=56+k*5;d=62+6*k
            fore.profile([(y-13,w-2,d-1,0),(y-11,w+3,d+2,0),(y,w+5,d+4,0),(y+11,w+4,d+2,0),(y+14,w+1,d-1,0)],
                lambda k,j:'Brass' if k in(0,3) else 'Oil',26,.9)
            for z in [-1,1]:
                seg(fore,(0,y,z*(d+5)),8,6,1,'Brass',10,(0,0,1))
        for z in [-1,1]:
            fore.tube([(-31,-220,48*z),(-51,-200,49*z),(-56,-165,52*z),(-65,-94,53*z),(-50,-71,46*z)],[9,11,12,11,9],'Oil',10)
            fore.tube([(-47,-211,50*z),(-56,-190,50*z),(-64,-121,53*z),(-67,-96,53*z)],[7.5,8.2,8.2,8.5],'Steel',12)
            fore.tube([(-54-t*12+11*sin(t*10*tau),-198+t*94,52*z+11*cos(t*10*tau))for t in [i/108 for i in range(109)]],2.4,'Brass',6)
            for dy in [-209,-97]:
                seg(fore,(-60+(dy+97)*.07,dy,z*52),15,16,3,'Brass',12,(0,1,0))
        for x,r,w,dial_surface in [(-63,49,24,'Oil'),(-78,46,13,'Brass'),(-86,40,9,'Ink'),(-91,36,5,'Steel'),(-96,30,7,'Oil'),(-100,21,6,'Brass'),(-105,13,7,'Ink'),(-109,8,5,'Filament')]:
            seg(fore,(x,-145,0),r,w,min(2.5,r*.2),dial_surface,32)
        for j in range(12):
            a=j*tau/12
            wire(fore,[(-101,-145+24*sin(a),24*cos(a)),(-101,-145+34*sin(a),34*cos(a))],1.9,'Filament' if j%3==0 else 'Brass')
            if j%3==1:seg(fore,(-86,-145+42*sin(a),42*cos(a)),4,5,1,'Steel',8)
        wire(fore,[(-46,-83,-29),(-33,-60,-57),(-11,-74,-71),(9,-125,-76),(17,-188,-65),(42,-214,-47)],4.2,'Fire')
        wire(fore,[(-59,-180,18),(-47,-190,52),(-27,-204,64),(-7,-215,61)],4.1,'Filament')
    hand=pivot(side+'Wrist',side+'Elbow',(0,-241,0))
    hand.profile([(-91,27,36,-2),(-79,33,46,-1),(-62,35,46,-1),(-35,34,44,0),(-19,31,42,1),(-1,31,39,3),(11,29,34,3)],
        'Grip',12,.75)
    hand.panel([(s*29,-32,-30),(s*36,-39,-38),(s*37,-72,-37),(s*35,-79,24),(s*32,-55,37),(s*30,-33,11)],
        (s,0,0),'Carbon',4)
    for i,ll in enumerate([54,61,56,45]):
        def arc(k,t,x,y,z):
            u=-y/ll
            return x-s*(u*12+12*u*u),y+4*u*u,z+(i-1.5)*(1.6*u)
        hand.profile([(-ll,7,6,0),(-ll+8,11,9,0),(-ll*.53,13,10,0),(-13,14,10,0),(6,13,10,1)],
            'Finger'+side,8,.87,arc,(2*s,-82,-32+21*i))
        hand.block((s*30,-82,-32+21*i),(7,17,13),'Rubber',(0,0,-s*.32))
    hand.tube([(-s*24,-29,-22),(-s*28,-57,-41),(-s*22,-78,-48),(-s*11,-96,-51)],[13,16,15,10],'Grip',8)
    for i in range(3):
        hand.block((s*39,-64,-17+14*i),(6,21,7),'Reef',(-.21,0,0))
    hand.band([(s*32,-35,-23),(s*36,-43,4),(s*34,-50,31)],5,4,'Strap',(s,0,0))
    hand.block((s*37,-42,-3),(5,9,46),'Sun',(-.21,0,0))
    hand.block((s*38,-51,1),(6,4,43),'Mica',(-.21,0,0))
    if s<0 and not school:
        hand.profile([(-19,38,43,0),(-9,41,46,0),(13,39,43,1)],'Strap',12)
        hand.block((-38,-4,0),(21,48,57),'Ink')
        hand.block((-47,-4,0),(7,43,49),'Buckle')
        hand.block((-52,-4,0),(3,39,44),'Dial')
        hand.block((-45,4,28),(9,18,6),'Sun')
    else:
        hand.profile([(-14,38,43,0),(-4,39,44,0),(15,37,43,3)],'Strap',12)
        hand.block((37,-5,0),(6,15,37),'Mica')

    if school:
        # The same hand pivots and finger flex IDs, with less bulk.
        for label,base in [('Finger'+side,4 if s<0 else 5)]:
            material(label,base,skin,.75)
        hand.fm=[m if 'Finger' in m else 'Skin' for m in hand.fm]
        hand.verts=[Vector((v.x*.88,v.y*.96,v.z))for v in hand.verts]
# -----------------------------------------------------------------------
# V7. Cloth and carrying equipment. Flex-piece IDs are sampled only after
# the existing runtime solves the pose. +Z back, Y-up, dimensions still mm.
# -----------------------------------------------------------------------
piece={item.name:item for item in parts}
def gusset(parent,number,knee):
    # A closed crescent, short around the inside fold, wrapping around the
    # outside of the knee or elbow. The centre has room for a bent limb.
    # Its attachment rows sit *beneath* the existing garment shell.
    prefix='Knit'+str(number)
    dye=waist if knee else cloth
    if mechanic and not knee:dye='735046'
    for label,shade_,r in [('Cloth',dye,.82),('Selvedge',ground if not mechanic else '533522',.76),
                           ('Gather',cloth if not knee else ('466474' if not school else '335D9A'),.83)]:
        make_panel(prefix+label,number,shade_,r)
    pivot=-443 if knee else -282
    rows=[]
    div=17
    for i in range(19):
        u=(i-9)/9
        row=[]
        for j in range(div):
            t=2.*j/(div-1)-1.
            a=t*1.39
            l=(1.-.48*t*t)
            crest=(1.-u*u)**.74
            b=sin(u*14.7+t*1.5+1.9*sin(t*2.2))
            pleat=(2.8*b+1.4*cos(19*u-2.8*t))*crest
            x=((66+12*crest) if knee else (55+14*crest))+pleat
            z=((66+31*crest) if knee else (53+29*crest))+pleat
            h=u*l*(102. if knee else 77.)+3.7*cos(4.*t)*crest
            if i==0 or i==18: x-=12;z-=12
            if j==0 or j==div-1:x-=10
            row.append((x*sin(a),pivot+h,(0 if knee else 3)+(-1 if knee else 1)*z*cos(a)))
        inner=[(x*.932,y,z*.917) for x,y,z in row[::-1]]
        rows.append(row+inner)
    parent.wrap(rows,div*2,lambda i,j:prefix+('Selvedge' if j in (0,1,div-3,div-2) or j>=div-1 else 'Gather' if i in (3,5,8,11,14) else 'Cloth'))
    for edge in [2,div-3]:
        wire(parent,[row[edge]for row in rows],1.8,prefix+'Selvedge',5)
    for i in [5,12]:
        wire(parent,[rows[i][j]for j in range(2,div-2)],[.63,1.3,1.65,1.9,2,1.82,1.8,1.82,2,1.9,1.65,1.3,.63],prefix+'Gather',5)
for sn,sd in [(-1,'Left'),(1,'Right')]:
    gusset(piece[sd+'Hip'],41 if sn<0 else 42,True)
    if not mechanic:gusset(piece[sd+'Shoulder'],43 if sn<0 else 44,False)
    boot=piece[sd+'Ankle']
    arm=piece[sd+'Shoulder']
    shin=piece[sd+'Knee']
    fore=piece[sd+'Elbow']
    glove=piece[sd+'Wrist']
    # Curved counter, welded rubber cap, tack detail and heel pull.
    for sign in (-1,1):
        b=sign
        rail=[(b*9,-31,89),(b*32,-31,85),(b*50,-29,71),(b*59,-26,48),(b*62,-21,19)]
        boot.band(rail,[12,13,16,19,12],5,'Cinder',(b*.52,0,1))
        wire(boot,[(x,y-4,z+2) for x,y,z in rail],1.43,'Ink',6)
        boot.band([(b*46,-22,73),(b*55,4,48),(b*55,21,23),(b*47,35,14)],11,4.8,'Shade',(b,0,.46))
        # Eyelets set on the underside of the existing ladder laces.
        for j in range(4):
            z=-128+16*j; y=2+13*j
            sp=(b*31,y-1,z+3)
            loop(boot,sp,(1,-.15*b,.08),(0,.59,.73),6.05,6.,1.37,'Gunblue',10,4)
            boot.band([(b*40,y-8,z+7),sp,(b*27,y-2,z-1)],10,4,'Seal',(b*.62,.6,-.53))
    boot.band([(0,25,82),(sd=='Left' and 1 or -1,49,79),(0,77,77),(0,88,70),(0,80,56),(0,60,52)],17,4.,'Binding')
    boot.band([(0,42,83),(0,73,80),(0,80,79)],8,3,'Piping')
    for j in range(3):
        boot.band([(-26,-49-6*j,90),(0,-49-6*j,92),(26,-49-6*j,90)],2.4,2.34,'Rubber' if j!=1 else 'Shade')
    # Oblique shoulder facing: outer folds run down towards underarm.
    if not school:
        seamcurve=[(sn*-22,55,38),(sn*17,40,61),(sn*38,18,76),(sn*54,-14,77),(sn*55,-38,77),(sn*47,-71,78),(sn*37,-103,81),(sn*24,-130,82),(sn*12,-149,81)]
        arm.band(seamcurve,[7,17,22,27,31,27,24,18,11],5,'Shade',(sn*.38,0,1))
        wire(arm,[(x,y,z+3.1)for x,y,z in seamcurve],[1,1.5,2,2.5,2.6,2.6,2.2,2,1.4],'Bright',6)
        arm.band([(sn*42,-58,82),(sn*37,-79,84),(sn*30,-89,83)],19,5,'Salt',(sn*.35,0,1))
        arm.band([(sn*34,-88,85),(sn*28,-101,86)],16,4,'Binder',(sn*.35,0,1))
        # Matte glove edging, wrist piping and a recessed boned guard.
        wire(glove,[(sn*28,-32,-31),(sn*33,-36,-38),(sn*35,-60,-38),(sn*34,-74,-29),(sn*30,-81,3),(sn*33,-79,23),(sn*34,-70,29)],1.84,'LeatherMate',6)
        for j in range(4):
            z=-31+21*j
            wire(glove,[(sn*34,-75,z-5),(sn*35,-78,z),(sn*34,-75,z+4)],1.32,'Fatigue',5)
        if sn<0:
            # Four riveted corners to the original live dial.
            for j in (-1,1):
                for k in (-1,1):
                    seg(glove,(-52,-4+k*17,20*j),1.83,2.4,.6,'RingBrass',8)
            for sign in (-1,1):
                wire(fore,[(-67,-83,43*sign),(-74,-91,48*sign),(-78,-113,47*sign),(-74,-135,43*sign)],2.22,'Gunblue')
                wire(fore,[(-67,-163,43*sign),(-72,-181,48*sign),(-70,-202,50*sign),(-59,-217,46*sign)],1.85,'RingBrass')
        else:
            fore.band([(sn*34,-203,49),(sn*31,-220,52),(sn*29,-230,47)],17,6,'Leather',(sn*.68,0,.67))
            seg(fore,(sn*33,-214,54),5.,4,1,'RingBrass',10,(.4*sn,0,1))
        # Hard-wearing bias panel on rear calf, alternating matte / satin.
        if not climber:
            x=.72 if sn>0 else 1.
            rail=[(sn*10,-68,77),(sn*21,-98,91),(sn*24,-129,103),(sn*18,-164,109),(sn*13,-197,101),(sn*5,-226,93),(sn*-6,-255,86),(sn*-11,-272,84)]
            shin.band(rail,[7,20,31,34,35,31,20,8],6,'Seal')
            wire(shin,[(a,b,c+3) for a,b,c in rail],[.82,1.44,1.82,2.1,2.2,1.9,1.63,.91],'ShellCord')
            shin.band([(sn*5,-242,95),(sn*14,-236,96),(sn*22,-233,92)],7,3,'Mica')
    if school:
        # Athletic trim on clavicles, ribbed back tuck at the cuff.
        body.band([(sn*42,422,98),(sn*105,417,92),(sn*145,391,89),(sn*181,369,72)],10,5,'Reef')
        fore.band([(sn*35,-193,46),(sn*28,-212,47)],13,3.8,'Salt',(sn*.64,0,.62))
if not school:
    # Raglan storm vent replaces a dead-flat rear yoke.
    for sn in (-1,1):
        pts=[(sn*2,381,124),(sn*61,377,118),(sn*112,366,111),(sn*149,346,99),(sn*181,331,77),(sn*202,315,45)]
        body.band(pts,[28,29,36,42,35,17],9,'Shade',(sn*.24,0,1))
        wire(body,[(x,y+8,z+4)for x,y,z in pts],2.4,'Bright')
        wire(body,[(x,y-11,z+4)for x,y,z in pts],1.34,'Thread')
        body.band([(sn*122,-26,111),(sn*149,-11,88),(sn*176,4,56),(sn*179,8,17)],16,6,'Seal',(sn*.73,0,.52))
    # Keep slip hardware clear of the animated tag. Two copper eyelets,
    # rolled leather binding and the local route marker identify the carrier.
    tail.band([(0,-38,10),(0,-60,10),(0,-83,10)],14,3,'Fly')
    for sgn in (-1,1):
        wire(tail,[(sgn*(14-i*1.02),-16-37*i,11)for i in range(6 if ferry else 5)],.88,'Fly',5)
if ferry:
    # Folded messenger bag. Local uv basis follows the sheared front at 15°
    # so trims actually meet despite the asymmetric spine mounting.
    def fax(x,y,z):return (x,y+.27*x,z)
    def post(coords,m,depth=4):
        bag.panel([fax(*p) for p in coords],(0,0,1),m,depth)
    def cord(points,r,m):wire(bag,[fax(*p) for p in points],r,m,6)
    # Contoured lid welt folded round the body of the satchel. Several
    # breaks are deliberate sewing returns next to the load straps.
    for sg in (-1,1):
        pts=[(sg*10,-22,82),(sg*67,-24,84),(sg*104,-25,83),(sg*144,-30,78),(sg*161,-42,63),
             (sg*165,-81,63),(sg*153,-111,70),(sg*136,-128,78),(sg*114,-137,80),(sg*74,-139,83),(sg*36,-135,83),(0,-136,82)]
        cord(pts,3.62,'LeatherMate')
        cord([(x,y+1,z+3.1)for x,y,z in pts],1.82,'Burnish')
        # Tension strap attachment, tab pull, patinated eyelet and broad bar.
        for j,k in enumerate([-52,-109,-195]):
            z=[96,95,75][j];x=sg*103
            bag.band([fax(x,k-7,z),fax(x,k+7,z)],[28,27],4,'LeatherMate')
            seg(bag,fax(x,k,z+3),4.5,4.,1,'RingBrass',10,(0,0,1))
            seg(bag,fax(x,k,z+5),2.3,2.,.6,'Gunblue',8,(0,0,1))
        for sc in (-1,1):
            cord([(sg*103+sc*10,-26,85),(sg*103+sc*10,-68,96),(sg*103+sc*10,-113,94),(sg*103+sc*10,-122,91)],1.45,'Burnish')
        loop(bag,fax(sg*103,-136,89),(1,0,0),(0,1,0),6,10,1.52,'Gunblue',12,5)
        seg(bag,fax(sg*103,-135,94),2.7,3.5,.7,'RingBrass',10,(0,0,1))
        cord([(sg*156,-216,56),(sg*121,-224,64),(sg*79,-229,61),(sg*32,-232,61),(0,-229,62)],2.74,'Burnish')
        cord([(sg*154,-227,54),(sg*117,-240,56),(sg*64,-245,56),(0,-246,57)],1.52,'LeatherMate')
    # Linen address book peeping from the edge, hand-locked envelope.
    post([(121,-92,89),(132,-45,89),(151,-44,89),(153,-87,89)],'PostWhite',6.)
    post([(119,-103,96),(124,-63,96),(154,-58,96),(153,-90,96),(146,-102,96)],'Wax',12.)
    cord([(125,-68,98),(149,-64,98)],1,'LeatherMate')
    for j in range(3):cord([(128+j*5,-55,90),(129+j*5,-47,90)],1.05,'PostRed' if j==2 else 'PostTeal')
    # The service mark is an enamel swallow, repeated in the buckle's
    # negative space. Gold trailing bars retain the old three broadcasts.
    post([(-59,-85,101),(-29,-99,101),(-21,-99,101),(6,-68,101),(-21,-84,101)],'PostWhite')
    post([(-24,-98,102),(-14,-100,102),(0,-78,102),(-18,-90,102)],'Lacquer',2.)
    for k in (-1,1):
        cord([(-72,-80+26*k,98),(-26,-80+26*k,99),(22,-80+26*k,99),(52,-80+26*k,98)],1.3,'Burnish')
    seg(bag,fax(67,-85,97),13,5,1.6,'RingBrass',16,(0,0,1))
    seg(bag,fax(67,-85,101),10,4,1.4,'Lacquer',16,(0,0,1))
    cord([(61,-84,104),(65,-90,104),(74,-80,104)],1.71,'PostWhite')
    # Flask cap with knurled flutes. The strap holds the actual neck down.
    for j in range(9):
        a=j*tau/9
        wire(bag,[(-159+18*cos(a),-43,24+18*sin(a)),(-159+18*cos(a),-32,24+18*sin(a))],1.42,'Burnish',5)
    cord([(-178,-2,39),(-177,-19,56),(-166,-45,65),(-152,-50,64)],2.3,'RingBrass')
    # A short second sling under the mail slot, with an off-centre catch.
    bag.band([fax(-82,-193,82),fax(-47,-197,80),fax(-11,-202,80),fax(32,-207,77),fax(74,-206,73)],[18,20,19,18,17],6.,'PostTeal')
    for i in range(2):
        seam(bag,fax(-76,-193-5*i,86),fax(53,-200-5*i,82),15,'Burnish',.88)
    seg(bag,fax(18,-204,82),7.,6.,1.2,'RingBrass',14,(0,0,1))
elif mechanic:
    # Tool roll: gusset folds into each compartment; low polished rim.
    for j in range(5):
        x=-113+56*j
        bag.band([(x,-186,72),(x,-220,77),(x,-263,72),(x,-275,65)],36,5,'LeatherMate')
        wire(bag,[(x-18,-186,75),(x-18,-212,79),(x-17,-259,75),(x-16,-276,68)],1.64,'Burnish')
        seg(bag,(x,-195,79),5.4,5.,1.2,'RingBrass',10,(0,0,1))
        if j==1 or j==4:
            bag.band([(x,-175,77),(x,-197,84),(x,-219,85)],14,5.,'Binding')
            wire(bag,[(x-6,-183,86),(x+6,-183,86)],1.72,'RingBrass')
    wire(bag,[(-157,-276,54),(-126,-289,59),(-61,-294,58),(8,-295,55),(73,-294,57),(119,-288,57),(158,-277,58)],3.1,'Burnish')
    for j in (-1,1):
        bag.band([(j*97,11,-2),(j*57,-24,15),(j*27,-53,20)],12,4,'Wax')
        seam(bag,(j*92,4,3),(j*37,-42,22),13,'Thread',.96)
    loop(bag,(0,-69,29),(1,0,0),(0,1,0),30,30,2.6,'RingBrass',26,6)
elif climber:
    for sg in (-1,1):
        # Spiral between ellipse and lashing captive at both ends.
        wire(bag,[(sg*157,42+(3+.84*j)*cos(.67*j),52+(3+.84*j)*sin(.67*j))for j in range(45)],2.43,'Tape',5)
        for y,z in [(-72,79),(-142,82),(-205,76)]:
            bag.band([(sg*104,y-9,z),(sg*104,y+8,z)],26,6,'Tape')
            seg(bag,(sg*104,y,z+6),4.65,5,1.3,'Steel',10,(0,0,1))
        wire(bag,[(sg*112,-227,64),(sg*74,-245,74),(sg*23,-246,75),(0,-244,76)],3.42,'Mica')
    post=[(45,-245,79),(60,-240,79),(76,-269,79),(56,-278,79),(31,-267,79)]
    bag.panel(post,(0,0,1),'Fatigue',7.)
    wire(bag,[(41,-261,81),(50,-250,81),(59,-260,81),(65,-256,81)],2.47,'Salt')

# V7 pattern fitting. All decorations move with the underlying garment.
# Shape the deltoid from a sloped clavicle into a narrower, slightly
# asymmetric biceps. This final pass never moves the rig, elbow or palm.
def ramp(a,b,u):
    w=max(0.,min(1.,(u-a)/(b-a)))
    return w*w*(3.-2*w)
for sn,sd in [(-1,'Left'),(1,'Right')]:
    for p in piece[sd+'Shoulder'].verts:
        x,y,z=p.x*1000,p.z*1000,-p.y*1000
        q=sn*x
        shoulder=ramp(-184.,-29.,y)
        acromion=ramp(-84.,49.,y)
        outer=ramp(15.,82.,q)
        front=ramp(-1.,-83.,z)
        # A familiar athletic raglan: sloping outer edge, rolled shoulder
        # towards the front, and a soft change of seam behind the arm.
        taper=(.056 if climber else .108)
        q-=shoulder*(3.4+outer*8.2)
        q-=acromion*(10.5+outer*3.2)
        q*=1.-taper*.62*shoulder
        z=z*(1.-.078*shoulder)-acromion*5.74+outer*.6
        y-=acromion*(3.8+11.*outer)
        y-=shoulder*(2.+front*3.28)
        # Compression darts below armhole. Keep the extensor panel and
        # bright edge of a cloth tab in the same space as the sleeve.
        pressure=exp(-((y+113.)/53.)**2)
        bias=sin(.114*y+.046*z+sn*.52)
        z+=2.41*bias*pressure*max(-1.,min(1.,z/42.))
        q+=3.6*pressure*cos(.109*y-.022*z+sn*.78)*max(-1.,min(1.,q/47.))
        p.xyz=g2b((sn*q,y,z))
# Taper from waist through lower ribs, keeping shop and sling attachments.
for p in body.verts:
    x,y,z=p.x*1000,p.z*1000,-p.y*1000
    sleeve=ramp(93,176,abs(x))*ramp(265.,393.,y)
    cutin=exp(-((y-133.)/125.)**2)
    p.xyz=g2b((x*(1.-.021*cutin),y-3.1*sleeve,z*(1.-.023*cutin)))
# From the back, break the helmet silhouette with a shorter taper under
# the occiput and a directional, wind-set cowlick. Keep headset and ear clear.
if not climber and not mechanic:
    for p in head.verts:
        x,y,z=p.x*1000,p.z*1000,-p.y*1000
        nape=ramp(14.,76.,z)*(1.-ramp(84.,171.,y))
        crown=ramp(150.,222.,y)
        high=ramp(178.,245.,y)
        r=sin(.049*x+.023*y+.026*z)+.44*cos(.042*z+.094*x+.028*y)
        x=x*(1.-.097*nape+.025*crown)+high*(11.3+2.7*r)
        z=z*(1.-.048*nape)+4.52*crown*r+high*(6.1+4.21*sin(.055*x))
        y+=crown*(.08*x+3.34*r)+nape*(8.8+9.1*sin(.071*x+.02*z))
        p.xyz=g2b((x,y,z))

collection=bpy.data.collections.new(style+' | 17 articulated pivots')
bpy.context.scene.collection.children.link(collection)
bones={}
triangles=0
for part in parts:
    n=part.bake(collection,bones)
    triangles+=n
    print('%-20s triangles: %5d'%(part.name,n))
print('TOTAL TRIANGLES:',triangles)
for side,x in [('Right',1),('Left',-1)]:
    # Inspection rest pose only: the runtime uses its own bone transforms.
    bones[side+'Shoulder'].rotation_euler.y=-x*.28
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.shading.color_type='MATERIAL'
        area.spaces.active.region_3d.view_location=(0,0,.88)
        area.spaces.active.region_3d.view_distance=3.1
        area.spaces.active.overlay.show_floor=False
# Bake a local ambient-visibility factor; this is not a painted source texture.
# Rest-pose raycasts use short distances so elbow positions do not stamp the
# arms onto the torso when the gesture changes. Ground lighting stays dynamic.
from mathutils.bvhtree import BVHTree
bpy.context.view_layer.update()
points=[]; faces=[]
for ob in bones.values():
    off=len(points)
    points.extend(ob.matrix_world@vert.co for vert in ob.data.vertices)
    faces.extend(tuple(off+k for k in p.vertices) for p in ob.data.polygons)
scene_tree=BVHTree.FromPolygons(points,faces)
hemi=[]
for j in range(44):
    phi=j*2.399963229728653
    r=math.sqrt((j+.5)/44.)
    hemi.append(Vector((r*cos(phi),r*sin(phi),math.sqrt(1-r*r))))
for ob in bones.values():
    mesh=ob.data
    attr=mesh.color_attributes.new(name='LocalOcclusion',type='FLOAT_COLOR',domain='POINT')
    for vert in mesh.vertices:
        pt=ob.matrix_world@vert.co
        n=(ob.matrix_world.to_3x3()@vert.normal).normalized()
        if n.length<.01:
            attr.data[vert.index].color=(1.,1.,1.,1.)
            continue
        rot=n.to_track_quat('Z','Y')
        origin=pt+n*.00150
        visible=0.
        for ray in hemi:
            hit=scene_tree.ray_cast(origin,rot@ray,.058)[3]
            if hit is not None:visible+=max(0,1-hit/.058)**1.45
        shade=max(.55,1-.62*visible/len(hemi))
        attr.data[vert.index].color=(shade,shade,shade,1.)
bpy.context.scene['geometry']='Lin Du / SWALLOW POST, V7. Local Y-up anchors. No body collision.'
bpy.ops.wm.save_as_mainfile(filepath=str(SRC/(style+'.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/(style+'.glb')), export_format='GLB',export_image_format='NONE',
    export_animations=False,export_normals=True,export_texcoords=True,export_tangents=False,
    export_yup=True,export_vertex_color='ACTIVE',export_materials='EXPORT',export_extras=False,export_apply=False,
    export_copyright='ROOFLINE / Lin Du | Swallow Post V7')
