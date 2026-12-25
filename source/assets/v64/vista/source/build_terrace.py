"""ROOFLINE | Two shops on the west bank.
Coordinates in metres. Wall measurement is from the imported Market meshes.
Preserve both original northern leaves, all posts, downpipes and eaves.
The westernmost 2.3 metres of the north wall are reserved for the spool.
The curb strips and the rain channels belong to the street author.
"""
import sys,os
sys.dont_write_bytecode=True
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_vistas import *

# Palette IDs are stable across the source and the in-game material.
IRON,CREAM,TEA,JADE,INK,PAPER,RUSSET,HONEY,WOOD,PLUM,HAZE,GLOW,TERRACOTTA,LEAF,ROSE,SAFFRON,PLASTER,COBALT,GLASS,STONE,SLATE,MARBLE=range(22)
rng=random.Random(6443)
mat=start()
font=bpy.data.fonts.load(os.environ.get("ROOFLINE_FONT","/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc"))
pieces=[]
class Panel(Mesh):
    def __init__(self):
        super().__init__();self.coord=[]
    def face(self,key,*pts,ink=1.):
        super().face(key,*pts,ink=ink)
        self.uv[-len(pts):]=[((key+.5)/32,1.-ink)]*len(pts)
        # UV2 is metric, not per-face normalized. Stone has no hanging grain.
        y_axis=key not in (STONE,SLATE,MARBLE)
        for x,y,z in pts:
            u=(x+166.)*.312
            v=(y if y_axis else z+65.)*.312
            self.coord.append((u,1-v))
    def put(self,name,material):
        ob=super().put(name,material)
        uv=ob.data.uv_layers.new(name="Cut grain")
        for corner,key in zip(uv.data,self.coord):corner.uv=key
        pieces.append(ob)
    def inset(self,k,rim,centre,ink=1.):
        self.face(k,*centre,ink=ink)
        for i in range(4):
            self.face(k,rim[i-1],rim[i],centre[i],centre[i-1],ink=ink*[.76,.67,.82,.98][i])
    def slab(self,x1,z1,x2,z2,k):
        margin=.014;h=rng.uniform(.006,.0115)
        outline=[(x1,z1),(x1,z2),(x2,z2),(x2,z1)]
        edge=[V((x,-.005,z)) for x,z in outline]
        top=[V((x+(margin if x==x1 else -margin),h,z+(margin if z==z1 else -margin))) for x,z in outline]
        self.inset(k,edge,top,ink=rng.uniform(.79,1.))
