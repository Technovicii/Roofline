"""One errand, a neighbourhood, not a race lane. Blender geometry for the
southern silk street and its two-sided approach to the old food warehouse.
All solids share market_quays.gd's survey, including the underside of the loom.
"""
from quay_art import *
import market_trade as trade

def paper_sign(m,x,n,z,title,yaw,r=1.):
    p=V((x,n,z));q=rz(yaw);u=trans(p,q)
    w=2.31*r
    new('PaperSign_'+str(round(x*3)),p)
    # Two carved corbels and an open parasol let even the blank side of
    # a shop wall explain the street beyond it.
    box(u(0,.099,.097),(w+.097,.344,.799*r),WALNUT,q)
    plaque(p-q@Y*.12+Z*.092,title,w,.657*r,DARK_RED,WHITE,yaw)
    for side in (-1,1):
        b=u(side*(w*.5-.221),.147,.331)
        beam(b,b+q@X*side*.389+Z*.259,.086,COP)
        pearl(b-q@Y*.043-Z*.913)
    pole(u(0,0,.354),u(0,0,1.395*r),.054,COP)
    m.parasol(u(0,0,.519*r),.944*r,m.red,False)
    finish()

def passage(m):
    paper_sign(m,13.116,-14.325,3.136,'晾伞台 · 东巷',-pi/2,.903)
    paper_sign(m,33.962,-15.428,3.811,'伞 巷',-pi/2,1.114)
    paper_sign(m,53.962,-20.821,4.196,'去 伞 行',-pi/2,1.276)
    # A shop fascia stays visible from the east during the long street run.
    p=V((-9.046,-67.18,0))
    new('WarehouseWharfEntry',p)
    for i in (-1,1):
        b=V((-12+i*2.764,-67.18,0))
        pole(b,b+Z*7.102,.124,WALNUT)
        col('WarehouseSign',b+Z*3.551,(.249,.249,7.103))
        for z in (.39,3.223,5.394,6.998):cyl(b+Z*z,.187,.186,COP,9)
        for dx in [-1,1]:
            pole(b+Z*6.819,b+Z*6.819+Y*dx*1.716,.061,COP)
            pearl(b+Y*dx*1.619+Z*6.441)
            piece(b+Y*dx*.814+Z*6.719,rz(pi/2),1.214,3.271,CIN if i==1 else OCHRE)
    plaque(p+Z*5.79,'南仓 · 屋坡',3.116,.849,INK,WHITE,pi/2)
    # Facing the main lane, not an unrelated ramp three blocks away.
    portal=V((-12.,-65.411,5.344))
    beam(portal+V((-2.81,0,1.463)),portal+V((2.81,0,1.463)),.184,WALNUT)
    for side in (-1,1):
        b=portal+X*side*1.028
        pole(b+Z*.315,b+Z*1.412,.026,BRASS)
        pearl(portal+X*side*2.112+Z*.145)
    plaque(portal,'南 仓',2.682,.821,RUS,WHITE,pi)
    finish()
    # White and red strips stitched between actual lintels, never floating rings.
    for i,(x,n,z,l,yaw,title,tone) in enumerate([
        (-7.136,-79.77,5.836,3.114,pi/2,'南 仓 外 檐',DARK_RED),
        (-21.84,-83,8.611,3.329,pi/2,'面 粉 磨',TEA),
        (-38.84,-83,9.653,3.097,pi/2,'晒 面 台',DARK_RED),
        (-54.837,-83.42,11.743,3.33,pi/2,'粮 栈',TEA),
        (-62,-94.829,12.876,4.15,pi,'南 仓 飞 檐',DARK_RED),
        (39.691,-71.192,2.196,1.651,pi*.5,'叠 纱',TEA),
        (59.142,-99,8.759,3.37,pi*.5,'过 织 架',TEA)]):
        a=V((x,n,z));q=rz(yaw);new('FoodWard_%d'%i,a)
        plaque(a,title,l,.603,tone,WHITE,yaw)
        for s in (-1,1):
            u=a+q@X*s*(l*.5+.182)
            pole(u+Z*.303,u-Z*.937,.043,BRASS)
            piece(u-Z*.66,q,.389,.84,tone)
        finish()
    # The south street is not blocked: all the tables and grips on these
    # stepped racks face the opposite pavement.
    for i,x in enumerate((29.4,33.82,37.33,40.44)):
        z=[7.31,5.28,3.31,1.38][i]
        p=V((x,-70.116,0))
        new('CourtyardBalcony_%d'%i,p)
        for j in range(int(z/1.97)):
            for s in (-1,1):
                a=p+V((s*.536,0,.887+j*1.847))
                trade.spool(a,Q,.286,.893,[PAP,GLAZE,CAN][(i+j)%3])
            box(p+Z*(.533+j*1.847),(2.282,.391,.107),WALNUT)
        finish()

