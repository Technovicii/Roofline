"""ROOFLINE 6.4 • 铃市 / THE BELL MARKET
Build with: blender --background --factory-startup --python-exit-code 13 -P assets/v63/market/source/market_model.py
The hardscape reads the exact survey used for physics in game/openstory/market.gd.
Axes: east, north, height; in Godot +X, -Z, +Y. Units in metres.
Blender 4.3, Noto Sans CJK Bold; set ROOFLINE_FONT to override the default path.
"""
from pathlib import Path
import os, sys, json, math, re, random
from math import sin,cos,pi,tau,sqrt,atan2
from mathutils import Vector as V
import bpy
BASE = Path(__file__).resolve().parent
DIST = BASE.parent
ASSETS = DIST.parent.parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(ASSETS/'v62'/'urban'/'source'))
import plaza as P
import tideworks as T
from tideworks import new,finish,col,box,beam,pole,mesh,section,rx,ry,rz,lathe,cyl,ring,plaque,letters,span,flex,Q,X,Y,Z,loft
T.BASE=BASE
T.DIST=DIST
T.begin('ROOFLINE | 6.4 | MIRROR QUAYS')
sys.path.insert(0,str(BASE))
import quay_art as W
def snapshot():return set(bpy.data.objects)
def move_new(before,delta):
    bpy.context.view_layer.update()
    for ob in set(bpy.data.objects)-before:ob.location+=V(delta)
P.rand=R=T.rand
P.district='market'
P.palette=P.COLORS['witness']
T.orchre=('61825a','869f46','578362','8caa64','b0b956','e7b35e','43694b')
src=(ASSETS.parent/'game'/'openstory'/'market.gd').read_text()
def data(key):return json.loads(re.search(r'const '+key+r' := (\[.*?\n\])',src,re.S).group(1))
LOTS=data('LOTS')
SLOPES=data('SLOPES')
honey='mcd904f'; gold='mf4bd5a'; amber='!'; pearl='~'; jade='368b80'; teal='165953'; sea='g328077'
sand='efdbb4'; paper='fff3da'; silk='c9d9bd'; terra='c85338'; red='b43328'; peach='ea8363'
steel='m495560'; ink='1e3640'; charcoal='292934'; oak='weccd95'; cedar='wba8a60'; light='*'
skin={'teal':'c96c5b2','rose':'cf7af84','ochre':'cf1c077','cream':'cf7dfb7','copper':'cdaa069'}
paint={'teal':'2c796f','rose':'ab5135','ochre':'9c6138','cream':'317986','copper':'bb7231'}
def line(p,q,wide,depth,z,m):
    box(V(p)+Z*z,(wide,depth,.008),m,q)
def group(id,center=(0,0,0)):new(id,center)
def finishable(fn):
    def real(*a,**kw):
        fn(*a,**kw);finish()
    return real

def parasol(p,r=1.55,tone=terra,shaft=True):
    p=V(p)
    if shaft:
        pole(p,p+Z*(r*1.08),.053,honey,9)
    hub=p+Z*(r*1.08)
    n=12
    for j in range(n):
        points=[]
        for i in range(3):
            u=j+i*.5;d=V((cos(u*tau/n),sin(u*tau/n),0))
            points.extend([hub,hub+d*.59*r-Z*.12*r,hub+d*r-Z*(.245+.044*(i==1))*r,hub+d*1.02*r-Z*(.314+.091*(i==1))*r])
        for k in range(2):
            for z in [0,1,2]:
                a=k*4+z
                idx=(a,a+1,a+5,a+4) if z else (a,a+1,a+5)
                mesh(points,[idx,tuple(reversed(idx))],tone if j%2 or tone==red else paper)
        for a,b in [(hub,points[1]),(points[1],points[2])]:pole(a+Z*.009,b+Z*.009,.0145,honey,4)
        pole(points[2],points[6],.0145,paper,4)
    cyl(hub+Z*.045,.061,.16,honey,10)

def rosette(p,r):W.rosette(p,r)

def street(x1,x2,y1,y2,z,m):
    box(((x1+x2)*.5,(y1+y2)*.5,z-.05),(x2-x1,y2-y1,.1),m)
def plaza():
    # Each slab group is a continuous public space. No voids between hubs.
    group('Square_Arcade')
    box((0,0,-1.361),(136,136,2.7),'cc4b399')
    street(-68,68,-7,7,-.007,'cfceacb')
    street(-10,10,-68,68,-.003,'cefe5d1')
    for s in (-1,1):
        for x in [9.08,9.31]:
            box((s*x,0,.001),(.09,135.95,.01),honey if x<9.3 else teal)
        for y in [6.41,6.69]:
            for x in (-39,39):
                box((x,s*y,-.001),(58,.083,.008),honey if y>6.5 else teal)
        for y in range(-65,68,4):
            box((s*8.41,y,.003),(.27,.27,.011),terra,rz(pi*.25))
        for q in [Q,rz(pi*.5)]:
            box(q@X*(s*67.89)-Z*.019,(.22,135.5,.068),jade,q)
            for j in range(18):
                box(q@V((s*67.87,7.45*(j-8.5),.011)),(.13,1.83,.018),gold,q)
    for i in range(-32,33):
        box((0,i*2,-.004),(135.7,.026,.021),'897764')
        box((i*2,0,-.006),(.022,135.7,.021),'8d826e')
    rosette((0,-2,0),6.45)
    rosette((0,-46,0),4.6)
    finish()

