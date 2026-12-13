"""AETHERIA / YANHUI · The civic shore
Rebuild under Blender 4.3.2: blender -b -t 2 --factory-startup --python build.py -- silverline glasssea relay northbank
One Blender metre is one game metre. Blender +Y runs forward; +Z is up.
We bake small details into a limited number of material-sorted mesh batches,
preserving every survey marker as a separately addressable transform.
"""
import bpy, sys, math, random, os, tempfile
from mathutils import Vector as V
from math import sin, cos, pi, sqrt, radians, atan2, floor, ceil
from functools import lru_cache
from pathlib import Path
import numpy as np
BASE=Path(__file__).resolve().parent
OUT=BASE.parent.parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(BASE))
import plates
TW=2*pi
S=(-1,1)
iron='263948'; dark='122534';bronze='BF754C';sand='EBBD78';brass='FFCD72';ash='5D7480';ice='ADCFD6';white='EFEFE9'
slate='3E596C';darkgold='906240';aluminum='A0B3BB';black='121C29';navy='293A54';cobalt='22667A';blue='4CA9C3'
@lru_cache(None)
def color(c):
    s = c.lstrip('#')
    return tuple((int(s[j:j+2],16)/255.)**2.2 for j in (0,2,4)) + (1.,)
def material(key,rough=.54,metal=.03,tex=None,em=0,glow=None,alpha=False,normal=None):
    a=bpy.data.materials.new('YH_'+zone+'_'+key)
    mats[key]=a
    a.use_nodes=True; a.use_backface_culling=True
    tree=a.node_tree; bsdf=tree.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value=rough
    bsdf.inputs['Metallic'].default_value=metal
    def source(path,y=100):
        i=bpy.data.images.load(str(path),check_existing=True)
        i.pack()
        t=tree.nodes.new('ShaderNodeTexImage')
        t.image=i;t.location=(-670,y)
        return t
    if tex is None:
        v=tree.nodes.new('ShaderNodeVertexColor');v.layer_name='Dye';v.location=(-420,90)
    else:
        v=source(tex)
    if tex is not None:
        # Bake low-frequency occlusion into a vertex layer even on the textured plates.
        mod=tree.nodes.new('ShaderNodeMixRGB');mod.blend_type='MULTIPLY';mod.location=(-230,220)
        mod.inputs[0].default_value=1.
        dye=tree.nodes.new('ShaderNodeVertexColor');dye.layer_name='Dye';dye.location=(-660,490)
        tree.links.new(v.outputs['Color'],mod.inputs[1]);tree.links.new(dye.outputs['Color'],mod.inputs[2])
        tree.links.new(mod.outputs[0],bsdf.inputs['Base Color'])
    else:tree.links.new(v.outputs['Color'],bsdf.inputs['Base Color'])
    if normal:
        nt=source(normal,-240);nt.image.colorspace_settings.name='Non-Color'
        no=tree.nodes.new('ShaderNodeNormalMap');no.inputs['Strength'].default_value=.46;no.location=(-320,-260)
        tree.links.new(nt.outputs['Color'],no.inputs['Color']);tree.links.new(no.outputs['Normal'],bsdf.inputs['Normal'])
    if em:
        if glow:bsdf.inputs['Emission Color'].default_value=color(glow)
        else:tree.links.new(v.outputs['Color'],bsdf.inputs['Emission Color'])
        bsdf.inputs['Emission Strength'].default_value=em
    if alpha:
        a.surface_render_method='BLENDED';a.use_backface_culling=False
        tree.links.new(v.outputs['Alpha'],bsdf.inputs['Alpha'])
    return a
