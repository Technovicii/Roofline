"""Blender 4.3 · Bell Market exterior. Authoring only.
Call through market_model.py to save a full editable .blend and the spatially
grouped runtime GLB. Heights in metres. Operators use East, North, Height."""
import bpy,math,sys,os,time,random,json,re
from pathlib import Path
from mathutils import Vector as V
from math import sin,cos,pi,tau,atan2,hypot
import tideworks as T
import plaza as P
from tideworks import new,col,box,beam,pole,mesh,section,rx,ry,rz,lathe,cyl,ring,plaque,letters,span,flex,Q,X,Y,Z,loft
from quays import LOTS,RAMPS,LIFTS,MAP,GDS,POTTERY_FIRST_RAMP
R=random.Random(64)
PAP='fce7b8';SILK='edd591';RUS='b35339';CIN='bc432d';CAN='cfa854'
TEA='1e655c';INK='1b343c';POOL='g337473';PATINA='m46988f';COP='mc7924d'
LEAF='69864a';SAL='ae4530';ROSE='d07852';SALT='d4dfce';CLOTH='285e80'
CLOUD='83b59f';BRASS='mcf9d51';BONE='f6ddad';SLATE='314554'
PLANK='wc09462';BAM='wd6b483';MOSS='w699991';RUBY='wbf6253';RUST='wbd7444'
WHITE='~';AMBER='!';DARK='22353c';JADE='9bcdb4';CORAL='fa7654'
BLUE='2377aa';LAPIS='24578b';GLAZE='369c9c'; WALNUT='w9b5840'; DARK_RED='802f31'; OCHRE='df9250'
HUES={'court':('fdbbe90','b88953','ceccfaa','734338'),
    'brick':('fd59a72','b55238','cd8bd98','734238'),
    'lacquer':('fdb895f','b4432c','ce8ac73','78282b'),
    'teal':('fb5c1a5','3c7668','ce3daba','284b45'),
    'ink':('fa9a88b','325252','cc9c4a3','373330'),
    'indigo':('facbec2','335d73','ccacea7','253c49')}
AFTER={'PlaitedRise','TeaTrim','Ledger','KilnStrip','KilnStrip2','BellApproach','BellSpire','PoolStep','Reservoir',
    'BluePool','TrellisA','TrellisB','TrellisC','Ferns','PaperVat','Parasols','UmbrellaReeds','Seaglass',
    'Warehouse','Hops','PastaRack','PastaMill','PastaHall','GearLeft','BookArc','WindLibrary','PressHall','WashLift'}
NEAR=('Kite','Lantern','Glass','Bell','Wash','Orchard','Salt','Paper')
thread_uv={}
T.surface('s').name='LoomSilk'
def piece(top,q,w,h,color,curvature=.14):
    p=V(top);nx,ny=6,10
    base=len(T.verts)
    vs=[];fs=[]
    for j in range(ny+1):
        for i in range(nx+1):
            t=j/ny;u=i/nx
            fold=(.038+.066*t)*sin(t*4.55+u*11.28+p.x*.512)+curvature*sin(3.9*t)
            rim=.067*t*sin(3.71*u+1.89*t)+.054*t*t*sin(u*12.6)
            thread_uv[base+len(vs)]=(u,1.-t)
            vs.append(p+q@V(((u-.5)*w,fold,-t*h+rim)))
            if i<nx and j<ny:
                k=j*(nx+1)+i
                fs.append((k,k+nx+1,k+nx+2,k+1))
    mesh(vs,fs,'s'+color,True)
def finish():
    name=T.title
    T.finish()
    if thread_uv:
        m=bpy.data.objects[name].data
        uv=m.uv_layers['Graindirection']
        for i,l in enumerate(m.loops):
            if l.vertex_index in thread_uv:uv.data[i].uv=thread_uv[l.vertex_index]
        thread_uv.clear()
def trans(p,q):return lambda x=0.,n=0.,z=0.:p+q@V((x,n,z))
def flat(p,w,d,tone,q=Q):
    pts=[V(p)+q@V((t*w*.5,s*d*.5,0)) for t,s in ((-1,-1),(1,-1),(1,1),(-1,1))]
    mesh(pts,[(0,1,2,3)],tone)
