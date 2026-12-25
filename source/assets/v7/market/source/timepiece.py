"""Landmarks. Mortised braces, cast minute tracks, bronze roll gutters,
long-distance crowns. Every mount is measured against the V6.4 survey.
These pieces do not replace the functioning clock, lamp or mission displays.
"""
def historic():
    # Dial plane points toward local -Y. The 24 old luminous hour marks
    # and both hands remain clear inside r=1.72. No second watch face.
    p=Part('ChimeBezel',165,75,0); B=p.box; radial=rx(pi*.5)
    p.lathe((0,0,0),[(.023,2.176),(.099,2.21,CHESTNUT),(.168,2.188,COPPER),(.183,2.156,HIGHLIGHT),
        (.183,2.111,COPPER),(.22,2.056,CAST),(.222,1.962,BOTTLE),(.245,1.945,BRASS),
        (.253,1.922,HIGHLIGHT),(.259,1.907,COPPER),(.27,1.876,BRASS),(.268,1.841,COPPER),
        (.239,1.824,WINE),(.126,1.823,CAST)],BRASS,72,radial,False)
    p.lathe((0,0,0),[(.163,.301),(.197,.248,BRASS),(.189,.183,COPPER)],HIGHLIGHT,24,radial,False)
    for i in range(60):
        q=ry(i*tau/60)
        p.at((0,0,0),q)
        B(0,-.231,2.006,.068 if i%5==0 else .027,.022,.091 if i%5==0 else .056,HIGHLIGHT,q=I if i%5 else ry(pi/4))
        if i%5==0:
            B(0,-.191,2.134,.097,.083,.093,BRASS,q=ry(pi/4))
            p.lathe((0,-.231,2.134),[(0,.036),(.023,.024)],HIGHLIGHT,7,radial)
    p.finish()
    p=Part('SpireRegister',106,62,0); B=p.box
    # Keep the station sign at local z=2.6 clear by ~9 cm on either side.
    for s in (-1,1):
        B(s*2.492,-.031,3.22,.242,.127,5.285,CHESTNUT,.022)
        B(s*2.494,-.087,3.226,.126,.052,4.958,WINE,.013)
        B(s*2.495,-.114,3.232,.048,.037,4.837,BRASS,.006)
        for k in range(6):
            z=.823+k*.946
            B(s*2.49,-.114,z,.253,.134,.17,TEAK,.023)
            B(s*2.49,-.189,z,.072,.027,.081,HIGHLIGHT,q=ry(.78))
        for j in (-1,1):
            x=s*2.17
            B(x,-.045,4.498,.273,.156,2.27,BOTTLE,.018)
            B(x,-.045,1.331,.273,.156,1.444,BOTTLE,.018)
            B(x+j*.111,-.13,4.488,.023,.03,2.208,BRASS)
            B(x+j*.111,-.13,1.321,.023,.03,1.374,BRASS)
        for i in range(7):
            B(s*2.17,-.105,3.572+.316*i,.124,.107,.124,OAK,q=ry(pi/4))
    for k in (-1,0,1):
        x=k*1.38
        # Reeded brass over each of the transmitter's three old glass strips.
        for s in (-1,1):
            B(x+.494*s,-.064,3.226,.119,.118,3.994,BLACKWOOD,.016)
            B(x+.457*s,-.117,3.226,.05,.039,3.928,BRASS,.008)
            B(x+.547*s,-.063,3.28,.05,.122,4.116,JADE,.006)
            B(x+.228*s,-.112,4.11,.036,.031,1.924,OAK)
            B(x+.228*s,-.112,1.732,.036,.031,.86,OAK)
            for z in (1.314,1.876,3.542,4.621,5.1):
                B(x+.494*s,-.127,z,.142,.043,.092,COPPER,.011)
        B(x,-.089,1.162,1.282,.168,.098,COPPER,.012)
        B(x,-.084,5.185,1.171,.129,.065,ASH,.009)
        B(x,-.064,5.447,1.08,.132,.427,BOTTLE,.015)
        for i in range(10):
            a=i*pi/10;t=(i+1)*pi/10
            def rim(a):return (x+.492*cos(a),-.141,5.228+.391*sin(a))
            p.beam(rim(a),rim(t),.034,.033,BRASS)
            if i%2==1:p.beam((x,-.138,5.217),rim(a),.022,.025,TEAK)
        p.lathe((x,-.151,5.241),[(0,.072),(.022,.063),(.027,.038,HIGHLIGHT)],BRASS,8,radial)
    header(p,5.44,-.14,5.826,CHESTNUT,BRASS,True)
    for s in (-1,1):B(0,-.078,.654+.167*s,5.296,.174,.069,COPPER,.01)
    for i in range(12):
        x=(i-5.5)*.427
        B(x,-.014,.665,.404,.114,.272,DARKBRICK,.018)
        B(x,-.077,.665,.234,.048,.106,CAST,.01)
    p.finish()
    p=Part('WindOrchestra',176,62,0);B=p.box
    # Acoustic slats behind the top gable; leave the outcome band at
    # z=13.432 fully outside the trim. Posts articulate both sides of a bay.
    B(0,.213,13.104,5.42,.25,2.207,BLACKWOOD,.029)
    for j in range(-5,6):
        x=j*.48
        B(x,.034,12.748,.412,.075,1.139,NIGHT)
        for k in range(4):
            B(x,.044,12.267+k*.261,.446,.143,.147,TEAK,q=rx(-.34))
        for s in (-1,1):
            p.beam((x,.032,13.956),(x+s*.207,.032,13.736),.075,.122,OAK)
    for j in range(-6,6):
        x=(j+.5)*.48
        B(x,.003,13.11,.074,.101,2.083,CINNAMON,.009)
    for s in (-1,1):
        B(2.65*s,-.051,13.104,.174,.173,2.141,CHESTNUT,.022)
        B(2.65*s,-.157,12.948,.173,.092,.181,HIGHLIGHT,q=ry(.7854))
        for t in (-1,1):
            B(2.65*s,-.109,13.11+t*.799,.218,.144,.096,COPPER,.014)
    B(0,-.047,13.168,5.421,.157,.077,TEAK)
    B(0,-.076,13.628,5.417,.147,.143,COPPER)
    B(0,-.059,11.996,5.472,.203,.146,BRASS,.014)
    p.finish()
    p=Part('Watchhouse',122,42,0);B=p.box
    for s in (-1,1):
        B(s*2.439,-.047,3.538,.259,.148,6.443,FIR,.026)
        B(s*2.439,-.094,3.57,.092,.094,5.906,JADE,.017)
        for h in (1.97,3.12,4.39,5.65):
            B(s*2.439,-.119,h,.269,.077,.176,COPPER,.017)
        p.beam((s*2.386,-.079,5.465),(s*1.449,-.069,6.527),.131,.125,TEAK,.015)
        p.beam((s*2.386,-.079,2.884),(s*1.611,-.071,2.048),.131,.125,TEAK,.015)
        B(1.952*s,-.026,1.281,.419,.14,.912,JADE,.025)
        for j in range(4):
            B(1.952*s,-.113,.96+j*.211,.277,.051,.099,OAK)
    header(p,5.56,-.166,6.681,CHESTNUT,BRASS,True)
    B(0,-.061,.688,5.551,.105,.156,BOTTLE,.029)
    B(0,-.061,1.864,5.553,.11,.063,BOTTLE,.012)
    p.finish()
    for j in range(4):
        q=rz(j*pi/2)
        p1=V((80,167,17.4))-q@Y*(3.021 if not j%2 else 3.511)
        p2=V((0,44,8.02))-q@Y*(3.023 if not j%2 else 3.519)
        put('ChimeBezel',p1+Z*8.904,q)
        put('SpireRegister',p1,q)
        put('WindOrchestra',p1,q)
        put('ChimeBezel',p2+Z*4.2,q,(1.954/2.02,1.,1.954/2.02))
        put('Watchhouse',p2,q)
