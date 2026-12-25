"""ROOFLINE / WINDCARVED 6.3: Pump House & Old Ferry Wharf.
Build with Blender 4.3.2: blender -b -t 2 --factory-startup -P harbor.py
All positions use east, north, height. A surveyed box is a Blender empty
whose transform exports to Godot (+X,-Z,+Y) at metre scale. There are no
route IDs or waypoint markers. Power meshes change with local jobs.
"""
import sys, math, random, os
from pathlib import Path
from math import pi, tau, sin, cos, atan2
import bpy
from mathutils import Vector as V, Matrix
BASE=Path(__file__).resolve().parent
OUT=BASE.parent
ASSETS=OUT.parent.parent
sys.dont_write_bytecode=True
sys.path.insert(0,str(ASSETS/'v62/urban/source'))
import plaza as P
import tideworks as T
from tideworks import Q,X,Y,Z,box,new,finish,section,cyl,lathe,ring,rx,ry,rz,span,beam,mesh,pole,col,loft,letters,plaque
from plaza import hit,upstand
T.BASE=BASE
T.DIST=OUT
T.begin('ROOFLINE 6.3 | Harbour / signal 03')
P.district='harbor'
P.rand=R=T.rand
P.palette=P.COLORS['rescue']
PAPER='f0ede0';BLUE='28536c';DARK='172e3b';COLD='4382a7';FOG='99b6bd';RUST='b04631';TURQ='39857f';ORANGE='ea8737';BANANA='ffc74c';ENAMEL='f6d980'
AZ='g4697ad';BLACK='m32454c';IRON='m607681';TIN='mbbcad2';CU='mc7824b';DRY='wffddb7';DECK='wc49e7a';ICE='*';GOLD='!';BULB='~';RED='+';GLASS='g244556';SEA='g235471'
TILE='cfff9e9'; ROAD='cbdcad0';BAY='cb7cfd7';ASPH='ab9ced7'
wet='a889fad'; PAVE='cddded6'
# Construct one combined surface per material and whole building; railings
# and other fixed details are baked, not one Node3D per bolt.
def fit(tag,p,s,m,q=Q,b=.0):
    box(p,s,m,q,b=b);hit(tag,p,s,q)
def region(x,d,top,w,l,h=2.65,paint=TILE):
    fit('Land',(x,d,top-h/2),(w,l,h),paint)
    box((x,d,top-1.57),(w+.008,l+.008,1.86),BLACK)
def stone(x0,x1,d0,d1,m=ROAD):
    x=(x0+x1)/2;d=(d0+d1)/2;w=x1-x0;l=d1-d0
    new('Quay_%02d'%T.objects,(x,d,0))
    region(x,d,0,w,l,2.86,m)
    for i in range(1,round(w/4.)):
        box((x0+i*w/round(w/4.),d,.003),(.024,l-.03,.005),'697b80')
    for i in range(1,round(l/4.)):
        box((x,d0+i*l/round(l/4.),.003),(w-.03,.024,.005),'697b80')
    finish()
def curb(a,b,clr=ENAMEL,pile=True):
    a=V((*a,.0));b=V((*b,.0));v=(b-a).normalized();u=v.cross(Z)
    L=(b-a).length;c=(a+b)*.5;rot=rz(atan2(v.y,v.x))
    box(c-Z*.094+u*.137,(L,.30,.192),DARK,rot)
    box(c+Z*.012+u*.37,(L-.05,.12,.012),clr,rot)
    n=max(1,round(L/4))
    for k in range(n):
        p=a.lerp(b,(k+.5)/n)
        box(p+u*.125+Z*.013,(.93,.17,.011),PAPER,rot)
        if pile:
            box(p-u*.06-Z*1.26,(.34,.26,2.43),IRON,rot)
            box(p-u*.065-Z*.57,(.367,.288,.122),BANANA,rot)
        if k%3==1:
            box(p-u*.145-Z*.33,(1.31,.04,.066),BULB,rot)
            for i in [-1,1]:box(p+v*i*.548+u*.596+Z*.016,(.083,.24,.012),PAPER,rot)
def ramp(a,b,w,m=ASPH):
    a=V(a);b=V(b)
    v=(b-a).normalized();u=v.cross(Z).normalized();n=u.cross(v).normalized()
    q=Matrix((u,v,n)).transposed();L=(b-a).length
    p=(a+b)*.5
    fit('Incline',p-n*.125,(w,L,.25),m,q)
    for sign in [-1,1]:
        side=u*sign*(w*.5-.094)
        box(p+side+n*.009,(.151,L,.022),ORANGE,q)
        box(p+side-n*.182,(.20,L,.23),BLACK,q)
        for k in [.25,.65]:
            t=a.lerp(b,k)+side
            if t.z>.5:box(t-Z*(t.z*.5+.15),(.158,.158,t.z+.3),IRON)
    # Flat slatted grip tread; the physical incline is smooth.
    for i in range(1,int(L/.52)):
        box(p+(a-b)*(.5-i/int(L/.52))+n*.004,(w-.56,.038,.011),TIN,q)
def truss(a,b,w,m=IRON):
    """Bridge runs east/north; the crossings are places, not mandatory entries."""
    a=V(a);b=V(b)
    v=(b-a).normalized();u=v.cross(Z).normalized();q=Matrix((u,v,Z)).transposed()
    L=(b-a).length;c=(a+b)*.5
    fit('Span',c-Z*.203,(w,L,.406),DECK,q)
    n=round(L/.40)
    for j in range(1,n):box(a.lerp(b,j/n)+Z*.006,(w-.05,.019,.009),DARK,q)
    for s in (-1,1):
        edge=u*s*(w*.5-.14)
        box(c+edge-Z*.102,(.241,L,.232),m,q)
        box(c+edge+Z*.019,(.106,L,.015),ENAMEL,q)
        box(c+edge-Z*.99,(.154,L,.143),m,q)
        n=round(L/1.34)
        for j in range(n):
            beam(a.lerp(b,j/n)+edge-Z*(.24 if j%2 else .97),a.lerp(b,(j+1)/n)+edge-Z*(.97 if j%2 else .24),.14,m)
            if j%3==1:box(a.lerp(b,(j+.5)/n)+edge-Z*.106,(.263,.652,.114),GOLD,q)
        for k in [.14,.86]:
            p=a.lerp(b,k)+edge
            box(p-Z*1.69,(.27,.27,3.2),IRON)
            box(p-Z*.79,(.33,.31,.136),CU)
            cyl(p+Z*.025,.104,.032,TIN,8)
def deck(tag,x,d,w,l,h,thick=.44,m=ROAD,trim=CU,pylons=False):
    """Walkable roof deck with unmistakable striped handhold edges."""
    fit(tag,(x,d,h-thick/2),(w,l,thick),m,b=.019)
    box((x,d,h-.206),(w+.018,l+.018,.128),trim)
    for sign in [-1,1]:
        xx=x+sign*(w*.5-.094);yy=d+sign*(l*.5-.094)
        box((xx,d,h+.006),(.186,l-.151,.018),BLACK)
        box((x,yy,h+.006),(w-.08,.176,.018),BLACK)
        box((xx-sign*.188,d,h+.009),(.073,l-.65,.018),ORANGE)
        box((x,yy-sign*.188,h+.007),(w-.73,.067,.019),ORANGE)
        for u in [-1,1]:
            box((xx,d+u*(l*.5-.57),h+.017),(.184,.75,.009),ENAMEL)
            box((x+u*(w*.5-.56),yy,h+.017),(.65,.154,.009),PAPER)
            if pylons:
                ax=xx-sign*.18;ay=d+u*(l*.5-.29)
                fit('IBeam',(ax,ay,(h-thick)/2),(.312,.312,h-thick),IRON)
                box((ax,ay,.185),(.354,.356,.33),CU)
    if max(w,l)>5:
        for i in range(1,round(w/2.2)):box((x-w*.5+i*w/round(w/2.2),d,h+.006),(.025,l-.904,.011),IRON)
        for i in range(1,round(l/2.2)):box((x,d-l*.5+i*l/round(l/2.2),h+.003),(w-.8,.016,.01),IRON)
