"""Cross-section details for the West shed and East clock concourse."""
section('04  /  Red works, boiler house')
def reuse(master,name,at,angle=0):
    o=obj(name,master.data,at)
    o.rotation_euler.z=angle
    return o
# West ironworks: K braces carry the shed. Naked single-skin sides are folded into
# I-profile girders; the tooth silhouette stays on the original roof rise 3.71 / 15.
master=None
for p,x in enumerate((-164.,-122.)):
    for j in range(5):
        y=13+j*15.
        name='Iron_Saw_%d_%d'%(p,j)
        if master:
            reuse(master,name,(x,y,15.42))
            continue
        begin(name)
        for s in S:
            u=s*10.
            beam((u,.12,-.21),(u,14.91,3.49),.358,STEEL,.293)
            beam((u,.12,-.19),(u,14.97,3.49),.498,ANTIQUE,.085)
            box((u,7.5,-.553),(.36,14.92,.367),DRAB)
            box((u,7.5,-.756),(.477,14.96,.103),ZINC)
            for n in range(5):
                v=3.*n
                h0=-.262+.742*n
                h1=h0+.742
                a=(u,v,h0) if n%2 else (u,v,-.52)
                b=(u,v+3.,-.52) if n%2 else (u,v+3.,h1)
                beam(a,b,.136,RED)
                if n>0:
                    beam((u,v,-.518),(u,v,h0),.108,IRON)
                    box((u,v,-.544),(.427,.328,.481),ANTIQUE)
            # Bolted knuckle and ridge catch.
            box((u,0,-.786),(.968,.883,.22),IRON)
            truss((u,0,-.61),(u,0,-5.22),(-s*.29,0,0),4,.099,GOLD,STEEL)
            box((u,0,-5.224),(.91,.91,.221),IRON)
        # Transoms, daylight monitor and folded water table, repeated at each bay.
        truss((-9.97,0,-1.163),(9.97,0,-1.163),(0,0,.702),14,.121,IRON,RED)
        box((0,14.788,1.442),(20.643,.149,.121),GOLD)
        for x0 in (-6.66,-3.33,0,3.33,6.66):
            beam((x0,.46,-.36),(x0,14.76,3.12),.119,STEEL)
        master=finish()
        master.location=(x,y,15.42)
# Framed boiler exteriors. Hinged supports never enter the central jump or stair.
for i,(x,top) in enumerate(((-153.,41.),(-136.,36.))):
    begin('Boiler_Flue_%d'%i,(x,85.3,16))
    y=85.3
    h0=11.36
    for k in range(5):
        u=k*.16
        z=h0+u*(top-h0)
        r=1.935-.405*u
        ring((x,y,z),r+.035,.175,.19,ANTIQUE,22)
        if k in (0,2):
            ring((x,y,z+.216),r+.032,.139,.10,ZINC,22)
    # Paired flanged base and ash cleanout cabinet.
    ring((x,y,10.09),2.205,.22,.241,STEEL,22)
    ring((x,y,top+.24),1.712,.137,.155,RED,22)
    trim(x,5.096,3.686,5.55,IRON,.124,y-2.79)
    row(y-2.951,x-1.52,x+1.52,2.76,7.38,VENT)
    tag(x,4.99,WEST,.94,y-2.97)
    finish()
    begin('Joint_Flue_%d'%i,(x,y,top*.5))
    for s in S:
        pipe((x+s*.33,y+2.373,9.97),(x+s*.33,y+2.011,top-.432),.036,ZINC,6)
        for k in range(9):
            u=k/8;z=10.1+u*(top-10.711)
            pipe((x+s*.328,y+1.78-.34*u,z),(x+s*.328,y+2.39-.363*u,z),.073,IRON,6)
    count=round((top-10.11)/.425)
    for k in range(count):
        f=k/count
        z=10.105+f*(top-10.73)
        box((x,y+2.365-.364*f,z),(.69,.057,.052),ZINC)
    for k in range(11):
        a=tau*k/11
        pipe((x+2.231*cos(a),y+2.231*sin(a),9.867),(x+2.231*cos(a),y+2.231*sin(a),10.34),.089,STEEL,6)
    finish()
