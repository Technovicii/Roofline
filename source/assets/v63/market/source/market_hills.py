"""Interlocking trades beyond Bell Market's central plaza, Blender 4.3.
The old lifts and physical landings define the silhouette. Keep a real,
uninterrupted strip through every vendor's roof, not decorative light trails.
"""
from quay_art import *
import market_trade as trade

def wind_post(u,h,tone=RUS):
    lathe(u,[(0,.26),(.27,.26),(.33,.168),(.46,.132),(h,.106)],tone,9)
    col('Doorpost',u+Z*h*.5,(.29,.29,h))
    for z in [.378,1.255,h-.43,h-.22]:
        cyl(u+Z*z,.16,.082,COP,10)

def exposed_pipe(a,b,r,tone=COP):
    v=b-a
    q=v.to_track_quat('Z','Y').to_matrix()
    cyl((a+b)*.5,r,v.length,tone,9,q)
    for f in (.076,.938):
        cyl(a.lerp(b,f),r*1.27,.144,WALNUT,9,q)
        cyl(a.lerp(b,f),r*1.331,.054,BRASS,9,q)

def tapworks():
    # The water inlets wind up both sides of the steep first ramp. The wooden
    # stays are outside its edges. No decorative pipe traverses a running line.
    p=V((-93,4,0));new('Springhouse',p)
    for side in [-1,1]:
        x=side*2.167
        ends=[p+V((x,-f*13,f*6.4-.183)) for f in (.031,.51,1)]
        for a,b in zip(ends,ends[1:]):exposed_pipe(a,b,.154)
        u=V((-93+side*3.591,-7.633,0))
        wind_post(u,6.89,TEA)
        box(u+Z*6.823,(1.714,.533,.189),WALNUT)
        for k in [-1,1]:beam(u+Z*6.112,u+X*k*.623+Z*6.81,.137,WALNUT)
        pearl(u+X*side*.643+Z*6.237)
        piece(u+Z*5.259,rz(pi),1.36,3.791,GLAZE)
        b=V((-93+side*4.53,-13.852,6.4))
        trade.jar(b,.743,'g376869')
        col('Jar',b+Z*.61,(1.233,1.233,1.222))
        for n,h,x1 in [(-23.8,8.9,7.112),(-31,10.8,7.112),(-35,12.8,7.112)]:
            u=V((-93+side*x1,n+.217,h-.991))
            box(u,(1.15,.652,1.58),INK)
            cyl(u+Y*.411,.438,.06,PATINA,12,rx(pi/2))
            for j in (-1,0,1):
                box(u+Y*.487+X*j*.218,(.06,.107,.731),WALNUT)
    # Timber owner plate above the inlet handle; visible on foot.
    plaque(V((-99.51,-8.889,5.71)),'水 塔',2.62,.711,TEA,WHITE,pi)
    finish()

def umbrellas(m):
    p=V((96,-10,0));new('DryingLane',p)
    for side in [-1,1]:
        a=V((96+side*3.624,-18.596,0))
        wind_post(a,7.171,WALNUT)
        m.parasol(a+Z*(7.172-1.08*1.836),1.836,m.red if side>0 else m.jade,False)
        for j in (-1,0,1):
            c=a+V((j*.623,.036,6.45))
            pearl(c)
            pole(c-Z*.143,c+Z*.751,.022,BAM)
        plaque(a+Y*.191+Z*4.865,'纸伞行' if side<0 else '晾伞台',2.637,.792,DARK_RED,WHITE,pi)
        box(a+Z*4.357,(3.156,.303,.216),WALNUT)
        for j in (-1,0,1):
            piece(a+X*j*.981+Z*4.26,Q,.893,2.46 if j==0 else 2.147,CIN if j==0 else OCHRE)
        for j in range(3):
            b=V((96+side*5.98,-28.36-j*2.743,7.2))
            cyl(b+Z*.132,.249,.263,COP,8)
            pole(b+Z*.17,b+Z*1.948,.049,BAM)
            col('UmbrellaSpoke',b+Z*.968,(.121,.121,1.936))
            m.parasol(b+Z*.816,1.128,[RUS,TEA,OCHRE][j],False)
        # Wide paper deckle and draining mats, flanking the folding frames.
        for x in [4.615,6.721]:
            a=V((96+side*x,-80.584,14.65))
            flat(a+Z*.024,1.624,8.972,WALNUT)
            for i in range(5):
                for k,t in enumerate((PLANK,PAP)):
                    flat(a+V((0,1.706*(i-2),.031+.005*k)),1.402-.172*k,1.537-.119*k,t,rz(.04*sin(i*.918)))
    finish()