def facade(p,q,w,h,kind,title,style):
    # Built-in shutters and merchant arcades stay within a few centimetres
    # of the real wall plane. No overhanging shelf above an actual grip.
    def pt(x,y,z):return p+q@V((x,y,z))
    def B(x,y,z,dx,dy,dz,m):box(pt(x,y,z),(dx,dy,dz),m,q)
    n=max(2,int(w/3.18));bay=(w-.6)/n
    top=h-.61
    B(0,0,.237,w-.05,.105,.47,ink)
    B(0,-.008,2.82,w-.08,.148,.16,paint[kind])
    for k in range(n):
        x=(k-(n-1)*.5)*bay
        B(x,.012,1.58,bay-.29,.117,2.26,'g254553' if k%3 else 'g427475')
        B(x,-.027,2.184,bay-.36,.095,.079,honey)
        B(x,-.073,1.58,.074,.089,2.3,oak)
        B(x-bay*.466,.021,1.51,.235,.249,2.92,skin[kind])
        if h>4.65:
            B(x,.024,(top+3.32)*.5,bay*.74,.14,top-3.32,'g416168' if (k+style)%2 else 'g395964')
            B(x,-.041,(top+3.32)*.5,.066,.137,top-3.32,cedar)
            B(x,-.059,3.32,bay*.81,.182,.117,honey)
            if (k+style)%4==0:B(x,-.064,top-.17,bay*.734,.074,.154,'ebad67')
    B(0,-.053,h-.193,w,.174,.085,paint[kind])
    if title:
        plaque(pt(0,-.12,3.24),title,min(w-.5,5.3),.849,paint[kind],pearl,atan2(q[1][0],q[0][0]))

names={
'BellApproach':('旧市 · 报时',0),'E_Ledger':('春 茗',0),'E_Mint':('钱庄',0),'E_Bath':('东池',0),
'W_Water':('水 行',1),'W_Garden':('药房',0),'W_Loom':('织院',0),'W_Bath':('西池',1),
'SW_Noodles':('米 行',1),'SW_Chili':('香料铺',1),'SW_Loft':('水行',1),'E_Nook':('小院',3),
'SE_Parasol':('织 衣',3),'SE_Silk':('织锦',3),'SE_Theatre':('小戏楼',1),'S_Kiosk':('南站  ·  换乘处',2),
'N_Station':('报时北巷',0),'N_Provisions':('粮仓',0),'W_Cistern':('集雨',1),'W_Roastery':('烘房',1)}
def building(row):
    tag,x1,x2,d1,d2,b,z,kind=row
    center=V(((x2+x1)*.5,(d2+d1)*.5,b));w=x2-x1;depth=d2-d1;h=z-b
    new(tag,center)
    # A small variation in baked pigments identifies row houses without
    # repainting geometric ledges that actually support the controller.
    box(center+Z*(h-.15)*.5,(w-.012,depth-.012,h-.15),skin[kind])
    roof=R.choice(['ce2c8a8','ce5ccb4','cf1d7b4','cefd3ae','ce7dac9'])
    box(center+Z*(h-.079),(w,depth,.158),roof)
    title,axis=names.get(tag,('',-1))
    for j,(width,other) in enumerate([(w,depth),(depth,w),(w,depth),(depth,w)]):
        q=rz(j*pi/2)
        wall=center-q@Y*(other*.5)
        facade(wall,q,width,h,kind,title if j==axis else "",j)
        box(wall+q@Y*.084+Z*(h-.035),(width-.05,.155,.078),honey,q)
        box(wall+q@Y*.208+Z*(h+.003),(width-.381,.058,.009),paint[kind],q)
        if width>5:
            for s in (-1,1):
                box(wall+q@V((s*(width*.5-.72),.104,h+.006)),(.67,.193,.015),sand,q)
    for j in range(1,int(depth/1.5)):
        d=center.y-depth*.5+1.5*j
        box((center.x,d,z+.002),(w-.73,.023,.005),'b39c81')
    for j in range(1,int(w/3.2)):
        box((center.x-w*.5+3.2*j,center.y,z+.003),(.019,depth-.56,.007),'ad9679')
    finish()

def fixture(row):
    tag,x1,x2,d1,d2,b,z,kind=row
    center=V(((x2+x1)*.5,(d2+d1)*.5,b));w=x2-x1;dep=d2-d1;h=z-b
    new(tag,center)
    if kind=='deck':
        box(center+Z*(h*.5),(w,dep,h),cedar)
        lng=max(w,dep);wid=min(w,dep);q=Q if w>dep else rz(pi*.5)
        for s in (-1,1):
            box(center+q@Y*(s*(wid*.5-.06))+Z*(h-.074),(lng,.118,.15),honey,q)
        for i in range(round(lng/.51)):
            box(center+q@X*((i+.5)*lng/round(lng/.51)-lng*.5)+Z*(h+.003),(.029,wid-.262,.011),ink,q)
    elif kind=='gate':
        box(center+Z*h*.5,(w,dep,h),teal)
        for s in [-1,1]:
            box(center+Y*(dep*.5+.013)*s+Z*.104,(w+.02,.035,.121),amber)
            if w>1:
                for j in range(17):
                    box(center+V((w*(j/17-.473),s*(dep*.5+.018),h*.58)),(.12,.067,h*.7),cedar)
    elif kind=='vault':
        box(center+Z*h*.5,(w,dep,h),ink,b=.026)
        box(center+Z*(h-.08),(w+.02,dep+.02,.16),honey)
        box(center+Z*.321,(w+.027,dep+.027,.061),pearl)
    else:
        box(center+Z*h*.5,(w,dep,h),cedar if kind=='stack' else 'c9ba793')
        box(center+Z*(h-.18),(w+.016,dep+.012,.203),ink)
        box(center+Z*(h-.036),(w+.026,dep+.021,.078),gold)
        box(center+Z*h,(w-.241,dep-.24,.018),oak if kind=="stack" else "cf4cf92")
        for k in range(1,int(dep/.51)):box(center+V((0,k*.51-dep*.5,h+.011)),(w-.34,.023,.008),honey)
        # Exposed edges show grab marks on all four approaches.
        for j,(width,l) in enumerate([(w,dep),(dep,w),(w,dep),(dep,w)]):
            q=rz(j*pi*.5);pos=center-q@Y*l*.5
            for s in [-1,1]:
                box(pos+q@V((s*(width*.5-.17),-.018,h*.5)),(.18,.055,h),honey,q)
            if h>=1.58:
                for i in (0,1):
                    for s in (-1,1):
                        box(pos+q@V((s*.196,-.041,h-.585-i*.297)),(.47,.068,.082),pearl,q@ry(s*.48))
    finish()