def stack(x,d,h,w,l,m=BLUE,z=0):
    """Reachable stacked transit cases; their top faces are full hit surfaces."""
    k=h-z
    fit('Freight',(x,d,z+k*.5),(w,l,k),m,b=.037)
    for s in [-1,1]:
        box((x,d+s*l*.5,z+k*.52),(w-.14,.032,k*.76),m)
        box((x+s*(w*.5-.062),d,h-.071),(.132,l+.061,.146),ENAMEL)
        box((x,d+s*(l*.5-.07),h-.07),(w-.08,.15,.148),CU)
        for r in [-1,1]:
            box((x+s*(w*.5-.074),d+r*(l*.5-.051),z+k*.5),(.165,.146,k),BLACK)
            if k>.63:box((x+s*(w*.5-.169),d+r*l*.5,z+k*.7),(.214,.046,.327),BANANA)
        for i in range(1,round(w/.69)):
            box((x+(i/round(w/.69)-.5)*w,d+s*l*.5,z+k*.5),(.103,.078,k*.79),IRON)
        for i in range(1,round(l/.74)):
            box((x+s*w*.5,d+(i/round(l/.74)-.5)*l,z+k*.5),(.064,.12,k*.76),IRON)
    for i in range(-1,2):
        box((x+i*.372,d,h+.007),(.14,min(l*.47,.508),.012),PAPER,rz(-.4))
def house(label,x,d,w,l,h,m=BLUE,clr=TIN,roof=ROAD,front=True):
    """Factory wall modules. Ferries, cranes and pump housings have their own silhouettes."""
    # Glazed side bands and inset windows stay inside the surveyed skin.
    fit('Warehouse',(x,d,(h-.4)/2),(w-.08,l-.08,h-.4),m)
    deck('Roof',x,d,w,l,h,.4,roof,clr)
    for q,length,dep in [(0,w,l),(pi,w,l),(-pi/2,l,w),(pi/2,l,w)]:
        a=rz(q);o=V((x,d,0))-a@Y*dep*.5
        def put(i,v,z):return o+a@V((i,v,z))
        n=max(2,round(length/2.31));step=length/n
        for i in range(n):
            k=step*(i+.5)-length*.5
            box(put(k,0,h*.559),(step*.796,.086,min(h*.413,1.87)),GLASS,a)
            box(put(k,-.072,h*.559),(.073,.064,min(h*.415,1.873)),TIN,a)
            box(put(k,-.063,h*.60),(step*.842,.074,.079),IRON,a)
            box(put(k,-.051,h*.559-min(h*.413,1.87)*.5),(step*.865,.11,.109),clr,a)
            if (i%3)==0:box(put(k,-.064,h*.559+min(h*.413,1.87)*.47),(step*.765,.054,.057),BULB,a)
            if i<n-1:box(put(k+step*.5,0,(h-.39)/2),(.154,.161,h-.407),clr,a)
        box(put(0,0,.137),(length,.091,.255),BLACK,a)
        box(put(0,0,h-.536),(length,.109,.162),clr,a)
        if front and q in (0,pi) and label:
            P.header(put(0,-.107,h-.823),label,min(length*.78,8.1),.779,m,BULB,q)
def mast(x,d,h,c=GOLD,base=0):
    p=V((x,d,base));upstand(p,h,c)
def tape(a,b,color=ENAMEL,pitch=3.1):
    a=V((*a,.011));b=V((*b,.011));n=max(1,round((a-b).length/pitch))
    for i in range(n):beam(a.lerp(b,(i+.21)/n),a.lerp(b,(i+.79)/n),.021,color,.102)
def coast():
    section('01 | Ferry forecourts and water channels')
    for r in [(-76,-28,-36,36,PAVE),(28,76,-36,36,BAY),(-76,76,36,65,ROAD),(-76,-12,-65,-36,BAY),(-12,20,-45,-36,ROAD),(20,76,-65,-36,PAVE),(-16,16,-24,24,TILE)]:
        stone(*r)
    new('YellowWaterline')
    for a,b in [
        ((-16,-24),(-16,24)),((-16,24),(16,24)),((16,24),(16,-24)),((16,-24),(-16,-24)),
        ((-28,36),(-28,-36)),((-28,-36),(-12,-36)),((-12,-36),(20,-36)),((20,-36),(28,-36)),
        ((28,-36),(28,36)),((28,36),(-28,36)),((-12,-45),(-12,-65)),((-12,-45),(20,-45)),((20,-65),(20,-45))]:
        curb(a,b)
    # Paint is for industrial scale and orientation, never a mission chain.
    for a,b in [((-67,-14),(-67,48)),((-72,4),(-29,4)),((-31,31),(-31,-33)),((25,42),(25,62)),
        ((32,-62),(32,-20)),((42,-22),(42,26)),((-71,-58),(-13,-58)),((21,-43),(73,-43)),((71,5),(71,-50)),((16,56),(-62,56))]:
        tape(a,b)
    for s in (-1,1):
        for j in range(10):
            p=V((s*(33+j*4.0),s*3.2,.016));box(p,(2.85,.14,.008),PAPER)
    finish()
    new('SixCrossings')
    for d,w in [(-11,7.4),(16,5.4)]:truss((-28,d,0),(-16,d,0),w)
    for d,w in [(-14,5.9),(12,6.6)]:truss((16,d,0),(28,d,0),w,COLD)
    truss((0,24,0),(0,36,0),7.6,ORANGE)
    truss((-5,-36,0),(-5,-24,0),5.5)
    # Floating service rafts: diagonal landfalls outside the bridge grid.
    for x,d,w,l,h in [(-21.3,27.1,5.2,5.9,-.57),(19.27,-28.6,6.24,4.78,-.42),(-22.6,-24.76,4.62,5.421,-.25),(23.92,28.6,4.9,5.6,-.41),(-20.9,1.1,5.5,7,-.44),(22.3,-2,6.21,5.8,-.18)]:
        deck('FloatingPontoon',x,d,w,l,h,1.977,DRY,TIN)
        for k in (-1,1):box((x+k*(w*.5-.125),d,h-.62),(.352,l+.21,.56),RUST)
    finish()
def bench(x,d,angle=0):
    p=V((x,d,0));q=rz(angle)
    for k in (-1,1):
        box(p+q@V((k*1.05,0,.22)),(.091,.64,.44),IRON,q)
        box(p+q@V((k*1.05,.28,.56)),(.072,.078,.74),CU,q)
        box(p+q@V((0,.29,.752+k*.096)),(2.64,.117,.144),DECK,q)
        box(p+q@V((0,k*.145,.471)),(2.64,.258,.11),DRY,q)
    hit('Bench',p+Z*.309,(2.645,.679,.617),q)
def signpost(x,d,caption,h=3.85,paint=BLUE,angle=0):
    p=V((x,d,0));q=rz(angle)
    mast(x,d,h)
    for s in (-1,1):
        P.header(p+Z*(h-.643)+q@V((1.37,s*.136,0)),caption,2.936,.572,paint,PAPER,angle if s==-1 else angle+pi)
def rose(x,d,h,r=1.6):
    p=V((x,d,h+.016))
    ring(p,r,.047,.012,CU,32)
    ring(p,r*.73,.038,.018,DARK,32)
    for i in range(12):
        q=rz(tau*i/12.)
        box(p+q@Y*r*.842,(.062 if i%3 else .161,.24,.025),BANANA if not i%3 else BLUE,q)
