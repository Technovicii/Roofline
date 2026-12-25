"""Parcels and tea. Distinct lines via the interior and the raised service path."""
from ring_kit import *
def garden():
    section('06 | Tea platforms')
    new('SteppedGarden',(-111,-109,5))
    ramp((-111,-83,0),(-111,-101,5.6),5.6,LARCH,CLAY,True)
    deck(-111,-108,5.6,8,14,LARCH,BORDEAUX)
    deck(-111,-122.75,5.6,10,7.5,LARCH,CLAY)
    flat(-111,-132.25,12,11.5,7.35,'cca9a67',CLAY,tag='Teahouse')
    for y in (-114.83,-119.17):
        edge((-114.77,y,5.617),(-107.23,y,5.617))
    edge((-115.82,-126.58,7.37),(-106.18,-126.58,7.37))
    landing(-111,-131.1,7.35,1.5)
    for s in S:
        for y in (-102.1,-113.9,-120.3,-125.6):cast_post(-111+s*3.53,y,5.05,r=.302,mat=CLAY)
        for y in (-103.6,-111):bench(-111+s*2.43,y,5.6,-s*pi/2)
    for side in S:
        x=-111+16.566*side
        for k in range(5):
            yy=-89.31-5.87*k
            transom(x,yy,2.367,4.76,2.361,rz(-pi/2*side),CLAY,'g886a52',True)
            box((x-.233*side,yy,4.056),(.549,5.249,.232),BORDEAUX)
            box((x-.508*side,yy,4.052),(.044,5.218,.048),BELL)
            for t in S:
                box((x-.151*side,yy+t*2.383,2.084),(.207,.129,4.106),VARNISH)
            if not k%2:
                box((x-.312*side,yy,3.677),(.04,1.598,.109),WARM)
    finish()
    for i,s in enumerate(S):
        x=-111+s*9
        new('TeaPavilion_'+str(i),(x,-123,3.8))
        deck(x,-123.36,7.63,6.65,5.7,'p984844',CLAY,.43)
        for a in (12.,6.08):
            for y in (-125.71,-120.9):cast_post(-111+s*a,y,7.2,r=.259,mat=CLAY)
        for j in range(3):
            xx=x+s*(j-1)*1.5
            block('TeaService',(xx,-123.24,.452),(1.47,1.23,.904),LARCH,b=.03)
            for k in S:
                lathe((xx+.36*k,-123.17,.904),[(0,.047),(.022,.051),(.091,.101),(.115,.103),(.115,.096),(.094,.096)],MILK,12)
                cyl((xx+.36*k,-123.17,1.0),.094,.003,BELL)
                box((xx,-123.24+.614*k,.184),(1.47,.037,.187),CLAY)
        bent_sign(x,-120.41,6.33,5.65,1.48,"银 杏 茶 社",CLAY,pi,HALO)
        ramp((x+s*17,-123.36,0),(x+s*3.325,-123.36,7.63),4.76,LARCH,CLAY,True)
        for y in (-94,-109):
            xx=-111+s*19.6
            flat(xx,y,6,14.99,6.1,'cc8826a',CLAY,tag='TeaArcade')
            for z in (1.4,4.35):transom(xx,y-7.501,z,5.24,2.,Q,CLAY,MIST)
            ramp((xx+3*s,y,6.1),(xx+s*14.04,y,6.6),4.824,LARCH,CLAY,True)
        deck(-111+40.5*s,-101.6,6.6,13.72,26,LARCH,CLAY)
        for t in S:
            for y in (-90.,-113.):cast_post(-111+40.5*s+t*5.411,y,6.05,r=.38,mat=CLAY)
        finish()
        for j,k in enumerate(S):
            xx=x+1.31*k; y=-122.56
            new('Moving_RedLamp'+str(i*2+j),(xx,y,7.15))
            pole((xx,y,7.2),(xx,y,5.53),.028,BELL)
            lathe((xx,y,5.11),[(-.584,.185),(-.506,.314),(-.238,.435),(.238,.435),(.506,.314),(.584,.185)],VERMILION,12)
            for z in (-.59,-.414,-.191,.191,.414,.59):
                ring((xx,y,5.11+z),.47-.698*z*z,.035,.046,SUN if abs(z)<.5 else BELL,12)
            for a in range(5):pole((xx,y,4.54),(xx+.021*(a-2),y,4.16),.017,BELL)
            finish()