def ramp(row,idx):
    x1,d1,z1,x2,d2,z2,w=row
    a=V((x1,d1,z1));b=V((x2,d2,z2))
    q=rz(pi if d2<d1 else 0)@rx(atan2(z2-z1,abs(d2-d1)))
    p=(a+b)*.5;L=(a-b).length
    new('StreetRamp_%02d'%idx,p)
    box(p-q@Z*.125,(w,L,.25),'wfff0ce',q)
    edges=teal if x1<0 else terra
    for s in [-1,1]:
        box(p+q@V((s*(w*.5-.112),0,-.073)),(.223,L,.149),edges,q)
        box(p+q@V((s*(w*.5-.112),0,.009)),(.052,L-.027,.013),honey,q)
        for t in [.5,.772]:
            u=a.lerp(b,t)+q@X*(s*(w*.49-.146))
            box((u.x,u.y,(u.z-.247)*.5),(.206,.245,u.z-.247),steel)
            col('RampShoe',(u.x,u.y,(u.z-.247)*.5),(.206,.245,u.z-.247))
            box(u-Z*.571,(.233,.275,.107),honey)
    count=int(L/.387)
    for i in range(count):
        box(p+q@V((0,L*((i+.5)/count-.5),.004)),(w-.44,.025,.009),ink,q)
    finish()

def shop(row):
    tag,x1,x2,d1,d2,b,z,kind=row
    caption={'ShopWest':'花 婆 婆','ShopEast':'陈记 · 早饭','ShopUmbrella':'陶 家 伞 铺','ShopTea':'春茗'}[tag]
    tone={'ShopWest':jade,'ShopEast':terra,'ShopUmbrella':'b34946','ShopTea':'c99734'}[tag]
    s=1 if x1>0 else -1
    q=rz(-s*pi/2);p=V((x1 if s>0 else x2,(d1+d2)*.5,0))
    width=d2-d1;dep=x2-x1
    def loc(x,y,z):return p+q@V((x,y,z))
    def B(x,y,z,a,d,h,m):box(loc(x,y,z),(a,d,h),m,q)
    new(tag,p)
    recess=.571 if tag=='ShopEast' else .232
    B(0,(dep+recess)*.5,z*.5,width,dep-recess,z,oak)
    B(0,dep*.5,z-.09,width,dep,.18,tone)
    B(0,.486 if tag=='ShopEast' else .299,1.869,width-.39,.168,2.16,'g23393e')
    B(0,.142,.427,width-.317,.25,.854,cedar)
    B(0,.057,.834,width-.257,.173,.104,honey)
    for side in (-1,1):
        B(side*(width*.5-.11),.181,1.621,.21,.357,3.21,tone)
        B(side*(width*.5-.15),dep*.51,1.46,.39,dep-.227,2.47,'g32575e')
        T.lantern(*loc(side*(width*.5-.417),-.298,2.376))
    P.awning(loc(0,.02,3.007),q,width+.113,1.58,tone,paper)
    plaque(loc(0,-.229,3.507),caption,width-.7,.679,ink,pearl,-s*pi/2)
    plaque(loc(width*.5+.051 if s>0 else -width*.5-.051,dep*.5,3.01),caption,dep-.312,.648,tone,pearl)
    if tag=='ShopEast':
        import market_breakfast
        market_breakfast.serving(p,q)
        return
    for j in range(5):
        dx=(j-2)*.958
        B(dx,.191,1.98,.063,.058,1.9,honey)
        B(dx,.135,1.43,.936,.091,.043,oak)
        B(dx,.135,2.03,.936,.091,.054,oak)
        if tag=='ShopWest':
            P.planter(loc(dx,.088,.865),.258,jade,5,False)
        elif tag=='ShopUmbrella':
            cyl(loc(dx,.081,1.121),.203,.479,peach if j%2 else jade,9)
            for i in (-1,0,1):
                pole(loc(dx,.081,1.3),loc(dx+.134*i,.08,1.881),.021,honey,5)
                lathe(loc(dx+.128*i,.08,1.721),[(-.358,.022),(.204,.065),(.236,.087)],(red,peach,paper)[i+1],7)
        else:
            for i in [0,.59,1.186]:
                cyl(loc(dx,.077,1.113+i),.157,.427,(tone,jade)[j%2],9)
                cyl(loc(dx,.077,1.319+i),.169,.073,honey,9)
    finish()

