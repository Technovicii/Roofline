"""West and North islands. An additional physical HLOD ring, not a sky card.
Uses V6.4's own 'fold' shader, including its warm reply state. No ownership
of sky/lights. Maximum accessible map coordinate is 182. Every placement
centre is surveyed outside +/-225 along at least one horizontal component.
"""
RIDGE_STONE='3939584'; GROVE='4629d75'; PINE='42b5851'; BARK='0574232'
MILK='3e1cc99'; REDWOOD='4ab5031'; TUSK='2e3aa56'; WATER_TILE='4315164'; REPLY='7ffdb8b'
KEYS={RIDGE_STONE:1.,GROVE:.35,PINE:.441,BARK:.255,MILK:4.,REDWOOD:3.,TUSK:6.,WATER_TILE:5.,REPLY:9.}
class Ridge(Part):
    def __init__(self,label,grade=1,cell=214):
        super().__init__('Ridge'+label,0,cell,grade)
    def shell(self,pts,fs,c,shade=1.):
        offset=len(self.v)
        self.v.extend([self.base+self.q@pt for pt in pts])
        for f in fs:
            face,mat,ao=(f if type(f[0]) in (list,tuple,range) else (f,c,1.))
            self.f.append(tuple(offset+i for i in face))
            if isinstance(ao,(float,int)):ao=[ao]*len(face)
            shade1=R.uniform(.923,1.)*shade
            for x in ao:
                # A 1/20th bias matches the old enamel-key selector exactly.
                self.uv.append(((KEYS[mat]+.5)*.1,1.-max(.01,min(.999,x*shade1))))
                self.co.append((.67,.68,.65,1.))
    def finish(self):
        super().finish()
        self.ob['MaterialRuntime']='Inherited: Porcelain horizon; UV.x = key, UV.y = pigment.'
def ridge_put(key,pt,q=I,scale=(1,1,1)):
    assert max(abs(pt[0]),abs(pt[1]))>225,(key,pt)
    put('Ridge'+key,pt,q,scale)
# Match original lower terrain triangles exactly, including the skewed shore
# offsets; a bilinear interpolation here would create conspicuous floating trees.
def coast(a,layer=0):
    u=a+layer*1.63
    h=.57+.22*sin(5*u)+.13*sin(13*u+.7)+.06*sin(29*u-.5)+.05*cos(55*u)+.029*sin(111*u)
    h+=.3*math.exp(12*(cos(a-.4)-1))+.23*math.exp(15*(cos(a+1.1)-1))
    h*=(53,111,164)[layer]
    radius=max(243/max(abs(cos(a)),abs(sin(a))),(248,420,590)[layer])+12+6*sin(3*u)+5*cos(9*u)
    return radius,h
def terrain_rims():
    out=[]
    for layer in (0,1):
        rows=[]
        for j in range(380):
            a=j*tau/380; radius,h=coast(a,layer)
            side=V((cos(a),-sin(a),0));ray=V((sin(a),cos(a),0))
            row=[]
            for i,(dist,t) in enumerate(((0,-.26),(3,.025),(12,.28),(28,.48),(50,.77),(68,1),(97,.52),(127,-.28))):
                z=min(-18.,t*h) if t<0 else t*h+(0 if i==5 else sin(j*.75+i)*1.2)
                row.append(ray*(radius+dist)+Z*z+side*(sin(i*1.4+a*29)*1.5))
            rows.append(row)
        out.append(rows)
    return out
rims=terrain_rims()
def site_sample(az,t,layer=0):
    k=(az%tau)*380/tau;i=floor(k)
    u=k-i;n=floor(t);v=t-n
    edge=rims[layer]
    a,b,c,d=edge[i][n],edge[(i+1)%380][n],edge[(i+1)%380][n+1],edge[i][n+1]
    return a*(1.-u)+b*(u-v)+c*v if u>=v else a*(1.-v)+c*u+d*(v-u)
