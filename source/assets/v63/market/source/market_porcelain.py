"""南窑 · 瓷铃坊 / the bellmaker's court. Author in Blender, metres ENU.
The old covered market is a passage, not a hallway with a front and back
check point. Its rafters open onto a throwing gallery, a split furnace,
the instrument itself and two very different crossings over the canal.
See quays.py for the shared lip, roof, thermal and ramp coordinates.
"""
from quay_art import *
from market_passages import flight_mat
from market_salthall import wear
from quays import POTTERY_FIRST_RAMP
PLUM='852f2a'
HEARTH='c9e5039'
OLD='w744533'
TWILIGHT='24436c'
LAKE='g5faba5'
MILK='f8edc8'
SKY='80b8b3'
BRONZE='mcc7b44'
CORN='ffc464'
APRON='244f60'
RICE='e2d4aa'
SAGE='3d7564'
DARKWOOD='w55392e'

def loggia():
    # Identical survey, order and actual colliders of the old four posts
    # and two counters. The new skylight no longer has false beams over it.
    p=V((135.,-146.,0.));z=7.36
    new('Porcelain_Loggia',p)
    for sx in (-1,1):
        for sy in (-1,1):
            b=p+V((sx*6.42,sy*7.34,0))
            box(b+Z*z*.5,(.492,.492,z),OLD)
            col('HallPost',b+Z*z*.5,(.492,.492,z))
            for h,d,tone in [(.239,.478,TWILIGHT),(.533,.097,BRONZE),(3.28,.065,PLUM),(6.683,.352,CIN),(6.978,.225,BRASS)]:
                box(b+Z*h,(.571,.571,d),tone)
            for side in [X*sx,Y*sy]:
                beam(b+Z*5.89,b-side*1.71+Z*7.133,.172,OLD)
            for j in (-1,1):
                box(b+V((.19*j,sy*.25,3.11)),(.03,.045,4.61),RUS)
        a=p+V((sx*5.76,3.264,0))
        size=(1.17,3.84,.97)
        box(a+Z*.485,size,TWILIGHT)
        col('Stall',a+Z*.485,size)
        box(a+Z*.965,(1.231,3.88,.09),BAM)
        for n in (-1,1):
            box(a+Y*n*1.906+Z*.521,(1.184,.059,.631),SAGE)
        for j in range(7):
            b=a+V((-sx*.595,(j-3)*.528,.512))
            box(b,(.031,.467,.658),HEARTH if j%2 else PLUM)
            box(b-X*sx*.021,(.04,.331,.107),CORN)
    for n in (-153.41,-138.61):
        box(V((135.,n,7.214)),(13.27,.452,.262),PLUM)
        box(V((135.,n,7.038)),(13.59,.483,.119),BRONZE)
    # Cool clay inlaid into the old plaster; the street remains open.
    flat(p+Z*.012,11.24,14.6,'b09378')
    for x in (130.216,137.367):
        flat(V((x,-146.,.023)),.096,14.6,MILK)
    flat(p+V((0,-.471,.026)),13.92,2.21,'9c7a5d')
    for n in (-147.427,-145.541):
        flat(V((135,n,.029)),13.91,.073,'f5d48b')
    finish()

def surface_tag(p,text,w,h,yaw):
    # Reuse the very same milled letters as the vertical workshop plaques.
    # The long flights are choices, identified by the shore rather than keys.
    offset=len(T.verts)
    letters(T.origin,text,w,h,PAP)
    m=rz(yaw)@rx(-pi*.5)
    for k in range(offset,len(T.verts)):T.verts[k]=m@T.verts[k]+p-T.origin

