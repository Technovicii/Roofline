"""03 / Restored dining car. The west staircase and two old north-ring
ramps stay public. No dynamics ever change the collision envelope."""
from ring_kit import *

X=-132.
SILL=1.14
DECK=4.78
LEDGE=9.53
FAN_N=160.98
PLATES=[1.238,2.782,4.372,6.088,7.786]
CART_START=V((-137.08,152.12,9.53))
CART_END=V((-137.08,174.08,15.69))

def hull():
    section('23 / Last late dinner')
    new('RailDiner_BlueLine',(X,146.,SILL))
    floorbox('CarriageFloor',X,146.,4.32,19.1,.05,SILL,LARCH)
    ramp((X,132.68,0.),(X,136.45,SILL),2.82,'p738179',BELL)
    ramp((X,159.32,0.),(X,155.55,SILL),2.82,'p738179',BELL)
    for s in S:
        ramp((X+s*9.73,146.,0.),(X+s*2.16,146.,SILL),3.04,OLD,PINE)
        for t in S:
            take('CarSide',(X+s*2.041,146.+t*5.70,2.81),(.181,7.69,3.34))
            floorbox('Booth',X+s*1.539,146.+t*5.635,.838,5.86,SILL,2.172,VARNISH)
            take('Door',(X+s*1.782,146.+t*9.456,2.81),(.567,.192,3.34))
        block('Header',(X,146.+s*9.46,4.039),(3.99,.24,.888),PINE)
    deck(X,146.,DECK,4.60,19.33,'p778285',PINE,.317,'CarriageRoof')
    for s in S:
        cast_post(X+2.14*s,142.65,2.764,DECK,.159,DRAB)
    block('Shutter',(X,142.65,DECK+2.064),(4.29,.414,1.548),BLUE)
    finish()

def footpaths():
    section('24 / Shift transfer')
    new('RailDiner_WestStair',(-143.,146.,3.))
    # Ground access in either direction. Fast line joins before the gate;
    # the public lane above the serving hatch also returns after it.
    ramp((-144.12,164.,0.),(-144.12,151.,DECK),3.34,OLD,BLUE,True)
    deck(-144.12,143.67,DECK,3.34,14.66,OLD,BLUE,.47)
    for y in (138.13,149.43):
        footbridge((-142.45,y,DECK),(-134.30,y,DECK),3.06,'p708e93',PINE)
        cast_post(-144.12,y,DECK-.47,0,.229,BLUE)
    # Tower and climber: first drop down to street, then take either west
    # access or the east stack and its stepped service boxes.
    deck(-130.79,166.032,LEDGE,9.62,4.068,'p8a938e',PINE,.54,'Receive')
    for x in (-135.17,-126.42):
        for y in (164.47,167.67):cast_post(x,y,LEDGE-.54,0,.202,BLUE)
    for i,h in enumerate(PLATES):
        x=-115.18-2.40*i
        floorbox('WorkCrate',x,166.032,2.4,3.31,0.,h,'p727b80')
        edge((x+1.14,164.52,h+.019),(x+1.14,167.56,h+.019))
    finish()
    new('RailDiner_Drive',(-137.08,159.,10.))
    for p in (CART_START,CART_END):
        base=0 if p==CART_START else 12.
        cast_post(p.x-1.286,p.y,p.z+.41-base,base,.25,PINE)
        block('Header',(p.x-.53,p.y,p.z+.345),(1.95,.375,.235),PINE)
    finish()

def workshop():
    new('RailDiner_Sign',(-132,171,12))
    for u in S:
        cast_post(-132.+u*2.38,176.30,3.77,12.,.146,PINE)
    block('Header',(-132.,176.30,15.22),(5.002,.30,1.104),PINE)
    finish()