def temple():
    p=Ridge('Eave',0)
    # Unit radius. Each radial ring maps onto the old octagonal cast roofs.
    for i in range(8):
        j=tau*i/8;k=tau*(i+1)/8
        u=V((cos(j),sin(j),0));v=V((cos(k),sin(k),0));m=(u+v)*.55
        a=u+Z;b=m;c=v+Z
        p.quad(a,b,b-Z*.397,a-Z*.397,REDWOOD,(1.,.83,.42,.45))
        p.quad(b,c,c-Z*.397,b-Z*.397,REDWOOD,(.83,1.,.45,.42))
        p.quad(a+Z*.08,b+Z*.08,b-Z*.124,a-Z*.124,TUSK,.94)
        p.quad(b+Z*.08,c+Z*.08,c-Z*.124,b-Z*.124,TUSK,.94)
        p.quad(.692*u-Z*3.238,.692*v-Z*3.238,.692*v-Z*1.927,.692*u-Z*1.927,WATER_TILE,.34)
        for d in (.13,.52):
            s=.698*u.lerp(v,d);e=.698*u.lerp(v,d+.274)
            p.quad(s-Z*2.913,e-Z*2.913,e-Z*2.034,s-Z*2.034,MILK,.73)
        p.quad(.712*u-Z*3.976,.712*v-Z*3.976,.712*v-Z*3.34,.712*u-Z*3.34,WATER_TILE,.69)
        a1=u*.72; b1=v*.72
        p.quad(a1-Z*4.035,b1-Z*4.035,b1-Z*3.852,a1-Z*3.852,TUSK,.93)
        a2=u*.591+v*.093
        p.quad(u*.697-Z*.195,a2-Z*.195,a2-Z*3.49,u*.697-Z*3.49,REDWOOD,.68)
        p.quad(u+Z*.64,u*.925+Z*.41,u*.925+Z*1.391,u+Z*1.97,WATER_TILE,.91)
    p.finish()
    p=Ridge('TempleFoot',1)
    for i in range(8):
        p.at((0.,0.,0.),rz(i*pi/4))
        p.box(0,-7.326,1.457,5.829,.345,1.865,REDWOOD)
        p.box(0,-7.573,2.646,6.074,.387,.467,WATER_TILE)
        p.box(0,-7.619,.377,6.397,.471,.341,RIDGE_STONE)
        for s in (-1,1):
            p.panel(1.229*s,-7.548,1.441,1.427,1.263,WATER_TILE)
            p.panel(1.229*s,-7.567,1.631,.876,.644,REPLY)
    p.finish()
    for ang,tiers,size in ((.31,6,1.08),(-.63,3,.91),(1.54,4,1.),(3.82,5,1.1),(4.86,4,.78)):
        r,h=coast(ang);p0=V((r*sin(ang),r*cos(ang),max(1.,.13*h)))
        ridge_put('TempleFoot',p0,I,(size,size,size))
        for j in range(tiers):
            rr=(7-.56*j)*size
            ridge_put('Eave',p0+Z*size*(7.4+5.9*j),I,(rr,rr,size))
temple()
def winter_larch():
    # Opaque twig lobes built around an asymmetric treetop. No cross cards.
    for index,name in enumerate(('Fir','Cypress','Juniper')):
        p=Ridge(name,1 if name!='Juniper' else 2,205)
        p.lathe((0,0,0),[(-1.38,.211),(.81,.171),(5.7,.084)],BARK,4,caps=False,shade=.47)
        def tuft(x,y,base,r,height,n,color,lean):
            seed=R.uniform(0,tau);apex=V((x,y,base+height))+lean
            toe=V((x,y,base-r*.29))
            ring=[]
            for j in range(n):
                a=seed+tau/n*(j+R.uniform(-.136,.18))
                size=r*R.uniform(.694,1.187)
                ring.append(V((x+size*cos(a),y+size*sin(a),base+R.uniform(-.174,.11)*r)))
            for j in range(n):
                shade=R.uniform(.361,.776)
                p.face([toe,ring[j],ring[j-1]],color,(.208,.37,.392),.679)
                p.face([ring[j-1],ring[j],apex],color,(shade,shade*.84,R.uniform(.741,.999)))
        if index==0:
            for j in range(4):
                tuft(j*.134,j*-.056,.741+1.301*j,2.722-.461*j,3.192+(j==3)*.771,7,PINE,V((.345,.11,0)))
            tuft(-.896,.347,1.2,1.528,3.737,6,GROVE,V((-.231,.27,0)))
        elif index==1:
            for j in range(3):
                tuft(j*-.147,.268*j,1.22+1.83*j,1.548-.212*j,4.986,6,PINE if j==2 else GROVE,V((-.22,.255,0)))
            tuft(.816,.19,1.947,1.03,3.276,5,GROVE,V((.52,.135,0)))
        else:
            for x,y,r,h in ((.172,.296,2.27,2.55),(-.81,.44,2.151,2.138),(1.145,-.521,1.82,2.256)):
                tuft(x,y,1.119,r,h,6,GROVE,V((.311,.116,0.)))
        p.finish()