def terrain():
    material('satin',.54,.08)
    material('alloy',.32,.43)
    material('polar',.18,.28)
    material('frost',.43,.1,em=1.14,glow='A8F5FE')
    material('filament',.38,.04,em=1.27,glow='FFBD61')
    material('ink',.62,.0,tex=art['sign'],em=.28)
    material('curtain',.32,.21,tex=art['glass'],em=.12)
    material('pave',{'silverline':.32,'glasssea':.17,'relay':.36,'northbank':.49}[zone],.09,tex=art['pave'],normal=art['relief'])
    if zone=='glasssea':material('veil',.65,.0,tex=art['veil'],em=1.45,alpha=True)
    if zone=='northbank':material('leaf',.81,.0,tex=art['leaf'],alpha=True)
    material('tide',.27,.27,tex=art['tide'],em=.17)
class Group:
    def __init__(self,name):
        self.name=name;self.verts=[];self.faces=[];self.dyes=[];self.uv=[];self.ids=[];self.slots={};self.smooth=[]
    def shape(self,vs,fs,c=white,m='satin',uv=None,smo=0):
        off=len(self.verts);self.verts.extend(vs)
        slot=self.slots.setdefault(m,len(self.slots))
        for j,f in enumerate(fs):
            self.faces.append(tuple(off+a for a in f))
            self.dyes.extend([color(c[j%len(c)] if isinstance(c,(list,tuple)) else c)]*len(f))
            self.uv.extend(uv[j] if uv else [(0.,0.)]*len(f))
            self.ids.append(slot)
            self.smooth.append(j<smo)
    def finish(self):
        if not self.faces:return
        mesh=bpy.data.meshes.new(self.name+' surface')
        mesh.from_pydata(self.verts,[],self.faces)
        for key in self.slots:mesh.materials.append(mats[key])
        mesh.polygons.foreach_set('material_index',np.array(self.ids,dtype=np.int32))
        mesh.polygons.foreach_set('use_smooth',np.array(self.smooth,dtype=bool))
        co=mesh.color_attributes.new(name='Dye',type='BYTE_COLOR',domain='CORNER')
        co.data.foreach_set('color',np.array(self.dyes,dtype=np.float32).ravel())
        uv=mesh.uv_layers.new(name='Map')
        uv.data.foreach_set('uv',np.array(self.uv,dtype=np.float32).ravel())
        mesh.update()
        obj=bpy.data.objects.new(self.name,mesh)
        models.objects.link(obj)
        totals[0]+=len(mesh.loop_triangles)
        return obj
def layer(name):
    global g
    if g:g.finish()
    g=Group(name)
def hit(x,y,z,w,d,h,name='Floor'):
    totals[1]+=1
    a=bpy.data.objects.new('COL_%03d_%s'%(totals[1],name),None); markers.objects.link(a)
    a.empty_display_type='CUBE';a.empty_display_size=.5
    a.location=(x,y,z);a.scale=(w,d,h)
    a.hide_render=False
    a.hide_select=True
def face(points,c=white,m='satin',uv=None,two=False):
    fs=[tuple(range(len(points)))]
    uvs=[uv] if uv else None
    g.shape(points,fs,c,m,uvs)
    if two:g.shape(points[::-1],fs,c,m,[uv[::-1]] if uv else None)
def rectuv(w=1,h=1,u=0,v=0):return [(u,v),(u+w,v),(u+w,v+h),(u,v+h)]
def prism(base,top,c,m='satin',smooth=0):
    n=len(base)
    fs=[(k,(k+1)%n,(k+1)%n+n,k+n) for k in range(n)]
    fs += [tuple(reversed(range(n))),tuple(range(n,2*n))]
    g.shape(base+top,fs,c,m,smo=smooth)
def box(x,y,z,w,d,h,c,m='satin',b=0,solid=None):
    a=w*.5;t=d*.5;b=min(b,a*.96,t*.96)
    rim=[(-a,-t),(a,-t),(a,t),(-a,t)] if b==0 else [(-a+b,-t),(a-b,-t),(a,-t+b),(a,t-b),(a-b,t),(-a+b,t),(-a,t-b),(-a,-t+b)]
    def cap(k):return [(x+i,y+j,z+k) for i,j in rim]
    prism(cap(-h*.5),cap(h*.5),c,m)
    if solid:hit(x,y,z,w,d,h,solid)
