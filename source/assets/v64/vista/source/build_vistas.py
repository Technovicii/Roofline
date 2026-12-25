"""Three Horizons | original ROOFLINE landscapes.
blender -b --factory-startup --python build_vistas.py -- [output path]
Numbers in metres; scripts use Y-up right-handed game space. UV.x is the
surface key, UV.y is a pigment multiplier. Two meshes per district, each
a single material. No physics surfaces, no lights baked into the exported GLB.
"""
import sys, bpy, random
from math import sin,cos,pi,exp,atan2,floor,sqrt,radians
from mathutils import Vector as V
from pathlib import Path
ROOT=Path(__file__).resolve().parent
OUT=Path(sys.argv[sys.argv.index('--')+1]).resolve() if '--' in sys.argv and sys.argv.index('--')+1<len(sys.argv) else ROOT.parent
OUT.mkdir(parents=True,exist_ok=True)
(OUT/'source').mkdir(exist_ok=True)
TAU=pi*2
N=380
UP=V((0,1,0))
X=V((1,0,0)); Z=V((0,0,1))
def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    mat=bpy.data.materials.new('Porcelain | material atlas')
    mat.diffuse_color=(.22,.29,.34,1)
    return mat
def export(name):
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'source'/(name+'.blend')))
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_normals=True,export_texcoords=True,export_cameras=False,export_lights=False,export_animations=False,export_yup=True,check_existing=False)
class Mesh:
    def __init__(self):
        self.p=[];self.f=[];self.uv=[]
    def face(self,key,*p,ink=.78):
        n=len(self.p)
        self.p.extend((x,-z,y) for x,y,z in p)
        self.f.append(tuple(range(n,n+len(p))))
        self.uv.extend([((.5+key)/10,1-ink)]*len(p))
    def put(self,name,mat):
        data=bpy.data.meshes.new(name)
        if name=='Faults':
            # A smooth face fan for each slope. Keep the skyline break sharp
            # and pigment class lettering discontinuous; never weld nearby
            # coordinates or collapse triangles. Indexed light variations stay
            # attached to the surface, including the cyclic longitude seam.
            remap={};colour=[];count=[];points=[];index=[]
            for j,(p,uv) in enumerate(zip(self.p,self.uv)):
                ridge=((j//6)%7 >= 5)
                key=(p,uv[0],ridge)
                if key not in remap:
                    remap[key]=len(points)
                    points.append(p);colour.append(0.);count.append(0)
                n=remap[key]
                colour[n]+=uv[1];count[n]+=1;index.append(n)
            faces=[tuple(index[k] for k in face) for face in self.f]
            self.uv=[(uv[0],colour[idx]/count[idx]) for uv,idx in zip(self.uv,index)]
            data.from_pydata(points,[],faces,shade_flat=False)
            data.polygons.foreach_set('use_smooth',[True]*len(faces))
            print('VIS_RELIEF',len(self.p),len(points),len(faces))
        else:
            data.from_pydata(self.p,[],self.f)
        data.update()
        uv=data.uv_layers.new(name='Porcelain')
        for corner,tex in zip(uv.data,self.uv): corner.uv=tex
        if hasattr(self,'occlusion'):
            shadow=data.uv_layers.new(name='Crown shade')
            for corner,co in zip(shadow.data,self.p):
                corner.uv=(self.occlusion.get(co,0.),1.)
        ob=bpy.data.objects.new(name,data);bpy.context.scene.collection.objects.link(ob)
        ob.data.materials.append(mat)
        print('VIS_MESH',name,sum(len(face)-2 for face in self.f))
        return ob
    def block(self,k,p,w,h,d,az=0,ink=.76):
        x=V((cos(az),0,sin(az)))*w/2;z=V((-sin(az),0,cos(az)))*d/2
        v=[V(p)+x*a+z*b for a,b in ((-1,-1),(-1,1),(1,1),(1,-1))]
        self.frustum(k,v,[q+UP*h for q in v],ink)
    def frustum(self,k,v,w,ink=.76):
        self.face(k,*w,ink=min(.99,ink*1.08));self.face(k,*v[::-1],ink=ink*.75)
        for j,c in enumerate(v):
            self.face(k,v[j-1],c,w[j],w[j-1],ink=ink)
    def strut(self,k,a,b,width,ink=.8):
        axis=(V(b)-V(a)).normalized()
        x=axis.cross(X if abs(axis.y)>.98 else UP).normalized()*width/2
        y=axis.cross(x).normalized()*width/2
        base=[x*u+y*v for u,v in ((-1,-1),(1,-1),(1,1),(-1,1))]
        self.frustum(k,[V(a)+q for q in base],[V(b)+q for q in base],ink)
    def shaft(self,k,a,r,h,t,n=7,ink=.76):
        ring=[V((cos(q*TAU/n),0,-sin(q*TAU/n))) for q in range(n)]
        self.frustum(k,[V(a)+r*q for q in ring],[V(a)+UP*h+t*q for q in ring],ink)
def horizon(a,layer,i):
    # Periodic ridges stay joined across the south seam. Peaks are not
    # rotating billboards: airborne cameras see their natural parallax.
    w=a+layer*1.63+.39*i
    ridge=.57+.22*sin(5*w)+.13*sin(13*w+.7)+.06*sin(29*w-.5)+.05*cos(55*w)+.029*sin(111*w)
    breakwater=0
    if i==0:
        ridge+=.3*exp(12*(cos(a-.4)-1))+.23*exp(15*(cos(a+1.1)-1))
        h=(53,111,164)[layer]*ridge
    elif i==1:
        ridge=max(.03,ridge-.14-.29*exp(5*(cos(a-.51)-1)))
        h=(24,59,110)[layer]*ridge
        breakwater=13*max(0,cos(7*w)-.23)
    else:
        ridge+=.25*exp(12*(cos(a-2.25)-1))
        h=(59,146,221)[layer]*ridge
    minr=(243,302,261)[i]/max(abs(cos(a)),abs(sin(a)))
    radius=max(minr,(248,420,590)[layer]+(0,70,6)[i])+12+6*sin(3*w)+5*cos(9*w)
    return radius,h-breakwater
def terrain(m,i):
    for layer in range(3):
        rows=[]
        for j in range(N):
            a=TAU*j/N
            rad,peak=horizon(a,layer,i)
            side=V((cos(a),0,sin(a)));ray=V((sin(a),0,-cos(a)))
            row=[]
            for n,(dr,t) in enumerate(((0,-.26),(3,.025),(12,.28),(28,.48),(50,.77),(68,1),(97,.52),(127,-.28))):
                y=min(-18,t*peak) if t<0 else t*peak+(0 if n==5 else sin(j*.75+n)*1.2)
                row.append(ray*(rad+dr)+UP*y+side*(sin(n*1.4+a*29)*1.5))
            rows.append(row)
        if layer==0:m.rim=rows
        for j,row in enumerate(rows):
            for n in range(7):
                key=(0,1,1,1,1,1,1)[n]
                if n in (4,5) and row[5].y>(130,200,109)[i]:key=2
                a,b,c,d=rows[j-1][n],row[n],row[n+1],rows[j-1][n+1]
                ink=.73+.07*cos(j*2.51+n*1.37)
                m.face(key,a,c,b,ink=ink);m.face(key,a,d,c,ink=ink*.96)
def forest_bed(m,p,height,lean,slope,shade,wind):
    """A low skirt of salt juniper. Its crown touches the lower pine lobe;
    its uneven hem follows the real slope tangent and tucks into the rock.
    No coplanar cards or transparent shadows at grazing angles."""
    x=V((p.z,0.,-p.x)).normalized()
    z=V((p.x,0.,p.z)).normalized()
    size=max(1.11,min(5.8,height*.421))
    # At the southern village leave the last whitewashed eaves and
    # retaining terrace free of the wider, downhill brush.
    if not wind and abs(p.z-275.)<11. and (abs(p.x-41.)<14. or abs(p.x+96.)<12.):
        size*=.43
    top=p+UP*min(3.2,.149*height+.38)+lean*.086+x*shade.uniform(-.24,.33)*size
    hcut=.30 if wind else .24
    rim=[]
    start=shade.random()*.86
    for j in range(5):
        a=start+TAU*(j+shade.uniform(-.19,.19))/5.
        shift=(x*cos(a)+z*.77*sin(a))*size*shade.uniform(.76,1.23)
        bury=shade.uniform(.21,.59)+size*hcut
        edge=p+shift+UP*(max(-2.75,min(2.15,slope.dot(shift)))-bury)
        rim.append(edge)
    for j in range(5):
        m.face(.35,rim[j-1],rim[j],top,ink=shade.uniform(.18,.52))

def canopy_shadow(base,trees,i):
    """Bake contact and a down-sun skirt into the existing terrain corners.
    The supplementary channel is scalar, not a runtime shadow map.
    A single shared vertex stays continuous across the longitude seam."""
    from mathutils.kdtree import KDTree
    if not trees:return
    kd=KDTree(len(trees))
    for j,(center,height) in enumerate(trees):kd.insert(center,j)
    kd.balance()
    sun=radians(-17. if i else 33.)
    cast=V((-sin(sun),0.,cos(sun)))
    weights={}
    # Terrain is three rings; keep the existing silhouette of the first
    # without tinting the two far ranges if their projections overlap.
    for coord in base.p[:N*7*6]:
        if coord in weights:continue
        x,z,y=coord
        v=V((x,y,-z))
        value=.0
        for _,idx,dist in kd.find_range(v,29.):
            at,h=trees[idx]
            dist=max(.1,dist)
            spread=min(7.1,max(2.8,h*.48))
            near=exp(-.65*(dist/spread)**2)
            vec=v-at
            length=vec.dot(cast)
            cross=max(.0,vec.length_squared-length**2)
            extra=exp(-.69*cross/(spread*spread)-.80*((length-.41*h)/max(h*.63,3.5))**2)
            value=1.-(1.-value)*(1.-min(.88,.66*near+.27*extra))
        weights[coord]=round(value*126.)/126.
    base.occlusion=weights

def shore_pine(m,p,scale,rng,coast,slope,shade):
    """Salt-sheared spruce. Three tilted lobes, no transparent foliage.
    Cross-sections are truly 3D; the distant canopy stays solid from below
    and from an airborne view. Base sinks into the sampled cliff mesh."""
    height=rng.uniform(4.7,10.2)*scale
    light=rng.uniform(.33,.87)
    wind=V((.76,0,.58))*(.104 if coast else -.082)
    lean=wind*height+V((rng.uniform(-.48,.48),0.,rng.uniform(-.47,.47)))*scale
    start=rng.uniform(-.3,1.2)
    # A stout trunk only where a bare trunk can be seen.
    forest_bed(m,p,height,lean,slope,shade,coast)
    if scale>.94:
        low=p-UP*2.36
        top=p+UP*(height*.51)+lean*.67
        m.face(.28,low-X*.25,low+X*.25,top+X*.16,top-X*.16,ink=.44)
        m.face(.28,low-Z*.24,low+Z*.24,top+Z*.14,top-Z*.14,ink=.48)
    for layer in range(3):
        shift=(.122,.365,.616)[layer]
        base=p+lean*shift+UP*(height*shift)
        if layer==0 and scale<=.94: base=p-UP*.83
        reach=(.57,.789,1.)[layer]
        tip=p+lean*reach+UP*(height*reach)
        if layer<2:
            tip+=V((cos(start+3.2*layer),0,sin(start+3.2*layer)))*height*shade.uniform(.028,.089)
        r=(.302,.219,.132)[layer]*height*rng.uniform(.76,1.26)
        rim=[]
        sides=5 if layer==0 else 4
        for side in range(sides):
            twig=rng if side<4 else shade
            a=start+layer*.79+(side+twig.uniform(-.099,.099))*TAU/sides
            rim.append(base+V((cos(a),twig.uniform(-.28,.25),sin(a)))*r*twig.uniform(.69,1.21))
        m.face(.43,*rim,ink=.245)
        for k in range(sides):
            twig=rng if k<4 else shade
            m.face(.43,rim[k-1],rim[k],tip,ink=light*(.67+layer*.17)*twig.uniform(.79,1.03))
    return height

def strand_rock(m,p,rng,scale):
    """Black schist at the feet of the windward pines. Use low asymmetric
    ledges, not repeated round pedestals. Every skirt ends below the tide."""
    outward=V((p.x,0.,p.z)).normalized()
    side=V((-outward.z,0.,outward.x))
    crest=rng.uniform(.98,3.65)*scale
    width=rng.uniform(4.13,8.86)*scale
    end=p-outward*rng.uniform(1.,4.5)
    bottom=[];top=[]
    for j in range(5):
        theta=TAU*(j+rng.uniform(-.18,.17))/5.
        r=side*cos(theta)*width*rng.uniform(.74,1.28)+outward*sin(theta)*width*rng.uniform(.37,.83)
        base=end+r*1.28
        base.y=-7.3
        rock=end+r*rng.uniform(.6,.98)+outward*1.47
        rock.y=crest*(.41+.48*sin(theta)+rng.uniform(-.18,.30))-.72
        bottom.append(base);top.append(rock)
    ridge=end+side*rng.uniform(-1.26,1.62)+outward*.7
    ridge.y=crest+.21
    for j in range(5):
        m.face(0,bottom[j],bottom[j-1],top[j-1],top[j],ink=rng.uniform(.225,.55))
        m.face(0,top[j],top[j-1],ridge,ink=rng.uniform(.44,.78))

def shore_pines(m,base,i):
    """Place new forests only on this district's existing first stone ring.
    Sample each p on the original a-c-b or a-d-c triangle, not its enclosing
    quad. The house and vessel clearances also include overhanging limbs."""
    rim=base.rim
    placement=[]
    shade=random.Random(6410160+i)
    def plane(j,u,v,tier):
        a,b=rim[j-1][tier],rim[j][tier]
        c,d=rim[j][tier+1],rim[j-1][tier+1]
        n=(c-a).cross((b if u>=v else d)-a)
        return V((-n.x/n.y,0.,-n.z/n.y)) if abs(n.y)>.0001 else V((0.,0.,0.))
    def point(j,u,v,tier):
        a,b=rim[j-1][tier],rim[j][tier]
        c,d=rim[j][tier+1],rim[j-1][tier+1]
        return (a*(1.-u)+b*(u-v)+c*v) if u>=v else (a*(1.-v)+c*u+d*(v-u))
    rng=random.Random(641207+i)
    count=0
    bank_count=0
    shelf_rng=random.Random(4120012)
    # Quiet gaps at village terraces / the western bridge. Use the lower
    # sheltered slopes behind the ridge at the whitewashed houses.
    groups=((-.937,-.762,-.38,-.085,.152,.451,.61,.875,1.392,1.708,2.518,2.982,3.488,4.345,4.703,5.087,-1.324,-1.293),
            (-1.152,-.965,-.856,-.699,-.575,-.477,-.373,-.216,-.092,.065,.188,.614,.814,.951,1.167,1.465,1.827,2.002,2.172,2.474,2.835,2.967,3.137,3.344,3.553,3.67,3.934,4.135))
    for pack,ang in enumerate(groups[i]):
        n=rng.randint(4,8) if i else rng.randint(3,6)
        crest=rng.uniform(.78,1.52) if i else rng.uniform(.95,1.45)
        for j in range(n):
            slot=(ang*N/TAU+(j-(n-1)*.5)*rng.uniform(.61,1.03))%N
            q=(1+floor(slot))%N
            t=2 if not i else int(rng.random()>.73)+1
            v=rng.uniform(.3,.99)
            if not i and pack>=16:
                # Lower edge of the western lake. Leave the pagoda and the
                # near roof readable when approaching along the shop alley.
                v=.26+.71*v
                if pack==17:t=1
            p=point(q,slot-floor(slot),v,t)
            slope=plane(q,slot-floor(slot),v,t)
            if i:
                if p.y<-.38:continue
                if p.x< -338. and abs(p.z-19.)<258.:continue
                # Keep silhouettes off boats and their sails.
                if any((p.x-314*sin(c*2.399))**2+(p.z+314*cos(c*2.399))**2<115. for c in range(13)):continue
                if any((p.x-x)**2+(p.z-z)**2<r*r for x,z,r in [(182,283,48),(-162,-308,53),(303,-65,39)]):continue
            else:
                if any(abs(atan2(sin(slot*TAU/N-x),cos(slot*TAU/N-x)))<.055 for x in [.31,-.63,1.54,3.82,4.86]):continue
            scale=crest*(.69+.38*sin(pi*j/(n-1)))*rng.uniform(.73,1.17)
            # A few tall stands rise above the salt cut; leave smaller
            # blue-green junipers tucked close to the taller trunks.
            scale*=((1.23+(.65 if j==n//2 else .24 if j%3 else .02)) if i else 1.23)
            if i and j in (n//2,0):
                foot=point(q,slot-floor(slot),.94,0)
                if -2.8<foot.y<2.1:
                    strand_rock(m,foot,shelf_rng,shelf_rng.uniform(.86,1.21))
                    bank_count+=1
            if not i and pack>=16:scale*=.84 if pack==16 else .62
            height=shore_pine(m,p,scale,rng,bool(i),slope,shade)
            placement.append((p,height))
            count+=1
    canopy_shadow(base,placement,i)
    print('PINES',i,count,'ROCKS',bank_count)

def site(a,index):
    r,h=horizon(a,0,index)
    return V((sin(a)*r,max(1.,.13*h),-cos(a)*r))
def pagoda(m,p,scale,tiers):
    # Raised foundation descends below the lowest water line.
    m.shaft(0,(p.x,-22,p.z),14*scale,p.y+22,8.5*scale)
    m.shaft(4,p,8*scale,3*scale,7*scale,8)
    p=p+UP*3*scale
    for j in range(tiers):
        r=(7-.56*j)*scale;dh=4.4*scale
        m.shaft(3,p,r*.68,dh,r*.65,8)
        m.shaft(9,p+UP*dh*.6,r*.69,.6*scale,r*.69,8)
        for k in range(8):
            b,c=(V((cos(t*pi/4),0,-sin(t*pi/4))) for t in (k,k+1))
            g=p+UP*dh
            m.face(5,g+b*r+UP*scale,g+(b+c)*.55*r,g+b*r*.38+UP*scale*2)
            m.face(5,g+(b+c)*.55*r,g+c*r+UP*scale,g+c*r*.38+UP*scale*2,g+b*r*.38+UP*scale*2)
        p=p+UP*(dh+1.5*scale)
    m.shaft(5,p,2.8*scale,4*scale,.65*scale,8)
    m.shaft(6,p+UP*scale*3,scale,5*scale,.13*scale)
def crown_bank(m,p,scale,rng,bush=False):
    """Windward canopy lobes; one trunk, no frustum cones or billboards."""
    h=rng.uniform(4.3,7.4)*scale
    r=rng.uniform(2.42,4.33)*scale
    tilt=V((rng.uniform(-1.4,.84),0.,rng.uniform(-.82,1.18)))*scale
    root=V((p.x,min(-6.,p.y-3.5),p.z))
    top=p+UP*(h*.65)+tilt*.63
    for axis in [X,Z]:
        m.face(0,root-axis*r*.129,root+axis*r*.129,top+axis*r*.069,top-axis*r*.069,ink=.23)
    seed=rng.uniform(0.,TAU)
    ink=rng.uniform(.314,.89)
    for lobe in range(2 if bush else 1):
        ray=V((cos(seed),0.,sin(seed)))
        mid=p+UP*(h*(.687-.218*lobe))+tilt+ray*lobe*r*.72
        radius=r*(1.-.293*lobe)
        summit=mid+UP*radius*.62+tilt*.65
        base=mid-UP*radius*.67-ray*lobe*r*.60
        rim=[]
        for j in range(5):
            a=seed+(j+rng.uniform(-.19,.19))*TAU/5.
            delta=V((cos(a),rng.uniform(-.197,.235),sin(a)))
            rim.append(mid+delta*radius*rng.uniform(.781,1.28))
        for j in range(5):
            # A .35 fractional enamel key distinguishes leaves in fold.gdshader;
            # the angular horizon lookup still reads the same dark topography.
            m.face(.35,base,rim[j],rim[j-1],ink=ink*.681)
            m.face(.35,rim[j-1],rim[j],summit,ink=ink*rng.uniform(.9,1.19))

def waterside(m,ang,setback,storeys,rng):
    """Whitewashed end walls, cut tile ridge, aprons tucked into the rock.
    Small offset buildings leave gaps between roofs rather than a continuous
    crenellated strip. Each has a single dark or warm opening per bay.
    """
    radius,peak=horizon(ang,0,0)
    axis=V((cos(ang),0,sin(ang)));back=V((sin(ang),0,-cos(ang)))
    p=back*(radius+setback)
    p.y=max(-1.1,peak*max(.014,.014*setback-.011))+rng.uniform(-.68,.95)
    half=rng.uniform(2.84,3.98)
    depth=rng.uniform(2.37,3.68)
    e=storeys*rng.uniform(2.737,3.17)
    def loc(x,y,z):return p+axis*x+UP*y+back*z
    def facing(k,x,y,w,h,z,ink=.81):
        m.face(k,loc(x-w/2,y,z),loc(x+w/2,y,z),loc(x+w/2,y+h,z),loc(x-w/2,y+h,z),ink=ink)
    # Rough exposed footings step outward to meet the water.
    ground=[];shore=[]
    for x,z in [(-1,-1),(-1,1),(1,1),(1,-1)]:
        ground.append(loc(x*(half+.41),.08,z*(depth+.47)))
        shore.append(loc(x*(half+rng.uniform(4.23,7.41)),-p.y-6.4,z*(depth+rng.uniform(3.97,7.55))))
    m.face(1,*ground,ink=.65)
    for j in range(4):m.face(0,shore[j-1],shore[j],ground[j],ground[j-1],ink=.41)
    pigment=rng.uniform(.472,.791)
    wall=4 if rng.random()>.091 else 3
    for s in (-1,1):
        k=half*s
        m.face(wall,loc(k,0.,depth),loc(k,0.,-depth),loc(k,e,-depth),loc(k,e,depth),ink=pigment*.93)
        facing(wall,0.,.0,half*2.,e,depth*s,pigment)
    # A real hip, not a triangular sheet without far-facing end caps.
    ledge=half+.604;flank=depth+.58
    hip=e+rng.uniform(1.231,2.347);ridge=half*rng.uniform(.412,.795)
    for s in (-1,1):
        a,b=loc(-ledge,e,s*flank),loc(ledge,e,s*flank)
        m.face(5,a,b,loc(ridge,hip,0.),loc(-ridge,hip,0.),ink=.79 if s==1 else .59)
        m.face(5,loc(ledge*s,e,flank),loc(ledge*s,e,-flank),loc(ridge*s,hip,0.),ink=.9)
    facing(3,0.,e-.23,ledge*2.,.23,-flank,.459)
    facing(5,0.,hip,ridge*2.+.58,.14,0.,.57)
    # A shaded balcony or a single offset lattice bay. No repeated pair
    # of eye-like squares on the front elevation.
    side=-1 if rng.random()<.5 else 1
    if storeys==2:
        facing(3,0.,e*.481,half*2.+.25,.179,-depth-.115,.48)
        facing(5,-.03,e*.506,half*2.+.21,.382,-depth-.18,.55)
        facing(5,.0,e*.625,half*1.75,.85,-depth-.085,.42)
        facing(9,.19*side,e*.656,half*1.12,.46,-depth-.116,.45)
        for j in (-1,0,1):facing(3,.142+j*.96,e*.621,.17,.95,-depth-.169,.52)
    else:
        facing(5,half*.36*side,e-1.99,2.92,1.22,-depth-.065,.37)
        facing(9 if rng.random()>.39 else 4,half*.405*side,e-1.733,1.51,.736,-depth-.103,.51)
        facing(3,half*.443*side,e-2.11,.217,1.41,-depth-.158,.374)
    facing(3,0.,.14,half*2.+.08,.467,-depth-.053,.409)
    facing(5,-half*.588*side,.12,1.275,2.12,-depth-.129,.47)
    if rng.random()<.219:m.block(4,loc(half*.384,e,.442),.619,hip-e+.211,.61,ang,.399)

def strand(m,angle,seed):
    """One sloped shore per hamlet, not a row of exposed pedestal columns."""
    rnd=random.Random(8833+seed)
    profiles=[]
    for j in range(20):
        t=j/19
        a=angle-.042+.342*t
        radius,peak=horizon(a,0,0)
        ray=V((sin(a),.0,-cos(a)))
        fraction=max(0.,sin(t*pi))**.58
        y=peak*rnd.uniform(.067,.123)*fraction
        # Lower, irregular beach darkens at the shallows.
        profiles.append([
            ray*(radius-rnd.uniform(9.4,15.4))-UP*5.22,
            ray*(radius-rnd.uniform(5.8,9.2))+UP*rnd.uniform(-2.96,-1.47),
            ray*(radius-rnd.uniform(.16,4.8))+UP*(y*.56-1.64+rnd.uniform(-.47,.53)),
            ray*(radius+rnd.uniform(.78,4.16))+UP*(y*.79-.77+rnd.uniform(-.43,.53)),
            ray*(radius+10.29)-UP*3.86])
    for j,row in enumerate(profiles[1:]):
        for u in range(4):
            pigment=rnd.uniform(.442,.697)
            # Each strip is continuous with the neighboring strip.
            m.face(1 if u==2 else 0,profiles[j][u],row[u],row[u+1],profiles[j][u+1],ink=pigment)
def village(m,rng):
    for a,n,s in ((.31,6,1.08),(-.63,3,.91),(1.54,4,1),(3.82,5,1.1),(4.86,4,.78)):
        pagoda(m,site(a,0),s,n)
    for i,a in enumerate((-.382,.611,1.902,2.836,3.391,5.095)):
        strand(m,a,i)
        for j in range(7):
            ang=a+j*.042+rng.uniform(-.004,.004)
            near=j in (0,1,4,6)
            setback=rng.uniform(2.,6.) if near else rng.uniform(8.,13.)
            if j==2 and i%2==0:
                crown_bank(m,site(ang,0),1.24,rng,True)
                continue
            waterside(m,ang,setback,1 if near and j!=4 else 2,rng)
            if j in (1,4,5):
                pt=site(ang+.021,0)
                pt.y*=.192
                crown_bank(m,pt,rng.uniform(.66,.97),rng,True)
    for j in range(69):
        a=rng.random()*TAU
        p=site(a,0);p.y*=.21
        crown_bank(m,p,rng.uniform(.77,1.36),rng,j%4==2)

def fringe(m,rng):
    """Approach-inaccessible willow banks, tied to the first existing ridge.
    14 coves x (6 fractured banks and 5 asymmetric crowns).
    No extra material, node, collision volume, emissive mark or level point.
    """
    for sector,head in enumerate((-.79,-.52,-.065,.102,.216,.409,.533,.967,1.28,1.76,2.62,3.24,4.61,5.91)):
        mid=1.04 if sector%3 else .86
        for j in range(6):
            a=head+.021*(j-2.5)
            r,h=horizon(a,0,0)
            t=V((cos(a),0,sin(a)));v=V((sin(a),0,-cos(a)))
            p=v*(r+1.-rng.uniform(2.,10.))
            size=(.83+.24*cos(j*.68-1.6))*mid
            # Irregular lower edge continues under the real -4 m surface.
            rim=[];base=[];ink=rng.uniform(.36,.94)
            for i in range(5):
                theta=TAU*(i+rng.uniform(-.22,.22))/5.
                edge=t*cos(theta)*rng.uniform(5.1,8.55)*size+v*sin(theta)*rng.uniform(4.6,9.4)
                base.append(p+edge*1.54-UP*10.)
                rim.append(p+edge+UP*rng.uniform(-2.35,1.48)*size)
            peak=p+UP*rng.uniform(1.82,4.80)*size+t*rng.uniform(-2.41,2.41)+v*2.4
            for i in range(5):
                m.face(0,base[i-1],base[i],rim[i],rim[i-1],ink=ink*.85)
                m.face(1,rim[i-1],rim[i],peak,ink=ink)
        for j in range(5):
            a=head+rng.uniform(-.07,.07)
            r,h=horizon(a,0,0)
            v=V((sin(a),0,-cos(a)))
            p=v*(r+rng.uniform(1.,8.));p.y=.05*h
            crown_bank(m,p,rng.uniform(.58,1.16)*mid,rng,j==1)
def ships(m,rng):
    # Western anchorage: two suspension towers and a span with draped stays.
    delta=V((-349,10,19));d=Z
    m.block(7,delta,9,2.2,485)
    for k in [-1,1]:
        seat=delta+d*k*113
        for s in (-1,1):
            m.block(6,seat+X*s*4.9-UP*30,3.4,91,6)
        for h in (7,29,50):m.block(6,seat+UP*h,12,3.8,5.9)
    for k in (-1,1):
        prev=None
        for j in range(-30,31):
            t=j/15
            h=11+47*(1-abs(abs(t)-1))**2
            pos=delta+d*t*113+X*4.9*k+UP*h
            if prev is not None:m.strut(7,prev,pos,.97)
            if j%2==0:m.strut(7,pos-UP*h,pos,.44)
            prev=pos
    for x,z,az,w in [(182,283,-.33,76),(-162,-308,.27,91),(303,-65,-1.05,61)]:
        p=V((x,-2.9,z));u=V((cos(az),0,sin(az)));v=V((-sin(az),0,cos(az)))
        m.block(7,p,w,6,13,az)
        m.block(6,p+UP*1.2,w+.45,1.7,13.8,az)
        for j in range(3):
            m.block(4,p-u*(.31*w)+UP*(6+3.1*j),15-2*j,3.1,11,az)
            m.block(9,p-u*(.31*w)+UP*(7.7+3.1*j),15.2-2*j,.8,11.3,az)
        m.block(5,p-u*(.31*w)+UP*15.3,2.8,7,3,az)
        for j in range(6):
            m.block(3+j%4,p+u*w*(.1*j-.13)+UP*6,w*.086,rng.uniform(2,8),10,az)
        m.strut(7,p+u*.35*w,p+u*.35*w+UP*19,.65)
    for j in range(13):
        a=j*2.399
        p=V((sin(a)*314,-2.4,-cos(a)*314))
        m.block(7,p,9,1.9,3,a)
        m.face(4,p+UP*2,p+UP*rng.uniform(10,17),p+V((cos(a),0,sin(a)))*6+UP*2)
def rail(m,rng):
    # Twenty-one vaulted bays follow a low curve across the lake. Every
    # support and deck shares its border with the next bay; no disconnected
    # braces, repeated floating steel decks or paper-thin waterline.
    def curve(j,y,depth):
        return V((j*26,y,279-12*cos(j*.24)+depth))
    for j in range(-10,11):
        # Elliptical soffit, masonry pier and projecting dressed-stone band.
        left=j-.5;right=j+.5
        profile=[(left,-12.),(left+.079,-12.),(left+.084,7.3),
                 (j-.363,12.15),(j-.222,15.71),(j,17.04),
                 (j+.222,15.71),(j+.363,12.15),(right-.084,7.3),
                 (right-.079,-12.),(right,-12.),(right,21.45),(left,21.45)]
        front=[curve(x,y,-5.) for x,y in profile]
        back=[curve(x,y,5.) for x,y in profile]
        # Triangulate the concave elevation in noncrossing columns instead
        # of turning the broad span into a single stretched ngon.
        for face in [front,back]:
            m.face(7,face[0],face[1],face[2],face[12],ink=.74)
            m.face(7,face[12],face[2],face[3],face[4],face[5],ink=.76)
            m.face(7,face[12],face[5],face[11],ink=.79)
            m.face(7,face[11],face[5],face[6],face[7],face[8],ink=.74)
            m.face(7,face[11],face[8],face[9],face[10],ink=.73)
        for t in range(1,9):
            m.face(5,front[t],front[t+1],back[t+1],back[t],ink=.53)
        m.face(7,front[12],front[11],back[11],back[12],ink=.72)
        # Copper string course; spaced warm panes refer to existing power.
        for depth in (-5.09,5.09):
            m.face(6,curve(left,19.85,depth),curve(right,19.85,depth),
                   curve(right,20.78,depth),curve(left,20.78,depth),ink=.89)
        m.face(9,curve(j-.065,18.61,-5.13),curve(j+.065,18.61,-5.13),
               curve(j+.065,19.46,-5.13),curve(j-.065,19.46,-5.13),ink=.94)
        if j in (-10,10):
            t=(12,0) if j==-10 else (10,11)
            m.face(7,front[t[0]],front[t[1]],back[t[1]],back[t[0]])
    for a in (.49,1.21,2.11,2.75,3.28,4.25,5.23,5.6):
        for j in range(10):
            ang=a+j*.039; p=site(ang,2)
            w=rng.uniform(9,20);h=rng.uniform(17,52)
            m.block(7 if j%3 else 4,(p.x,-16,p.z),w,h+16,16,ang,rng.uniform(.48,.9))
            m.block(6,(p.x,h,p.z),.69*w,5,12,ang)
            for k in range(j%4+1):
                m.block(8 if j%3 else 9,(p.x,h-4-3*k,p.z),w+.25,1,16.22,ang)
            if j%4==0:m.shaft(5,(p.x,h+4,p.z),2.2,8,.24)
if __name__=='__main__':
    for i,name in enumerate(('market','harbor','station')):
        if '--' in sys.argv and sys.argv.index('--')+2<len(sys.argv):
            if name!=sys.argv[sys.argv.index('--')+2]:continue
        mat=start();base=Mesh();detail=Mesh();terrain(base,i)
        (village,ships,rail)[i](detail,random.Random(6410+i))
        if i==0:fringe(detail,random.Random(648003))
        if i!=2:shore_pines(detail,base,i)
        base.put('Faults',mat);detail.put('Lanterns',mat)
        export(name)