winter_larch()
def hamlets():
    # A bank, detached boathouse and multi-storey counting house. Deliberate
    # gaps in each group keep long mountain slopes visible between the roofs.
    for style,label in enumerate(('Seawall','ShoreHouse','CuringLoft')):
        p=Ridge(label,0 if style==0 else 1,205)
        def footing(w,d,b):
            ring=[]
            for i in range(9):
                a=tau/9*i;s=R.uniform(.972,1.26)
                ring.append(V((s*cos(a)*w,s*sin(a)*d,b+R.uniform(-.33,.02))))
            for i,u in enumerate(ring):
                v=ring[i-1];lo=u*1.271-Z*7.832;rear=v*1.201-Z*7.938
                p.face([u,v,lo],RIDGE_STONE,(.625,.44,.193))
                p.face([v,rear,lo],RIDGE_STONE,.413)
                p.face([v,u,V((0.,0.,b-.022))],RIDGE_STONE,.63)
        if style==0:
            footing(5.984,5.373,.173)
        else:
            B=p.box;w=3.861 if style==1 else 4.844;d=2.98 if style==1 else 3.437;h=3.243 if style==1 else 6.588
            B(0,0,-3.48,w*2.3,d*2.31,7.47,RIDGE_STONE)
            B(0,0,h*.5,w*2,d*2,h,MILK if style==1 else REDWOOD,shade=.719)
            low=h;hi=h+2.061
            for s in (-1,1):
                a=(w+.64)*s;b=(d+.62)*s
                p.face([(-w-.64,b,h),(w+.64,b,h),(.714*w,0.,hi),(-.714*w,0.,hi)],WATER_TILE,.729)
                p.face([(a,-d-.62,h),(a,d+.62,h),(.714*w*s,0.,hi)],WATER_TILE,.79)
                B(0,b,h-.061,w*2+1.373,.272,.23,WATER_TILE)
                B(a,0,h-.061,.246,d*2+1.24,.23,REDWOOD)
                B(s*(w-.036),-d,h*.5,.262,.262,h,REDWOOD)
            B(0,0,hi,.714*w*2+.483,.234,.238,WATER_TILE)
            p.panel(w*.476,-d-.022,1.35,w*.546,2.298,WATER_TILE)
            p.panel(-w*.256,-d-.019,1.56,w*.768,1.502,WATER_TILE)
            p.panel(-w*.294,-d-.041,1.649,w*.514,.915,REPLY if style==2 else MILK)
            B(0,-d-.112,.492,2*w,.257,.371,REDWOOD)
            if style==2:
                B(0,-d-.79,3.415,2*w+.991,1.96,.231,WATER_TILE)
                B(0,-d-.342,5.036,1.92*w,.723,2.06,MILK)
                for j in (-1,0,1):
                    p.panel(j*2.691,-d-.739,5.096,2.36,1.457,WATER_TILE)
                    p.panel(j*2.691,-d-.776,5.116,1.918,.917,REPLY if j==0 else REDWOOD)
                    B(j*2.916,-d-1.34,4.763,.174,.192,2.783,REDWOOD)
                B(0.,-d-1.408,4.139,w*2,.133,.119,REDWOOD)
                B(0.,-d-.967,6.282,w*2+.974,1.599,.233,WATER_TILE,q=rx(.159))
            B(.6*w,0.,h+1.134,.621,.66,3.156,RIDGE_STONE)
        p.finish()