def row_info(row):
    tag,x1,x2,n1,n2,b,z,kind=row
    return tag,V(((x1+x2)*.5,(n1+n2)*.5,b)),x2-x1,n2-n1,z-b,kind
def inlay(p,r,width,tone,count=48):
    pts=[];faces=[]
    for j in range(count):
        q=rz(tau*j/count)
        pts.extend([p+q@X*(r-width*.5),p+q@X*(r+width*.5)])
        k=2*j;nx=(k+2)%(2*count)
        faces.append((k,k+1,nx+1,nx))
    mesh(pts,faces,tone)
def swallow(center,size,tint,yaw=0.):
    p=V(center);q=rz(yaw)
    for side in (-1,1):
        pts=[p+q@V((x*size*side,y*size,0)) for x,y in [
            (.0,.12),(.14,.02),(.53,.228),(.91,.223),(.38,-.014),(.124,-.19),(.24,-.53),(.00,-.32)]]
        mesh(pts,[(0,7,5,1),(5,7,6),(1,5,4,2),(2,4,3)] if side==1 else
              [(0,1,5,7),(5,6,7),(1,2,4,5),(2,3,4)],tint)
def rosette(p,r):
    floor=V(p)+Z*.017
    for radius,w,t in [(1.,.067,COP),(.976,.028,INK),(.701,.037,TEA),(.281,.058,BRASS)]:
        inlay(floor,r*radius,w,t)
    for j in range(16):
        q=rz(j*pi/8)
        for f,s in [(.934,.089),(.836,.047),(.728,.035)]:
            m=.145 if j%4==0 else .092
            flat(floor+Z*.004+q@Y*(r*f),m,r*s,ROSE if j%4==0 else COP,q)
        if not j%2:
            for k in [-1,1]:
                flat(floor+q@V((k*.246*r,.621*r,.011)),.052*r,.052*r,TEA,q@rz(pi/8))
    cyl(floor,r*.231,.018,'996045',40)
    inlay(floor+Z*.017,r*.231,.041,BRASS)
    inlay(floor+Z*.017,r*.211,.019,PAP)
    swallow(floor+Z*.023+Y*r*.023,r*.202,'ffd998')
def pearl(at):
    lathe(at,[(-.313,.125),(-.206,.229),(.145,.25),(.241,.172),(.316,.139)],CIN,7)
    for side in [-1,1]:cyl(at+Z*(.27*side),.186,.047,AMBER,7)
def block(row):
    tag,p,w,d,h,kind=row_info(row)
    wall,tone,roof,dark=HUES[kind]
    if tag.startswith(('Kite','Lantern')):wall='fc99770' if kind in ['lacquer','brick'] else 'f919a91'
    if tag=='Ledger':wall='fffc386'
    if tag in ('Ledger','TeaTrim','BellSpire','BellApproach'):roof='wdb9254' if tag=='BellSpire' else 'wc48656'
    if tag in ('PlaitedRise','PressShed','PressHall','WashLift','KilnStrip','KilnStrip2'):roof='w997453'
    if tag.startswith(('Ember','NorthEnd','KilnCourt','Lime','Waffle')):roof=['wcc9063','cf4d599','wac7766','ccaad7a'][(int(w)+int(h))%4]
    active=tag in AFTER or tag.startswith(NEAR)
    new('Shop_'+tag,p)
    box(p+Z*(h-.44)*.5,(w-.11,d-.11,h-.44),wall)
    box(p+Z*(h-.22),(w-.03,d-.03,.385),dark)
    box(p+Z*(h-.072),(w,d,.144),roof)
    box(p+Z*.37,(w-.04,d-.04,.74),dark)
    for at in [h-.411,3.14] if h>5.8 else [h*.55]:box(p+Z*at,(w+.035,d+.035,.18),tone)
    if h>11.5:
        for i in range(1,round(h/5.2)):box(p+Z*(h*i/round(h/5.2)),(w+.032,d+.025,.09),CAN)
    for j,(width,depth) in enumerate([(w,d),(d,w),(w,d),(d,w)]):
        q=rz(j*pi/2);pt=trans(p-q@Y*(depth*.5),q)
        box(pt(0,-.01,h-.22),(width,.083,.123),JADE if active else tone,q)
        flat(pt(0,.148,h+.008),width-.011,.259,JADE if active else tone,q)
        if active:
            for s in [-1,1]:
                flat(pt((width*.5-.59)*s,.254,h+.014),.124,.476,dark,q)
                box(pt((width*.5-.8)*s,0.,h-.28),(.29,.069,.278),tone,q)
        if j in (0,2) or (active and j==1):
            for s in (-1,1):box(pt(s*(width*.5-.27),.019,(h-.44)*.5),(.292,.192,h-.44),tone,q)
            if h>=3.48 and (j==0 or (active and j==2)):
                cx=width*(.19 if int(h)%2 else -.19)
                room=pt(cx,-.008,1.87)
                box(room,(2.74,.115,2.495),dark,q)
                for t in [-1,1]:
                    box(room+q@X*t*.614,(1.106,.147,2.323),tone,q)
                    box(room+q@V((t*.614,-.076,.433)),(.849,.051,.85),'g273e47',q)
                    box(room+q@V((t*.106,-.094,-.32)),(.046,.067,.41),CAN,q)
                box(pt(cx,-.041,3.24),(3.224,.305,.148),COP,q)
    for i in range(1,int(d/2.7)+1):flat(p+V((0,d*(i/(int(d/2.7)+1)-.5),h+.004)),w-.7,.021,dark)
    if active:
        for i in range(1,int(w/3.28)+1):flat(p+V((w*(i/(int(w/3.28)+1)-.5),0,h+.004)),.019,d-.72,dark)
    finish()