def rotunda(x,d,h,r=2.2):
    p=V((x,d,h))
    # Light house tapers to the gallery. The stairs around its base are real.
    lathe(p,[(0,r),(.34,r*1.04),(.52,r),(6.7,r*.73),(7.22,r*.86)],PAPER,24)
    hit('Tower',p+Z*3.52,(r*1.566,r*1.566,7.04))
    for z in [1.7,4.39]:
        lathe(p+Z*z,[(0,r*(1.008-.04*z)),(1.24,r*(1.008-.04*(z+1.24)))],RUST,24)
    for i in range(4):
        q=rz(pi*i*.5)
        P.clockface(p-q@Y*r*.735+Z*5.62,.876,i*pi/2.)
        for j in [1.347,3.26]:
            box(p+q@V((0,-r*(1.-j*.04),j)),(.391,.119,.746),GLASS,q)
    cyl(p+Z*7.34,r*1.125,.267,BLACK,24)
    for i in range(16):
        q=rz(tau*i/16.)
        pole(p+q@Y*r*1.039+Z*7.45,p+q@Y*r*1.039+Z*8.33,.036,TIN)
    ring(p+Z*8.33,r*1.075,.071,.105,CU,24)
    cyl(p+Z*8.71,r*.675,2.56,AZ,12)
    for i in range(12):
        q=rz(tau*i/12.)
        box(p+q@Y*r*.676+Z*8.66,(.099,.107,2.55),ORANGE,q)
    lathe(p,[(9.87,r*.88),(10.19,r*.805),(11.12,r*.137),(11.24,r*.135)],RUST,12)
    pole(p+Z*11.16,p+Z*13.95,.045,CU)
    cyl(p+Z*13.9,.142,.32,RED,8)
    for s in [-1,1]:box(p+Z*(12.05+s*.29),(1.43 if s<0 else .879,.066,.069),TIN)
def central():
    section('02 | Signal island / clock / waiting hall')
    new('Old_Port_Rose')
    P.compass((0,-2,0),3.69)
    # Axial arcade on the island: the four open sides also lead to the roofs.
    for sign,color in [(-1,RUST),(1,BLUE)]:
        x=sign*6.67
        mast(x,-6.7,5.36,GOLD)
        P.upholstered((x,-6.744,4.6),Q,color)
        bench(sign*6.52,-13.91,sign*pi*.48)
        P.treebox((sign*8,-18.79,.01),.82,2,TURQ if sign==1 else RUST)
        P.planter((sign*4.69,-9.362,0),.522,color,5)
    for i in range(14):
        box((-3.426+.527*i,-13.19,.015),(.347,1.167,.012),PAPER)
    P.lantern_skein((-6.68,-6.699,5.12),(6.68,-6.699,5.12),.56,11)
    signpost(-5.49,10.068,'西 · 客运站',3.84,RUST,pi-.23)
    signpost(5.6,6.09,'东北 · 吊机',3.83,BLUE,-.12)
    for s in [-1,1]:mast(s*4.6,21.6,3.48,ICE)
    finish()
    new('ClockPromenade',(-9,4,0))
    deck('Clockhouse',-9.,4,9.4,12,3.85,.58,ROAD,CU,True)
    house('',-10.2,5.4,5.9,6.5,3.27,TURQ,CU)
    rotunda(-9.98,5.482,3.85,1.85)
    plaque((-9,.053,2.55),'港 务 处',4.61,.633,DARK,GOLD)
    ramp((-9,-8.9,0),(-9,-2,3.85),3.42)
    stack(-12,11.51,1.61,3.29,3.0,TURQ)
    stack(-8.2,11.62,2,3.88,3.25,ORANGE)
    deck('Post',-9,20,9.8,6,3.49,.44,TILE,IRON,True)
    stack(-14.89,19.89,1.82,1.89,5.98,RUST)
    deck('Field',-5.51,12.387,3.,4.77,4.28,.43,PAVE,TURQ,True)
    finish()
    new('WaitingGallery',(10,0,0))
    house('渡口茶社',10,-2,8,9,3.61,BLUE,CU)
    P.awning((10.,-7.331,2.683),Q,7.63,1.62,ORANGE)
    hit('Canopy',(10,-7.33,2.642),(7.61,1.64,.127),rx(.115))
    stack(14.66,-7.76,1.19,2.63,3.714,TURQ)
    stack(13.4,4.59,1.731,4.51,4,COLD)
    deck('LiftWest',13.99,12.,4.02,5.68,3.5,.45,DECK,ORANGE,True)
    ramp((13.95,21.61,0),(13.95,14.84,3.5),3.52)
    deck('LiftWestSupport',8.339,12.788,7.274,4.107,2.97,.419,TILE,TURQ,True)
    stack(6.814,16.53,1.22,3.714,3.27,BLUE)
    for k in range(2):
        u=V((15.881,9.35+5.29*k,3.5))
        pole(u,u+Z*1.232,.093,ORANGE)
        hit('Lift',u+Z*.565,(.18,.18,1.13))
    finish()
    # Short elevated canopy over the concourse, with two free entries. It
    # sits off-axis from the spawn and an unobstructed ground crossing remains.
    new('NewsRibbon')
    deck('Ribbon',.89,1.09,4.827,3.7,3.619,.393,DRY,CU,True)
    box((.89,-.76,3.55),(4.85,.073,.59),BLUE)
    letters((.89,-.809,3.53),'旧 港    /    FERRY',4.236,.428,BULB)
    finish()
    new('Power0_ClockLens')
    cyl((-9.98,5.482,12.516),1.269,1.912,GOLD,12)
    for x in [12.,15.815,28.15,31.13]:
        for y in [9.47,14.53]:cyl((x,y,4.771 if x<=16 else 5.25),.126,.41,ICE,9)
    finish()