def belfry():
    # Four-sided pier, its clapper visible through the loggia. A working
    # station's lamp is only switched on by the dispatch outcome.
    p=V((0,44,8.02)); new('Belfry_Carillon',p)
    def B(x,y,h,a,b,c,m):box(p+V((x,y,h)),(a,b,c),m)
    B(0,0,5.77,6.827,5.82,11.54,'cefc79c')
    for side in (-1,1):
        for flank in (-1,1):
            B(side*3.16,flank*2.71,6.184,.66,.61,12.368,'cbe7759')
            B(side*3.16,flank*2.71,12.82,.373,.42,3.08,honey)
            B(side*3.16,flank*2.71,14.041,.536,.619,.47,teal)
            B(side*3.16,flank*2.71,9.63,.91,.816,.581,honey)
    for h,w,t,m in [(.201,7.06,.402,teal),(1,6.958,.139,honey),(3.71,7,.142,honey),(6.08,7.371,.295,teal),(6.377,7.483,.161,honey),(11.566,7.596,.4,teal),(11.87,7.849,.17,gold),(14.317,7.81,.375,honey)]:
        B(0,0,h,w,w-.981,t,m)
    for j in range(4):
        q=rz(j*pi*.5); half=3.021 if j%2==0 else 3.511
        P.clockface(p-q@Y*half+Z*8.904,2.02,j*pi*.5)
        for k in (-1,0,1):
            kx=k*1.38
            loc=p+q@V((kx,-half+.04,3.22))
            box(loc,(.899,.257,3.915),sea,q)
            # Front of glass is 128.5 mm off the sash centre. Seat the
            # existing 105 mm half-depth bars 17.5 mm proud of the pane.
            for i in range(7):
                box(loc-q@Y*.041+Z*(i-3)*.528,(.947,.21,.038),honey,q)
        plaque(p+q@V((0,-half-.164,2.6)),'金钟塔 · 传讯',4.328,.81,teal,pearl,j*pi*.5)
    lathe(p,[(12.18,.95),(12.321,.919),(12.65,.641),(13.51,.53),(13.732,.141)],gold,18)
    cyl(p+Z*12.17,.244,.572,terra)
    pole(p+Z*13.735,p+Z*14.43,.092,honey)
    P.gable(p+Z*14.416,9.543,8.932,2.35,teal,honey)
    cyl(p+Z*17.072,.139,2.6,gold)
    span(p+V((-4.73,0,16.66)),p+Z*18.14,.44,.039,honey)
    span(p+V((4.73,0,16.66)),p+Z*18.14,.44,.039,honey)
    for j in range(4):
        q=rz(j*pi*.5)
        a=p+q@V((2.4,-2,11.88));b=p+q@V((-2.4,-2,11.88))
        beam(a,b,.054,pearl)
    finish()
    new('Lit_0_Broadcast',p)
    for i in range(3):
        ring(p+Z*(17.834+i*.366),1.65-i*.461,.11,.099,amber,32)
    cyl(p+Z*18.641,.292,.51,pearl)
    for j in range(4):
        q=rz(j*pi*.5)
        box(p+q@V((0,-(3.83 if j%2==0 else 4.35),11.5)),(5.62 if j%2==0 else 4.88,.042,.113),amber,q)
        for s in (-1,1):
            pole(p+q@V((2.17*s,-2.548,12.05)),p+q@V((2.17*s,-2.548,14.116)),.097,amber)
    finish()

def pergola_arc(p,width,dep,h,tone):
    p=V(p)
    for i in range(13):
        y=dep*(i/12-.5)
        for s in (-1,1):
            a=p+V((s*width/2,y,.0));b=a+Z*h
            if i in (0,12):
                pole(a,b,.086,teal,8)
                col('PorchPost',a+Z*h*.5,(.165,.165,h))
            elif i%2==0:pole(a+Z*(h-.3),b,.055,honey,7)
        pts=[p+V((-.5*width*cos(pi*k/16),y,h+.267*width*sin(pi*k/16))) for k in range(17)]
        if i%2==0:flex(pts,.055,honey,5)
        if i<12:
            for k in range(16):
                points=[pts[k],pts[k+1],pts[k+1]+Y*dep/12,pts[k]+Y*dep/12]
                mesh(points,[(0,1,2,3),(3,2,1,0)],tone if k%3 else 'g77afad')
    for s in (-1,1):
        beam(p+V((s*width*.5,-dep*.5,h)),p+V((s*width*.5,dep*.5,h)),.18,teal)