def spray(p,q,h,tone):
    # One sculpted, scalloped paper peony plus its spoon leaves.
    p=V(p)
    u=p+q@V((.297*h,.091,h))
    pole(p,u,.021,LEAF,5)
    for i in range(5):
        a=q@rz(2.392*i)
        s=p.lerp(u,.193+.14*i);f=.414*h
        pts=[s,s+a@V((f*.48,-.12,.148)),s+a@V((f,0,.134)),s+a@V((f*.48,.14,.147)),s+a@X*f*.5+Z*.104]
        fs=[(k,(k+1)%4,4) for k in range(4)]
        mesh(pts,fs+[v[::-1] for v in fs],LEAF if i%2 else '88be58')
    pts=[u-Z*.093]
    for i in range(12):
        a=q@rz(tau*i/12)
        pts.append(u+a@X*(.13 if i%2 else .213)+Z*(.119 if i%2==0 else .064))
    fs=[(0,i+1,1+(i+1)%12) for i in range(12)]
    mesh(pts,fs+[v[::-1] for v in fs],tone)
    cyl(u+Z*.073,.073,.071,OCHRE,7)

def planter(p,w,d,tint,h,yaw=0):
    p=V(p);q=rz(yaw)
    box(p+Z*.32,(w,d,.641),TEA,q)
    P.hit('Nursery',p+Z*.338,(w,d,.676),q)
    for height,tone in [(.086,COP),(.626,BAM)]:
        box(p+Z*height,(w+.091,d+.09,.081),tone,q)
    box(p+Z*.682,(w-.141,d-.123,.047),'472e28',q)
    count=max(2,round(w/.57))
    for i in range(count):
        t=i*2.114+p.y
        spray(p+q@V((((i+.5)/count-.5)*(w-.118),sin(t)*.141,.703)),q@rz(t),h*(.871+.147*sin(1.573*t)),tint if i%3 else PAP)

def nursery():
    p=V((-148,74,11.75));new('GardenLinen',p)
    for i in (-1,1):
        u=p+Y*i*4.316+X*5.281
        piece(u+Z*3.164,rz(pi/2),1.787,1.775,'56856c')
        beam(u+Z*3.184-Y*.986,u+Z*3.184+Y*.986,.083,COP)
        pearl(u+Z*2.036-Y*i*.612)
        box(u+Z*.689,(.214,.257,1.381),BAM)
        b=p+Y*i*3.131+X*3.594
        pole(p+Y*i*5.497+X*5.271+Z*2.851,b+Z*1.911,.038,COP)
        for f in [0.,.291,.618,.927]:
            c=p+V((-.571+f*3.24,i*5.383,0))
            pole(c+Z*2.675,c+Z*3.76,.043,COP)
            piece(c+Z*2.665,Q,.824,1.518,[SALT,JADE,PAP,'bb7878'][round(f*3)])
        beam(p+V((-1.021,i*5.383,2.687)),p+V((2.878,i*5.383,2.687)),.076,WALNUT)
        # Distinct roof gardens, never within the central landing lane.
        planter((-138.23,74+i*4.107,11.75),4.47,.903,'ea7965',.989)
        planter((-166.01+i*5.22,54.34 if i>0 else 56.,8.7),5.21,.973,'e499bd',.831,pi*.5)
        for j in [0,1]:
            planter((-103.85+i*1.913,53+j*3.217,9.9),2.618,.802,'ba739d',1.039,pi*.5)
    # A round wash basin by the western wall, folded bedding on the south rack.
    for i in [0,1]:
        b=p+V((-5.538,3.477-i*6.954,0))
        trade.jar(b,.652,POOL,None)
        cyl(b+Z*1.081,.549,.012,INK,16)
        col('StationTub',b+Z*.554,(1.093,1.089,1.106))
        col('OrchardJoints',b-X*.796+Z*1.468,(.229,.244,2.953))
    plaque(p+X*5.39+Z*3.131,'西 温 室',3.416,.618,TEA,WHITE,pi*.5)
    finish()
    new('Lit_1_RinsedLinen',p)
    for i in [0,1]:
        b=p+V((-5.538,3.477-i*6.954,1.174))
        cyl(b,.552,.052,'g50a5be',16)
        inlay(b+Z*.031,.419,.019,SALT,16)
    finish()

def tiny_bowl(p,ramen=True):
    lathe(p,[(0,.074),(.016,.073),(.036,.103),(.116,.182),(.142,.176)],'gdddbbc',12)
    ring(p+Z*.137,.18,.018,.021,BLUE,12)
    cyl(p+Z*.146,.159,.009,'9c4632' if ramen else SALT,12)
    if ramen:
        for j in range(3):
            a=p+V((.051*cos(j*2),.051*sin(j*2),.16+j*.003))
            ring(a,.081,.015,.009,PAP,7)
        for i in [0,1]:
            pole(p+V((.092+i*.039,.197,.178)),p+V((-.107+i*.046,-.154,.178)),.009,BAM,5)
    else:
        for j in range(4):cyl(p+rz(pi/2*j)@X*.062+Z*.169,.059,.048,PAP,7)