def main_station():
    section('03 | West ferry concourse, luggage ramps and open undercroft')
    new('PassengerTerminal',(-50,-32,0))
    deck('BoardingRoof',-50,-32,14,14,6.2,.59,TILE,ORANGE,True)
    house('西站客运  03',-50,-36.385,13.4,4.85,5.61,BLUE,CU,ROAD)
    # South escalator support. Its solid roof is a third approach.
    house('行李托运',-50,-46.74,10.694,9.38,5.094,RUST,TIN)
    ramp((-50,-60,0),(-50,-51.43,5.094),4.2)
    # Canted steel trusses over the walk-through waiting room.
    for x in [-56.42,-43.58]:
        for d in [-33.47,-26.68]:
            box((x,d,2.67),(.437,.46,5.34),ORANGE)
            hit('Post',(x,d,2.67),(.437,.46,5.34))
            for sign in [-1,1]:
                beam((x,d,4),(x,d+sign*1.169,5.64),.223,CU)
    for j in range(6):
        k=-55.75+j*2.3
        box((k,-29.4,5.389),(.238,9.585,.37),IRON)
        box((k,-29.5,5.181),(.11,5.583,.033),BULB)
    for x in (-52.86,-47.14):
        bench(x,-31.288)
    plaque((-50,-25.006,5.293),'西 南 客 运 站',8.096,1.091,BLUE,BULB,pi)
    for s in [-1,1]:
        # Brass ticket turnstiles; optional low vault through the station.
        stack(-50+s*3.79,-26.645,.879,2.694,1.006,BLUE)
        upstand((-50+s*4.91,-36.7,6.2),3.117,BULB)
        P.upholstered((-50+s*4.91,-36.7,8.858),Q,RUST)
    rose(-50,-32,6.2)
    # Paper placard on the roof, outside the interaction pad.
    fit('Roster',(-53.41,-34.47,7.214),(3.81,.133,2.028),DARK)
    P.header((-53.41,-34.322,7.729),'末班渡船靠岸单',3.688,.579,BLUE,PAPER,pi)
    for j in range(4):
        box((-54.69+j*.84,-34.391,6.988),(.728,.042,.819),PAPER)
        for k in range(5):box((-54.69+j*.84,-34.367,6.757+k*.116),(.54,.015,.023),IRON)
    P.header((-53.41,-34.608,7.281),'07   /   12 + 2',3.516,.673,BLUE,PAPER)
    finish()
    new('ParcelWharf',(-37,-31,0))
    # Ramp to 3.35 m, grabbable high load up another 1.9 m. The gap is 2.2 m.
    house('检票',-36.8,-31.5,8,15,3.35,TURQ,ENAMEL,DRY)
    ramp((-36.8,-16.39,0),(-36.8,-24,3.35),4.49)
    stack(-37.48,-32,5.25,6.64,7.81,RUST,3.35)
    # Full-length elevated loading galleries around the west and north faces.
    house('灯标仓',-65,-32,10,15,5.1,BLUE,ORANGE,ROAD)
    ramp((-65,-48.512,0),(-65,-39.5,5.1),4.8)
    stack(-64,-21.965,1.95,7,5.04,TURQ)
    stack(-64,-18.075,1,7,2.74,PAPER)
    stack(-59.234,-21.965,3.65,2.531,5.034,RUST)
    deck('ReachNorth',-50,-19.563,9.339,5.761,4.992,.442,ROAD,CU,True)
    stack(-55.888,-20.119,3.14,2.358,4.352,COLD)
    ramp((-50,-7.686,0),(-50,-16.6825,4.992),4.2)
    # Northward ground streets and raised alternatives are separate layers.
    deck('Topside',-59.03,-12.352,5.59,10.103,3.685,.411,PAVE,TURQ,True)
    stack(-58.718,-4.86,2.045,5.78,4.758,TURQ)
    finish()
    new('WestSignal')
    for x in [-29.42,-39.21]:mast(x,-8.562,4.45,GOLD)
    P.lantern_skein((-39.21,-8.562,4.35),(-29.42,-8.562,4.35),.596,8)
    signpost(-41.66,-14.486,'西站 · 渡船',4.12,RUST,-pi*.64)
    for i in range(3):
        P.planter((-40.469,-6.875+i*.932,0),.411,TURQ,6)
    finish()
def main_crane():
    section('04 | Gantry 01 and movable bridge')
    new('HandlingShed',(47,28,0))
    # 4.03 m roof connects the eastern pier and upper vehicle ramp.
    deck('LiftEast',31.827,12,7.654,8.49,4,.415,ROAD,ORANGE,True)
    ramp((31.878,1.1,0),(31.878,7.755,4),3.44)
    stack(36.97,11.817,1.85,2.6,6.44,BLUE)
    stack(37,7.633,1.04,2.64,1.812,PAPER)
    for k in range(2):
        p=V((28.158,9.35+5.29*k,4))
        pole(p,p+Z*1.22,.099,ORANGE);hit('LiftEastPost',p+Z*.61,(.18,.18,1.22))
    house('起重机 01',36,28.2,8,15,5.64,TURQ,TIN)
    stack(36.78,27.849,6.81,6.43,7.114,ORANGE,5.64)
    # Alternative ground climb from north, no prerequisite switch.
    ramp((36,45.17,0),(36,35.7,5.64),4.73)
    stack(30.062,32.846,1.91,3.849,5.243,RUST)
    stack(30.062,27.659,3.803,3.849,5.117,ORANGE)
    # Open gantry, winch deck and caution-striped skirt.
    deck('SignalLoft',47,28,8,8,8,.66,ASPH,ORANGE,True)
    for i in [-1,1]:
        for j in [-1,1]:
            v=V((47+i*3.47,28+j*3.47,0))
            fit('Gantry',v+Z*3.71,(.527,.527,7.42),ORANGE)
            box(v+Z*.224,(.667,.668,.429),IRON)
            for run in [X*i,Y*j]:
                beam(v+Z*4.39,v-run*2.91+Z*7.44,.27,ORANGE)
            for n in range(4):box(v+Z*(.846+n*.323),(.551,.558,.187),DARK)
    rose(47,28,8)
    P.header((47,23.956,7.465),'01 ·  通 讯  吊  台',7.367,.905,DARK,BULB)
    # Jib lattice outside the landing on its north face; parked hook is high
    # above the forecourt, leaving the route below fully open.
    T.jib((47.,34.759,21.52),23.,-2.53,ORANGE)
    hit('JibBase',(47,34.759,10.763),(3.02,3.02,21.526))
    for s in (-1,1):
        for r in (-1,1):
            beam((47.+s*4,34.759+r*3.6,.08),(47+s*1.33,34.759+r*1.335,5.49),.219,CU)
    for x in [43.624,50.373]:
        upstand((x,31.232,8.),3.379,RED)
        T.lifebuoy((x-.138,31.24,9.31),1)
    # Ground-to-machine alternate approach: a 1.86 m mantle and
    # a 2.9 m jump. The raised girders are thick enough to catch manually.
    house('吊机检修',59.1,26.5,10.4,13,4.47,BLUE,TIN)
    ramp((59.1,10.976,0),(59.1,20,4.47),4.71)
    stack(57.817,28,6.33,7.826,7.796,ORANGE,4.47)
    # A narrow auxiliary cradle underneath the signal platform.
    deck('Arm',46.754,18.337,5.908,6.999,6.95,.704,PAVE,ORANGE,True)
    deck('Walk',48.116,9.846,8.43,6.711,5.837,.563,ROAD,IRON,True)
    stack(44.45,4.718,4.281,5.268,3.503,TURQ)
    stack(44.13,1.26,2.628,5.608,3.328,RUST)
    stack(43.93,-2.308,1.306,6.009,3.784,BLUE)
    finish()
    new('Power0_Antenna',(47.,34.759,21.52))
    for i in range(4):
        cyl((47,34.76,20.37-1.8*i),2.014,.237,ICE,16)
    for s in (-1,1):
        for i in range(7):
            box((47+s*4.091,24.74+1.078*i,7.661),(.179,.73,.213),ICE)
            box((43.74+1.078*i,28+s*4.033,7.661),(.766,.167,.213),GOLD)
    finish()
def lifering(p,r=.538,yaw=0):
    p=V(p);q=rz(yaw)
    ring(p,r,r*.341,r*.29,RUST,24,q@rx(pi/2))
    for j in range(4):
        a=q@ry(j*pi/2+.47);box(p+a@Z*r*.819,(.191,r*.326,r*.389),PAPER,a)
    ring(p,r*1.151,.029,.027,CU,24,q@rx(pi/2))
