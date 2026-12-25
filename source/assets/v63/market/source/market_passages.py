"""Upper circuit: shipping dried tea, paper and celadon over the old quays.
All bearings are indicated by the workshops themselves. No quest trigger,
floating rings, invisible boost, or special exit condition is required.
"""
from quay_art import *
import market_trade as works

def rim(b,q,w,h,tint):
    u=trans(b,q)
    for side in (-1,1):
        box(u(.5*w*side,0,0),(.069,.089,h+.09),tint,q)
        box(u(0,0,.5*h*side),(w+.066,.088,.072),tint,q)

def tea_panel(origin,q,width,high,side):
    # Narrows beneath the reachable beam: the top 36cm and the entire
    # character path stay clear. Timber recesses stand off the stone wall.
    u=trans(origin,q)
    b=u(0,-.032,high*.5)
    box(b,(width,.061,high),INK,q)
    rim(u(0,-.066,high*.5),q,width+.057,high+.044,PLANK)
    for sign in [-1,1]:
        x=sign*width*.255
        box(u(x,-.049,high*.5),(width*.439,.044,high-.16),
            'g5d6053' if side==sign else 'g3d6765',q)
        box(u(x,-.085,high*.28),(width*.434,.052,high*.398),WALNUT,q)
        for i in [-1,1]:
            box(u(x+i*width*.163,-.114,high*.277),(.036,.034,high*.302),PLANK,q)
            box(u(x,-.11,high*.279+i*high*.154),(width*.354,.039,.035),BAM,q)
        handle=u(sign*.081,-.145,high*.37)
        box(handle,(.061,.028,.174),INK,q)
        cyl(handle-q@Y*.021,.039,.039,BRASS,7,q@rx(pi*.5))
        for i in [-1,0,1]:
            box(u(x+i*width*.109,-.084,high*.742),(.025,.046,high*.429),BAM,q)
        box(u(x,-.092,high*.819),(width*.463,.034,.039),PLANK,q)
    box(u(0,-.096,high*.49),(width-.009,.064,.072),BRASS,q)
    box(u(0,-.095,high*.5),(.084,.061,high-.012),TEA,q)
    box(u(0,-.121,-.101),(width+.181,.276,.112),WALNUT,q)

def tea_eaves():
    # This is the wall directly ahead of a player hovering in the west well.
    p=V((-139.,60.26,0))
    new('WinterTeaWindow',p)
    q=rz(pi/2)
    u=trans(p,q)
    box(u(0,-.083,7.116),(6.98,.158,3.176),WALNUT,q)
    for i in (-1,0,1):
        b=u(i*2.153,-.161,5.863)
        tea_panel(b,q,1.86,1.74,1 if i==0 else -1)
        if not i:
            box(u(.072,-.134,7.996),(1.791,.052,.35),INK,q)
            plaque(u(.073,-.156,7.996),'东  茶  房',1.62,.331,TEA,PAP,pi/2)
        for k in [-1,1]:
            box(u(i*2.153+k*1.017,-.112,7.127),(.099,.117,3.126),COP,q)
    box(u(0,-.095,8.766),(7.229,.118,.149),TEA,q)
    box(u(0,-.157,8.761),(7.16,.034,.047),BAM,q)
    # The tea balcony is well below the actual edge. Its cutlery and
    # foliage are shallow relief and don't create fake landing aprons.
    for k in (-1,0,1):
        box(u(2.15*k,-.232,5.606),(1.885,.243,.393),TEA,q)
        for sign in (-1,1):
            x=2.15*k+.818*sign
            box(u(x,-.361,5.608),(.106,.044,.417),COP,q)
        for i in range(8):
            a=u(2.15*k+(i-3.5)*.204,-.277,5.826)
            for j in (-1,1):
                tip=q@V((j*.129,-.059,.126+.037*sin(i*3.88+k)))
                across=q@X*.052
                mesh([a,a+tip*.43-across,a+tip,a+tip*.47+across],[(0,1,2,3),(0,3,2,1)],
                    ['7ba05b','79b484','9dbe66'][(i+j*k)%3])
    for y in (-3.,3.):
        b=u(y,-.388,4.477)
        pearl(b)
        pole(b+Z*.21,b+Z*1.129,.027,BRASS,6)
    finish()
    # Matching blue-green shutters on the south side of the court.
    p=V((-137.,51.2,0))
    q=rz(pi);u=trans(p,q)
    new('TeaCourtScreens',p)
    for i in range(4):
        x=(i-1.5)*3.086
        tea_panel(u(x,-.029,4.514),q,2.56,2.509,-1 if i%2 else 1)
        box(u(x,-.132,7.31),(2.974,.265,.194),TEA,q)
        for sign in [-1,1]:
            b=u(x+1.38*sign,-.103,5.87)
            box(b,(.122,.159,4.304),WALNUT,q)
            box(b+Z*1.202,(.182,.211,.247),COP,q)
        # Ceramic vents sit under the lintel, not on the player's route.
        for k in range(5):
            box(u(x+(k-2)*.481,-.104,7.718),(.355,.132,.427),INK,q)
            box(u(x+(k-2)*.481,-.186,7.718),(.039,.041,.454),BAM,q)
    finish()