def pressed():
    # The upper line passes through the aperture of the stamping loom.
    # A player can instead go south around the whole machine on this roof.
    _,a,w,d,h,_=row_info(MAP['WarpTop'])
    new('SilkStampingPress',a)
    box(a+Z*h*.5,(w-.072,d,h-.188),DARK_RED)
    box(a+Z*.101,(w,d,.201),WALNUT)
    box(a+Z*(h-.076),(w,d,.151),BAM)
    for side in [-1,1]:
        box(a+V((w*.475*side,0,.282)),(.068,d,.063),SILK)
        for n in range(11):
            x=a+V((side*w*.42,(n-5)*.557,.89))
            box(x,(.136,.453,1.002),BAM if n%2 else CAN)
        b=a+X*(side*(w*.5+.078))+Z*1.414
        plaque(b,'轧 丝',2.493,.673,TEA,WHITE,pi*.5*side)
        for j in (-1,1):pearl(b+Y*j*1.966)
    # A few indigo pigments mark the crouch opening without reducing its
    # measured 1.211m vertical clearance or cluttering the landing camera.
    for n in range(13):
        b=a+Y*((n-6)*.469)+Z*.081
        box(b+X*.317,(.062,.114,.145),PAP,rx(.38))
    finish()
    for key in ('BenchNest','BenchFirst','BenchSecond','BenchThird'):
        _,a,w,d,h,_=row_info(MAP[key])
        new('Wrap_'+key,a)
        for r in (-1,1):
            flat(a+Z*(h+.024)+X*r*w*.267,.137,d-.146,TEA)
            box(a+X*(r*w*.267)+V((0,d*.5+.016,h*.5)),(.144,.057,h-.157),BAM)
        flat(a+Z*(h+.037),.637,.637,TEA,rz(pi/4))
        finish()
    # Practical edge thread rather than an additional instruction overlay.
    for i,(p,yaw) in enumerate([((71.5,-99,11.92),pi/2),((10.159,-96.15,8.5),1.144)]):
        a=V(p);q=rz(yaw);new('StitchedFeathers_'+str(i),a)
        for k in [-1,1]:
            for j in range(3):
                u=a+q@V((k*(1.743-.427*j),-.68*j,.014))
                flat(u,.236,1.241,CORAL,q@rz(k*-.487))
        swallow(a+Z*.027,.845,'fbd187',yaw)
        finish()

def transfer():
    # Painted wood at two takeoff corners, and a striped brass landing on the
    # street side. Grab lips are still the only pale jade edges.
    for i,(x,n,z,w,d) in enumerate([(-12,-83,6.91,7.681,10.112),(-28,-83,9.5,10.637,9.631),(-46,-83,10.45,10.741,9.66)]):
        p=V((x,n,z));new('FlourMats_'+str(i),p)
        for s in [-1,1]:
            flat(p+Y*(s*d*.421)+Z*.024,w,1.337,PLANK)
            for j in range(8):
                a=p+V((((j+.5)/8-.5)*(w-.314),s*d*.421,.029))
                flat(a,(w-.751)/8,.935,'eed999',rz(.014*sin(2.831*j)))
                for k in range(3):flat(a+V(((k-1)*.218,.004,.004)),.031,.825,'e0bd82')
        finish()
    # Arrival at the canteen isn't another flying ramp: a warm stair seam
    # and the embroidered swallow denote the sheltered side of the alley.
    p=V((-55.181,-142.,10.75))
    new('FoodCourtReturn',p)
    for i in range(7):
        b=p-Y*.731+Y*.244*i
        flat(b+Z*.025,3.939,.206,PLANK)
    flat(p+Z*.031,2.979,1.322,RUS)
    swallow(p+Z*.04,.827,PAP,-pi/2)
    finish()