def rescue():
    section('05 | Relief depot, seine sheds and lifeboat')
    new('MaritimeDepot',(-55,33,0))
    house('西 北 海 事 仓',-55,33,14,13,5.5,RUST,IRON,TILE)
    house('网具',-42.57,30,6,14.599,3.65,TURQ,ENAMEL,ROAD)
    stack(-42.586,31.95,5.068,5.95,8.432,BLUE,3.65)
    ramp((-42.59,15.,0),(-42.59,22.701,3.65),3.73)
    stack(-54.41,17.644,1.12,5.414,4.34,COLD)
    stack(-54.41,21.775,2.96,5.414,3.868,BLUE)
    stack(-54.41,25.134,4.37,5.414,2.672,ORANGE)
    for j in [-1,1]:
        loc=V((-55+j*2.93,36,5.5))
        fit('SpareMount',loc+Z*.801,(.185,.239,1.602),CU)
        lifering(loc+Z*1.045-Y*.171,.492)
    rose(-55,33,5.5)
    # Second street on the same roof datum: a complete north-side market.
    deck('NorthShed',-55,46.118,12.,7.,4.36,.47,DECK,IRON,True)
    ramp((-55,57.604,0),(-55,49.619,4.36),4.122)
    house('旧船工会',-68.094,28.49,6.271,17.,4.049,BLUE,CU)
    stack(-67.,17.88,2.089,4.62,4.17,RUST)
    finish()
    new('SouthBerth',(4,-54,0))
    # There is no hidden walkway below the hull. Its rectangular load-bearing
    # centre has an open foredeck + a higher stage, reached over a short gap.
    def hull(h,r,m):
        loops=[]
        for z,fac in zip(h,r):
            loops.append([((x-4)*fac,(d+54)*fac,z) for x,d in [
              (-4.88,-59.0),(7,-59.0),(10.8,-58.6),(14.9,-56.7),(16.3,-54.63),
              (16.3,-53.37),(14.9,-51.3),(10.8,-49.4),(7,-49.),(-4.88,-49.)]])
        loft((4,-54,0),loops,m)
    hull([-3.,-1.24,-.62],[.863,.996,1.],RUST)
    hull([-.62,-.26],[1.,1.016],PAPER)
    hull([-.26,.222],[1.018,1.016],DARK)
    # Full-height supports so accidental late jumps still catch the ship.
    hit('Boat',V((3,-54,-1.2)),(15.946,10.,2.9))
    hit('Bow',(12.47,-54,-1.2),(3.145,6.812,2.9))
    hit('SternProw',(14.91,-54,-1.2),(1.763,3.64,2.90))
    box((3.,-54,.233),(15.927,9.96,.034),DECK)
    box((12.47,-54,.233),(3.146,6.82,.034),DECK)
    box((14.903,-54,.233),(1.74,3.68,.034),DECK)
    # Foredeck workbench, surrounded by four grab-able 1.85m ledges.
    deck('LifeboatLocker',4,-54.,7.785,4.488,2.1,1.85,DRY,ORANGE)
    rose(4,-54,2.1,1.28)
    for d in [-56.249,-51.751]:
        for j in range(5):
            box((.981+1.518*j,d,1.2),(1.12,.058,.538),GOLD if not j%3 else AZ)
    # Wheelhouse at stern. Leave room for a speed jump over the water.
    stack(-2.279,-54,3.122,3.4,6.127,PAPER,.25)
    box((-2.279,-54,2.347),(3.526,6.19,.87),GLASS)
    for j in range(6):
        box((-2.279,-56.794+j*1.11,2.331),(3.59,.102,.91),ENAMEL)
    P.header((-2.279,-50.871,1.35),'救援艇',3.28,.754,RUST,BULB,pi)
    mast(-2.23,-54,4.24,RED,3.122)
    box((-2.23,-54,6.558),(.125,3.94,.109),IRON)
    for j in [-1,1]:
        box((-2.23,-54+j*1.928,6.558),(.182,.195,.25),ICE)
        for k in range(5):
            p=V((-3.241+k*2.754,-54+j*5.121,-.57))
            ring(p,.451,.146,.219,DARK,14,rx(pi/2))
    # Two floating steps meet the quay; the rescue job deploys its bridge.
    deck('Raft',-8,-54.12,4.2,6.681,-.373,1.974,DRY,ORANGE)
    deck('Raft',17.78,-54.171,2.82,5.98,-.26,1.94,ROAD,CU)
    for p in [(-11.743,-46.744,0.),(19.77,-47.19,0.),(-10.35,-44.3,0.),(17.627,-44.3,0.)]:
        upstand(p,3.69,BULB)
    stack(-1.26,-43.916,.984,5.45,2.131,BLUE)
    finish()
    new('Power1_Rescue')
    for x in [2.72,5.21]:lifering((x,-51.65,1.26),.53,pi)
    P.header((4,-51.642,1.164),'救援',1.18,.429,DARK,ICE,pi)
    for x in [-1.96,10.146]:
        for s in [-1,1]:cyl((x,-54+4.45*s,.421),.113,.379,ICE,10)
    finish()

def fishbin(x,d,z=0,angle=0):
    p=V((x,d,z));q=rz(angle)
    box(p+Z*.174,(1.62,1.03,.343),COLD,q,b=.028)
    box(p+Z*.358,(1.584,.971,.091),PAPER,q)
    hit('Catch',p+Z*.214,(1.614,1.029,.428),q)
    for sign in (-1,1):
        box(p+q@V((0,.493*sign,.353)),(1.628,.062,.21),BLUE,q)
        box(p+q@V((.779*sign,0,.353)),(.061,.992,.21),BLUE,q)
    for i in range(4):
        k=p+q@V((0,(i-1.5)*.216,.451))
        a=q@rz(pi*(i%2)+.041*(-1)**i);v=a@ry(pi/2)
        lathe(k,[(-.43,.032),(-.14,.097),(.07,.116),(.29,.086),(.48,.031)],TIN if i%2 else AZ,7,v)
        for j in (-1,1):
            cyl(k+a@V((.294,.084*j,.037)),.026,.026,DARK,7,a@rx(pi/2))
            mesh([k+a@V(t) for t in [(-.401,.0,.0),(-.574,j*.099,.0),(-.538,0,.031)]],[(0,2,1) if j>0 else (0,1,2)],BLUE)
def air_handler(x,d,h):
    p=V((x,d,h))
    fit('Airbox',p+Z*.734,(3.907,2.158,1.468),IRON,b=.052)
    for i in [-1,1]:
        o=p+X*i*.929+Z*1.474
        cyl(o,.792,.021,BLACK,20)
        ring(o+Z*.019,.794,.061,.047,TIN,20)
        for j in range(7):
            q=rz(tau*j/7.)
            box(o+q@Y*.385+Z*.022,(.219,.524,.016),TIN,q@rz(.393))
        cyl(o+Z*.044,.161,.035,TURQ,12)
        for k in range(3):box(p+Y*i*1.097+Z*(.366+k*.382),(3.67,.094,.207),GLASS)