def landing():
    for row in LOTS:
        if row[-1]!='stone':continue
        tag,p,w,d,h,_=row_info(row)
        top=p+Z*h
        internal=tag in ('KilnCore','KilnFire','KilnRoofStem')
        ceramic=tag.startswith('Ceramic') and tag!='CeramicWestStep'
        new('Porcelain_'+tag,p)
        if internal:
            box(p+Z*h*.5,(w,d,h),HEARTH)
            finish()
            continue
        tone=PLUM if tag in ('RainEave','FireHood','FireHoodCrest') else SAGE
        if tag in ('CeramicSouth','FireHoodCrest'):
            from market_firing import ceiling
            ceiling(tag,p,w-.016,d-.016,h,DARKWOOD)
        else:
            box(p+Z*h*.5,(w-.016,d-.016,h),HEARTH if tag=='KilnRise' else DARKWOOD)
        for side in (-1.,1.):
            for loc,length,rot in [(top+X*side*(w*.5-.072),d,rz(pi*.5)),(top+Y*side*(d*.5-.072),w-.219,Q)]:
                box(loc-Z*.147,(length,.153,.173),tone,rot)
                box(loc-Z*.255,(length,.148,.031),BRONZE,rot)
                box(loc-Z*.033,(length,.152,.063),TWILIGHT if ceramic else SKY,rot)
        box(top-Z*.051,(w-.225,d-.225,.102),PLANK if ceramic or tag=='SpinningLoft' else 'wc59058')
        if w>d:n=max(1,round(d/.427));q=Q;span=w
        else:n=max(1,round(w/.427));q=rz(pi/2);span=d
        for i in range(1,n):
            a=top+q@Y*((w if d>=w else d)*(i/n-.5))
            flat(a+Z*.005,span-.244,.022,OLD,q)
        finish()
    # The ascending pottery chute is broader than the body; no entrance rails.
    for i in range(POTTERY_FIRST_RAMP,POTTERY_FIRST_RAMP+2):slope(RAMPS[i],i)
    a=V((135.,-146.,0.));new('Porcelain_Wear',a)
    for x,n,z,heading in [(134.87,-143.,6.11,0.),(134.87,-140.58,7.8,0.),
            (138.65,-139.45,9.61,-pi/2),(125.86,-146.53,6.38,pi/2),(123.,-146.53,8.65,pi/2),
            (132.36,-142.46,15.57,0.),(129.8,-139.65,17.4,pi/2),(127.,-139.65,19.31,pi/2)]:
        wear(V((x,n,z)),rz(heading))
    for x,n,z,hue,heading,label in [
        (135.797,-150.44,13.66,TEA,0.,'东 岛'),
        (125.187,-139.615,19.31,CIN,.621,'纸 伞 行')]:
        p=V((x,n,z))
        flight_mat(p,heading,hue)
        # The lettering lies behind the wing mark in the direction of travel.
        b=p+rz(heading)@V((0,-1.608,.036))
        flat(b,1.718,.393,TWILIGHT,rz(heading))
        surface_tag(b+Z*.012,label,1.441,.297,heading)
    # Two narrow celadon bands in the drying floor below the skylight.
    # They frame the first high handhold even from under the lintel.
    for side in (-1.,1.):
        a=V((134.88+side*1.06,-145.721,4.493))
        flat(a,.085,1.853,JADE)
        for j in (0,1):flat(a+Y*(.77-.134*j)+Z*.007,.102,.061,PAP)
    # Paired blue brackets, not another take-off mark: line up a running
    # grab across the light well onto the bell-chiming deck to the left.
    for side in (-1.,1.):
        p=V((132.974+side*.876,-149.778,13.68))
        flat(p,.113,1.706,JADE)
        for h in [.371,.514,.652]:
            flat(p+V((0,h,.004)),.106,.039,PAP)
        flat(p+X*(-side*.337)+Y*.797,.731,.096,JADE)
    finish()

def post(name,x,n,b,h,w,tone=PLUM):
    a=V((x,n,b))
    box(a+Z*h*.5,(w,w,h),tone)
    col(name,a+Z*h*.5,(w,w,h))
    for z in (.18,h-.212):
        box(a+Z*z,(w+.078,w+.078,.183),BRONZE)
    return a

