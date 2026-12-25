"""Admiralty, bells & sweet tea • ROOFLINE V7 • Blender 4.3
Build with: blender -b -t 2 -P bellwork.py -- [project root]
The tools make no edits to earlier art or runtime collision. One metre units;
artist coordinates are EAST / NORTH / UP, the GLB conversion is x,z,-y.
The .blend contains the parts laid out on a grid. Reopen and run layout.py to
see them in town; the runtime uses frozen transforms, never the Python code.
"""
from pathlib import Path
import bpy,os,sys,random,math,struct,base64,zlib,collections,hashlib,json,re
from math import sin,cos,tan,radians,sqrt,tau,pi,floor,ceil,atan2
from mathutils import Vector as V, Matrix as M
HERE=Path(__file__).resolve().parent
OUT=HERE.parent
ROOT=Path(sys.argv[sys.argv.index('--')+1]).resolve() if '--' in sys.argv and len(sys.argv)>sys.argv.index('--')+1 else HERE.parents[3]
sys.path.insert(0,str(HERE))
sys.dont_write_bytecode=True
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
bpy.context.scene.unit_settings.system='METRIC'
R=random.Random(769213)
I=M.Identity(3)
X,Y,Z=[V(c) for c in I]
def rz(rad):return M.Rotation(rad,3,'Z')
def rx(rad):return M.Rotation(rad,3,'X')
def ry(rad):return M.Rotation(rad,3,'Y')
def hue(t):
    if t not in cache:
        rgb=[int(t[i:i+2],16)/255 for i in (0,2,4)]
        cache[t]=V((((x+.055)/1.055)**2.4 if x>.04045 else x/12.92 for x in rgb))
    return cache[t]
cache={}
def col(c):return (0 if len(c)==6 else int(c[0]),hue(c[-6:]))
# Brine & Lacquer palette: rough textiles, glazing, enamel, oak, stone, old copper.
FIR='0a8673e'; TEAK='0ca8b5c'; CHESTNUT='0784431'; BLACKWOOD='0453032'; OAK='0e2b07a'; ASH='0ffe4ad'
SOOT='4403736'; BLUE='43c5960'; INK='42e3940'; INDIGO='4305267'; JADE='4338178'; BOTTLE='4215c58'
WINE='488342b'; CINNAMON='4ba512f'; CORAL='4db6939'; ROSE='4f79160'; MOSS='46d8064'; JADEITE='4a1b7a0'
RUBBLE='3717070'; LIMESTONE='3e1cb9f'; BRICK='1e2ac85'; DARKBRICK='1967262'; MARBLE='3f9d496'; PLASTER='3fff3d9'
BRASS='2e1a353'; COPPER='2b17443'; VERDIGRIS='25a907c'; CAST='2485454'; PIPETIN='297a999'; HIGHLIGHT='2ffda87'
SILVER='2ded7b6'; EGG='7fbe9c7'; POT='766b3a6'; CELADON='7aad6bf'; CHINA='7efcc99'; GLAZE='73d6f68'
CHALK='7fff4d9'; RUSSET='7c95d3e'; SLATE='73f5661'; SPAN='5487678'; DAWN='59abbac'; NIGHT='533454f'
CREPE='6fff4c2'; FLAX='6dda562'; LINEN='6d1bcab'; COIR='6be8555'; SILK='6fc9351'; GLOBE='6ffc065'
def material():
    """The runtime binds the same atlas as an ORMMaterial3D. Blender preview
    uses per-loop colours and relative files; GLB deliberately contains only
    topology, normals, tangents, UVs and colours (no duplicate embedded maps)."""
    m=bpy.data.materials.new('MarketGlaze')
    m.use_nodes=True;m.use_backface_culling=True
    n=m.node_tree.nodes;wire=m.node_tree.links.new
    p=n['Principled BSDF']
    def tex(id,name,y):
        t=n.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(OUT/(name+'.png')))
        if id:t.image.colorspace_settings.name='Non-Color'
        t.location=(-820,y);return t
    a=tex(False,'glaze',320);o=tex(True,'glaze_orm',-20);b=tex(True,'glaze_relief',-368)
    col=n.new('ShaderNodeVertexColor');col.layer_name='Age';col.location=(-800,584)
    blend=n.new('ShaderNodeMixRGB');blend.blend_type='MULTIPLY';blend.inputs[0].default_value=1;blend.location=(-480,500)
    wire(a.outputs[0],blend.inputs[1]);wire(col.outputs[0],blend.inputs[2])
    sep=n.new('ShaderNodeSeparateColor');sep.location=(-494,75);wire(o.outputs[0],sep.inputs[0])
    ao=n.new('ShaderNodeMixRGB');ao.blend_type='MULTIPLY';ao.inputs[0].default_value=1;ao.location=(-222,420)
    wire(blend.outputs[0],ao.inputs[1]);wire(sep.outputs[0],ao.inputs[2]);wire(ao.outputs[0],p.inputs['Base Color'])
    wire(sep.outputs[1],p.inputs['Roughness']);wire(sep.outputs[2],p.inputs['Metallic'])
    norm=n.new('ShaderNodeNormalMap');norm.location=(-422,-316);norm.inputs['Strength'].default_value=.66
    wire(b.outputs[0],norm.inputs['Color']);wire(norm.outputs[0],p.inputs['Normal'])
    return m
