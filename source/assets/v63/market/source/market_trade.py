"""Blender-only. Working trades around the eastern pilot square.
The visible grooves sit flush with the walkable survey. Moving industry is
separated from players by the real loom counter; the bunting never collides."""
from quay_art import *
def kettle(p,q):
    lathe(p,[(0,.062),(.034,.128),(.135,.119),(.168,.082)],POOL,12)
    cyl(p+Z*.17,.097,.028,BAM,12)
    cyl(p+Z*.203,.024,.047,COP,8)
    T.flex([p+q@V((0,-.07,.045)),p+q@V((0,-.162,.067)),p+q@V((0,-.225,.165))],.026,POOL)
    ring(p+q@V((0,.122,.088)),.081,.018,.018,COP,12,q@ry(pi/2))

def tea(p,s,tint):
    # Brass seam, scalloped ceramic table, bamboo legs and breakfast tray.
    q=rz(.216*s);u=trans(p,q)
    for h,r,t,c in [(.105,.48,.086,BAM),(.158,.368,.051,WALNUT),(.658,.45,.058,COP),(.76,.807,.068,WALNUT),(.791,.781,.023,BAM)]:
        cyl(p+Z*h,r,t,c,22)
    ring(p+Z*.802,.741,.021,.011,BRASS,28)
    for side in [-1,1]:
        b=p+X*side*1.129
        for i in range(4):
            a=rz(pi/4+i*pi/2)
            pole(b+a@X*.252+Z*.031,b+a@X*.172+Z*.398,.042,BAM,6)
        cyl(b+Z*.462,.282,.088,WALNUT,14)
        cyl(b+Z*.513,.265,.028,CIN if side==1 else TEA,14)
        ring(b+Z*.528,.216,.014,.009,COP,14)
    box(u(-.274,-.313,.836),(.64,.355,.055),WALNUT,q,b=.015)
    for i,c in enumerate([CIN,POOL,BAM]):
        a=u(-.475+.189*i,-.313,.862)
        lathe(a,[(0,.049),(.083,.078),(.108,.074)],PAP,10)
        ring(a+Z*.107,.079,.012,.011,c,10)
        cyl(a+Z*.111,.069,.005,'743c27',10)
    kettle(u(.011,.393,.806),q)
    for j in range(12):
        ang=j*tau/12;f=rz(ang)
        r=p+Z*2.16
        pole(r-Z*.439,r+f@X*1.072-Z*.226,.009,BAM,5)
        for side in [-1,1]:
            v=f@rz(.121*side)@X
            pole(r+v*1.202-Z*.255,r+v*1.959-Z*.511,.009,WALNUT,4)
        a=r+f@X*2.039-Z*.636
        cyl(a-Z*.027,.021,.053,COP,7)
        pole(a,a-Z*.101,.016,tint,6)
        # Double stitch along the scalloped edge.
        for ht in [.012,.044]:
            pts=[r+rz(ang+t*pi/12)@X*2.052-Z*(.559+ht+.146*(t==1)) for t in (0,1,2)]
            T.flex(pts,.010,BRASS,5)
    lathe(p+Z*2.135,[(0,.092),(.159,.082),(.223,.041)],COP,9)

def jar(p,r,tone,filled=True):
    lathe(p,[(z*r,k*r) for z,k in [(.0,.72),(.38,.964),(1.25,1.),(1.492,.828),(1.598,.91),(1.651,.858)]],tone,12)
    for y,k in [(.28,.951),(1.105,1.01),(1.545,.907)]:
        ring(p+Z*(y*r),r*k,.061*r,.092*r,COP if y>1.3 else BAM,12)
    if filled:
        cyl(p+Z*1.654*r,r*.831,.009,'g234958',16)
        inlay(p+Z*(1.654*r+.01),r*.641,.017,LAPIS,24)
        pole(p+Z*(r*1.655),p+V((.57*r,.12*r,2.419*r)),.046,BAM)
    elif filled is False:cyl(p+Z*1.681*r,r*.915,.102,BAM)
def spool(u,q,r,wide,color):
    ax=q@ry(pi/2)
    cyl(u,r,wide,color,12,ax)
    cyl(u,r*.415,wide+.172,WALNUT,8,ax)
    for s in (-1,1):
        cyl(u+q@X*((wide*.5+.027)*s),r*1.12,.05,COP,12,ax)
        cyl(u+q@X*((wide*.5-.091)*s),r*1.02,.038,PAP,12,ax)