def frame():
    a=V((135.,-144.,0))
    new('Porcelain_Collar',a)
    # Suspend the two galleries from joists. No floor reaches below
    # 3.85 m here: the south street remains walkable in either direction.
    # The projecting joists support the *underside* of the loft. Do
    # not suspend it inside the spread of a pilot crossing the inlet.
    for x in (128.496,141.42):
        beam(V((x,-150.898,3.735)),V((x,-142.213,3.735)),.243,DARKWOOD)
        for n in (-150.725,-142.368):
            b=V((x,n,3.725))
            pole(b,b+Z*3.607,.061,BRONZE,7)
            for h in (.08,.922,3.332):cyl(b+Z*h,.128,.141,TWILIGHT,8)
    for x in (133.12,136.684):
        b=V((x,-140.7,5.37))
        beam(b,b+V((0,1.7,1.853)),.184,PLUM)
        box(b+V((0,-.904,.176)),(.139,2.522,.191),BRASS)
    for n in (-148.17,-144.98):
        pole(V((123.051,n,3.51)),V((125.71,n,5.753)),.098,OLD,7)
    # Shop valances flank the southern entry, outside its real walk line.
    for side in (-1.,1.):
        for k in range(3):
            p=V((135.+side*(2.987+k*.884),-153.773,6.93))
            piece(p,Q,.833,1.613+k*.211,[GLAZE,BLUE,TEA][k],.079)
        for n in (-153.96,-138.01):
            b=V((135.+side*5.284,n,6.206))
            pole(b,b+Z*.877,.041,TEA,5)
            pearl(b)
    # The sign over the lane reads from both sides. Anchor all three
    # boards to the overhead timber, including when approached on foot.
    for i in (-1.,1.):
        for x,n,h in [(141.91,-140.701+i*1.007,5.502),(135.+i*2.363,-154.041,6.721),
                      (135.+i*1.791,-137.923,6.871)]:
            c=V((x,n,h))
            pole(c,c+Z*(7.324-h),.033,BRONZE,6)
    letters(V((141.818,-140.701,5.154)),'南 窑',2.129,.509,PAP,-pi*.5)
    plaque(V((135.,-154.041,6.203)),'南 窑   ·   瓷 铃 坊',5.66,1.164,TWILIGHT,WHITE)
    plaque(V((135.,-137.923,6.448)),'瓷 铃 坊',4.382,.921,PLUM,WHITE,pi)
    plaque(V((141.91,-140.701,5.154)),'瓷 铃 坊',2.79,.783,TWILIGHT,PAP,pi*.5)
    for i in (-1.,1.):
        # Raise the brow of the east inlet well clear of gliding heads.
        a=V((141.489,-146.5465+i*4.1785,3.765))
        box(a+Z*1.814,(.092,.131,3.645),SKY)
        for h in (.288,1.891,2.494):
            box(a+Z*h,(.101,.151,.112),PAP)
        # The small jade bands stay exactly on the lip of the dry loft.
        e=V((141.902,-146.58+i*1.817,4.47))
        box(e+V((.017,-i*.391,-.119)),(.058,.833,.154),JADE)
        box(e+V((.043,-i*.638,-.119)),(.039,.109,.159),PAP)
    # A maker's mark pressed against the wall above the windward opening.
    # Match the porcelain instrument on the roof: a cobalt diamond and iris.
    p=V((142.103,-146.434,8.628))
    q=ry(pi*.5)
    cyl(p,.631,.064,TWILIGHT,16,q)
    ring(p+X*.041,.624,.061,.037,BRONZE,16,q)
    ring(p+X*.044,.554,.034,.028,MILK,16,q)
    for r,depth,color in [(.56,.043,MILK),(.37,.067,TEA),(.187,.091,CORN)]:
        box(p+X*depth,(.039,r,r),color,rx(pi*.25))
    for side in (-1.,1.):
        for k in range(3):
            c=p+V((-.018,side*(.915+.322*k),0))
            box(c,(.074,.146,.146),CORN if k==0 else SKY,rx(pi*.25))
    finish()
    new('Porcelain_Kiln',V((136.,-152.,7.8)))
    for x,n in [(133.162,-152.654),(137.20,-152.31)]:
        b=V((x,n,7.8))
        lathe(b,[(0.,1.258),(.448,1.291),(1.77,1.263),(2.94,1.18),(3.83,.975),
                 (4.18,.791),(5.082,.789),(5.247,.867)],HEARTH,14)
        col('GlazeKiln',b+Z*1.466,(2.332,2.332,2.93))
        col('PotteryFlue',b+Z*4.085,(1.631,1.631,2.33))
        for h,r in [(.154,1.337),(.62,1.30),(1.746,1.29),(2.88,1.219),(4.369,.841),(5.114,.854)]:
            ring(b+Z*h,r,.111,.113,INK,14)
            ring(b+Z*(h+.056),r+.012,.051,.021,BRASS,14)
        u=trans(b,rz(pi))
        box(u(0,-1.225,1.114),(1.126,.129,1.34),INK,rz(pi),.081)
        for i in range(6):
            box(u(0,-1.298,.613+i*.180),(.931,.019,.055),AMBER)
        for s in (-1.,1.):
            box(u(.422*s,-1.323,1.123),(.057,.063,1.123),BRASS)
        for j in range(14):
            q=rz(tau*(j+.5)/14)
            box(b+q@V((0,-1.128,2.394)),(.326,.183,.16),'cda795a',q)
        beam(b+Z*4.921,b+V((0.,-3.594,5.175)),.291,TWILIGHT)
    for n in (-154.973,-156.991):
        beam(V((132.78,n,12.821)),V((141.87,n,12.821)),.359,DARKWOOD)
    for x in (133.07,137.21,140.34):
        beam(V((x,-153.38,10.637)),V((x,-156.97,12.804)),.242,PLUM)
    for x in (138.62,142.032):
        for i in range(11):
            box(V((x,-153.+1.394*i,8.689)),(.079,1.253,1.283),PLUM)
            box(V((x,-153.+1.394*i,8.693)),(.098,.837,.694),HEARTH)
    finish()