def ginkgo(x,y,h,rng):
    base=V((x,y,0.))
    block('Pot',(x,y,.207),(2.24,2.24,.414),TAUPE,b=.075)
    box((x,y,.422),(1.913,1.913,.034),VARNISH)
    take('Bole',(x,y,h*.307),(.56,.56,h*.614))
    lathe(base,[(.41,.468),(1.58,.247),(h*.521,.174),(h*.861,.057)],VARNISH,7)
    for j in range(10):
        theta=2.39996323*j+rng.uniform(-.231,.231)
        e=V((cos(theta),sin(theta),0))
        span=(.291-j*.019)*h
        fork=base+V((0,0,h*(.279+j*.052)))
        joint=fork+e*span*.716+V((0,0,h*.118))
        crown=joint+e*span*.281+V((0,0,h*.106))
        pole(fork,joint,.077 if j<5 else .051,VARNISH,5)
        pole(joint,crown,.046,VARNISH,5)
        for t in (1,-1):
            pole(joint,crown+V((e[1],-e[0],0.))*t*span*.344,.032,VARNISH,5)
        col=rng.choice(('le3a844','lf0b83b','le79c39','ld76536') if j<6 else ('lf0b83b','lf6ca51','lf1c947'))
        for k in range(5):
            a=theta+k*1.218+rng.uniform(-.25,.25)
            side=V((cos(a),sin(a),0))*h*.149
            up=V((-sin(a)*(.3+k*.21),cos(a)*(.3+k*.21),1.28-k*.213))*h*.121
            p=crown+V((side[1],-side[0],0))*.215
            mesh([p-side-up,p+side-up,p+side+up,p-side+up],[(0,1,2,3)],col)
    for _ in range(17):
        a=rng.random()*tau
        r=rng.uniform(1.55,3.67)
        e=V((cos(a),sin(a),0))
        p=base+e*r+V((0,0,.033))
        mesh([p+V((e[1],-e[0],0))*.113,p+e*.074,p-V((e[1],-e[0],0))*.113,p-e*.081],[(0,1,2,3)],rng.choice((WARM,TANGERINE,SIENNA)))

def foliage():
    section('07 | November')
    rng=random.Random(6164)
    for i,positions in enumerate([
        [(-121,-113.2,12.8),(-100.7,-113.2,12.),(-121,-96.35,9.9),(-100.7,-96.35,9.4)],
        [(-125,-133.8,12.3),(-97,-133.8,13.3),(-109.4,-142.,10.8),(-100.,-144.7,8.42)],
        [(-117.54,6.61,8.3),(-117.54,18.3,10.3),(-117.54,28.23,8.6)],
        [(149.,6.61,8.4),(158.,6.61,10.9),(168.,6.61,11.3)],
        [(82.,-37.,7.2),(74.,-27.88,9.3),(83.,-32.51,9.9)],
        [(29.84,-66.47,8),(36.6,-74.4,9.9),(17.17,-76.,9.7)],
        [(-29.84,-66.47,8),(-36.6,-74.4,9.9),(-17.17,-76.,9.7)],
        [(-152,-14,9.6),(-120,-10,9.7),(-109,-10,8.63)],
        [(-119,-82,10.3),(-140,-82,12),(-103.7,-82,8.4)]]):
        new('GinkgoCrown_%02d'%i,positions[0])
        for x,y,h in positions:ginkgo(x,y,h,rng)
        finish()

def post():
    section("08 | Parcel exchange")
    new('SortingOffice',(80,-76,4))
    ramp((80,-48,0),(80,-69,5.95),6,OLD,PINE,True)
    deck(80,-75.5,5.95,8,13)
    flat(80,-88,8,12,7.96,'c9dbdbe',PEACOCK,tag='PostalHub')
    edge((76.23,-82.1,7.97),(83.77,-82.1,7.97))
    deck(91,-90,7.96,14,5)
    block('PostShutter',(87.,-90.,10.046),(.394,4.62,1.654),PINE)
    for t in S:
        block('Jamb',(87.,-90+t*2.10,9.54),(.678,.423,3.16),BLUE)
        for n in (-81.,-70.31):cast_post(80+3.34*t,n,5.4)
        cast_post(97.,-90+1.8*t,7.41)
    for y in range(9):
        box((86.763,-91.6+y*.4,9.407),(.111,.123,.24),WARM,rx(-.62))
    bent_sign(86.759,-90,10.29,2.46,.885,'低 闸',PINE,-pi/2,HALO)
    edge((97.84,-92.28,7.97),(97.84,-87.72,7.97))
    deck(107,-90,8.18,10,12,TAUPE,PEACOCK)
    for s in S:
        for t in S:cast_post(107+4.32*s,-90+5.35*t,7.63)
    edge((102.08,-92.44,8.19),(102.08,-87.56,8.19))
    flat(106,-105.5,15,19,10.25,'c8dabaf',PEACOCK,tag='PostExchange')
    edge((101.91,-96.09,10.27),(111.71,-96.09,10.27))
    landing(106,-101,10.25,1.65)
    bent_sign(106,-95.89,7.81,6.337,1.472,'云 台  邮 政',PINE,pi)
    ramp((112,-87,8.18),(129,-87,0),4.29,OLD,PEACOCK,True)
    deck(115.5,-112,10.25,4.,6.,'p7e9796',PINE)
    ramp((117.5,-112,10.25),(134.62,-112,3.686),3.651,OLD,PEACOCK,True)
    deck(135.9025,-112,3.686,2.565,3.651,'p7e9796',PINE)
    finish()