MAT=material()
def stretch(points,uaxis,vaxis,sc,seed):
    # Project dominant plane. Grain goes across a long piece, not up a wall.
    v1=[p[uaxis] for p in points];v2=[p[vaxis] for p in points]
    if max(v2)-min(v2)>max(v1)-min(v1):v1,v2=v2,v1
    def project(vals):
        a,b=min(vals),max(vals);n=min(.864,sc*max(b-a,.008))
        base=R.uniform(.065,.93-n)
        f=n/max(b-a,.001)
        return [base+(x-a)*f for x in vals]
    return list(zip(project(v1),project(v2)))
parts={}
class Part:
    def __init__(self,label,end,cell=50,grade=1):
        assert label not in parts
        self.label=label;parts[label]=self
        self.end=end;self.cell=cell;self.grade=grade
        self.v=[];self.f=[];self.co=[];self.uv=[]
        self.base=V((0,0,0));self.q=I.copy()
    def at(self,p=(0,0,0),q=I):
        self.base=V(p);self.q=q
    def shell(self,pts,fs,c,shade=1.):
        offset=len(self.v); base=self.base;q=self.q
        self.v.extend([base+q@pt for pt in pts])
        for f in fs:
            face,material,mult=(f if type(f[0]) in (list,tuple,range) else (f,c,1.))
            p=[pts[i] for i in face]
            normal=(p[1]-p[0]).cross(p[2]-p[0]).normalized()
            if normal.length<.01:raise ValueError((self.label,p))
            axis=max(range(3),key=lambda k:abs(normal[k]))
            axes=[k for k in range(3) if k!=axis]
            k,paint=col(material)
            tex=stretch(p,*axes,[.75,.62,1.36,.72,.81,.71,.95,.85][k],0)
            self.uv.extend([(((k%4)+a)/4,1-((k//4)+b)/2) for a,b in tex])
            shade1=(1-.22*max(0.,-(q@normal).z))*shade
            shade2=shade1*R.uniform(.951,1.038)
            self.f.append(tuple(offset+i for i in face))
            vals=mult if isinstance(mult,(tuple,list)) else [mult]*len(face)
            self.co.extend([(*(paint*(x*shade2)),1.) for x in vals])
    def face(self,p,c,ao=1.,shade=1.):
        self.shell([V(v) for v in p],[(tuple(range(len(p))),c,ao)],c,shade)
    def quad(self,a,b,c,d,m,ao=1.,shade=1.):
        self.face((a,b,c,d),m,ao,shade)
    def panel(self,x,y,z,w,h,m,ao=(.63,.63,.85,.85)):
        self.quad((x-w*.5,y,z-h*.5),(x+w*.5,y,z-h*.5),(x+w*.5,y,z+h*.5),(x-w*.5,y,z+h*.5),m,ao)
    def box(self,x,y,z,w,d,h,m,b=.0,q=I,shade=1.):
        # Octagonal profile on timber and metal exposed edges. A flush moulding
        # against a wall never needs a back or end caps inside adjacent timbers.
        if self.label in ('SaffronBay','MoonCasement','CloudLattice','DockWindow','DockLace',
                        'RainHeader','TeaShutter','ReedShade','Weft','Ledgers','DropPipe','Gallery',
                        'SundialBlind','ShelfGable','BronzeChest','SpireRegister','Fanlight','Draper') and q==I:
            y0=y-d*.5; y1=y+d*.5; l=x-w*.5;r=x+w*.5;a=z-h*.5;t=z+h*.5
            if d<.048:
                self.panel(x,y0,z,w,h,m,(.84,.85,1.,1.));return
            if min(w,h)<.169 or d<.138 and b<.008:
                self.panel(x,y0,z,w,h,m,(.69,.72,.97,1.))
                if w>h:
                    self.quad((l,y0,t),(r,y0,t),(r,y1,t),(l,y1,t),m,(1.,1.07,.61,.61))
                    self.quad((l,y1,a),(r,y1,a),(r,y0,a),(l,y0,a),m,.55)
                else:
                    self.quad((l,y1,a),(l,y0,a),(l,y0,t),(l,y1,t),m,(.42,.67,.79,.53))
                    self.quad((r,y0,a),(r,y1,a),(r,y1,t),(r,y0,t),m,(.67,.43,.52,.83))
                return
        p=V((x,y,z));a=V((w*.5,d*.5,h*.5)); b=min(b,min(a)*.81)
        keys=[(-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),(-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]
        fs=[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        if b<.0004:
            self.shell([p+q@V((i*a.x,j*a.y,k*a.z)) for i,j,k in keys],fs,m,shade);return
        # Octagonal section extruded along longest direction; bevel the cap.
        long=max(range(3),key=lambda i:a[i]);u=(long+1)%3;v=(long+2)%3
        pts=[]; faces=[]
        for t in (-1,1):
            ring=[]
            for i,j,jog in ((-1,-1,0),(1,-1,0),(1,-1,1),(1,1,1),(1,1,0),(-1,1,0),(-1,1,1),(-1,-1,1)):
                vv=V((0,0,0));vv[u]=i*(a[u]-b*(1-jog));vv[v]=j*(a[v]-b*jog);vv[long]=a[long]*t
                ring.append(p+q@vv)
            pts+=ring
        for i in range(8):faces.append(((i,(i+1)%8,(i+1)%8+8,i+8),m,1.075 if i%2 else 1.))
        faces+=[tuple(reversed(range(8))),tuple(range(8,16))]
        self.shell(pts,faces,m,shade)
    def beam(self,a,b,w,d,m,fillet=0.,shade=1.):
        a,b=V(a),V(b);axis=(b-a).normalized()
        u=axis.cross(Y if abs(axis.y)<.94 else X).normalized()
        v=axis.cross(u)
        self.box(*((a+b)*.5),w,d,(b-a).length,m,fillet,M((u,v,axis)).transposed(),shade)
    def lathe(self,p,profile,m,n=12,q=I,caps=True,shade=1.):
        p=V(p); pts=[];fs=[]
        for layer,row in enumerate(profile):
            h,r=row[:2];mat=m if len(row)<3 else row[2]
            sub=1 if len(row)<4 else row[3]
            pts.extend([p+q@V((r*cos(i*tau/n),r*sin(i*tau/n),h)) for i in range(n)])
            if not layer:continue
            for i in range(n):
                k=(layer-1)*n+i; j=(layer-1)*n+(i+1)%n
                fs.append(((k,j,j+n,k+n),mat,sub))
        if caps:
            fs.append((tuple(reversed(range(n))),m,.83));fs.append((tuple(range(len(pts)-n,len(pts))),mat,1.))
        self.shell(pts,fs,m,shade)
    def rod(self,a,b,r,m,n=7,cap=True):
        a,b=V(a),V(b);axis=(b-a).normalized()
        u=axis.cross(Y if abs(axis.y)<.94 else X).normalized()
        q=M((u,axis.cross(u),axis)).transposed()
        self.lathe(a,[(0,r),((b-a).length,r)],m,n,q,cap)
    def ring(self,p,r,w,m,q=I,n=32):
        self.lathe(p,[(0,r+w*.5),(0,r-w*.5)],m,n,q,False)
    def finish(self):
        mesh=bpy.data.meshes.new(self.label)
        mesh.from_pydata(self.v,[],self.f);mesh.update()
        if mesh.validate(verbose=True):raise ValueError('Invalid '+self.label)
        mesh.uv_layers.new(name='Surface')
        mesh.color_attributes.new(name='Age',type='BYTE_COLOR',domain='CORNER')
        mesh.uv_layers['Surface'].data.foreach_set('uv',[v for pair in self.uv for v in pair])
        for l,co in zip(mesh.color_attributes['Age'].data,self.co):
            l.color=co
        mesh.color_attributes.active_color=mesh.color_attributes['Age']
        mesh.materials.append(MAT)
        ob=bpy.data.objects.new(self.label,mesh);bpy.context.scene.collection.objects.link(ob)
        ob['EndMetres']=self.end;ob['RegionMetres']=self.cell;ob['MinQuality']=self.grade
        idx=list(parts).index(self.label)
        ob.location=V(((idx%6)*17.,(idx//6)*17.,0.))
        mesh.calc_loop_triangles()
        self.tris=len(mesh.loop_triangles);self.ob=ob
        print('PART',self.label,self.tris)
        del self.v,self.f,self.uv,self.co
def read_rows(file,key):
    gd=(ROOT/'game'/'openstory'/file).read_text(encoding='utf-8')
    return json.loads(re.search('const '+key+r' := (\[.*?\n\])',gd,re.S).group(1))
LOTS=read_rows('market.gd','LOTS'); QUAYS=read_rows('market_quays.gd','LOTS')
RAMPS=read_rows('market.gd','SLOPES')+read_rows('market_quays.gd','RAMPS')
LIFTS=read_rows('market_quays.gd','LIFTS')
cells=collections.defaultdict(list)
def put(key,at,q=I,scale=(1.,1.,1.)):
    part=parts[key];p=V(at)
    assert min(scale)>0,(key,p,scale)
    # Row-major Transform3D: Blender east,north,up to Godot east,up,south.
    m=q@M.Diagonal(V(scale))
    a,b,c=m
    row=(a.x,a.z,-a.y,p.x, c.x,c.z,-c.y,p.z, -b.x,-b.z,b.y,-p.y)
    key=(key,floor(p.x/part.cell),floor(p.y/part.cell))
    cells[key].append(row)
def generate(name):
    path=HERE/(name+'.py')
    exec(compile(path.read_text(encoding='utf8'),str(path),'exec'),globals())
if __name__=='__main__':
    for name in ['frontage','timepiece','islands','seating','trades','survey','utility']:
        generate(name)
    for part in parts.values():
        if hasattr(part,'v'):part.finish()
    stats=[];table=bytearray();desc=[]
    for idx,part in enumerate(parts.values()):
        globs=[len(rows) for (k,_,_),rows in cells.items() if k==part.label]
        if not globs:raise ValueError('Unused part '+part.label)
        stats.append(dict(part=part.label,stop_m=part.end,min_quality=part.grade,triangles=part.tris,cells=len(globs),instances=sum(globs)))
    for (key,j,k),rows in sorted(cells.items()):
        part=parts[key]
        for row in rows:table.extend(struct.pack('<12f',*row))
        desc.append([key,part.end,part.grade,len(rows)])
    def packed(raw):return base64.b64encode(zlib.compress(raw,9)).decode('ascii')
    layout='# Blender survey. Generated by assets/v7/market/source/bellwork.py. Do not edit.\nextends RefCounted\n'
    layout+='const TABLE = '+json.dumps(desc,separators=(',',':'))+'\n'
    layout+='const LENGTH = '+str(len(table))+'\n'
    layout+='const ROWS = '
    chunks=packed(table)
    layout+=json.dumps(chunks)
    layout+='\n'
    outfile=OUT.parents[2]/'game/openstory/v7_market_layout.gd'
    outfile.write_text(layout,encoding='utf8')
    (HERE/'inventory.json').write_text(json.dumps(stats,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
    # Link only the relative atlas in .blend; omit atlas from glTF duplicate data.
    for obj in bpy.data.objects:obj.select_set(True)
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'bellwork.blend'),compress=True,relative_remap=True)
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'bellwork.blend'),compress=True)
    import bmesh
    # Preserve editable n-gons in the authoring file; Blender tangent export
    # requires triangles/quads, only split caps on the shipping mesh.
    for ob in bpy.data.objects:
        if not hasattr(ob.data,'polygons'):continue
        bm=bmesh.new();bm.from_mesh(ob.data)
        bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4])
        bm.to_mesh(ob.data);bm.free();ob.data.update()
    bpy.ops.export_scene.gltf(filepath=str(OUT/'bellwork.glb'),export_format='GLB',export_texcoords=True,export_normals=True,
        export_tangents=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_materials='NONE',export_cameras=False,
        export_lights=False,export_animations=False,export_yup=True,export_attributes=False,export_extras=False,check_existing=False)
    print('COMPLETE:',len(parts),'parts',sum(len(r) for r in cells.values()),'instances',len(cells),'batches')
