"""Protected deck datum • all structure in this pass clings to already occupied volume:
sloped cap and tie-beams under all four canopies, a working street, the two needle pins
in the plaza, and the illuminated cornice of the existing square clocks."""
# Centre: teaching a different urban use to each edge. No extension above roof/collider.
def wick(o,x,y,z,r=.15):
    o.lathe((x,y,z),[(-r*.84,r*.49),(-r*.51,.86*r),(0,r),(r*.64,r*.87),(.92*r,.46*r)],'6ffc678',12)
    for t in [-1,1]:
        o.lathe((x,y,z+t*r*.883),[(-.021,.57*r),(.018,.54*r)],BRONZE,12)
    o.rod((x,y,z+r*.88),(x,y,2.91),.017,BLACKWOOD,6)
def shade(o,width,tone,style):
    # Thick curved tile lips over the original canopy; the original sign band stays clear.
    n=int(width/.175)
    y=-.782
    for j in range(n):
        x=width*((j+.5)/n-.5)
        z=3.057-.109
        p=[(x,-.784,z),(x,-.358,z+.081),(x,.045,z+.126)]
        o.beam(p[0],p[1],.047,.052,tone)
        o.beam(p[1],p[2],.047,.052,tone)
        o.lathe((x,y-.046,z-.008),[(0,.042),(.019,.064),(.046,.058)],BRONZE if j%4==0 else tone,8,rx(pi*.5))
    for z,d,col in [(2.629,.086,CHESTNUT),(2.691,.049,BRONZE),(2.931,.116,tone)]:
        o.box(0,y-.029,z,width+.095,.135,d,col,.008)
    # Lantern blocks, folding side brackets
    for s in (-1,1):
        x=s*(width*.5-.097)
        o.box(x,-.01,1.31,.24,.19,2.62,BLACKWOOD,.024)
        o.box(x,-.068,.21,.28,.224,.417,JASPER,.026)
        o.box(x,-.057,.469,.287,.216,.062,BRONZE,.009)
        o.beam((x,-.04,2.099),(x,-.681,2.799),.097,.107,CHESTNUT,.009)
        for j in range(3):
            o.box(x,-.07,2.388+.101*j,.246+.077*j,.25+.17*j,.118,FIR if j%2 else tone,.009)
        o.box(x,-.21,3.52,.182,.134,.66,tone,.023)
        o.box(x,-.265,3.52,.088,.064,.516,BRASS,.008)
        o.box(x,-.268,1.65,.205,.106,.158,BRONZE,.018)
    for s in (-1,1):o.box(0,-.229,3.51+s*.362,width+.02,.151,.069,tone,.01)
    # Hand-joined cornice on the return facades. Fitted entirely below the roof edge.
    old=o.base.copy();rot=o.q.copy()
    for side in (-1,1):
        o.at(old+rot@V((side*(width*.5+.002),2.25,0)),rot@rz(side*pi/2))
        o.box(0,0,3.65,4.44,.39,.32,BLACKWOOD,.034)
        for z0,c,w in [(3.832,tone,.081),(3.491,BRONZE,.072)]:
            o.box(0,-.21,z0,4.6,.10,w,c,.014)
        for i in range(18):
            x=(i-8.5)*.25
            o.beam((x,.11,3.82),(x,-.262,3.64),.115,.129,TEAK)
        o.box(0,-.073,.25,4.45,.199,.45,RIVERSTONE,.018)
        for x in [-2.10,-.92,.83,2.1]:
            o.box(x,-.058,1.55,.157,.189,2.18,CHESTNUT,.018)
            for k in [0,1]:o.box(x,-.146,.57+k*1.95,.212,.12,.117,BRONZE,.009)
        for i in range(3):
            x=(-1.48,.0,1.47)[i];wid=(.97,1.61,1.077)[i]
            o.box(x,-.013,1.60,wid,.086,1.833,INK)
            for j in range(7):
                xx=x+wid*(j-3)/7
                o.box(xx,-.087,1.61,.033,.081,1.826,TEAK,.006)
            for j in [0,1]:o.box(x,-.116,.88+j*1.419,wid,.036,.06,TEAK)
            if style in (1,3):
                # Tapered planter with dwarf sweet broom
                o.box(x,-.095,.76,wid,.218,.376,TEAK,.026)
                for j in [-1,1]:o.box(x+j*wid*.38,-.17,.756,.056,.12,.382,BRONZE,.007)
                for j in range(10):
                    cx=x+rand(-.44,.44)*wid
                    o.lathe((cx,-.159,.94),[(-.038,.054),(.114,.105),(rand(.16,.33),.027)],R.choice([OLIVE,'4567532','49c893a','47d8e53']),5)
    o.at(old,rot)

