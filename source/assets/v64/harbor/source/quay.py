"""ROOFLINE / 旧港 · 共岸. Blender 4.3.2
    blender -b -t 2 --factory-startup --python-exit-code 1 --python quay.py
All coordinates are (east,north,h); Godot receives (+X,+Y,-Z) with +Y up.
Built and surveyed together. Contact envelopes are Blender empties; production
uses their full basis, including pitched and rotated gangways. Wear, lamps and
mooring ropes are visual children of local zones; changing states live apart.
"""
from pathlib import Path
from math import sin,cos,atan2,hypot,ceil,pi,tau,sqrt
import sys,os,random,math,bpy
from mathutils import Vector as V
sys.dont_write_bytecode=True
BASE=Path(__file__).resolve().parent
OUT=Path(os.environ.get("HARBOR_GLTF_OUT",BASE.parent))
ASSETS=next(p/'assets' for p in BASE.parents if (p/'project.godot').is_file())
sys.path[:0]=[str(BASE),str(ASSETS/'v6'/'districts'/'source'/'old'),str(ASSETS/'v63'/'harbor'/'source')]
import tideworks as T
from tideworks import X,Y,Z,Q,rx,ry,rz,mesh,box,lathe,cyl,ring,beam,pole,span,letters,plaque,new,finish,section
import harbor as H
P=H.P
T.BASE=BASE;T.DIST=OUT
rnd=random.Random(6411)
TAN='cc9b798';SLATE='ab4c6c5';SKIN='cf4e5c5';WHARF='wdfb47a';WALNUT='wbd855e'
IRON='m47606a';INK='1b2f3b';BLUE='204859';BLACK='0c222d';PALE='eadfbd';BONE='fff1d5';GRIT='a989d9d'
OCHRE='ec9c35';LIME='8cf4dc';PERSIMMON='e66440';COBALT='27798a';COAL='182427'
SAND='b5a784';OCEAN='g306b78';GLOW='g456577';OIL='g1c303d';BRASS='mcd995b';STEEL='ma1b1ae';CINNAMON='9c4834'
ICE='*';FIRE='+';AMBER='!';LAMP='~'
TIDE=-2.10
BOTH=(-1,1)
zone=new
survey_prefix=''
wind_pins=[]
def sleeve(p,angle):
    # Leave the ironwork in the parent zone, but preserve the bearing at
    # the exact pivot for a small coordinated response to an oncoming wing.
    p=V(p)
    # Extra headroom above the low timber on the west tide gate and the
    # approach to the two-leaf landing. Pole and collider stay aligned.
    rise=.553 if p.z<.1 else 0.
    H.upstand(p,4.9+rise,H.RED)
    for dz in (4.587,4.727):
        cyl(p+Z*(dz+rise),.092,.059,BRASS,10)
    wind_pins.append((p+Z*(4.61+rise),angle))

def sleeves():
    """Open ends, selvage binding and broad bands of
    orange-red and parchment. No solid end caps on wind indicators."""
    section('35 | Sound of wind / swivel pennants')
    for number,(pivot,angle) in enumerate(wind_pins):
        zone('Sleeve_%02d'%number,pivot)
        q=rz(angle)@ry(pi*.584)
        c=pivot+q@Z*.632
        count=13
        def seam(t,k,lining=False):
            a=tau*k/count
            stress=(.35+.61*t)*(.011*cos(3*a+6.17*t)+.016*sin(5*a-7.3*t))
            r=.437-.214*t+stress-(.014 if lining else 0)
            # The tail droops away from the taut mouth. Slight offsets
            # make the upper and lower sewn tapes catch different light.
            return c+q@V((r*cos(a)+.451*t*t,r*sin(a)+.064*sin(t*4.7),3.177*t))
        for i in range(6):
            for lining in (False,True):
                m=('8b342c' if i%2==0 else 'a6937f') if lining else ('e2442c' if i%2==0 else 'efe7cd')
                vs=[seam((i+j*.5)/6,k,lining) for j in range(3) for k in range(count)]
                faces=[]
                for row in range(2):
                    a=row*count
                    for k in range(count):
                        f=(a+k,a+(k+1)%count,a+count+(k+1)%count,a+count+k)
                        faces.append(tuple(reversed(f)) if lining else f)
                mesh(vs,faces,m,True)
            # The wide strengthening tape is modelled down the upper seam.
            a=seam(i/6,6);b=seam((i+1)/6,6)
            beam(a,b,.023,'edc28b')
        ring(c,.459,.048,.072,BRASS,16,q)
        for k in range(3):pole(pivot,c+q@rz(tau*k/3)@Y*.441,.019,IRON,5)
        # A rolled hem at the narrow end, not a solid white disc.
        for k in range(count):beam(seam(1.,k),seam(1.,k+1),.032,'a1694a')
        for side in (2,11):
            a=seam(.994,side);b=a+q@V((.078,.027,.279))
            c1=b+q@V((.133,.018,.217))
            beam(a,b,.036,'ec6542')
            beam(b,c1,.043,'b04930')
        finish()

def collision(p,d,k='Body',q=Q):
    assert min(d)>.018 and max(d)<900,(k,p,d)
    k=survey_prefix+k
    T.col(k,p,d)
    bpy.data.objects['COL_'+str(T.ncol).zfill(3)+'_'+k].rotation_euler=q.to_euler()
def slab(p,d,m,k='Deck',q=Q,b=0):
    box(p,d,m,q,b);collision(p,d,k,q)
def strip(start,end,w,c,height=.008):
    a,b=V(start),V(end);v=b-a
    q=rz(atan2(-v.x,v.y))@rx(atan2(v.z,hypot(v.x,v.y)))
    box((a+b)*.5,(w,v.length,height),c,q)
def face(p,w,d,z,mat,h=.52,kind='Deck',yaw=0):
    slab((p[0],p[1],z-h*.5),(w,d,h),mat,kind,rz(yaw))
def strut(p,z,h,c=IRON,w=.41,cross=True):
    if h<=z:return
    slab((p[0],p[1],(h+z)/2),(w,w,h-z),c,'Column')
    for a in (z+.15,h-.15):box((p[0],p[1],a),(w+.12,w+.12,.16),STEEL)
    if cross:box((p[0],p[1],z+.54),(w+.035,w+.035,.12),OCHRE)
def lane(a,b,width,m=WHARF,kind='Ramp',t=.31,paint=True):
    a,b=V(a),V(b);v=b-a
    slope=atan2(v.z,hypot(v.x,v.y))
    q=rz(atan2(-v.x,v.y))@rx(slope)
    assert abs(slope)<.746,(a,b,slope)
    p=(a+b)*.5
    slab(p-q@(Z*t*.5),(width,v.length,t),m,kind,q)
    for i in BOTH:
        box(p+q@V((i*(width*.5-.084),0,-.096)),(.17,v.length,.2),STEEL,q)
        box(p+q@V((i*(width*.5-.23),0,.01)),(.064,v.length,.008),LIME if paint else BONE,q)
    if abs(slope)>.02:
        n=max(3,round(v.length/.86))
        for i in range(n):box(a.lerp(b,(i+.5)/n)+q@Z*.006,(width-.72,.068,.009),IRON,q)
def lip(a,b,col=LIME,lights=True):
    a,b=V(a),V(b);v=b-a;r=v.normalized()
    strip(a-Z*.085,b-Z*.085,.094,col,.185)
    if lights:
        step=max(1,int(v.length/3.8))
        for i in range(step):
            mid=a.lerp(b,(i+.5)/step)
            strip(mid-.185*r-Z*.02,mid+.185*r-Z*.02,.109,ICE if col==LIME else AMBER,.069)
def sling(p,z,r=1.):
    o=V((p[0],p[1],z+.014))
    for side in BOTH:
        for j in (0,1):
            pts=[o+V((side*r*(.08+u*1.55),r*(.25*j-.25+.62*sin(u*pi*.8)),0)) for u in [0,.31,.62,1]]
            for k in range(3):strip(pts[k],pts[k+1],.148 if j==0 else .072,PERSIMMON if j==0 else BONE)
def rail(a,b,h=.92,steel=IRON):
    a,b=V(a),V(b);v=b-a
    if v.length<.42:return
    q=rz(atan2(-v.x,v.y));n=max(1,round(v.length/2.75))
    for i in range(n+1):box(a.lerp(b,i/n)+Z*h*.5,(.1,.1,h),steel,q)
    for offset,w,m in [(h-.06,.102,OCHRE),(.19,.048,steel),(.51,.05,steel)]:
        box((a+b)*.5+Z*offset,(w,v.length,w),m,q)
    collision((a+b)*.5+Z*h*.5,(.12,v.length+.08,h),'Rail',q)
def rack(a,b,h,c=PALE):
    a,b=V(a),V(b)
    beam(a,b,.17,IRON);beam(a-Z*h,b-Z*h,.16,c)
    n=max(2,round((b-a).length/(h*1.44)))
    for i in range(n):beam(a.lerp(b,i/n)-(i%2)*Z*h,a.lerp(b,(i+1)/n)-(1-i%2)*Z*h,.103,c)
def cleat(p,angle=0):
    p=V(p);q=rz(angle)
    box(p+Z*.048,(.72,.43,.098),IRON,q)
    for i in BOTH:
        a=p+q@(i*X*.205)
        cyl(a+Z*.165,.112,.313,COAL,10)
        cyl(a+Z*.335,.154,.067,OCHRE,10)
def cowl(p,h=4.8):
    p=V(p)
    cyl(p+Z*h*.5,.087,h,IRON,8)
    cyl(p+Z*.53,.139,1.08,IRON,8)
    cyl(p+Z*.87,.145,.23,OCHRE,8)
    pole(p+Z*(h-.61),p+Z*h+X*.87,.074,IRON)
    box(p+Z*h+X*.87,(.79,.34,.18),INK)
    box(p+Z*(h-.109)+X*.87,(.73,.32,.08),LAMP)
    collision(p+Z*h*.5,(.23,.23,h),'Mast')
def rescue_ring(p,yaw=0):
    p=V(p);q=rz(yaw)@rx(pi/2)
    ring(p,.51,.153,.135,PERSIMMON,18,q)
    for i in range(4):
        m=q@rz(i*pi/2)
        box(p+m@(Y*.43),(.179,.164,.147),BONE,m)
def roundeye(p,r,q=Q):
    q=q@rx(pi/2)
    cyl(p,r,.067,STEEL,14,q);cyl(V(p)+(q@Z)*.038,r*.80,.046,OIL,14,q)
def cargo(p,w=3.4,d=8,h=2.38,color=COBALT,yaw=0):
    p=V(p);q=rz(yaw);tr=lambda x,y,z:p+q@V((x,y,z))
    collision(tr(0,0,h/2),(w,d,h),'Cargo',q)
    box(tr(0,0,h/2),(w-.09,d-.09,h-.055),color,q)
    for i in BOTH:
        for j in BOTH:box(tr(i*(w/2-.077),j*(d/2-.077),h/2),(.154,.154,h),IRON,q)
        for z in (.115,h-.12):
            box(tr(i*(w/2-.05),0,z),(.1,d,.169),INK,q)
            box(tr(0,i*(d/2-.05),z),(w,.1,.169),INK,q)
        n=max(3,round(d/.55))
        for j in range(n):box(tr(i*(w/2-.041),d*((j+.5)/n-.5),h/2),(.078,.137,h-.41),color,q)
        for k in BOTH:box(tr(w*.247*k,i*(d/2-.038),h/2),(.075,.078,h-.44),STEEL,q)
        box(tr(0,i*(d*.5-.041),h-.035),(w-.3,.109,.083),LIME,q)
        box(tr(i*(w/2-.171),0,h-.014),(.192,d-.37,.042),LIME,q)
def floor(x0,x1,n0,n1,m=SLATE,z=0.,pile=False):
    x=(x0+x1)*.5;n=(n0+n1)*.5;w=x1-x0;d=n1-n0
    face((x,n),w,d,z,m,.53 if pile else z+3.1,'Pier' if pile else 'Wharf')
    for i in range(1,ceil(w/6.1)):box((x0+i*w/ceil(w/6.1),n,z+.003),(.035,d-.032,.007),IRON)
    for i in range(1,ceil(d/6.1)):box((x,n0+i*d/ceil(d/6.1),z+.003),(w-.04,.035,.007),IRON)
    if pile:
        for a in BOTH:
            for b in BOTH:strut((x+a*(w*.5-.51),n+b*(d*.5-.51)),min(-2.82,z-1),z-.53,IRON,.54)
def quay(a,b,guard=False):
    a,b=V(a),V(b);v=b-a;ax=v.normalized();normal=ax.cross(Z)
    strip(a-.18*normal+Z*.007,b-.18*normal+Z*.007,.19,PALE)
    strip(a-normal*.32-Z*.648,b-normal*.32-Z*.648,.657,IRON,.75)
    count=max(1,round(v.length/5.61))
    for i in range(count):
        p=a.lerp(b,(i+.5)/count)
        strip(p-Z*.164-ax*.584,p-Z*.164+ax*.584,.199,OCHRE,.326)
        if i%2==0:
            box(p-.05*normal-Z*1.2,(.47,.47,2.38),IRON)
            box(p-.05*normal-Z*.43,(.51,.51,.125),AMBER if i%4 else BONE)
        if guard and i%3==1:rail(p-ax*1.8-normal*.46,p+ax*1.8-normal*.46)
def walk(a,b,w=5.5,m=WHARF):
    a=V(a);b=V(b);d=b-a;u=d.normalized().cross(Z).normalized()
    lane(a,b,w,m,'Span',.52,False)
    for s in BOTH:
        L=a+s*u*(w*.5-.254);R=b+s*u*(w*.5-.254)
        beam(L-Z*.427,R-Z*.427,.27,IRON)
        n=round(d.length/12)
        for j in range(n):
            p=L.lerp(R,(j+.5)/n)
            if p.z<-1:continue
            strut(p,-2.79,p.z,IRON,.39,False);box(p-Z*.23,(.48,.48,.065),AMBER)
def terrace(x,n,w,d,z,m=SKIN,h=.54,brace=True):
    face((x,n),w,d,z,m,h)
    for i in BOTH:
        box((x+i*(w/2-.106),n,z-h*.5),(.225,d,h+.018),IRON)
        box((x,n+i*(d/2-.076),z-h*.73),(w,.185,.107),OCHRE)
    if brace:
        for i in BOTH:
            for j in BOTH:strut((x+i*(w*.5-.75),n+j*(d*.5-.75)),0,z-h,IRON,.42)
def sheet(x,n,w,d,z,c=COBALT,stamp=None,style=0):
    slab((x,n,(z-.41)/2),(w-.07,d-.07,z-.41),c,'Sheath')
    face((x,n),w,d,z,SKIN,.41)
    for i,(a,b) in enumerate(((w,d),(d,w),(w,d),(d,w))):
        q=rz(i*pi*.5);o=V((x,n,0))-q@Y*(b*.5)
        tr=lambda u,v,h:o+q@V((u,v,h))
        box(tr(0,0,.55),(a,.15,.82),IRON,q)
        box(tr(0,0,z-.23),(a,.123,.38),PALE,q)
        box(tr(0,0,z-.016),(a,.101,.041),LIME,q)
        k=max(2,round(a/3.6));levels=max(1,round((z-1.)/3.45))
        for level in range(levels):
            h=1.03+(z-1.54)*((level+.5)/levels)
            box(tr(0,-.019,h),(a-.92,.065,1.43),OCEAN if style else GLOW,q)
            for s in BOTH:box(tr(0,-.076,h+.698*s),(a-.44,.105,.089),STEEL,q)
            for j in range(k):
                if j>0:box(tr((a-.91)*(j/k-.5),-.076,h),(.145,.115,1.45),IRON,q)
                if (j+level+i)%4==0:box(tr((a-.91)*((j+.5)/k-.5),-.064,h+.27),((a-.91)/k-.21,.056,.091),LAMP if j%2 else AMBER,q)
        if stamp and i in [0,2]:plaque(tr(0,-.154,z-1.18),stamp,min(w-.25,8.2),1.15,INK,LAMP,pi*i*.5)
def compass(x,n,z,r=1.56):
    p=V((x,n,z))
    ring(p+Z*.009,r,.042,.019,BRASS,36);ring(p+Z*.011,r*.91,.038,.018,AMBER,36)
    for j in range(4):
        q=rz(j*pi*.5);box(p+q@V((0,r-.124,.019)),(.138,.324,.012),OCHRE,q)
    box((x,n,z+.013),(.88,.88,.011),BRASS,rz(pi*.25))
def waypost(x,n,z,text,yaw=0,word=COBALT):
    h=3.61;p=V((x,n,z))
    slab(p+Z*h*.5,(.171,.171,h),IRON,'Post')
    box(p+Z*1.3,(.19,.19,.437),OCHRE)
    plaque(p+Z*3.-rz(yaw)@Y*.12,text,4.12,.796,word,LAMP,yaw)
    box(p+Z*3.516,(4.22,.36,.13),STEEL,rz(yaw))
def louvre(x,n,z,w,d,c=COBALT):
    slab((x,n,z+.381),(w,d,.762),c,'Vent')
    for i in range(9):box((x,n+d*(i-4)*.101,z+.781),(w*.896,.122,.041),STEEL)
    for i in BOTH:box((x+w*.46*i,n,z+.786),(.175,d,.071),IRON)
def slalom(a,b,w=5.,opening=1.22):
    a,b=V(a),V(b);v=b-a;q=rz(atan2(-v.x,v.y))
    p=(a+b)*.5
    slab(p+Z*(opening+.648),(w,v.length,1.296),COBALT,'Duct',q)
    for i in BOTH:
        strip(p+q@V((-w*.45,i*v.length*.5,opening+.141)),p+q@V((w*.45,i*v.length*.5,opening+.141)),.147,OCHRE,.251)
        slab(p+q@V((i*(w*.5-.132),0,opening*.5)),(.247,v.length,opening),IRON,'Pier',q)
    for i in range(9):box(p+q@V((w*.1*(i-4),0,opening+1.312)),(.31,v.length,.051),LIME,q)
def windmill(x,n,z,r=3.15):
    p=V((x,n,z))
    ring(p,r,.175,.076,STEEL,20);ring(p+Z*.021,r-.27,.082,.043,LIME,20)
    cyl(p-Z*.09,.521,.218,OCHRE,12)
    for j in range(10):
        q=rz(j*pi/5);box(p+q@X*(r*.5),(r-.54,.17,.018),COBALT,q)
    for j in range(-3,4):
        y=j*r*.214;box(p+Y*y+Z*.012,(2*sqrt((r-.12)**2-y*y),.04,.024),STEEL)

def old_town():
    titles={'末班渡船靠岸单':'登记迁至西楼','07   /   12 + 2':'西楼  ·  南廊','西 南 客 运 站':'旧 站 · 西 楼 向 南',
        '01 ·  通 讯  吊  台':'01 ·  检 修 吊 台','西 北 海 事 仓':'海 事 仓  · 内 库','港 湾 冷 库':'冷 库 · 西 站',
        '西 · 客运站':'西南 · 客运西楼','东北 · 吊机':'东北 · 02 吊机','渡 口 · 西站':'西楼 · 向西南','海事仓':'外仓 · 西北','吊机 · 往北':'吊机 · 北堤'}
    orig=T.letters
    def relabel(p,text,*args,**kwargs):orig(p,titles.get(text,text),*args,**kwargs)
    T.letters=H.letters=P.letters=relabel
    H.coast()
    # Wrap only the one surveyed cargo case, and the one pre-existing
    # loop. Old editions remain standalone and run unmodified.
    stack,life=H.stack,H.lifering
    def co_op(*a,**kw):
        if a[:2]==(13.4,4.59):return ice_box(*a,**kw)
        return stack(*a,**kw)
    def spare(p,*a,**kw):
        if tuple(p)==(2.72,-51.65,1.26):return
        return life(p,*a,**kw)
    try:
        H.stack=co_op; H.lifering=spare
        H.central();H.main_station();H.main_crane();H.rescue()
    finally:
        H.stack,H.lifering=stack,life
    # Retain the original yard and its old-market climb; slide the ramp
    # west over the same eave, so its return no longer faces the new pier.
    # Stagger two old cargo vans half a bay to open a matching west view.
    ramp,load=H.ramp,H.load
    def ramp_to_market(a,b,w,*args,**kwargs):
        if tuple(a)==(58,-63.52,0):
            a=(54.852,a[1],a[2]);b=(54.852,b[1],b[2])
        return ramp(a,b,w,*args,**kwargs)
    def unload(x,n,*args,**kwargs):
        x={(-62,-53.33):-62.88,(-58,-57.48):-56.99,(-65.,-61.):-65.698}.get((x,n),x)
        return load(x,n,*args,**kwargs)
    H.ramp=ramp_to_market;H.load=unload
    H.cooling();H.streets()
    H.ramp,H.load=ramp,load
    T.letters=H.letters=P.letters=orig

def outer_harbor():
    section('12 | Outer basin / stone and water')
    zone('WesternForeshore',(-128,0,0))
    floor(-176,-90,-125,-40,TAN);floor(-176,-120,-40,20,SLATE)
    floor(-154,-90,20,118,SLATE);floor(-176,-154,20,24,SLATE);floor(-176,-154,62,118,TAN)
    floor(-115,-90,-40,-20,GRIT);floor(-103,-90,2,20,GRIT)
    for n0,n1 in [(-125,-40),(20,118)]:quay((-90,n0,0),(-90,n1,0),True)
    quay((-176,-125,0),(-90,-125,0));quay((-90,118,0),(-176,118,0),True)
    quay((-176,118,0),(-176,62,0));quay((-176,24,0),(-176,-125,0))
    quay((-120,20,0),(-120,-40,0));finish()
    zone('EastBasin',(130,0,0))
    floor(95,156,-125,-44,GRIT);floor(95,177,44,121,TAN)
    floor(156,177,-125,-117,GRIT);floor(156,177,-67,-44,TAN)
    floor(95,113,-44,44,WHARF);floor(148,177,-44,44,SLATE);floor(113,148,32,44,SLATE)
    quay((95,121,0),(95,-125,0),True);quay((95,-125,0),(177,-125,0))
    quay((177,-125,0),(177,-117,0));quay((177,-67,0),(177,121,0),True)
    quay((177,121,0),(95,121,0));quay((113,-44,0),(113,32,0))
    quay((148,32,0),(148,-44,0));quay((113,32,0),(148,32,0));quay((148,-44,0),(113,-44,0))
    finish()
    zone('NorthernCorniche',(0,105,0))
    floor(-90,-20,89,126,TAN);floor(-20,66,89,110,WHARF)
    floor(66,95,89,121,TAN);floor(-90,-56,76,89,WHARF)
    quay((66,110,0),(-20,110,0));quay((-20,126,0),(-90,126,0));quay((-56,89,0),(95,89,0));finish()
    zone('OuterBridges')
    for a,b,w in [((-76,-53,0),(-90,-63,0),7.5),((-76,-31,0),(-90,-31,0),5.3),
       ((-76,11,0),(-90,11,0),6.),((-76,52,0),(-90,52,0),7.1),((76,-52,0),(95,-52,0),6.6),
       ((76,4,0),(95,4,0),6.),((76,53,0),(95,53,0),7.5),((59,65,0),(59,89,0),6.7),
       ((-57,65,0),(-57,76,0),5.4),((-2,65,0),(-2,89,0),6.9),
       ((-103,11,0),(-120,11,0),5.5),((-104,-20,0),(-98,2,0),4.8),((-105,20,0),(-120,11,0),4.1)]:walk(a,b,w)
    for a,b,w,d,h in [(-83,30,4.3,6,-.35),(-83,4,4.3,7,-.5),(-82,-13,4.9,4,-.65),(86,24,7.8,7.8,-.8),(85,-20,8.2,8.2,-.87)]:
        floor(a-w*.5,a+w*.5,b-d*.5,b+d*.5,WHARF,h,True)
    finish()