def handcart(p,yaw,label):
    a=V(p);q=rz(yaw);u=trans(a,q)
    new('TradeCart_'+label,a)
    for s in [-1,1]:
        k=u(s*.909,0,.534)
        f=q@ry(pi/2)
        ring(k,.522,.086,.087,WALNUT,16,f)
        ring(k,.537,.027,.114,BRASS,16,f)
        cyl(k,.134,.257,COP,9,f)
        for j in range(4):
            v=q@rx(j*pi/4)@Y*.464
            pole(k-v,k+v,.039,BAM,6)
        beam(u(s*.629,-2.539,1.006),u(s*.629,1.173,.419),.118,WALNUT)
        box(u(s*.681,0,.872),(.124,2.43,.316),WALNUT,q)
    box(u(0,0,.614),(1.481,2.49,.179),BAM,q)
    for i in range(6):spool(u(0,.831-(i%3)*.73,.925+.417*(i//3)),q,.218,1.112,[GLAZE,LAPIS,SILK,CORAL,BLUE,TEA][i])
    for n in [-1.,1.]:box(u(0,n*1.148,.924),(1.477,.134,.506),WALNUT,q)
    P.hit('Cart',u(0,0,.715),(1.736,2.421,1.43),q)
    finish()
def resident(p,q,name,tone):
    # A worker behind the counter: turning spindle and cloth lifted separately.
    a=V(p);u=trans(a,q)
    new('Workshop_'+name,a)
    lathe(a,[(0,.238),(.503,.227),(.913,.213),(1.281,.279),(1.449,.213),(1.527,.099)],tone,10)
    lathe(a+Z*1.441,[(0,.083),(.141,.143),(.247,.138),(.363,.103)],'b6704d',9)
    lathe(a+Z*1.706,[(0,.221),(.084,.183),(.158,.071)],INK,10)
    box(u(0,0,1.138),(.459,.47,.101),BAM,q)
    box(u(0,-.227,.967),(.376,.061,.602),LAPIS,q)
    for side in [-1,1]:
        pole(u(.151*side,0,1.432),u(.322*side,-.123,1.211),.104,tone)
        pole(u(.322*side,-.123,1.211),u(.267*side,-.39,1.164),.081,'c48553')
        cyl(u(.06*side,-.139,1.612),.014,.036,INK,6)
    lathe(a+Z*1.786,[(0,.407),(.044,.334),(.19,.078)],BAM,12)
    finish()
    b=u(0,-.432,1.163);new('LoomDip_'+name,b)
    beam(b-q@X*.379,b+q@X*.379,.082,BAM)
    piece(b-Z*.016,q,.603,.582,SILK)
    finish()
    c=u(1.403,-.367,1.722);new('LoomSpin_'+('EW' if q@Y != Y else 'NS')+'_'+name,c)
    ring(c,.623,.057,.146,BRASS,24,q@rx(pi/2))
    cyl(c,.094,.242,INK,9,q@rx(pi/2))
    for i in range(6):
        k=q@rz(0)@ry(pi*i/6)@X*.614
        pole(c-k,c+k,.028,WALNUT,6)
    finish()

def arcade(x,n,w,z,yaw,title,theme,worker=False):
    a=V((x,n,z));q=rz(yaw);u=trans(a,q)
    new('Arcade_'+title,a)
    # Recessed, lit workshop with a broad sill. Keep all collision inside a
    # single visible counter and out of the open square.
    box(u(0,-.063,1.721),(w,.137,3.447),WALNUT,q)
    box(u(0,-.15,1.66),(w-.29,.084,2.847),INK,q)
    for s in [-1,1]:
        box(u((w*.5-.145)*s,-.761,1.731),(.261,1.52,3.571),WALNUT,q)
        box(u((w*.5-.145)*s,-1.557,1.681),(.273,.153,3.48),COP,q)
        for y in [.256,1.012,2.573,3.174]:
            box(u((w*.5-.145)*s,-1.644,y),(.328,.143,.096),PAP,q)
        pearl(u(s*(w*.5-.482),-1.657,2.674))
    for i in range(11):
        xval=(i-5)*(w-.761)/11
        box(u(xval,-.215,1.751),((w-.962)/11-.068,.113,2.07),['g3a5c67','913932',OCHRE,'a97942'][(i+len(title))%4],q)
        box(u(xval,-.315,2.31),((w-.762)/11,.121,.077),WALNUT,q)
    for level in [1.412,2.227,2.937]:box(u(0,-.457,level),(w-.49,.646,.124),BAM,q)
    for i in range(8):
        b=u((i-3.5)*(w-.88)/8,-.597,2.318)
        spool(b+Z*.18,q,.171,(w-2.51)/8,[PAP,LAPIS,BLUE,GLAZE,RUS][i%5])
    box(u(0,-1.481,.464),(w,.534,.906),theme,q)
    box(u(0,-1.469,.969),(w+.14,.781,.157),BAM,q)
    for i in range(12):
        box(u((i-5.5)*(w-.26)/12,-1.774,.51),(.05,.064,.744),WALNUT,q)
    P.hit('LoomCounter',u(0,-.893,.521),(w,1.776,1.042),q)
    for s in (-1,1):P.hit('LoomJamb',u((w*.5-.145)*s,-.796,2.231),(.258,1.584,2.36),q)
    for i in range(12):
        b=u((i-5.5)*w/12,-.905,3.367)
        box(b,(w/12-.019,2.093,.132),theme if i%3 else BAM,q@rx(.236))
        box(b-q@Y*.96-Z*.293,(w/12-.014,.123,.286),theme if i%3 else PAP,q)
    P.hit('LoomShade',u(0,-.917,3.303),(w,2.066,.296),q@rx(.236))
    plaque(u(0,-2.176,3.272),title,min(w*.61,4.458),.696,INK,WHITE,yaw)
    if not worker:
        for i in range(5):
            b=u((i-2)*(w-.876)/5,-1.173,2.797)
            piece(b,q,(w-.948)/5-.038,1.561-i*.164,[BLUE,LAPIS,GLAZE,CORAL,OCHRE][i])
    finish()
    if worker:resident(u(-.63,-.986,.328),q,title,theme)

def pavement():
    # Sheltered drains run beside, never across, the landing edge.
    new('StormChannels',(78,13,0))
    for x in [68.982,91.8]:
        a=V((x,0,.013))
        for j in range(12):
            k=a+Y*(j*2.822-2.)
            flat(k,.743,2.751,'c9a836e')
            flat(k+Z*.003,.342,2.649,DARK)
            for i in range(10):flat(k+V((0,(i-4.5)*.268,.006)),.374,.091,'m83694f')
            for side in [-1,1]:flat(k+X*side*.324+Z*.006,.042,2.693,COP)
    for j in range(12):
        for i in range(10):
            a=V((69.681+(i+.5)*2.14,.341+j*1.312,.014))
            if j%2==1:a.x-=.316
            flat(a,2.11,1.286,['ce5c699','cd8b992','cdabc90','ce5c89f','ccab68b'][(i*53+22*j+i*j)%5])
            if (i*j+j)%4==0:
                box(a+V((R.uniform(-1.012,.987),R.uniform(-.61,.625),.0001)),(.122,.033,.0013),'8f7456',rz(R.uniform(-1.11,1.77)))
    # Cool indigo meander carried around the square; no directional arrows.
    a=V((80,9.1,.023))
    for radius,thick,c in [(4.19,.11,INK),(4.312,.066,BRASS),(3.912,.071,BLUE),(2.01,.036,COP)]:inlay(a,radius,thick,c,80)
    for t in range(16):
        q=rz(t*pi/8)
        points=[a+q@V((dx,y,0)) for dx,y in [(0,2.186),(.197,3.25),(0,3.712),(-.197,3.25)]]
        mesh(points,[(0,1,2,3)],TEA if t%2 else 'b85f47')
    swallow(a+Z*.002,1.671,LAPIS)
    finish()
    for j,(x,n,yaw) in enumerate([(68.512,4.581,0),(91.319,9.677,-.21),(89.057,23.741,.138),(67.566,33.22,.18),
                                       (21.93,-1.29,1.02),(54.74,-2.691,1.614),(75.91,45.679,-.01),(81.693,59.735,.012)]):
        base=7.4 if j==6 else 8.15 if j==7 else .008
        # A thin trail of scuffed leaves, concentrated in the gutters.
        new('Windfall_%d'%j,(x,n,base))
        for i in range(19):
            q=rz(R.uniform(-pi,pi)+yaw)
            p=V((x+R.uniform(-.85,.85),n+R.uniform(-1.42,1.42),base+.023+R.uniform(.0,.018)))
            pts=[p+q@V((dx,dy,z)) for dx,dy,z in [(0,-.145,0),(.053,-.032,.009),(.081,.039,.018),(.043,.046,.021),(0,.131,.035),(-.059,.054,.026),(-.042,-.036,.014)]]
            mesh(pts,[(0,1,2,3,4,5,6)],R.choice([OCHRE,'a15b31','ca913d','956429']))
        finish()

def stepwear():
    # Cut grip cloths only where a runner can actually use the lip.
    for j,(x,n,z,yaw,length) in enumerate([
       (80,65.7,10.5,0,7.123),(80,75,12.4,0,5.127),(80,80,14.5,0,5.387),
       (74,96.5,16.8,0,5.103),(73,100,18.65,0,4.032),(71,103.45,20,0,4.988),
       (80,155.5,16,0,5.204),(80,159,17.4,0,5.16),(60,88,10.45,0,4.95),
       (-93,-23.8,8.9,pi,4.88),(-93,-31,10.8,pi,5.39),(-93,-35,12.8,pi,5.38),(-93,-37,14.95,pi,4.414),
       (96,-59,10.65,pi,5.41),(96,-65.4,12.52,pi,5.77),(96,-75,14.65,pi,6.38)]):
        a=V((x,n,z));q=rz(yaw);u=trans(a,q)
        new('ScuffMark_%s'%j,a)
        for side in [-1,1]:
            b=side*(length*.5-.41)
            box(u(b,-.073,-.253),(.769,.047,.384),TEA,q)
            for t in [-1,0,1]:
                box(u(b+t*.19,-.109,-.253),(.094,.037,.321),'becfb2',q@ry(.314*side))
            for i in range(7):
                flat(u(b+R.uniform(-.59,.59),R.uniform(.114,1.064),.023),R.uniform(.026,.063),R.uniform(.083,.356),'c9946c' if i%2 else '875335',q@rz(R.uniform(-.317,.264)))
        box(u(0,-.063,-.097),(length,.076,.136),JADE,q)
        finish()

def build(market):
    section('07  /  Indigo, teas, storm channels and worn stone')
    pavement()
    stepwear()
    arcade(64.06,19.689,9.329,0,pi*.5,'蓝 记 · 染 料',LAPIS,True)
    arcade(62.211,38.621,8.329,0,pi*.5,'梭 子 铺',TEA,False)
    arcade(100.62,30.927,8.129,0,0,'东 浣 坊',GLAZE,True)
    arcade(42.711,2.917,8.52,0,0,'布 市',LAPIS,False)
    handcart((71.62,8.184,0),-.441,'Indigo')
    handcart((89.549,19.788,0),.217,'Silk')
    handcart((48.819,-4.298,0),pi*.5,'Yarn')
    for k,(x,n,shade) in enumerate([(71.394,13.417,TEA),(88.963,10.763,DARK_RED),(89.434,25.425,GLAZE),(69.551,28.509,TEA)]):
        p=V((x,n,0));new('BlueVats_'+str(k),p)
        for i,(offset,r) in enumerate([(-1.188,.487),(0,.661),(1.304,.55)]):
            a=p+X*offset+Y*(.415 if i%2 else .0)
            jar(a,r,shade,i!=2)
            col('DyeVat',a+Z*r*.819,(r*1.794,r*1.794,r*1.638))
        finish()
    # Local response: the market answers. Fixtures are in the same place
    # before and after the call; only the lit strings change with a save.
    new('Lit_0_Receipt',(0,4.88,5.9))
    for j in range(15):
        u=j/14
        a=V((13.72*(u-.5),4.88,6.31-.83*4*u*(1-u)))
        cyl(a-Z*.068,.055,.138,AMBER,6)
    finish()
    new('Lamps_Line_Noodles',(-62,-145,10.75))
    for y in [-142.,-147.11]:
        p=V((-69.111,y,10.75))
        pole(p,p+Z*3.49,.078,COP)
        col('NoodlePole',p+Z*1.743,(.159,.159,3.486))
    pole((-69.111,-142,14.034),(-69.111,-147.11,14.034),.051,INK)
    finish()
    new('Lit_2_Counter',(-62,-145,10.75))
    for i in range(5):pearl(V((-69.111,-142.62-i*.947,13.72)))
    finish()
