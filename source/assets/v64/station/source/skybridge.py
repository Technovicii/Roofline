"""Upper interchanges, weather transmitter and pneumatic dispatch."""
from ring_kit import *
def loop():
    section('04 / North ring')
    new('NorthApproach',(0,96,7))
    ramp((0,68.,0),(0,93.,9.36),7.1,OLD,BLUE,True)
    deck(0,98.,9.36,7.1,10.,OLD)
    edge((3.55,103,9.36),(-3.55,103,9.36))
    deck(0,115.5,10.25,7.1,15.,OLD)
    edge((-3.55,108.,10.25),(3.55,108.,10.25))
    for y,h in [(93.5,8.81),(101.83,8.81),(109.,9.7),(121.,9.7)]:
        for x in [-2.91,2.91]:cast_post(x,y,h,0,.343)
    for y in (78.,87.):
        for x in [-2.96,2.96]:cast_post(x,y,(y-68.)*.3744-.324,0,.343)
    for x in (-5.,5.):cast_post(x,70.,7.621,0,.344)
    block('HallSign',(0,70.,6.78),(10.78,.629,1.71),PINE)
    letters((0,69.67,6.8),'北环天桥   ／   风塔',9.98,1.12,HALO)
    deck(-9.,100.,6.65,10.9,6.,OLD,BLUE)
    deck(-16.45,100.,8.36,4.,6.,TAUPE,BLUE)
    ramp((-16.45,81.,0),(-16.45,97.,8.36),4.,TAUPE,BLUE,True)
    for i in S:cast_post(-16.45+i*1.52,101.25,7.81,0,.291)
    ramp((-8.75,100.,6.65),(-3.55,100.,9.36),4.,TAUPE,BLUE)
    finish()
    for i in range(8):
        x=-154.+i*44
        new('NorthLink_%02d'%i,(x,127.,10.25))
        deck(x,127.,10.25,44.,8.,OLD,DRAB,.98)
        for k in S:
            xx=x+10.*k
            cast_post(xx,127.,9.27,0,.94,DRAB)
            for side in S:
                beam((xx,127.,6.4),(xx,127.+3.41*side,9.27),.741,DRAB)
                box((xx,127.+3.948*side,9.487),(7.11,.169,.134),HALO)
            box((x,127.+k*3.547,10.273),(43.98,.21,.018),MINT)
            for j in range(10):box((x-19.+4.2*j,127.+k*3.183,10.269),(.81,.11,.018),CHALK)
        if i in (0,7):
            ramp((x,158.,0.),(x,131.,10.25),5.6,OLD,BLUE,True)
            deck(x,118.5,10.25,7.,9.,OLD)
            for u in S:cast_post(x+2.81*u,116.5,9.7,0,.32)
        elif i in (1,6):ramp((x,160.,0),(x,131.,10.25),4.96,TAUPE,DRAB)
        finish()
    new('NorthSignal',(46.,127.,11.))
    landing(48.,127.,10.25,1.57)
    for x in (44.5,51.5):
        for y in (123.46,130.54):
            cast_post(x,y,5.1,10.25,.222,BLUE)
            cyl((x,y,15.38),.306,.677,HALO,12)
    block('Nameplate',(48.,123.53,14.78),(7.08,.39,1.5),PINE)
    letters((48.,123.29,14.78),'北 环   •   灯 闸',6.62,.88,HALO)
    finish()
    new('NorthDeck',(0,127.,18.7))
    deck(0,127.,18.7,21.,15.,OLD,PEACOCK,.742)
    for u in S:
        ramp((39.5*u,127.,10.25),(10.5*u,127.,18.7),4.92,OLD,PEACOCK,True)
        for v in S:
            cast_post(9.16*u,127.+6.*v,17.958,0,.462)
            pole((u*9.16,127.+6.*v,18.721),(u*9.16,127.+6.*v,20.15),.066,BLUE)
            cyl((u*9.16,127.+6.*v,20.428),.142,.619,HALO,12)
    for radius,m in [(3.84,BELL),(3.526,BLUE),(2.977,BELL),(2.41,STRAW)]:
        ring((0.,126.18,18.735),radius,.123,.016,m,44)
    for j in range(24):
        a=j*pi/12
        box((3.21*cos(a),126.18+3.21*sin(a),18.753),(.431 if j%3==0 else .217,.079,.019),PEACOCK,rz(a))
    for y in [120.61,121.17]:box((0,y,18.736),(6.,.127,.031),WARM)
    finish()
    new('NorthFlight',(-6.,150.,19.))
    ramp((-6.,134.5,18.7),(-6.,144.,23.6),5.61,OLD,PINE)
    deck(-6.,149.,23.6,5.61,10.,'p858987',BLUE)
    for i in S:
        for y in [145.,153.]:cast_post(-6.+i*2.37,y,23.05,0,.325,BLUE)
    wing(-6.,152.26,23.6,r=1.18)
    edge((-3.195,154.,23.6),(-8.805,154.,23.6),TANGERINE)
    deck(0.,165.,10.71,24.,22.,TAUPE,DRAB)
    for x in [-11.5,11.5]:
        for y in [155.1,174.9]:cast_post(x,y,10.16,0,.397,BLUE)
    thermostat(-2.58,164.,10.71,3.267)
    ramp((8.,154.,10.71),(8.,134.5,18.7),4.51,OLD,BLUE,True)
    ramp((-8.,199.,0.),(-8.,176.,10.71),4.772,OLD,DRAB,True)
    ramp((10.,199.,0.),(10.,176.,10.71),4.,OLD,DRAB,True)
    finish()
    new('NorthBeacon',(2.,183.,23.6))
    deck(2.,183.,23.6,5.6,10.,'p6a898a',BLUE,1.64,'AirReceiver')
    edge((-.8,178.,23.6),(4.8,178.,23.6))
    landing(2.,184.,23.6,1.52,SKY)
    for x in (-.23,4.23):
        for y in (181.,187.):
            cast_post(x,y,21.96,0,.337,DRAB)
            for k in range(4):
                h=5.42*k;v=x if k%2 else 4.-x
                beam((v,y,h+.21),(4.-v,y,h+5.33),.189,PEACOCK)
    for x in (-3.9,7.9):
        cast_post(x,189.,36.,0,.72,'m577489')
        beam((x,189.,19.),(2.,189.,23.601),.56,PEACOCK)
        cyl((x,189.,36.3),.73,1.08,SUN,12)
        for i in range(4):ring((x,189.,34.-i*1.75),.916,.321,.43,STRAW,14)
    block('Mast',(2.,189.,31.2),(12.,1.124,2.13),'m347784')
    letters((2.,188.357,31.21),'风   塔     •     北',10.29,1.49,HALO)
    for i in range(7):ring((2.,189.,39.5),5.59,.227,.331,BELL if i%2 else PEACOCK,36,rz(pi*i/7)@rx(pi/2.))
    pole((2.,189.,32.14),(2.,189.,47.),.312,BLUE)
    cyl((2.,189.,32.53),.952,.493,BELL,12)
    for h in [35.83,39.49,43.15]:ring((2.,189.,h),4.133 if abs(h-39.49)>1 else 5.78,.328,.144,HALO,36)
    cyl((2.,189.,47.35),.447,.96,SIGNAL,16)
    finish()