historic()
def corbel():
    # Carved perched beam. Turned ends end just behind existing gutter.
    p=Part('RainBird',106,68,1);B=p.box
    B(0.,-.123,-.121,.231,.99,.21,CHESTNUT,.021)
    B(0.,-.289,-.238,.192,.667,.116,WINE,.014)
    B(0.,-.621,-.094,.267,.124,.172,BRASS,.021)
    B(0.,-.624,-.194,.221,.096,.124,BOTTLE,.023)
    p.beam((0,.187,-.588),(0,-.482,-.126),.147,.127,TEAK,.018)
    for s in (-1,1):
        p.beam((0.,.03,-.427),(s*.376,-.466,-.143),.117,.093,FIR,.012)
        B(s*.309,-.441,-.125,.139,.261,.176,TEAK,.017)
        B(s*.31,-.536,-.116,.147,.081,.119,JADE,.013)
    p.finish()
corbel()
def crowns():
    p=Part('HighGables',205,72,0)
    # Centre lines follow the six existing rows, not a new planar roof.
    # Each segment is one exposed ridge and hardware, never a platform.
    for z,w,d,h in ((28.032,11.191,9.914,1.619),(31.811,13.172,11.442,3.241)):
        for j in range(4):
            a,b=(w,d) if not j%2 else (d,w)
            base=V((80,167,z));q=rz(j*pi/2)
            p.at((0,0,z-28),q)
            def v(u,t):
                up=h*(.806*t+.194*t*t)+.63*abs(u)**3*(1.-t)**2-.233*sin(t*pi)
                return V((.5*a*u*(1-.66*t),-.5*b*(1-.66*t),up))
            for i in range(16):
                u=i/8-1
                r=v(u,0);s=v(u+.125,0)
                p.beam(r-Z*.152+Y*.039,s-Z*.152+Y*.039,.17,.18,FIR)
                p.rod(r-Z*.109-Y*.094,s-Z*.109-Y*.094,.047,HIGHLIGHT,6,False)
                p.beam(r-Z*.258+Y*.051,s-Z*.258+Y*.051,.094,.131,BOTTLE)
                if i and not i%2:
                    put('RainBird',base+q@(r-Z*.221+Y*.721),q,(1.12,1.25,1.12))
                for k in range(1,6):
                    u0,u1=v(u,k/6),v(u+.125,k/6)
                    p.beam(u0+Z*.03,u1+Z*.03,.046,.051,BLACKWOOD)
            for k in range(6):
                r=v(-1,k/6);s=v(-1,(k+1)/6)
                p.rod(r+Z*.128,s+Z*.128,.103,BRASS,7,False)
                p.rod(r+Z*.237,s+Z*.237,.033,HIGHLIGHT,6,False)
                p.lathe(r+Z*.142,[(-.096,.14),(.043,.132),(.142,.062)],COPPER,6)
            # Return the rounded gutter ends toward the corner crest.
            r=v(-1.,0)
            p.rod(r+Z*.052,r+Z*.393,.111,BRASS,7)
            p.lathe(r+Z*.266,[(-.101,.102),(.066,.179),(.114,.145,BOTTLE),(.185,.084,HIGHLIGHT)],BRASS,8)
            for k in (-1,1):
                p.beam(r+V((0.,0.,-.189)),r+V((.14*k,.14*k,-.334)),.063,.048,COPPER)
            for dz in (-.68,-1.28):
                p.lathe(r+Z*dz,[(-.057,.039),(.012,.086),(.059,.064)],BRASS,8)
    # Tiered crown capital shares the old needle. Lit_0 remains untouched.
    p.at()
    p.lathe((0,0,7.023),[(0,1.497),(.08,1.644,BRASS),(.165,1.461,BOTTLE),(.207,1.128,WINE),
             (.42,.723,BRASS),(.473,.7,CAST),(.574,.371,HIGHLIGHT),(.902,.176,COPPER)],BRASS,12)
    p.finish()
    put('HighGables',(80,167,28.))
    # Small pageant shrines receive a tighter bracket spacing. These carry
    # no new free-standing objects, supports overlap the older soffit.
    for center,w,d in (((154,-15,33.18),8.481,8.48),((74.853,85.724,19.351),6.69,9.44)):
        for j in range(4):
            q=rz(j*pi/2);a,b=(w,d) if not j%2 else (d,w)
            n=int(a/1.44)
            for i in range(n):
                u=1.56*((i+.5)/n-.5)
                put('RainBird',V(center)+q@V((u*.5*a,-.5*b+.642,-.224+.612*abs(u)**3)),q,(1.,1.,.874))
    # Legacy pitched roof returns at the original market clock.
    for j in (0,2):
        q=rz(j*pi/2)
        for i in range(7):
            a=(i-3)*1.12
            put('RainBird',V((0,44,15.05))+q@V((a,-3.042,.179*abs(a/4.26)**3-.022)),q)