def vignettes():
    before=snapshot()
    new('Ledger_Desk',(42,22,6.2))
    p=V((45.9,25.91,6.2))
    box(p+Z*.546,(4.5,1.21,1.09),cedar)
    col('LedgerShelf',p+Z*.546,(4.5,1.21,1.09))
    for j in range(15):
        q=p+X*(.259*j-1.853)
        h=R.uniform(.45,.7)
        box(q+Z*(1.12+.5*h),(.247,.771,h),R.choice([terra,teal,jade,ink,cedar]),ry(R.uniform(-.059,.059)))
        box(q+Z*(1.183+.3*h)-Y*.39,(.153,.011,.091),paper)
    for s in [-1,1]:
        pole(p+X*s*2.1+Z*1.05,p+X*s*2.1+Z*3.32,.064,honey)
        col('LedgerPost',p+X*s*2.1+Z*2.138,(.124,.124,2.246))
        T.lantern(*(p+X*s*1.528+Z*2.481))
    plaque(p+Z*3.618,'账房  ·  名册',4.876,.768,terra,pearl)
    plaque(p+Z*3.618+Y*.164,'茶楼账房',4.876,.768,terra,pearl,pi)
    finish()
    move_new(before,(38,64,8.3))
    before=snapshot()
    new('WestConservatory',(-40,21,6.4))
    pergola_arc((-40,21,6.4),10.572,11,3.21,'g41847a')
    for s in [-1,1]:
        shade='658d5e' if s>0 else '89a952'
        a=V((-40+3.55*s,21,6.4))
        for sf in [-1,1]:
            b=a+Y*sf*3.34
            box(b+Z*.367,(1.067,3.4,.733),teal)
            col('Bed',b+Z*.367,(1.067,3.4,.733))
            box(b+Z*.669,(1.15,3.436,.104),honey)
            box(b+Z*.736,(.932,3.18,.061),'664039')
            for j in range(6):
                q=b+Y*(j-2.5)*.49
                for k in range(4):
                    t=rz(k*2.376-j*.68)
                    box(q+Z*.852+t@X*.191,(.536,.175,.029),shade,t@ry(-.621))
        pole(a+Y*5.52+Z*2.94,a-Y*5.52+Z*2.94,.065,honey)
        for i in range(6):
            cyl(a+Y*(i-2.5)*1.71+Z*2.872,.115,.146,ink,8)
    for s in [-1,1]:
        plaque((-40,21+s*5.46,9.443),'西 温 室',4.44,.721,teal,pearl,pi if s>0 else 0)
    finish()
    new('Lit_1_GardenAwake',(-40,21,6.4))
    for s in [-1,1]:
        a=V((-40+3.55*s,21,6.4))
        for i in range(6):
            u=a+Y*(i-2.5)*1.71+Z*2.78
            cyl(u,.083,.057,light,8)
            for k in range(5):
                q=u+V((R.uniform(-.293,.293),R.uniform(-.376,.376),R.uniform(-1.63,-.18)))
                cyl(q,.017,R.uniform(.062,.194),light,4)
        for sf in [-1,1]:
            for j in range(6):
                b=a+Y*sf*3.34+Y*(j-2.5)*.49+Z*.861
                top=b+Z*R.uniform(.32,1.12)+X*R.uniform(-.31,.31)
                pole(b,top,.019,teal,6)
                lathe(top,[(-.059,.052),(.06,.164),(.116,.104)],R.choice([paper,terra,'efa3ad','f6bc41']),8)
                cyl(top+Z*.101,.061,.09,amber,7)
    finish()
    move_new(before,(-108,53,5.35))
    before=snapshot()
    new('TheWaterTower',(-40,-20,7.35))
    p=V((-42.94,-22.43,7.35))
    for s in [-1,1]:
        for t in [-1,1]:
            a=p+X*s*.977+Y*t*.977
            pole(a,a+Z*2.37,.101,teal)
            col('TankLeg',a+Z*1.182,(.239,.239,2.364))
            beam(a+Z*.15,a+X*(-s*1.942)+Z*2.205,.065,honey)
    col('Tank',p+Z*4.13,(3.175,3.175,3.72))
    lathe(p,[(2.19,1.6),(2.32,1.89),(5.79,1.89),(6.834,.21)],teal,16)
    for h in (2.31,2.554,4.517,5.691):ring(p+Z*h,1.948,.125,.147,honey,16)
    for i in range(16):
        q=rz(tau*i/16)
        pole(p+q@X*1.851+Z*2.53,p+q@X*1.851+Z*5.77,.041,gold,6)
    plaque(p+Y*1.862+Z*3.765,'铃市水塔',2.601,.846,ink,pearl,pi)
    p+=V((5.117,.493,.0))
    flex([p+V((-5.117,0,2.21)),p+V((-5.117,0,.42)),p+Z*.42,p+Z*1.38],.138,honey,9)
    ring(p+Z*1.38,.423,.083,.084,terra,16)
    for j in range(3):
        q=rz(j*pi/3)
        beam(p+Z*1.38-q@X*.406,p+Z*1.38+q@X*.406,.061,terra)
    finish()
    move_new(before,(-53,-19,7.6))
    before=snapshot()
    new('ParasolCourt',(42,-22,8.4))
    for x in [39.,45.]:
        for d in [-24.,-19.]:
            p=V((x,d,8.4))
            pole(p,p+Z*3.22,.078,honey)
            col('Clothesline',p+Z*1.51,(.161,.161,3.02))
            cyl(p+Z*3.214,.116,.093,amber,8)
        span((x,-24,11.54),(x,-19,11.54),.226,.026,ink)
    for d in [-24.,-19.]:
        pole((39,d,11.51),(45,d,11.51),.031,honey)
        for i in [-2.,0,2.]:
            parasol((42+i,d,11.16),.917,(terra,jade,'ebad54')[int(i*.5+1)],False)
    finish()
    move_new(before,(54,-59,6.25))
    before=snapshot()
    new('DryingHook',(-19,-35,5.8))
    a=V((-20.46,-36.27,5.8))
    pole(a,a+Z*4.65,.086,honey)
    col('RedShaft',a+Z*2.325,(.174,.174,4.65))
    for i in range(3):cyl(a+Z*(.23+.12*i),.223,.1,teal,8)
    ring(a+Z*3.111,.26,.063,.064,honey,12,rx(pi*.5))
    finish()
    new('Lit_2_RedParasol',a)
    parasol(a+Z*2.276,2.28,red,False)
    # Black fabric on both sides, like the repair mentioned by the resident.
    h=a+Z*(2.276+1.08*2.28)
    for side in [-1,1]:
        outline=[(.0,.148),(.15,.035),(.441,.286),(.842,.344),(.438,.007),(.136,-.255),(.271,-.536),(.0,-.329)]
        for off in (.045,-.049):
            v=[]
            for x,n in outline:
                u=x*side;v0=n+1.041;rr=math.hypot(u,v0)
                v.append(h+V((u,v0,-.208*rr-.1*max(0,rr-1.267)+off)))
            faces=[(0,7,5,1),(5,7,6),(1,5,4,2),(2,4,3)]
            mesh(v,faces+[f[::-1] for f in faces],ink)
            for i in [1,2,3,4]:
                p0=v[i].lerp(v[i+1],.431)
                pole(p0,v[i].lerp(v[i+1],.757),.008,paper,4)
    for s in [-1,1]:P.upholstered(a+X*2.08*s+Z*4.101,Q,terra)
    finish()

    move_new(before,(-43,-110,4.95))

def ribbon(a,b,drop,count,style=0):
    a,b=V(a),V(b)
    line=span(a,b,drop,.023,ink,count+1)
    for i,p in enumerate(line[1:-1]):
        if i%5==style:T.lantern(p.x,p.y,p.z-.38)
        else:
            w=.33;d=V((b.x-a.x,b.y-a.y,0)).normalized()
            pts=[p-d*w,p+d*w,p+V((.09,.06,-.87))]
            mesh(pts,[(0,2,1),(0,1,2)],(terra,paper,jade,'e6ab50',peach)[(i+style)%5])