def west_terminal():
    section('13 | Last service / gallery, ticket office, boarding roof')
    zone('West_Arcade',(-132,-90,0))
    terrace(-132,-77.1,15,6.2,7.5,SKIN);terrace(-132,-89.4,20.,11.,9.04,SKIN)
    plaque((-132,-73.832,6.72),'客 运 站 · 西 楼',13.5,1.30,BLUE,LAMP,pi)
    for x in [-138.6,-125.4]:
        strut((x,-74.65),0,7.05,STEEL,.779)
        box((x,-74.207,3.375),(.799,.109,4.17),PERSIMMON)
        box((x,-74.121,4.48),(.299,.064,1.77),LAMP)
    for x in [-140.1,-123.9]:
        slab((x,-90,2.),(3.2,8.,4.),BLUE,'TicketOffice')
        for s in BOTH:
            box((x+s*1.597,-90,2.21),(.133,7.24,1.73),OCEAN)
            box((x+s*1.629,-90,1.32),(.276,7.67,.17),BRASS)
            for z in [2.35,3.01]:box((x+s*1.683,-90,z),(.069,7.24,.105),LAMP if z>3 else IRON)
            for j in [-2,0,2]:box((x+s*1.663,-90+j,2.21),(.067,.078,1.78),STEEL)
        slab((x,-90,4.17),(3.41,8.17,.36),STEEL,'Counter')
        slab((x,-90,4.97),(3.13,7.83,1.23),GLOW,'Clerestory')
        slab((x,-90,5.71),(3.62,8.33,.29),COBALT,'Loft')
    for x in [-135.5,-128.5]:
        for n in [-92.,-87.2]:H.bench(x,n,pi/2 if x< -132 else -pi/2)
    for k in range(7):
        x=-140+k*2.66
        box((x,-89.4,8.371),(.279,10.7,.398),BRASS);box((x,-89.4,8.131),(.136,9.6,.092),LAMP)
    for x in [-136.92,-127.08]:strip((x,-77,.017),(x,-106,.017),.14,BONE)
    for n in [-78,-93]:
        for x in range(-136,-127):box((x,n,.017),(.48,1.38,.012),PALE)
    finish()
    zone('West_Crosswind',(-132,-94,10))
    lane((-132,-55.5,0),(-132,-65.4,6.03),6.2,SLATE)
    terrace(-132,-67.7,6.2,4.6,6.03,WHARF)
    for x0,x1,n,z in [(-135,-129,-70,6.03),(-139.45,-124.55,-74.,7.5),(-139.45,-124.55,-80.2,7.5),
       (-141.95,-122.05,-83.9,9.04),(-140.01,-123.99,-95.11,11.3)]:lip((x0,n,z),(x1,n,z))
    terrace(-132,-100.56,16.2,10.9,11.3,SKIN)
    for x in [-139.2,-124.8]:
        for n in [-96.54,-104.59]:strut((x,n),0,10.76,PERSIMMON,.92)
        beam((x,-96.54,6.3),(x,-100,10.76),.29,BRASS)
        beam((x,-104.59,6.3),(x,-100,10.76),.29,BRASS)
    for n in [-96.54,-104.59]:rack((-139.1,n,10.74),(-124.9,n,10.74),1.17,PERSIMMON)
    compass(-132,-100,11.30)
    slab((-132,-103.77,12.52),(5.52,.15,2.44),BLUE,'Board')
    plaque((-132,-103.62,13.24),'末 班 渡 船 登 记',5.4,.77,BLUE,LAMP,pi)
    for i in range(4):
        x=-133.92+1.28*i
        box((x,-103.66,12.22),(1.14,.078,1.01),PALE)
        for j in range(4):box((x,-103.603,11.95+j*.153),(.782,.047,.044),INK)
    plaque((-132,-103.9,12.51),'07  /  LAST FERRY',4.71,1.11,BLUE,AMBER)
    for x in [-139.,-125.]:cowl((x,-104.8,11.3),3.39)
    rail((-139.,-105.75,11.3),(-134.5,-105.75,11.3));rail((-129.5,-105.75,11.3),(-125.,-105.75,11.3))
    sling((-132,-96.44),11.3);finish()
    zone('West_GoodsLift',(-149,-98,4))
    sheet(-151,-100,13.4,11.,7.16,CINNAMON,'行李栈')
    lane((-151,-82.,0),(-151,-94.5,7.16),4.,WHARF)
    cargo((-150.91,-100,7.16),6.31,7.4,2.19,COBALT,pi/2)
    terrace(-145.1,-100,3.72,6.4,9.7,WHARF,.42,False)
    for n in (-102.83,-97.17):strut((-143.69,n),0.,9.28,STEEL,.349)
    lip((-143.24,-103.18,9.7),(-143.24,-96.82,9.7));lip((-140.1,-103.18,11.3),(-140.1,-96.82,11.3))
    terrace(-116,-82,7.4,8.2,5.75,WHARF);lane((-116,-63.,0),(-116,-77.9,5.75),4.34)
    cargo((-116,-82.1,5.75),5.5,6.8,1.93,PERSIMMON)
    terrace(-117.6,-89.5,3.56,6.8,7.78,SLATE)
    lip((-119.38,-92.87,7.78),(-119.38,-86.13,7.78));lip((-122,-92.87,9.04),(-122,-86.13,9.04))
    walk((-70,-32,5.1),(-103,-32,6.48),4.36,WHARF)
    terrace(-107,-32,8,8,6.48,WHARF);lane((-107,-36,6.48),(-107,-49,0),4.25)
    waypost(-98,-58,0,'西楼 · 西南',pi,BLUE);waypost(-136.45,-55,0,'西 楼 登 记',pi,CINNAMON)
    waypost(-109,-49,0,'二楼连廊',0,BLUE)
    for x,n,m in [(-113,-29,BLUE),(-92,-24,CINNAMON),(-99,-24,COBALT),(-113,-36,CINNAMON)]:cargo((x,n,0),3.55,6.05,2.25,m)
    finish()


def tower_crane():
    section('14 | Crane 02 / North Head')
    zone('Spreader_02',(117,69,4.2))
    lane((117,50.,0),(117,60.,6.),6.23,SLATE)
    terrace(117,64.,6.23,8.,6.,SKIN,.68)
    terrace(117,77.05,7.5,9.5,7.30,WHARF,.59)
    terrace(117,85.97,10.66,8.10,9.75,TAN,.73)
    slab((117,82.36,8.12),(10.66,.858,1.80),PERSIMMON,'Catch')
    lane((117,90.02,9.75),(117,101.52,16.86),5.7,WHARF)
    terrace(117,103.29,5.7,3.54,16.86,SLATE,.52)
    terrace(117,114.21,10.4,11.58,19.,SLATE,.95,False)
    slab((117,108.95,17.36),(10.4,1.06,1.41),PERSIMMON,'Ladderhead')
    for n,w,h in [(68.,3.1,6.),(72.30,3.68,7.3),(81.92,5.28,9.75),(105.06,2.78,16.86),(108.42,5.16,19.),(120.,5.16,19.)]:
        lip((117-w,n,h),(117+w,n,h),PERSIMMON if n==120 else LIME)
    sling((117.,118.),19.)
    strip((117.,110.2,19.013),(117.,116.9,19.013),.137,PALE)
    plaque((117.,72.13,6.61),'02 · 登 机',7.36,1.32,PERSIMMON,LAMP)
    plaque((117.,108.23,17.47),'02   /   灯   塔',8.39,1.58,INK,AMBER)
    for x in (113.9,120.1):beam((x,51.72,.06),(x,59.7,4.89),.261,PERSIMMON)
    finish()
    zone('Orange_Rig',(117,114,0))
    for sign in BOTH:
        x=117+sign*4.52
        for n in (109.41,118.6):
            strut((x,n),0.,18.05,PERSIMMON,1.04)
            for z in (1.09,7.63,13.6):
                box((x,n,z),(1.157,1.153,.39),COAL);box((x,n,z+.39),(1.135,1.131,.21),OCHRE)
            beam((x,n,5.4),(x,114.,12.84),.43,OCHRE)
            beam((x,n,13.),(x,114.,5.5),.43,OCHRE)
        for z in (5.36,12.9,16.7):box((x,114.,z),(.77,10.44,.66),PERSIMMON)
        rack((x,108.86,17.94),(x,119.86,17.94),1.12,PALE)
        x=117+sign*6.45
        strut((x,113.),0,32.4,PERSIMMON,1.25)
        for j in range(9):
            box((x,113.,j*3.5+2.1),(1.43,1.43,.18),INK);box((x,113.,j*3.5+2.3),(1.46,1.46,.15),PALE)
        for n in [84.,132.]:
            beam((x,113.,32.25),(x,n,25.4),.228,PALE);pole((x,113.,32.77),(x,n,26.09),.069,INK,5)
        rack((x,84.,26.24),(x,132.,26.24),1.87,OCHRE)
        box((x,113.,32.72),(1.09,1.09,.78),FIRE)
    for n in [84.,89.,96.,103.,110.,117.]:rack((110.55,n,26.24),(123.45,n,26.24),1.87,PERSIMMON)
    # A split trailing jib frames, but no longer bisects, the lighthouse.
    for s in BOTH:
        for n in (124.,131.):
            beam((117.+6.45*s,n-4.,26.13),(117.+4.44*s,n,26.13),.185,PERSIMMON)
            box((117.+5.445*s,n,26.13),(2.01,.157,.157),OCHRE)
            pole((117.+4.44*s,n,25.973),(117.+4.44*s,n,26.468),.099,AMBER)
    box((117,113,31.72),(13.9,1.17,1.38),OCHRE);box((117,113,30.89),(12.1,1.12,.26),LAMP)
    for x in (111.3,122.7):
        box((x,85.,23.654),(1.82,4.55,2.44),INK);box((x,85.,24.19),(1.84,4.57,.55),PERSIMMON)
    for n in (109.5,117.48):box((117,n,12.7),(9.,.359,.389),OCHRE)
    for x in (114.3,119.7):
        rack((x,90.31,9.68),(x,101.66,16.66),1.02,PERSIMMON)
        for n in (91.8,96.7):strut((x,n),0.,9.0+(n-90)*.61,PERSIMMON,.54)
    plaque((117,108.94,12.94),'02  /  北 岸 吊 臂',9.17,1.72,BLUE,LAMP)
    for x in (111.75,122.25):plaque((x,114.,17.42),'02 · 北 岸',8.55,1.65,INK,AMBER,-pi*.5 if x<117 else pi*.5)
    finish()
    zone('CounterweightWalk',(142,111,7))
    sheet(155.5,108,16.2,20.,8.1,BLUE,'配 重 机 房',1)
    lane((155.5,84.4,0),(155.5,98,8.1),5.65)
    cargo((156.32,108,8.1),6.4,12.1,2.25,CINNAMON);louvre(150,102.9,8.1,3.9,2.6)
    lip((147.4,111.1,8.1),(147.4,117.6,8.1))
    terrace(140.4,114.54,6.75,8.21,9.66,WHARF)
    lip((143.775,111.1,9.66),(143.775,117.6,9.66))
    lane((137.025,116,9.66),(129.,116,15.38),4.07)
    terrace(127.64,116,2.72,4.11,15.38,SLATE,.56,False)
    strut((127.8,116.),0.,14.82,IRON,1.03)
    terrace(124.65,116.,3.18,3.94,17.11,WHARF,.58,False)
    slab((124.65,116.,16.14),(3.18,3.94,.823),PERSIMMON,'Counter')
    lip((126.24,114.11,17.11),(126.24,117.89,17.11));lip((122.2,114.11,19.),(122.2,117.89,19.))
    sheet(134.6,84.87,14.64,12.66,7.72,COBALT,'北 岸 检 修')
    lane((134.6,64.8,0),(134.6,78.54,7.72),4.07)
    louvre(135.37,88.6,7.72,6.4,2.25)
    terrace(125.21,84.87,4.04,6.64,8.49,WHARF,.57,False)
    lip((123.19,81.63,8.49),(123.19,88.11,8.49))
    rail((141.5,79.67,7.72),(141.5,90.08,7.72));sleeve((127.58,89.16,7.72),1.67)
    waypost(112.,47.,0,'02 · 灯 塔',0,CINNAMON);waypost(107.,91.,0,'吊 机 · 向 南',pi,CINNAMON);finish()
    zone('Launch_HempAndBrass',(117,116,19))
    for side in BOTH:
        x=117.+5.33*side
        for n in [110.647,119.04]:
            box((x,n,18.886),(.588,1.36,.307),PERSIMMON)
            cyl((x,n,19.21),.211,.388,IRON,10)
            for z,r in [(19.08,.259),(19.387,.239)]:cyl((x,n,z),r,.094,BRASS,9)
            for k in range(3):cyl((x,n,19.163+.075*k),.225,.049,WHARF,12)
            cyl((x,n,19.466),.179,.07,AMBER,12)
        y=119.09;x=117.+side*5.574
        cyl((x,y,19.76),.113,1.95,STEEL,9)
        for z in (19.23,19.91,20.53):cyl((x,y,z),.127,.086,PALE,8)
        cyl((x,y,20.854),.175,.257,AMBER,10);cyl((x,y,21.012),.229,.071,INK,10)
        rescue_ring((x,y-.148,19.886))
        for n in (130.,113.):pole((x,y,20.97),(117.+side*6.46,n,24.625),.036,IRON)
        for n in range(15):
            zz=109.07+n*.724
            box((117.+side*3.971,zz,19.008),(2.231,.682,.012),WHARF if n%3 else WALNUT)
            for delta in (-.947,.947):cyl((117.+side*3.971+delta,zz,19.022),.041,.02,BRASS,6)
        for dx in (2.328,2.771):
            x=117.+side*dx
            box((x,114.21,19.014),(.153,11.493,.021),IRON);box((x,114.21,19.028),(.057,11.396,.016),BRASS)
        box((117.+side*2.547,114.21,19.012),(.292,11.52,.015),COAL)
        for i in range(39):box((117.+side*2.553,108.63+.292*i,19.027),(.211,.082,.019),STEEL,rz(side*.433))
        box((117.+side*4.015,119.752,19.02),(2.226,.423,.018),COAL)
        for i in range(6):box((117.+side*(3.062+.374*i),119.752,19.036),(.183,.44,.012),OCHRE,rz(-side*.4))
        for i in range(3):box((117.+side*1.886,119.72-i*.347,19.022),(.135,.22,.019),AMBER)
        strip((117.+side*1.71,112.26,19.018),(117.+side*1.71,115.43,19.018),.109,PALE)
    for i in range(3):
        n=110.67+i*2.178
        box((117.,n,19.008),(4.409,.069,.013),STEEL)
        for side in BOTH:
            for x in [.16,1.583]:cyl((117.+side*x,n,19.021),.061,.026,IRON,7)
    finish()


def island():
    section('15 | Last Light / lantern gallery and lifeboat landing')
    zone('The_Head',(117,154,0))
    slab((117,156,3.93),(12.17,21.92,14.1),BLUE,'Keep')
    terrace(117.,155.,15.8,28.,14.2,SKIN,.87,False)
    lip((109.22,141.,14.2),(124.78,141.,14.2),PERSIMMON);lip((109.22,169.,14.2),(124.78,169.,14.2))
    for x in (109.1,124.9):lip((x,141.14,14.2),(x,168.86,14.2))
    terrace(117.,138.8,10.81,4.4,11.87,WHARF,.51,False)
    lip((111.74,136.6,11.87),(122.26,136.6,11.87))
    for n in [137.4,140.2]:
        for x in (112.5,121.5):strut((x,n),-2.69,11.37,PERSIMMON,.825)
    slab((117,141.5,9.23),(15.19,.95,8.2),CINNAMON,'SeaWall')
    slab((117,143.18,1.02),(15.19,4.35,8.26),IRON,'Pier')
    for x in (109.9,124.1):
        strut((x,142.47),-2.89,13.36,OCHRE,.87)
        strut((x,167.86),-2.89,13.36,STEEL,.87)
        for n in [146.3,150.6,155.4,160.2,164.25]:beam((x,n,13.31),(117,n,7.13),.46,BRASS)
    for n in [144,146.2,148.4]:
        for x in [114.,120.]:box((x,n,14.224),(.294,.71,.027),PALE)
    compass(117.,151.,14.20)
    for x in (111.,123.):cowl((x,146.1,14.20),3.87)
    for x in (109.6,124.4):rail((x,152.,14.2),(x,164.,14.2),1.041,STEEL)
    plaque((117.,140.87,12.79),'北 岛 · 接 引 灯 塔',9.1,.91,INK,AMBER)
    for s in BOTH:
        x=117.+s*4.89
        strip((x,137.41,11.887),(x,140.806,11.887),.093,LIME)
        for j in range(10):box((x,137.761+.277*j,11.902),(.445,.122,.014),WALNUT)
        rescue_ring((117.+s*6.14,140.851,12.302))
        c=117.+s*5.449
        box((c,148.676,14.218),(1.681,2.827,.019),IRON);box((c,148.676,14.233),(1.386,2.572,.015),COAL)
        for j in range(16):box((c,147.551+j*.15,14.251),(1.369,.056,.028),STEEL)
        for n in [145.4,150.39,153.11]:box((117.+s*6.824,n,14.221),(.639,.139,.04),PERSIMMON)
    for j in range(12):box((117.,141.272+j*.241,14.211),(11.607,.209,.014),SLATE if j%2 else GRIT)
    for x in [111.43,122.56]:
        for j in range(8):box((x,141.317+j*.371,14.227),(.757,.147,.016),OCHRE,rz(.358))
    finish()
    zone('Fresnel_Lantern',(117,160,14.2))
    p=V((117,160,14.20))
    slab(p+Z*2.74,(8.6,8.6,5.48),SKIN,'Keeper')
    for i in BOTH:
        for j in BOTH:box(p+V((4.24*i,4.24*j,2.73)),(.22,.22,5.47),CINNAMON)
    box(p+V((0,-4.32,1.5)),(2.1,.16,3.),BLUE)
    for x in (-2.88,2.88):roundeye(p+V((x,-4.35,2.5)),.63)
    plaque(p+V((0,-4.44,4.23)),'信 号 站',6.71,1.17,CINNAMON,LAMP)
    for s in BOTH:
        box((117.+s*.829,155.42,15.721),(.059,.097,2.714),BRASS)
        box((117.+s*.422,155.469,16.228),(.641,.093,1.196),OCEAN)
        for j in range(3):box((117.+s*.422,155.411,15.911+.272*j),(.641,.072,.044),BRASS)
        cyl((117.+s*.21,155.344,15.283),.101,.133,BRASS,10,rx(pi*.5))
    box((117.,155.11,17.122),(3.09,1.407,.112),BLUE)
    box((117.,154.432,17.101),(2.933,.061,.148),LAMP)
    for j in range(5):
        a=j*3.76+5.48;b=a+3.76;r=4.917-j*.37
        lathe(p,[(a,r),(b,r-.37)],BONE if j%2 else PERSIMMON,24)
        ring(p+Z*a,r+.06,.26,.19,STEEL,24)
        for k in range(4):
            q=rz(k*pi*.5);roundeye(p+q@V((0,-r+.18,(a+b)*.5)),.46,q)
    collision(p+Z*14.88,(7.43,7.43,18.80),'Lighthouse')
    lathe(p,[(24.1,3.08),(25.04,5.05),(25.49,5.05),(25.73,4.67)],IRON,24)
    ring(p+Z*25.56,5.09,.22,.12,AMBER,24);ring(p+Z*27.06,4.91,.14,.14,PALE,24)
    for j in range(24):cyl(p+rz(j*tau/24.)@V((0,4.83,26.23)),.061,1.62,PALE,6)
    cyl(p+Z*28.09,2.79,4.87,OCEAN,12)
    for j in range(12):
        q=rz(j*tau/12);box(p+q@V((0,2.87,28.17)),(.137,.19,5.26),PALE,q)
    lathe(p,[(30.52,3.45),(31.1,3.45),(31.16,3.09),(33.26,.79),(33.68,.61),(34.1,.13)],PERSIMMON,18)
    cyl(p+Z*34.89,.108,2.09,STEEL,9);cyl(p+Z*35.93,.277,.367,FIRE,9);finish()
    zone('Power0_LastLight',p+Z*28.2)
    cyl(p+Z*28.09,2.83,4.78,AMBER,12)
    for j in range(7):ring(p+Z*(26.09+.68*j),2.869,.126,.126,LAMP,24)
    for n in [145.6,149.,152.1,155.8,159.1,162.6,166.2]:
        for x in [109.38,124.62]:box((x,n,14.22),(.17,.89,.049),ICE)
    finish()
    zone('Sea_Lamp_Channel',(73,149,0.))
    lamps=[]
    for j in range(5):
        n=131.+j*8.29;pair=[]
        for s in [0,1]:
            xy=(61.+17.33*s+3.56*sin(n*.09),n)
            if j==0:xy=(53.4,140.7) if s==0 else (59.65,121.8)
            if j==1:xy=(62.,143.2) if s==0 else (80.,137.)
            p=V((*xy,TIDE));pair.append(p)
            lathe(p,[(-.52,.74),(.42,1.13),(.83,.66),(1.13,.66)],PERSIMMON if s==0 else COBALT,9)
            cyl(p+Z*1.16,.691,.18,BONE,9);cyl(p+Z*2.24,.15,2.01,IRON,8);cyl(p+Z*3.28,.42,.85,OIL,9)
            cyl(p+Z*3.818,.53,.214,BRASS,9)
        lamps.append(pair)
    finish()
    for j,pair in enumerate(lamps):
        zone('PilotLight_%d'%(4-j),sum(pair,V((0,0,0)))*.5)
        for s,p in enumerate(pair):
            cyl(p+Z*3.28,.456,.913,AMBER if s==0 else ICE,9)
            ring(p+Z*.46,1.11,.068,.096,LAMP,9)
        finish()
    zone('Island_Rocks',(117,158,0))
    for sign in BOTH:
        for j in range(5):
            x=117+sign*(8.23+rnd.uniform(.1,2.93));n=146.+j*4.66
            h=rnd.uniform(2.43,7.1);w=rnd.uniform(5.13,7.23);d=rnd.uniform(4.92,7.3)
            col=rnd.choice(['r9d9c91','r7c8788','r64717a','ra7a18c'])
            slab((x,n,(h-3.)*.5),(w,d,h+3.),col,'Basalt',rz(sign*.15),.42)
            for k in range(3):
                t=rnd.uniform(-2.21,2.21);p=V((x+sign*w*.61,n+t,-2.84))
                lathe(p,[(0.,3.13),(1.64,2.31),(rnd.uniform(2.4,4.12),1.11)],col,6)
        for j in range(3):slab((117+sign*(2.84+j*3.13),170.11,-.79),(4.,5.18,5.64),'r869199','Basalt',rz(.24),.43)
    for j in range(6):
        n=143.19+j*4.1
        for side in BOTH:
            x=117+side*6.3
            slab((x,n,3.72),(3.37,3.85,11.96),'r7f8380','Basalt',rz(.11),.27)
            beam((x,n,9.671),(117+side*7.76,n,13.37),.441,BRASS)
    finish()
    zone('Extension_Catwalk',(149,138,4))
    lane((160,121,0),(160,144.,8.38),4.8,TAN)
    terrace(160.,148.,8.,8.,8.38,WHARF,.57,False)
    for i in BOTH:
        strut((160+i*3.,148.),-2.9,7.81,STEEL,.71)
        rack((160+i*2.2,121.,-.52),(160+i*2.2,144.,7.86),1.07,BRASS)
    for x,w,h,n,d in [(148.18,6.45,9.89,148.,4.23),(137.61,7.06,11.77,148.,3.87),(129.16,3.42,13.55,148.,3.41)]:
        face((x,n),w,d,h,WHARF,.67,'Service')
        slab((x,n,h*.5-1.86),(w*.46,d*.55,h+2.38),STEEL,'Chimney')
        for side in BOTH:
            lip((x+side*w*.5,n-d*.47,h),(x+side*w*.5,n+d*.47,h))
            beam((x,n,h-3.3),(x+side*w*.43,n,h-.67),.36,IRON)
            for j in BOTH:beam((x+j*w*.214,148.+side*d*.261,h-3.04),(x+j*(w*.5-.38),148.+side*(d*.5-.28),h-.66),.166,PERSIMMON)
        for z in [1.,4.,7.]:
            box((x,n,z),(w*.46+.18,d*.55+.18,.49),CINNAMON)
            box((x,n,z+.23),(w*.46+.19,d*.55+.19,.11),AMBER)
        box((x,148.-d*.5+.006,h-.433),(w-.234,.073,.213),OCHRE)
        for j in range(7):box((x+(j-3)*w*.118,148.-d*.5-.037,h-.432),(.184,.042,.218),INK,ry(.372))
    for x,r in [(129.16,1.845),(137.61,2.094),(148.18,2.288),(160.,4.328)]:
        slab((x,148.,-2.776),(r*1.666,r*1.52,3.814),'r586472','Anchor',Q,.252)
        sink=.52 if x==160. else 0.
        lathe((x,148.,-4.317-sink),[(0.,r*1.614),(1.93,r*1.35),(3.41,r),(3.688,r*.951),(3.79,r*.89)],'r66797c',10)
        cyl((x,148.,-.883-sink),r+.04,.127,CINNAMON,10)
        for j in range(10):
            q=rz(tau*j/10);box(V((x,148.,-.99-sink))+q@(X*r*.97),(.125,.41,.307),IRON,q)
    waypost(164.,116.,0,'灯 塔 · 检 修 道',0,BLUE);finish()


def sea_warehouse():
    section('16 | Outer Chandlery / rigging and coracles')
    zone('Rescue_Stores',(-146.,71.,2.))
    terrace(-146,78,19.,14.,10.,TAN,.87,False)
    for side in BOTH:
        x=-146+side*8.91
        for n in (71.6,84.4):strut((x,n),0,9.13,CINNAMON,.82)
        for n in (74.34,81.66):
            slab((x,n,4.45),(.71,4.66,8.9),COBALT,'Doors')
            box((x+side*.364,n,6.96),(.084,4.16,2.21),OCEAN)
            for j in (-1,0,1):box((x+side*.424,n+j*1.29,6.96),(.10,.106,2.21),STEEL)
            rescue_ring((x+side*.45,n,2.76),side*pi*.5)
        slab((-146+side*6.32,78,3.69),(3.76,4.,7.38),CINNAMON,'Cabinet')
        for n in (74.8,81.2):slalom((-146+side*5.91,n-.38,0),(-146+side*5.91,n+.38,0),4.28)
    for n in (71.35,84.65):rack((-154.63,n,9.09),(-137.37,n,9.09),1.26,CINNAMON)
    for n in [72.43,76.14,79.86,83.57]:
        box((-146,n,8.83),(18.1,.43,.48),IRON);box((-146,n,8.51),(10.21,.19,.17),LAMP)
    plaque((-146,70.87,8.17),'海 事 仓  ·  外 仓',12.78,1.28,CINNAMON,LAMP)
    plaque((-146,85.13,8.17),'外 仓  /  RESCUE',12.78,1.28,BLUE,LAMP,pi)
    lip((-155.,71.,10.),(-137.,71.,10.));lip((-155.5,71.63,10.),(-155.5,84.67,10.))
    lane((-146,47.,0),(-146,56.25,5.3),5.,WHARF)
    terrace(-146,59.3,8.45,6.1,5.3,SKIN,.47)
    terrace(-146,65.,6.61,5.24,7.79,WHARF,.51)
    slab((-146,62.79,6.16),(6.61,.82,2.23),PERSIMMON,'Gripper')
    for n in (62.38,67.62):lip((-149.23,n,7.79),(-142.77,n,7.79))
    sheet(-165.8,77.,12.34,15.,6.21,COBALT,'守 夜 室')
    lane((-165.8,95.4,0),(-165.8,84.5,6.21),5.1)
    cargo((-165.12,77.,6.21),8.26,8.36,2.05,PERSIMMON)
    terrace(-160.3,77.,2.52,5.22,8.4,WHARF,.53,False)
    for x in (-151.67,-140.33):
        strut((x,83.),10.,13.24,STEEL,.18);rescue_ring((x,82.81,11.6))
    span((-151.67,83.,13.2),(-140.33,83.,13.2),.43,.041,BRASS)
    for j in range(5):box((-146.+(j-2)*1.62,83.,12.78+(j-2)**2*.031),(.31,.21,.199),LAMP)
    sleeve((-154.4,84.,10.),.93);compass(-146,77,10);waypost(-139,48.5,0,'救生圈 · 外仓',0,CINNAMON)
    finish()
    zone('Power1_Signalling',(-146.,76.,10))
    for x in [-154.,-138.]:
        for k in range(5):box((x,73.+k*2.5,10.023),(.178,1.17,.049),ICE)
    finish()