def cooling():
    section('06 | North waterworks & cold storage')
    new('Waterworks',(4,48,0))
    house('北 · 泵 站',4,48,13.28,11.86,5.7,BLUE,CU,TILE)
    air_handler(.019,50.8,5.7)
    rose(4,48,5.7)
    for i in [-1,1]:
        leg=V((5.131+i*2.91,51.836,5.7))
        fit('Panel',leg+Z*.82,(1.5,.976,1.64),BLUE)
        box(leg+Z*.87-Y*.489,(1.238,.068,1.345),TIN)
        for j in range(5):box(leg+Z*(.57+j*.091)-Y*.532,(.693,.029,.038),DARK)
    # East and west roofs, loaded by carts from opposite sides of the sea wall.
    house('修理',-10.538,47.768,10,10.093,4.738,TURQ,CU,TILE)
    ramp((-10.386,61.88,0),(-10.386,52.8145,4.738),4.569)
    house('排水',18.041,49.05,9.149,12,4.146,COLD,CU)
    stack(17.687,48.067,5.56,8.41,6.821,RUST,4.146)
    ramp((18.042,36.31,0),(18.042,43.05,4.146),4.11)
    stack(4.,61.336,1.785,6.55,3.859,ORANGE)
    stack(4.,57.59,3.781,6.55,3.585,BLUE)
    stack(4.,54.84,4.433,6.55,1.819,CU)
    # Exit is on the flat forecourt, away from the upper transit yard.
    for s in [-1,1]:
        mast(s*4.084,38,4.31,GOLD)
        P.upholstered((4.084*s,38,3.925),Q,BLUE)
    plaque((0.,38.14,3.725),'换乘渡口',6.25,.81,BLUE,GOLD)
    finish()
    new('FrostHouse',(58,-33,0))
    house('港 湾 冷 库',58,-33,15.5,13.5,6.4,COLD,TIN,BAY)
    rose(58,-33,6.4)
    for s in [-1,1]:
        air_handler(58+4*s,-36,6.4)
        for j in [-1,1]:
            pole((58+4*s+.42*j,-34.944,7.144),(58+4*s+.42*j,-34.088,7.145),.092,CU)
            pole((58+4*s+.42*j,-34.088,7.145),(58+4*s+.42*j,-34.088,6.347),.092,CU)
    house('海 鲜 卸 货',41.9,-32.6,10.558,14.658,4.301,TURQ,CU,ASPH)
    stack(43,-32.39,5.521,8.346,9.38,ORANGE,4.301)
    ramp((41.88,-17.355,0),(41.88,-25.271,4.301),4.23)
    # Thawed storage run from south or north. No landing test requires a heading.
    house('早 市',58,-48.81,13.93,11.97,5.288,BLUE,CU,BAY)
    ramp((58,-63.52,0),(58,-54.795,5.288),4.17)
    deck('FishMarket',58,-18.973,14.523,8.883,5.16,.641,PAVE,RUST,True)
    stack(57.89,-12.63,3.226,5.628,3.799,COLD)
    stack(57.89,-8.727,1.639,5.628,3.97,RUST)
    for j in range(5):
        fishbin(53.99+j*1.746,-24.67)
        if j<4:fishbin(54.445+j*1.789,-23.37)
    for i in [-1,1]:
        box((58+i*4.32,-26.217,2.896),(2.783,.152,5.167),TIN)
        for j in range(9):
            box((58+i*4.32,-26.125,.756+j*.42),(2.576,.039,.152),AZ)
    finish()
    new('Power2_ColdStorage')
    for j in [-1,1]:
        box((58,-33+6.779*j,5.121),(15.334,.115,.16),ICE)
        box((58+7.785*j,-33,5.12),(.168,13.35,.16),ICE)
        for i in range(4):box((58+4*j,-34.841,6.87+.19*i),(3.48,.084,.076),ICE)
    for i in [-1,1]:box((58+i*4.32,-26.123,4.397),(2.23,.053,.071),BULB)
    finish()
def lookout():
    # A fourth, non-task destination: turn away from the ferry terminal.
    # From here you can see the two arms of the harbour and their bascule
    # crossing, both before and after electricity returns.
    new('StrikingTower',(-34,-3,0))
    deck('WestLookout',-34,-3,7.83,7.44,9,.47,DRY,CU,True)
    for i in (-1,1):
        for j in (-1,1):
            v=V((-34+i*3.641,-3+j*3.343,0))
            for rise in [2.27,5.91]:
                box(v+Z*rise,(.462,.46,.16),ORANGE)
                box(v+Z*(rise+.295),(.412,.425,.347),TURQ)
            for direction in [X*i,Y*j]:
                beam(v+Z*5.91,v-direction*2.36+Z*8.507,.16,TIN)
            box(v+Z*8.17,(.441,.401,.862),CU)
    plaque((-34,-6.79,8.354),'旧 报 时 台',5.51,.77,DARK,GOLD)
    plaque((-30.061,-3,8.29),'雾钟   /   西岸',5.462,.884,BLUE,BULB,pi*.5)
    # The chime is high on the seaward corner and does not claim the
    # observation pad. The hand-polished bell profile also works in silhouette.
    p=V((-36.423,-5.751,9))
    for k in [-1,1]:
        t=p+X*k*.941
        fit('Bell',t+Z*1.42,(.148,.213,2.84),TURQ)
        box(t+Z*.198,(.236,.331,.397),TIN)
        cyl(t+Z*2.872,.139,.091,CU,10)
    box(p+Z*2.719,(2.369,.309,.199),TURQ)
    lathe(p,[(1.19,.79),(1.242,.774),(1.386,.618),(1.57,.542),(2.21,.392),(2.277,.347),(2.361,.246),(2.452,.155),(2.644,.155)],CU,24)
    for dz,r in [(1.25,.751),(1.31,.727),(2.182,.414)]:
        ring(p+Z*dz,r,.041,.053,BANANA,24)
    cyl(p+Z*.996,.098,.433,IRON,10)
    span(p+Z*1.274,p+X*.946+Z*.709,.456,.024,DECK)
    for k in [-1,1]:
        t=V((-30.432,-3+k*3.389,9))
        cyl(t+Z*.082,.177,.163,CU,10)
        cyl(t+Z*.214,.136,.099,GOLD,10)
    P.compass((-34,-3,9),2.302)
    # Two-level cooper's yard, accessible on foot under the first balcony.
    house('钟楼修理铺',-44.158,-2.74,6.85,6.21,4.29,TURQ,CU)
    ramp((-44.231,8.278,0),(-44.231,.365,4.29),3.41)
    stack(-44.158,-2.302,6.026,6.75,5.294,TURQ,4.29)
    stack(-44.091,-3.607,7.742,6.649,2.741,ORANGE,6.026)
    stack(-51.981,.196,3.855,5.578,5.494,BLUE)
    stack(-55.691,1.074,1.869,1.864,3.73,COLD)
    stack(-48.385,.97,5.79,1.524,3.91,ORANGE)
    # Street to roof on the north side. Climb the short switch-height
    # loading terrace or carry the speed out of the yard and jump the gap.
    ramp((-33.857,14.195,0),(-33.857,6.85,4.265),3.79)
    deck('NorthNave',-33.72,4.1,6.47,5.5,4.265,.57,PAVE,ORANGE,True)
    stack(-33.78,3.702,5.97,6.3,4.653,BLUE,4.265)
    stack(-33.78,2.545,7.776,6.26,2.341,ORANGE,5.97)
    finish()

def stall(s,x,d,text,m,mode):
    # Set the planked floor just above the stone and give the vaulted
    # fabric its own shallow landing proxy, instead of a one-way fake roof.
    P.import_stall(s, (x-s*6,d,.023),text,m,mode)
    hit('Sail',(x+.548*s,d,3.416),(4.147,7.24,.227),ry(-s*.181))
def load(x,d,c=RUST,seam=0,angle=0):
    p=V((x,d,1.32+seam));q=rz(angle)
    T.container(p,c,q,seam<1.)
    hit('Goods',p,(2.636,6.334,2.64),q)
def wind_sock(p,az=0):
    # Ringed canvas windsock on a swivel.
    p=V(p)
    upstand(p,4.9,RED)
    q=rz(az)@ry(pi*.63)
    c=p+Z*4.61+q@Z*.631
    for i in range(6):
        r=.447-.031*i
        lathe(c,[(i*.536,r),((i+1)*.536,r-.031)],RUST if i%2==0 else PAPER,12,q)
    ring(c,.447,.035,.067,CU,16,q)
    for k in range(3):pole(p+Z*4.61,c+q@rz(tau*k/3)@Y*.441,.018,IRON,5)