crowns()
def relay():
    p=Part('Repeater',52,61)
    B=p.box;radial=rx(pi/2)
    # Existing static 1.35 x .651 m radio plinth; latch outlines and vents.
    B(0,-.336,.616,1.295,.071,1.036,BOTTLE,.025)
    for side in (-1,1):
        x=side*.304
        frame(p,x,-.378,.617,.569,.84,.038,.037,CAST,BRASS,.004)
        for j in range(8):B(x,-.409,.331+j*.046,.437,.044,.026,CAST,q=rx(-.28))
        B(x,-.395,.866,.308,.067,.153,EGG,.01)
        for j in range(3):
            B(x-.11+.063*j,-.432,.836,.017,.016,.042-.012*j,WINE)
        for z in (.266,.977):p.lathe((x+.225*side,-.396,z),[(0,.017),(.011,.013)],BRASS,7,radial)
    for s in (-1,1):B(s*.64,0,.104,.1,.698,.147,CAST,.011)
    for i in (-1,1):
        p.lathe((.522,0,1.446+.231*i),[(0,.088),(.073,.084),(.083,.118),(.109,.119),(.137,.074)],EGG,10)
    A=[(-.241,-.067,1.236),(-.196,-.181,1.239),(.142,-.171,1.249),(.462,-.129,1.269),(.508,-.047,1.521)]
    for j in range(4):p.rod(A[j],A[j+1],.017,CAST,6,False)
    p.finish()
    put('Repeater',(85.67,162.49,17.4))
relay()