def flight_mat(p,yaw,color):
    # The dip of a wing on a flush straight-grain launch board.
    q=rz(yaw);u=trans(p,q)
    for i in range(7):
        k=i-3
        flat(u(k*.354,0.,.024),.345,2.67,'wc09667' if i%2 else 'waf8051',q)
        for v in (-1.,1.):
            cyl(u(k*.354,v*1.149,.029),.029,.008,BRASS,5)
    for j in (-1.,1.):
        flat(u(j*1.198,0.,.035),.075,2.646,INK,q)
        flat(u(j*1.144,0.,.037),.029,2.639,SILK,q)
        for k in (0,1):
            pts=[];faces=[]
            for i in range(9):
                f=i/8
                x=j*(.043+.968*f)
                y=.678-k*.442-.532*(1.-f)**2
                pts.extend([u(x,y,.043),u(x,y-(.195-.142*f),.043)])
                a=i*2
                if i:faces.append((a-2,a-1,a+1,a) if j>0 else (a-2,a,a+1,a-1))
            mesh(pts,faces,color if not k else BONE)
    flat(u(0,.98,.052),2.153,.07,color,q)

def parcel_flight(m):
    # Salt loft to the umbrella workshop. The open parasol sits out on a
    # shop corbel, not on the 54 m approach or the workshop hand-in.
    a=V((136.232,-41.312,24.98));new('SaltFlightPlanks',a)
    flight_mat(a,2.325,CIN)
    finish()
    a=V((105.426,-84.817,14.65));new('OpenUmbrellaReturn',a)
    for j in (-1.,1.):
        b=a+Y*1.281*j
        pole(b-X*.541-Z*1.728,b+X*.726-Z*.124,.084,WALNUT,6)
        box(b-Z*.061,(1.621,.151,.151),WALNUT)
    box(a+X*.334-Z*.142,(.872,2.904,.194),TEA)
    pole(a+X*.342-Z*.35,a+X*.342+Z*3.69,.102,BAM,9)
    for h in [.031,.524,1.752,2.91]:
        cyl(a+X*.342+Z*h,.148,.136,COP,10)
    m.parasol(a+X*.342+Z*1.36,2.173,CIN,False)
    for k in range(8):
        q=rz(tau*k/8.)
        b=a+X*.342+q@X*2.095+Z*2.996
        pole(b,b-Z*.361,.026,BRASS,5)
        cyl(b-Z*.407,.064,.162,PAP,6)
    plaque(a+X*.596+Z*1.537,'晾 伞 台',2.134,.519,DARK_RED,PAP,pi/2)
    finish()