def window():
    # The girl across the lane raises a real enamel lid in answer. The bowl
    # of the lid and one glint remain separate from the spatially merged shell.
    p=V((-57.59,-158.34,9.85));new('SpiceLoft',p)
    box(p-Y*1.939+Z*2.292,(4.521,3.921,4.586),'cdfa588')
    col('DoorAcross',p-Y*1.925+Z*2.296,(4.535,3.938,4.592))
    P.gable(p-Y*1.79+Z*4.727,5.108,4.681,1.235,TEA,COP)
    box(p+Y*.114+Z*3.05,(3.863,.179,2.429),INK)
    for j in [-1,1]:
        for k in (-1,1):
            a=p+X*j*2.161+Y*(k*1.92-1.94)
            box(a+Z*2.277,(.21,.218,4.561),WALNUT)
        a=p+X*j*1.716+Y*.263+Z*3.068
        box(a,(.716,.181,2.366),TEA)
        for m in range(8):
            box(a+Y*.084+Z*((m-3.5)*.243),(.604,.098,.145),TEA if m%2 else BAM,rx(.231))
        beam(p+Y*.124+X*j*1.756+Z*1.012,p+Y*.826+X*j*1.756+Z*1.791,.176,WALNUT)
    box(p+Z*1.899+Y*.513,(4.422,.98,.169),BAM)
    box(p+Z*4.434+Y*.132,(4.81,.328,.224),WALNUT)
    for i in range(11):
        b=p+X*((i-5)*.378)+Y*.247
        box(b+Z*.926,(.34,.117,1.752),RUS if i%3 else SAL)
        if i%2==0:box(b+Y*.074+Z*.711,(.116,.122,1.393),COP)
    for i in [-1,1]:
        c=p+X*(i*1.694)+Y*.651+Z*1.983
        trade.jar(c,.218,POOL,False)
        for j in range(3):
            pole(c+Z*.354,c+V(((j-1)*.142,0,.679+.27*(j%2))),.042,LEAF,5)
    finish()
    # The interior and the hand signal only appear after the umbrella is up.
    new('Lit_2_Kitchen',p)
    box(p+Y*.215+Z*3.119,(2.608,.074,2.163),'a9522c')
    for i in range(7):
        box(p+Y*.271+Z*3.146+X*((i-3)*.383),(.313,.052,1.936),'f0b24d')
    for z in [2.893,3.699]:box(p+Y*.326+Z*z,(2.546,.137,.092),WALNUT)
    for i in [-1,1]:box(p+Y*.361+Z*3.146+X*i*1.226,(.079,.084,1.961),AMBER)
    a=p+V((.271,.669,1.991))
    lathe(a,[(0,.276),(.17,.259),(.564,.312),(.688,.261),(.749,.089)],LAPIS,10)
    box(a+Y*.248+Z*.387,(.378,.086,.659),'bf543f')
    h=a+Z*.727
    lathe(h,[(.0,.083),(.098,.149),(.172,.202),(.321,.211),(.458,.167),(.496,.062)],'e7ae88',12)
    lathe(h+Z*.332,[(0,.218),(.108,.225),(.191,.149),(.241,.056)],'30242b',12)
    for side in [-1.,1.]:
        lathe(h+X*side*.227+Z*.364,[(0,.044),(.077,.11),(.144,.086),(.179,.043)],INK,9)
        cyl(h+V((.092*side,.184,.266)),.026,.041,DARK,7,rx(pi/2))
    beam(h+V((-.044,.194,.157)),h+V((.054,.194,.157)),.018,CIN)
    elbow=a+V((.396,.132,.366))
    pole(a+X*.188+Z*.57,elbow,.115,LAPIS)
    pole(elbow,a+V((.366,.283,.134)),.078,'da8d63')
    b=a+V((-.563,0,.709))
    pole(a-X*.188+Z*.626,b,.106,LAPIS)
    pole(b,b+V((-.126,.131,.347)),.072,'e5a37b')
    finish()
    lid=a+V((-.764,.17,1.175))
    new('Lit_2_Lid',lid)
    panel=rx(-pi/2)
    lathe(lid,[(-.104,.079),(-.083,.183),(-.016,.372),(.066,.376)],'maab9ae',18,panel)
    ring(lid+Y*.059,.371,.029,.041,'m9a6743',22,panel)
    ring(lid+Y*.071,.29,.012,.021,BONE,18,panel)
    finish()
    new('ReplyHalo',lid+Y*.174)
    cyl(lid+Y*.18,.313,.009,WHITE,18,panel)
    for i in range(8):
        q=ry(pi*i/4+.204)
        length=.958 if i%2==0 else .556
        base=lid+Y*.182
        v=[base+q@V((x,0,z)) for x,z in ((0,.231),(.046,.29),(0,length),(-.046,.289))]
        mesh(v,[(0,1,2,3),(0,3,2,1)],AMBER)
    finish()

def touchdown():
    # Slim double-ended reed pennants outside the timber; their pale
    # mouths frame the landing even when the chase camera is full of wing.
    for sign in (-1,1):
        p=V((80.+sign*4.79,141.718,13.60))
        new("SouthReed_"+str(sign),p)
        beam(p-Z*.226,p-X*sign*.411-Z*.484,.143,COP)
        pole(p-Z*.269,p+Z*1.993,.049,WALNUT)
        cyl(p+Z*1.983,.109,.172,PAP,8)
        for h in (.053,.204,1.244,1.877):
            cyl(p+Z*h,.071,.073,BRASS,8)
        pole(p+Z*1.806,p+Z*1.806+X*sign*1.092,.042,COP)
        piece(p+Z*1.772+X*sign*.539,rz(0),.886,1.354,TEA,.087)
        for sx in (-1,1):
            a=p+V((sign*.539,-.127,1.152))
            beam(a,a+V((sx*.238,0,.213)),.074,PAP)
            beam(a+V((sx*.232,0,.206)),a+V((sx*.316,0,.173)),.062,PAP)
            beam(a+Z*.036,a+V((sx*.082,0,-.191)),.043,PAP)
        finish()
def build(market):
    touchdown()
    section('09  /  The old parasol, the linen lane and the answering window')
    passage(market)
    pressed()
    transfer()
    window()
