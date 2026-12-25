"""ROOFLINE V7 • KITE 07 / TIDEGLASS • Blender 4.3 asset source. No external art or add-ons.
Run: blender -b --factory-startup --python atelier.py
The custom cut patterns are specified in runner-local millimetres (Y up,
forward -Z); converted to Blender metres/Z-up below. Each shell has a rest
pivot and editable faces. Objects form the same chain as the in-game solver.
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
bpy.context.scene.name='Kite 07 | Tideglass'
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
    dart=math.exp(-((y-130.)/94.)**2)
    r=(5.1*u+2.65*v)*min(1,max(.31,(400-y)/195))+dart*2.8*sin(t*5-.061*y)
    x*=1.-.029*dart
    z*=1.-.021*dart
    lift +=3.6*dart*cos(t*3.7+.33*k)+math.exp(-((y-225.)/99.)**2)*7.2*sin(t+.19)
    return x+r*sin(t),y+lift,z-r*cos(t)
def coat(k,j):
    side=j in (4,5,6,7,16,17,18,19)
    if k==0:return 'Hem'
    if k==1:return 'Reef'
    if k==2:return 'Seal'
    if k in [3,4]:return 'Reef'
    if k==5 and side:return 'Geo'
    if k<8 and not side:return 'Reef'
    if k<=10 and side:return 'Seal'
    if k==8 and not side:return 'Seal'
    if k==13:return 'Tyvek'
    if k>=14:return 'Reef'
    return 'Tyvek'
body.profile([(-66,173,122,5),(-52,179,128,4),(-44,181,129,4),(-39,182,130,5),(-8,185,131,5),
    (5,170,117,7),(32,179,125,6),(73,161,115,5),(92,164,120,3),(100,169,121,2),(152,166,124,-1),
    (224,181,126,-5),(280,200,130,-7),(316,211,132,-4),(340,211,128,-1),(381,219,114,5),
    (410,201,102,7),(440,128,82,5),(452,101,73,5)],coat,24,.88,cut)
def throat(k,t,x,y,z):
    # Lower the windward edge around the jaw; let the padded nape bunch.
    tuck=.55*sin(4*t+1.2*k)+.45*cos(2*t-.45*k)
    return x+6*tuck*sin(t),y-17*cos(t)+4.1*tuck+3.9*sin(3*t+k)+9.4*sin(t-.8)+4.2*sin(2*t+.32*k),z-4.1*tuck*cos(t)
body.profile([(395,135,106,20),(420,151,117,31),(432,141,113,33),(451,149,125,23),(456,151,122,24),
    (472,129,126,20),(494,107,99,13),(517,88,86,0)],lambda k,j:['Seal','Reef','Collar','Sun','Reef','Seal','Hem'][k],24,.87,throat)
body.profile([(453,73,72,-14),(482,82,80,-9),(560,75,68,-20)],'Neoprene',12)
body.band([(0,-48,-129),(0,2,-132),(0,42,-122),(0,115,-122),(0,266,-144),(0,346,-137),(0,422,-108),(0,464,-103)],13,6,'Ink')
body.band([(0,-48,-134),(0,-4,-134),(0,67,-124),(0,224,-138),(0,267,-149),(0,350,-139),(0,423,-111)],4,3,'Buckle')
body.block((0,411,-118),(14,22,6),'Mica')
body.tube([(0,407,-120),(-3,400,-126),(-6,365,-141)],[3,3.5,3],'Sun')
for s in (-1,1):
    body.band([(s*115,428,-77),(s*133,380,-112),(s*134,330,-125),(s*119,260,-129),(s*112,197,-110),(s*142,140,-84)],
              [51,48,43,44,42,31],14,'Strap',(s*.43,0,-1))
    body.band([(s*138,383,-115),(s*140,337,-133),(s*128,279,-136)],16,3,'Geo',(s*.35,0,-1))
    body.band([(s*128,366,-128),(s*127,334,-139),(s*124,308,-139)],5,3,'Mica')
    body.band([(s*144,144,-79),(s*166,114,-18),(s*158,109,48),(s*126,89,104)],27,7,'Strap',(s,0,.18))
    body.band([(s*115,431,70),(s*144,397,93),(s*162,330,101),(s*119,253,110)],33,12,'Strap',(s*.55,0,1))
    body.band([(s*148,373,105),(s*154,344,109)],19,4,'Sun')
    body.tube([(s*79,454,-98),(s*85,430,-103),(s*89,397,-121)],3,'Strap')
    body.tube([(s*89,397,-121),(s*92,375,-127)],5,'Sun')
    body.band([(s*63,154,-124),(s*114,95,-96),(s*135,80,-85)],9,6,'Ink',(s*.38,0,-1))
    body.band([(s*55,11,126),(s*117,20,112),(s*144,42,83)],12,4,'Mica',(s*.54,0,1))
body.band([(-127,267,-129),(0,257,-151),(128,248,-127)],20,5,'Strap')
body.block((19,256,-155),(44,26,9),'Buckle')
body.block((17,257,-161),(24,11,4),'Sun')
body.block((-121,264,-137),(32,42,11),'Buckle')
body.block((-120,269,-144),(18,9,4),'Cool')

# A high-volume dry bag with a ribbed collar, detachable radio and laced shock net.
bag=pivot('MessengerPack','Spine',(0,340,137))
bag.profile([(-292,74,31,-10),(-206,138,52,-7),(-112,144,50,-7),(19,108,41,-6)],'Seal',9,.65)
def pack_fold(k,t,x,y,z):
    v=sin(5*t+k*1.7)
    f=math.exp(-((y+141.)/147.)**2)
    return x+3.1*v*sin(t),y+4.2*sin(2*t-1.7*k)+f*4.3*sin(5*t+.41*k),z-(2.7*v+2.2*f*cos(3*t+.73*k))*cos(t)
bag.profile([(-294,89,38,3),(-278,117,53,9),(-260,135,62,13),(-223,137,62,16),(-218,133,60,16),
    (-201,137,66,21),(-168,131,63,20),(-142,136,68,19),(-112,134,67,18),(-107,135,68,17),(-87,133,66,17),
    (-41,135,65,18),(-23,131,63,17),(6,127,54,12),(24,117,43,10)],
    lambda k,j: 'Lab' if k>3 and j not in (4,5,6,14,15,16) else ('Talus' if k>2 else 'Seal'),20,.62,pack_fold)
bag.profile([(-9,132,62,7),(12,143,67,8),(23,146,66,9),(27,142,66,8),(44,134,61,4),(51,106,40,1)],
    lambda k,j: ['Edge','Flare','Sun','Talus','Flare'][k],20,.52)
bag.tube([(-58,31,1),(-56,62,-5),(-41,75,-8),(43,75,-8),(52,62,-5),(54,31,1)],8,'Strap')
bag.band([(-112,-123,86),(0,-116,92),(108,-111,85)],13,6,'Edge')
bag.band([(-109,-124,90),(0,-116,96),(108,-112,89)],3,3,'Strap')
bag.block((74,-130,97),(13,41,7),'Cool',(0,0,-.22))
for s in (-1,1):
    bag.band([(s*103,29,-33),(s*100,51,12),(s*99,43,65),(s*99,-15,82),(s*98,-50,84)],22,9,'Strap')
    bag.block((s*99,-39,83),(29,37,14),'Buckle',(0,s*.15,0))
    bag.block((s*100,-43,91),(17,15,5),'Ink')
    bag.block((s*100,-43,95),(12,5,3),'Mica')
    bag.band([(s*124,-194,59),(s*128,-122,65),(s*124,-70,68)],12,7,'Edge',(s*.7,0,1))
    bag.band([(s*108,-149,85),(s*100,-201,81),(s*100,-238,79)],15,5,'Strap')
    for y in [-145,-184,-210]:
        bag.block((s*98,y,87),(18,12,6),'Buckle')
    bag.tube([(s*97,-145,89),(0,-164,109+2*s),(-s*96,-184,91),(-s*96,-210,89),(0,-197,107+2*s),(s*97,-184,90)],3.2,'Bungee',5)
    bag.band([(s*79,-263,74),(s*103,-248,71),(s*116,-226,63)],12,5,'Mica',(s*.4,0,1))
bag.band([(-106,-238,74),(0,-246,83),(109,-236,76)],10,5,'Mica')
bag.block((-142,-133,6),(50,135,62),'Carbon',(0,0,-.045))
bag.block((-141,-85,39),(41,27,8),'Ink')
bag.block((-142,-79,44),(27,7,4),'Sun')
bag.tube([(-146,-68,24),(-145,-25,22),(-158,32,19)],4,'Ink')
for y in [-114,-127,-140]:
    bag.block((-141,y,40),(36,4,5),'Buckle')
bag.block((143,-169,5),(39,104,64),'Ridge')
bag.band([(131,-150,46),(153,-149,39),(165,-150,26)],18,5,'Strap',(1,.2,1))
bag.block((144,-114,8),(26,10,27),'Sun')
# Rescue pocket under the crossed net, folded hem, paired reflective
# returns and an upper lid stay. All sit on the spring-loaded local frame.
bag.panel([(-69,-144,98),(-58,-216,98),(44,-223,98),(66,-147,98)],(0,0,1),'Ridge',18)
bag.panel([(-63,-144,102),(-49,-167,102),(0,-174,102),(60,-164,102),(66,-145,102)],(0,0,1),'Talus',6)
bag.band([(-58,-151,106),(4,-153,106),(59,-151,105)],5,3,'Mica')
bag.band([(-44,-187,100),(0,-199,100),(42,-182,100)],12,4,'Sun')
bag.band([(-25,-183,100),(0,-189,100),(17,-180,100)],5,3,'Cool')
for sign in (-1,1):
    bag.band([(sign*93,27,74),(sign*106,4,82),(sign*113,-47,83),(sign*111,-85,84)],9,5,'Edge',(sign*.47,0,1))
    bag.band([(sign*67,-25,93),(sign*83,-33,93)],6,3,'Mica')
    bag.band([(sign*106,-231,85),(sign*63,-250,84),(0,-255,84)],11,4,'Seal')
    bag.band([(sign*78,-251,86),(sign*50,-255,87)],5,3,'Mica')
tail=pivot('LooseWebbing','MessengerPack',(84,-172,74))
tail.wrap([[(-16,-t,9),(16,-t,9),(16,-t,13),(-16,-t,13)] for t in range(0,265,12)],4,'Strobe',False)
tail.block((0,-6,16),(40,19,9),'Ink')
tail.block((0,-7,21),(22,8,3),'Mica')

head=pivot('Neck','Spine',(0,523,0))
def peak(k,t,x,y,z):
    side=max(0, -cos(t))
    arch=max(0,cos(t))
    return x+sin(4*t+k)*2.1,y+3.1*sin(k*.92+3*t)-side*9+arch*7,z+side*3.5-arch*max(0,y-160)*.087
head.profile([(-36,75,84,27),(-18,85,100,28),(1,106,120,29),(15,107,121,24),(42,95,102,22),
    (84,99,113,13),(125,105,122,10),(169,109,125,5),(196,103,115,3),(221,94,98,2),
    (242,74,80,4),(256,45,49,4),(260,17,26,2)],
    lambda k,j: ['Reef','Seal','Reef','Seal'][k] if k<4 else ('Mistral' if 4<=j<=19 else 'Ridge'),24,.93,peak)
head.profile([(16,37,41,-71),(62,79,55,-74),(107,89,61,-65),(151,89,56,-59),(176,76,43,-60)],
    'Ink',12,.8)
head.profile([(19,24,20,-97),(28,42,31,-103),(47,61,36,-97),(70,71,44,-96),(87,75,43,-99),(103,76,48,-93),(117,52,41,-102),(132,17,22,-120)],
    'Neoprene',14,.86)
# A shield made of dedicated curved strips, wide at the brow, not an ellipsoid.
def shield(k,t,x,y,z):
    q=abs(x)/89
    arch=9*max(0,1-abs(x)/42)**1.4
    return x,y-10*q+arch*(k<2)+2.1*(q-.52),z+26*q*q-4*max(0,1-q)
head.profile([(98,55,15,-119),(103,83,24,-116),(131,94,35,-115),(157,93,31,-111),(172,79,26,-112),(175,59,24,-110)],
    'Ink',20,.55,shield)
head.profile([(103,58,19,-128),(108,80,31,-123),(133,90,37,-122),(151,89,35,-119),(164,80,29,-118),(166,65,24,-117)],
    'Aurora',24,.58,shield)
head.profile([(167,67,31,-97),(170,92,48,-101),(176,100,58,-110),(183,94,59,-109),(194,69,31,-86)],
    lambda k,j:['Seal','Sun','Ink','Reef'][k],20,.83,lambda k,t,x,y,z:(x,y+7*sin(t)**2-4*cos(t),z))
for s in (-1,1):
    head.tube([(s*73,60,-89),(s*89,86,-89),(s*98,139,-76),(s*87,181,-82),(s*58,215,-64)],
        [3.5,4,5,4,3],'Hem',5)
    head.tube([(s*36,223,-86),(s*19,260,-28),(s*21,252,53),(s*38,224,97),(s*48,168,117),(s*48,126,122),(s*57,61,111)],
        2.7,'Geo',5)
    head.tube([(s*88,128,-96),(s*101,130,-47),(s*109,134,0),(s*92,123,71),(s*64,93,111)],6,'Ink')
    head.band([(s*69,143,-129),(s*92,138,-95),(s*100,134,-59)],11,5,'Sun',(s,0,-.66))
    head.tube([(s*98,124,-3),(s*110,124,-3),(s*115,124,-3)],[20,22,18],'Buckle',10)
    head.tube([(s*116,124,-3),(s*119,124,-3)],[12,8],'Sun',8)
    head.tube([(s*52,86,116),(s*28,64,128),(s*14,59,130)],3,'Ink',5)
    head.band([(s*28,47,-131),(s*46,53,-126),(s*63,70,-120)],4,2.3,'Buckle',(s*.65,0,-1))
    head.panel([(s*64,69,-128),(s*45,58,-134),(s*43,83,-136),(s*67,97,-125)],(s*.5,0,-1),'Vent')
    head.band([(s*75,110,102),(s*84,119,82),(s*102,118,38)],6,4,'Seal',(s*.57,0,1))
    head.tube([(s*71,34,119),(s*77,26,116),(s*91,11,93),(s*105,6,65)],3.7,'Ridge',5)
head.block((0,61,135),(66,24,9),'Ink')
head.block((0,62,140),(46,8,4),'Mica')

for s,side in [(-1,'Left'),(1,'Right')]:
    leg=pivot(side+'Hip','Pelvis',(s*94,-18,0))
    leg.profile([(-466,55,60,-3),(-450,69,76,0),(-428,74,80,1),(-412,69,76,-2),(-389,77,86,-6),
        (-374,74,79,-5),(-354,82,92,-3),(-338,78,85,0),(-322,82,92,-1),(-306,81,87,-1),(-270,86,94,-1),(-242,88,96,-2),
        (-198,91,102,-2),(-174,96,108,2),(-157,96,103,5),(-132,103,111,5),(-118,102,108,8),(-106,108,115,7),(-79,103,108,6),(-60,109,112,7),(-25,104,104,10),(13,89,91,7),(24,73,80,6)],
        lambda k,j:'Seal' if k<3 or j in (4,5,14,15) else 'Trousers',20,.89,fold(s,.7+.85*s,1.13))
    # Knee gusset, edge-sealed front, prominent but low-profile cargo pocket.
    leg.profile([(-312,11,40,5),(-292,17,65,6),(-261,21,68,8),(-200,25,73,10),(-151,25,72,12),(-136,20,62,10)],
        lambda k,j:'Ridge' if s==-1 else 'Seal',12,.43,pos=(s*92,0,-1))
    leg.profile([(-187,24,61,7),(-177,29,74,10),(-147,28,74,11),(-133,22,64,13)],
        lambda k,j:'Ink' if k==0 else 'Geo',12,.53,pos=(s*95,0,0))
    leg.band([(s*123,-155,-37),(s*126,-161,13),(s*122,-168,63)],7,4,'Ink',(s,0,.0))
    leg.tube([(s*127,-162,31),(s*128,-179,42),(s*127,-198,45)],3.8,'Sun',5)
    leg.band([(s*108,-214,75),(s*111,-243,65),(s*110,-278,51)],11,5,'Ink',(s,.0,.8))
    leg.band([(s*115,-223,75),(s*115,-232,69)],17,4,'Mica',(s,0,.8))
    leg.band([(s*115,-191,75),(s*119,-200,70)],15,4,'Flare',(s,0,.8))
    leg.band([(s*68,-320,61),(s*62,-363,62),(s*53,-402,61)],8,4,'Ink',(s,0,.8))
    if s>0:
        leg.profile([(-343,86,91,-2),(-324,89,97,1)],'Strap',16,.88)
        leg.band([(s*50,-334,83),(s*76,-334,57)],11,6,'Sun',(s,0,1))
    shin=pivot(side+'Knee',side+'Hip',(0,-443,0))
    shin.profile([(-414,48,52,6),(-395,53,55,6),(-382,52,58,5),(-371,51,55,4),(-351,59,64,5),
        (-341,62,66,7),(-323,60,64,9),(-305,60,70,12),(-286,56,64,15),(-274,59,70,14),(-264,60,72,14),(-210,66,80,17),
        (-164,74,90,20),(-116,75,86,15),(-87,71,74,5),(-61,69,75,-4),(-34,74,80,-7),
        (-2,75,77,-13),(25,68,68,-13),(53,48,48,-13),(69,26,28,-9)],
        lambda k,j: 'Hem' if k<2 else ('Mica' if k==2 else ('Sun' if k==4 and s>0 else ('Reef' if k==4 else ('Rib' if k<14 else 'Carbon')))),
        18,.90,fold(s,.9-s*.4,.91))
    shin.band([(s*56,-21,-63),(s*58,-42,-68),(s*48,-63,-64),(s*12,-88,-69)],8,6,'Ink',(s*.4,0,-1))
    shin.band([(s*61,-95,-45),(s*34,-130,-64),(s*14,-148,-74)],10,4,'Reef',(s*.6,0,-1))
    shin.band([(s*58,-79,48),(s*69,-132,48),(s*64,-199,50),(s*55,-257,41),(s*41,-323,52)],
            [9,13,14,13,8],6,'Strap',(s,0,.7))
    shin.band([(s*60,-197,64),(s*50,-229,69),(s*40,-274,78)],12,5,'Mica',(s*.3,0,1))
    shin.band([(s*45,-262,76),(s*41,-273,76)],13,7,'Sun')
    shin.band([(s*63,-25,-58),(s*57,-45,-71),(s*12,-57,-84)],8,6,'Geo',(s*.4,0,-1))
    shin.band([(s*68,-52,28),(s*66,-79,27)],9,4,'Foam',(s,0,.6))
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
        lambda k,j:['Rubber','Rubber','EVA','EVA','Carbon','Reef','Vent','Vent','Vent','Ridge','Hem','Ink'][k],20,.66,sole)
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
    arm=pivot(side+'Shoulder','Spine',(s*205,371,1))
    def sleeve(k,t,x,y,z):
        q=cos(t)
        a=sin(4*t-.056*y+.61*s)
        b=math.exp(-((y+129.)/68.)**2)
        return x+s*5-2*s*k/8+(3.5*a+2.7*b)*sin(t),y+cos(t)*7+sin(t)*2.5*s+4.5*sin(3*t+k*.43)+b*(-15*q-7.5*sin(t)*s),z-(3.4*a+2.2*b)*q
    arm.profile([(-299,54,56,2),(-281,62,68,3),(-262,58,64,3),(-247,67,71,0),(-231,62,65,1),
        (-207,70,74,1),(-194,66,72,0),(-184,73,80,0),(-170,72,77,1),(-155,74,79,2),(-146,74,80,2),(-120,80,83,0),
        (-100,81,86,1),(-47,85,90,1),(-25,85,91,0),(-8,84,87,3),(20,73,78,3),(44,56,60,2),(60,32,33,2),(64,17,20,2)],
        lambda k,j: 'Cuff' if k<4 else ('Wave' if k<9 else ('Mica' if k==9 else (('Flare' if s<0 else 'Ridge') if k==10 else ('Flash'+side if 11<=k<=13 else 'Salt')))),
        18,.89,sleeve)
    arm.band([(s*57,-12,73),(s*48,6,79),(s*32,27,71),(s*24,36,63)],9,5,'Ridge',(s*.4,0,1))
    arm.band([(s*67,-180,43),(s*66,-200,40),(s*52,-247,45)],11,5,'Ridge',(s,0,.56))
    arm.band([(s*67,-180,43),(s*68,-193,42)],11,7,'Sun',(s,0,.56))
    fore=pivot(side+'Elbow',side+'Shoulder',(0,-282,3))
    fore.profile([(-247,39,41,4),(-234,43,47,4),(-223,49,53,1),(-216,51,54,0),(-203,53,57,0),
        (-191,51,54,-2),(-182,57,62,-2),(-165,51,55,-1),(-151,56,61,-2),(-137,53,56,-1),(-121,59,66,-1),(-94,60,69,0),
        (-72,60,66,0),(-57,57,64,3),(-34,67,70,6),(1,65,71,9),(26,56,59,12),(49,38,42,12),(59,21,22,8)],
        lambda k,j: 'Hem' if k<2 else ('Sun' if k==2 else ('Sleeve' if k<13 and j not in (0,1,14,15) else 'Cuff')),
        16,.92,fold(s,-.4*s,.97))
    fore.band([(s*48,-194,34),(s*56,-157,37),(s*60,-104,38)],10,5,'Reef',(s,0,.3))
    fore.band([(s*54,-160,44),(s*58,-125,43)],4,5,'Mica',(s*.8,0,.5))
    fore.band([(s*55,-40,46),(s*31,-24,72),(-s*36,-40,69)],10,6,'Ink')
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
    if s<0:
        hand.profile([(-19,38,43,0),(-9,41,46,0),(13,39,43,1)],'Strap',12)
        hand.block((-38,-4,0),(21,48,57),'Ink')
        hand.block((-47,-4,0),(7,43,49),'Buckle')
        hand.block((-52,-4,0),(3,39,44),'Dial')
        hand.block((-45,4,28),(9,18,6),'Sun')
    else:
        hand.profile([(-14,38,43,0),(-4,39,44,0),(15,37,43,3)],'Strap',12)
        hand.block((37,-5,0),(6,15,37),'Mica')

piece={item.name:item for item in parts}
from math import exp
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
        taper=(.105)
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
# Broad crown dart and short gathered nape. Keep the curved visor and ear
# fittings on this same surface, with no change in the existing Neck pivot.
for point in head.verts:
    x,y,z=point.x*1000,point.z*1000,-point.y*1000
    crown=ramp(154.,247.,y)
    side=ramp(-87.,42.,z)
    tip=ramp(-83.,-160.,z)
    x=x*(1.-.053*side)+crown*(4.3*sin(.031*z)+1.8)
    z=z*(1.-.051*side)+crown*5.3*sin(.042*x)+3.3*side*cos(.041*y)
    y+=crown*(3.82*sin(.039*x)+.058*x)+2.25*tip*sin(.028*x)
    point.xyz=g2b((x,y,z))
# Tighten the dry bag between load straps and gather the roll at the corners.
for point in bag.verts:
    x,y,z=point.x*1000,point.z*1000,-point.y*1000
    centre=ramp(129.,27.,abs(x))
    crown=ramp(-45.,40.,y)
    w=math.exp(-((y+132.)/125.)**2)
    x+=3.54*w-2.3*sin(.031*y)*w
    y+=5.4*crown*(1.-centre)-4.18*centre-.022*x
    z+=w*(2.95+4.8*centre)-3.2*crown*centre
    point.xyz=g2b((x,y,z))

collection=bpy.data.collections.new('KITE 07 | 17 articulated pivots')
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
for j in range(40):
    phi=j*2.399963229728653
    r=math.sqrt((j+.5)/40.)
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
bpy.context.scene['geometry']='Tideglass, KITE 07. Local Y-up anchors. No body collision.'
bpy.ops.wm.save_as_mainfile(filepath=str(SRC/'KITE07_Tideglass.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'KITE07.glb'), export_format='GLB',export_image_format='NONE',
    export_animations=False,export_normals=True,export_texcoords=True,export_tangents=False,
    export_yup=True,export_vertex_color='ACTIVE',export_materials='EXPORT',export_extras=False,export_apply=False,
    export_copyright='ROOFLINE / KITE 07 | Tideglass')
