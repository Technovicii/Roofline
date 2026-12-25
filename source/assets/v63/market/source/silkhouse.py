"""Carillon, swallow flights, blue workshops & pleasure gardens. Blender-only."""
from quay_art import *

def crown(p,w,d,lift,paint=RUS,trim=COP):
    # Four ceramic hipped sheets. Creased hips meet at the same parameter.
    p=V(p)
    for j in range(4):
        q=rz(j*pi/2); width,depth=(w,d) if j%2==0 else (d,w)
        def v(u,t):
            z=lift*(.806*t+.194*t*t)+.63*abs(u)**3*(1.-t)**2-.233*sin(t*pi)
            return p+q@V((.5*width*u*(1-.66*t),-.5*depth*(1-.66*t),z))
        n,m=16,6
        pts=[v(2*i/n-1,y/m) for y in range(m+1) for i in range(n+1)]
        for i in range(n):
            fs=[]
            for y in range(m):
                a=y*(n+1)+i;fs.append((a,a+1,a+2+n,a+1+n))
            # Keep the silhouette readable from the street underneath too.
            mesh(pts,fs+[face[::-1] for face in fs],paint if i%3!=0 else (SAL if paint==RUS else TEA))
            u=2*i/n-1
            pole(v(u,0)-Z*.081,v(u+2/n,0)-Z*.081,.104,trim)
            for y in range(m):
                pole(v(u,y/m),v(u,(y+1)/m),.117 if not i else .036,trim if not i else DARK_RED if paint==RUS else INK,6)
        beam(v(-1,1),v(1,1),.157,trim)
        a=v(-1,0)
        pole(a-Z*1.521,a+Z*.382,.038,trim)
        pearl(a-Z*1.004)
        lathe(a,[(.32,.133),(.44,.082),(.632,.024)],trim,7)
    box(p+Z*(lift-.084),(w*.342,d*.342,.194),paint)
    box(p-Z*.126,(w*.756,d*.788,.173),WALNUT if paint==RUS else TEA)

def finial(p,h,flag=False):
    p=V(p)
    pole(p,p+Z*h,.072,BRASS,9)
    for j in range(5):
        a=p+Z*(h*(.41+.115*j))
        beam(a-X*(1.241-.211*j),a+X*(1.241-.211*j),.068,INK)
        cyl(a,.122,.183,BRASS,8)
    lathe(p+Z*h,[(-.13,.163),(.18,.247),(.751,.013)],BRASS,8)
    if flag:piece(p+Z*h+X*.803,Q,1.357,.846,GLAZE)

def towers():
    a=V((0,44,0));new('OldWeatherVane',a)
    box(a+Z*11.51,(6.99,5.98,6.98),'cefd3ad')
    for i in range(4):
        q=rz(i*pi*.5)
        p=a-q@Y*(3.023 if not i%2 else 3.519)
        P.clockface(p+Z*12.22,1.954,i*pi*.5)
        plaque(p+Z*9.372,'报 时 亭',3.274,.833,TEA,WHITE,i*pi*.5)
        for s in (-1,1):
            box(p+q@X*(s*2.779)+Z*11.51,(.186,.228,6.97),WALNUT,q)
    P.gable(a+Z*15.05,8.53,7.19,1.76,TEA,COP)
    finish()
    p=V((80,167,17.4))
    new('Spire_GildedScreens',p)
    crown((80,167,28.032),11.191,9.914,1.619,RUS,COP)
    crown((80,167,31.811),13.172,11.442,3.241,RUS,COP)
    finial(p+Z*17.456,4.956)
    for s in (-1,1):
        for j in (-1,1):
            a=p+V((3.404*s,2.904*j,0))
            box(a+Z*5.212,(.346,.357,10.452),RUS)
            for z in (.46,1.21,3.92,7.117,9.364,10.23):
                box(a+Z*z,(.411,.412,.187),BRASS)
    # A tactile console and an aerial, to the right of the terminal.
    u=V((85.67,162.49,17.4))
    box(u+Z*.604,(1.35,.651,1.209),TEA);col('RadioRack',u+Z*.604,(1.35,.651,1.209))
    T.radio(u.x,u.y,u.z+1.244,1)
    finial(u+X*.522+Z*1.207,3.301)
    finish()
    new('Lit_0_Beacon',p)
    for j in range(3):
        ring(p+Z*(22.1+j*.327),.634-j*.157,.081,.082,AMBER,24)
    cyl(p+Z*23.004,.203,.262,WHITE)
    for k in range(4):
        q=rz(pi*.5*k); u=p-q@Y*3.03
        box(u+Z*13.432,(4.61,.062,.117),AMBER,q)
    finish()