def rails():
    section('05 / Upper transit')
    for i in range(5):
        x=-244.+122.*i
        new('Skyway_%d'%i,(x,228.,16.))
        box((x,228.,15.22),(122.,6.51,1.56),OLD)
        for v in S:
            box((x,228.+v*.922,16.032),(122.,.116,.092),DRAB)
            box((x,228.+v*2.98,16.419),(122.,.107,.058),PEACOCK)
            for j in range(23):box((x-58.35+5.296*j,228.+v*2.98,16.28),(.092,.086,.342),DRAB)
        box((x,228.,21.677),(122.,.058,.064),DRAB)
        for v in S:
            box((x,228.+v*3.1,16.),(122.,.29,.55),DRAB)
            box((x,228.+v*3.25,15.61),(122.,.132,.17),HALO)
        for j in [-1,0,1]:
            xx=x+(122./3)*j
            box((xx,228.,-1.47),(1.78,2.12,32.),BAY)
            box((xx,228.,-2.13),(4.12,4.21,7.15),SLATE)
            box((xx,228.,1.242),(4.53,4.59,.63),BAY)
            for s in S:
                beam((xx,228.,7.),(xx+9.*s,228.,14.7),1.04,BAY)
                pole((xx,228.+s*2.71,16.),(xx,228.+s*2.71,22.27),.142,BLUE)
            beam((xx,225.29,22.32),(xx,230.71,22.32),.18,BLUE)
            hangers=span((xx-122./3,228.,22.27),(xx,228.,22.27),.414,.048,INK,7)
            for pt in hangers[:-1]:pole(pt,(pt.x,228.,21.681),.028,DRAB,5)
        # The through line is seven metres above the local: even if a
        # local arrives during the dispatch trial its roof cannot obscure the
        # express. Both rails carry a contact wire under the gantries.
        box((x,238.68,22.42),(122.,12.17,1.16),BAY)
        for u in S:
            for v in S:box((x,238.68+3.13*u+.96*v,23.034),(122.,.114,.075),DRAB)
            box((x,238.68+5.957*u,22.916),(122.,.286,.313),PINE)
            box((x,238.68+6.106*u,22.541),(122.,.106,.194),BELL)
            box((x,238.68+3.13*u,28.677),(122.,.059,.071),DRAB)
        for v in range(3):
            xx=x+122.*(v-1.)/3
            box((xx,238.68,6.75),(2.152,5.56,30.41),BAY)
            box((xx,238.68,-1.88),(4.58,7.41,4.95),SLATE)
            box((xx,238.68,20.928),(8.357,12.256,1.93),OLD)
            for s in S:
                beam((xx,238.68,9.87),(xx+s*12.,238.68,21.889),.991,BAY)
                box((xx,238.68+s*5.91,26.151),(.283,.251,6.321),BLUE)
                beam((xx,238.68+s*5.91,27.2),(xx,238.68+s*3.993,29.25),.176,PEACOCK)
            box((xx,238.68,29.293),(.323,12.26,.24),BLUE)
            for s in S:cyl((xx,238.68+3.13*s,29.016),.115,.611,BELL,7)
        finish()
    # Geometric line-up, exactly centred over the posted crossing.
    new("FastSemaphores",(95.,238.68,27.1))
    for s in S:
        box((95.,238.68+s*5.941,27.023),(.245,.287,8.172),PEACOCK)
        for z in (23.77,26.811,30.392):box((95.,238.68+s*5.941,z),(.341,.364,.187),BELL)
    box((95.,238.68,31.101),(.216,12.125,.197),PEACOCK)
    box((95.,232.568,30.464),(3.003,.371,2.829),BLUE,b=.088)
    for v in S:
        beam((95.+1.094*v,232.21,31.139),(95.,232.21,29.678),.205,SUN)
        beam((95.+.819*v,232.427,21.925),(95.,232.427,22.733),.174,SUN)
        beam((95.+1.203*v,232.48,30.849),(95.+4.016*v,232.66,23.13),.163,PEACOCK)
    beam((93.97,232.207,31.073),(96.03,232.207,31.073),.191,SUN)
    finish()