class Shop(Panel):
    def __init__(self,x,z,side,cloth=False):
        super().__init__();self.x=x;self.z=z;self.side=side;self.cloth=cloth
        self.paint=PLUM if cloth else TEA
        self.azure=COBALT if cloth else JADE
        self.pale=SAFFRON if cloth else CREAM
    def location(self,x,y,d):return V((self.x+self.side*x,y,self.z+self.side*d))
    def panel(self,k,x,y,w,h,d,th=.0,ink=1.):
        def outline(level,bevel):
            return [self.location(x+i*(w*.5-bevel),y+j*(h*.5-bevel),level) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))]
        if th:
            bevel=min(th*.73,w*.204,h*.173)
            self.inset(k,outline(d-th,0.),outline(d,bevel),ink=ink)
        else:self.face(k,*outline(d,0),ink=ink)
    def brush(self,k,a,b,w,d,ink=1.):
        v=V((b[0]-a[0],b[1]-a[1]));r=V((-v.y,v.x)).normalized()*w*.5
        self.face(k,*[self.location(*(V(p)+r*t),d) for p,t in ((a,1),(a,-1),(b,-1),(b,1))],ink=ink)
    def roundel(self,k,x,y,r,d,h=None,n=14):
        h=h or r
        self.face(k,*[self.location(x+r*cos(TAU*j/n),y+h*sin(TAU*j/n),d) for j in range(n)])
    def arc(self,k,x,y,r,d,w=.019,n=16):
        def loc(j,b):return self.location(x+cos(j*TAU/n)*b,y+sin(j*TAU/n)*b,d)
        for j in range(n):self.face(k,loc(j,r),loc(j+1,r),loc(j+1,r-w),loc(j,r-w),ink=.85+.15*cos(TAU*j/n))
    def title(self,text,x,y,width,height,d):
        curve=bpy.data.curves.new('Shop press','FONT');curve.font=font;curve.body=text
        curve.resolution_u=2;curve.fill_mode='FRONT'
        obj=bpy.data.objects.new('Shop press',curve);bpy.context.scene.collection.objects.link(obj)
        data=obj.to_mesh();pts=[v.co for v in data.vertices]
        minx=min(v.x for v in pts);miny=min(v.y for v in pts)
        dx=max(v.x for v in pts)-minx;dy=max(v.y for v in pts)-miny
        s=min(width/dx,height/dy)
        for poly in data.polygons:
            self.face(CREAM,*[self.location(x+s*(pts[j].x-minx-dx*.5),y+s*(pts[j].y-miny-dy*.5),d) for j in poly.vertices])
        obj.to_mesh_clear();bpy.data.objects.remove(obj,do_unlink=True);bpy.data.curves.remove(curve)
    def badge(self,x,y,k,d,r):
        self.arc(k,x,y,r,d,.021)
        if self.cloth:
            for side in (-1,1):
                self.brush(k,(x-side*r*.69,y),(x,y+side*r*.54),r*.149,d)
                self.brush(k,(x+side*r*.69,y),(x,y+side*r*.54),r*.149,d)
            self.roundel(k,x,y,r*.32,d,r*.18,10)
        else:
            for i in range(5):
                theta=i*TAU/5+pi*.5
                self.roundel(k,x+r*.457*cos(theta),y+r*.457*sin(theta),r*.208,d,n=7)
            self.roundel(k,x,y,r*.147,d,n=7)
    def pillar(self,x):
        self.panel(INK,x,1.501,.194,3.003,.066)
        self.panel(self.paint,x,1.635,.151,2.79,.093,.019)
        for y,h in [(.25,.176),(.42,.049),(2.47,.083),(2.531,.044),(2.973,.083)]:
            self.panel(HONEY,x,y,.177,h,.099,.006)
        self.panel(IRON,x,.112,.20,.228,.097,.01)
    def banner(self,x,y,w,title):
        self.panel(INK,x,y-.021,w+.04,.568,.074)
        self.panel(self.paint,x,y,w,.527,.084,.01)
        for side in (-1,1):
            self.panel(HONEY,x,y+side*.219,w-.082,.015,.088)
            self.panel(HONEY,x+side*(w*.5-.057),y,.016,.446,.088)
            self.badge(x+side*(w*.5-.291),y,HONEY,.091,.146)
        self.title(title,x,y,w-.989,.302,.094)
    def door(self,x,w):
        self.panel(INK,x,1.534,w,2.917,.049)
        for side in [-1,1]:
            a=x+side*w*.251
            self.panel(WOOD,a,1.32,w*.491,2.346,.064,.011)
            self.panel(PLUM,a,.689,w*.377,.755,.078,.009)
            self.panel(RUSSET,a,.689,w*.345,.666,.081)
            self.panel(INK,a,1.951,w*.419,.856,.074)
            self.panel(HAZE,a,1.951,w*.372,.812,.078)
            for j in [-1,0,1]:
                self.panel(WOOD,a+w*.097*j,1.951,.029,.813,.083)
            for y in [1.72,2.117]:
                self.panel(WOOD,a,y,w*.384,.026,.083)
            for y in [.365,1.38,2.42]:
                self.panel(IRON,a+w*.166*side,y,.391,.103,.081,.004)
                self.roundel(HONEY,a+w*.119*side,y,.019,.085,n=7)
            b=x+side*.155
            self.roundel(INK,b,1.218,.119,.082)
            self.roundel(HONEY,b,1.218,.093,.086)
            self.roundel(RUSSET,b,1.218,.064,.088)
            self.arc(IRON,b,1.123,.079,.095,.023)
            self.roundel(HONEY,b,1.207,.028,.101,n=9)
            self.badge(a,.69,HONEY,.088,.196)
        self.panel(HONEY,x,.157,w,.074,.087,.012)
        self.panel(WOOD,x,.053,w,.109,.07,.01,ink=.7)
    def flowers(self,x,y,w,idx):
        for j in range(3):
            pos=x+(j-1)*w*.28
            base=y+.13
            r=rng.uniform(.083,.116)
            for a in (-1.,1.):
                end=(pos+a*.137,y+rng.uniform(.39,.72))
                self.brush(LEAF,(pos,base),end,.018,.058)
                self.roundel(LEAF,pos+a*.106,y+.276,.089,.056,.038,n=7)
                for z in range(4):
                    ang=TAU*z/4.
                    self.roundel([ROSE,SAFFRON,PAPER][(idx+j)%3],end[0]+r*.535*cos(ang),end[1]+r*.535*sin(ang),r*.517,.059,n=6)
                self.roundel(HONEY,*end,r*.31,.062,n=6)
            self.panel(TERRACOTTA,pos,base,.247,.208,.069,.009)
            self.panel(PLUM,pos+.092,base,.024,.181,.070,ink=.84)
            self.panel(TERRACOTTA,pos-.079,base,.036,.186,.071,ink=.944)
            self.panel(HONEY,pos,base-.021,.223,.016,.071,ink=.793)
            self.panel(CREAM,pos,base+.101,.263,.042,.074)
    def bolts(self,x,y,w,idx):
        for j in range(7):
            px=x+(j-3)*w*.119
            h=.549+rng.uniform(-.095,.25)
            k=[RUSSET,COBALT,CREAM,JADE,ROSE,HAZE,SAFFRON][(idx+j)%7]
            self.panel(k,px,y+h*.5,w*.109,h,.064,.01)
            self.panel(WOOD,px,y+h+.033,.076,.065,.06)
            for t in [.103,.278]:self.panel(HONEY,px,y+t,w*.109,.022,.067)
            self.panel(k,px+w*.031,y+h*.5,w*.022,h*.938,.065,ink=.764)
    def sash(self,x,w,idx):
        # Recessed glass and shop-specific, cut-paper displays behind it.
        self.panel(INK,x,1.548,w,2.96,.043)
        self.panel(self.paint,x,1.372,w-.113,2.243,.053)
        self.panel(GLASS,x,1.693,w-.261,1.413,.055)
        # The brightest reflections stay at the top of the painted glass.
        self.panel(HAZE,x,1.837,w-.31,.054,.056,ink=.694)
        for side in (-1,1):
            vx=x+side*w*.312
            self.brush(HAZE,(vx-.172,1.636),(vx+.137,1.854),.023,.0563,ink=.764)
            self.brush(HAZE,(vx-.093,1.668),(vx+.16,1.854),.012,.0566,ink=.691)
        self.panel(INK,x,1.103,w-.278,.079,.057,ink=.479)
        self.panel(HAZE if idx%2 else GLOW,x,2.215,w-.291,.267,.058)
        self.panel(WOOD,x,1.906,w-.171,.084,.077,.021)
        self.panel(WOOD,x,.973,w-.153,.144,.079,.016)
        self.panel(WOOD,x,2.437,w-.092,.096,.078,.011)
        self.panel(HONEY,x,1.021,w-.133,.026,.082)
        span=w-.373
        for j in range(1,6):self.panel(WOOD,x+span*(j-3)/6.,2.168,.036,.456,.078)
        for j in (-1,1):
            self.panel(self.azure,x+j*w*.224,.617,w*.412,.49,.071,.014)
            self.panel(WOOD,x+j*w*.224,.621,w*.384,.396,.074,.009)
            self.panel(self.paint,x+j*w*.224,.621,w*.337,.291,.076)
            self.panel(WOOD,x+j*(span*.49),1.643,.047,1.413,.078,.009)
            self.panel(WOOD,x+j*span*.162,1.447,.041,.809,.079,.009)
        self.panel(IRON,x,.258,w-.066,.108,.077,.01)
        self.panel(WOOD,x,.115,w-.055,.189,.054,.009,ink=.593)
        if self.cloth:self.bolts(x,1.052,span,idx)
        else:self.flowers(x,1.052,span,idx)
        for j in range(6):
            px=x+(j-2.5)*(w-.104)/6.
            self.panel(self.azure if j%2 else self.paint,px,2.732,(w-.125)/6.,.403,.067)
            if j in (1,4):self.badge(px,2.739,self.pale,.075,.135)
    def segment(self,a,b,count,start):
        width=(b-a)/count
        for j in range(count):self.sash(a+(j+.5)*width,width,j+start)
        for j in range(count+1):self.pillar(a+j*width)
    def build(self):
        if self.cloth:
            self.segment(-6.87,-1.31,2,2);self.segment(1.31,6.87,2,0)
            self.door(.0,2.476)
            self.banner(.0,2.732,2.37,"渡 口 织 房")
            self.put("Loom | 03",mat)
        else:
            self.segment(-5.88,.103,2,1);self.segment(3.544,5.548,1,3)
            # Preserve the district artist's original brass handrails and
            # paired northern doors. The crest is over their display window.
            self.banner(-1.375,2.732,2.66,"西 堤 花 行")
            self.panel(INK,1.81,.268,3.23,.534,.044)
            self.panel(WOOD,1.81,.525,3.213,.066,.078,.022,ink=.796)
            for side in (-1,1):
                self.panel(TEA,1.81+side*1.477,1.721,.108,2.773,.077,.014)
                self.badge(1.81+side*1.477,2.774,HONEY,.083,.112)
            self.put("Greenhouse | 02",mat)