def east_freezer():
    section('17 | Eastern Ice / capacitor exchange')
    zone('Ice_Compressor',(144,-103,9.))
    sheet(144,-103.,17.,13.,11.4,'396785','冷 库  ·  东 机 房',1)
    for x in (138.2,149.8):
        louvre(x,-104.4,11.4,4.11,2.77)
        for n in (-107.4,-101.4):
            cyl((x,n,12.94),1.107,3.08,IRON,12);collision((x,n,12.94),(2.01,2.01,3.08),'Cooler')
            for j in range(3):ring((x,n,12.2+j*.86),1.143,.123,.213,STEEL,12)
            pole((x,n,14.5),(x,-104.4,14.5),.135,BRASS)
        pole((x,-104.4,14.5),(x,-104.4,12.4),.12,IRON)
    lip((135.63,-96.5,11.4),(152.37,-96.5,11.4));lip((135.5,-108.9,11.4),(135.5,-97.1,11.4));compass(144,-103,11.4)
    terrace(144.,-89.,7.26,8.68,9.61,SLATE,.68);lip((140.54,-93.34,9.61),(147.46,-93.34,9.61))
    lane((144,-77.,4.8),(144,-84.66,9.61),4.18,TAN)
    terrace(144.,-70.5,7.26,13.,4.80,SLATE,.58)
    lane((144.,-55.6,0),(144,-64,4.80),5.01,WHARF)
    slalom((144.,-68.6,4.8),(144.,-70.28,4.8),6.96,1.26)
    plaque((144.,-68.47,7.72),'低 梁',4.15,.76,BLUE,LAMP,pi)
    waypost(138,-55.5,0,'东机房 · 屋顶',pi,BLUE)
    sheet(123.1,-103,15.,15.,6.79,COBALT,'冰 库 压 缩')
    lane((123.,-83.,0),(123.,-95.5,6.79),5.,WHARF)
    cargo((123.,-103.,6.79),8.6,7.1,2.26,BLUE)
    terrace(129.74,-103.,4.77,5.14,9.43,WHARF,.69,False)
    for n in (-104.96,-101.04):strut((131.46,n),0.,8.74)
    lip((132.125,-105.44,9.43),(132.125,-100.56,9.43))
    for n in (-104.8,-101.2):
        pole((112.,n,0),(112.,n,4.74),.293,BRASS);pole((112.,n,4.74),(115.6,n,4.74),.293,BRASS)
        collision((112.,n,2.37),(.62,.62,4.74),'Pipe')
    finish()
    zone('Power2_FrostCircuit',(144,-103,11.4))
    for x in (138.2,149.8):
        for n in (-107.4,-101.4):ring((x,n,14.32),1.151,.211,.279,ICE,12)
    for n in (-104.8,-101.2):
        for j in range(5):cyl((112.,n,.51+.83*j),.317,.211,ICE,8)
    finish()

def west_head():
    section('18 | Sighing Cliffs / lee of the headland')
    zone('Whistle_Battery',(-159,-4,4))
    sheet(-163.,-4.,14.,19.,11.4,COBALT,'西 崖 观 风 台',1)
    lane((-163.,-32.,0),(-163.,-13.5,11.4),5.3)
    sleeve((-168.,3.18,11.4),1.55)
    lip((-170.,-9.11,11.4),(-170.,1.11,11.4),PERSIMMON)
    for i in BOTH:
        for j in range(3):strip((-169.+.47*j,-4.+i*.14,11.42),(-167.7+.47*j,-4.+i*1.75,11.42),.186,PERSIMMON)
    strip((-157.,-4.,11.419),(-167.34,-4.,11.419),.115,BONE)
    terrace(-196.5,-4.,8.,5.9,11.4,WHARF,.67,False)
    lip((-192.5,-6.91,11.4),(-192.5,-1.09,11.4))
    slab((-196.5,-4.,3.834),(6.41,5.16,13.78),'r8f9da5','Reef')
    # Basalt shore shoes, rusted tide gauge and the open resonators echoing
    # the seven chimes. All dressings remain below the grabbable overhang.
    weather=random.Random(6726)
    for side in BOTH:
        for j in range(4):
            x=-199.03+1.676*j;n=-4.+side*(2.371+weather.uniform(-.24,.274))
            h=weather.uniform(4.28,7.13)
            q=rz(weather.uniform(-.23,.23))@ry(.077*side)
            lathe((x,n,-3.169),[(0.,1.465),(h*.52,1.087),(h,.627)],'r889a9b' if j%2 else 'r718f93',6,q)
        for n in (-6.31,-1.69):
            x=-196.5+side*3.296
            beam((x,n,-2.703),(x,n,10.601),.278,IRON)
            beam((x,n,5.833),(x+.597*side,n,10.67),.246,BRASS)
            for j in range(4):box((x,n,.88+2.451*j),(.311,.355,.188),PALE)
        for j in range(3):
            n=-5.79+j*1.83;x=-196.5+side*3.212
            lathe((x,n,-2.906),[(0.,1.362),(1.913,1.07),(3.962+weather.uniform(-1.,1.),.71)],'r7b8a8e',6)
    for z in (1.27,4.16,8.84,10.411):
        box((-196.5,-4.,z),(6.651,5.496,.247),IRON)
        box((-196.5,-4.,z+.046),(6.707,5.532,.065),PERSIMMON if z<5 else BONE)
    for j in range(7):
        n=-4.+(j-3)*.469;h=3.825-.21*j;x=-193.116
        cyl((x,n,8.79-h*.5),.174,h,BRASS,9)
        for z in [8.57,8.79-h+.24]:cyl((x,n,z),.198,.119,STEEL,9)
        lathe((x,n,8.79-h),[(0.,.213),(.216,.168)],BRASS,9)
    for i in BOTH:
        n=-4.+i*1.968
        box((-193.187,n,4.322),(.261,.312,8.82),CINNAMON)
        for j in range(16):
            box((-193.046,n,.794+.497*j),(.048,.271 if j%4==0 else .124,.047),LAMP if j%4==0 else PALE)
        beam((-193.105,n,4.115),(-192.904,-4.,1.54),.164,PALE)
    rescue_ring((-193.018,-4.,3.214),pi*.5)
    plaque((-193.053,-4.,9.542),'西 崖  /  WIND',3.913,.692,BLUE,LAMP,pi*.5)
    for i in BOTH:
        box((-196.5,-4.+i*2.71,10.13),(7.9,.202,.47),PERSIMMON)
        beam((-199.86,-4+i*2.58,10.78),(-196.5,-4+i*2.58,6.34),.346,BRASS)
        strut((-199.86,-4.+i*2.42),11.4,14.2,BRASS,.16)
    pole((-199.86,-6.42,14.19),(-199.86,-1.58,14.19),.087,STEEL)
    for i in range(7):
        n=-4.+(i-3)*.57;h=1.34-.12*i
        pole((-199.86,n,14.19),(-199.86,n,13.47),.022,IRON,5)
        cyl((-199.86,n,13.47-.5*h),.091,h,BRASS,7);cyl((-199.86,n,13.47-h),.107,.064,AMBER,7)
    compass(-196.5,-4.,11.4,1.11)
    floor(-185.26,-176.74,-8.26,.26,IRON,-.29,True)
    windmill(-181,-4.,-.29,3.99)
    for n in (-10.,2.0):sleeve((-174.,n,0),1.65)
    waypost(-157.5,-31.3,0,'西 崖 · 借 风',0,COBALT);finish()

def organ():
    section('19 | Northern keys / stepped acoustic shell')
    zone('Bellows',(-27,118,3))
    terrace(-27,118.,14.,12.,6.4,WHARF,.65,False)
    for x in (-33.2,-20.8):
        for n in (112.76,123.24):strut((x,n),0,5.75,PERSIMMON,.73)
    for i in range(-8,9):
        x=-27.+.72*i;n=122.5-.024*i*i
        h=2.97+1.61*(.56+.44*cos(i*.77))+.26*abs(i)
        cyl((x,n,6.4+h*.5),.293,h,BRASS,10);collision((x,n,6.4+h*.5),(.54,.54,h),'Pipe')
        cyl((x,n,6.4+h*.3),.309,.18,INK,10);ring((x,n,6.39+h),.34,.12,.14,STEEL,10)
        cyl((x,n,6.397+h),.264,.02,COAL,10);box((x,n-.292,7.47),(.277,.06,.399),OIL)
        box((x,n-.323,7.64),(.24,.056,.067),LAMP)
    compass(-27.,118.,6.4,1.17)
    for idx in range(4):
        x=-49+idx*4.;h=(idx+1)*1.32
        face((x,118.),4.,5.05,h,WHARF,h);lip((x-2.,115.5,h),(x-2.,120.5,h))
    lip((-34.,115.54,6.4),(-34.,120.46,6.4))
    H.bench(-27.,120.,pi)
    sheet(-27.,103.,11.8,11.8,4.8,'657762','北 岸 · 风 琴 亭')
    lane((-42.,103.,0),(-32.9,103.,4.8),3.5)
    lip((-32.78,108.9,4.8),(-21.22,108.9,4.8));lip((-32.78,112.,6.4),(-21.22,112.,6.4));finish()


def south_span():
    section('20 | Sounding Bridge / cables and inspection rafters')
    zone('South_Promenade',(0,-153.,0.))
    for side in BOTH:
        x=130*side
        terrace(x,-153.,13.,10.,9.2,SLATE,.77,False)
        for s in BOTH:
            for i in BOTH:strut((x+4.22*s,-153+2.92*i),-3.,8.43,STEEL,1.33)
        lane((x,-125,0),(x,-148,9.2),6.48,WHARF)
        for i in BOTH:
            rack((x+2.93*i,-125,-.66),(x+2.93*i,-148,8.54),1.21,IRON)
            strut((x+2.96*i,-139.),-3.,5.,IRON,.78)
        waypost(x+side*4.,-122.,0,'南 湾 索 桥',pi,CINNAMON)
    for a,b in [(-123.5,-45.),(-45.,45.),(45.,123.5)]:
        lane((a,-153.,9.2),(b,-153.,9.2),8.1,SLATE,'Viaduct',1.11,False)
        for s in BOTH:
            n=-153.+3.67*s
            rack((a,n,8.09),(b,n,8.09),2.19,IRON)
            strip((a,n,9.214),(b,n,9.214),.116,PALE)
            number=round((b-a)/4.)
            for j in range(number):
                x=a+(b-a)*((j+.5)/number)
                box((x,n,9.224),(.75,.159,.012),AMBER if j%2 else BONE)
                box((x,-153.+1.06*s,9.21),(1.14,.135,.017),BONE)
    for center in [-96.,-17.,17.,96.]:
        for side in BOTH:
            rail((center-2.,-153.+3.66*side,9.2),(center+2.,-153.+3.66*side,9.2))
            if abs(center)>90:cowl((center,-153.+3.487*side,9.2),4.07)
    finish()
    zone('Catenaries',(0,-153,16))
    for s in BOTH:
        x=s*45
        for t in BOTH:
            n=-153.+t*4.72
            slab((x,n,.91),(6.55,4.06,8.05),STEEL,'Caisson')
            strut((x,n),4.94,37.66,PALE,2.)
            for z in (5.44,8.34,17.,34.36,37.43):box((x,n,z),(2.3,2.3,.67),CINNAMON)
            cyl((x,n,38.),.56,.51,FIRE,9)
            for j in range(8):box((x,n+1.012*t,11.+j*2.71),(1.13,.065,1.32),PERSIMMON)
            for j in range(1,10):
                pole((x,n,22.+j*1.53),(x+s*(8.*j),n,8.52),.086,STEEL if j%3 else OCHRE,5)
                pole((x,n,22.+j*1.53),(x-s*(4.84*j),n,8.52),.086,BONE if j%3 else OCHRE,5)
        slab((x,-153.,35.),(1.72,10.49,1.32),PERSIMMON,'Brace')
        box((x,-153.,34.22),(1.76,8.61,.25),AMBER)
        slab((x,-153.,7.88),(5.61,12.69,2.64),IRON,'Maintenance')
        lane((x+s*35.,-153.,9.2),(x+s*18.2,-153.,16.67),3.23,WHARF)
        terrace(x+s*15.2,-153.,6.,4.12,16.67,WHARF,.43,False)
        for i in BOTH:strut((x+s*16.4,-153.+1.249*i),9.2,16.24,STEEL,.297)
        terrace(x+s*5.02,-153.,7.12,4.31,18.68,TAN,.62,False)
        lip((x+s*8.58,-155.09,18.68),(x+s*8.58,-150.91,18.68))
        strut((x+s*3.34,-153.),9.2,18.06,STEEL,.82)
        lane((x+s*1.46,-153.,18.68),(x-s*8.,-153.,22.1),3.98,WHARF)
        rack((x+s*1.46,-153.,18.13),(x-s*8.,-153.,21.55),1.22,PERSIMMON)
        lane((x-s*8.,-153.,22.1),(s*19.7,-153.,22.1),2.51,SLATE,'Catwalk')
        rack((x-s*8.,-153.,21.7),(s*19.7,-153.,21.7),1.3,PERSIMMON)
        terrace(12.*s,-153.,8.1,3.14,23.13,WHARF,.61,False)
        lip((16.05*s,-154.53,23.13),(16.05*s,-151.47,23.13))
        for q in BOTH:
            pole((x,-153.+4.72*q,33.41),(12.*s,-153.+1.43*q,22.65),.107,STEEL)
            pole((x,-153.+4.72*q,31.22),(19.7*s,-153.+1.11*q,21.59),.073,BRASS)
            pole((x,-153.+4.72*q,35.14),(4.*s,-153.+3.21*q,23.46),.125,PERSIMMON)
    terrace(0.,-153.,9.18,7.67,24.,SLATE,.68,False)
    for side in BOTH:
        lip((side*4.59,-156.44,24.),(side*4.59,-149.56,24.))
        strut((side*3.9,-153.+side*3.374),9.2,23.32,IRON,.71)
        ring((0,-153.+side*3.72,27.46),3.492,.378,.23,CINNAMON,36,rx(pi*.5))
        ring((0,-153.+side*3.72,27.46),3.21,.115,.259,BRASS,36,rx(pi*.5))
    compass(0,-153,24,1.826);finish()
    zone('LowerSounding',(0,-96,0))
    for x,n,w,d,z in [(-60,-102,12,11,.47),(0,-115,13,11,2.85),(60,-102,12,11,.47)]:
        floor(x-w*.5,x+w*.5,n-d*.5,n+d*.5,WHARF,z,True)
        for s in BOTH:
            cowl((x+4.88*s,n-3.98,z),3.87)
            cleat((x+4.8*s,n+4.,z))
        rail((x-3.68,n-5.28,z),(x+3.68,n-5.28,z))
    for s in BOTH:
        walk((s*60.,-65.,0),(s*60.,-96.5,.47),4.05)
        walk((s*54.,-102.,.47),(s*6.5,-115.,2.85),3.618)
    finish()

def graving_dock():
    section('22 | Repair ship / drydock and lower deck')
    zone('Shipwright',(130,0,0))
    slab((130,-4,-.77),(17.,51.,4.38),BLUE,'Hull')
    face((130,-4),17.68,51.71,1.97,WHARF,.55)
    for side in BOTH:
        x=130+8.51*side
        strip((x,-29.78,1.4),(x,21.78,1.4),.39,CINNAMON,.97)
        for n in range(-27,22,4):roundeye((x+side*.21,n,.32),.48,rz(side*pi*.5))
        for n in [-27.,-9.,11.,20.]:cleat((x-side*.57,n,1.97),pi*.5)
        rail((x,-26.,1.97),(x,-21.,1.97));rail((x,13.,1.97),(x,18.,1.97))
    lane((113.,-15.,0),(121.16,-15.,1.97),3.62,WHARF)
    lane((138.84,7.,1.97),(148.,7.,0),3.27,WHARF)
    for j in BOTH:
        cargo((130+4.02*j,-21.,1.97),4.46,10.8,2.19,COBALT if j>0 else PERSIMMON)
        cargo((130+4.02*j,12.2,1.97),4.57,7.9,2.36,CINNAMON if j>0 else PALE)
    terrace(130.,-2.,13.41,11.23,6.87,TAN,.47,False)
    slab((130.,-2.,4.18),(12.03,9.82,4.42),BONE,'Cabin')
    for side in BOTH:
        box((130.,-2.+4.914*side,5.42),(11.42,.092,1.31),OCEAN)
        for j in range(-3,4):box((130.+1.41*j,-2.+4.983*side,5.42),(.124,.094,1.37),IRON)
    lane((130.,-17.11,1.97),(130.,-7.615,6.87),2.76,WHARF)
    strut((130.,1.84),6.87,16.42,PERSIMMON,.37)
    cyl((130.,1.84,16.66),.25,.49,LAMP,8)
    for side in BOTH:pole((130.,1.84,15.73),(130.+side*6.55,1.84,7.18),.05,STEEL,4)
    plaque((130.,-7.805,6.49),'海  巡   /   09',7.21,.979,BLUE,LAMP)
    terrace(111.,-2.,4.,9.,5.7,WHARF);terrace(150.,-2.,4.,9.,5.88,WHARF)
    lane((111.,-18.,0),(111.,-6.5,5.7),3.61);lane((150.,15.,0),(150.,2.5,5.88),3.61)
    for x,z in [(118.,6.22),(141.55,6.27)]:
        terrace(x,-2.,5.64,4.,z,WHARF,.52,False)
        strut((x,-2.),-2.7,5.69,STEEL,.27)
        for n in [-3.871,-.129]:strip((x-2.722,n,z+.01),(x+2.722,n,z+.01),.141,OCHRE)
        for j in BOTH:
            lip((x+2.82*j,-3.88,z),(x+2.82*j,-.12,z))
            box((x,-2.+j*.91,z+.01),(.186,.702,.022),PALE)
    walk((113.,-37.,0.),(148.,-37.,0.),4.7);walk((113.,25.,0.),(148.,25.,0.),5.19)
    # Physical landing references use the same 1.75m radius as the trial.
    for x,z in [(150.,5.88),(130.,6.87),(111.,5.7)]:
        p=V((x,-2.,z))
        for r,c,w in [(1.75,BRASS,.157),(1.561,PALE,.076),(1.39,BRASS,.042)]:ring(p+Z*.014,r,w,.02,c,32)
        for i in range(8):
            q=rz(i*pi*.25);box(p+q@X*1.668+Z*.035,(.13,.194,.024),AMBER,q)
        cyl(p+Z*.011,.436,.029,BLUE,18)
        for j in BOTH:
            strip(p+Z*.031,p+V((.344*j,.179,.031)),.092,PALE)
            box(p+Y*j*1.84+Z*.015,(2.26,.131,.026),OCHRE)
    for s in BOTH:
        for j in range(3):
            x=130.+s*(3.41+.433*j)
            box((x,-2.,6.889),(.163,3.745,.022),PALE if j!=1 else OCHRE)
        for j in BOTH:box((130.+s*4.831,-2.+j*.394,6.89),(.168,1.028,.027),OCHRE,rz(j*s*.563))
    for x,z in [(151.86,5.88),(109.14,5.7)]:
        rail((x,.52,z),(x,1.84,z));rail((x,-5.84,z),(x,-4.52,z))
    finish()

def forecourt():
    section('23 | Inner bay / sheltered ferry forecourt')
    zone('SignalTracks',(0,-16,0))
    for side in BOTH:
        x=3.58*side
        box((x,-16.4,.009),(3.83,14.85,.014),WHARF)
        for n in range(18):box((x,-23.55+.82*n,.018),(3.71,.034,.011),IRON)
        for i in BOTH:
            box((x+1.766*i,-16.4,.019),(.137,14.73,.018),BRASS)
            for j in range(8):box((x+1.766*i,-23.+1.91*j,.031),(.072,.24,.011),PALE)
        box((side*10.91,-18.16,.009),(9.77,11.22,.013),GRIT)
        for j in range(4):
            box((side*(6.76+j*2.51),-18.16,.017),(.079,10.11,.012),SAND)
            box((side*10.91,-23.17+j*3.19,.018),(9.22,.071,.013),IRON)
            box((side*11.47,-21.84+j*.73,.025),(1.6,.211,.023),OCHRE,rz(side*.39))
        box((side*6.06,-17.66,.013),(.54,11.92,.016),INK)
        for j in range(34):box((side*6.06,-23.32+j*.337,.022),(.494,.163,.016),IRON)
        rescue_ring((side*6.67,-6.81,1.44));cleat((side*13.47,-23.44,.014))
        H.lifering((side*14.1,-23.84,-.8),.57)
        cargo((side*11.95,-18.6,0),3.16,5.46,1.52,COBALT if side>0 else CINNAMON)
        louvre(side*12.28,-18.31,1.52,1.87,2.42)
        for j in range(2):
            p=V((side*(7.29+2.15*j),-22.76,0))
            cyl(p+Z*.45,.56,.9,CINNAMON,12);collision(p+Z*.45,(.96,.96,.9),'Moorage')
            cyl(p+Z*.91,.619,.11,STEEL,12);ring(p+Z*.95,.477,.12,.1,OCHRE,12)
    for i in range(14):box((-3.426+.527*i,-13.19,.042),(.347,1.167,.012),BONE)
    for r,mat in [(2.14,INK),(2.31,BRASS),(2.48,OCHRE)]:ring((0,-9.39,.015),r,.069,.014,mat,44)
    for j in range(12):
        q=rz(j*tau/12);box(V((0,-9.39,.027))+q@X*2.33,(.285,.101,.011),BONE,q)
    finish()


def fresco(a,b,h,c=BLUE,glazing=GLOW):
    """Glazed plank wall facing right of segment."""
    a,b=V(a),V(b);v=b-a;w=v.length
    q=rz(atan2(v.y,v.x));o=(a+b)*.5
    def pt(x,r,z):return o+q@V((x,-r,z))
    slab(pt(0,0,h*.5),(w,.26,h),c,'Wall',q)
    y=.158
    box(pt(0,y,.43),(w,.094,.74),WALNUT,q);box(pt(0,y,h-.25),(w,.125,.43),COAL,q)
    m=max(2,round(w/1.96))
    for j in range(m):
        x=w*((j+.5)/m-.5)
        box(pt(x,y,h*.535),(w/m-.17,.072,h-.12*h-1.78),glazing,q)
        box(pt(x,y+.05,1.08),(w/m-.12,.168,.12),BRASS,q)
        box(pt(x,y+.04,h*.62),(w/m-.11,.083,.089),PALE,q)
        box(pt(x,y+.061,h-.76),(w/m-.41,.06,.08),AMBER if j%2 else LAMP,q)
    for j in range(m+1):box(pt(w*(j/m-.5),y+.04,h*.5),(.121,.195,h),WALNUT,q)
def fish(p,q,r,paint,accent=PERSIMMON):
    p=V(p);tr=lambda x,y,z:p+q@V((x,y,z))*r
    for s in BOTH:
        vs=[tr(0.,0.,.69),tr(1.165*s,.2,.659),tr(.935*s,.11,.26),tr(.684*s,.052,.04),
            tr(.358*s,-.077,-.143),tr(.414*s,.024,-.596),tr(.63*s,.032,-.984),
            tr(0.,0.,-.747),tr(0.,-.163,-.028),tr(.538*s,-.11,.365),tr(.142*s,-.122,.235)]
        for ix,col in [((0,1,9),accent),((1,2,9),paint),((9,2,3),PALE),((9,3,4),paint),
                       ((4,5,8),accent),((5,6,7,8),paint),((0,9,10),PALE),((9,4,10),paint),
                       ((0,10,8),accent),((8,10,4),PALE)]:mesh(vs,[ix],col)
        for i,j in [(0,1),(1,2),(2,3),(3,4),(4,5),(5,6),(6,7),(9,8),(0,8),(8,7)]:beam(vs[i],vs[j],.024*r,WALNUT)
        tip=vs[6]
        for j in range(7):
            next=tip+q@V((s*.09*cos(j*.96),.18+.063*sin(j*.86),-.21))*r
            t=q@(X*.035*r)
            mesh([tip+t,tip-t,next-t,next+t],[(0,1,2,3)],paint if j%3 else accent)
            tip=next
def canvas(a,b,center_width,mat,thick=.16):
    a,b=V(a),V(b);v=b-a
    q=rz(atan2(-v.x,v.y))@rx(atan2(v.z,hypot(v.x,v.y)))
    c=(a+b)/2-q@Z*(thick*.5)
    slab(c,(center_width,v.length,thick),mat,'Canvas',q)
    for s in BOTH:
        box(c+q@X*(center_width*.5-.077),(.14,v.length+.09,thick+.05),BRASS,q)
        box(c+q@Y*(v.length*.5-.037),(center_width,.084,thick+.04),PALE,q)
    h=round(center_width/1.91)
    for i in range(h):box(c+q@V((center_width*((i+.5)/h-.5),0,-thick*.5)),(.081,v.length,.087),IRON,q)
def stall_bench(x,n,yaw,kite=False):
    p=V((x,n,0));q=rz(yaw);tr=lambda a,b,h:p+q@V((a,b,h))
    collision(tr(0,0,.48),(4.42,1.06,.96),'Stall',q)
    box(tr(0,0,.893),(4.42,1.11,.14),WHARF,q);box(tr(0,0,.411),(4.09,.862,.822),CINNAMON if kite else BLUE,q)
    for i in BOTH:
        box(tr(0,.43*i,.53),(3.84,.085,.422),WALNUT,q)
        for j in BOTH:box(tr(2.048*j,.45*i,.433),(.14,.145,.87),IRON,q)
        box(tr(0,.442*i,.14),(4.134,.083,.092),BRASS,q)
    for j in range(6):
        x=-1.78+.652*j;color=[LIME,PERSIMMON,PALE,BRASS,OCHRE,COBALT][j]
        if kite:
            box(tr(x,.201,.994),(.483,.46,.06),color,q@rz(.052*j))
            pole(tr(x-.251,-.186,1.014),tr(x+.28,-.144,1.014),.054,color,8)
        else:
            cyl(tr(x,0,.986),.176,.034,WALNUT,8)
            lathe(tr(x,0,.993),[(0,.076),(.083,.126),(.142,.13)],PALE,8)
            cyl(tr(x,0,1.138),.119,.007,CINNAMON,8)