def street_life():
    group("MeetingPlace")
    p=V((-4.58,-.71,0))
    for s in (-1,1):
        a=p+X*s*1.28
        pole(a,a+Z*2.95,.07,honey)
        cyl(a+Z*.147,.204,.294,teal,9)
    col("PublicBoard",p+Z*1.33,(2.79,.185,2.66))
    box(p+Z*1.598,(2.78,.173,1.644),teal)
    plaque(p+Z*2.713,'铃 市 · 报 平 安',3.132,.642,terra,pearl)
    for i in range(5):
        for j in range(2):
            a=p+V(((i-2)*.477,-.098,(j-.5)*.611+1.586))
            q=ry(R.uniform(-.19,.19))
            box(a,(.366,.022,.541),sand if j else paper,q)
            for k in range(4):
                box(a+q@V((-.038,-.016,.111-k*.074)),(R.uniform(.116,.247),.008,.017),ink,q)
            cyl(a+q@V((0,-.024,.224)),.027,.018,red,8,rx(pi/2))
    for s in [-1,1]:
        a=V((s*6.86,4.88,0))
        P.upstand(a,6.44,pearl)
        P.upstand((s*6.86,-10.71,0),5.47,pearl)
    ribbon((-6.86,4.88,6.31),(6.86,4.88,6.31),.83,13)
    ribbon((-6.86,-10.71,5.34),(6.86,-10.71,5.34),.59,12,2)
    for s in [-1,1]:
        ribbon((s*6.86,4.88,6.31),(s*6.86,-10.71,5.34),.63,11,1)
    for x,d,colr in [(6.2,-5.7,jade),(-5.139,-6.37,terra)]:
        p=V((x,d,0))
        parasol(p,1.999,colr)
        col('SeatBase',p+Z*.387,(1.32,1.32,.774))
        col('Canopy',p+Z*1.786,(2.878,2.878,.61))
        cyl(p+Z*.359,.251,.716,honey,9)
        cyl(p+Z*.732,.781,.113,oak,16)
        for side in (-1,1):
            b=p+X*side*1.129
            cyl(b+Z*.255,.264,.51,teal,9)
            col('Chair',b+Z*.255,(.523,.523,.51))
        import market_trade as trade
        trade.tea(p,1. if x>0 else -1.,colr)
    for i,p0 in enumerate([(-30,-1),(-30,8.5),(30,-5),(30,5),(9.1,-23.4),(-9.5,23.4),(-9.2,-40.1),(9,-40.1),(-3,57.9),(8.6,59.4)]):
        # Do not plant within the rear terminal's measured footprint.
        if i<8:P.treebox(V((*p0,0)),.975+(i%3)*.147,i)
    for x,y in [(7.56,-1.93),(-7.95,-7.21),(11,12),(-10.7,10.4),(8.1,-33.4),(-7.71,-34.31),(10.77,-46.5),(-10.77,-46.5)]:
        P.planter((x,y,0),.58,jade,7)
    finish()
    group('OldTramGate',(0,-51,0))
    for x in [-5,5]:
        a=V((x,-51,0))
        box(a+Z*1.79,(.29,.273,3.58),teal)
        col('BoardingPost',a+Z*1.79,(.29,.273,3.58))
        T.lantern(x*.82,-51,2.68)
    box((0,-51,3.584),(10.78,1.538,.213),honey)
    col('StationRoof',(0,-51,3.584),(10.78,1.538,.213))
    plaque((0,-50.678,3.47),'铃 市 南 站   /   雁 回',5.812,.871,teal,pearl,pi)
    for x in [-4.2,-3.1,3.1,4.2]:
        box((x,-46,.008),(.066,9,.014),honey)
    finish()
    group('OuterStreets')
    # Overhead wiring is well above the jump envelope on every occupied roof.
    for x,y,dx,dy in [(-29.,12.,31.,12.),(-30.,-11.8,-30.,32.4),(32.5,33.,32.5,-45.),(-11.,-44.,-11.,43.),(11.3,-44.,11.3,45.)]:
        a=V((x,y,0));b=V((dx,dy,0))
        for p in [a,b]:
            P.upstand(p,12.168,amber)
            for j in [-1,1]:
                box(p+Z*(11.491+j*.351),(1.18,.076,.084),honey)
        span(a+Z*12.02,b+Z*12.02,1.824,.037,ink,20)
        ribbon(a+Z*11.525,b+Z*11.525,1.638,26,3)
    for x,y in [(-55.,-38.),(-6.,-20.),(6.,-20.),(28.,-55.),(-20.,-63.),(57.,-8.),(13.,57.),(-12.,54.),(-50.,40.)]:
        if x==-20.:continue
        P.upstand((x,y,0),4.84,amber)
    finish()

def eaves():
    # Distinct roof accents. Always leave the middle of a roof free to
    # cross without running through visual-only geometry.
    new('RoofGardenPlanters')
    positions=[(-16.75,24.9,5.9),(-25.7,25.31,5.9),(16.8,28.65,5.9),(29.01,16.96,5.9),
               (-25.33,-20.78,5.4),(-16.12,-21.84,5.4),(-22.9,-29.85,5.8),(17.74,-16.65,5.95),
               (26.76,-29.1,5.95),(45.84,4.82,5.9),(-46.84,1.46,6.),(-35.612,8.7,6.)]
    for k,pt in enumerate(positions):P.planter(pt,.673,jade if k%2 else terra,6)
    finish()
    # Wide gables and a few elevated rooms produce a readable silhouette.
    # Each higher block is solid and sited against a corner of its host.
    for k,(x,d,z,angle) in enumerate([(-56.,43.,6.7,0.),(20.5,45.,6.6,pi),(58.,-36.,6.3,pi*.5),(-57.,-17.,5.2,-pi*.5),(44.,-40.,6.4,pi),(16.,-53.,0,0),(-23.,58.,6.44,pi)]):
        if k in [4,5,6]:continue
        p=V((x,d,z))
        q=rz(angle)
        new('BeaconHouse_%d'%k,p)
        sz=V((5.3,4.8,6.6))
        box(p+Z*3.3,sz,'ff5cb98',q)
        P.hit('Beacon',p+Z*3.3,sz,q)
        for h in [.24,3.14,6.5]:
            box(p+Z*h,(5.563,5,.225),teal,q)
        P.gable(p+Z*6.65,6.04,5.721,2.142,teal,honey,angle)
        pole(p+Z*8.784,p+Z*11.79,.053,honey)
        cyl(p+Z*11.79,.118,.316,amber)
        finish()
    for j,(x,d,h,top,r,tone) in enumerate([(-36,38,6.8,14,2.1,terra),(56,14,4.95,12.8,2.73,jade),(26,-41,6.1,11,1.63,'db9a44')]):
        P.windvane(x,d,h,top,r,'Bell_%s'%j,tone)
        col('Vane',V((x,d,(h+top)*.5)),(.25,.25,top-h))
        bpy.data.objects['Breathe_Spinner_Bell_%s'%j].name='Rotor_Bell_%s'%j