def booth(key,name,tone,style):
    row=next(l for l in LOTS if l[0]==name)
    _,x1,x2,n1,n2,*_=row
    s=1 if x1>0 else -1
    w=n2-n1
    o=Part('Shop'+key,115,100,1)
    shade(o,w,tone,style)
    o.box(0,-.063,.844,w-.19,.202,.102,TEAK,.014)
    o.box(0,-.139,.873,w-.24,.057,.024,BRASS,.004)
    # Zone by trade: breakfast kitchen, plant shop, tea house, paper canopy trader.
    bays=6 if style!=3 else 5
    for i in range(bays):
        x=(w-.54)*((i+.5)/bays-.5)
        if style==3 and -2.38<x<.05:continue # repair scale
        b=(w-.54)/bays-.061
        o.box(x,-.119,.45,b,.106,.66,CHESTNUT,.01)
        o.box(x,-.176,.445,b-.123,.046,.492,tone,.009)
        o.box(x,-.207,.449,b-.19,.037,.391,FIR,.008)
        for z in (.28,.62):o.box(x,-.227,z,b-.22,.043,.024,TEAK)
        if style==0:
            # Steamer rail hanging above the bakery. Keep the three original gift plates intact.
            wick(o,x,-.096,2.42,.089)
            if i not in [0,5]:
                for j in [-1,0,1]:
                    o.rod((x+j*.246,.05,2.7),(x+j*.246,.05,2.35),.014,BLACKWOOD,5)
                    o.lathe((x+j*.246,.05,2.28),[(-.087,.14),(0.,.159),(.027,.127)],BRONZE,10,rx(pi*.5))
                    o.lathe((x+j*.246,.017,2.28),[(-.031,.077),(0,.059)],CHESTNUT,9,rx(pi*.5))
        if style==1:
            for j in range(2):
                x0=x+(.27 if j else -.27)
                o.rod((x0,-.22,2.82),(x0,-.22,2.21),.011,BRASS)
                o.lathe((x0,-.22,2.03),[(0,.106),(.098,.152),(.199,.156),(.22,.185)],R.choice([CELADON,CHINA,JADEITE,GLAZE]),11)
                for k in range(14):
                    a=k*.77
                    p=V((x0,-.22,2.25))
                    p1=p+V((.163*cos(a),.142*sin(a),rand(-.056,.31)))
                    p2=p1+V((.039*cos(a),.022*sin(a),rand(-.25,.04)))
                    r=.047*V((sin(a),-cos(a),0))
                    o.quad(p,p1+r,p2,p1-r,R.choice([OLIVE,'4567532','49c893a','47d8e53']))
        if style==2:
            # Wheel pattern on the underside; sleeves of folded silk.
            o.lathe((x,-.122,2.356),[(0,.039),(.074,.314),(.161,.357)],R.choice([MARS,IVY,CREPE]),18,rx(pi*.5),caps=False)
            for j in range(10):
                a=j*tau/10
                o.beam((x,-.14,2.356),(x+.359*cos(a),-.31,2.356+.359*sin(a)),.021,.019,BRASS)
    put(o.label,(x1 if s>0 else x2,(n1+n2)*.5,0),rz(-s*pi/2))
booth('Herbs','ShopWest',MALACHITE,1)
booth('Tea','ShopTea',FELT,3)
booth('Silk','ShopUmbrella',MARS,2)
booth('Bao','ShopEast',CHESTNUT,0)