def paving():
    p=Panel()
    left=-174.8;right=-160.12
    for j in range(9):
        a=left;z=-66.58+(4.16/9)*j
        while a<right-.03:
            l=rng.uniform(.944,1.491) if a!=left or j%2==0 else rng.uniform(.505,.87)
            b=min(right,a+l)
            if right-b<.471:b=right
            clr=MARBLE if not j%8 else SLATE
            if j%8 and rng.random()<.78:clr=STONE
            p.slab(a+.005,z+.004,b-.005,z+4.16/9-.004,clr)
            a=b
    p.put("Paving | 01",mat)

Shop(-166.15,-67.055,1).build()
Shop(-167.5,-61.945,-1,True).build()
paving()
for ob in pieces:
    vs=[u.co for u in ob.data.vertices]
    a=[min(v[j] for v in vs) for j in range(3)]
    b=[max(v[j] for v in vs) for j in range(3)]
    print("RANGE",ob.name,"X",a[0],b[0],"Y",a[2],b[2],"Z",-b[1],-a[1])
    ob.select_set(True)
# Keep the three pieces separately editable; the run-time GLB is one surface.
name="west_terrace"
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'source'/(name+'.blend')))
bpy.context.view_layer.objects.active=pieces[0]
bpy.ops.object.join()
bpy.context.view_layer.objects.active.name="WestFacade"
bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_normals=True,export_texcoords=True,export_cameras=False,export_lights=False,export_animations=False,export_yup=True,check_existing=False)