begin('Iron_FoundryGate',(-143,10,8))
for s in S:
    x=-143+s*6.32
    for z in (.526,2.08,5.111,7.428,10.865):
        box((x,10,z),(1.382,1.384,.167),IRON)
    for side in S:
        box((x+side*.473,9.354,4.787),(.128,.091,5.891),BELL)
    tag(x,1.15,WEST,.704,9.321)
    for k in range(3):
        x0=-143+s*(7.101-k*.19)
        trim(x0,9.27,.114,2.516-k*.4,IRON if k else ZINC,.13,9.418)
for z in (7.756,10.703):
    box((-143.,10.,z),(14.842,1.46,.121),STEEL)
    box((-143.,9.228,z),(14.764,.055,.064),BELL)
finish()
begin('Joint_FurnaceRelay',(-143,60,6))
for x,y,span,z in [(-142.85,55.9,7.4,8.19),(-145.,71.,10.,10.42)]:
    for s in S:
        xx=x+s*(span*.5-.213)
        trim(xx,z*.5,.213,z-.13,STEEL,.071,y+.015)
        trim(xx,z*.5,.089,z-.291,BELL,.058,y-.062)
        tag(x+s*(span/2-.787),2.73,INSPECT,.429,y-.03)
    for i in range(4):
        xx=x+(i-1.5)*span/4
        trim(xx,2.974,span*.18,3.561,RED,.058,y-.013)
        row(y-.093,xx-span*.074,xx+span*.074,1.35,4.597,VENT)
    trim(x,z-.325,span-.216,.164,IRON,.141,y)
    trim(x,z-.238,span-.264,.07,BELL,.157,y)
finish()

section('05  /  East brass, station clock')
begin('Iron_Dial',(132.,12.,24.))
# Cut brass gear ring hugs the existing dial; inner radius > clock face radius.
for radius,width,depth,col in [(5.434,.221,.175,DRAB),(5.636,.132,.116,BELL),(5.82,.183,.119,IRON)]:
    ring((132.,11.98,24.01),radius,width,depth,col,48,TO)
for j in range(48):
    a=j*tau/48
    q=Matrix.Rotation(-a,3,'Y')
    box(V((132.,11.93,24.01))+q@V((5.821,0.,0.)),(.525 if j%4==0 else .255,.269,.168),ZINC if j%4==0 else GOLD,q)
for s in S:
    for j in range(4):
        x=132+s*(6.27+j*.833)
        h=8.046+j*.981
        trim(x,24.13,.48,h,STEEL,.233,12.43)
        trim(x,24.13,.165,h-.661,BELL,.064,12.186)
    x=132+s*9.146
    trim(x,24.106,.445,11.612,IRON,.386,12.32)
    for z in [16.224 if s<0 else 18.124]:
        box((132.,12.168,z),(19.104,.371,.117),STEEL)
        box((132.,11.976,z),(19.,.054,.059),BELL)
    for z in (18.524,29.316):
        for j in range(3):
            x0=132+s*(5.978+j*.981)
            pipe((x0,12.331,z),(x0,11.944,z),.185,ANTIQUE,10)
finish()
# Additional louvered service levels, transom bands and pier shoes sit outside the front glass.
for i,x in enumerate((119.,145.)):
    begin('Joint_Pylon_%d'%i,(x,14,14))
    for z in (.33,1.584,6.813,12.413,18.013,23.613,29.55):
        box((x,8.838,z),(7.221,.197,.151),IRON)
        box((x,8.719,z-.058),(7.161,.112,.046),BELL)
        if z>3 and z<28:
            row(8.938,x-2.832,x+2.832,z+.166,z+.814,VENT)
    for s in S:
        for j in range(5):
            z=1.564+j*5.59
            box((x+s*3.292,8.681,z),(.584,.48,.357),STEEL)
        tag(x+s*2.56,1.083,EAST,.658,8.931)
    for h,r in [(.543,4.055),(2.728,2.765),(3.59,2.655)]:
        ring((x,14.,29.8+h),r,.177,.128,ANTIQUE,8,R(pi/8))
    finish()