def bell():
    # The tower carries the optional high landing. The bell's interior is
    # hollow, not a solid cylinder. The clapper leaves a full standing aisle.
    p=V((129.98,-139.784,10.383))
    new('Porcelain_ChimingFrame',p)
    for x in (128.486,131.509):
        for n in (-141.833,-137.991):
            b=post('PorcelainTower',x,n,7.8,7.034,.311,DARKWOOD)
            for s in (-1.,1.):
                beam(b+Z*5.647,b+V((s*.952,0.,6.933)),.123,PLUM)
            for h in (2.269,4.92):
                box(b+Z*h,(.36,.36,.163),CORN)
            box(b+Z*6.801,(.489,.489,.287),BRONZE)
    for n in (-141.88,-138.115):
        a=V((128.44,n,12.021))
        beam(a+Z*2.53,a+V((5.666,0,2.53)),.354,TEA)
        beam(a,a+V((-3.535,0,4.432)),.264,OLD)
        beam(a+X*3.056,a+V((5.293,0,2.531)),.244,OLD)
        beam(a+Z*4.024,a+V((-3.446,0,4.233)),.295,TWILIGHT)
    pole(p+Z*3.192,p+Z*4.51,.158,BRONZE,10)
    for j in (-1.,1.):
        a=V((128.446,-139.892+j*2.09,15.323))
        beam(a-X*1.91,a+X*1.352,.329,PLUM)
        box(a+V((-1.224,0,.681)),(.282,.286,1.555),TEA)
        # Second cantilever rests on the eave of the instrument. Its top
        # is high enough to reach either the west silk bar or the lower pier.
        b=V((125.16,-139.89+j*2.22,18.25))
        beam(b-X*1.743+Z*.031,b+X*1.784+Z*.031,.326,TEA)
        beam(b-X*1.613-Z*.163,b+V((2.146,0,-3.421)),.263,OLD)
        beam(b+X*.182-Z*.167,b+V((2.085,0,-1.791)),.163,BRONZE)
        box(b-X*1.416-Z*.097,(.331,.429,.414),CIN)
    finish()
    new('Porcelain_TideBell',p)
    lathe(p,[(0,1.44),(.196,1.462),(.286,1.346),(.569,1.207),
        (1.108,1.091),(2.659,.996),(2.989,.922),(3.26,.627),(3.443,.315),
        (3.456,.146),(3.238,.148),(3.19,.354),(2.916,.766),(2.569,.853),
        (1.144,.936),(.64,1.042),(.214,1.23),(0,1.293)],MILK,28,Q,False,True,True)
    col('PorcelainBell',p+Z*1.597,(2.12,2.12,3.196))
    col('BellLip',p+Z*.246,(2.585,2.585,.491))
    for z,r,t,h in [(.073,1.486,BRONZE,.126),(.251,1.424,TWILIGHT,.073),
                   (.574,1.247,TEA,.117),(.72,1.201,TWILIGHT,.059),
                   (1.022,1.129,BRONZE,.041),(2.51,1.037,TWILIGHT,.073),
                   (2.749,1.022,LAKE,.126),(2.924,.967,CORN,.063),(3.342,.584,TEA,.147)]:
        ring(p+Z*z,r,.122,h,t,28)
    for j in range(12):
        q=rz(j*pi/6)
        u=trans(p,q)
        for k in (0,1):
            a=u(0,-(1.075 if k==0 else 1.026),1.548+.536*k)
            box(a,(.217,.078,.217),TEA if k else LAPIS,q@ry(pi*.25))
            cyl(a-q@Y*.049,.054,.058,CORN,7,q@rx(pi*.5))
        for s in (-1.,1.):
            beam(u(0,-1.138,.891),u(s*.276,-1.117,.775),.044,TWILIGHT)
            beam(u(.071*s,-1.106,1.261),u(.217*s,-1.066,1.395),.044,LAPIS)
            beam(u(.191*s,-1.049,2.211),u(.062*s,-1.006,2.393),.046,LAPIS)
    pole(p-Z*.247,p+Z*3.248,.046,BRONZE,9)
    lathe(p,[(-.346,.044),(-.21,.119),(.023,.162),(.197,.082)],PLUM,10)
    ring(p+Z*3.764,.457,.124,.293,BRONZE,22,rx(pi*.5))
    finish()