def hall(tag,p,w,d,h):
    z=p.z
    wood=RUBY if tag in ['Noodles','TeaWater','IndigoArcade'] else TEA
    for sx in (-1,1):
        for sy in (-1,1):
            u=V((p.x+sx*(w*.5-.58),p.y+sy*(d*.5-.66),0))
            box(u+Z*z*.5,(.492,.492,z),wood)
            col('HallPost',u+Z*z*.5,(.492,.492,z))
            for hz in [.28,z-.7]:box(u+Z*hz,(.61,.61,.38),COP)
            for a in [X*sx,Y*sy]:beam(u+Z*(z-1.83),u-a*1.83+Z*(z-.19),.215,wood)
        box(p+X*sx*(w*.5-.58)-Z*.23,(.416,d,.46),INK)
        box(p+Y*sx*(d*.5-.66)-Z*.26,(w,.44,.53),wood)
        for k in [-1.,1.]:
            u=p+V((sx*(w*.5-.62),k*d*.322,-1.43))
            pole(u,u+Z*1.11,.032,INK,4);pearl(u)
        if z>7.78:
            box(p+X*sx*(w*.5-.58)-Z*(z-3.52),(.45,d-.873,.18),wood)
            for j in [-1,0,1]:
                u=p+V((sx*(w*.5-.42),j*.96,-1.62))
                box(u,(.069,.913,2.52 if j else 2.941),CLOTH if j else SILK)
        if w>10.5 and not(tag=='GlassHouse' and sx<0):
            a=V((p.x+sx*(w*.5-1.24),p.y+d*.204,0))
            pc=V((1.17,min(d*.24,3.91),.97))
            box(a+Z*.485,pc,wood);col('Stall',a+Z*.485,pc)
            box(a+Z*.964,(pc.x+.044,pc.y+.06,.092),BAM)
            for k in range(5):
                b=a+Y*(k-2)*pc.y*.167
                cyl(b+Z*1.144,.174,.25,TEA if k%2 else SAL,7);cyl(b+Z*1.282,.139,.057,SILK,7)
    for j in range(4):box(p+X*(j-1.5)*w*.215-Z*.092,(.166,d,.186),COP)
    flat(V((p.x,p.y,.011)),w*.44,d*.79,'945343')
    flat(V((p.x,p.y,.016)),w*.428,d*.769,'c28457')
    for i in [-1,1]:flat(V((p.x+i*w*.194,p.y,.022)),.084,d*.75,BONE)