def ledger():
    a=V((74.853,85.724,14.5));new('Ledger_Pavilion',a)
    for s in [-1,1]:
        half=2.803 if s==1 else 3.612
        for side in (-1,1):
            p=a+V((s*2.023,side*half,0))
            lathe(p,[(0,.33),(.19,.274),(.31,.181),(3.771,.137),(4.21,.242),(4.696,.252)],RUS,9)
            col('LacquerPost',p+Z*2.276,(.336,.336,4.551))
            box(p+Z*4.518,(.723,.791,.276),BRASS)
            beam(p+Z*3.47,p-X*s*1.097+Z*4.628,.196,WALNUT)
            beam(p+Z*3.47,p-Y*side*1.308+Z*4.628,.196,WALNUT)
        beam(a+V((s*2.023,-half-.267,4.392)),a+V((s*2.023,half+.267,4.392)),.261,WALNUT)
    box(a+Z*4.629,(5.661,8.167,.486),WALNUT)
    col("TeaLintel",a+Z*4.629,(5.661,8.167,.486))
    crown(a+Z*4.851,6.69,9.44,1.712,RUS)
    plaque(a-Y*3.74+Z*3.791,'点 名 册',3.622,.78,DARK_RED,WHITE)
    for i in range(3):
        p=V((86.14-.88*i,84.76,14.5))
        lathe(p,[(0,.278),(.37,.423),(.774,.389),(.89,.265),(.982,.267)],POOL,11)
        cyl(p+Z*.966,.313,.088,BAM)
        col("TeaCrock",p+Z*.48,(.677,.677,.956))
    finish()

def equipment():
    for k,p,r in [('Canal',(89,137.39,1.186),4.391),('Glass',(10.15,148.29,6.914),3.911)]:
        a=V(p);new('Rotor_'+k,p)
        for rad,th,c in [(r,.211,WALNUT),(.38*r,.197,RUST),(.947*r,.117,COP)]:
            ring(a,rad,th,.747,c,48,rx(pi*.5))
        for i in range(16):
            q=ry(i*pi/8)
            if i%2==0:beam(a,a+q@X*r,.172,BAM)
            box(a+q@X*(r-.289),(.64,1.501,.142),WALNUT,q)
        cyl(a,.633,2.352,COP,16,rx(pi*.5))
        finish()
        new('WheelSupports'+k,p)
        for side in (-1,1):
            u=a+Y*(side*1.37)
            beam(u,u-Z*r*1.8+X*r*.69,.31,WALNUT)
            beam(u,u-Z*r*1.8-X*r*.69,.31,WALNUT)
            cyl(u,.544,.345,BAM,12,rx(pi*.5))
        finish()
    a=V((154,-15,28.6));new('BlueBeacon',a)
    for s in [-1,1]:
        for t in [-1,1]:
            p=a+V((3.11*s,3.11*t,0))
            pole(p,p+Z*4.618,.142,TEA)
            col('BluePost',p+Z*2.302,(.296,.296,4.604))
            beam(p+Z*3.52,p-Z*(-4.27)-Y*t,.172,COP)
    crown(a+Z*4.58,8.481,8.48,2.193,TEA)
    finial(a+Z*6.798,4.738,True)
    plaque(a-X*3.258+Z*3.42,'听 潮 亭',4.291,.726,TEA,WHITE,-pi/2)
    finish()
    new('Lit_0_Tide',a)
    cyl(a+Z*11.92,.21,.32,WHITE)
    finish()
    a=V((-146,-146,24.74));new('KiteMark',a)
    rosette(a,3.269)
    for i in range(3):
        p=a+V(((i-1)*2.72,-4.67,0))
        pole(p,p+Z*2.819,.07,COP);col('Spool',p+Z*1.441,(.148,.148,2.884))
        b=V((-146+(i-1)*9.69,-186-6*i,34.91+5.25*i))
        span(p+Z*2.622,b,3.625,.024,SILK,32)
    finish()
    for i in range(3):P.swallow((-146+(i-1)*9.69,-186-6*i,34.91+5.25*i),2.97,'SunKite_%s'%i,pi-.238*i)