def bell_exchange():
    section('19 / Night post')
    new('BellTrestles',(61.,142.,10.))
    ramp((53.5,148.,8.8),(60.5,148.,11.9),4.23,'p708b87',BLUE,True)
    for i in S:
        beam((53.5,148+i*1.451,6.01),(60.5,148+i*1.451,11.369),.272,PINE)
        beam((60.5,148+i*1.451,7.83),(53.5,148+i*1.451,8.1),.231,BLUE)
    bent_sign(57.,145.936,9.16,4.93,.84,'报站铃  →',PINE,0,HALO)
    edge((83.5,152.5,11.9),(83.5,143.5,11.9));edge((88.5,143.5,10.1),(88.5,152.5,10.1))
    for s in S:
        for k in range(3):
            line((78.+k*.97,148+.61*s,11.956),(78.47+k*.97,148.,11.956),.113,BELL)
            line((95.+s*.522,153.+k*.911,10.149),(95.,153.37+k*.911,10.149),.131,BELL)
    finish()
    new('BellRescue',(68.,175.,9.))
    footbridge((53.5,176.,7.2),(59.,176.,8.5),3.976,LARCH,DRAB)
    ramp((77.,176.,8.5),(82.5,176.,12.),3.979,LARCH,DRAB,True)
    bent_sign(43.,189.142,5.94,8.2,1.215,'43   值 班 站 房',PINE,pi,CHALK)
    bent_sign(95.,166.307,10.213,8.31,1.43,'北环  •  报站铃',CLAY,0,HALO)
    floorbox('Transfer',95.,162.,5.3,4.7,0.,11.96,'pb98462')
    for s in S:
        box((95+s*2.4,162.,5.801),(.333,4.78,11.602),DRAB)
        box((95+s*2.462,162.,11.54),(.253,4.93,.291),BELL)
    for i in range(11):box((95.,159.596,.43+i*.95),(4.341,.121,.145),BELL)
    edge((92.35,159.65,11.96),(97.65,159.65,11.96));edge((92.35,164.35,11.96),(97.65,164.35,11.96))
    finish()
    new('BellBracket',(95.,182.,12.))
    for s in S:
        x=95+s*3.521
        cast_post(x,184.2,4.343,12.,.186,PINE)
        box((x,184.2,15.83),(.548,.566,1.113),BLUE,b=.03)
        for z in [15.21,16.45]:box((x,184.2,z),(.683,.673,.103),BELL)
        if s==1:
            x2=x-.681
            beam((x+.313,184.2,16.479),(x-1.339,184.2,16.479),.142,BELL)
            lathe((x2,184.2,15.306),[(0,.549),(.109,.532),(.31,.383),(.79,.248),(.95,.16),(1.078,.072)],BELL,19)
            ring((x2,184.2,15.314),.56,.083,.11,STRAW,19)
            pole((x2,184.2,14.383),(x2,184.2,15.42),.03,COPPER)
            cyl((x2,184.2,14.32),.122,.327,SIENNA,8)
    for j in (0,1):ring((95.,182.,12.046),2.08+.173*j,.08,.019,BELL if j else WARM,28)
    for j in range(7):box((95.+(j-3)*.48,186.31,12.034),(.193,.371,.043),CANVAS)
    finish()
    for mode,m in [('Clear',SEA),('Idle',SUN)]:
        new('Moving_Bell'+mode,(95.,184.,15.))
        for s in S:
            x=95+s*3.521
            cyl((x,183.884,15.817),.229,.102,m,10,rx(pi/2))
            box((x,184.2,16.601),(.361,.372,.225),m)
            box((95.+s*1.928,182.,12.058),(.172,1.709,.024),m)
        finish()
