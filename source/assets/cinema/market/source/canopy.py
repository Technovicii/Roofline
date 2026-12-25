"""Restoration of the vendors' street. Retain Chen's three plates, the visitor
NPCs and spring balance. Only occupy existing backs, canopy and planter slots."""
# Recessed windows have a true visible return with a bevelled mullion,
# an oiled-paper back, and thin ribbon on the frame. Never use transparency.
for style,tag in enumerate(('ShopEast','ShopWest','ShopUmbrella')):
    row=next(l for l in LOTS if l[0]==tag)
    _,x1,x2,n1,n2,*_=row
    s=1 if x1>0 else -1
    w=n2-n1
    tone=(MARS,MALACHITE,INDIGO)[style]
    o=Part('ShopLantern'+str(style),64,91,1)
    # Old black glass behind all display shelves. Leave lower wells matte to
    # separate the silhouettes of the old pots from the filigree.
    y=.389 if not style else .176
    k=7 if not style else 6
    bw=(w-.53)/k
    for i in range(k):
        x=(i-(k-1)*.5)*bw
        paper=('6eabc83','6e8bf89','6d7b890','6cb8b58')[(i*7+style)%4]
        o.panel(x,y,1.865,bw-.011,1.969,paper,(.27,.37,.97,.49))
        for j in range(3):
            xx=x+(j-1)*bw*.28
            o.box(xx,y-.044,1.899,.025,.043,1.972,BLACKWOOD)
        for j in range(7):
            z=1.053+.285*j
            o.box(x,y-.023,z,bw-.017,.066,.026,CHESTNUT)
        for xx in [-1,1]:
            o.box(x+xx*(bw*.5-.027),y-.061,1.842,.048,.057,2.03,BLACKWOOD)
        for ax in [-1,1]:
            o.beam((x,y-.084,2.751),(x+ax*bw*.36,y-.084,2.488),.025,.026,FIR)
            o.beam((x,y-.084,2.211),(x+ax*bw*.36,y-.084,2.488),.024,.024,TEAK)
    # Folded silk screens. Each canopy has a different seam rhythm and colour band.
    k=(10,14,8)[style]
    bw=(w+.124)/k
    for i in range(k):
        x=(i-(k-1)*.5)*bw
        col=[('68a3923','69d4f2e'),('6396251','6547663'),('648525e','6394659')][style][i%2]
        opening=.16 if style==1 else (.205 if style==0 else .132)
        drop=.0 if style==0 else (.12 if style==1 else .09)
        def drape(t,f):
            bend=sin(t*pi)
            return V((x+bw*(t-.5),-.889-.061*bend*f+.013*cos(2*pi*t),2.915-f*(.31+drop*bend+.062*(i%3==0))))
        for j in range(6):
            u=j/6;v=(j+1)/6
            for a,b,m in [(0,opening,BRONZE),(opening,.82,col),(.82,.91,CREPE),(.91,1.,col)]:
                o.quad(drape(u,b),drape(v,b),drape(v,a),drape(u,a),m,(.77,.77,1.,1.))
        o.lathe(drape(.5,.493)-Y*.023,[(-.008,.057),(.007,.059),(.017,.042)],CREPE,9,rx(pi*.5))
    # Shop-specific physical displays.
    if style==0:
        for i in range(10):
            xx=(i-5)*.32-.998
            # A stove shelf with stoneware soup bowls and folded napkins
            o.box(xx,.226,1.674,.319,.269,.041,CHESTNUT)
            for j in range(1+i%3):
                z=1.71+.061*j
                o.lathe((xx,.203,z),[(0,.069),(.018,.069),(.071,.119),(.083,.126),(.096,.122),(.041,.076)],CHALK,14)
                o.lathe((xx,.203,z),[(.068,.119),(.073,.126)],BOTTLE,14,caps=False)
        for i in (-1,1):
            for j in range(6):
                x0=i*(3.174-.073*j)
                o.rod((x0,.16,1.11),(x0+.111*i,.16,1.588+.029*sin(j*1.21)),.014,TEAK,5)
    elif style==2:
        for i in range(5):
            x=(i-2)*.958
            for z,r,c in [(1.337,.222,BRONZE),(.924,.217,CHESTNUT),(1.029,.219,COPPER),(1.226,.211,BRASS)]:
                o.lathe((x,.081,z),[(-.035,r),(.004,r+.016),(.016,r)],c,12)
            for m in range(12):
                q=rz(m*tau/12)
                o.rod(V((x,.081,.924))+q@Y*.209,V((x,.081,1.337))+q@Y*.217,.016,FIR,6)
    put(o.label,(x1 if s>0 else x2,(n1+n2)*.5,0),rz(-s*pi/2))