def counter():
    # A roof canteen with one lane free along the centre, including the
    # pre-existing parasol hook, landing ring and post-delivery repair bridge.
    p=V((-68.71,-148.83,10.75));new('CanteenCounter',p)
    box(p+V((0,-1.164,1.48)),(3.531,.239,2.967),WALNUT)
    box(p+V((0,-.978,1.47)),(3.164,.157,2.523),DARK_RED)
    for z in [1.318,2.037,2.684]:
        box(p+V((0,-.713,z)),(3.16,.682,.089),PLANK)
    for i in range(6):
        for j in range(2):
            a=p+V(((i-2.5)*.461,-.681,1.366+.714*j))
            if j:
                lathe(a,[(0,.12),(.17,.21),(.38,.142),(.423,.136)],TEA if i%3 else SAL,9)
                cyl(a+Z*.45,.155,.046,BAM,8)
            else:tiny_bowl(a,False)
    for side in (-1,1):
        c=p+V((side*1.777,0,0))
        for t in (-1,1):
            b=c+Y*t*1.144
            wind_post(b,3.287,WALNUT)
            beam(b+Z*2.379,b-X*side*.678+Z*3.134,.112,TEA)
        beam(c+Y*1.514+Z*3.116,c-Y*1.47+Z*3.116,.11,INK)
        pearl(c+Y*1.295+Z*2.427)
    for i in range(11):
        a=p+V(((i-5)*.356,1.48,3.14))
        piece(a,Q,.342,.78 if i%3 else .685,CIN if i%2 else DARK_RED,.084)
    box(p+Z*3.254,(4.356,3.094,.212),WALNUT)
    col('StallTile',p+Z*3.318,(4.356,3.094,.217))
    P.gable(p+Z*3.38,4.436,3.157,.907,SLATE,COP)
    plaque(p+Y*1.632+Z*3.392,'林 家 面 馆',3.416,.793,DARK_RED,WHITE,pi)
    box(p+V((0,.835,.515)),(3.625,.811,1.03),RUS)
    box(p+V((0,.854,1.062)),(3.828,.981,.099),BAM)
    col('CounterFace',p+V((0,.802,.535)),(3.571,.914,1.073))
    col('Hearth',p+V((0,-1.079,1.494)),(3.527,.379,2.986))
    for i in [-1,0,1]:
        b=p+V((i*1.022,.893,1.114))
        flat(b+Z*.01,.881,.566,TEA)
        tiny_bowl(b+Z*.022)
        cyl(b+X*.333+Z*.092,.067,.154,PAP,7)
    finish()
    new('NoodleRoofWares',(-55.61,-147.,10.75))
    for i in (-1,1):
        b=V((-55.61,-147+i*1.671,10.75))
        box(b+Z*.425,(2.501,1.003,.846),WALNUT);col('ShopBuffet',b+Z*.425,(2.5,1.,.842))
        box(b+Z*.899,(2.632,1.164,.136),PLANK)
        for j in [-1,0,1]:
            a=b+X*j*.768+Z*.968
            for z in range(j+3):
                cyl(a+Z*(.118+z*.207),.307,.194,BAM,11)
                ring(a+Z*(.184+z*.207),.303,.066,.034,WALNUT,11)
            cyl(a+Z*((j+3)*.207+.058),.319,.096,CAN,11)
        for side in (-1,1):
            wind_post(b+X*side*1.348,2.919,WALNUT)
    for i in range(6):
        a=V((-55.61+(i-2.5)*.532,-147.,13.703))
        box(a,(.549,4.141,.105),RUS if i%2 else BAM)
    col('BunShade',V((-55.61,-147,13.68)),(3.181,4.141,.161))
    plaque(V((-55.61,-144.88,13.539)),'包子',2.06,.461,TEA,WHITE,pi)
    finish()