def slab(row):
    tag,p,w,d,h,kind=row_info(row)
    new('Crossing_'+tag,p)
    if kind=='ground':
        box(p+Z*(h*.5-.011),(w,d,h),'cc8b699' if p.y>=-112 else 'cbaa588')
        for i in range(1,int(d/3.6)):flat(p+V((0,d*(i/int(d/3.6)-.5),h-.005)),w-.04,.022,'987763')
        for i in range(1,int(w/3.6)):flat(p+V((w*(i/int(w/3.6)-.5),0,h-.006)),.023,d-.04,'8a735c')
        for j,(width,depth) in enumerate([(w,d),(d,w),(w,d),(d,w)]):
            q=rz(j*pi/2);pt=trans(p-q@Y*(depth*.5),q)
            box(pt(0,.15,h-.136),(width-.18,.30,.27),TEA,q)
            box(pt(0,.222,h-.849),(width-.19,.531,.25),COP,q)
            box(pt(0,.163,h-3.112),(width-.31,.37,2.7),DARK,q)
            for i in range(int(width/7)):flat(pt((i-(int(width/7)-1)*.5)*6.95,.219,h+.012),2.77,.119,COP,q)
    elif kind in ('rail','paint'):
        box(p+Z*h*.5,(w,d,h),TEA)
        box(p+Z*(h-.063),(w+.013,d+.013,.127),JADE)
        if w>2.:
            for i in range(int(w/1.3)):flat(p+V(((i-(int(w/1.3)-1)*.5)*1.3,0,h+.008)),.34,d*.89,CIN,rz(.35))
    elif kind=='gate':
        box(p+Z*h*.5,(w,d,h),CLOTH)
        for i in range(round(w/.44)):box(p+V((((i+.5)/round(w/.44)-.5)*w,0,h*.5)),(.394,d+.026,h*.89),TEA if i%2 else PAP)
        for hh in [.095,h-.09]:box(p+Z*hh,(w+.03,d+.071,.153),RUS)
        plaque(p+V((0,-.57,1.03)),'晾 布',2.91,.81,INK,WHITE)
    elif kind in ('low','hall','deck','dock'):
        box(p+Z*h*.5,(w,d,h),[BAM,PLANK,RUST][int(w)%3])
        edge=CORAL if kind=='dock' else JADE if kind=='hall' else COP
        for s in (-1,1):
            box(p+V((s*(w*.5-.09),0,h-.075)),(.19,d,.15),edge)
            box(p+V((0,s*(d*.5-.09),h-.075)),(w-.39,.19,.15),edge)
        q=rz(pi/2) if w>d else Q
        width=min(w,d);length=max(w,d)
        for j in range(int(length/.52)):flat(p+q@V((0,(j-(int(length/.52)-1)*.5)*.52,h+.007)),width-.48,.024,DARK,q)
        if kind=='low':
            N=max(1,round(length/8))
            for j in range(N):
                for s in [-1,1]:
                    pt=p+q@V((s*(width*.5-.35),(j-(N-1)*.5)*length/N,0))
                    box(pt-Z*2.42,(.49,.63,4.84),DARK)
                    box(pt-Z*.618,(.64,.762,.215),COP)
        if kind=='hall':hall(tag,p,w,d,h)
    elif kind=='plinth':
        box(p+Z*h*.5,(w,d,h),MOSS if p.x<0 else RUBY)
        for dt in [.148,h-.27]:box(p+Z*dt,(w+.033,d+.033,.144),INK)
        box(p+Z*(h-.036),(w+.007,d+.007,.072),BAM)
        for s in [-1,1]:
            flat(p+V((s*(w*.5-.12),0,h+.009)),.206,d,JADE)
            flat(p+V((0,s*(d*.5-.12),h+.009)),w-.43,.206,JADE)
    finish()
def slope(row,index):
    x,n,z,xx,nn,zz,w=row
    a=V((x,n,z));b=V((xx,nn,zz));p=(a+b)*.5
    q=rz(-atan2(xx-x,nn-n))@rx(atan2(zz-z,hypot(nn-n,xx-x)))
    l=(b-a).length
    new('Slope_%02d'%index,p)
    box(p-q@Z*.125,(w,l,.25),BAM,q)
    for s in [-1,1]:
        box(p+q@V((s*(w*.5-.11),0,-.087)),(.218,l,.181),CIN if p.x>0 else TEA,q)
        box(p+q@V((s*(w*.5-.148),0,.011)),(.07,l-.09,.016),PAP,q)
        for t in [.63,.96]:
            u=a.lerp(b,t)+q@X*(s*(w*.5-.147))
            if u.z-z<1.45:continue
            h=u.z-z-.122
            box(V((u.x,u.y,z+h*.5)),(.225,.225,h),INK)
            col('RampPost',V((u.x,u.y,z+h*.5)),(.225,.225,h))
    for i in range(round(l/.445)):flat(p+q@V((0,l*((i+.5)/round(l/.445)-.5),.007)),w-.395,.033,DARK,q)
    finish()