def tube(a,b,r,c,m='satin',n=6,end=None):
    a=V(a);b=V(b);ax=(b-a).normalized()
    ref=V((0,0,1) if abs(ax.z)<.88 else (1,0,0))
    i=ax.cross(ref).normalized();j=ax.cross(i)
    phase=pi*.25 if n==4 else 0.
    edge=[i*cos(TW*l/n+phase)+j*sin(TW*l/n+phase) for l in range(n)]
    prism([tuple(a+r*t) for t in edge],[tuple(b+(r if end is None else end)*t) for t in edge],c,m,n if n>8 else 0)
def beam(a,b,w,c,m='satin'):tube(a,b,.7071*w,c,m,4)
def cyl(x,y,z,r,h,c,m='satin',n=12,end=None):tube((x,y,z-h*.5),(x,y,z+h*.5),r,c,m,n,end)
def stroke(points,r,c,m='satin',n=5):
    for a,b in zip(points,points[1:]):tube(a,b,r,c,m,n)
def ring(x,y,z,r,w,c,m='alloy',n=40,lo=0,hi=TW):
    for i in range(n):
        a=lo+(hi-lo)*i/n;b=lo+(hi-lo)*(i+1)/n
        face([(x+t*cos(k),y+t*sin(k),z) for t,k in [(r,a),(r+w,a),(r+w,b),(r,b)]],c,m)
def sign(x,y,z,w,h,index,angle=0,posts=False):
    """Atlas legend faces incoming player; a positive angle turns it towards +X."""
    dx,dy=cos(angle),sin(angle)
    p=V((x,y,z));a=V((dx,dy,0));up=V((0,0,1));out=V((dy,-dx,0))
    btm=p-a*w*.5-up*h*.5
    tips=[btm,btm+a*w,btm+a*w+up*h,btm+up*h]
    prism([tuple(q-out*.17) for q in tips],[tuple(q-out*.006) for q in tips],iron,'alloy')
    face([tuple(q) for q in tips],'FFFFFF','ink',rectuv(.996,.1244,.002,1-(index+1)/8+.0003))
    beam(tips[3]-out*.065,tips[2]-out*.065,.07,aluminum,'alloy')
    if posts:
        for s in S:
            q=p+a*s*.39*w-out*.10
            tube((q.x,q.y,-.26),q,.068,slate,'alloy')
def planet(x,y,z,rx,ry,rz,c,k=7,n=4,m='satin'):
    vs=[]
    for j in range(n+1):
        a=-pi*.5+pi*j/n
        for i in range(k):
            b=TW*(i+j*.33)/k
            vs.append((x+rx*cos(a)*cos(b),y+ry*cos(a)*sin(b),z+rz*sin(a)))
    fs=[]
    for j in range(n):
        for i in range(k):
            p=j*k+i;q=j*k+(i+1)%k
            fs.append((p+k,p,q+k) if j==0 else ((p,q,p+k) if j==n-1 else (p,q,q+k,p+k)))
    g.shape(vs,fs,c,m,smo=(n*k if n>4 else 0))
def podium(y):
    cyl(0,y,.002,.827,.007,iron,'alloy',48)
    cyl(0,y,.005,.800,.005,bronze,'alloy',48)
    ring(0,y,.009,.738,.035,brass,'filament',64)
    ring(0,y,.009,.557,.010,dark,'satin')
    ring(0,y,.009,.534,.013,brass,'alloy')
    for j in range(36):
        a=TW*j/36
        ring(0,y,.009,.589,.098 if j%3==0 else .047,brass if j%3 else white,'alloy',1,a,a+.027)
    # Inlaid swallow / broken compass rose.
    for s in S:
        pts=[(0.,y-.23,.010),(.47*s,y+.21,.010),(.12*s,y+.12,.010),(0.,y-.03,.010)]
        face(pts if s==1 else pts[::-1],white,'frost')
        pts=[(0,y-.45,.010),(.18*s,y-.11,.010),(0,y-.28,.010)]
        face(pts if s==1 else pts[::-1],dark)
    cyl(0,y+.245,.009,.055,.002,sand,'filament',18)