def west_arcade():
    section('08 | Tradesmen, basketmakers, lanterns')
    stall(-1,-70.42,5.686,'热 饮 · 早点',RUST,'Soy')
    stall(-1,-70.42,-5.133,'渔 具',TURQ,'Tackle')
    new('Snacks',(-63,2,0))
    for i in [-1,1]:
        bench(-62.,7.22+i*2.52,(0 if i==1 else pi))
        p=V((-62,7.22,0))
    cyl(p+Z*.359,.149,.72,CU,8)
    cyl(p+Z*.725,1.063,.127,DRY,12)
    hit('Breakfast',p+Z*.416,(1.92,1.96,.832))
    for s in [-1,1]:
        c=p+X*s*.671+Y*s*.177+Z*.783
        lathe(c,[(.052,.119),(.24,.159),(.244,.138),(.12,.109)],PAPER,12)
        cyl(c+Z*.221,.139,.025,DECK,12)
        cyl(c+Z*.037,.189,.056,AZ,14)
    for d in [-10.551,10.34]:
        mast(-68.05,d,4.416,GOLD)
        mast(-56.14,d,4.244,BULB)
        P.lantern_skein((-68.05,d,4.18),(-56.14,d,4.176),.518,6)
    for k,pt in enumerate([(-68.191,13.11),(-64.23,-2.811),(-55.69,8.572),(-46.843,13.69),(-31.215,-16.301)]):
        P.treebox((*pt,.016),.94-.11*(k%2),k%3,RUST)
    for s in [-1,1]:
        signpost(-39.48+1.34*s,11.92,('海事仓' if s<0 else '吊机 · 往北'),3.91,BLUE,-pi*.08)
    signpost(-32.32,-14.802,'渡 口 · 西站',3.626,RUST,-pi*.913)
    finish()
    new('Outfitting',(-31.,-49,0))
    # South-west public terrace with sea-facing tables, shade and cargo lift.
    P.kiosk((-29.724,-50.,0),10.943,pi,4.016,RUST,'候 船 · 书 报')
    deck('Siesta',-29.722,-45.98,11.592,7.53,4.312,.44,DRY,BLUE,True)
    for d in [-54.74,-51.726]:
        load(-39.75,d,TURQ if d>-52 else BLUE,0,pi*.5)
    load(-39.75,-51.726,ORANGE,2.64,pi*.5)
    stack(-39.79,-48.81,1.1,6.28,3.10,DECK)
    for d in [-46.526,-43.71]:
        bench(-29.87,d,pi if d<-45 else 0)
    for sign in [-1,1]:
        P.planter((-31.997+sign*.17,-45.31+sign*1.852,0),.397,BLUE,5)
    stack(-29.,-59.519,1.916,6.81,3.247,RUST)
    stack(-29.,-56.61,3.19,6.81,2.545,TURQ)
    deck('Border',-18.043,-48.28,5.682,9.213,3.26,.41,DECK,CU,True)
    ramp((-18.03,-59.271,0),(-18.03,-52.886,3.26),3.781)
    for i in [-1,1]:
        mast(-20.98+4.05*i,-57.362,3.71,GOLD)
    for x,d,angle in [(-62,-53.33,0),(-58,-57.48,0),(-68,-57.,pi/2),(-65.,-61.,pi/2),(-23,-62.,pi/2)]:
        load(x,d,TURQ if d<-55 else RUST,0,angle)
    wind_sock((-31.62,-48.116,4.312),2.86)
    finish()

def streets():
    section('07 | Old signal terrace')
    lookout()
    west_arcade()
    east_arcade()
    north_arcade()
def east_arcade():
    section('09 | Hay shed / work boat services')
    new('SailShed',(63.,2,0))
    # Curved service shed: open ends, a trussed glazed roof and handholds
    # on the eaves. The mooring house abuts only the north-east bay.
    deck('ServiceTruss',63.12,2.4,17.21,10.642,5.18,.581,GLASS,ORANGE,True)
    for side in [-1,1]:
        for j in range(3):
            x=63.12+(j-1)*3.846
            d=2.4+side*4.956
            fit('Piling',(x,d,2.32),(.211,.224,4.64),COLD)
            box((x,d,.29),(.447,.446,.579),CU)
            beam((x,d,3.22),(x,d-side*1.53,4.584),.141,IRON)
        for k in range(4):
            p=V((63.12+(k-1.5)*3.846,2.4,4.69))
            beam(p-X*1.899-Y*3.71,p+X*1.899+Y*3.71,.115,IRON)
            beam(p+X*1.899-Y*3.71,p-X*1.899+Y*3.71,.115,IRON)
            box(p+Y*side*3.192-Z*.201,(3.181,.13,.108),BULB)
    # Sections of stored steel pipe, attainable by sprint vaulting.
    for x,d,top in [(54.,6.545,1.642),(55.43,6.545,1.642),(56.821,6.545,1.642)]:
        q=rx(pi/2)
        cylinder=V((x,d,top*.526))
        cyl(cylinder,.688,4.54,TIN,14,q)
        for sign in (-1,1):
            cyl(cylinder+Y*sign*2.282,.593,.04,BLACK,16,q)
            ring(cylinder+Y*sign*1.786,.727,.08,.232,ORANGE,12,q)
    hit('PipeRack',(55.423,6.545,.796),(4.23,4.581,1.592))
    for sign in [-1,1]:
        box((55.44,6.545+sign*1.841,.148),(4.252,.248,.295),BLACK)
    stack(55.37,2.963,3.237,4.317,2.52,TURQ)
    # Working freight yard to the east of the icehouse.
    stack(70.449,-4.214,3.716,3.108,2.54,RUST)
    load(70.449,-8.704,TURQ)
    stack(70.449,-13.692,1.269,3.14,3.396,BLUE)
    for i in (-1,1):load(70.21,-28.26+i*3.33,COLD if i<0 else ORANGE)
    load(70.21,-31.59,TURQ,2.64)
    stack(69.77,-36.363,1.619,3.368,3.13,IRON)
    mast(63.67,-4.89,3.84,ICE)
    signpost(38.01,-10.278,'检修 · 冷库',3.819,BLUE,-.23)
    P.treebox((30.728,-20.21,.01),.88,2,BLUE)
    P.treebox((34.318,-5.617,.01),.79,0,BLUE)
    bench(31.72,-10.09,-pi/2)
    finish()
    stall(1,70.438,-45.59,'鲜鱼',COLD,'Catches')
    new('FerryArrivals',(33,-52,0))
    # The sea train depot's raised service catwalk is a curved jumping
    # surface spanning the pilothouse and the cold hall.
    deck('Overland',29.422,-51.13,11.987,9.95,4.88,.589,DECK,RUST,True)
    deck('Landing',40.91,-52.43,5.494,13.784,4.134,.577,ROAD,TURQ,True)
    ramp((29.31,-64.47,0),(29.31,-56.105,4.88),4.06)
    stack(40.841,-60.86,2.21,5.1,3.01,ORANGE)
    stack(44.763,-60.86,1.03,2.733,3.01,COLD)
    for k in range(4):
        x=24.989+k*2.64
        fishbin(x,-52,.04,pi)
        if k<2:fishbin(x,-53.57,.04,.1)
    for x in [24.36,34.48]:
        upstand((x,-47.048,4.88),3.319,GOLD)
    P.lantern_skein((24.36,-47.048,8.024),(34.48,-47.048,8.024),.73,8)
    load(47.353,-52.43,RUST)
    load(36.1,-60.49,TURQ)
    for d in [-39.891,-43.917]:
        x=10.12
        mast(x,d,3.161,GOLD)
        if d<-42.0:lifering((x,d+.118,1.224),.426,pi)
    finish()