def bark_stairs(x,n,z,d,width,rise,run,count):
    start=V((x,n,z));q=rz(d);end=start+q@V((0,run,rise))
    lane(start,end,width,WHARF,'Stair',.33,False)
    for i in range(count):
        b=start.lerp(end,(i+.5)/count)
        box(b-Z*.028,(width-.41,run/count+.01,.11),WHARF,q)
        box(b-q@Y*(run/count*.449)+Z*.019,(width-.42,.046,.013),PALE,q)

def reed_boutique():
    """Paper-spar and line workshop. Low details are confined to the counter;
    hand-tied tools and wall stock stay outside the through line."""
    # A sun-bleached oak floor, repaired with two strips in lighter timber.
    box((-145.,-22.19,.009),(15.52,10.051,.022),WALNUT)
    collision((-145.,-22.19,-.041),(15.52,10.051,.126),'StallFloor')
    for y in (-21.48,-25.741):
        box((-145.,y,.021),(15.443,.403,.016),WHARF)
        for x in (-151.76,-149.22,-145.42,-140.76,-137.99):box((x,y,.036),(.047,.368,.017),BRASS)
    for i in range(13):box((-152.629+1.271*i,-22.2,.031),(.018,9.925,.008),CINNAMON)
    for i in range(2):
        # Two cotton runners and registration dots rather than a route path.
        x=-141.01-i*5.34
        box((x,-24.254,.041),(3.68,5.804,.012),BLUE if i==0 else CINNAMON)
        for sign in BOTH:
            for k in range(2):
                box((x+(1.686-.113*k)*sign,-24.254,.051),(.041,5.756,.007),PALE)
                box((x,-24.254+sign*(2.731-.09*k),.052),(3.529,.045,.008),BRASS if k==1 else BONE)
            for j in range(7):
                box((x+(j-3)*.444,-24.254+sign*2.445,.052),(.128,.128,.01),OCHRE,rz(pi*.25))
        # Swallow outline in two inks woven into the mat.
        for s in BOTH:
            tr=lambda a,b,h:V((x+s*a,-24.267+b,h))
            v=[tr(a,b,.055) for a,b in [(0,.882),(1.276,1.058),(.789,.335),(.391,.136),(.641,-1.214),(0,-.762),(0,.368)]]
            for face_,c in [((0,6,1),PERSIMMON if i==0 else OCHRE),((1,6,3,2),PALE),((6,5,4,3),PERSIMMON if i==0 else OCHRE)]:
                mesh(v,[face_[::s]],c)
            strip(v[6]+Z*.006,v[4]+Z*.006,.038,BRASS)
    # Sliding timber drawers, individually notched handles and bundles of reeds.
    for i in range(8):
        x=-144.731+.495*i
        for z in (.376,.702):
            p=V((x,-20.648,z))
            box(p,(.458,.077,.279),WALNUT)
            box(p-Y*.041,(.141,.049,.047),BRASS,b=.008)
        if i%2==0:
            p=V((x,-19.834,.987))
            cyl(p+Z*.131,.109,.253,[BRASS,PALE,INK,COBALT][i//2],8)
            for j in (0,.236):
                cyl(p+Z*(j+.019),.141,.04,WHARF,8)
                ring(p+Z*(j+.04),.089,.017,.012,BRASS,8)
            pole(p+Z*.258,p+Z*.351,.025,WALNUT,6)
    # Wall display of unskinned ribs; two wooden templates and one paper kit.
    collision((-152.478,-21.981,1.972),(.818,8.89,3.94),'Stall')
    box((-152.631,-21.981,1.972),(.44,8.89,3.924),WHARF)
    for j in range(10):
        box((-152.36,-26.262+.95*j,1.919),(.151,.056,3.87),WALNUT)
    for j in range(3):
        h=.373+j*.438
        box((-152.409,-21.981,h),(.239,8.859,.067),WALNUT)
        for i in range(9):
            u=-25.916+i*.979
            r=V((-152.171,u,h+.217))
            cyl(r,.128,.552,[PALE,COBALT,OCHRE,INK,CINNAMON,LIME][(i+3*j)%6],7,ry(pi*.5))
            cyl(r+X*.277,.066,.018,WHARF,7,ry(pi*.5))
    for i in range(3):
        c=V((-152.204,-24.83+i*2.821,2.859))
        for s in BOTH:
            a=c+Z*.802;b=c+Y*s*1.053+Z*.683;d=c+Y*s*.31-Z*.647;t=c+Z*.217
            if i==2:
                mesh([a,b,t,d],[(0,2,1),(2,3,1)],PALE if s==1 else PERSIMMON)
            for f,g in [(a,b),(a,c-Z*.52),(b,d),(b,t),(d,t),(d,c-Z*.52)]:pole(f,g,.026,BRASS,4)
    for i in range(3):
        n=-18.814-i*1.32
        t=V((-149.872,n,.976))
        for k in range(4):
            p=t+X*(.049*k)-Y*3.55
            pole(p,p+V((.052-.035*k,.717-.071*k,.016)),.013,WHARF,5)
    # Suspended segmented lanterns, pegboard and cross-strung thread.
    for x in (-151.649,-146.813,-138.638):
        h=4.123
        p=V((x,-23.08,h))
        pole(p,p+Z*1.236,.021,IRON)
        lathe(p,[(-.394,.137),(-.332,.292),(-.144,.381),(.018,.369),(.271,.255),(.349,.122)],AMBER,10)
        for a,r in [(-.351,.27),(-.128,.382),(.133,.337),(.289,.252)]:
            ring(p+Z*a,r+.012,.046,.027,CINNAMON,10)
        pole(p-Z*.508,p-Z*.358,.057,BRASS)
    for y,h in [(-26.39,3.831),(-20.618,3.932)]:
        points=span((-152.751,y,h),(-137.266,y,h),.496,.019,BRASS,15)
        for i,p in enumerate(points[1:-1]):
            z=.219+.062*sin(i*1.34)
            mesh([p-X*.173,p+X*.173,p-Z*z+Y*.098],[(0,2,1)],[PERSIMMON,INK,PALE,COBALT][i%4])

def kite_quarter():
    section('24 | Paper swallows / reed ateliers')
    zone('KiteAteliers',(-146,-23,4))
    for x in (-152.77,-137.23):
        for n in (-27.12,-16.88):strut((x,n),0.,4.28,BLUE,.387)
    for n in (-27.,-17.):rack((-152.77,n,4.31),(-137.23,n,4.31),.58,BRASS)
    for s in BOTH:
        canvas((-145.,-22.+s*5.57,4.51),(-145.,-22.,5.74),16.42,OCHRE if s<0 else PERSIMMON)
        for j in range(4):
            n=-22.+s*(.78+j*1.31);z=5.74-abs(n+22.)*.221
            box((-145.,n,z-.18),(16.326,.119,.155),WHARF)
    fresco((-153.,-17.,0),(-153.,-26.91,0),4.34,BLUE)
    fresco((-152.87,-16.99,0),(-137.13,-16.99,0),4.34,COBALT)
    stall_bench(-143.,-20.146,0,True);stall_bench(-149.96,-23.,pi*.5,True)
    for i in range(4):
        fish((-150.37+3.51*i,-18.065,2.87),rz(.08*i)@ry(-.16+i*.089),.93,[PERSIMMON,COBALT,INK,OCHRE][i],PALE)
        pole((-150.37+3.51*i,-18.065,3.41),(-150.37+3.51*i,-18.065,4.59),.019,BRASS,4)
    reed_boutique()
    plaque((-145.,-27.754,3.783),'海 燕  ·  风 筝 铺',8.8,.92,BLUE,LAMP)
    for x in (-152.7,-137.3):P.treebox((x,-29.54,0.),.83,2,CINNAMON)
    terrace(-145.,-32.,8.31,3.66,2.218,WHARF,.311)
    lane((-133.19,-32.,0),(-140.89,-32.,2.218),3.29,TAN)
    terrace(-145.,-28.964,8.31,2.241,3.277,WHARF,.311,False)
    lip((-149.,-30.084,3.277),(-141.,-30.084,3.277))
    for x in (-148.81,-141.19):beam((x,-29.,3.046),(x,-33.,.6),.143,IRON)
    sheet(-145.,-9.3,12.63,8.41,6.97,'795843')
    terrace(-145.,-2.,10.36,3.6,8.82,WHARF,.62,True)
    terrace(-154.12,-2.,4.14,3.6,10.136,WHARF,.49,False)
    lip((-151.09,-13.44,6.97),(-139.09,-13.44,6.97))
    for x,z in [(-150.18,8.82),(-156.16,10.136)]:lip((x,-3.61,z),(x,-.39,z))
    for y in [-3.42,-.58]:
        beam((-154.,y,9.88),(-156.,y,6.),.19,STEEL);beam((-154.,y,9.86),(-150.23,y,8.24),.179,STEEL)
    waypost(-135.22,-26.1,0,'风筝铺 · 借风向西',pi*.5,BLUE)
    for i in range(9):box((-132.,-28.+i*.68,.014),(2.45,.339,.012),BONE)
    for x in (-152.93,-137.12):cowl((x,-13.85,0.),4.2)
    # The three cords meet a porcelain thimble bolted through the canopy.
    # Its eye rests above the sloped canvas, not inside it.
    cyl((-152.74,-27.13,4.557),.096,.638,STEEL,10)
    for h in (4.626,4.793):
        cyl((-152.74,-27.13,h),.128,.054,BRASS,10)
    ring((-152.74,-27.13,4.924),.131,.038,.079,PALE,16,rx(pi*.5))
    P.lantern_skein((-152.73,-16.81,4.01),(-152.73,-13.57,5.09),.77,5);finish()
    for i,(x,n,h,size,c) in enumerate([(-151.,-31.8,18.5,2.337,COBALT),(-145.,-37.,15.,1.54,PERSIMMON),(-155.,-40.,12.83,1.16,OCHRE)]):
        pivot=V((-152.74,-27.13,5.014))
        zone('KiteReel_%d'%i,pivot);p=V((x,n,h))
        fish(p,rz(-.139+i*.438)@rx(-.48)@ry(.12*(i-1)),size,c,PALE if i else PERSIMMON)
        span(pivot,p,1.67,.019,PALE,12);finish()


def pavilion():
    section('25 | Last Ferry / the tea house and sea steps')
    zone('TicketsAndTea',(18,99,3))
    for x in (9.,27.):
        for n in (95.8,102.43,108.14):
            strut((x,n),0,4.61,CINNAMON,.31);box((x,n,4.08),(.34,.36,.16),BRASS)
    for n in (95.8,108.14):rack((9,n,4.73),(27.,n,4.73),.67,WALNUT)
    fresco((9.,108.14,0),(9.,102.46,0),4.62,WALNUT,OIL)
    fresco((27.,102.44,0),(27.,108.14,0),4.62,WALNUT,OIL)
    for x in (12.1,23.9):
        fresco((x-3.1,108.14,0),(x+3.1,108.14,0),4.62,'55716a',OCEAN)
        stall_bench(x,103.14,0);H.bench(x,106.42,0)
        for s in BOTH:
            lathe((x+2.44*s,105.,.012),[(0,.26),(.12,.386),(.727,.38),(.77,.296)],WALNUT,10)
            cyl((x+2.44*s,105.,.821),.39,.087,CINNAMON,10)
            collision((x+2.44*s,105.,.44),(.702,.702,.88),'Stool')
    for s in BOTH:
        canvas((18.,102.,6.816),(18.,102.+4.69*s,5.03),18.64,'466865')
        canvas((18.,102.+4.69*s,5.03),(18.,102.+7.39*s,4.876),19.38,'345858')
        for i in range(-8,9):
            x=18.+i*1.113
            beam((x,102.,6.831),(x,102.+4.69*s,5.074),.095,BRASS if i%4==0 else IRON)
            beam((x,102.+4.69*s,5.074),(x,102.+7.41*s,4.957),.095,BRASS if i%4==0 else IRON)
    for i in range(3):box((18.,102.,6.841+i*.071),(18.92,.38-.09*i,.08),CINNAMON)
    for x in [7.52,28.48]:
        for n in [94.64,109.38]:beam((x,n,5.39),(18+(x-18)*.88,n,4.876),.133,BRASS)
    for n,a in [(94.59,0),(109.43,pi)]:
        plaque((18.,n,4.12),'末 班 船 · 北 堤 茶 馆',8.36,1.061,CINNAMON,LAMP,a)
        for s in BOTH:P.lantern_skein((18.+4.29*s,n,4.656),(18.+8.94*s,n,4.632),.712,5)
    box((18.,99.,.011),(15.84,6.49,.014),WALNUT)
    for x in [11.43,24.57]:
        box((x,99.,.024),(1.98,5.84,.012),TAN)
        H.bench(x,98.44,pi*.5 if x<18 else -pi*.5)
    for j in BOTH:box((18.+j*3.961,99.,.023),(.083,6.59,.014),PALE)
    for x in [9.,27.]:P.treebox((x,93.78,0),.872,1,BLUE)
    for x in (2.16,33.84):
        terrace(x,100.75,6.87,10.26,3.39,WHARF,.39)
        for y in (0,1):rail((x-3.05,95.88+y*9.74,3.39),(x+3.05,95.88+y*9.74,3.39))
    lane((-8.9,100.75,0),(-1.275,100.75,3.39),4.37,TAN)
    bark_stairs(44.77,100.75,0,pi/2,4.72,3.39,7.495,20)
    walk((18.,110.,0),(18.,119.,.61),5.68,WHARF)
    for side in BOTH:
        face((18.+side*4.,123.),8.,8.,.61,WHARF,.41,'Dock')
        for n in [119.67,126.33]:
            strut((18+side*7.32,n),-2.81,.2,IRON,.43);cleat((18+side*7.34,n,.61))
        for j in [0,1,2]:
            x=18.+side*(8.79+1.59*j);z=.61-j*.433
            face((x,123.),1.59,6.53,z,WALNUT,.429,'Dock')
            box((x,123.,z+.011),(.119,6.52,.019),BRASS)
        rail((18.+side*2.241,126.78,.61),(18.+side*6.94,126.78,.61))
        P.upstand((18.+side*6.72,125.91,.61),3.88)
    for i in range(12):box((18.+(i-5.5)*.562,93.,.022),(.31,1.98,.019),PALE)
    finish()
    zone('YellowSail_Bell',(-75,109,9))
    terrace(-75.,109.,13.3,12.32,10.8,WHARF,.63,False)
    for x in (-80.89,-69.11):
        for n in (103.61,114.39):strut((x,n),0.,10.17,BLUE,.82)
        for n in (104.89,113.11):
            slab((x,n,4.535),(.7,2.81,9.07),PERSIMMON,'SailFold')
            box((x,n,8.03),(.802,2.717,.581),LAMP)
        rack((x,103.61,10.13),(x,114.39,10.13),1.66,CINNAMON)
    rack((-80.89,114.39,10.13),(-69.11,114.39,10.13),1.66,BLUE)
    for n in (102.76,115.24):plaque((-75.,n,9.81),'黄  帆  楼',8.31,.986,BLUE,LAMP,0 if n<104 else pi)
    lane((-106.,109.,0),(-96.24,109.,6.05),4.33,WHARF)
    terrace(-94.19,109.,4.1,7.72,6.05,TAN)
    terrace(-86.558,109.,4.762,5.61,8.36,WHARF)
    lip((-88.939,106.31,8.36),(-88.939,111.69,8.36))
    slab((-81.1,109.,8.964),(1.1,5.,2.412),COBALT,'Flange')
    lip((-81.65,105.15,10.8),(-81.65,112.85,10.8))
    lane((-75.,88.,0),(-75.,95.,4.31),4.4,WHARF)
    terrace(-75.,96.58,6.65,3.16,4.31,SLATE,.47)
    terrace(-75.,99.325,6.34,2.33,6.48,WHARF,.454,False)
    terrace(-75.,101.645,5.76,2.31,8.62,WHARF,.39,False)
    for x in (-77.51,-72.49):strut((x,101.72),0.,8.23,IRON,.284)
    for n,z in [(98.16,6.48),(100.49,8.62),(102.84,10.8)]:
        lip((-77.73,n,z),(-72.27,n,z))
        slab((-75.,n+.304,z-1.38),(4.76,.608,1.72),BLUE,'SailRiser')
    strut((-80.66,114.28),10.8,25.57,IRON,.355)
    cyl((-80.66,114.28,25.72),.31,.33,LAMP)
    sail=[(-80.54,114.2,25.42),(-80.54,114.2,13.32),(-69.54,114.51,13.32),(-75.68,112.83,16.92)]
    for a,b in [(0,1),(1,2),(2,0)]:
        mesh(sail,[(a,b,3)],'f9cb39' if a else 'f1b225');beam(sail[a],sail[b],.125,BRASS)
    pole((-69.54,114.51,13.32),(-69.54,114.51,10.8),.089,IRON)
    sleeve((-69.54,104.44,10.8),.61);compass(-75,109,10.8,1.37);finish()

def shipwright_stall():
    section('26 | Caulk and tar / the coppersmith')
    zone('Seamwrights',(164.,8.,4))
    terrace(167.,8.4,13.4,17.72,5.064,WHARF,.42,False)
    for x in (161.,173.):
        for n in (.118,16.683):strut((x,n),0.,4.644,BLUE,.48)
        rack((x,.118,4.587),(x,16.683,4.587),.761,COBALT)
    for n in (0.,16.8):fresco((164.,n,0),(173.2,n,0),4.582,BLUE,OIL)
    fresco((173.,16.62,0),(173.,.163,0),4.621,COBALT,OIL)
    for z in (.21,.86,1.5,2.14):box((172.42,8.5,z),(.806,14.67,.158),WALNUT)
    for j in range(13):
        n=2.15+j*1.065
        for z in (.485,1.135,1.775):
            if rnd.random()<.348:continue
            cyl((172.2,n,z),.206,.359,[PERSIMMON,PALE,COBALT,OCHRE][j%4],8)
            cyl((172.2,n,z+.178),.204,.036,BRASS,8)
    collision((172.46,8.5,1.12),(.926,14.72,2.24),'PaintShelf')
    for j in range(9):
        n=4.27+j*1.019;half=1.746-.0357*abs(4-j)**2
        if j==4:continue
        for i in BOTH:
            values=[(0.,.442),(.653,.77),(.962,1.15),(1.,1.55)]
            for (x,z),(b,t) in zip(values,values[1:]):beam((167.041+x*half*i,n,z),(167.041+b*half*i,n,t),.147,WHARF)
            box((167.041+i*half*.65,n,.295),(.206,.336,.583),CINNAMON)
        collision((167.041,n,.762),(2*half,.217,1.524),'Keel')
    beam((167.041,3.27,.472),(167.041,13.11,.472),.311,WALNUT)
    collision((167.041,8.19,.304),(.282,9.812,.611),'Keel')
    for n in (4.3,12.5):H.bench(163.47,n,-pi*.5)
    for n in (1.017,15.784):rescue_ring((160.719,n,1.81),-pi*.5)
    for n in (1.49,14.99):
        for j in BOTH:
            lathe((168.6+j*1.16,n,0),[(0,.473),(.5,.579),(.95,.469)],WALNUT,9)
            collision((168.6+j*1.16,n,.469),(.889,.889,.939),'WoodDrum')
            for z in (.224,.791):cyl((168.6+j*1.16,n,z),.547,.091,IRON,9)
    plaque((160.23,8.4,4.108),'九 号 船 坞 · 修 船 铺',9.681,1.131,BLUE,LAMP,-pi*.5)
    lane((167.,26.416,0),(167.,17.26,5.064),5.28,WHARF)
    lane((167.,-9.2,0),(167.,-.46,5.064),4.089,TAN)
    terrace(157.86,1.36,4.157,3.583,5.488,WHARF,.54,False)
    strut((158.41,1.36),0.,4.948,IRON,.48)
    lip((155.7815,-.31,5.488),(155.7815,3.02,5.488));lip((152.,-.328,5.88),(152.,2.14,5.88))
    for x in (155.944,157.41,159.792):box((x,1.36,5.509),(.119,3.099,.016),OCHRE)
    box((157.4,8.,.017),(5.77,10.312,.014),GRIT)
    for n in (3.32,12.68):
        box((157.41,n,.029),(5.45,.109,.022),BONE);cowl((155.,n,0),4.24)
    plaque((154.98,3.32,3.331),'上 桥  ·  09',3.12,.663,COBALT,LAMP,pi);finish()


def lighter(p,yaw=0,paint=COBALT,trim=PERSIMMON):
    """Tapered clinker boat. Cross sections define both deck plan and hits."""
    p=V(p);q=rz(yaw);pt=lambda x,y,z:p+q@V((x,y,z))
    hull=[(-7.4,1.79),(-4.8,2.39),(2.14,2.42),(5.88,1.86),(8.46,.35)]
    for j,((a,r0),(b,r1)) in enumerate(zip(hull,hull[1:])):
        vs=[pt(t*w*k,n,z) for n,w in ((a,r0),(b,r1)) for t in BOTH for k,z in ((.635,-2.58),(.992,-.317),(1.,.028))]
        mesh(vs,[(1,7,6,0),(9,10,4,3)],paint);mesh(vs,[(2,8,7,1),(10,11,5,4)],trim);mesh(vs,[(5,11,8,2)],WHARF)
        if j==0:mesh(vs,[(5,4,3,0,1,2)],trim)
        if j==3:mesh(vs,[(11,10,9,6,7,8)],trim)
        collision(pt(0,(a+b)*.5,-1.076),(r0+r1,b-a,2.208),'Hull',q)
        for side in BOTH:
            beam(pt(side*r0,a,.106),pt(side*r1,b,.106),.119,PALE)
            if j in (1,2):
                for i in range(3):
                    t=(i+.5)/3;offset=(1.-t)*r0+t*r1;n=a+(b-a)*t
                    v=pt(side*(offset+.051),n,-.443)
                    ring(v,.386,.155,.196,COAL,10,q@ry(pi*.5))
                    pole(pt(side*offset,n,.106),v,.037,WHARF,5)
    slab(pt(0,-1.73,.86),(3.12,3.98,1.69),paint,'Cab',q)
    slab(pt(0,-1.73,1.821),(3.43,4.23,.232),BONE,'Cab',q)
    for s in BOTH:
        box(pt(0,-1.73+s*1.974,1.128),(2.969,.095,.754),OCEAN,q)
        for i in [-.691,.691]:box(pt(i,-1.73+s*2.034,1.128),(.098,.064,.751),PALE,q)
        box(pt(s*1.56,-1.73,1.13),(.065,3.71,.759),OIL,q)
        for n in (-2.48,-1.):box(pt(s*1.571,n,1.163),(.116,.124,.74),PALE,q)
        cleat(pt(s*1.33,3.2,.052),yaw)
    strip(pt(-1.59,.377,1.953),pt(1.59,.377,1.953),.111,LIME)
    slab(pt(1.13,-3.44,3.69),(.146,.146,3.57),BRASS,'Mast',q)
    cyl(pt(1.13,-3.44,5.541),.18,.197,LAMP,9)
    pole(pt(1.13,-3.44,5.12),pt(0.,6.87,.18),.041,WHARF,5)
def net_shed(x,n,z,d=7.8):
    for dx in (-3.52,3.52):
        for b in (-d*.412,d*.412):strut((x+dx,n+b),z,z+3.594,WALNUT,.21)
        rack((x+dx,n-d*.447,z+3.65),(x+dx,n+d*.447,z+3.65),.483,BRASS)
    for s in BOTH:
        canvas((x,n+s*.49*d,z+3.77),(x,n,z+4.633),7.93,'526e73' if s<0 else '416a6f')
        for j in range(4):
            b=.712+j*.8;box((x,n+s*b,z+4.647-b*1.75/d),(7.843,.068,.069),STEEL)
    sleeve((x+3.56,n,4.65+z),-1.346)
def tide_alley():
    section('28 | Silt and blue glass / working inlets')
    zone('Backwater_Green',(-166,43,0))
    quay((-176,62.,0),(-154,62.,0));quay((-154,62.,0),(-154.,24.,0));quay((-154,24.,0),(-176.,24.,0))
    floor(-178.37,-158.4,53.,58.,WHARF,-.326,True)
    floor(-185.43,-178.37,31.73,58.,WHARF,-.326,True)
    floor(-168.,-154.,26.5,31.93,WHARF,-.376,True)
    walk((-159.,55.5,-.326),(-154.,55.5,0),3.62,TAN)
    walk((-181.5,31.94,-.326),(-173.8,24.,0),3.39,TAN)
    lighter((-163.26,41.63,-.706),-.132,PERSIMMON,PALE)
    lighter((-172.94,42.17,-.826),.168,COBALT,OCHRE)
    for y in (32.61,52.48):
        for x in (-176.39,-170.286,-162.741):
            strut((x,y),TIDE-.73,.112,IRON,.286);cyl((x,y,.22),.179,.299,AMBER,7)
    net_shed(-181.41,45.58,-.326)
    for n in (35.22,38.831,52.622):cleat((-178.941,n,-.313),pi*.5)
    walk((-156.661,42.897,-.67),(-154.02,42.897,0.),3.38,TAN)
    rail((-180.,57.64,-.326),(-167.18,57.64,-.326));rail((-175.41,53.32,-.326),(-170.32,53.32,-.326))
    for side in BOTH:
        for i in range(8):
            a=V((-184.84,42.891+.761*i,2.867))
            strip(a,a+V((0,.446*side,-2.83)),.023,'ddbb82',.037)
    rail((-184.867,42.351,-.319),(-184.867,48.682,-.319))
    for n in (25.,63.1):P.treebox((-168.2,n,.012),.87,0,COBALT)
    for j in range(4):face((-168.-j*.68,66.41+j*1.21),7.11+j*.42,1.21,.28*(j+1),TAN,.28*(j+1),'Bench')
    finish()
    zone('Salt_Cups',(166,-98,0))
    quay((156.,-117.,0),(156.,-67.,0));quay((177.,-117.,0),(156.,-117.,0));quay((156.,-67.,0),(177.,-67.,0))
    for i in range(3):
        x=156.+3.58*i;z=-.376*(i+1)
        floor(x,x+3.58,-117.,-67.,'r9a9789',z)
        if i==2:
            for side in BOTH:
                n=-92.+side*(20.14-i*1.66)
                floor(x+3.58,x+6.72,n-1.74,n+1.74,'r9c9b93',z,True)
        lip((x+3.58,-116.88,z),(x+3.58,-67.12,z),PALE,False)
    lane((153.8,-90.,0),(166.74,-90.,-1.072),4.713,WHARF)
    floor(183.,189.,-113.,-72.,WHARF,-.57,True)
    lighter((174.41,-94.461,-.696),.106,BLUE,CINNAMON)
    walk((166.6,-80.13,-1.128),(183.,-74.83,-.57),4.31,WHARF)
    walk((188.71,-112.78,-.57),(176.91,-121.,0),3.73,TAN)
    walk((166.74,-106.788,-1.128),(183.,-106.36,-.57),3.55,TAN)
    walk((166.74,-90.,-1.072),(171.74,-90.,-.699),2.87,TAN)
    for j in range(7):
        n=-76.52-j*5.38
        cleat((187.84,n,-.558))
        if j%3==0:cowl((183.69,n,-.57),3.632)
        if j%2:rail((188.69,n-2.03,-.57),(188.69,n+2.03,-.57))
    net_shed(186.2,-85.77,-.57)
    strut((185.,-110.59),-.57,8.78,CINNAMON,.422);strut((171.45,-109.4),-2.61,8.78,INK,.422)
    tack=V((185.,-110.59,8.736));clew=V((171.45,-109.4,8.736))
    span(tack,clew,.49,.034,WALNUT);span(tack,clew,2.51,.031,WALNUT)
    for j in range(1,12):
        point=tack.lerp(clew,j/12);x=j/12;h=x*(1-x)*4
        beam(point-Z*h*.49,point-Z*h*2.51,.033,WHARF)
    finish()


def terrace_home(x,n,w,d,z,paint,roof=SLATE,south=True,lantern=False):
    face((x,n),w,d,z,roof,.319,'Roof')
    # The glass sits seven centimetres inside the iron mullions. Match
    # the load-bearing face to the slab perimeter, or an oblique approach
    # below the tile line will catch the glass and snag on the fascia.
    box((x,n,(z-.319)/2),(w-.14,d-.142,z-.319),paint)
    collision((x,n,(z-.319)/2),(w,d,z-.319),'Dwelling')
    for i in range(4):
        q=rz(i*pi*.5);a,b=(d,w) if i%2 else (w,d)
        def tr(u,v,h):return V((x,n,0))+q@V((u,v-b*.5,h))
        box(tr(0,.023,z*.5+1.019),(a-.96,.111,z-3.64),'fbcafa7',q)
        for h in (z-.853,2.864):
            box(tr(0,-.044,h),(a-.87,.198,.134),BRASS,q)
        count=max(3,round((a-1.)/1.85))
        for j in range(count+1):
            u=(a-.99)*(j/count-.5)
            box(tr(u,-.042,z*.5+1.019),(.092,.126,z-3.44),INK,q)
            if j<count and (j+i)%3:
                box(tr(u+.49*(a-1)/count,.045,1.391),((a-1)/count-.175,.099,2.417),OIL if j%3 else WALNUT,q)
                box(tr(u+.49*(a-1)/count,-.012,2.307),((a-1)/count-.176,.041,.094),AMBER if j%2 else STEEL,q)
        if i in [0,2]:
            for j in range(7):
                u=(j-3)*(a-.67)/7
                box(tr(u,-.414,2.90),((a-.67)/7,.87,.124),BONE if j%2 else paint,q@rx(.255))
                box(tr(u,-.812,2.724),((a-.67)/7,.08,.134),BONE if j%2 else paint,q)
            if lantern:
                for sign in BOTH:
                    cyl(tr(sign*(a*.5-.62),-.43,2.218),.211,.414,AMBER,10)
                    box(tr(sign*(a*.5-.62),-.43,2.54),(.134,.142,.264),BRASS)
        lip(tr(-a/2,.05,z),tr(a/2,.05,z),LIME if i%2 else PALE,False)
        box(tr(0,.053,.273),(a,.14,.537),BLUE,q)
def gallery_caps():
    """The gallery occupies an old sluice aqueduct. Keep its exposed centre
    clear for take-off and use white timber and old waterline graduations
    around the outside rather than painting the whole path a single colour."""
    for i in BOTH:
        # West half of the first break: shoe plates and matching sleeve marks.
        n=93.+2.486*i
        p=V((-108.,n,6.1))
        box(p+Z*.011,(5.601,.668,.024),IRON)
        for k in range(11):
            c=p+X*(-2.466+.49*k)
            box(c+Z*.026,(.277,.442,.011),STEEL)
            for j in BOTH:box(c+Y*j*.237+Z*.028,(.045,.046,.016),BRASS)
        box((-108.,93.+1.924*i,6.116),(5.749,.107,.016),PALE)
        for x in (-110.24,-105.94):
            strip((x,n,5.58),(x,n-i*.865,4.641),.162,BRASS,.145)
        # Cable runs and rusted water pipes converge on the opposite span.
        for h,u in [(5.343,2.306),(5.182,2.609)]:
            pole((-109.964,93.+u*i,h),(-106.026,93.+u*i,h),.129,IRON,8)
            for x in (-109.793,-108.379,-106.201):
                cyl((x,93.+u*i,h),.161,.111,BRASS,9,ry(pi*.5))
        for x in (-78.46,-72.878,-68.44):
            p=V((x,93.+i*2.482,8.726))
            pole(p-X*2.841,p+X*2.841,.186,BLUE,8)
            for k in BOTH:
                cyl(p+X*k*2.218,.221,.147,BRASS,10,ry(pi*.5))
                pole(p+X*k*2.218,p+X*k*2.218+Z*.754,.045,IRON,5)
        p=V((-97.834,93.+i*2.337,7.466))
        for k in range(-3,4):
            box(p+X*k*.831+Z*.013,(.46,.202,.017),PALE if abs(k)<3 else OCHRE)
        # Hanging lamellar shades announce an old neighbourhood, not a timed
        # race arch. None extends above or into an intended landing.
        for j in range(5):
            x=-82.62+j*3.566
            p=V((x,93.+i*2.393,9.456))
            a=p+V((-.78,0,0));b=p+V((.78,0,0))
            mesh([a,b,b+Y*i*.128-Z*1.369,p+Y*i*.255-Z*1.818,a+Y*i*.103-Z*1.369],[(0,1,2,3,4)],COBALT if j%2==0 else CINNAMON)
            for k in BOTH:
                beam(p+X*(k*.791),p+X*(k*.791)-Z*1.371+Y*i*.116,.047,BRASS)
            box(p-Z*.187,(1.569,.121,.054),BONE)
    for j in range(-2,3):
        p=V((-105.687,93.+j*.643,6.12))
        for i in BOTH:strip(p-X*.161+Y*(.17*i),p+X*.133,.054,OCHRE)
    # Sluice flood gauge below the centre, readable from the street.
    plaque((-101.29,92.964,6.511),'旧 闸   /   北 堤',3.449,.669,INK,LAMP,-pi*.5)
    for x in (-100.855,-95.262):
        for y in (90.474,95.528):
            box((x,y,3.388),(.171,.169,6.287),CINNAMON)
            for i in range(13):
                z=.48*i+.451
                box((x,y,z),(.306 if i%2==0 else .253,.287,.037),BONE if i<10 else OCHRE)
    for j in (-1,1):
        for x in (-85.001,-71.591,-54.731):
            y=93.+j*2.151
            box((x,y,9.621),(2.443,.171,.153),IRON)
            box((x,y,9.527),(2.283,.109,.078),LAMP)

def quay_shops():
    section('29 | North parade / one continuous inhabited waterfront')
    zone('NorthQuay_Gallery',(-85.,92.,6.))
    gallery_caps()
    lane((-123.,93.,0),(-111.,93.,6.1),5.38,WHARF)
    terrace(-108.,93.,6.,6.18,6.1,TAN)
    terrace(-97.84,93.,6.72,5.75,7.46,WHARF,.534,False)
    for n in (90.7,95.3):
        for x in (-100.64,-95.04):strut((x,n),0,6.926)
        rack((-100.64,n,6.926),(-95.04,n,6.926),.943)
    for x,z in [(-105.,6.1),(-101.2,7.46)]:lip((x,90.19,z),(x,95.81,z))
    lane((-94.48,93.,7.46),(-88.15,93.,10.01),5.19,WHARF)
    terrace(-84.775,93.,6.75,6.06,10.01,WHARF,.539)
    terrace(-75.,93.,12.8,5.21,10.01,WHARF,.529,False)
    terrace(-65.22,93.,6.76,6.06,10.01,WHARF,.539)
    terrace(-56.306,93.,11.068,7.618,10.01,WHARF,.541,False)
    for n in (90.74,95.26):
        rack((-86.,n,9.47),(-65.,n,9.47),1.217)
        for x in (-59.88,-52.31):strut((x,n),0,9.469,w=.493)
        rack((-59.88,n,9.469),(-52.31,n,9.469),.975)
    for n in (90.78,95.22):
        for a,b in [(-85.4,-77.8),(-72.2,-62.3)]:rail((a,n,10.01),(b,n,10.01))
    lip((-50.78,89.32,10.01),(-50.78,96.67,10.01),PERSIMMON)
    for i in BOTH:
        for x in (-54.441,-53.969):strip((x,93.+i*1.724,10.028),(x+1.092,93.,10.028),.167,PERSIMMON)
    for spec in [(-89.73,82.51,12.42,9.664,8.78,'7d5f59'),(-105.818,80.54,13.202,10.877,7.21,'c08c6e'),(-57.71,103.74,12.31,9.16,9.13,'b38266'),(-42.561,109.461,11.751,5.426,7.41,'477476')]:
        terrace_home(*spec,lantern=True)
    lane((-89.73,62.68,0),(-89.73,77.678,8.78),4.31)
    for x in (-91.49,-87.97):
        for n in (64.64,72.45):strut((x,n),-2.53,(n-62.68)*8.78/14.998-.40)
    finish()
    zone('HoopMill',(-114,52,5))
    terrace_home(-115.57,41.27,14.54,13.28,7.567,'a8624a')
    terrace_home(-113.176,61.12,16.187,9.71,9.316,'347284')
    terrace(-114.33,51.941,5.228,6.722,8.344,WHARF,.352,False)
    for side in BOTH:
        for n in (49.39,54.47):strut((-114.33+2.19*side,n),0,7.992)
    lane((-115.57,22.871,0),(-115.57,34.63,7.567),4.53)
    terrace(-113.176,69.12,7.414,4.228,10.82,WHARF,.39)
    terrace(-107.,70.644,5.019,4.721,8.08)
    for j in range(4):cargo((-99.73-j*.678,37.9+j*6.234,0),3.66,5.67,1.79+.861*j,COBALT if j%2 else CINNAMON)
    for n in (28.,45.,63.):
        P.treebox((-125.69,n,0),.9,1,CINNAMON);H.bench(-125.91,n+3.8,-pi/2)
    finish()
def dock_trolley(x,n,paint=PERSIMMON):
    """Route 11 / Nan Du. The ex-carriage doubles as a roof access.
    Rain shutters fold up, exposing both the real aisle and coastal light.
    The lower sill and brass stays still protect the edge of the bench.
    """
    for sign in BOTH:
        box((x+sign*.937,n,.034),(.118,34,.074),STEEL)
        box((x+sign*.937,n,.078),(.056,34,.019),BRASS)
    for i in range(-17,18):
        box((x,n+i,.004),(2.83,.218,.027),WALNUT)
        if abs(i)<8:continue
        for sign in BOTH:box((x+sign*1.059,n+i,.065),(.11,.179,.063),IRON)
    for sign in BOTH:
        box((x,n+sign*5.88,.429),(2.63,3.622,.634),INK)
        for side in BOTH:
            for j in BOTH:
                q=ry(pi/2);p=V((x+side*1.227,n+sign*5.88+j*1.33,.455))
                cyl(p,.41,.282,IRON,14,q)
                ring(p+X*(side*.146),.381,.039,.055,STEEL,14,q)
                cyl(p+X*(side*.179),.141,.08,BRASS,8,q)
        box((x,n+sign*8.231,.716),(2.875,.218,.183),INK,b=.061)
        box((x,n+sign*8.445,.539),(.558,.397,.168),IRON)
    slab((x,n,.763),(3.432,16.43,.368),TAN,'Carriage')
    slab((x,n,3.772),(3.821,16.59,.371),PALE,'Carriage')
    # Ribbed walk strip, front and rear station diagrams and old head lamps.
    box((x,n,.958),(1.676,15.823,.023),WHARF)
    for sign in BOTH:
        yaw=pi if sign>0 else 0.
        slab((x,n+sign*8.088,2.23),(3.413,.176,2.633),paint,'Cab')
        box((x,n+sign*8.202,2.476),(3.092,.082,1.13),OIL)
        box((x,n+sign*8.262,2.476),(.093,.058,1.23),BRASS)
        box((x,n+sign*8.179,1.695),(3.396,.128,.167),BONE)
        plaque((x,n+sign*8.18,3.334),'11  ·  南 渡',2.517,.437,INK,LAMP,yaw)
        for i in BOTH:
            p=V((x+i*1.16,n+sign*8.249,1.352))
            cyl(p,.208,.134,BRASS,12,rx(pi/2))
            cyl(p+Y*sign*.059,.145,.063,LAMP,12,rx(pi/2))
            beam((x+i*.327,n+sign*8.263,1.963),(x+i*1.388,n+sign*8.263,2.68),.029,STEEL)
        box((x,n+sign*7.98,2.337),(2.941,.092,1.78),BLUE)
        plaque((x,n+sign*7.916,2.872),'客运站   /   南湾',2.145,.436,INK,LAMP,pi-yaw)
        box((x,n+sign*7.922,2.272),(2.631,.077,.082),BONE)
        for i in range(-3,4):
            p=V((x+i*.414,n+sign*7.856,2.272))
            cyl(p,.117,.059,PALE,10,rx(pi/2))
            cyl(p-Y*sign*.037,.073,.016,FIRE if abs(i)==3 else OIL,10,rx(pi/2))
        box((x+sign*.819,n,.972),(.035,15.758,.018),BRASS)
        box((x+sign*1.369,n,3.53),(.093,14.98,.046),LAMP)
        slab((x+sign*1.297,n,1.168),(.652,7.23,.464),WALNUT,'Bench')
        box((x+sign*1.532,n,1.562),(.188,7.227,.396),CINNAMON,b=.028)
        for i in range(11):
            y=n+(i-5)*.646
            box((x+sign*1.221,y,1.423),(.516,.624,.08),WHARF,b=.019)
        # Brass hangers sit above the head line, outside the player's path.
        pole((x+sign*.971,n-3.833,3.295),(x+sign*.971,n+3.833,3.295),.039,BRASS)
        for j in range(-3,4):
            p=V((x+sign*.971,n+j*1.034,3.298))
            box(p-Z*.097,(.057,.041,.216),WALNUT)
            ring(p-Z*.314,.128,.031,.048,PALE,10,ry(pi/2))
        for off,d in ((-7.23,1.49),(0,7.88),(7.23,1.49)):
            if off:
                slab((x+sign*1.714,n+off,2.224),(.139,d,2.612),paint,'Tramwall')
                for face_dir in BOTH:box((x+sign*1.714+face_dir*.086,n+off,2.458),(.052,d-.195,1.119),GLOW)
            else:
                # Solid guard behind the slats. A low window would otherwise
                # look vaultable even though these are protected seats.
                collision((x+sign*1.714,n,2.224),(.139,d,2.612),'Tramwall')
                box((x+sign*1.714,n,1.417),(.139,d,1.),paint)
                box((x+sign*1.714,n,3.292),(.139,d,.53),paint)
                for h in (2.019,2.481):
                    pole((x+sign*1.731,n-3.95,h),(x+sign*1.731,n+3.95,h),.024,BRASS,6)
            count=round(d/1.419)
            for j in range(count+1):box((x+sign*1.714,n+off+d*(j/count-.5),2.481),(.246,.093,1.235),PALE)
            for z,dy,c in [(1.638,.104,BONE),(1.882,.083,BRASS),(3.079,.125,BONE),(3.504,.069,BRASS)]:
                box((x+sign*1.714,n+off,z),(.247,d,dy),c)
            box((x+sign*1.714,n+off,1.004),(.238,d,.122),INK)
            for j in range(round(d/.435)+1):
                box((x+sign*1.788,n+off+d*(j/round(d/.435)-.5),1.287),(.04,.037,.391),CINNAMON)
        syaw=sign*pi*.5
        plaque((x+sign*1.85,n,1.332),'11   /   渡 轮 线',3.029,.465,BLUE,BONE,syaw)
        box((x+sign*1.878,n,3.765),(.068,16.46,.094),BRASS)
        for j in BOTH:
            lane((x+sign*1.72,n+j*5.21,.947),(x+sign*4.812,n+j*5.21,0.),2.421)
            pole((x+sign*.993,n+j*3.749,.95),(x+sign*.993,n+j*3.749,3.56),.045,BRASS)
            for end in (4.02,6.409):
                p=V((x+sign*1.688,n+j*end,2.19))
                box(p,(.171,.119,2.641),BLUE)
                pole(p-Z*.93,p+Z*.84,.032,BRASS)
                for h in (-.866,.616):
                    box(p+X*sign*.083+Z*h,(.281,.129,.107),OCHRE)
    box((x,n,3.985),(1.779,5.531,.172),INK)
    for j in range(-6,7):box((x,n+.411*j,4.076),(1.634,.174,.061),STEEL)
    for side in BOTH:
        lip((x+side*1.812,n-5.88,3.959),(x+side*1.812,n+5.88,3.959),LIME,False)

def arrival_garden():
    section('30 | Arrival garden / abandoned trolley and ropewalk')
    zone('SailShelters',(-132.,-59.63,3.))
    for i in BOTH:
        x=-132.+i*9.446
        for s in BOTH:canvas((x,-59.63+s*4.627,3.921),(x,-59.63,4.849),5.713,COBALT if i<0 else CINNAMON)
        for dx in (8.136,11.496):
            xx=-132.+i*dx
            for n in (-55.369,-63.891):
                strut((xx,n),0.,3.796,IRON,.234)
                if n>-56:rescue_ring((xx,n+.163,1.39),pi)
            rack((xx,-55.369,3.814),(xx,-63.891,3.814),.496,BRASS)
        xg=-132.+i*3.19
        rack((xg,-56.82,.49),(xg,-65.43,5.72),.815,STEEL)
        strut((xg,-62.222),0,3.414,IRON,.512)
        box((-132.+i*4.607,-59.181,.013),(.117,11.569,.022),OCHRE)
        for k in range(8):box((-132.+i*4.91,-54.758-k*1.31,.018),(.33,.341,.013),BONE)
        terrace(-132.+9.466*i,-69.48,5.716,5.69,5.891,TAN,.352)
        H.bench(x,-61.66,pi)
        for n in (-51.388,-75.774):P.treebox((-132.+i*11.331,n,0.),.981,i+1,BLUE)
    for i in range(-9,10):box((-132.+i*.765,-52.236,.013),(.411,1.967,.016),BONE)
    finish()
    zone('Tram_Depot',(-165.,-84.66,3.))
    dock_trolley(-165.,-84.66)
    terrace(-171.,-84.66,5.176,20.815,4.636,TAN,.386,False)
    for i in BOTH:
        x=-171.+i*2.14
        for n in (-75.,-84.66,-94.31):strut((x,n),0.,4.25,IRON,.253)
        rack((x,-75.,4.184),(x,-94.31,4.184),.676,COBALT)
    bark_stairs(-171.,-65.852,0.,pi,4.291,4.636,8.401,23)
    rail((-173.331,-74.53,4.636),(-173.331,-94.53,4.636))
    for n in (-66.043,-103.277):
        for x in (-159.31,-170.96):
            strut((x,n),0.,8.428,IRON,.23)
            box((x,n,7.43),(.271,.264,.34),BONE)
        span((-159.31,n,8.328),(-170.96,n,8.328),.221,.061,IRON)
    for x in (-164.153,-165.847):span((x,-66.043,8.056),(x,-103.277,8.056),.481,.047,BRASS)
    terrace_home(-159.,-52.24,12.64,12.85,7.678,'b28368')
    terrace_home(-162.286,-114.38,15.24,11.27,9.43,'396e74')
    finish()
    zone('Ropewalk',(-102.,-88.,6.))
    terrace_home(-102.13,-79.417,12.331,16.814,9.143,'557872')
    terrace_home(-102.513,-102.933,15.082,14.125,9.971,'984e41')
    terrace(-102.35,-91.422,6.763,5.12,10.77,WHARF)
    lane((-102.13,-56.66,0),(-102.13,-71.01,9.143),4.021)
    lane((-102.513,-124.52,0),(-102.513,-109.996,9.971),4.282)
    lane((-110.054,-102.922,9.971),(-120.811,-102.922,10.443),3.814,WHARF)
    terrace(-118.84,-102.922,4.678,7.436,10.443,WHARF,.454,False)
    for n in (-105.993,-99.817):
        strut((-119.979,n),0,9.989,IRON,.382)
        beam((-119.979,n,5.33),(-116.67,n,9.832),.298,BRASS)
    for n in (-104.498,-101.326):rack((-110.33,n,9.638),(-116.68,n,9.961),.717,BRASS)
    lip((-121.172,-106.43,10.443),(-121.172,-99.47,10.443))
    finish()

def herring_row():
    section('31 | Herring row / the fishing co-op')
    zone('Cod_Market',(84.,105.,4.))
    terrace_home(76.711,111.817,12.641,10.322,7.822,'7a5548')
    lane((76.711,94.168,0.),(76.711,106.656,7.822),4.8)
    terrace(88.412,111.817,5.248,6.118,8.42,WHARF)
    lane((88.412,93.967,0.),(88.412,108.758,8.42),4.27)
    terrace(97.115,111.817,5.29,6.721,9.77,WHARF)
    terrace(103.847,111.817,4.413,7.169,10.5,WHARF)
    terrace(102.763,101.441,5.12,5.655,8.41,WHARF)
    for x in (61.34,69.28,95.38):P.treebox((x,97.422,0.),.93,1,CINNAMON)
    for n in (102.,107.):terrace(54.,n,6.042,4.136,2.241+(n-102.)*.3,WHARF,.332)
    for x in (40.,58.18,71.45):H.bench(x,106.719,pi*.5)
    floor(43.81,50.03,113.17,124.67,WHARF,-.364,True)
    lane((46.92,110.,0),(46.92,113.171,-.364),4.225)
    for x in (44.231,49.595):
        for n in (113.89,123.857):cleat((x,n,-.362))
    sleeve((43.872,114.641,-.364),-1.454)
    finish()
    zone('Fish_auction',(110.,-91.,4.))
    terrace_home(104.19,-80.56,12.342,16.651,8.816,'2a626f',lantern=True)
    lane((104.19,-57.784,0),(104.19,-72.234,8.816),4.421)
    terrace(104.19,-94.66,6.823,6.425,9.627,WHARF)
    terrace(104.19,-104.13,7.216,5.782,8.203,WHARF)
    lane((104.19,-121.37,0.),(104.19,-107.02,8.203),4.461)
    for i in range(4):
        cargo((114.79+6.317*i,-64.338-1.955*i,0),4.795,9.512,1.855+.789*i,[COBALT,PERSIMMON,BLUE,CINNAMON][i])
    for x in (114.33,144.141):
        net_shed(x,-117.79,0)
        H.bench(x,-120.,pi)
    finish()

def water_gate():
    """Each shore has its own low ferry walk and high inspection stairs.
    They are marked by instruments, rather than a painted trace or an
    arch that would decapitate a flying player."""
    section('32a | Clocks at the south shore')
    for side in BOTH:
        zone('TideClock_'+('East' if side>0 else 'West'),(side*60.,-88.,.5))
        # Mooring clock on the water side, tied into the two end stringers.
        x=side*60.
        pole_x=x+2.83*side
        p=V((pole_x,-66.846,.026))
        strut((p.x,p.y),-2.8,3.987,BLUE,.237)
        beam(p-Z*.716,p-X*side*1.322-Z*.227,.16,BRASS)
        for j in range(10):
            box(p+Z*(.109*j-.652),(.285,.26,.04),AMBER if j%3==0 else PALE)
        # Two-sided enamel plate with a toothed brass cap and instrument
        # appendage on the outboard side. Seen above the old warehouse.
        for ori,text in [(pi,'海 心 台'),(0.,'西 仓 廊' if side<0 else '早 市 街')]:
            basis=rz(ori)
            plaque(p+Z*2.817-basis@Y*.237,text,3.188,.891,BLUE,ICE if ori else BONE,ori)
        box(p+Z*3.387,(3.437,.669,.133),BRASS)
        for j in range(6):
            box(p+Z*3.479+X*((j-2.5)*.583),(.209,.511,.098),COBALT)
        xq=p+Z*4.094
        ring(xq,.584,.105,.16,CINNAMON,24,rx(pi*.5))
        ring(xq,.538,.046,.182,ICE,24,rx(pi*.5))
        for a in range(4):
            d=V((sin(pi*a*.5),0.,cos(pi*a*.5)))
            beam(xq+d*.441,xq+d*.674,.072,PALE)
        pole(xq+Y*.154,xq-Y*.154,.132,STEEL,10)
        beam(xq+Y*.117,xq+Y*.117+V((-.272*side,0.,.309)),.079,AMBER)
        # A narrow tactile mat and brass-tipped gunnels frame the access.
        for j in range(17):
            box((x,-64.137-.373*j,.016+max(0.,.373*j-.863)*.01492),(3.507,.353,.018),WHARF if j%5 else WALNUT,rx(-.01492))
        for s in BOTH:
            for d in (65.111,69.733,75.671,81.43,87.311,93.16):
                point=V((x+1.79*s,-d,.47*(d-65.)/31.5))
                box(point+Z*.019,(.147,1.46,.027),BONE)
                box(point+Z*.036,(.19,.409,.01),ICE if d in (65.111,69.733,93.16) else BRASS)
            # Curved mooring rope on two approaches only. Leave the
            # centre and landing corners entirely open for late descents.
            a=V((x+1.929*s,-69.311,.071))
            b=V((x+1.929*s,-75.708,.161))
            for point in (a,b):
                cyl(point+Z*.363,.091,.734,BLUE,8)
                cyl(point+Z*.739,.127,.128,BRASS,8)
                cyl(point+Z*.791,.107,.095,ICE,8)
            span(a+Z*.662,b+Z*.662,.268,.027,PALE)
        # Two breakwater platforms use the corner as their turning cue.
        # No lights directly under the runner or over the glide target.
        turn=V((x+3.884*side,-102.,.49))
        for j in BOTH:
            strip(turn+V((.561*side,.601*j,0.)),turn-X*.536*side,.11,BONE,.018)
        mid=V((x-side*6.,-102.,.47))
        end=V((side*6.5,-115.,2.85))
        ux=(end-mid).normalized().cross(Z).normalized()
        for j in BOTH:
            for k in range(9):
                c=mid.lerp(end,(k+.5)/9.)+ux*j*1.497
                beam(c-Z*.038-(end-mid)*.014,c-Z*.038+(end-mid)*.014,.135,PALE if k%2 else BRASS)
        finish()

        zone('Saddler_'+('East' if side>0 else 'West'),(side*84.,-153.,11.))
        # At the upper fork the through road stays level. The orange
        # inspection stair and hollow clock number the repair gallery.
        node=V((side*80.,-153.,9.2))
        for j in BOTH:
            base=node+Y*j*1.497
            high=base-X*side*16.8+Z*7.47
            beam(base+Z*.055,high+Z*.055,.139,CINNAMON)
            for n in range(6):
                c=base.lerp(high,(n+.5)/6.)
                box(c+Z*.051,(.314,.191,.167),AMBER,ry(side*.418))
            for distance in (2.0,4.25,6.50):
                c=base+X*side*distance
                strip(c+Y*j*.368,c-Y*j*.346-X*side*.538,.125,OCHRE,.031)
            # Low-level route marking at the outer shoulder, not an
            # invisible wall under the staircase or across the bridge.
            for k in range(8):
                t=node+Y*j*2.332-X*side*(k*2.36)
                strip(t,t-X*side*1.02,.098,PALE,.025)
        # The plate sits outside the parapet; the brackets carry the dial.
        p=node+Y*4.031+X*side*1.631
        beam(p-Z*.792,p+Z*4.192,.192,IRON)
        beam(p+Z*.634,p-Y*.802-Z*.711,.126,BRASS)
        for yy,ww,tt,cc in [(3.198,3.252,'红环 · 上层',CINNAMON),(2.423,3.252,'通行 · 下层',BLUE)]:
            plaque(p+Z*yy+X*side*.194,tt,ww,.683,cc,LAMP if yy>3 else BONE,side*pi*.5)
        dial=p+Z*4.404
        ring(dial,.633,.177,.217,CINNAMON,24,ry(pi*.5))
        ring(dial,.507,.045,.242,AMBER,24,ry(pi*.5))
        box(p+Z*3.659,(.554,3.646,.152),STEEL)
        # Curved service plates lift the road profile out of bright fog.
        for j in BOTH:
            a=V((side*45.,-153.+j*4.72,8.83))
            box(a-X*side*1.512,(5.293,2.538,.693),INK,b=.054)
            for dist in (0.,1.204,2.408,3.612):
                post=a-X*side*dist+Y*j*1.268
                box(post,(.338,.138,.357),BRASS)
            p=V((side*130.,-153.+2.92*j,5.836))
            a=p-X*4.22;b=p+X*4.22
            beam(a-Z*4.497,b+Z*1.898,.287,BLUE)
            beam(b-Z*4.497,a+Z*1.898,.287,BLUE)
            beam(a-Z*4.537,b-Z*4.537,.396,INK)
            for c in (a,b):
                box(c-Z*4.535,(1.997,1.977,.722),IRON)
                box(c-Z*4.216,(2.012,1.993,.122),BRASS)
                box(c-Z*6.797,(2.675,2.616,3.726),BLUE,b=.042)
            a=V((side*130.+j*2.943,-125.,.08))
            b=a-Y*23.+Z*9.2
            for t in (.124,.433,.74,.88):
                c=a.lerp(b,t)
                beam(c-Y*.651-Z*.26,c+Y*.651+Z*.26,.119,PALE)
                beam(c-Y*.263-Z*.105,c+Y*.263+Z*.105,.159,AMBER)
        finish()

def cable_saddles():
    """The two inspection shelves hang below the cable saddles, and
    receive paired returns from the central piers. No new walking lip."""
    zone("SignalSaddles",(0.,-153.,21.))
    for s in BOTH:
        for j in BOTH:
            # Anchor shoes at the same coordinates as the three original
            # cable ends. Pin plates remain below all four approach ledges.
            hanger=V((12.*s,-153.+1.43*j,22.65))
            box(hanger,(.671,.517,.371),CINNAMON,b=.051)
            box(hanger-Z*.235,(.981,.37,.11),BRASS)
            for d in (-1,1):
                foot=V(((12.+3.506*d)*s,-153.+j*1.362,22.519))
                shoe=V((s*12.,-153.+j*1.414,21.348))
                beam(foot,shoe,.153,IRON)
                beam(shoe,hanger,.142,STEEL)
                box(foot,(.488,.382,.244),BRASS)
            for x in (9.421,14.184):
                cyl((x*s,-153.+j*1.571,22.728),.112,.186,COBALT,8,rx(pi*.5))
            beam((8.184*s,-153.+j*1.367,22.394),(15.82*s,-153.+j*1.367,22.394),.181,STEEL)
            # Portal diagonals. The only approach at street level remains
            # the centre of the road, with more than 6 m clear headroom.
            p=V((s*3.9,-153.+j*3.374,14.127))
            q=V((s*3.9,-153.+j*3.374,23.194))
            beam(p,q,.313,BLUE)
            if j!=s:
                # Tie to the existing solid opposite post rather than dropping
                # another column through the lower raceway.
                beam(p,(s*3.9,-153.+s*3.374,14.127),.284,BLUE)
                beam(p,(s*3.9,-153.+s*3.374,11.138),.215,STEEL)
            for z in (13.876,18.279,21.559):
                box((p.x,p.y,z),(.779,.766,.186),BRASS)
            beam((s*3.9,-153.+j*3.374,18.179),(s*2.687,-153.+j*1.686,22.962),.181,IRON)
            beam((s*3.9,-153.+j*3.374,16.482),(s*1.116,-153.+j*3.374,20.774),.157,IRON)
            # A pair of separately secured narrow control lines back from the tower.
            pole((s*45.,-153.+4.72*j,29.819),(s*15.337,-153.+1.396*j,22.643),.045,PALE)
            pole((s*45.,-153.+4.72*j,33.621),(s*8.929,-153.+1.396*j,22.643),.045,IRON)
    for j in BOTH:
        a=V((-3.9,-153.+j*3.372,20.84))
        b=V((3.9,-153.+j*3.372,20.84))
        beam(a,b,.277,CINNAMON)
        for q in range(8):
            c=a.lerp(b,(q+.5)/8.)
            beam(c-X*.463+Z*.124,c+X*.415+Z*2.476,.116,STEEL)
            beam(c+X*.463+Z*.124,c-X*.415+Z*2.476,.116,STEEL)
            if q%2==0:box(c-Z*.116,(.272,.142,.188),AMBER)
    finish()

def twinleaf():
    """North landing: two port wind vanes share a pivot shaft. The wing
    profiles hang vertically at rest. Each opens after one precision flight.
    Origin of the moving part = the gudgeon, not its bounding-box centre."""
    section('34 | Two leaves / the fishers’ wind gauge')
    x=43.012;n=118.92
    pivot=V((x,n,2.551));deck=V((46.92,n,-.364))
    axis=ry(pi*.5)
    zone('DoubleOar',(x,n,-.364))
    # A timber starling on the *outside* edge of the pier. No protruding
    # mast or rope on this landing, even with both flags open.
    strut((x,n),-2.976,2.613,BLUE,.411)
    for j in BOTH:
        a=V((x,n+j*.684,-2.974));b=V((x,n+j*.684,.106))
        pole(a,b,.192,IRON,8)
        box(b-Z*.527,(.727,.658,.458),BLUE,b=.056)
        ring(b-Z*.068,.233,.057,.119,BRASS,9)
        beam(b-Z*.617,b+X*1.21-Z*.617,.296,WALNUT)
        beam(b-Z*1.689,b+X*1.03-Z*.721,.212,STEEL)
        beam(b-Z*.182,pivot-X*.13,.143,INK)
        beam(pivot-Y*j*.063,pivot+Y*j*.763,.207,BRASS)
        for h in (.079,.286):
            box(b-Z*h,(.417,.417,.058),PERSIMMON)
    cyl((x,n,2.381),.183,2.187,STEEL,10)
    box((x,n,1.302),(.458,.493,1.474),'m99513c',b=.058)
    for k in range(9):
        box((x+.249,n,.768+k*.135),(.032,.287 if k%2==0 else .159,.036),AMBER if k%4==0 else PALE)
    rose=pivot+Z*.617+X*.234
    ring(rose,.534,.083,.112,BRASS,24,axis)
    cyl(rose,.433,.13,INK,18,axis)
    for ori in BOTH:
        # Brass compass needle, two points, like the chevrons on the deck.
        c=rose+X*ori*.088
        beam(c-Y*.224-Z*.123,c+Z*.186,.081,ICE)
        beam(c+Y*.224-Z*.123,c+Z*.186,.081,ICE)
    cyl((x,n,3.719),.091,.21,LAMP,10)
    # The title sits on an escutcheon in front of the shaft. Both brass
    # pins are behind it, never covering the lettering on side approaches.
    for j in BOTH:
        beam(pivot+Y*j*.316,pivot+Y*j*.536+X*.689,.093,BRASS)
    plaque(pivot+X*.715,'双 叶 台',1.581,.473,BLUE,LAMP,pi*.5)
    plaque(pivot-X*.313,'双 叶 台',1.491,.464,BLUE,PALE,-pi*.5)
    for j in BOTH:
        p=pivot+Y*j*.566
        cyl(p,.249,.927,STEEL,10,axis)
        cyl(p+X*.178,.172,.726,BRASS,10,axis)
        # Fixed labels line up with the two separate leaves. The bulbs
        # cannot be mistaken for free-floating score tokens.
        b=V((x+.037,n+j*2.027,1.756))
        beam(p-X*.14,b,.125,IRON)
        beam(b-Z*.327,pivot-Z*1.615,.098,IRON)
        box(b-X*.014-Z*.178,(.145,1.277,.858),BLUE,b=.066)
        plaque(b+X*.141,'灯 塔' if j>0 else '02 吊机',1.453,.463,BLUE,LAMP,pi*.5)
        for k in range(3):
            lens=b+X*.103+Y*(k-1)*.346-Z*.415
            cyl(lens,.117,.098,BRASS,8,axis)
            cyl(lens+X*.062,.082,.063,INK,8,axis)
    # Explanation faces the pedestrian approach near the sock, out of the
    # flight path. Split on two enamel strips so the clue remains legible
    # before a player steps onto the timber. No HUD overlay.
    # The pedestrian board is cantilevered west of the landing; even a
    # glider 4° off line can touch down across the full width of the pier.
    sock=V((43.872,114.641,1.855))
    board=sock-X*2.271
    beam(sock+Z*.253,board-X*1.703+Z*.253,.152,IRON)
    beam(sock-Z*.665,board-X*1.703-Z*.665,.125,IRON)
    beam(sock-Z*1.481,board-X*.847-Z*.655,.126,IRON)
    for j in BOTH:beam(board+X*j*1.648,board+X*j*1.648-Y*.265,.129,IRON)
    plaque(board-Y*.274,'北 堤 · 双 叶 台',3.718,.569,BLUE,LAMP)
    plaque(board-Y*.274-Z*.544,'灯塔和 02 吊机 · 各飞来一次',3.926,.492,INK,ICE)
    box(board-Y*.211+Z*.371,(3.91,.548,.119),BRASS)
    for j in BOTH:box(board+Y*.029+X*j*1.648-Z*.267,(.093,.185,1.071),BRASS)
    # Eight soft chevrons point inwards, with copper vanes beside each
    # landing datum; not a collision lip or a circular mission trigger.
    ring(deck+Z*.016,2.216,.056,.018,BRASS,32)
    for k in range(8):
        q=rz(k*pi*.25)
        for j in BOTH:
            a=deck+q@V((.36*j,2.06,.023));b=deck+q@V((0.,1.718,.023))
            strip(a,b,.066,PALE if k%2 else ICE,.014)
        box(deck+q@V((0,2.322,.016)),(.123,.449,.023),LIME if k%2 else BRASS,q)
    for j in BOTH:
        a=deck+Z*.026
        b=a+V((.82,.61*j,0.))
        beam(a,b,.069,BRASS)
        beam(b,a+V((.154,.653*j,0.)),.071,BONE)
        beam(a+V((.154,.653*j,0.)),a-X*.46,.066,BRASS)
        for i in range(7):
            box(deck+V((2.997*j,(i-3)*1.147,.012)),(.121,.615,.014),PALE if i%2 else OCHRE)
    finish()
    for i in range(2):
        j=1 if i==0 else -1
        p=pivot+Y*j*.566+X*.261
        zone('WindTally_'+str(i),p)
        # Gently convex hammered copper leaf with a raised midrib and
        # greened veins. Both faces modelled for the view back from sea.
        cyl(p,.186,.184,BLUE,12,axis)
        ring(p+X*.104,.177,.049,.061,BRASS,12,axis)
        cyl(p+X*.133,.066,.046,LAMP,7,axis)
        def sample(t,at=0.,d=.0):
            expansion=max(.006,sin(pi*t))**.73*(.386-.098*t)
            return p+V((d+.099*math.sin(pi*t)*(1.-abs(at)),j*(.388*t+.085*math.sin(pi*t))+expansion*at,-1.818*t))
        for band in range(12):
            left=band/12.;right=(band+1)/12.
            for flank in BOTH:
                near=[sample(left),sample(left,flank),sample(right,flank),sample(right)]
                far=[q-X*.047 for q in near]
                order=(3,2,1,0) if flank>0 else (0,1,2,3)
                mesh(near,[order],'mb98541' if flank==j else 'mcd9a4b')
                mesh(far,[tuple(reversed(order))],'m925c36')
                beam(near[1],near[2],.051,BRASS if band%3 else STEEL)
            beam(sample(left),sample(right),.058,PALE)
        for k in range(4):
            a=.162+.149*k
            for flank in BOTH:
                beam(sample(a,0,.031),sample(a+.147,.877*flank,.021),.034,'m35746d')
        cyl(sample(.842,0,.047),.069,.087,ICE if i==0 else AMBER,8,axis)
        finish()
        zone('WindGlass_'+str(i),p)
        # Each open leaf has a separately illuminated row of recessed bulbs.
        for k in range(3):
            lens=V((x+.241,n+j*2.027+(k-1)*.346,1.341))
            cyl(lens,.077,.063,ICE if i==0 else AMBER,8,axis)
        for k in range(4):
            a=deck+Y*j*(3.112+.332*k)+Z*.024
            box(a,(1.68-.339*k,.088,.024),ICE if i==0 else AMBER)
        finish()
    # Directional rose marks on the quay surfaces use the *actual* bearing
    # from the two launch lips. They do not intervene in the main run-up.
    for i,(x0,n0,h,post) in enumerate([
        (110.018,146.642,14.2,(111.,146.1,16.54)),
        (112.422,115.61,19.,(111.426,119.09,21.741))]):
        zone('TwinPilot_'+str(i),(x0,n0,h))
        forward=(deck-V((x0,n0,-.364))).normalized()
        side=forward.cross(Z)
        for k in range(3):
            c=V((x0,n0,h+.046))-forward*(.03+k*.551)
            for j in BOTH:
                a=c+side*.402*j-forward*.351
                strip(a,c,.073,BRASS if k else AMBER,.015)
        if i==1:
            beam(V(post)-Z*.943,V(post)+Z*.074,.139,STEEL)
            beam(V(post)-Z*.654,V(post)+X*.249-Z*.314,.081,BRASS)
        plaque(V(post)+X*.283,'双叶台',1.443,.462,BLUE,LAMP,pi*.5)
        plaque(V(post)+X*.283-Z*.463,'过半程 · 松前进' if i==0 else '距台心十米 · 收翼',2.946,.442,INK,ICE,pi*.5)
        box(V(post)+X*.117-Z*.22,(.186,.148,.725),STEEL)
        finish()

def sounding():
    """A small return from the suspension bridge to the middle sounding pier.
    Each plate is a dark brass housing plus a separate powered face. The
    articulation remains obvious at low exposure and with glow disabled.
    Neither the ornament nor the signal contributes collision or floor."""
    section('33 | Sounding / tide telegraph')
    def segment(spot,r,t0,t1,y,width,c,depth):
        steps=max(2,round((t1-t0)/.109))
        for j in range(steps):
            a=t0+(t1-t0)*j/steps;b=t0+(t1-t0)*(j+1)/steps
            p=V(spot)+Y*y
            p1=p+V((r*sin(a),0.,r*cos(a)));p2=p+V((r*sin(b),0.,r*cos(b)))
            box((p1+p2)*.5,((p2-p1).length+.009,depth,width),c,ry((b+a)*.5))
    def phases(k,powered):
        m=IRON if not powered else (LAMP if k<=1 else ICE)
        # A brass annulus with triangular radial indices. Different forms
        # for crossing, confirmation and landing, not just different colour.
        if k in (0,2,3):
            for side in BOTH:
                centre=(0.,-153.+side*3.72,27.46)
                for sign in BOTH:
                    q=sign*(.133 if powered else .105)
                    for f in BOTH:
                        a,b={0:(1.747,2.777),2:(.913,1.574),3:(.048,.792)}[k]
                        if f<0:a,b=-b,-a
                        segment(centre,3.291,a,b,q,.141 if powered else .21,m,.045 if powered else .052)
                        ang=(a+b)*.5
                        p=V(centre)+Y*q
                        for z in (-.142,.142):
                            pt=V((sin(ang+z),0.,cos(ang+z)))
                            pole(p+pt*3.441,p+pt*(3.856 if k==3 else 3.667),.049 if powered else .081,m,6)
        if k in (1,3):
            spot=V((0.,-115.,2.913 if powered else 2.887))
            for j in range(8):
                if j%2!=(k==1):continue
                q=rz(pi*j*.25)
                for side in BOTH:
                    strip(spot+q@V((.591*side,3.481,0.)),spot+q@V((0.,2.783,0.)),.109 if powered else .211,m,.016)
                if k==3:
                    strip(spot+q@Y*1.851,spot+q@Y*2.48,.083 if powered else .179,m,.018)
            for side in BOTH:
                for x in BOTH:
                    p=V((x*5.638,-115.+side*4.326,2.792))
                    if k==3:
                        ring(p+Z*(.098 if powered else .079),.402 if powered else .431,.125 if powered else .183,.039 if powered else .024,m,12)
                    else:
                        if not powered:
                            cyl(p+Z*.033,.442,.101,IRON,12)
                        cyl(p+Z*(.129 if powered else .099),.199 if powered else .232,.04,m,12)
    zone('SoundingBrass',(0.,-142.,14.))
    # Keep the observation centre and four landing approaches free.
    for k in range(4):phases(k,False)
    for r in (2.097,2.669):ring((0.,-115.,2.861),r,.067,.014,BRASS,40)
    for i in BOTH:
        p=V((3.2*i,-149.961,24.022))
        for j in range(3):
            r=p-Y*(j*.471)
            strip(r-X*.178-Y*.193,r,.069,PALE)
            strip(r+X*.178-Y*.193,r,.069,PALE)
    finish()
    for k in range(4):
        zone('SoundingLamp_%d'%k,(0.,-115. if k==1 else -153.,3. if k==1 else 27.46))
        phases(k,True);finish()

def ferry_seven():
    """The dispatched vessel, with an all-physical boarding and rooftop return.
    Build the hull in its moored pose. Only "FerrySeven" has a moving origin;
    all collision is registered in final berth coordinates and disabled at sea.
    """
    global survey_prefix
    section('32 | NORTH SERVICE · seven')
    origin=V((18.,131.27,0.))
    pt=lambda x,n,z:origin+V((x,n,z))
    zone('FerrySeven',origin)
    survey_prefix='F7_'
    # Longitudinal stations of a flared bow. Each break has a matching,
    # deliberately slightly undersized deck tile. No invisible landing at sea.
    shape=[(-11.65,.66),(-10.32,1.64),(-9.7,2.32),(-8.34,3.18),(-6.6,3.725),(8.2,3.725),(9.147,3.371),(10.,2.85)]
    for j,((xa,wa),(xb,wb)) in enumerate(zip(shape,shape[1:])):
        corners=[]
        for x,width in ((xa,wa),(xb,wb)):
            for side in BOTH:
                for k,z in ((.70,-3.44),(.92,-1.92),(.957,-1.071),(.995,-.899),(1.,.526),(1.,.78),(1.,.969)):
                    corners.append(pt(x,width*side*k,z))
        for h,c in enumerate([INK,COBALT,PALE,BLUE,PERSIMMON,PALE]):
            mesh(corners,[(h,h+1,h+15,h+14),(h+7,h+21,h+22,h+8)],c)
        mesh(corners,[(6,20,27,13)],WHARF)
        if j==0:
            for k in range(6):mesh(corners,[(k,k+7,k+8,k+1)],BLUE if k<4 else PALE)
        if j==len(shape)-2:
            for k in range(6):mesh(corners,[(k+14,k+15,k+22,k+21)],BLUE if k<4 else PERSIMMON)
        collision(pt((xa+xb)*.5,0,-.591),(xb-xa,wa+wb-.055,3.12),'Hull')
        for sign in BOTH:
            a=pt(xa,sign*wa,.973);b=pt(xb,sign*wb,.973)
            beam(a,b,.12,PALE);beam(a-Z*.793,b-Z*.793,.192,BLACK)
            if j==4 and sign<0:
                rail(a,pt(-2.12,-wa,.973),.94,STEEL);rail(pt(2.12,-wa,.973),b,.94,STEEL)
            else:rail(a,b,.94,STEEL)
    rail(pt(-11.58,-.57,.973),pt(-11.58,.57,.973),.94,STEEL)
    rail(pt(9.95,-2.776,.973),pt(9.95,2.776,.973),.94,STEEL)
    for sign in BOTH:
        for dx in (-5.61,-2.81,2.85,5.64,7.981):
            p=pt(dx,sign*3.795,-.124)
            ring(p,.463,.182,.181,COAL,14,rx(pi*.5))
            for hook in BOTH:
                pole(p+X*(hook*.374),p+Z*1.126-Y*(sign*.114)+X*(hook*.23),.027,WHARF,5)
        for x in (-7.4,8.68):cleat(pt(x,sign*2.71,.976))
        plaque(pt(-4.263,sign*3.744,-.168),'07',1.758,.968,BLUE,LAMP,pi if sign>0 else 0)
        for x in (-5.2,4.792):
            box(pt(x,sign*3.711,1.112),(.108,.148,.33),FIRE if sign==1 else ICE)
    # Twelve individual seats and a clear gangway from shore to the sea rail.
    for side in BOTH:
        xf=-3.791 if side<0 else 3.791
        for x in [xf-1.457,xf+1.457]:
            for n in (-2.201,2.201):strut((18.+x,131.27+n),.969,4.092,STEEL,.147)
        for n in [-2.236,2.236]:
            slab(pt(xf,n,2.407),(2.814,.112,2.876),OIL,'Glass')
            box(pt(xf,n,1.396),(2.884,.139,.823),PALE)
            for sign in BOTH:box(pt(xf+sign*.458,n,2.87),(.068,.149,1.97),BRASS)
            box(pt(xf,n,3.828),(2.884,.148,.158),COBALT)
        for dx in [-.883,0.,.883]:
            x=xf+dx
            for sg in BOTH:
                box(pt(x,sg*1.461,1.202),(.412,.407,.468),IRON)
                box(pt(x,sg*1.462,1.482),(.759,.737,.156),WHARF,b=.031)
                box(pt(x,sg*1.868,1.816),(.759,.158,.896),COBALT,b=.045)
                box(pt(x,sg*1.851,2.191),(.59,.162,.142),BONE)
        for sg in BOTH:
            collision(pt(xf,sg*1.508,1.604),(2.62,.846,1.274),'Bench')
            box(pt(xf,sg*.674,4.07),(2.19,.103,.102),LAMP)
        plaque(pt(xf,-2.331,3.479),'07  /  北 堤',2.641,.573,BLUE,LAMP)
    for n in [-3.27,3.27]:
        strip(pt(-6.2,n,.979),pt(6.12,n,.979),.081,OCHRE)
    for side in BOTH:
        strip(pt(1.783*side,-3.663,.98),pt(1.783*side,3.65,.98),.092,PALE)
        rescue_ring(pt(2.506*side,-2.47,2.193))
    # Aft luggage conveyor and stairs. The climb has a setback at each level
    # to leave sufficient room for a real landing in third person.
    bark_stairs(25.424,128.389,.969,0.,2.39,1.684,3.38,8)
    slab(pt(7.424,1.764,1.808),(2.423,2.53,1.69),WHARF,'Stairhead')
    slab(pt(-.45,0.,4.233),(12.15,5.38,.294),TAN,'Saloon')
    for sign in BOTH:
        strip(pt(-6.391,2.597*sign,4.386),pt(5.49,2.597*sign,4.386),.071,PALE)
        box(pt(-.462,2.705*sign,4.24),(12.143,.101,.124),PERSIMMON)
        rack(pt(-6.417,2.362*sign,4.081),pt(5.43,2.362*sign,4.081),.305,BRASS)
    lip(pt(5.551,-2.557,4.38),pt(5.551,2.557,4.38))
    # Pilot house: pressed steel skirt, windscreen, split lights, padded eaves.
    box(pt(-1.51,0.,5.511),(7.45,4.726,2.262),PALE)
    # Count the pressed edge, handrails and bumper bars as hull, not a thin
    # overhang. Avoid spurious grab-then-detach at the 19 cm roof lip.
    collision(pt(-1.51,0.,5.511),(7.821,4.96,2.262),'Pilot')
    for s in BOTH:
        for j in BOTH:
            p=pt(-1.51+s*3.79,j*2.328,4.418)
            pole(p,p+Z*2.146,.117,BRASS,7)
    for i in range(4):
        q=rz(i*pi*.5);a,b=(7.45,4.726) if i%2==0 else (4.726,7.45)
        tr=lambda x,y,z:pt(-1.51,0.,0)+q@V((x,y-b*.5,z))
        box(tr(0,-.049,5.749),(a-.259,.137,1.206),OCEAN,q)
        box(tr(0,-.049,4.72),(a-.012,.147,.183),PERSIMMON,q)
        box(tr(0,-.079,5.063),(a-.187,.232,.118),BRASS,q)
        for j in range(5):
            x=(a-.214)*(j/4-.5)
            box(tr(x,-.104,5.75),(.082,.11,1.236),BONE,q)
            if j<4:box(tr(x+(a-.214)*.125,-.121,6.25),(.729,.045,.052),LAMP,q)
    slab(pt(-1.51,0.,6.705),(7.821,5.37,.32),SLATE,'Pilothouse')
    lip(pt(2.342,-2.537,6.865),pt(2.342,2.537,6.865))
    for sign in BOTH:
        strut((13.64,131.27+sign*2.217),6.865,8.493,BRASS,.173)
        strut((16.61,131.27+sign*2.217),6.865,8.493,BRASS,.173)
        beam(pt(-4.36,sign*2.217,6.884),pt(-1.39,sign*2.217,8.467),.117,COBALT)
    slab(pt(-2.79,0.,8.65),(4.162,6.582,.314),WHARF,'Sundeck')
    lip(pt(-.724,-3.11,8.806),pt(-.724,3.11,8.806))
    lip(pt(-4.753,-3.247,8.806),pt(-.792,-3.247,8.806),PERSIMMON)
    for s in BOTH:
        for j in (0,1):
            strip(pt(-2.79+.081*s,-2.82+.35*j,8.819),pt(-2.79+1.55*s,-2.16+.35*j,8.819),.104,PERSIMMON)
    # Mast and cable stay clear of the forward roof and the ticket-hall return.
    slab(pt(-7.282,0.,5.271),(.196,.196,8.61),STEEL,'Foremast')
    pole(pt(-7.282,-1.672,8.31),pt(-7.282,1.672,8.31),.067,BRASS)
    for sign in BOTH:
        pole(pt(-7.282,sign*1.595,8.31),pt(-7.282,sign*2.961,1.635),.024,PALE)
        cyl(pt(-7.282,sign*1.595,8.48),.098,.261,ICE if sign>0 else FIRE,7)
    cyl(pt(-7.282,0,9.77),.13,.429,LAMP,9)
    # Company pennant. Brass knots stop above the walking envelope.
    pole(pt(-7.282,0.,9.68),pt(-7.282,0.,11.299),.038,BRASS)
    mesh([pt(-7.27,0.,9.982),pt(-7.27,0.,11.174),pt(-5.48,.30,10.821),pt(-5.48,.30,9.783),pt(-4.367,-.114,10.377)],[(0,1,2,3),(2,4,3)],PERSIMMON)
    pole(pt(-7.263,-.03,10.62),pt(-5.67,.159,10.329),.059,PALE)
    finish()
    zone('FerryWake',origin)
    for sign in BOTH:
        for j in range(3):
            p=pt(7.91+2.59*j,sign*(3.827+1.33*j),TIDE+.143)
            mesh([p,p+V((2.82,sign*1.021,0)),p+V((2.491,sign*.746,0)),p+V((.12,-sign*.091,0))],[(0,1,2,3)],'a94b2b5')
    finish()
    zone('FerryGangway',(18,127.,.61))
    lane((18.,126.887,.61),(18.,127.617,.969),3.81,TAN,'Board')
    for sign in BOTH:
        x=18.+2.491*sign
        pole((18.+7.34*sign,126.33,.613),(18.+5.74*sign,127.536,1.053),.046,WALNUT)
        box((x,126.68,1.54),(.181,.188,.155),ICE)
    finish()
    survey_prefix='Gate7_'
    zone('FerryGate',(18.,126.78,.61))
    rail((15.759,126.78,.61),(20.241,126.78,.61),1.,CINNAMON)
    plaque((18.,126.676,1.398),'07  /  候  船',2.243,.463,INK,LAMP)
    finish()
    survey_prefix=''


def updraft_house(x,n,h,west):
    """Vent head above two tidal condenser wells. A grated cover lets
    players recover and lift straight up; no conveyor or moving collision."""
    mark=V((x,n,h));angle=.62025 if west else 0.
    q=rz(angle)
    def p(a,b,c):return mark+q@V((a,b,c))
    title='Pump_West' if west else 'Pump_Sluice'
    zone(title,mark)
    depth=6.86 if west else 4.78
    collision(mark-Z*depth*.5,(4.85,4.85,depth),'PressureWell',q)
    accent=PERSIMMON if west else COBALT
    # Recessed cheeks. The floor and collision stop exactly at the brass
    # combing; only rivet heads and the wire of the grate sit proud.
    box(p(0,0,-depth*.5-.123),(4.582,4.582,depth-.246),BLUE,q,.28)
    for dz,w,h1,color in [(-depth+.81,4.83,.46,IRON),(-depth+1.323,4.83,.129,'ce8b42'),(-1.989,4.665,.107,BRASS),(-1.853,4.718,.13,PALE),(-1.478,4.671,.537,accent),(-.361,4.743,.303,STEEL),(-.256,4.85,.157,BRASS)]:
        box(p(0,0,dz),(w,w,h1),color,q,.097)
    for j in range(4):
        rot=q@rz(pi*.5*j)
        def u(a,b,c):return mark+rot@V((a,b,c))
        for i in range(11):
            box(u((i-5)*.341,2.323,-.936),(.256,.095,.493),'15303c',rot)
            for k in (-1,0,1):box(u((i-5)*.341,2.373,-.953+.123*k),(.229,.09,.048),STEEL if k else OCHRE,rot)
        rivet=V((2.127,2.123,0.))
        cyl(mark+rot@rivet-Z*depth*.5,.242,depth-.25,STEEL,10)
        for k in (.531,1.166,1.592,2.093):
            cyl(mark+rot@rivet-Z*k,.278,.089,BRASS,10)
        # Small raised corner covers pick out the direction of the breeze
        # without forming a lip. Four sides are traversable and climbable.
        box(u(0,2.296,-.089),(4.812,.254,.178),INK,rot,.024)
        box(u(0,2.296,.008),(3.637,.072,.015),ICE,rot)
        for s in BOTH:
            for k in range(3):
                box(u((1.831-.227*k)*s,1.998,-.128),(.198,.362,.249),accent if k!=1 else BONE,rot)
        plaque(u(0,-2.306,-1.489),'西 堤 · 风 机' if west else '内 港 · 风 机',3.223,.556,BLUE,LAMP,angle+pi*.5*j)
    # Tapered copper blades and running lights under a fixed radial mesh.
    lathe(p(0,0,-.341),[(0,2.137),(.113,2.148)],INK,32)
    ring(p(0,0,-.131),2.211,.168,.259,IRON,40)
    ring(p(0,0,-.017),2.098,.055,.046,ICE,40)
    for i in range(9):
        r=q@rz(i*tau/9.)
        pts=[mark+r@V(t) for t in [(.292,-.093,-.161),(1.281,-.386,-.192),(1.948,-.274,-.24),(1.977,.162,-.221),(1.407,.325,-.183),(.295,.147,-.147)]]
        mesh(pts,[(0,1,2,3,4,5)],'mb58b48' if i%3 else 'm65b4a9')
    for i in range(18):
        r=rz(i*tau/18)
        beam(mark+r@X*.252-Z*.024,mark+r@X*2.086-Z*.024,.067,IRON)
    for k in range(10):
        ring(mark-Z*.013,.38+k*.174,.033,.039,STEEL,32)
    cyl(mark-Z*.057,.342,.12,BRASS,16)
    cyl(mark+Z*.009,.212,.019,BLUE,16)
    ring(mark+Z*.018,.161,.038,.021,ICE,18)
    if west:
        slab(p(0,3.005,-2.54),(4.39,1.31,.624),WHARF,'TurbineFoot',q)
        lip(p(-2.05,3.651,-2.22),p(2.05,3.651,-2.22))
        for side in BOTH:
            beam(p(1.751*side,2.247,-4.08),p(1.751*side,3.477,-2.808),.191,STEEL)
    finish()

def pinwheel(at,goal,scale=.8):
    # Three radial vanes and a recessed brass arrow are painted directly on
    # the launch and receiving decks, facing their matching destination.
    p=V(at)+Z*.028
    v=(V(goal)-p);v.z=0;v.normalize()
    q=rz(atan2(-v.x,v.y))
    ring(p,.709*scale,.032,.015,BRASS,20)
    for j in range(3):
        r=q@rz(j*tau/3.)
        vs=[p+r@V((x*scale,y*scale,.009)) for x,y in [(.02,.077),(.304,.36),(.177,.516),(-.06,.619),(-.172,.378)]]
        mesh(vs,[(0,1,2,3,4)],PALE if j else ICE)
    for edge in BOTH:
        strip(p+q@V((edge*.458*scale,.763*scale,.003)),p+q@Y*(1.137*scale),.064,ICE,.012)

def pressurewalk():
    section('36 | Co-op / steam wells and sail-drying rack')
    updraft_house(-81.85,-66.60,3.716,True)
    updraft_house(8.94,26.95,1.445,False)
    # A cantilevered canvas tray, not a new wall or an elevated corridor.
    # It spans an existing street, leaving the entire street usable below.
    zone('CanvasTray',(-46,-11.84,6.89))
    x=-46.;n=-11.84;h=6.89
    slab((x,n,h-.23),(5.10,3.68,.46),WALNUT,'SailLoft')
    for k in range(17):
        box((x+(k-8)*.295,n,h+.008),(.269,3.46,.015),WHARF if k%3 else WALNUT)
    for side in BOTH:
        a=x+2.337*side
        beam((a,-4.17,5.52),(a,-10.944,6.24),.264,IRON)
        beam((a,-4.31,4.41),(a,-12.874,6.34),.146,STEEL)
        for k in range(5):
            ratio=(k+1)/6.
            beam((a,-4.24-6.704*ratio,5.52+.72*ratio),(a,-4.31-6.704*ratio,4.41+1.53*ratio),.091,STEEL)
        box((a,n,h-.547),(.337,3.91,.312),BRASS)
        box((x,n+side*1.818,h-.287),(5.177,.076,.452),COBALT)
        lip((x-2.472,n+side*1.793,h+.013),(x+2.472,n+side*1.793,h+.013))
    for k in range(8):
        x0=x+(k-3.5)*.573
        y=n-1.695
        length=.662+(.171 if k%3 else .05)
        pts=[V((x0+u,y+s,h-.421-(length if s else 0))) for u,s in [(-.283,0),(.283,0),(.269,.102),(-.239,.102)]]
        mesh(pts,[(0,3,2,1)],PALE if k%2 else 'd45b38')
        mesh([p+Y*.009 for p in pts],[(0,1,2,3)],'b99a77' if k%2 else 'a84f39')
    pole((x-2.453,n-1.668,6.401),(x+2.453,n-1.668,6.401),.059,BRASS,7)
    finish()
    zone('VentRose_West',(-102.,-80.,9.12))
    pinwheel((-129.1,-100.27,11.3),(-118.84,-102.922,10.443),.783)
    # A seam of polished 35mm rungs runs along the side that is visible
    # from the terminal loft. Only a narrow inlay in the skin: the rigid
    # apron behind it, not a decorative grab volume, carries the player.
    west=-108.2955
    for n in (-79.937,-83.001,-86.065):
        box((west-.019,n,8.595),(.134,2.875,.438),INK)
        for side in BOTH:
            eye=n+side*1.17
            box((west-.089,eye,8.692),(.097,.124,.612),BRASS)
            box((west+.123,eye,9.154),(.411,.172,.019),COBALT)
            beam((west-.129,n+side*.403,8.477),(west-.129,n,8.701),.081,ICE)
        pole((west-.106,n-1.351,8.889),(west-.106,n+1.351,8.889),.047,PALE,8)
        pole((west-.108,n-.873,8.889),(west-.108,n+.873,8.889),.055,LIME,8)
        box((west-.006,n,9.019),(.069,1.688,.045),ICE)
    pinwheel((-128.575,-96.847,11.3),(-108.44,-83.93,9.143),.718)
    pinwheel((-98.51,-76.94,9.143),(-81.85,-66.6,3.716),.967)
    pinwheel((-52.,-47.61,5.094),(-81.85,-66.6,3.716),.766)
    finish()
    zone('VentRose_Sluice',(-11.,20.,3.49))
    pinwheel((-35.,-3.,9.),(-11.1,20.1,3.5),.735)
    pinwheel((-8.454,20.89,3.49),(8.94,26.95,1.445),.893)
    pinwheel((34.152,33.18,5.64),(8.94,26.95,1.445),.742)
    finish()


def relief_changes():
    """Carry one ring and repair one existing ice chest.
    Local work remains visible after a story handoff or a later return.
    All jewelry is created in Blender, with no interaction prop as collider.
    """
    section('38 | After the answer / two dockside errands')
    zone('Relief_Locker',(4.,-51.68,1.3))
    for x in (2.72,5.21):
        # The locking pin is visible through its ring. The empty brass outline
        # makes one omission obvious even viewed from across the water gap.
        p=V((x,-51.713,1.26))
        ring(p,.637,.047,.028,BRASS,24,rx(pi/2.))
        box(p+Z*.251,(.136,.123,.172),IRON,Q,.015)
        pole(p+Z*.284,p+Z*.284+Y*.178,.044,BRASS,8)
        box(p+Z*.324+Y*.167,(.087,.057,.089),OCHRE)
    H.lifering((2.72,-51.65,1.26),.53,pi)
    finish()
    zone('Power2_FirstCatch',(13.,6.65,1.32))
    # The blue clip is on the FRONT of the same case, never in the run lane.
    p=V((13.454,6.684,1.139))
    box(p,(1.794,.026,.489),'e8e1b8',Q,.011)
    for dx in BOTH:
        box(p+X*(dx*.69)+Z*.226+Y*.024,(.157,.047,.111),BRASS,Q,.013)
    letters(p+Y*.021,'首 箱  ·  救 援 站',1.546,.317,INK,pi)
    for k in range(6):
        box((14.86+.072*k,6.666,1.164),(.047,.036,.218),ICE)
    finish()

def ice_box(x,n,h,w,d,c,z=0):
    """Lidded display well substituting the previous identical-sized freight.
    The visible lid and every handle stay BELOW the old running plane."""
    collision((x,n,.5*h),(w,d,h),'Freight')
    box((x,n,.5*(h-.573)),(w,d,h-.573),BLUE,Q,.061)
    for delta in BOTH:
        box((x+delta*(w*.5-.087),n,h*.5),(.174,d,h),STEEL,Q,.022)
        box((x,n+delta*(d*.5-.052),h-.285),(w-.242,.104,.570),COBALT,Q,.031)
        for s in BOTH:
            box((x+delta*(w*.5-.1),n+s*(d*.5-.137),.66),(.193,.178,1.269),BRASS)
        for k in range(5):
            box((x+delta*(w*.5+.008),n,.31+.117*k),(.015,3.12,.036),INK)
        for k in range(7):
            box((x-1.735+delta*.028,n+delta*(d*.5+.013),.277+k*.096),(.552,.064,.042),STEEL)
    box((x,n,h-.505),(w-.188,d-.142,.097),'7cb6c1')
    # four independent tray wells. On the co-op tray's orange side there
    # is fresh ice between the silvery fish; the other two lids stay closed.
    for j in range(4):
        a=x+(j-1.5)*1.063
        if j>=2:box((a,n,h-.039),(1.033,d-.202,.071),OIL,Q,.024)
        for k in range(7):
            y=n+(k-3)*.493
            if j>=2:
                box((a,y,h-.014),(.854,.022,.022),STEEL)
                continue
            q=rz((pi if k%2 else 0.)+.124*cos(k*1.763))
            p=V((a,y,h-.276))
            lathe(p,[(-.308,.038),(-.183,.107),(.128,.151),(.271,.105),(.344,.047)],'mb1d5db' if (k+j)%2 else 'm79b6bc',8,q@ry(pi*.5))
            pole(p+q@V((-.17,-.032,.093)),p+q@V((.147,-.024,.146)),.027,INK,7)
            cyl(p+q@V((.232,.053,.116)),.032,.031,INK,7)
            for s in BOTH:
                box(p+q@V((-.342,.08*s,0.)),(.157,.109,.031),CINNAMON,q@rz(-s*.612))
                for i in range(3):
                    box(p+q@V((-.247+.221*i,.166*s,-.078)),(.172,.104,.143),'9adce6',q@rz(s*.43),.017)
    for side in BOTH:
        box((x,n+side*(d*.5-.081),h-.043),(w-.11,.173,.086),PALE)
    for j in range(5):
        box((x+(j-2.)*1.063,n,h-.101),(.065,d-.158,.2),STEEL)
    for a in (-1.102,1.102):
        box((x+a,n+d*.5+.009,.532),(.765,.056,.257),IRON,Q,.019)
        box((x+a,n+d*.5+.061,.543),(.588,.08,.063),BRASS,Q,.021)
    plaque((x-.233,n+d*.5+.025,.531),'渡 口 鱼 档',1.344,.445,BLUE,LAMP,pi)
    box((x+.054,n+d*.5+.025,1.139),(1.924,.069,.612),INK,Q,.023)
    letters((x+.054,n+d*.5+.063,1.139),'等 待 供 电',1.533,.266,PALE,pi)
    box((15.041,n+d*.5+.017,1.151),(.638,.067,.349),INK,Q,.016)

def service_loop():
    """Foot passage and express access to the pump share the same quay.
    Top surfaces may be crossed and the two braces support a narrow tread.
    Each colored strip stops on its host, never floating over a missing lip.
    """
    section('37 | Harbor cooperative / drying rails and intake filter')
    zone('Boom_Treads',(-46.,-7.7,5.5))
    for x in (-47.17,-43.91):
        a=V((x,-5.812,4.29)); b=V((x,-10.013,6.89)); delta=b-a
        q=rz(pi)@rx(atan2(delta.z,-delta.y))
        mid=(a+b)*.5
        # Walking surface is aligned with the warehouse sill & canvas tray.
        # Only 408 mm wide. Do not bridge the center: a failed jump still
        # drops back to the street; the ground-level passage remains open.
        collision(mid-q@Z*.105,(.408,delta.length,.210),'Tread',q)
        box(mid-q@Z*.042,(.408,delta.length,.084),BRASS,q,.012)
        box(mid-q@Z*.154,(.107,delta.length,.153),STEEL,q)
        box(mid-q@Z*.21,(.215,delta.length,.042),IRON,q)
        for side in BOTH:
            box(mid+q@V((side*.16,0.,.004)),(.03,delta.length-.042,.006),PALE,q)
        for j in range(14):
            m=a.lerp(b,(j+.5)/14.)
            box(m+q@Z*.004,(.145,.085,.009),ICE if j in (1,6,12) else INK,q)
        for start,sgn in [(a,1),(b,-1)]:
            # Brass saddles have a painted reveal. Keep bolts below
            # the tread where a sliding shoe could otherwise clip them.
            h=start+q@Y*(sgn*.156)
            box(h-q@Z*.134,(.374,.237,.136),STEEL,q,.013)
            for u in BOTH:
                cyl(h+q@V((u*.141,0.,-.039)),.023,.045,OCHRE,8,q)
    finish()
    zone('Sluice_Filter',(9.61,16.5,1.465))
    # Existing cargo is at x 4.96..8.67; the east ramp starts at 12.19.
    # New slot occupies 8.70..10.52. x=11.04 remains a normal walking
    # lane, and the accessible cargo top is another route over this mouth.
    x=9.61; y=16.474; w=1.818; d=2.913
    lo=1.25; hi=2.972
    slab((x,y,(lo+hi)*.5),(w,d,hi-lo),COBALT,'Intake',Q,.032)
    for side in BOTH:
        x1=x+side*(w*.5-.067)
        slab((x1,y,lo*.5),(.134,d,lo),IRON,'Cowl')
        for z1 in (.145,.977):
            box((x1,y,z1),(.158,d+.015,.092),BRASS)
        box((x1,y,lo-.067),(.151,d,.129),OCHRE)
        for sign in BOTH:
            p=V((x1,y+sign*(d*.5+.017),0.))
            box(p+Z*.65,(.092,.036,.605),PALE)
            box(p+Z*.83,(.094,.042,.074),OCHRE)
        # Keep the indicated slide width tied to real collision.
        box((x+side*.634,14.711,.012),(.054,6.922,.013),PALE)
        box((x+side*.634,17.011,.021),(.065,1.865,.014),LIME)
    for side in BOTH:
        q=rz(pi if side>0 else 0.)
        p=V((x,y+side*(d*.5+.016),lo))
        box(p+Z*.76,(w-.085,.037,1.34),BLUE)
        box(p+Z*.123,(w-.055,.07,.225),OCHRE)
        for j in range(9):
            q1=q@ry(.57)
            box(p+q@V((.189*(j-4),-.043,.116)),(.087,.029,.209),INK,q1)
        box(p+q@V((0.,-.045,.324)),(1.362,.083,.051),ICE)
        for i in range(6):
            box(p+Z*(.84+.12*i), (1.653,.094,.055),STEEL,rx(side*.371))
        plaque(p+q@V((0.,-.078,.566)),'滤 风  ·  1.25 m',1.734,.355,INK,LAMP,pi if side>0 else 0.)
    for j in range(6):
        box((x,y+(j-2.5)*.414,hi+.005),(1.76,.036,.01),STEEL)
    for j in range(3):
        for s in BOTH:
            a=V((x+s*.271,12.006+j*.64,.023)); b=V((x,12.006+j*.64+.204,.023))
            strip(a,b,.063,ICE,.014)
    pinwheel((9.61,20.34,0.),(8.94,26.95,1.445),.832)
    finish()

def lamphouse_frame():
    """North light-yard. Deck edges and cardinal ramps in one survey,
    indexed as x0 x1 north0 north1 top thickness. The hoist lane through
    the middle of both warehouses remains accessible at street level."""
    parts=[
        (-161.18,-152.45,90.44,96.,4.31,.407,'Turn'),
        (-156.26,-143.89,109.,114.,8.64,.438,'North'),
        (-148.13,-144.87,94.,109.,8.64,.34,'Beam'),
        (-152.63,-143.89,89.42,94.,8.64,.437,'South'),
        (-161.18,-152.63,89.42,94.,8.64,.437,'Roof'),
        (-143.89,-142.14,107.11,112.86,8.64,.52,'Lip'),
        (-144.87,-143.89,107.11,109.,8.64,.438,'Lip'),
        (-141.26,-137.33,93.76,96.94,1.43,1.43,'Cart'),
        (-142.64,-139.12,100.11,103.37,3.87,3.87,'Stool'),
        (-139.9,-136.315,107.06,111.69,6.49,6.49,'Stool'),
        (-152.2,-148.91,100.24,103.62,11.32,11.32,'Lens'),
    ]
    # Rear and outer edges of the working aisles, not open steps.
    for x in [-161.,-153.02]:
        for n in [90.7,95.57]:parts.append((x-.169,x+.169,n-.169,n+.169,4.31,4.31,'Pillar'))
        for n in [90.7,93.7]:parts.append((x-.169,x+.169,n-.169,n+.169,8.64,4.33,'Pillar'))
    for x,n in [(-148.,89.755),(-144.182,89.755),(-144.182,93.68),
          (-155.956,109.47),(-155.956,113.72),(-148.01,113.72),
          (-144.118,113.72),(-144.118,107.412),(-144.998,99.02)]:
        parts.append((x-.152,x+.152,n-.152,n+.152,8.64,8.64,'Pillar'))
    for n0,n1 in [(91.1,95.6),(96.1,104.5),(105.0,110.2)]:
        parts.append((-161.36,-161.14,n0,n1,7.3,7.3,'Glass'))
    for n0,n1 in [(89.65,96.),(99.,104.11),(106.,112.03)]:
        parts.append((-135.86,-135.55,n0,n1,4.28,4.28,'Glass'))
    for x0,x1 in [(-161.11,-153.),(-152.9,-148.55),(-143.8,-142.01)]:
        parts.append((x0,x1,89.61,89.88,7.47,7.47,'Glass'))
    parts.append((-152.49,-148.36,109.84,110.76,1.11,1.11,'Counter'))
    # The calibrated lamp faces the aperture on the under-gallery; these
    # interruptions are also real collision, not invisible detail planes.
    parts.extend([(-148.48,-144.03,89.59,89.876,8.21,2.0,'Lintel'),
        (-161.045,-157.437,110.98,111.24,7.29,1.61,'Lintel'),
        (-161.045,-160.71,110.98,111.24,5.72,5.72,'Pillar'),
        (-157.772,-157.437,110.98,111.24,5.72,5.72,'Pillar'),
        (-161.15,-157.75,96.27,110.98,7.29,.276,'Shade'),
        (-161.0,-158.9,94.001,96.27,7.29,.276,'Shade')])
    ramps=[
        (-159.21,111.31,0.,96.,4.31,3.54),
        (-154.5,96.,4.31,109.,8.64,3.52),
        (-139.295,89.16,0.,93.76,1.43,3.93)]
    return parts,ramps

def optic_panel(p,q,r,on=False):
    """A stepped-back section leaves each prismatic shoulder
    exposed. No alpha blend or per-frame transparent sorting required."""
    face=lambda d:p+(q@Z)*d
    if on:
        cyl(face(.065*r),.231*r,.017*r,LAMP,18,q)
        for rr,m in [(.285,AMBER),(.57,LAMP),(.82,AMBER)]:
            ring(face(.059*r),rr*r,.032*r,.01*r,m,24,q)
        return
    cyl(face(-.061*r),r,r*.11,BRASS,24,q)
    ring(face(.0),r,.047*r,.067*r,STEEL,24,q)
    # Lacquered positive and negative shoulders echo the sea and sky.
    for i,edge in enumerate([.95,.842,.725,.60,.461,.333]):
        rr=edge*r
        tint=['g61b7c0','g224659','g75d1bd','g245c68','gbee2c5','g58b7ac'][i]
        lathe(p,[(-.014*r,rr),(.047*r,rr-.065*r),(.044*r,rr-.091*r),(-.014*r,rr-.139*r)],
              tint,24,q,False,False,False)
    lathe(p,[(-.019*r,.223*r),(.042*r,.179*r),(.057*r,.098*r),(.063*r,.02*r)],'g9bd6ce',18,q,True,False,True)
    for j in range(8):
        a=q@rz(tau*j/8)
        cyl(face(.037*r)+a@X*(r*.978),r*.018,r*.031,BRASS,6,q)
def lens_case(mid,w,d,h,on=False):
    # The four optical service panels face the atrium, street, sea, and
    # ascending crew. On both floors it is the same instrument.
    x,n=mid;o=V((x,n,0))
    if not on:
        box(o+Z*h*.5,(w-.134,d-.139,h-.12),BLUE,Q,.087)
        for i in BOTH:
            for j in BOTH:
                p=o+V((i*(w*.5-.073),j*(d*.5-.073),0))
                box(p+Z*h*.5,(.142,.142,h),BRASS)
                for z in (1.2,4.56,7.42,10.88):
                    cyl(p+Z*z,.126,.176,'m936141',8)
        for z in (.237,1.,4.81,5.22,5.78,7.86,10.951,h-.1):
            box(o+Z*z,(w-.01,d-.01,.2),BRASS if z in (1.,5.22,9.301) else IRON,Q,.045)
        for j in range(5):
            box(o+Z*(1.31+j*.152),(w-.064,d-.064,.09),OIL)
        ring(o+Z*(h+.005),1.266,.097,.014,LIME,24)
        for i in range(8):
            q=rz(i*tau/8.)
            box(o+q@V((1.411,0,h+.011)),(.17,.062,.02),PALE,q)
        for sign in BOTH:
            strip(o+V((1.76,sign*1.77,.02)),o+V((-1.76,sign*1.77,.02)),.087,BRASS)
            strip(o+V((sign*1.76,1.77,.02)),o+V((sign*1.76,-1.77,.02)),.087,BRASS)
    for k in range(4):
        a=rz(k*tau/4);q=a@rx(pi*.5);edge=(w if k%2 else d)*.5
        for h1,r in [(3.37,1.207),(9.42,1.431)]:
            p=o+(q@Z)*(edge-.015)+Z*h1
            optic_panel(p,q,r,on)
        if not on:
            box(o-a@Y*edge+Z*5.485,(2.778,.073,.329),INK,a)
            for i in range(9):
                box(o+a@V(((i-4)*.26,-edge-.047,5.49)),(.08,.018,.195 if i%2==0 else .123),BRASS,a)
        else:
            for i in range(5):
                box(o+a@V(((i*2-4)*.26,-edge-.064,5.49)),(.068,.022,.179),ICE,a)

def lampworks():
    """Two shuttered sheds and an optical yard. Entrance and landings
    from the working quay remain available regardless of relay state."""
    section('39 | Beacon foundry / open-air lens court')
    zone('LanternYard',(-148.,102.,3.3))
    panels,stairs=lamphouse_frame()
    for x0,x1,n0,n1,h,t,tag in panels:
        w=x1-x0;d=n1-n0;cx=(x0+x1)/2;cn=(n0+n1)/2
        p=V((cx,cn,h-t*.5));o=V((cx,cn,0))
        collision(p,(w,d,t),'Light'+tag)
        if tag=='Lens':
            lens_case((cx,cn),w,d,h)
        elif tag=='Glass':
            # Unequal panes turn from petrol to pale green below the
            # copper ventilation strip. The gaps really are open doors.
            side=w<d
            q=rz(pi*.5 if side else 0.)
            length=max(w,d);thick=min(w,d)
            point=lambda u,v,z:o+q@V((u,v,z))
            box(p,(length,thick-.091,h),BLUE,q)
            parts=max(1,round(length/1.593))
            sx=length/parts
            for j in range(parts):
                x=(j+.5-parts*.5)*sx
                box(point(x-sx*.5+.038,0,h*.5),(.076,thick,h),IRON,q)
                for row in range(3):
                    ht=(h-1.275)/3.
                    m=('g356478','g8ab0ac','g507c87','g67928e','g3c6979')[(j+2*row)%5]
                    box(point(x+.032,0,.914+(row+.5)*ht),(sx-.112,thick-.035,ht-.091),m,q)
                box(point(x,0,.452),(sx-.08,thick-.023,.598),CINNAMON,q)
            for z in [.086,.91,h-.228]:
                box(point(0,0,z),(length,thick+.028,.126),BRASS,q)
        elif tag=='Pillar':
            box(p,(w,d,t),IRON)
            for z in (.161,t-.146):
                box(o+Z*(z+h-t),(w+.028,d+.028,.207),BRASS)
            box(o+Z*(h-t+.985),(w+.013,d+.013,.127),OCHRE)
        elif tag=='Counter':
            box(p,(w,d,t),WALNUT)
            for j in range(5):
                x=cx+.784*(j-2)
                box((x,cn,.519),(.712,d+.024,.779),BLUE)
                for s in BOTH:
                    box((x,cn,.519+s*.19),(.203,d+.051,.052),BRASS)
            box((cx,cn,h-.06),(w,d,.12),PALE)
            # Inventory of replacement amber filters. The cabinet stays
            # flat and usable as a foothold, not a set of phantom props.
            for i in range(4):
                a=o+V((.927*(i-1.5),0,h+.004))
                cyl(a,.337,.008,'gd09059',16)
                ring(a+Z*.006,.35,.057,.013,BRASS,16)
        elif tag in ('Cart','Stool'):
            m=OCHRE if tag=='Cart' else ('298690' if h<5. else 'b65037')
            box(p,(w-.124,d-.124,t-.079),m)
            for i in BOTH:
                for j in BOTH:box((cx+i*(w*.5-.091),cn+j*(d*.5-.091),h*.5),(.182,.182,h),IRON)
            for v in [.1,h-.352,h-.091]:
                box((cx,cn,v),(w,d,.181),IRON if v<h-.095 else BRASS)
            for axis in [0,pi*.5,pi,-pi*.5]:
                q=rz(axis);tall=abs(axis)==pi*.5
                a,b=(d,w) if tall else (w,d)
                base=o-q@Y*(b*.5-.036)
                box(base+Z*(h-.09),(a-.28,.084,.084),LIME,q)
                if tag=='Stool':
                    box(base+Z*(h*.51),(a-.589,.042,h-1.1),BLUE,q)
                    for j in range(5):
                        box(base+q@V(((j-2)*.42,-.016,h*.51)),(.146,.056,h-1.37),STEEL,q)
                    box(base+q@V((0.,-.044,h*.642)),(2.44,.047,.828),INK,q)
                    letters(base+q@V((0.,-.071,h*.642)),'02' if h<5 else '03',1.66,.59,LAMP,axis)
                else:
                    for j in BOTH:
                        base2=base+q@V((j*(a*.5-.736),-.005,.524))
                        cyl(base2,.392,.056,COAL,10,q@rx(pi*.5))
                        cyl(base2-q@Y*.037,.192,.074,STEEL,8,q@rx(pi*.5))
            for side in BOTH:
                box((cx+side*(w*.5-.111),cn,h+.007),(.148,d,.01),LIME)
                box((cx,cn+side*(d*.5-.094),h+.007),(w-.33,.145,.01),LIME)
            for k in range(4):box((cx+(k-1.5)*.437,cn,h+.003),(.134,d-.665,.006),INK)
        elif tag in ('Lintel','Shade'):
            box(p,(w,d,t),BLUE)
            if tag=='Shade':
                for j in range(5):
                    box((cx+(j-2)*(w/5),cn,h-.046),(w*.157,d,.101),OCEAN)
                box((cx,cn,h-t-.023),(.144,d-.05,.062),LAMP)
        else:
            coat=WHARF if tag in ('Turn','Beam','North') else SLATE
            box(p,(w,d,t),coat)
            # Recessed copper flanges sit below the deck, not across
            # the running plane. One isolated line is the lens bench.
            for sign in BOTH:
                box((cx+sign*(w*.5-.057),cn,h-t*.5),(.12,d-.04,t-.021),IRON)
                box((cx,cn+sign*(d*.5-.043),h-t*.61),(w-.033,.094,t*.428),BRASS)
            if tag=='Beam':
                for side in BOTH:
                    box((cx+side*(w*.5-.089),cn,h+.004),(.138,d-.01,.008),LIME)
                    box((cx+side*(w*.5-.089),cn,h-t-.009),(.138,d-.01,.025),BRASS)
                for j in range(4):
                    box((cx,cn+(j-1.5)*3.72,h-t-.062),(w,.173,.147),IRON)
                    box((cx,cn+(j-1.5)*3.72,h-t-.136),(w-.852,.09,.046),LAMP)
    for x,n0,h0,n1,h1,w in stairs:
        lane((x,n0,h0),(x,n1,h1),w,WALNUT if x<-150. else TAN,'LightSlope')
    # Egress side: pass the west signal tower, then turn onto the north
    # platform. No barrier or mission-driven door ever gates the stair.
    plaque((-146.25,89.505,7.237),'制 灯 工 场',4.27,1.388,BLUE,LAMP)
    plaque((-150.42,89.524,2.348),'看台  ·  沿海西坡',3.348,.743,INK,PALE)
    plaque((-142.99,89.523,2.342),'校光台',1.535,.737,INK,LAMP)
    plaque((-159.215,111.341,6.355),'看 台  ·  缓 坡',3.41,1.085,INK,LAMP,pi)
    plaque((-150.09,113.92,7.184),'西 坡',3.128,1.017,INK,LAMP,pi)
    # Access above the counter; the suspended board is hung on two beams.
    for x in (-151.37,-148.81):pole((x,113.91,7.635),(x,113.91,8.204),.048,STEEL)
    for x in (-147.88,-145.106):
        strip((x,88.4,.014),(x,115.51,.014),.048,BRASS)
        for y in (90.15,97.2,105.7,112.):box((x,y,.021),(.091,.414,.011),PALE)
    # Direction of daylight through the two real side doors.
    for y in [97.65,105.04]:
        for x in [-136.16,-137.1,-138.03]:
            box((x,y,.021),(.14,.816,.011),PALE)
    for y in [96.97,100.09,103.39,107.04]:
        for x in [-139.749,-139.245]:box((x,y,.019),(.158,.419,.014),OCHRE)
    lip((-148.122,89.409,8.64),(-144.992,89.409,8.64),OCHRE)
    lip((-142.128,107.31,8.64),(-142.128,112.56,8.64))
    for side in BOTH:
        for y in [90.21,91.28]:
            strip((-146.49+side*.595,y,8.652),(-146.49,y-.415,8.652),.12,PALE)
        # No misleading continuation beyond the edge by the water.
        strip((-155.55,117.18+side*.094,.021),(-144.044,117.18+side*.094,.021),.057,OCHRE)
    strip((-156.11,113.868,8.653),(-144.11,113.868,8.653),.181,OCHRE)
    for j in range(4):
        strip((-156.+j*3.,113.44,8.653),(-155.143+j*3.,113.44,8.653),.096,PALE)
    # Flight from this higher lintel reaches the existing parade ramp.
    # Wing stamp only, not a turbine logo: there is no updraft here.
    tip=V((-150.555,101.93,11.345))
    q=rz(atan2(93.-101.93,-108.+150.555))
    lip((-148.885,100.46,11.321),(-148.885,103.4,11.321))
    for side in BOTH:
        for j in range(3):
            a=tip+q@V((.824-j*.25,side*(.061+j*.039),0))
            b=tip+q@V((-.237-j*.238,side*(.758-.104*j),0))
            strip(a,b,.093,PALE if not j else LIME,.014)
    # Fixed name plaque, with a second, closer lid when a response arrives.
    plaque((-148.828,101.93,1.528),'灯塔  ·  待回信',2.738,.742,INK,PALE,pi*.5)
    finish()
    zone('Power0_LightReturns',(-150.55,101.93,4.67))
    lens_case((-150.555,101.93),3.29,3.38,11.32,True)
    plaque((-148.779,101.93,1.528),'灯塔  ·  收到',2.735,.736,CINNAMON,LAMP,pi*.5)
    finish()

def cable_frame():
    # site coordinates x0 x1 n0 n1 top thickness label. Closed housings.
    return [
    (97.,112.,-148.74,-125.,0.,.51,'Floor'),
    (106.46,109.96,-132.,-128.23,2.44,2.44,'First'),
    (103.11,106.32,-138.78,-135.23,4.94,4.94,'Second'),
    (99.17,102.98,-145.67,-141.87,7.52,7.52,'Third')]
def cable_yard():
    """An unloading wharf occupies the hollow inside the bridge east bend.
    Open the full width of the northern edge; the old approach and polished
    brass trial begin at their original point. x0 x1 n0 n1 top thickness."""
    section('40 | South bay / capstan drums and working quay')
    zone("WindingQuay",(104.,-136.,3.41))
    for j,(x0,x1,n0,n1,h,t,tag) in enumerate(cable_frame()):
        x=(x0+x1)*.5;n=(n0+n1)*.5;w=x1-x0;d=n1-n0
        p=V((x,n,h-t*.5))
        collision(p,(w,d,t),'Rope'+tag)
        if not j:
            box(p,(w,d,t),WALNUT)
            for k in range(38):
                box((x,n0+d*(k+.5)/38.,.003),(w-.022,d/38.-.018,.007),WHARF if k%4 else WALNUT)
            for side in BOTH:
                px=x+side*(w*.5-.242)
                box((px,n,-.129),(.417,d,.272),IRON)
                box((px,n,.013),(.044,d,.011),OCHRE)
                for i in range(4):
                    py=n0+.738+i*(d-1.476)/3.
                    strut((px,py),-2.68,-.483,STEEL,.65)
                    box((px,py,-.229),(.56,.556,.577),INK)
                    box((px,py,.067),(.334,.335,.055),BRASS)
                    cyl((px,py,.106),.109,.069,STEEL,9)
                # The return walk is unbroken below the winches. Two short
                # raised handrails flank the outer moorings, not the road.
                rail((px,-140.06,0.),(px,-135.,0.),.95,STEEL)
            for k in range(9):
                px=x+(k-4)*1.624
                box((px,n0+.176,.012),(1.141,.191,.017),OCHRE)
            for px in (97.255,111.745):
                for py in (-126.43,-146.99):cleat((px,py,.031),pi*.5)
            continue
        # Enclosed cable drives. The full-height housings are climbable
        # on all four sides. Inlaid drum faces maintain a true surface.
        colour=(None,BLUE,'286a6a',CINNAMON)[j]
        body=(None,COBALT,'37918a',PERSIMMON)[j]
        box(p,(w-.048,d-.048,t-.011),colour,b=.073)
        for s in BOTH:
            for e in BOTH:
                a=V((x+(w/2-.094)*s,n+(d/2-.094)*e,h/2.))
                box(a,(.192,.192,h-.031),STEEL)
                for z in (.274,h-.338):
                    box((a.x,a.y,z),(.231,.232,.131),BRASS)
            for z,dz,c in [(.195,.379,INK),(h-.274,.422,body),(h-.081,.144,BRASS)]:
                box((x,n,z),(w-.027,d-.024,dz),c)
            # Paired inspection panels and a strip of copper vanes.
            for q in (-1,1):
                y=n+s*(d*.5-.014)
                a=x+q*(w*.5-.346)
                box((a,y,h*.5),(.244,.032,h-1.),body)
                for k in range(j*3+1):
                    box((a,y+.029*s,.692+k*(h-1.523)/(j*3)),(.182,.042,.081),BRASS)
            # Drum windows: brass lip, inset brushed steel spindle with
            # counterweighted spokes and alternating coiled cable bands.
            for ax,scale in [(X,ry(pi/2)),(Y,rx(pi/2))]:
                a=V((x,n,h-.583-.825*j))+ax*((w if ax==X else d)*.5-.059)*s
                r=(.666,1.026,1.158)[j-1]
                cyl(a,r,.065,INK,28,scale)
                ring(a+ax*(.042*s),r,.107,.048,BRASS,28,scale)
                for k in range(4):
                    ring(a+ax*(.038*s),r*(.839-.083*k),.052,.034,WALNUT if k%2 else OCHRE,24,scale)
                for k in range(6):
                    q=scale@rz(k*pi/3.+j*.397)
                    box(a+ax*(.074*s)+q@X*r*.412,(r*.887,.087,.048),STEEL,q)
                cyl(a+ax*(.071*s),r*.344,.075,colour,14,scale)
                cyl(a+ax*(.112*s),r*.137,.045,BRASS,9,scale)
            if j==3:
                for k in range(10):
                    y=n+s*(d*.5+.01)
                    box((x,y,.719+k*.196),(1.918,.043,.101),INK)
            lip((x0+.12,n+s*(d/2-.009),h),(x1-.12,n+s*(d/2-.009),h))
            lip((x+s*(w/2-.008),n0+.096,h),(x+s*(w/2-.008),n1-.096,h),OCHRE)
        # Flush hatch plates read at grazing angles. Graduated chevrons
        # identify each casing without turning the floor into a waypoint.
        box((x,n,h-.018),(w-.197,d-.197,.038),IRON)
        for k in range(8):
            box((x+(k-3.5)*(w-.264)/8,n,h+.007),((w-.264)/8-.023,d-.354,.013),colour if k in (0,7) else body)
        for k in range(j):
            box((x+.31*(k-(j-1)*.5),n,h+.024),(.126,1.047,.013),PALE,rz(-.43))
        for side in BOTH:
            for sign in BOTH:
                cyl((x+side*(w*.5-.318),n+sign*(d*.5-.335),h+.016),.071,.022,BRASS,8)
    # Shore-facing names. Sign posts on the outside edge of the pier;
    # the long street and the old approach stay unobstructed.
    arm=V((111.835,-126.891,0.))
    strut((arm.x,arm.y),0.,4.881,BLUE,.182)
    ring(arm+Z*4.465,.447,.104,.141,BRASS,18,rx(pi*.5))
    for side in BOTH:
        off=side*1.437
        holder=arm+X*off
        slab(holder+Z*3.301,(2.873,.318,.85),CINNAMON if side<0 else COBALT,"RopeSign")
        plaque(holder+Y*.189+Z*3.3,'攀缆架' if side<0 else '缓坡',2.764,.738,CINNAMON if side<0 else COBALT,LAMP,pi)
        beam(arm+Z*4.02,holder+Z*3.712,.088,BRASS)
        tip=holder+X*side*1.338+Z*3.307+Y*.267
        for sign in BOTH:beam(tip,tip-X*side*.184+Z*.206*sign,.057,PALE)
    # No wing effect: this is the same incoming free glide as elsewhere.
    # The receiving hatch on the middle drive carries the landing mark.
    for j in range(2):
        for side in BOTH:
            a=V((104.715+side*.684,-136.481-j*.319,4.975))
            strip(a,a-X*side*.453-Y*.206,.084,PALE,.014)
    # The steel is wire, not a plank. Terminate each strand in an
    # eye and a short cast shoe seated well below the jumping surface.
    # The horizontal lip uses the same pale enamel as the drive tops.
    # It is flush with the real deck and adds NO grab or landing helper.
    for x in (101.,109.):
        j=(x-45.)/8
        p=V((x,-148.28,8.52))
        t=(V((45.,-148.28,22.+j*1.53))-p).normalized()
        beam(p-Y*.677,p,.34,IRON)
        box(p-Y*.651,(.693,.102,.643),INK,b=.035)
        cyl(p,.275,.31,STEEL,14,rx(pi*.5))
        cyl(p+Y*.15,.138,.129,BRASS,9,rx(pi*.5))
        pole(p+t*.18,p+t*.642,.122,IRON,9)
        pole(p+t*.595,p+t*.672,.125,BRASS,9)
    seam=V((103.894,-148.947,9.2))
    box(seam-Z*.213,(4.02,.047,.397),INK)
    for sign in BOTH:
        shoe=seam+X*sign*1.834
        box(shoe-Z*.241,(.279,.083,.462),OCHRE)
        for z in (-.141,-.345):
            cyl(shoe+Y*.064+Z*z,.058,.052,BRASS,7,rx(pi*.5))
        strip(shoe-Y*1.237+Z*.015,shoe+Z*.015,.198,PALE,.014)
        strip(seam+X*sign*.472-Y*.622+Z*.019,seam-Y*1.134+Z*.019,.123,PALE,.014)
    lip(seam-X*1.702,seam+X*1.702,LIME)
    # A twin chisel inlay faces the centre of the cable-free space.
    for sign in BOTH:
        tip=V((101.921,-145.468,7.553))
        aim=V((.428,-.904,0.))
        strip(tip-aim*.517+aim.cross(Z)*sign*.419,tip,.097,PALE,.011)
    finish()


def pile_foot():
    """Walk out of the caisson. Same upper gap, no bypass across the sea.
    The existing basement is a legal safe-save point at -0.869m. Depart
    under the approach deck and turn while even tall runners have room.
    Stationary and walkable in both directions, including old saves."""
    section('41 | East pier / waterline service gallery')
    zone('PileFoot',(162.,135.,-.45))
    h=-.869
    # Replace the rounded top silhouette with a flush corrosion cap.
    # Its concrete block was always the standing surface.
    box((160.,148.,h-.079),(7.21,6.57,.166),INK,b=.028)
    for i in range(14):
        x=160.+(i-6.5)*.508
        box((x,148.,h+.008),(.477,6.404,.013),SLATE if i%3 else SKIN)
        for s in BOTH:cyl((x,148.+s*3.015,h+.023),.048,.027,BRASS,7)
    for i in BOTH:
        for j in BOTH:
            box((160.+i*2.306,148.+j*3.179,h+.018),(2.512,.139,.023),OCHRE)
        box((160.+i*3.51,148.,h+.018),(.104,6.31,.023),OCHRE)
    # Width 2.82 throughout. The corner joins on the level. The outer
    # flight begins only after clearing the upper inclined deck's edge.
    lane((160.,144.72,h),(160.,136.56,h),2.82,WHARF,'Rescue',.268,False)
    face((162.43,135.15),7.68,2.82,h,WHARF,.268,'Rescue')
    lane((164.86,133.74,h),(164.86,121.,0.),2.82,WHARF,'Rescue',.268,False)
    for x,n in [(158.82,141.32),(161.18,141.32),(158.82,134.11),(166.04,136.24),(163.74,132.1),(166.04,126.81)]:
        z=h+max(0.,133.74-n)*(-h)/12.74
        strut((x,n),-2.74,z-.268,IRON,.31,False)
    def chord(start,finish):
        a,b=V(start),V(finish);d=b-a
        q=rz(atan2(-d.x,d.y))@rx(atan2(d.z,hypot(d.x,d.y)))
        count=max(1,round(d.length/2.48))
        for k in range(count+1):
            p=a.lerp(b,k/count)
            box(p+Z*.384,(.083,.083,.77),IRON)
            box(p+Z*.65,(.103,.103,.088),ICE if k%2==0 else BRASS)
        for z,width,c in [(.745,.087,OCHRE),(.434,.052,STEEL),(.089,.09,IRON)]:
            beam(a+Z*z,b+Z*z,width,c)
        collision((a+b)*.5+Z*.387,(.104,d.length+.027,.786),'Rail',q)
    for x,n in [(158.707,133.86),(161.293,136.44)]:
        chord((x,144.26,h),(x,n,h))
    chord((158.707,133.86,h),(163.56,133.86,h))
    chord((161.293,136.44,h),(166.153,136.44,h))
    chord((166.153,136.44,h),(166.153,133.74,h))
    for x in [163.567,166.153]:
        chord((x,133.74,h),(x,121.32,-.022))
    # Flush enamel at the outside of the turning elbow. The offset keeps
    # the backs of the signs out of the follow camera when turning back.
    for x,n,d,word,angle in [(162.18,133.86,1.,'回岸',pi),(162.68,136.44,-1.,'检修墩',0.)]:
        c=V((x,n,h+.427))
        slab(c,(2.23,.153,.583),INK,'RescuePlate')
        plaque(c-X*(d*.239)+Y*(d*.164),word,1.709,.534,COBALT,LAMP,angle)
        box(c+X*(d*.835)+Y*(d*.151),(.511,.149,.527),CINNAMON,b=.03)
        for side in BOTH:
            beam(c+X*(d*.95)+Y*(d*.229),c+X*(d*.741)+Y*(d*.229)+Z*(side*.156),.069,LAMP)
        for side in BOTH:box(c+X*(side*.939)-Y*(d*.081),(.093,.053,.704),IRON)
    # One direction only on the wet rescue strip; the two bronze lines
    # are deliberately distinct from the white take-off lips upstairs.
    marks=[(160.,146.28),(160.,143.64),(160.,140.21),(160.,136.89),(161.92,135.15),(163.42,135.15),(164.86,133.29),(164.86,129.34),(164.86,125.03)]
    for x,n in marks:
        y=h+max(0.,133.74-n)*(-h)/12.74+.03
        v=X if n==135.15 else (-Y+(Z*.0682 if n<133.74 else Z*0.))
        p=V((x,n,y))
        for i in BOTH:
            strip(p+v*.244,p-v*.221+v.cross(Z)*.372*i,.087,OCHRE,.015)
    finish()


if __name__=='__main__':
    old_town();outer_harbor();west_terminal();tower_crane();island()
    sea_warehouse();east_freezer();west_head();organ();south_span()
    graving_dock();forecourt();kite_quarter();pavilion();shipwright_stall()
    tide_alley();quay_shops();arrival_garden();herring_row();ferry_seven();water_gate();cable_saddles();sounding();twinleaf();sleeves();pressurewalk();service_loop();relief_changes();lampworks();cable_yard();pile_foot()
    # Keep the editable file in ordinary separate material slots. Only the
    # shipping GLB is packed; rerunning the source is deterministic.
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.shading.color_type='VERTEX'
                region=area.spaces.active.region_3d
                region.view_location=(0.,40.,4.);region.view_distance=34.
    bpy.ops.file.make_paths_relative()
    bpy.ops.wm.save_as_mainfile(filepath=str(BASE/'quay.blend'),compress=True,relative_remap=True)
    if os.getenv("ROOFLINE_HARBOR_RAW")!="1":
        from harbor_packing import pack
        pack()
    bpy.ops.export_scene.gltf(filepath=str(OUT/'quay.glb'),export_format='GLB',export_vertex_color='ACTIVE',
        export_normals=True,export_texcoords=True,export_animations=False,export_cameras=False,export_lights=False,export_yup=True,export_extras=False)
    print("EXPORTED quay",T.objects,"objects",T.triangles,"tris",T.ncol,"collider nodes")