def build(market):
    data=GDS.read_text()
    for key,name in [(LOTS,'LOTS'),(RAMPS,'RAMPS'),(LIFTS,'LIFTS')]:
        assert key==json.loads(re.search(r'const '+name+r' := (\[.*?\n\])',data,re.S).group(1)), 'Run quays.py before export'
    section('04  / Mirror river • dye-houses and the silk route')
    for row in LOTS:
        if row[-1]=='stone':
            if row[0]=='CeramicWest':
                import market_porcelain
                market_porcelain.loggia()
            continue
        # An implicit pier in the records has the court code but no walls.
        # Keep its physical thickness; never give a footbridge a 3.2 m
        # storefront or hide a lip behind a fake upper facade.
        if row[-1] in HUES and row[6]-row[5]<.75:slab(row[:-1]+['deck'])
        elif row[-1] in HUES:block(row)
        elif row[-1] not in ('monument','boat','slip','loom','freight'):slab(row)
    for i,row in enumerate(RAMPS[:POTTERY_FIRST_RAMP]):slope(row,i)
    import silkhouse,ferryworks
    silkhouse.build(market)
    ferryworks.build(market)
def export(name):
    out=Path(os.environ['QUAY_OUTPUT']) if 'QUAY_OUTPUT' in os.environ else T.DIST
    src=out/'source';src.mkdir(exist_ok=True,parents=True)
    for screen in bpy.data.screens:
        for a in screen.areas:
            if a.type=='VIEW_3D':
                a.spaces.active.shading.color_type='VERTEX'
                a.spaces.active.region_3d.view_location=(80,82,14)
                a.spaces.active.region_3d.view_distance=39.
    for ob in bpy.data.objects:
        if ob.type!='MESH':continue
        ob.data.validate(verbose=False,clean_customdata=False)
        assert not ob.data.validate(verbose=False,clean_customdata=False)
        ob.data.update()
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=str(src/(name+'.blend')),compress=True,relative_remap=True)
    groups={}
    for ob in bpy.data.objects:
        if ob.type!='MESH' or ob.name.startswith(('Lit_','Rotor_','Laundry_','LoomSpin_','LoomDip_','ReplyHalo','Tide_','GuoHomeStar','ChenThirdBun')):continue
        corners=[ob.matrix_world@V(c) for c in ob.bound_box]
        a,b=min(p.x for p in corners),max(p.x for p in corners)
        c,d=min(p.y for p in corners),max(p.y for p in corners)
        group=(int(math.floor((a+b)*.5/74+.5)),int(math.floor((c+d)*.5/74+.5)))
        if max(b-a,d-c)>90:group=(9,9)
        groups.setdefault(group,[]).append(ob)
    bpy.ops.object.select_all(action='DESELECT')
    for key,objects in sorted(groups.items()):
        first=objects[0]
        if len(objects)>1:
            for ob in objects:ob.select_set(True)
            bpy.context.view_layer.objects.active=first
            bpy.ops.object.join()
        first.name='MirrorQuay_%s_%s'%(int(key[0])+3,int(key[1])+3)
        first.data.name=first.name
        bpy.ops.object.select_all(action='DESELECT')
    print('Groups',len(groups),'materials',sum(len(o.material_slots) for o in bpy.data.objects if o.type=='MESH'))
    print('triangles=',T.triangles,'unmerged objects=',T.objects,'prop collision=',T.ncol)
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',export_vertex_color='ACTIVE',
        export_normals=True,export_texcoords=True,export_animations=False,export_cameras=False,export_lights=False,export_yup=True,export_extras=False)
    print('EXPORTED',name,flush=True)