begin('Joint_EastPost',(135.,94.,11.5))
for s in S:
    # Shoulder stanchions are part of the receiver; keep the central catch clear.
    x=135.+s*4.6
    trim(x,12.818,.297,2.491,STEEL,.082,101.053)
    trim(x,12.791,.089,2.343,BELL,.077,100.957)
    for j in range(4):
        box((x,101.2,11.855+j*.581),(.398,.391,.085),ANTIQUE)
    for xx in (135.+s*5.21,):
        beam((xx,89.,7.177),(xx,93.,9.741),.232,IRON)
        for z in (6.41,8.912,9.51):
            box((xx,89.,z),(.728,.724,.143),GOLD)
for z in (14.178,16.199):
    box((135.,101.194,z),(9.923,.765,.142),ZINC)
    box((135.,100.791,z),(9.733,.071,.065),GOLD)
truss((129.37,89.00,9.213),(140.63,89.00,9.213),(0,0,.666),11,.089,STEEL,ZINC)
for s in S:
    for x,y,h,w,d in [(132.,63.,15.2,11.,14.),(135.,95.,11.5,11.8,14.)]:
        for k in range(9):
            yp=y+(k-4)*d*.103
            box((x+s*(w*.5-.306),yp,h+.021),(.288,d*.098,.014),TREAD,limit=(4,))
finish()
# Three-dimensional barrel-vault: expansion seams, purlins, zigzag wind struts and
# splice plates. Base arch already defines all heights; no suspended hazards.
master=None
for i in range(6):
    y=20.+15*i
    name='Vault_Arc_%02d'%i
    if master:
        reuse(master,name,(133.,y,4.05))
        continue
    begin(name)
    def point(j,dy=0.,de=0):
        a=j*.143-.999
        return V((32.9*sin(a),dy,30.83*cos(a)+de))
    for j in range(15):
        p=point(j)
        beam(p+V((0,0,-.10)),p+V((0,15.,-.1)),.134,STEEL,.146)
        if j%2==0:
            box(p,(.456,.486,.388),IRON)
            box(p-Y*.241,(.338,.069,.209),GOLD)
        if j==14:continue
        if j in [0,1,5,7,11,12]:
            beam(point(j,.174,-.056),point(j+1,14.826,-.056),.104,ANTIQUE)
            beam(point(j+1,.174,-.108),point(j,14.826,-.108),.094,STEEL)
        for v in (-.157,.157):
            beam(point(j,v,-.035),point(j+1,v,-.035),.107,ZINC,.263)
    for s in S:
        x=s*28.
        for z in (9.42,12.143,15.41):
            box((x,0,z),(1.216,1.201,.179),IRON)
            box((x,0,z+.117),(1.134,1.128,.087),GOLD)
    master=finish();master.location=(133.,y,4.05)

# Forge column shoes repeat along the two service clearways.
# Keep the centres of the solid supports visible from every side.
section('04b  /  Riveted frame splices')
for side in S:
    main=None
    for j in range(6):
        anchor_x=-143+side*21.
        at=(anchor_x,13.+j*15.,6.6)
        name='Joint_Columns_%d_%d'%(side,j)
        if main:
            reuse(main,name,at)
            continue
        begin(name)
        for sidewall in S:
            x=10*sidewall
            w=.476 if sidewall==side else .41
            for z in (-5.88,-3.175,.796,3.331):
                box((x,0.,z),(2*w+.169,2*w+.156,.199),STEEL)
                box((x,0.,z+.124),(2*w+.106,2*w+.108,.065),GOLD)
            for n in range(4):
                q=R(n*pi/2)
                local(V((x,0.,0.))+q@V((0,-w,0)),q)
                for k in S:
                    box((k*(w-.11),-.029,-.619),(.077,.078,10.43),IRON,limit=(0,1,3))
                for z in (-3.175,.796):
                    trim(0,z,.378,.737,STEEL,.116)
                    for k in S:
                        row(-.128,-.093,.093,z+k*.19-.044,z+k*.19+.044,ANTIQUE)
                if n==0:tag(0,-4.79,WEST,.413,-.012)
                local()
        main=finish();main.location=at