def north_arcade():
    section('10 | Marine viaduct, harbour gardens')
    new('PortOverpass',(-26,51,0))
    # An elevated, explorable corner park. The square continues beneath
    # the piers, so climbing it never gates the north/south promenade.
    deck('Arch',-25.412,49.34,13.42,8.578,5.74,.551,DRY,TIN,True)
    deck('Link',-35.689,45.882,4.957,10.614,4.482,.578,PAVE,BLUE,True)
    for s in [-1,1]:
        for j in [-1,1]:
            v=V((-25.412+s*6.369,49.34+j*3.886,0))
            for u in [X*s,Y*j]:
                beam(v+Z*3.419,v-u*1.862+Z*5.201,.174,CU)
    # Long roof to roof jump on the west side of the pumping station.
    stack(-23.446,49.641,7.027,7.736,5.209,BLUE,5.74)
    ramp((-35.689,59.483,0),(-35.689,51.189,4.482),3.979)
    stack(-23,56.117,3.617,6.797,4.977,TURQ)
    stack(-23,60.008,1.874,6.797,2.733,ORANGE)
    for j,(x,d) in enumerate([(-28.791,39.359),(-17.89,39.29),(-42.11,56.021),(-49.487,54.113),(24.984,39.412),(28.871,43.442)]):
        P.treebox((x,d,.01),.81+.114*(j%3),j%3,TURQ)
    bench(-26.348,39.651,pi)
    bench(-16.55,46.432,-pi*.5)
    for a,b in [((-28.477,43.883),(-18.045,43.883)),((-37.477,39.183),(-29.424,39.183))]:
        for x,d in [a,b]:mast(x,d,4.577,BULB)
        P.lantern_skein((*a,4.486),(*b,4.486),.743,8)
    finish()
    new('MarinerPavilion',(55,47,0))
    # East cruise hall contains open public waiting bays. An open-air
    # weather desk crowns the north gallery under a ring-shaped windsock.
    P.kiosk((54.18,45.34,0),16.71,0,4.601,TURQ,'邮 船 · 北岸')
    deck('NorthFerry',54.18,55.75,18.74,10.078,5.481,.449,DECK,TURQ,True)
    stack(55.12,42.986,2.811,7.81,4.611,RUST)
    stack(55.12,39.317,1.444,7.81,2.719,TURQ)
    ramp((73.717,55.249,0),(63.55,55.249,5.481),4.51)
    stack(41.48,55.251,3.816,5.57,6.635,BLUE)
    stack(37.171,55.251,1.901,3.078,6.733,ORANGE)
    wind_sock((55.301,59.997,5.481),1.719)
    for x in [49.328,53.362,57.451]:
        bench(x,53.631,pi);bench(x,57.751,0)
    for x,d in [(65.45,40.24),(69.884,40.24),(30.872,52.17),(-67.,46.715),(-70.125,46.715),(-46.,61.631)]:
        load(x,d,COLD if d>50 else RUST)
    load(65.45,40.24,ORANGE,2.64)
    finish()

def horizon():
    section('11 | Working bay / sea-going passage')
    # A high-water cable trestle marks the edge of the village. Below it
    # the two harbour cutters work the shipping channel in opposing tides.
    new('OuterRoadstead',(0,-112,0))
    for d in [-123, -127]:
        box((0,d,6.34),(326,3.77,.863),IRON)
        box((0,d,5.78),(326,3.63,.339),RUST)
        box((0,d+1.721,7.32),(326,.146,.113),TIN)
        for i in range(-27,28):
            box((i*5.86,d+1.721,6.966),(.122,.13,1.151),TIN)
            if d==-123 and i%3==0:
                cyl((i*5.86,d+1.721,7.484),.151,.181,GOLD,6)
    for s in [-1,1]:
        p=V((56*s,-125,0))
        for i in [-1,1]:
            q=p+Y*5.185*i
            for height,wx,wy,base,tone in [(4.5,6.434,6.397,-3.,BLACK),(1.,5.418,5.497,1.5,IRON),(.476,5.478,5.543,2.5,ORANGE),(7.,3.912,3.692,2.976,TIN)]:
                box(q+Z*(height*.5+base),(wx,wy,height),tone)
            beam(q+Z*9.7,p+Y*1.44*i+Z*34.9,2.33,TIN,2.891)
            u=p+Y*1.44*i+Z*34.9
            beam(u,u+Z*2.61,1.901,RUST)
            cyl(u+Z*2.862,.373,.371,RED,6)
            for j in range(1,9):
                for k in [-1,1]:
                    base=q+X*j*k*6.041+Z*6.41
                    pole(base,q-Y*i*(1.406+j*.28)+Z*(22.1+j*1.595),.078,PAPER if j%3 else ORANGE,4)
        box(p+Z*11.91,(2.223,9.34,2.4),RUST)
        box(p+Z*31.991,(1.8,4.45,1.136),CU)
        for n in range(1,5):
            box(p+X*n*23.642*s+Z*.738,(4.345,7.18,9.765),TIN)
    finish()
    new('ContainerWorks',(109,48,0))
    for s,c in [(-1,TURQ),(1,BLUE)]:
        p=V((s*118,1,0))
        box(p-Z*2.61,(38,137,6.6),ROAD)
        box(p-X*18.923*s-Z*1.,(.169,137,.739),RUST)
        box(p-X*18.93*s+Z*.681,(.273,137,.157),TIN)
        for d in [-48,47]:
            T.jib(p+V((-s*10,d,24 if d>0 else 20)),21.24, (pi+.58 if s==1 else -.37),ORANGE if s==1 else COLD)
        for i in range(8):
            v=p+X*5.672*s+Y*(i*15.861-57.01)
            box(v+Z*3.48,(19.,11.21,7.027),TURQ if i%2 else IRON)
            box(v+Z*6.948,(19.5,11.441,.41),TIN)
            box(v+Z*5.334,(19.371,11.289,.88),GLASS)
            for j in [-1,1]:
                origin=v-X*11.22*s+Y*3.314*j
                for k in range(1+(3*i+j)%3):
                    box(origin+Z*(1.928+k*2.522),(2.61,6.134,2.467),R.choice([RUST,TURQ,BLUE,FOG]))
    # The northern breakwater and town leave a long open view south.
    box((0,113,-3.87),(268,28,9.071),PAVE)
    for x in range(-121,122,11):
        box((x,99.,.321),(1.161,.75,1.026),IRON)
        if x%22==0:
            cyl((x,99.,2.5),.146,5.,BLUE,7)
            cyl((x,99.,5.224),.251,.41,BULB,7)
        if abs(x)>18 and x%33:
            P.silhouette(x,109.,R.uniform(8,18),10,13,R.choice(['718a99','8c939d','ae9987','50819d']),0)
    finish()
    new('Highlands',(0,105,0))
    # Block-coast profiles with spatially varied heights keep sightlines
    # open towards the sunset. No fake playable destinations outside the quay.
    for radius,n,zbase in [(144.,29,14.),(190.,37,24.)]:
        for j in range(n):
            a=-.73+(pi+1.46)*(j+.5+R.uniform(-.21,.21))/n
            r=radius+R.uniform(-6,6)
            h=zbase+R.uniform(-9.,29.)+4.11*cos(a*6.)
            sky=['687e8c','979d9a','957e70','6386a4','a99791','5a7285','708995']
            P.silhouette(r*cos(a),r*sin(a),h,R.uniform(12,22),R.uniform(9.2,17.),R.choice(sky),a-pi/2+.1,R.choice([TIN,IRON,RUST]))
    # Anchor the seaward bridge in stylised rocky promontories.
    for s in [-1,1]:
        for k in range(12):
            p=V((s*(151.+7.71*k),-113+R.uniform(-46.,31.),-4.8))
            lathe(p,[(0.,R.uniform(23,37)),(R.uniform(7,14),R.uniform(19,25)),(R.uniform(15,32),R.uniform(4,9))],R.choice(['688592','667984','65777e','758790']),7)
    finish()
    P.ferry((-44,-85,-2.11),'East',0,RUST)
    P.ferry((57,-101,-2.11),'West',pi,BLUE)
    P.ferry((4.7,83.1,-2.11),'Shuttle',0,TURQ)

def run():
    coast()
    central()
    main_station()
    main_crane()
    rescue()
    cooling()
    if 'streets' in globals(): streets()
    if 'horizon' in globals(): horizon()
    T.export('harbor')
if __name__=='__main__': run()