def coach(x,n,name):
    """Broad accessible entrance at each end, transverse through-doors."""
    new(name,(x,n,2.41))
    deck(x,n,1.03,10.,28.,'p86959d',PINE,1.03,'Platform')
    for k in S:
        ramp((x,n+k*17.44,0),(x,n+k*14.,1.03),9.98,TAUPE,PINE,True)
        cx=x+k*1.831
        for dz,d in [(-11.43,5.14),(0,10.34),(11.43,5.14)]:
            yy=n+dz
            block('CarriageSide',(cx,yy,2.566),(.174,d,3.072),'cbed3d2')
            for z,h,col in [(1.16,.206,BLUE),(1.49,.39,PEACOCK),(1.81,.128,BELL),(3.76,.356,PINE)]:
                box((cx,yy,z),(.202,d,h),col)
            for i in range(round(d/2.575)):
                dy=yy-d/2+1.28+i*2.575
                box((cx,dy,2.812),(.217,2.104,1.19),BLUE,b=.045)
                box((cx,dy,2.812),(.235,2.,1.079),MIST,b=.049)
                box((cx,dy,2.812),(.237,.051,1.08),BELL)
                box((cx,dy,3.153),(.238,2.,.041),BELL)
            block('Seat',(cx-k*.387,yy,1.257),(.582,d-.338,.454),VARNISH,b=.048)
            box((cx-k*.19,yy,1.661),(.119,d-.338,.442),SIENNA,b=.05)
        for j in S:
            block('DoorTop',(cx,n+j*7.,3.793),(.222,3.681,.621),PINE)
            box((cx,n+j*7.,3.8),(.266,2.76,.079),HALO)
            for t in S:
                box((cx,n+j*7.+1.789*t,2.24),(.247,.11,2.42),STRAW)
            for t in (1.33,4.42):
                pole((x+1.119*k,n+j*t,1.035),(x+1.119*k,n+j*t,4.083),.032,DRAB)
        edge((x+k*4.778,n-13.68,1.032),(x+k*4.778,n+13.68,1.032),STRAW)
        for dz in range(-12,13,3):box((x+.787*k,n+dz,4.077),(.152,2.631,.043),HALO)
    block('CarriageRoof',(x,n,4.256),(4.044,28.02,.308),'p56757a',b=.094)
    for j in S:
        box((x,n+13.992*j,4.272),(3.861,.066,.134),WARM)
        ring((x,n+11.478*j,4.421),.56,.046,.021,STRAW,16)
    finish()