def caution():
    # Amber ferrules bracket load-bearing interruptions. They are flush
    # with the surface and do not prescribe an approach direction.
    group('RoofSafety_BrassCaps')
    def ledge(x,d,z,w,yaw,tone):
        p=V((x,d,z));q=rz(yaw)
        for s in [-1,1]:
            box(p+q@V((s*(w*.5-.085),.114,.011)),(.124,1.164,.017),tone,q)
            box(p+q@V((s*(w*.5-.085),.638,.012)),(.41,.178,.017),ink,q)
        box(p+q@V((0,.174,.011)),(w,.267,.018),ink,q)
        n=round(w/.38)
        for j in range(n):
            box(p+q@V(((j-(n-1)*.5)*w/n,.177,.022)),(.181,.193,.009),tone,q@rz(.42))
        box(p+q@V((0,-.006,-.109)),(w,.05,.149),tone,q)
    for args in [
        (0,26,5.8,4.843,pi,'eee099'),(0,29.5,6.,5.056,0,'eee099'),
        (30.7,22,5.9,4.481,pi/2,'eee099'),(35,22,6.2,4.487,-pi/2,'eee099'),
        (42,10.8,5.9,3.34,pi,'eee099'),(42,15,6.2,3.34,0,'eee099'),
        (-28,21,5.9,4.7,-pi/2,'97e3c7'),(-32,21,6.4,4.7,pi/2,'97e3c7'),
        (-40,11,6,4.44,pi,'97e3c7'),(-40,15,6.4,4.44,0,'97e3c7'),
        (29,-22,5.95,4.395,pi/2,'ffd4bc'),(34,-22,6.5,4.395,-pi/2,'ffd4bc'),
        (42,-34,6.4,4.395,pi,'ffd4bc'),(42,-30,6.5,4.395,0,'ffd4bc'),
        (-19,-23.8,5.4,4.398,0,'ffd4bc'),(-19,-28,5.8,4.398,pi,'ffd4bc'),
        (-20.5,27,5.9,4.066,pi,paper),(-20.5,31.4,6,4.066,0,paper),
        (-26.89,45,6,3.64,pi,paper),(-26.89,50,6.44,3.64,0,paper),
        (-2.3,-20,5.32,3.592,pi/2,honey),(2.3,-20,5.75,3.592,-pi/2,honey)]:
        ledge(*args)
    finish()

def landmarks():
    new('GrainLoft',(-20,55,12.14))
    # A sky-drying terrace. A runner approaching the low western end can
    # climb each slat separately; the southeast corner frames the belfry.
    for y in (53.24,60.76):
        for x in [-21.67,-16.41]:
            a=V((x,y,12.14))
            if y>60:
                pole(a,a+Z*2.86,.07,honey)
                col('SunPost',a+Z*1.43,(.156,.156,2.86))
            else:
                box(a+Z*.14,(.14,.14,.287),gold)
    ribbon((-21.67,60.76,14.94),(-16.41,60.76,14.94),.146,7,1)
    plaque((-19.04,60.76,13.37),'晒 台  |  铃 市 北',4.73,.877,teal,pearl)
    col('SunSign',(-19.04,60.76,13.37),(4.73,.165,.877))
    p=V((-20.5,55.5,12.14))
    rosette(p,1.362)
    p=V((-17.21,54.11,12.14))
    col('Telescope',p+Z*.857,(.49,.51,1.716))
    cyl(p+Z*.157,.289,.304,honey,12)
    pole(p+Z*.219,p+Z*1.426,.11,teal,10)
    q=rz(.36)@rx(pi*.5+.217)
    for off,r,h,c in [(-.4,.088,.321,honey),(-.176,.126,.204,ink),(.097,.147,.42,teal),(.343,.164,.053,honey),(.472,.164,.213,ink),(.604,.137,.055,sea)]:
        cyl(p+Z*1.477+q@Z*off,r,h,c,12,q)
    finish()
    before=snapshot()

    # A tiny nod to the letter: a white swallow-shaped patch on the
    # exact red parasol that appears on the rooftop at the end of the job.
    new('Lit_2_Mending',(-20.46,-36.27,5.8))
    a=V((-20.46,-36.27,5.8))+Z*(2.276+2.28*1.08)
    section_pts=[(-.56,-.26),(-.22,.064),(-.08,.086),(0.,.326),(.079,.116),(.343,.076),(.568,-.294),(.14,-.146),(.19,-.392),(0,-.24),(-.193,-.392),(-.137,-.12)]
    for k in range(3):
        q=rz(k*tau/3)
        p=a+q@Y*1.63-Z*.246
        pts=[p]+[p+q@V((x,y,-.3*y)) for x,y in section_pts]
        for i in range(12):
            tri=(0,i+1,(i+1)%12+1)
            mesh(pts,[tri,tuple(reversed(tri))],paper)
    finish()

    move_new(before,(-43,-110,4.95))