def kiln_return():
    # From the existing kite landing the old kiln now has a skyline. Keep
    # the touchdown three city blocks long: nobody must stand on these pots.
    a=V((-145.9,-141.38,24.74))
    new('KiteFlightPlanks',a)
    flight_mat(a,0.,TEA);finish()
    c=V((-134.17,-85.376,9.8))
    new('UpdraughtKiln',c)
    # Tapered brick flue and iron hoops. The rain cowl is vented on six
    # sides; two small kickers support the clay mouth of the firebox.
    lathe(c,[(0,1.238),(.559,1.279),(1.75,1.196),(2.47,.982),(2.832,.664),
             (4.71,.561),(6.22,.448),(6.368,.534),(6.726,.517)],'c9f513d',12)
    for j in range(9):
        h=j*.285+.185
        rad=1.267-.266*max(0.,h-1.09)
        ring(c+Z*h,rad,.069,.039,'643c32' if j%3 else 'da975b',12)
    for h,r in [(.884,1.258),(1.527,1.249),(2.911,.664),(4.74,.573),(5.928,.471),(6.46,.548)]:
        ring(c+Z*h,r,.133,.137,INK,12)
        ring(c+Z*(h+.072),r,.142,.034,BRASS,12)
    for j in range(6):
        q=rz(pi*j/3.)
        a=c+q@X*.377
        pole(a+Z*6.732,a+Z*7.412,.043,TEA,6)
    lathe(c,[(7.341,.886),(7.469,.846),(7.85,.183),(8.067,.081)],'c365257',12)
    ring(c+Z*7.439,.867,.068,.062,COP,12)
    col('CeladonFurnace',c+Z*1.284,(2.411,2.411,2.563))
    col('CeladonStack',c+Z*5.233,(1.042,1.042,5.482))
    u=trans(c,rz(-pi/2))
    d=rz(-pi/2)
    box(u(0,-1.162,.81),(1.147,.279,1.448),TEA,d)
    rim(u(0,-1.33,.835),d,1.083,1.38,BRASS)
    for j in range(4):
        box(u(0,-1.333,.638+.175*j),(.84,.04,.085),INK,d)
    pole(u(-.423,-1.451,1.342),u(.417,-1.451,1.342),.042,BRASS)
    plaque(c-Y*1.301+Z*1.546,'西  窑',1.459,.531,DARK_RED,PAP)
    finish()
    # Drying benches hug the western edge of the rooms. Different clay
    # profiles can be recognised in profile on the next jump.
    for k,(xx,nn,z,hue) in enumerate([
        (-148.79,-81.61,9.8,GLAZE),(-148.63,-41.672,8.2,ROSE),
        (-148.674,-20.137,7.45,LAPIS),(-148.632,.362,6.8,TEA)]):
        p=V((xx,nn,z))
        new('KilnTrays_'+str(k),p)
        for side in [-1.,1.]:
            for sx in [-1.,1.]:
                box(p+V((sx*.398,side*1.884,.348)),(.086,.127,.691),WALNUT)
        for h in (.184,.75):
            box(p+Z*h,(.983,4.632,.127),PLANK)
            box(p+Z*(h+.041),(1.012,4.671,.053),TEA)
        col('KilnTrestle',p+Z*.645,(1.023,4.612,1.283))
        for i in range(6):
            v=p+V(((-1)**i*.056,(i-2.5)*.702,.814))
            if i%3==0:
                works.jar(v,.271,hue,None)
            elif i%3==1:
                lathe(v,[(0,.132),(.206,.256),(.29,.223),(.46,.093),(.562,.124)],'g668a81',9)
                ring(v+Z*.541,.121,.046,.043,BRASS,9)
            else:
                for j in range(4):
                    lathe(v+Z*.056*j,[(0,.1),(.081,.244),(.127,.261)],'fede4b8' if not j%2 else hue,9)
        for i in range(3):
            b=p+V((.012,(i-1)*1.235,.249))
            box(b,(.785,.939,.36),WALNUT)
            box(b+Z*.056,(.81,.967,.078),BAM)
        finish()
    p=V((-135.617,-.895,6.8));new('CeladonFlightPlanks',p)
    flight_mat(p,-pi*.5-.041,TEA)
    finish()

def paper_studio():
    # The updraft reaches 16.08 m at the centre. This bracket is the sure
    # grip returning a missed climber to the sixth roof rather than ground.
    a=V((-170.825,-155.74,16.68))
    new('KiteWindBracket',a)
    for y in (-157.27,-158.664,-159.36,-162.28):
        h=(16.04 if y>=-159 else 17.86)
        u=V((-168.,y,h))
        beam(u-Z*4.,u-X*5.006-Z*.126,.264,TEA)
        beam(u-Z*4.012,u,.222,RUST)
        beam(u,u-X*5.47,.242,WALNUT)
        for i in range(4):
            v=u-X*(.46+i*1.144)
            beam(v,v-Z*(3.514-i*.912),.132,BRASS)
        box(u-Z*3.981,(.512,.471,.34),INK)
        box(u-X*.297-Z*3.981,(.133,.312,.253),BRASS)
    for u in (a,a+V((0,-3.26,1.79))):
        box(u+Y*.023-Z*.142,(5.623,.092,.203),TEA)
        for i in range(7):
            v=u+X*(i-3)*.727
            box(v+Y*.069-Z*.132,(.473,.036,.093),JADE)
            box(v+Y*.081-Z*.338,(.047,.042,.224),COP)
    # A pair of pinned paper diamonds, away from the reachable line.
    for sign in (-1,1):
        u=a+V((sign*2.219,-.21,-1.775))
        beam(u+Z*1.229,u-Z*.842,.041,BAM)
        side=V((.587,0,.061))
        for j,tone in ((-1.,CIN),(1.,SILK)):
            p=u+side*j
            q=u+Z*.817
            f=u-Z*.852
            mesh([p,u,q,f],[(0,1,2),(0,3,1),(0,2,1),(0,1,3)],tone)
        beam(u+side+Y*.017,u-side+Y*.017,.037,COP)
        points=[u+X*.18*sin(k*1.43)+Y*.05*cos(k*1.14)-Z*(.829+.331*k) for k in range(8)]
        T.flex(points,.026,CIN,5)
        for j in (2,4,6):
            box(points[j],(.277,.024,.102),CIN,ry(.31*j))
    finish()

def build(market):
    section('12  /  Tea and celadon over the old salt pans')
    tea_eaves()
    parcel_flight(market)
    kiln_return()
    paper_studio()