def cargo():
    section('09 | Sleeping train')
    for num,x,n,title,color in [(0,140,-109.,'03    第 三 货 场',PINE),(1,80,-54.,'云 台 邮 政    ／    收 件',BLUE)]:
        new('TicketArch%d'%num,(x,n,4.1))
        for sign in S:
            cx=x+sign*3.538
            cast_post(cx,n,7.021,r=.264,mat=color)
            beam((cx,n,4.78),(cx-sign*1.472,n,6.75),.217,DRAB)
            box((cx,n+.271,3.2),(.155,.041,2.21),BELL)
        block('Header',(x,n,6.918),(8.196,.494,1.402),color)
        letters((x,n+.266,6.924),title,7.3,.812,HALO,pi)
        letters((x,n-.266,6.924),'云台车站   ·   南广场',6.782,.736,CHALK)
        finish()
    new('ParcelLane',(140,-125,3.8))
    ramp((140.,-104.,0),(140.,-128.,11.05),5.61,TAUPE,PINE,True)
    deck(140.,-133.5,11.05,5.61,11.,'p628280',BLUE)
    for t in S:
        for y in (-128.73,-137.91):cast_post(140+t*2.031,y,10.5,r=.31)
    edge((137.526,-138.9,11.07),(142.464,-138.9,11.07))
    finish()
    new('ObservationShed',(147,-156,5.7))
    deck(147,-156,11.18,8.4,26.,'p8a9f9f',BLUE,.67,'CoveredRoof')
    for t in S:
        for y in (-143.91,-155.27,-168.17):
            xx=147+t*3.314
            cast_post(xx,y,9.48,base=1.03,r=.236)
            beam((xx,y,8.824),(xx-1.649*t,y,10.31),.116,DRAB)
        for j in range(6):
            for k in S:
                beam((147+3.603*t,-143.721-j*4.137,9.31+.813*k),(147+3.603*t,-143.721-(j+1)*4.137,9.31-.813*k),.097,PINE)
        box((147+3.614*t,-156,8.473),(.19,25.71,.121),DRAB)
        box((147+3.614*t,-156,8.36),(.17,22.641,.034),HALO)
    edge((142.91,-143.08,11.19),(151.09,-143.08,11.19))
    landing(147,-157.,11.18,1.43)
    bent_sign(147,-142.91,10.07,7.362,1.943,'检 修  ·  南 库',BLUE,pi,HALO)
    # A damaged gutter forms an asymmetric landing lip. It does not
    # shorten the jump; it gives the diagonal run an honest lateral margin.
    deck(142.045,-147.25,11.18,1.51,8.5,'p738f91',BLUE,.481,'LandingLip')
    edge((141.38,-143.027,11.194),(142.781,-143.027,11.194))
    for t in S:
        for j in range(4):
            xx=140.84+j*.187; yy=-135.03-j*.873
            line((xx+t*.734,yy+.316+t*.151,11.079),(xx,yy,11.079),.094,MINT)
    finish()
    new('FreightSteps',(132,-144,3.6))
    # The western re-entry stair ends two grabs below the main start.
    ramp((132.,-154.,0),(132.,-135.,7.3),4.367,OLD,BLUE,True)
    deck(132.,-132.99,7.3,5.23,4.02,'p6f8a8a',PINE,.61)
    deck(135.89,-133.,9.12,2.55,3.91,'p668389',BLUE,.81)
    for xx,h in ((131.,6.69),(135.99,8.31)):
        for yy in (-134.49,-131.5):cast_post(xx,yy,h,0.,.227)
    edge((134.632,-131.19,9.13),(134.632,-134.81,9.13))
    edge((137.218,-131.19,11.06),(137.218,-134.81,11.06))
    bent_sign(132.,-135.122,6.92,5.127,.836,'检 修 返 台  ↑',BLUE,0,CHALK)
    finish()
    coach(147.,-155.,'Sleeper')
    for s in S:
        coach(14.*s,-120,'Tailcar_'+str(s))
        new('SouthernPass_'+str(s),(39.5*s,-120,3.5))
        deck(39.5*s,-122.5,7.,5.2,88.,'p778683',PINE)
        ramp((39.5*s,-61.,0),(39.5*s,-78.5,7.),5.,OLD,PINE,True)
        ramp((39.5*s,-184.,0),(39.5*s,-166.5,7.),5.,OLD,PINE,True)
        for yy in (-81.,-97.,-113.,-129.,-145.,-161.):
            cast_post(39.5*s,yy,6.45,r=.423)
        ramp((19.*s,-120.,1.03),(36.9*s,-120.,7.),4.36,OLD,PINE,True)
        finish()
    for y in (-82.51,-161.89):
        new('TrainCross_'+str(y),(0,y,6.5))
        deck(0.,y,7.,73.8,6.686,LARCH,BLUE)
        for x in (-32.,-23.,-13.,13.,23.,32.):
            cast_post(x,y,6.45)
            if abs(x)!=13:bench(x,y+2.312,7.)
        finish()
    new('GardenTransfer',(0,-111,4))
    ramp((0.,-101.,0),(0.,-85.853,7.),4.8,OLD,PINE,True)
    for s in S:
        deck(4.5*s,-120.,1.03,9.,5.252,LARCH,PINE,.87,'Boarding')
        ramp((14.*s,-137.44,0.),(14.*s,-158.547,7.),4.896,OLD,PINE,True)
    finish()