def flights():
    for j,(x,n,z,yaw,sep) in enumerate([(28.95,23.5,9.45,-pi/2,2.257),(71.15,108.83,20,-.239,4.62),(-109,74,16.12,pi/2,4.32),(-62,-105.28,15.86,pi,5.11)]):
        p=V((x,n,z));new('Springboard_%d'%j,p)
        q=rz(yaw); a=trans(p,q)
        flat(a(0,-.94,.06),min(sep*1.744,5.35),3.98,WALNUT,q)
        for s in [-1,1]:
            u=a(s*sep,-.8,0)
            pole(u,u+Z*5.03,.067,COP)
            col('ParadeFlag',u+Z*2.522,(.146,.146,5.05))
            cyl(u+Z*4.982,.124,.174,BRASS)
            v=u+q@X*s*.729
            pole(u+Z*4.82,v+q@X*s*.729+Z*4.82,.047,COP)
            piece(v+Z*4.72,q,1.272,3.627,CORAL)
            width=min(2.487,.732*sep)
            for k in [0.,.68]:
                points=[];faces=[]
                for i in range(21):
                    t=i*pi/40
                    for r in [.919,1.083]:
                        points.append(a(sin(t)*width*s*r,-2.147+cos(t)*1.168*r+k,.078))
                    if i>0:
                        v=2*i
                        face=(v-2,v-1,v+1,v)
                        faces.append(face[::-1] if s>0 else face)
                mesh(points,faces,"dd6851" if j==1 else CORAL)
            for h in [.42,3.123,4.76]:cyl(u+Z*h,.092,.204,INK)
        swallow(a(0,.137,.079),1.191,PAP,yaw)
        finish()
    for j,(x,n,z) in enumerate([(59,23.5,4.95),(80,146,13.6),(-136,74,11.75),(-62,-140.5,10.75)]):
        p=V((x,n,z));new('SafeDeck_%d'%j,p)
        for k,c in [(2.41,JADE),(2.593,BRASS)]:inlay(p+Z*.063,k,.086,c)
        if j<2:
            for side in (-1,1):
                b=V((63.391,23.5+side*2.87,4.95)) if not j else V((80+side*4.179,151.22,13.6))
                q=rz(-pi/2 if not j else 0)
                pole(b,b+Z*4.11,.061,BRASS);col('HarbourFlag',b+Z*2.04,(.151,.151,4.08))
                pole(b+Z*4.06,b+q@X*1.19*side+Z*4.06,.055,COP)
                piece(b+q@X*.613*side+Z*3.98,q,1.1,2.608,GLAZE)
        finish()
    for j,p in enumerate([(59,81,8.98),(62.8,103,18.5),(80,146,13.6)]):
        a=V(p); new('SwallowMedallion_%s'%j,a)
        cyl(a+Z*.054,1.52,.015,TEA,48)
        inlay(a+Z*.066,1.485,.111,BRASS)
        inlay(a+Z*.066,1.324,.055,JADE)
        swallow(a+Z*.071,1.23,WHITE)
        finish()
    for j,(x,n,z,r,h,v) in enumerate(LIFTS):
        a=V((x,n,z));new('Grille_%s'%j,a)
        inlay(a+Z*.063,r*.915,.13,JADE)
        inlay(a+Z*.066,r*.86,.067,COP)
        inlay(a+Z*.063,r*.37,.044,BRASS)
        for t in range(6):
            q=rz(t*pi/3);u=trans(a,q)
            mesh([u(x,y,.064) for x,y in [(0,r*.411),(.15,r*.56),(.077,r*.773),(-.061,r*.553)]],[(0,1,2,3)],GLAZE)
        finish()