def bodywork():
    """Repaired train shell. Narrow frames keep a real opening in every
    second bay; counter, chairs and jambs do not cheat the aisle width."""
    new('RailDiner_FourDoors',(X,146.,2.3))
    for t in S:
        y=146.+9.51*t
        yaw=pi if t>0 else 0
        # Concrete abutments and rubber-edged carriage bellows.
        for s in S:
            x=X+1.775*s
            box((x,y,2.534),(.545,.219,2.735),CLAY)
            box((x-.246*s,y,2.396),(.077,.28,2.547),NICKEL)
            cyl((x,y+t*.139,2.23),.148,.057,SIGNAL,12,rx(pi/2))
            box((x,y+1.57*t,.107),(.119,2.91,.092),DRAB)
            for j in range(5):
                box((x+1.441*s,y-.91*j*t,.072),(.278,.093,.022),STRAW)
        bent_sign(X,y+t*.132,4.014,3.74,.772,'夜 班  餐 车',BORDEAUX,yaw,HALO)
        bent_sign(X,y-t*.24,4.021,3.36,.602,'后 街   ↑' if t>0 else '出 站   ↑',PINE,yaw+pi,CHALK)
        for j in range(4):
            box((X-1.12+j*.732,y+.103*t,3.58),(.53,.072,.067),BELL)
        for delta in (3.31,6.46):
            box((X,146.+t*delta,4.41),(.224,2.325,.071),HALO)
        foot=146.+t*5.64
        for s in S:
            wall=X+2.041*s
            # Waist and header, upper window bays and a continuous seal.
            box((wall,foot,1.655),(.196,7.667,1.04),CLAY)
            box((wall,foot,4.136),(.197,7.667,.674),CREAM)
            for zz,c,ww in [(1.362,STRAW,.035),(2.168,BELL,.139),(3.821,PINE,.093),(4.406,BELL,.109)]:
                box((wall,foot,zz),(.233,7.672,ww),c)
            for r in range(5):
                posy=foot+(r-2)*1.878
                box((wall,posy,2.983),(.199,.122,1.619),CLAY)
                if r==4:continue
                winy=posy+.939
                box((wall,winy,3.544),(.158,1.854,.073),PINE)
                box((wall,winy,3.685),(.105,1.812,.213),GLASS)
                box((wall,winy,2.513),(.051,1.853,.036),BELL)
                box((wall,winy,3.0),(.05,.048,1.678),NICKEL)
                box((wall,winy+.674,3.048),(.242,.259,1.498),SIENNA)
                box((wall,winy+.674,2.855),(.268,.281,.149),BELL)
            for u in S:
                hub=foot+u*1.784
                ax=wall+.019*s
                cyl((ax,hub,.632),.435,.306,DRAB,14,ry(pi/2))
                cyl((ax+s*.183,hub,.632),.286,.059,BLUE,12,ry(pi/2))
                cyl((ax+s*.237,hub,.632),.132,.057,BELL,8,ry(pi/2))
            box((wall,foot,.834),(.457,4.713,.259),DRAB)
            box((wall,foot,1.102),(.327,7.608,.119),NICKEL)
            for j in range(3):
                box((wall+.171*s,foot+j-1.,.729),(.122,.474,.273),PINE)
            # Interiors: running counter with ceramic serving dishes and
            # small tin cups. Tiny objects are set back from the runner.
            count=X+s*1.539
            box((count,foot,2.149),(.861,5.987,.066),LARCH)
            for nxt in (-2.191,0.,2.191):
                y=foot+nxt
                for i,c in enumerate((PEACOCK,CLAY,BLUE)):
                    box((count-.424*s,y+.02+i*.063,1.71),(.042,.022,.783),c)
                if (s>0)==(t>0):
                    cyl((count,y,2.198),.22,.044,CHALK,14)
                    cyl((count,y,2.222),.173,.013,SIENNA,14)
                    box((count-.197*s,y+.3,2.199),(.259,.021,.024),BELL)
                    box((count-.197*s,y+.361,2.199),(.259,.021,.024),BELL)
                else:
                    lathe((count,y,2.182),[(0,.122),(.082,.147),(.144,.189)],MILK,12)
                    cyl((count,y,2.328),.142,.008,'975239',12)
                if nxt==0.:
                    cyl((count+.088*s,y+.50,2.249),.091,.149,PEACOCK,9)
                    ring((count+.088*s,y+.50,2.333),.091,.021,.016,BELL,9)
                pole((count,y,4.418),(count,y,4.026),.025,DRAB)
                lathe((count,y,3.838),[(0.,.221),(.064,.199),(.163,.084),(.224,.068)],BELL,9)
                cyl((count,y,3.816),.138,.08,SUN,9)
    for s in S:
        yaw=s*pi/2
        block('Header',(X+2.012*s,146.,4.124),(.215,3.776,.662),PINE)
        bent_sign(X+2.159*s,146.,4.125,3.449,.555,'车 工 街   ◆   夜 班',PINE,yaw,CHALK)
        for t in S:
            box((X+2.052*s,146.+t*1.809,2.687),(.233,.127,3.106),BELL)
            # Caged carriage lamp; a bare emitting panel looked flat
            # at the camera distance of a passenger in the aisle.
            v=(X+1.73*s,146.+t*1.83,2.958)
            cyl(v,.166,.334,SUN,10)
            for u in S:
                cyl((v[0],v[1],v[2]+.18*u),.199,.075,PINE,12)
                cyl((v[0],v[1],v[2]+.129*u),.181,.029,BELL,12)
            for j in range(6):
                a=j*pi/3
                box((v[0]+.173*cos(a),v[1]+.173*sin(a),v[2]),(.03,.03,.329),COPPER)
            pole((v[0],v[1],3.073),(v[0],v[1],3.873),.026,NICKEL)
    box((X,146.,4.444),(.197,2.523,.042),HALO)
    for i in (-.906,.906):box((X+i,146.,1.152),(.044,18.957,.012),BELL)
    finish()