def tales():
    # Make each quiet place legible from its ground access, without arrows.
    for i,(p,side,q,tint,topic) in enumerate([
        ((-100,-157.8,5.36),2.647,Q,CIN,'风 筝 街'),
        ((-3,158.2,5.63),3.217,Q,'1e6f68','水 车 房'),
        ((171,34.88,4.91),2.969,Q,GLAZE,'盐 窑 坡'),
        ((-166,31,4.37),3.269,Q,'699970','西 堤 花 圃'),
        ((0,-151.64,4.81),3.19,rz(pi),OCHRE,'南 窑')]):
        a=V(p);u=trans(a,q)
        new('Apron_'+str(i),a)
        for j in [-1.,1.]:
            b=u(j*side,0,-a.z)
            h=a.z+1.12
            wind_post(b,h,TEA if i%2 else WALNUT)
            q0=b+Z*(h-.67)
            x=q@X*j
            pole(q0-x*.294,q0+x*1.416,.053,COP)
            if i==0:
                # Kite diamond, stitched ribs and a linen tail.
                pts=[q0+Z*1.472,q0+x*1.384,q0-Z*1.389,q0-x*1.384,q0-q@Y*.32]
                for k in range(4):
                    mesh(pts,[(k,(k+1)%4,4),((k+1)%4,k,4)],CIN if (k+j)%2 else SILK)
                    pole(pts[k],pts[4],.038,COP,4)
                piece(q0-Z*1.409,q,.371,1.628,tint)
            else:
                piece(q0+x*.597,q,1.342,3.61,tint)
                pearl(q0+x*1.414-Z*.467)
                pole(q0+x*1.414,q0+x*1.414-Z*.451,.026,COP)
            if j<0:
                plaque(q0-q@Y*.302+x*.411-Z*1.686,topic,2.284,.608,INK,WHITE,pi if i==4 else 0.)
        finish()
    # Waterwheel mill: the previously unlabelled north side faces the bookshop.
    a=V((18,160,11.9));new('MillShuttle',a)
    plaque(a+Z*3.217,'玻 璃 水 车 房',4.163,.699,TEA,WHITE,pi)
    pole(a+Z*3.63-X*4.765,a+Z*3.63+X*4.765,.076,COP)
    for j in [-1.,1.]:
        b=a+X*(j*3.889)
        piece(b+Z*3.551,Q,1.491,1.317,GLAZE)
        pearl(b-X*j*.922+Z*3.143)
    finish()
    # North bookbindery, facing the wheel: a warm slab of exposed books.
    a=V((11.213,173.881,9.8));new('NorthBookStacks',a)
    box(a+Z*1.21,(5.12,.621,2.427),WALNUT)
    col('BambooShelf',a+Z*1.246,(5.13,.813,2.513))
    for j in range(4):
        b=a+Z*(.21+.519*j)-Y*.498
        for k in range(21):
            t=.17+.029*cos(k*2.731)
            box(b+X*(k-10)*.228+Z*t,(.191,.34,2*t),[LAPIS,RUS,PAP,BRASS,TEA][(k+j*3)%5])
        box(b-Z*.042,(5.077,.468,.083),BAM)
    plaque(a+Z*2.474-Y*.469,'北 岸 书 屋',2.92,.515,TEA,WHITE)
    finish()
    # Salt towers with shallow, unbroken grit bands and porcelain barometer marks.
    for k in range(1,10):
        _,p,w,d,z,_=row_info(MAP['Lantern'+str(k)])
        a=p+Z*z
        new('DriftScale_'+str(k),a)
        for j in [-1.,1.]:
            dt=a+X*j*(w*.5-.896)
            flat(dt+Z*.018,.637,d-.788,'cf3e7c0')
            for n in range(12):
                flat(dt+Y*(n-5.5)*(d-.87)/12+Z*.022,.638,.043,TEA)
            if k in (2,4,6,8):
                # Fluted chimes on the facade, never at chest height on the roof.
                b=a+Y*j*(.5*d+.13)+X*(w*.5-1.36)-Z*1.617
                pole(b-X*.647,b+X*.647,.059,BAM)
                for i in (-1,0,1):
                    c=b+X*i*.415
                    pole(c,c-Z*.374,.022,INK)
                    cyl(c-Z*.78,.092,.852-.147*i,PATINA,7)
        finish()

def places():
    for i,(x,n,z,heading,tint) in enumerate([
         (-172.235,75.91,9.5,2.038,'5c8161'),
         (29.,-171.,11.1,1.474,'ad593e'),
         (136.5,-35.,24.98,1.022,'187064')]):
        a=V((x,n,z));new('HorizonDial_%d'%i,a)
        q=rz(heading)
        for r,w,c in [(1.242,.092,tint),(1.366,.045,COP),(1.181,.031,BONE)]:
            inlay(a+Z*.026,r,w,c,32)
        for j in range(12):
            u=q@rz(pi*j/6)
            flat(a+Z*.031+u@Y*1.307,.084,.358 if j%3==0 else .194,COP,u)
        for side in [-1.,1.]:
            b=a+q@X*.487*side+Z*.031
            flat(b,.079,.557,TEA,q@rz(-side*.863))
        inlay(a+Z*.034,.366,.046,BRASS,18)
        flat(a+Z*.035,.314,.314,tint,q@rz(pi*.25))
        finish()

def build(market):
    section('08  /  Winding flowers, drying silk, waterpipes and a late supper')
    tapworks()
    umbrellas(market)
    nursery()
    counter()
    tales()
    places()