def laundry():
    for j,(x,n,z,yaw,kite) in enumerate([(86.2,38.,7.4,-pi*.5,BLUE),(85.9,58.8,8.15,0,GLAZE),(96.3,71,9.85,pi*.5,'5d549c')]):
        p=V((x,n,z)); q=rz(yaw); u=p+q@Y
        new('DyeRack_%s'%j,p)
        a=trans(u,q)
        for side in [-1,1]:
            b=a(side*2.055)
            box(b+Z*1.596,(.145,.145,3.192),WALNUT,q)
            col('Rack',b+Z*1.596,(.145,.145,3.192))
            cyl(b+Z*2.884,.133,.174,COP)
            cyl(b+Z*.238,.197,.464,COP)
            beam(b+Z*2.403,a(side*1.527,0,2.98),.086,INK)
        beam(a(-2.379,0,2.984),a(2.379,0,2.984),.116,BAM)
        for i in [-1,0,1]:
            for side in [-1,1]:box(a(i*1.12+.321*side,0,2.892),(.054,.067,.219),COP,q)
        flat(p+Z*.067,1.76,.88,kite,q)
        for s in [-1,1]:flat(p+q@X*.66*s+Z*.069,.152,.881,PAP,q)
        finish()
        new('Laundry_%s_BluePrint'%j,p)
        for i in [-1,0,1]:piece(u+q@V((i*1.12,-.015,2.845)),q,1.032,2.406 if i==0 else 2.172,kite if i==0 else LAPIS if i==1 else BLUE)
        finish()