def sail(o,r,tone,form):
    # Piece-cut new valance. The shape follows the existing 12 spokes and foot-ring;
    # fabric spans drape, contour and hem, never opening or inflating collision bounds.
    hub=V((0,0,r*1.08))
    for j in range(12):
        face=tone if j%3 else '6d6c5a5'
        points=[]
        for k in range(7):
            t=k/6
            vec=rz((j+t)*pi/6)@X
            curve=1.-abs(t*2.-1.)
            p=hub+vec*.59*r-Z*(.12*r-.044+.021*curve)
            q=hub+vec*(r+.028)-Z*((.245+.044*curve)*r-.036)
            e=hub+vec*(1.02*r+.031)-Z*((.301+.052*curve)*r)
            f=e-Z*(.041 if form==0 else (.026+.037*curve))
            points.append([p,q,e,f])
        for k in range(6):
            a,b=points[k:k+2]
            o.face((hub+.046*Z,a[0],b[0]),face)
            for m in [0,1,2]:o.quad(a[m],a[m+1],b[m+1],b[m],face,shade=.88 if m==2 else 1.)
            for m in (1,3):o.rod(a[m],b[m],.013,BRONZE,4,False)
        a=points[0]
        o.rod(hub+Z*.051,a[0],.021,TEAK,5);o.rod(a[0],a[1],.016,TEAK,5)
        o.lathe(a[3], [(-.067,.017),(-.041,.043),(.047,.028)],BRONZE,8)
    o.lathe(hub,[(0,.084),(.06,.132),(.109,.109),(.17,.054),(.19,.073),(.233,.038)],BRONZE,10)
for j,(name,shade0,p0) in enumerate([('FlaxRust','69a4e38',(-5.139,-6.37,0)),('SageLinen','6447462',(6.2,-5.7,0))]):
    o=Part('Shop'+name,58,90,1);sail(o,1.999,shade0,j);put(o.label,p0)

# Existing timbers under the full-width arcade. Shadow bevel, fasteners and
# tiled return are inset in roof thickness. Leave surface marks readable.
def rafter():
    o=Part('ShopStringer',90,88,1)
    for side in (-1,1):
        o.box(0,0,-.15,.203,1,.22,BLACKWOOD,.005)
        o.box(side*.097,0,-.088,.034,.998,.11,FIR)
        for jj in (-1,1):
            o.lathe((side*.11,jj*.34,-.084),[(.0,.032),(.013,.033),(.025,.019)],BRASS,6,ry(side*pi/2))
    o.box(0,0,.014,.116,.988,.016,'365635c')
    o.box(0,0,.023,.027,.988,.004,BRONZE)
    for index,row in enumerate(RAMPS):
        x,y,h,xx,yy,hh,width=row
        v1=V((x,y,h));v2=V((xx,yy,hh));length=(v2-v1).length
        t=rz(-atan2(xx-x,yy-y))@rx(atan2(hh-h,math.hypot(yy-y,xx-x)))
        strips=max(2,round(length*.55))
        for s in [-1,1]:
            for k in range(strips):
                p=v1.lerp(v2,(k+.5)/strips)+t@X*(s*(width*.5-.094))
                put(o.label,p,t,(1.,length/strips,1.))
rafter()
# The north bell tower picks up the flared roof of the high shrine across
# the water. Original face/receiver/radio and roof point remain untouched.
o=Part('ShopEave',196,109,0)
for s in range(4):
    o.q=rz(pi*s*.5)
    width=7.16 if s%2==0 else 6.06
    g=3.1 if s%2==0 else 3.63
    for k in (-1,1):
        x=k*(width/2-.11)
        o.beam((x,-g,10.37),(x,-g-1.26,11.64),.19,.21,CHESTNUT,.013)
        for i in range(4):
            o.box(x,-g-.16-i*.122,11.06+i*.153,.32+i*.23,.44+i*.21,.142,FIR if i%2==0 else BRONZE,.009)
    for i in range(20):
        x=width*((i+.5)/20-.5)
        z=11.61+.47*(x/(width*.5))**6
        o.beam((x,-g+.007,12.23),(x,-g-1.013,z),.398,.173,FELT)
        o.lathe((x,-g-.978,z),[(-.10,.116),(.072,.113),(.102,.076)],COPPER,n=8,q=rx(pi/2))
    for i in range(3):
        x=(i-1)*1.61
        o.box(x,-g-.35,5.76,1.648,.87,.19,BLACKWOOD)
        for j in range(6):
            o.box(x+(j-2.5)*.242,-g-.68,5.75,.093,.336,.24,TEAK)
    for k in (-1,1):
        x=k*(width*.5-.345)
        o.lathe((x,-g-.19,7.66),[(0,.181),(.22,.243),(.39,.186),(2.67,.16),(2.83,.231)],BRONZE,10)
    o.q=I
put(o.label,(80,167,17.4))