def oval(p,r,tone,q=Q,segments=9):
    loops=[]
    for t in [-1.369,-.61,.031,.636,1.369]:
        loops.append([(cos(i*tau/segments)*r[0]*cos(t),sin(i*tau/segments)*r[1]*cos(t),sin(t)*r[2]) for i in range(segments)])
    loft(p,loops,tone,q,True,True)

def ware(p,r,k):
    profiles=[
        [(0,.616),(.133,.673),(.318,.915),(.859,1.),(1.142,.716),(1.242,.667),(1.34,.715)],
        [(0,.473),(.13,.513),(.217,.695),(.518,.877),(.72,1.),(.761,1.)],
        [(0,.698),(.161,.748),(.842,1.),(1.366,.942),(1.541,.66),(1.734,.737)]]
    prof=profiles[k%3]
    h=prof[-1][0]*r
    w=prof[-1][1]*r
    g=[MILK,SKY,'b5784a',MILK][k%4]
    color=LAPIS if k%4==0 else PLUM if k%4==2 else TEA
    lathe(p,[(z*r,x*r) for z,x in prof]+[(h,w*.86),(h-r*.28,w*.82)],g,8,Q,True,False,True)
    cyl(p+Z*(h-r*.216),w*.794,.012,DARKWOOD,8)
    ring(p+Z*(h-r*.018),w+.007,r*.166,r*.081,color,8)
    z=next(v[0] for v in prof if v[1]==1.)
    ring(p+Z*(z-.071)*r,r+.006,r*.109,r*.139,color,8)

def thrower():
    p=V((128.489,-143.024,.015))
    new('Porcelain_Glazer',p)
    s=rz(pi*.5);u=trans(p,s)
    # A blue apron over cuffed linen; both thumbs turn into the neck of
    # the jar. Only the flywheel on the street side is a separate pivot.
    for side in (-1.,1.):
        oval(u(.106*side,-.064,.073),(.091,.152,.069),DARKWOOD,s,8)
        pole(u(.106*side,.012,.08),u(.099*side,.019,.628),.079,TWILIGHT,8)
    lathe(p,[(.335,.207),(.631,.261),(.883,.222),(1.059,.205),(1.235,.249),
             (1.334,.235),(1.403,.121)],MILK,10,s,True,False,True)
    box(u(0.,-.196,.785),(.431,.076,.67),APRON,s,.033)
    box(u(0.,-.204,1.179),(.331,.068,.391),TEA,s,.026)
    box(u(0.,-.244,1.069),(.38,.038,.071),BRONZE,s)
    box(u(0.,-.243,.71),(.232,.045,.197),TEA,s,.017)
    for side in (-1.,1.):
        pole(u(side*.115,-.181,1.327),u(side*.142,-.041,1.406),.021,PLUM,6)
        pole(u(side*.167,-.066,1.308),u(side*.278,-.212,1.031),.094,RICE,9)
        pole(u(side*.278,-.212,1.031),u(side*.184,-.528,1.158),.064,'cf855b',9)
        pole(u(side*.227,-.329,1.091),u(side*.286,-.17,1.033),.093,SAGE,9)
        oval(u(side*.157,-.559,1.178),(.047,.078,.068),'e49d69',s)
        pole(u(side*.124,-.55,1.206),u(side*.067,-.592,1.239),.021,'efb377',6)
    cyl(u(0.,-.037,1.412),.093,.141,'cb8057',10)
    head=u(.0,-.109,1.564)
    h=s@rx(.197)
    v=trans(head,h)
    oval(head,(.145,.149,.171),'dc9264',h,12)
    oval(v(0,.052,.098),(.176,.146,.152),'332526',h,11)
    oval(v(0.,.133,.213),(.101,.082,.095),DARKWOOD,h)
    for side in (-1.,1.):
        oval(v(.138*side,0.,-.005),(.037,.052,.061),'d18a63',h,7)
        oval(v(.06*side,-.136,.002),(.028,.009,.012),'301f24',h,6)
        pole(v(.091*side,-.124,.036),v(.044*side,-.141,.039),.009,OLD)
    oval(v(.0,-.148,-.026),(.018,.019,.023),'e29761',h,7)
    pole(v(-.029,-.132,-.071),v(.026,-.132,-.071),.007,PLUM)
    ring(v(0,.002,.097),.181,.054,.052,CIN,13,h)
    beam(v(.092,.145,.081),v(.036,.211,-.188),.037,CIN)
    # Bed, damp clay and four jars at their drying stage.
    b=u(0.,-.583,.999)
    col('Artisan',u(0.,-.216,.862),(.994,.756,1.725))
    cyl(b+Z*.039,.263,.081,DARKWOOD,14)
    cyl(b+Z*.09,.224,.033,CORN,14)
    ware(b+Z*.115,.14,0)
    for x in [-1.281,-.679,.746,1.377]:
        a=u(x,-.862,1.012)
        ware(a,.204 if x<0 else .171,1 if abs(x)>1.2 else 2)
    finish()
    p=V((129.183,-144.735,.512))
    new('Rotor_PotterLever',p)
    q=rx(pi*.5)
    ring(p,.422,.061,.091,BRASS,16,q)
    cyl(p,.075,.124,INK,9,q)
    for i in range(5):
        a=p+q@rz(i*tau/5)@X*.394
        pole(p,a,.034,OLD)
    cyl(p+X*.338-Y*.070,.057,.083,CIN,8,q)
    finish()