# Detailed pots and climbing flowers on the central street and accessible roofs.
o=Part('ShopNarcissus',49,67,1)
o.lathe((0,0,0),[(.015,.422),(.117,.416),(.152,.45),(.524,.561),(.574,.596),(.632,.61),(.665,.564),(.663,.489)],'7487276',22,caps=False)
for z,r in [(.108,.436),(.164,.466),(.436,.566),(.617,.615)]:
    o.lathe((0,0,z),[(-.009,r),(.007,r+.004),(.024,r)],BRONZE,20,caps=False)
for j in range(16):
    a=rz(tau*j/16)
    o.beam(a@X*.441+Z*.17,a@X*.54+Z*.453,.021,.012,CREPE)
    for s in [-1,1]:
        o.beam(a@X*.491+Z*.226,a@V((.508,.077*s,.33)),.023,.019,CHINA)
        o.beam(a@X*.534+Z*.422,a@V((.508,.077*s,.33)),.023,.019,CHINA)
for j in range(71):
    a=rz(j*2.384+rand(-.18,.19))
    p=a@X*rand(.044,.481)+Z*.674
    b=p+a@X*rand(.177,.421)+Z*rand(.136,.536)
    tint=R.choice(['44f7339','4658e45','4466537','4809449'])
    m=(p+b)*.5+Z*.062;side=a@Y*.078
    o.quad(p,m+side,m+Z*.08,m-side,tint,(.32,.92,.95,.95))
    o.quad(m-side,m+Z*.08,m+side,b,tint,(.68,.99,.85,1.07))
    if j%3:continue
    o.rod(p,b,.008,OLIVE,4)
    c=R.choice((CREPE,'6e29154','6e5ba5c','6c86937'))
    for k in range(5):
        r=rz(tau*k/5)
        h=b+r@X*.06+Z*.024;side=r@Y*.043
        o.quad(b,h-side,h+r@X*.071+Z*.063,h+side,c,(.44,.91,1.17,.92))
    o.lathe(b,[(0,.027),(.049,.036),(.061,.013)],BRASS,6)
for xy in [(7.56,-1.93),(-7.95,-7.21),(11,12),(-10.7,10.4),(8.1,-33.4),(-7.71,-34.31),(10.77,-46.5),(-10.77,-46.5)]:
    put(o.label,(*xy,0),rz(rand(0.,pi)))
for xyz in [(-16.75,24.9,5.9),(-25.7,25.31,5.9),(16.8,28.65,5.9),(29.01,16.96,5.9),(-25.33,-20.78,5.4),(-16.12,-21.84,5.4),(-22.9,-29.85,5.8),(17.74,-16.65,5.95),(26.76,-29.1,5.95),(45.84,4.82,5.9),(-46.84,1.46,6.),(-35.612,8.7,6.)]:
    put(o.label,xyz,rz(rand(0.,pi)),(1.16,1.16,1.))
for j in range(5):
    put(o.label,(-12.288,(-(j-2)*.958)-5,.865),rz(rand(0,pi)),(.45,.45,.93))
o=Part('ShopPost',65,62,1)
# Existing plaza lamppost shafts: bronze basket ribs and two binding rings.
o.lathe((0,0,0),[(.503,.091),(.558,.111),(.61,.106),(.718,.089),(3.974,.082),(4.11,.091)],'247655f',18)
for j in range(8):
    x=rz(j*pi*.25)@X*.087
    o.rod(x+Z*.622,x+Z*3.86,.009,BRONZE,6)
for z in [.681,.769,1.027,1.419,2.946,3.647,3.96]:
    o.lathe((0,0,z),[(-.039,.096),(-.024,.113),(.017,.111),(.039,.098)],BRONZE,18)
    o.lathe((0,0,z),[(-.011,.114),(.011,.114)],COPPER,18,caps=False)
for x in [-6.86,6.86]:
    for n in [4.88,-10.71]:put(o.label,(x,n,0))