def homing():
    # Indigo is the name of a trade, not a string of glowing route arrows.
    section('05  /  Indigo yard • a ribbon of tradespeople')
    for i,(x,n,z,yaw,caption) in enumerate([
      (12.009,3.31,3.414,-pi*.5,'东街 · 染坊'),(17.598,14.804,3.32,0.,'染布廊 · 东街'),
      (35.825,7.217,3.13,-pi*.5,'布市'),(53.819,14.356,3.549,-pi*.5,'染布廊'),
      (53.817,21.74,3.303,-pi*.5,'东街 染坊'),(52.844,38.26,3.45,-pi*.5,'染坊西口'),
      (71.92,39.87,5.78,-pi*.5,'染布廊 · 南坡')]):
        a=V((x,n,z)); new('IndigoTrade_%d'%i,a)
        q=rz(yaw);u=trans(a,q)
        plaque(a,caption,3.131,.674,LAPIS,WHITE,yaw)
        beam(u(-1.67,0,.42),u(1.69,0,.42),.129,WALNUT)
        for j in (-1,1):pearl(u(1.762*j,-.103,-.06))
        for j in range(3):
            # Chen's shop: short indigo valance above the breakfast counter.
            # The usual long centre panel would hide the oilpaper bag.
            hem=(.693,.809,.693) if i==0 else (1.253,1.567,1.253)
            piece(u((j-1)*.975,-.15,-.461),q,.954,hem[j],[BLUE,LAPIS,GLAZE][j])
        finish()
    a=V((80,19.62,0));new('ArcadedGate',a)
    for side in [-1,1]:
        b=a+X*(side*3.374)
        lathe(b,[(0,.399),(.82,.318),(.995,.191),(4.88,.158),(5.132,.29),(5.88,.29)],INK,10)
        col('GatePier',b+Z*2.919,(.413,.413,5.838))
        for z in [.203,.838,4.98,5.238]:cyl(b+Z*z,.332,.123,BRASS)
        beam(b+Z*4.47,b-X*side*1.8+Z*5.982,.192,BAM)
        pole(a+Z*5.902,a+X*side*6.412+Z*5.902,.099,COP)
        for i,tint in enumerate([BLUE,LAPIS,GLAZE]):
            piece(a+X*(side*(4.081+i*.882))+Z*5.892,Q,.812,4.706-i*.659,tint)
        pearl(b-X*side*.784+Z*5.341)
    box(a+Z*6.06,(7.3,.604,.68),TEA)
    box(a+Z*6.45,(11.3,1.54,.184),WALNUT)
    col('GateLintel',a+Z*6.06,(7.3,.604,.68))
    P.gable(a+Z*6.514,11.29,2.112,.675,LAPIS,COP)
    plaque(a-Y*.466+Z*5.864,'染 布 廊',4.38,1.061,LAPIS,WHITE)
    plaque(a+Y*.466+Z*5.864,'东 街',4.38,1.061,LAPIS,WHITE,pi)
    finish()
    new('PrintedBolts',(80,34,0))
    for side in [-1,1]:
        for i in range(8):
            y=33.21+i*1.272
            p=V((80+side*8.168,y,7.12));q=rz(pi*.5*side)
            piece(p,q,1.131,3.126+sin(i*1.64)*.753,[BLUE,LAPIS,GLAZE][i%3])
        a=V((80+side*6.538,32.037,6.931))
        piece(a,Q,2.294,4.62,BLUE)
        pole(a+X*1.36,a-X*1.35,.051,COP)
    for i in range(4):
        p=V((72.34+i*.169,34.4+i*2.693,7.4))
        pole(p,p+Z*3.698,.06,WALNUT)
        col('IndigoPole',p+Z*1.847,(.139,.139,3.694))
        u=p+Z*3.612
        pole(u,u-X*1.683,.051,COP)
        piece(u-X*.786,Q,1.508,2.624+i*.22,GLAZE if i%2 else BLUE)
    finish()
    for k,(x,n,z,s,c) in enumerate([
        (80,49.48,7.18,'靛 作',LAPIS),(84,65.53,9.,'茶楼 · 东廊',DARK_RED),
        (80,79.83,13.52,'茶楼账房',DARK_RED),(72.29,96.34,15.88,'双 旗 台',TEA),
        (80,140.81,12.58,'北 岸',TEA),(80,158.82,16.67,'金 钟 塔',DARK_RED),
        (60.41,67.87,2.83,'风 笺 书 局',TEA),(55.6,87.83,9.37,'刻 印 所',LAPIS)]):
        p=V((x,n,z)); new('LintelName_%d'%k,p)
        plaque(p,s,3.802,.642,c,WHITE)
        for side in (-1,1):pearl(p+X*side*2.301)
        finish()
    for i,(x,n,z,yaw,name,color) in enumerate([
        (-93,-19.311,6.08,pi,'汲 水 台',LAPIS),(-142.79,72,11.15,pi*.5,'温 室',TEA),
        (96,-74.812,13.417,pi,'晾 伞 台',DARK_RED),(-62,-136.84,9.741,pi,'林 家 面 馆',DARK_RED),
        (-146,-138.8,23.958,pi,'听 风 台',TEA)]):
        a=V((x,n,z));new('Signpost_%s'%i,a)
        plaque(a,name,4.472,.689,color,WHITE,yaw)
        finish()

def build(market):
    homing()
    towers()
    ledger()
    equipment()
    flights()
    laundry()
    a=V((18,155,11.9));new('GlassHouseArbour',a)
    market.pergola_arc((18,155,11.9),9.68,9.78,3.41,'g377a84')
    plaque(a-Y*4.936+Z*3.217,'水 车 房',3.187,.658,TEA,WHITE)
    finish()