def chimes():
    a=V((140.76,-142.736,1.016))
    new('Porcelain_Parts',a)
    for i in range(7):
        b=a+Y*(i-3)*.473
        ware(b+X*.128,.187,i)
        if i%2:
            ware(b-X*.249+Y*.04,.121,i+3)
    for j in (-1.,1.):
        for i in range(4):
            b=V((135.+j*(2.692+i*.878),-138.367,6.929))
            h=1.041+.432*sin((i+j)*.984)
            c=b-Z*h
            pole(b,c,.013,BRONZE,5)
            lathe(c,[(-.236,.194),(-.172,.156),(.04,.118),(.108,.035)],SKY if i%2 else MILK,8,Q,False)
            ring(c-Z*.23,.205,.039,.038,TWILIGHT,8)
            pole(c,c-Z*.361,.013,BRONZE,5)
            box(c-Z*.412,(.097,.035,.219),CIN)
    finish()


def bent_lip():
    # Exactly one small prop on the existing public sales counter, revealed
    # with the distant window (umbrella delivered). No map or collision.
    p=V((129.56,-141.136,1.011))
    new('Lit_2_PotterDish',p)
    def edge(r,h,t):
        points=[]
        for i in range(20):
            a=i*tau/20.
            # The potter slipped: one short, pinched lip faces the customer,
            # the other stands high, but the foot remained round on the wheel.
            d=cos(a+.82)
            pinch=(.5+.5*d)**6
            rr=r*(1.+t*(.039*cos(3.*a-.3)-.187*pinch))
            points.append((rr*cos(a)-.016*t,rr*sin(a)+.007*t,h-t*(.043*d+.034*pinch)))
        return points
    # Outside to inside; a terracotta foot, a mirrored blue double fillet
    # and one vermilion belt pulled down with the distorted clay.
    rows=[(.086,.000,0.),(.096,.008,0.),(.096,.024,0.),(.116,.041,.02),
          (.129,.053,.07),(.170,.091,.32),(.190,.116,.57),(.200,.132,.694),
          (.218,.164,.884),(.224,.179,.96),(.224,.186,1.),(.210,.186,1.),
          (.205,.166,.88),(.182,.131,.61),(.146,.085,.21),(.100,.053,.03),(.069,.047,0.)]
    rings=[edge(*row) for row in rows]
    for i,tone in enumerate([PLUM,PLUM,MILK,TWILIGHT,MILK,'d54c31',MILK,MILK,
                              TWILIGHT,MILK,TWILIGHT,MILK,MILK,MILK,RICE,'c74b34']):
        loft(p,rings[i:i+2],tone,Q,False,True)
    for row,order in [(rings[0],-1),(rings[-1],1)]:
        mesh([p+V(v) for v in row],[tuple(range(len(row)))[::order]],RICE)
    finish()

def build():
    section('12  /  Porcelain wind bells • the inhabited south crossing')
    landing()
    frame()
    bell()
    thrower()
    chimes()
    bent_lip()