hamlets()
# Exact old village foundations; mirror its seed and draws. No changes to or
# dependencies on earlier files at play time. A continuous stone skirt meets
# the water; this matters in the oblique view from the salt tower.
def settle():
    rng=random.Random(6410)
    helper=(ROOT/'assets/v64/vista/source/build_vistas.py').read_text(encoding='utf-8')
    import ast
    body=[fn for fn in ast.parse(helper).body if isinstance(fn,ast.FunctionDef) and fn.name in ('horizon','waterside','crown_bank','site')]
    # Controlled re-evaluation of the project's four legacy survey functions.
    # Coordinates are also in the layout. None of these tools ship as code.
    env=dict(V=V,X=X,Z=Z,UP=V((0,1,0)),TAU=tau,cos=cos,sin=sin,exp=math.exp)
    exec(compile(ast.Module(body=body,type_ignores=[]),'original_terraces','exec'),env)
    class Counter:
        def face(self,*a,**kw):
            if a[0]==1 and len(a)==5:
                pt=sum(a[1:],V((0,0,0)))/4
                ridge_put('Seawall',(pt.x,-pt.z,pt.y-.394),rz(-self.ang),(1.053,1.,1.))
        def block(self,*a,**kw):pass
    m=Counter()
    for i,a in enumerate((-.382,.611,1.902,2.836,3.391,5.095)):
        for j in range(7):
            ang=a+j*.042+rng.uniform(-.004,.004)
            near=j in (0,1,4,6);setback=rng.uniform(2.,6.) if near else rng.uniform(8.,13.)
            if j==2 and i%2==0:
                env['crown_bank'](m,env['site'](ang,0),1.24,rng,True)
                continue
            m.ang=ang
            env['waterside'](m,ang,setback,1 if near and j!=4 else 2,rng)
            if j in (1,4,5): env['crown_bank'](m,env['site'](ang+.021,0),rng.uniform(.77,.97),rng,True)
settle()
def new_gardens():
    rng=random.Random(774891)
    hamlet=[]
    # Staggered fish-drying houses and store rooms set back from the water.
    for angle,count in [(-.402,6),(-.082,5),(.104,7),(.358,4),(.656,8),(.923,4),(1.437,5),(1.832,6),(2.213,5),(2.938,7),
                         (3.411,6),(3.718,5),(4.351,5),(4.722,3),(5.147,6),(5.813,4)]:
        for j in range(count):
            az=angle+.037*j+rng.uniform(-.004,.004)
            t=rng.uniform(2.451,3.23) if j%2 else rng.uniform(2.,2.45)
            pt=site_sample(az,t)
            if any((pt-p).length<10 for p in hamlet):continue
            hamlet.append(pt)
            q=rz(-az+rng.uniform(-.159,.159))
            size=rng.uniform(.741,1.167)
            scale=(size,size*rng.uniform(.86,1.146),rng.uniform(.874,1.077))
            ridge_put('Seawall',pt-.329*Z,q,(size*1.24,size*1.261,1.56))
            ridge_put('CuringLoft' if rng.random()<.403 else 'ShoreHouse',pt,q,scale)
            for i in range(rng.randint(2,5)):
                a=az+rng.choice((-1,1))*(.018+i*.004)
                t1=max(1.39,t+rng.uniform(-.671,.162))
                u=site_sample(a,t1)
                width=rng.uniform(.74,1.37)
                ridge_put('Juniper' if i else 'Cypress',u-Z*.277,rz(a+2.46*i),(width,width,rng.uniform(.721,1.396)))
    starts=[]
    for layer in (0,1):
        groups=78 if layer==0 else 39
        for patch in range(groups):
            az0=(patch+rng.random())*tau/groups
            t0=rng.uniform(1.62,4.87) if layer==0 else rng.uniform(3.74,4.931)
            n=rng.randint(7,19) if layer==0 else rng.randint(9,14)
            # Leave a high, more exposed shoulder every few ridges.
            if t0>4.48 and patch%5==1:continue
            for _ in range(n):
                az=az0+rng.uniform(-.086,.086)
                t=max(1.463,min(5.14,t0+rng.uniform(-.537,.603)))
                pt=site_sample(az,t,layer)
                if layer==0 and any((pt-p).length<5.82 for p in hamlet):continue
                if any((pt-p).length<2.079 for p in starts[-36:]):continue
                starts.append(pt)
                size=rng.uniform(.565,1.438)*(1.156 if layer else 1.)
                kind='Fir' if rng.random()<.72 else 'Cypress'
                ridge_put(kind,pt-.168*Z,rz(rng.uniform(0,tau)),(size,.876*size,size*rng.uniform(.657,1.222)))
                if not layer and rng.random()<.39:
                    u=size*1.417
                    ridge_put('Juniper',pt-.643*Z,rz(rng.uniform(0,tau)),(u,.956*u,.876*size))
    print('New garden tree count:',len(starts),'terraces:',len(hamlet))
new_gardens()