def slab(x,a,b,w,label='Floor'):
    d=b-a;y=(a+b)/2;edge=pal[1]
    box(x,y,-.3125,w,d,.615,pal[0],'satin',.045)
    hit(x,y,-.31,w,d,.62,label)
    face([(x-w*.5,a,0),(x+w*.5,a,0),(x+w*.5,b,0),(x-w*.5,b,0)],'FFFFFF','pave',rectuv(w/4,d/4,(x-w*.5)/4,a/4))
    box(x,y,-.665,w-.14,d-.16,.137,iron,'alloy',.047)
    for side in S:
        xx=x+side*(w*.5-.115)
        box(xx,y,-.041,.23,d-.015,.092,edge,'alloy')
        box(xx-side*.11,y,.004,.028,d-.023,.004,pal[2],'alloy')
        for k in range(int(d//4)+1):
            yy=a+.55+k*4
            if yy<b-.46:
                box(xx,yy,.008,.058,.81,.01,pal[2],lamp)
    for k in S:
        yy=y+k*(d*.5-.102)
        box(x,yy,.002,w-.54,.15,.006,slate,'alloy')
        for j in range(round(w/1.2)):
            xp=x+(j-(round(w/1.2)-1)*.5)*1.2
            box(xp,yy,.007,.74,.056,.005,pal[2],'alloy')
def hurdle(x,y,w,h=.91,over=False):
    if over:
        z=1.23
        box(x,y,z+.37,w,1.28,.74,pal[1],'alloy',.12,'Duck')
        for s in S:
            xx=x+s*(w*.5-.125)
            box(xx,y,.63,.24,1.15,1.26,iron,'alloy',.04,'Leg')
            box(xx,y-.58,.69,.13,.035,.91,pal[2],'filament')
        for k in range(5):box(x,y-.66,1.405+k*.115,w-.48,.068,.061,iron,'alloy')
        box(x,y-.682,1.285,w-.41,.07,.062,pal[2],'filament')
        return
    box(x,y,h*.5,w,.66,h,pal[1],'alloy',.068,'Vault')
    box(x,y,h*.5,w-.26,.705,h-.18,iron,'satin',.069)
    box(x,y,h-.062,w-.12,.722,.099,pal[2],'alloy',.047)
    for i in range(int((w-.44)/.56)):
        xp=x-w*.5+.37+i*.56
        beam((xp,y-.376,.20),(xp+.21,y-.376,h-.20),.083,pal[2],'alloy')
    for side in S:
        xx=x+side*(w*.5-.10)
        box(xx,y-.34,h*.53,.063,.074,h*.56,white,'frost')
def course():
    layer('Spine · level deck')
    if zone=='relay':
        # Two parallel evacuation routes. Crossing galleries always include the 6 interaction discs.
        slab(0,-13,51,10.4)
        for j in (1,2,3,4):
            a=40*j+11;b=a+18
            for s in S:
                x=s*3.26
                if (s>0)==(j%2==1):
                    slab(x,a,a+7.65,3.88,'East');slab(x,a+10.35,b,3.88,'East')
                else:
                    slab(x,a,b,3.88,'West')
                    hurdle(x+s*.37,a+8.2,2.58,.84,j in (2,4))
            slab(0,b,b+22 if j<4 else 213.,10.4)
        slab(0,223.8,255.,10.4)
        layer('Retract')
        slab(0,213.,223.8,10.4,'Retract')
        # Recessed split-deck rails travel with the storm leaf.
        for s in S:
            box(5.067*s,218.4,.144,.217,10.64,.299,iron,'alloy')
            box(5.067*s,218.4,.304,.087,10.6,.028,brass,'filament')
            hit(5.067*s,218.4,.155,.219,10.64,.31,'Retract')
            box(4.66*s,218.4,-.87,.74,10.8,.59,iron,'alloy')
            for j in range(7):
                yy=213.5+j*1.62
                box(4.61*s,yy,.008,.39,.136,.012,brass,'alloy')
                box(4.06*s,yy,.008,.39,.136,.012,brass,'alloy')
        layer('Portal · approach obstacles')
        hurdle(-1.87,19,5.65,.83)

    else:
        gaps={'silverline':[20,99,181,220],'glasssea':[20,60,140,180,220],'northbank':[]}[zone]
        start=-12.
        for j,y in enumerate(gaps):
            width=[2.64,2.77,2.91,2.73,3.04][j]
            slab(0,start,y-width*.5,10.4)
            slab((-1)**j*4.22,y-width*.5,y+width*.5,1.96,'Bypass')
            start=y+width*.5
        slab(0,start,251.12 if zone=='silverline' else 255,10.4)
        if zone=='silverline':
            hurdle(-2,54,5.45,.81);hurdle(1.57,65,6.2,.87,True)
            hurdle(-.78,140,7.32,.91)
        if zone=='glasssea':
            for s in S:
                xx=3.5*s;yy=100+s*2
                box(xx,yy,.582,3.23,1.37,1.16,'5C7BA5','polar',.165,'Push')
                for j in range(5):shard(xx+R(-1.2,1.2),yy,1.13,R(.21,.43),R(.37,1.4),s*.29)
                box(xx,yy-.697,.89,2.77,.089,.051,white,'frost')
        if zone=='northbank':
            bench(3.05,19,True);bench(-3.04,96,True);bench(-3.16,185,True)
    layer('Survey · call medallions')
    for a in range(40,241,40):podium(a)
def tide(level,extent=590):
    p=extent
    face([(-p,-p,level),(p,-p,level),(p,p,level),(-p,p,level)],'FFFFFF','tide',rectuv(27,27))
    for i in range(125):
        x=R(-165,165);y=R(-11,365)
        if zone=='glasssea' and abs(x)<7:continue
        box(x,y,level+.07,R(.65,8),R(.04,.21),.027,choice([white,ice,brass]),'alloy')
def wing(x,y,z,w,c):
    for s in S:
        face([(x,y,z),(x+w*.24*s,y+.22*w,z+.15*w),(x+w*s*.59,y,z+.056*w),(x+w*.17*s,y+.056*w,z+.09*w)],c,two=True)
def skyline(n=62):
    for j in range(n):
        s=choice(S);x=s*R(45,153);y=R(-70,349)
        w=R(9,28);d=R(12,27);h=R(-14,56)
        if zone=='silverline' and y>235:continue
        if zone=='silverline':h=R(-54,64)
        if zone=='glasssea':h=R(-7,22)
        if zone=='northbank':h=R(-4,22)
        if h<sea+1:continue
        box(x,y,(h+sea)*.5,w,d,h-sea,choice(pal[:2]+[slate,iron,ash]),'satin',R(.27,2.0))
        if zone=='northbank':far_windows(x,y,w,d,h,j)
        if j%3:box(x,y,h+1.5,w*.61,d*.61,3,pal[0])
        if j%4==0:
            cyl(x,y,h+6,.24,12,slate,n=6);cyl(x,y,h+12,.23,.33,brass,'filament',n=6)
def bench(x,y,solid=False):
    for s in S:
        xx=x+s*.94
        box(xx,y,.205,.105,.536,.41,iron,'alloy')
        beam((xx,y+.16,.21),(xx,y+.41,1.03),.07,iron,'alloy')
    for j in range(4):box(x,y+(j-1.5)*.127,.457,2.36,.115,.077,['B16E3B','D59256'][j%2],b=.024)
    for j in range(3):box(x,y+.31+j*.038,.672+j*.13,2.36,.074,.115,'C17E42',b=.021)
    if solid:hit(x,y,.52,2.36,.79,1.04,'Bench')
for file in ['silverline.inc','glasssea.inc','relay.inc','northbank.inc','end.inc']:
    f=BASE/file
    if f.exists():exec(compile(f.read_text('utf-8'),str(f),'exec'))