def signs():
    new('RailDiner_RoofShift',(X,146.,DECK))
    for s in S:
        x=X+s*2.098
        beam((x,139.98,DECK+.057),(x,142.516,DECK+2.344),.095,PEACOCK)
        beam((x,145.467,DECK+.057),(x,142.68,DECK+2.344),.096,PEACOCK)
        for n in range(7):
            box((x,141.81+n*.258,DECK+.046),(.193,.131,.027),TANGERINE)
        edge((X+1.371*s,139.037,DECK+.016),(X+1.371*s,141.978,DECK+.016))
        for y in (137.87,153.816):
            box((X+s*2.011,y,DECK+.048),(.161,.476,.088),SEA)
        box((X+s*1.834,142.65,DECK+2.061),(.411,.462,1.058),SIENNA)
    bent_sign(X,142.4,DECK+2.019,3.469,.871,'低  桥      ↑      风  井',BLUE,0,HALO)
    bent_sign(X,142.899,DECK+2.019,3.469,.871,'低  桥      ↑      北  环',BLUE,pi,CHALK)
    box((X,142.65,DECK+1.319),(4.229,.441,.078),WARM)
    wing(X,153.73,DECK+.01)
    edge((X-2.06,155.61,DECK+.044),(X+2.06,155.61,DECK+.044),TANGERINE)
    # Tram inlet on the inner face of the public arcade.
    block('Nameplate',(-132.,131.095,8.245),(9.212,.272,1.997),PINE)
    for x in (-136.02,-127.98):
        pole((x,131.044,9.23),(x,131.044,9.671),.085,BELL)
        box((x,130.931,8.246),(.693,.177,1.793),SIENNA)
        box((x,131.237,8.246),(.693,.123,1.793),SIENNA)
    letters((-132.,130.939,8.246),'西 北 口   ·   车 工 街 ↑',6.915,1.091,HALO)
    letters((-132.,131.243,8.246),'北 环    ／    车 站',6.915,.941,HALO,pi)
    # The southern sign is also readable *before* going under the bridge.
    block('Nameplate',(-132.,122.932,8.31),(8.994,.31,1.796),BORDEAUX)
    letters((-132.,122.751,8.31),'夜班餐车   ·   车工街 ↑',8.46,1.145,HALO)
    for x in (-135.68,-128.32):
        box((x,122.994,9.344),(.22,.199,.456),BELL)
    finish()
    new('RailDiner_Materials',(-124.2,166.,4.6))
    for i,h in enumerate(PLATES):
        x=-115.18-2.4*i
        for s in S:
            y=166.032+s*1.66
            for f in S:box((x+.976*f,y,h*.5),(.121,.056,h),PINE)
            for level in range(int(h//1.8)+1):
                base=level*1.8+.059
                if base>=h-.17:continue
                box((x,y,base),(2.4,.081,.111),BELL)
                if h-base>.86:
                    beam((x-.946,y,base),(x+.946,y,min(base+1.76,h-.092)),.069,PEACOCK)
        box((x,166.032,h-.19),(2.422,3.404,.152),PINE)
        for s in S:
            box((x+.94*s,166.032,h+.019),(.11,2.735,.022),STRAW)
    bent_sign(-122.35,167.786,3.316,4.551,1.101,'检 修 箱    →',PINE,pi,HALO)
    bent_sign(-122.35,164.277,3.316,4.555,1.101,'←    检 修 箱',PINE,0,HALO)
    bent_sign(-132.,170.866,1.875,2.966,.532,'← 回梯   ／   检修箱 →',BLUE,0,HALO)
    for direction in S:
        for i in range(5):
            x=-132.+direction*(2.131+i*2.108)
            line((x,168.912,.031),(x+.473*direction,169.302,.031),.106,PEACOCK if direction<0 else SIENNA)
            line((x,169.691,.031),(x+.473*direction,169.302,.033),.106,PEACOCK if direction<0 else SIENNA)
    for i in range(5):
        x=-116.6+2.3*i
        line((x,168.89,.033),(x-.717,169.29,.033),.091,BELL)
        line((x,169.69,.033),(x-.717,169.29,.033),.091,BELL)
    finish()
    new('RailDiner_LongWay',(-144.12,154.,4.))
    for x in (-142.687,-145.552):
        box((x,143.584,DECK+.025),(.1,13.89,.022),PEACOCK)
        box((x,145.912,DECK-.412),(.14,13.966,.183),BELL)
        for n in (138.13,149.43):
            beam((x,n+1.133,DECK-.479),(-144.12,n,2.996),.095,DRAB)
            beam((x,n-1.133,DECK-.479),(-144.12,n,2.996),.095,DRAB)
    # Wayfinding: indicate both public access and service-only crossing.
    for y in (138.13,149.43):
        for x in (-142.119,-134.92):
            for a in (-1,1):
                box((x,y+a*1.301,DECK+.044),(.211,.219,.061),HALO)
        bent_sign(-138.76,y+1.614,4.027,4.901,.791,'车顶   ←    风井' if y>140 else '车顶   ←    低梁',BLUE,pi,CHALK)
        bent_sign(-138.76,y-1.614,4.027,4.901,.791,'车 顶    →',BLUE,0,CHALK)
    # A route sign sits below the *level* deck, not half-buried in the
    # slope. The landing edge and lower corner markings are the way up.
    bent_sign(-145.861,148.115,3.663,4.136,.718,'←   车 顶 回 梯',PINE,-pi*.5,HALO)
    bent_sign(-142.381,148.115,3.663,4.136,.718,'车 顶 回 梯   →',PINE,pi*.5,HALO)
    for y in (163.475,162.55,161.624):
        for s in S:
            line((-144.12+s*.616,y,(164.-y)*DECK/13.+.067),(-144.12,y-.431,(164.-y+.431)*DECK/13.+.067),.136,STRAW)
    # There is still room to duck under the stairs. Keep this entire
    # undercroft physically open, and mark the full-height approaches.
    for s in S:
        for i in range(3):
            x=-144.12+s*(.47+.63*i)
            for t in S:line((x,155.01+t*.258,.037),(x+.26*s,155.01,.038),.091,BELL)
    for s in S:
        edge((-144.12+1.53*s,164.0,.037),(-144.12+1.53*s,151.0,4.803),PEACOCK)
    finish()
    new('RailDiner_Boiler',(X,FAN_N,0.))
    thermostat(X,FAN_N,.022,1.521)
    for j in range(10):
        a=tau*j/10
        xx=X+2.65*cos(a);yy=FAN_N+2.65*sin(a)
        box((xx,yy,.036),(.33,.139,.019),WARM,rz(a))
    for x in (-129.218,-134.783):
        cast_post(x,160.93,6.931,0,.151,PEACOCK)
        for h in (3.,4.8,6.6):
            ring((x,160.93,h),.242,.115,.116,BELL,10)
            cyl((x,160.93,h+.119),.176,.082,SEA,10)
    bent_sign(X,163.895,LEDGE-.365,6.571,.72,'借 风 上 台   ／   攀 上 北 楼',PINE,0,HALO)
    edge((-135.31,164.037,LEDGE+.042),(-126.194,164.037,LEDGE+.042))
    edge((-135.31,168.036,LEDGE+.042),(-126.194,168.036,LEDGE+.042))
    edge((-135.709,171.113,12.039),(-128.292,171.113,12.039))
    bent_sign(-132.,170.827,11.353,6.288,.77,'抓 边   ↑   送 热 饭',BORDEAUX,0,HALO)
    for x in (-134.811,-129.193):
        box((x,170.793,11.971),(.452,.191,.071),SEA)
    finish()

def cable():
    # The cable and trolley share an exact world-space centre line.
    new('RailDiner_HotWire',CART_START)
    for i in (0.,-.131):
        dz=V((0.,0.,i))
        pole(CART_START+dz,CART_END+dz,.036,PINE if i==0. else BELL)
    for p in (CART_START,CART_END):
        box(p+V((0.,0.,.16)),(.158,.442,.25),BELL)
        cyl(p,.248,.144,PEACOCK,16,ry(pi/2))
        cyl(p,.173,.197,BELL,12,ry(pi/2))
        for s in S:
            box(p+V((s*.136,0.,.096)),(.043,.094,.311),BLUE)
            cyl(p+V((s*.158,0.,0.)),.036,.094,NICKEL,8,ry(pi/2))
    for x in (-134.285,-129.716):
        box((x,176.288,14.719),(.235,.436,.296),BELL)
    finish()
    p=CART_START
    new('Moving_HotMeal',p)
    for side in S:
        hh=.4*side
        cyl(p+V((0.,hh,hh*.28)),.133,.11,BELL,12,ry(pi/2))
        box(p+V((0,hh,-.32)),(.164,.093,.81+.5*hh),PEACOCK)
        box(p+V((0,hh,-.789)),(1.24,.142,.112),BELL)
        for k in S:
            box(p+V((.572*k,hh,-1.229)),(.055,.123,.823),PINE)
    box(p+V((0,0,-1.649)),(1.25,1.12,.122),BLUE,b=.025)
    box(p+V((0,0,-.914)),(1.35,1.18,.152),CLAY,b=.048)
    for i in (0,1,2):
        cyl(p+V((0,0,-1.483+i*.205)),.492,.211,LARCH,16)
        cyl(p+V((0,0,-1.392+i*.205)),.515,.063,BELL,16)
    for k in S:
        box(p+V((k*.485,0,-1.304)),(.146,.239,.648),BORDEAUX)
        box(p+V((0,k*.556,-1.289)),(.597,.031,.53),BORDEAUX)
        letters(p+V((0,k*.581,-1.289)),'饭',.431,.416,HALO,pi if k>0 else 0)
        box(p+V((k*.662,0,-.924)),(.16,.813,.074),SUN)
    finish()
    for tag,text,base,c in [('Idle','夜  班   ／   等  餐',BLUE,CHALK),('Ready','已  接  单   ↑  攀  上  来',PEACOCK,HALO),('Served','热  饭  到  了',BORDEAUX,SUN)]:
        new('Moving_Meal'+tag,(-132.,176.30,15.22))
        bent_sign(-132.,176.091,15.221,4.672,.919,text,base,0,c)
        bent_sign(-132.,176.516,15.221,4.672,.919,text,base,pi,c)
        finish()

def build():
    hull()
    footpaths()
    workshop()
    bodywork()
    signs()
    cable()
    lunch_counter()
    rooftop_table()

def lunch_counter():
    """The standing cook's marker is at (-128.6,135.3). No stanchion,
    display board or tall crock stacks within their talking radius."""
    new('RailDiner_HotCounter',(-127.93,136.73,1.26))
    x=-127.991
    for s in S:
        xx=x+s*1.511
        cast_post(xx,136.72,3.313,0.,.099,PINE)
        box((xx,136.72,3.363),(.308,.273,.193),BELL)
        beam((xx,136.72,2.749),(xx,136.04,3.254),.069,BLUE)
    block('Header',(x,136.078,3.348),(3.377,1.66,.183),CLAY)
    for j in range(7):
        xx=x+(j-3)*.459
        box((xx,136.075,3.449),(.466,1.681,.03),CANVAS if j%2 else SIENNA)
        box((xx,135.279,3.036),(.44,.107,.537 if j%2 else .625),CANVAS if j%2 else SIENNA)
    block('Header',(x,135.279,3.011),(3.147,.102,.487),SIENNA)
    bent_sign(x,135.107,3.074,2.322,.616,'夜 班 饭 口',BORDEAUX,0,HALO)
    block('Counter',(x,136.747,.52),(2.921,.688,1.04),PINE)
    box((x,136.747,1.057),(3.095,.749,.064),LARCH)
    box((x,136.351,.876),(2.859,.055,.122),BELL)
    for i in range(3):
        xx=x+(i-1)*.799
        for n in range((1,2,1)[i]):
            cyl((xx,136.718,1.22+.257*n),.277,.258,LARCH,14)
            cyl((xx,136.718,1.334+.257*n),.29,.042,BELL,14)
        cyl((xx,136.718,1.38+(.257 if i==1 else 0)),.291,.072,BORDEAUX,14)
    for xx in [x-1.221,x+1.221]:
        pole((xx,136.653,3.224),(xx,136.653,2.948),.021,NICKEL)
        cyl((xx,136.653,2.739),.117,.398,SUN,12)
    finish()

def rooftop_table():
    """Four enamel bowls. One has two eggs; return to the cook to find
    out why. The settings wait for the basket, not an abstract trigger."""
    section('25 / One more for the late shift')
    x=-136.57; y=174.08; z=13.012
    new('RailDiner_Mess',(x,y,12.))
    # Under the actual cable. Flat top is flush to the final setting;
    # runner may vault the side or use the full clear lane to the east.
    block('MealTable',(x,y,12.506),(1.18,3.08,1.012),PINE)
    for s in S:
        ex=x+s*.59
        for i in range(4):
            ny=y+(i-1.5)*.748
            box((ex,ny,12.54),(.034,.717,.76),PEACOCK)
            box((ex+s*.022,ny,12.754),(.074,.211,.046),BELL)
        box((ex,y,12.931),(.096,3.07,.081),BELL)
    box((x,y,z-.02),(1.285,3.121,.066),LARCH,b=.024)
    box((x,y,z+.021),(1.027,2.974,.013),BORDEAUX)
    for j in range(4):
        ny=y+(j-1.5)*.728
        box((x,ny,z+.035),(.786,.634,.016),VARNISH)
        box((x+.354,ny,z+.043),(.047,.633,.009),BELL)
        for k in S:
            box((x+.296+.028*k,ny,z+.062),(.02,.467,.022),CREAM,rz(-k*.03))
    finish()
    new('Moving_MealBowls',(x,y,z))
    for j in range(4):
        u=x-.045; v=y+(j-1.5)*.728; h=z+.047
        lathe((u,v,h),[(0,.123),(.036,.123),(.047,.171),(.11,.224),(.192,.252)],CHALK,20)
        ring((u,v,h+.15),.251,.014,.032,PEACOCK,20)
        ring((u,v,h+.194),.262,.019,.018,BLUE,20)
        lathe((u,v,h+.193),[(0,.242),(.022,.21),(.036,.174)],'b67743',18)
        for i in range(10):
            a=tau*i/10+j*.35
            box((u+.193*cos(a),v+.193*sin(a),h+.216),(.045,.034,.027),'5f9446' if i%3 else 'fabb76',rz(a*2.))
        for off in ((-.101,.101) if j==1 else (0.,)):
            p=(u+off*.2,v+off,h+.229)
            lathe(p,[(0,.09),(.013,.112),(.025,.103)],'fff8d6',13)
            lathe((p[0],p[1],p[2]+.022),[(0,.058),(.022,.056),(.043,.033)],'fca113',11)
    finish()