def overpass():
    # People on the street pass beneath this arcade. A runner can stay up,
    # vault the shutter and clear the open span to the noodle shop.
    new('FabricHall')
    for s in (-1,1):
        h=5.35 if s==1 else 4.92
        for t in (-1,1):
            a=V((s*3.17,-20+t*1.704,0))
            box(a+Z*h*.5,(.31,.31,h),teal)
            col('Pier',a+Z*h*.5,(.31,.31,h))
            for i in (.122,.78,.928):
                box(a+Z*(h*i),(.366,.366,.112),honey)
            beam(a+Z*(h-1.31),a+X*s*3.448+Z*(h-.072),.214,teal)
            beam(a+Z*(h-1.31),a-Y*t*1.58+Z*(h-.072),.214,teal)
        for t in range(5):
            a=V((s*(4.1+t*1.78),-17.987,h-.068))
            T.lantern(*(a-Z*.451))
        plaque((s*8.136,-17.931,h-.39),'伞  行' if s>0 else '食  巷',3.334,.812,terra if s>0 else teal,pearl,pi)
    ribbon((-3.17,-18.295,4.63),(3.17,-18.295,4.997),.326,6,2)
    finish()

def inhabited():
    # Gutters and blind shades change silhouette and colour from block to
    # block without dangling into any of the safe jump approaches.
    new('UpperWindowShade')
    for idx,row in enumerate(LOTS):
        name,x1,x2,d1,d2,b,z,kind=row
        if kind not in skin or z<4.:continue
        p=V(((x1+x2)*.5,(d1+d2)*.5,z))
        for j,(width,l) in enumerate([(x2-x1,d2-d1),(d2-d1,x2-x1),(x2-x1,d2-d1),(d2-d1,x2-x1)]):
            q=rz(pi*.5*j);face=p-q@Y*(l*.5+.113)
            if (idx+j)%4==0 or width<6.4:continue
            if (idx+3*j)%3==0:
                for s in (-1,1):
                    u=face+q@X*(width*.5-.268)*s
                    pole(u-Z*(z-.154),u-Z*.438,.066,honey,6)
                    for k in (1.12,3.084):cyl(u-Z*k,.09,.116,teal,6)
            elif (idx+2*j)%3==1:
                # Hanging bamboo shades, not walkable sills.
                u=face+q@X*(width*.256)
                tint=R.choice([terra,'bf814e','d9764d',teal])
                for i in range(3):
                    box(u+q@V((.39*(i-1),0,-1.356)),(.381,.029,1.358 if i!=1 else 1.503),tint if i!=1 else paper,q)
                box(u-Z*.663,(1.422,.112,.078),honey,q)
            else:
                u=face+q@X*(width*.264)
                for k in range(4):box(u-Z*(.726+k*.311),(1.588,.12,.125),teal,q@rx(.533))
    finish()
    new("LoftWorks")
    # A second family of pitched maintenance roofs amid the open flat roofs.
    for j,(x,d,z,yaw) in enumerate([(-39,40.147,6.8,0.),(28.293,44.655,6.6,pi),(17.353,-55.861,5.84,pi),(-34.33,-42.677,5.6,pi*.5),(-58.52,56.2,5.88,0.),(58.31,55.66,7.71,pi*.5)]):
        p=V((x,d,z));q=rz(yaw)
        box(p+Z*1.71,(4.7,4.24,3.42),skin['cream'],q)
        P.hit('Loft',p+Z*1.71,(4.7,4.24,3.42),q)
        box(p+Z*3.323,(4.97,4.438,.18),honey,q)
        for k in [-1,1]:
            box(p+q@V((k*1.,-2.146,1.873)),(1.411,.061,1.852),sea,q)
            for t in (-1,1):
                box(p+q@V((k*1.,-2.18,1.873+t*.416)),(1.417,.038,.057),oak,q)
        P.gable(p+Z*3.52,5.326,4.865,1.419,teal if j%2 else terra,honey,yaw)
    finish()

def shoreline():
    new('Outwash')
    # Dry paving under the feet; a brackish quay rim rather than an
    # abrupt floating slab. The entire street remains a continuous collider.
    for j in range(4):
        q=rz(j*pi*.5)
        for i in range(18):
            x=(i-8.5)*7.401;a=q@V((x,67.641,.005))
            box(a+q@Y*.225-Z*1.327,(7.083,.422,2.643),skin['copper'],q)
            box(a+q@Y*.372-Z*2.779,(7.33,.653,1.851),ink,q)
            box(a-Z*.122,(7.163,.536,.295),honey,q)
            if i%2==j%2:
                p=a+q@V((3.615,-.236,.0))
                cyl(p+Z*.31,.189,.62,teal,9)
                cyl(p+Z*.633,.291,.127,gold,9)
                col('PierBollard',p+Z*.348,(.447,.446,.696))
    finish()

def create():
    section('01  /  Surveyed market, high street, overpasses and roofs')
    plaza()
    for row in LOTS:
        kind=row[-1]
        if kind in skin:building(row)
        elif kind=='stall':shop(row)
        elif kind not in ('ground','clock'):fixture(row)
    for idx,row in enumerate(SLOPES):ramp(row,idx)
    section('02  /  Bell, greenhouse, cistern and notice board')
    before=snapshot()
    belfry()
    move_new(before,(80,123,9.38))
    vignettes()
    street_life()
    section('03  /  Setbacks and brass windsocks')
    eaves()
    caution()
    landmarks()
    overpass()
    inhabited()
    W.build(sys.modules[__name__])
    import market_trade
    market_trade.build(sys.modules[__name__])
    import market_hills
    market_hills.build(sys.modules[__name__])
    import market_crossing
    market_crossing.build(sys.modules[__name__])
    import market_brine
    market_brine.build()
    import market_tide
    market_tide.build()
    import market_passages
    market_passages.build(sys.modules[__name__])
    import market_dock
    market_dock.build(sys.modules[__name__])
    import market_salthall
    market_salthall.build()
    import market_porcelain
    market_porcelain.build()
    import market_firing
    market_firing.build()
    W.export('market')

if __name__=='__main__':create()
