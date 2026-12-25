"""Trades and load-bearing hardware. All turbine, greenhouse and gate
landings remain original V6.4 geometry. Rivets and wax joints are flush.
This is a static Blender pass, not a new gameplay generator.
"""
def waterworks():
    # The elevated water drum, south of the garden. A complete coffered
    # undershell closes the view inside the old swept support footprint.
    p=Part('CisternDrum',126,81,0)
    p0=V((-95.94,-41.43,14.95));B=p.box
    p.lathe((0,0,0),[(2.145,.221),(2.145,.397,COPPER),(2.174,.428,BRASS),(2.17,.818,TEAK),
      (2.135,.868,COPPER),(2.182,.924,BRASS),(2.146,1.237,BOTTLE),(2.148,1.537,VERDIGRIS),
      (2.187,1.624,COPPER),(2.273,1.834,COPPER),(2.294,1.961,BRASS)],BRASS,24,caps=False)
    p.lathe((0,0,0),[(5.801,1.913),(5.908,1.763,COPPER),(6.482,.857,VERDIGRIS),(6.582,.691,COPPER),(6.71,.495,VERDIGRIS),
        (6.806,.336,COPPER),(6.853,.312,BRASS)],COPPER,16)
    for i in range(16):
        q=rz(i*tau/16)
        p.at((0,0,0),q)
        p.rod((.441,0,2.147),(1.611,0,2.158),.034,COPPER,6)
        p.rod((1.888,0,5.817),(.239,0,6.878),.032,BRASS,7)
        for z in (2.532,4.552,5.681):
            p.lathe((1.961,0,z),[(-.012,.051),(.054,.041)],HIGHLIGHT,6,ry(pi/2))
        for j in range(3):
            if i in (3,4) and j!=2:continue
            low,high=((2.667,3.443),(3.468,4.422),(4.638,5.566))[j]
            r=1.904
            a=V((r,0,0));b=rz(tau/16)@a
            lo=a.lerp(b,.043);hi=a.lerp(b,.958)
            p.quad(lo+Z*low,hi+Z*low,hi+Z*high,lo+Z*high,VERDIGRIS if j==2 else BOTTLE,(.68,.64,.891,+.945))
        p.at()
    for i in (-1,1):
        for j in (-1,1):
            a=V((i*.977,j*.977,0))
            B(a.x,a.y,.046,.278,.278,.091,CAST,.017)
            p.lathe(a,[(.076,.139),(.191,.126),(.217,.113)],BRASS,10)
            p.lathe(a,[(1.993,.113),(2.068,.143),(2.167,.171),(2.177,.212,HIGHLIGHT)],COPPER,10)
            for t in (.566,1.79):p.lathe(a,[(t,.11),(t+.02,.117),(t+.091,.117),(t+.105,.109)],VERDIGRIS,10,caps=False)
    p.finish();put('CisternDrum',p0)
    p=Part('PumpWorks',59,56)
    B=p.box
    # Old hand wheel, its feeding duct and flanged stop valve. Do not
    # intersect the neighbouring interactive desk's active indication.
    a=V((5.117,.493,.42))
    for dx in (-.35,-.73,-1.533,-3.316,-4.62):
        x=a+X*dx
        p.lathe(x,[(-.046,.143),(-.036,.184),(.032,.184),(.054,.143)],COPPER,12,ry(pi*.5))
        for i in range(6):
            v=rx(tau*i/6)
            p.lathe(x+v@Z*.156,[(.032,.024),(.059,.022)],BRASS,6,ry(pi*.5))
    for u in (1.112,3.882):
        B(u,.493,.134,.298,.328,.264,CAST,.026)
        B(u,.493,.241,.365,.372,.078,TEAK,.014)
        p.lathe((u,.493,.416),[(-.077,.153),(.077,.153)],BRASS,12,ry(pi*.5),False)
    p.lathe(a,[(.175,.143),(.274,.216),(.41,.191),(.458,.223,HIGHLIGHT),(.498,.22,BRASS),
      (.561,.159,VERDIGRIS),(.65,.141,CAST),(.71,.168,COPPER),(.794,.161,HIGHLIGHT),(.891,.088,CAST)],VERDIGRIS,14)
    for j in range(6):
        q=rz(tau*j/6)
        p.lathe(a+q@X*.413+Z*.96,[(-.064,.065),(.044,.063),(.071,.037,HIGHLIGHT)],WINE,8)
    p.lathe(a,[(.921,.124),(.971,.134),(.99,.093,HIGHLIGHT),(1.041,.054,COPPER)],BRASS,10)
    p.finish();put('PumpWorks',p0)
waterworks()
def pavilion():
    # The aged archive counter, without changing a single book or label.
    p=Part('ShippingSafe',48,63)
    B=p.box
    B(0,-.624,.533,4.481,.076,1.019,BLACKWOOD,.029)
    for i in range(5):
        x=.854*(i-2)
        for j in range(2):
            z=.302+.417*j
            B(x,-.673,z,.814,.067,.376,TEAK if i%2 else FIR,.019)
            B(x,-.705,z,.759,.031,.287,CHESTNUT,.008)
            B(x,-.722,z+.064,.314,.032,.106,BRASS,.011)
            B(x,-.741,z+.064,.255,.012,.074,CHINA)
            B(x,-.751,z-.06,.149,.057,.042,HIGHLIGHT,.007)
    B(0,-.645,1.042,4.516,.128,.081,BOTTLE,.015)
    B(0,-.665,.077,4.49,.176,.089,COPPER,.018)
    for s in (-1,1):
        x=s*2.1
        for z in (1.241,1.323,2.754,3.106):
            p.lathe((x,0,z),[(0,.087),(.027,.094),(.087,.069)],BRASS,10)
        B(x,-.183,1.174,.063,.412,.103,BRASS,.012)
    p.finish();put('ShippingSafe',(83.9,89.91,14.5))
    # Sway is reserved for the gameplay cloth. Delicate filigree and socket
    # pieces sit on the protected columns, not in their walk-through gaps.
    p=Part('PostCollar',81,55)
    for z in (0.,.224,2.957,3.27):
        p.lathe((0,0,z),[(0,.171),(.032,.202),(.081,.201,BRASS),(.113,.168,COPPER),(.158,.151,VERDIGRIS)],COPPER,10,caps=False)
    p.finish()
    for sx in (-1,1):
        for sy in (-1,1):
            put('PostCollar',(154+3.11*sx,-15+3.11*sy,28.6))
            put('PostCollar',(74.853+2.023*sx,85.724+sy*(2.803 if sx>0 else 3.612),14.853),I,(1.16,1.16,.951))
    # Crystal windows over the west garden. One arch per old structural rib.
    p=Part('GlassRib',107,67)
    def pt(a):return V((-5.286*cos(a),0.,3.21+2.824*sin(a)))
    for k in range(16):
        a,b=pt(pi*k/16),pt(pi*(k+1)/16)
        p.rod(a-Z*.079,b-Z*.079,.051,VERDIGRIS,7,False)
        if k%2==0:
            p.rod(a-Y*.101,a+Y*.103,.094,BRASS,7)
    p.finish()
    for k in range(7):put('GlassRib',(-148,74+11*(k/6-.5),11.75))
    p=Part('Nursery',58,43,2)
    B=p.box
    for i in (-1,1):
        B(.544*i,0,.388,.036,3.327,.276,TEAK,.015)
        for j in range(7):B(.552*i,(j-3)*.497,.362,.066,.054,.519,COPPER,.014)
        for j in (-1,1):
            B(.07*i,1.702*j,.364,.859,.055,.39,BOTTLE,.017)
            B(.074*i,1.736*j,.369,.621,.037,.106,LINEN)
    for k in range(6):
        x=.093 if k%2 else -.074;y=(k-2.5)*.49
        shrub(p,x,y,.741,.371 if k%2 else .317,15)
        for m in range(3):
            a=V((x,y,.765));b=V((x+R.uniform(-.112,.192),y+R.uniform(-.106,.147),R.uniform(.977,1.257)))
            p.rod(a,b,.009,'460815e',4,False)
            for j in range(4):
                phi=tau*j/4
                u=V((cos(phi),sin(phi),0));v=V((-sin(phi),cos(phi),0))
                r=b+u*.056+Z*.059
                p.quad(b,b+u*.024-v*.022+Z*.024,r,b+u*.024+v*.022+Z*.024,CREPE if k%2 else ROSE)
    p.finish()
    for sx in (-1,1):
        for sy in (-1,1):put('Nursery',(-148+3.55*sx,74+3.34*sy,11.75),rz((sx+sy)*pi*.5))
pavilion()
def seams():
    # Hardware on the existing stair deck. Maximum top offset 2.2 cm,
    # preserve glowing paint edge + board seam and keep opening width.
    p=Part('WearPlate',47,43,2);B=p.box
    B(0,0,.009,.111,1.444,.012,COPPER)
    B(.037,0,.014,.017,1.438,.005,BRASS)
    for i in (-1,0,1):
        p.lathe((0.,i*.537,.012),[(.0,.033),(.008,.024)],PIPETIN,6)
    p.finish()
    p=Part('DeckClasp',58,44)
    B=p.box
    for i in (-1,1):
        B(0,i*.331,.011,.661,.047,.011,CAST)
        B(0,i*.331,.017,.445,.021,.005,BRASS)
    B(0,0,.009,.144,.694,.012,CAST)
    B(0,0,.015,.097,.414,.007,COPPER)
    for i in (-1,1):B(0,.262*i,.016,.061,.061,.011,SILVER,q=rz(pi*.25))
    p.finish()
    for x1,n1,z1,x2,n2,z2,w in RAMPS:
        a=V((x1,n1,z1));b=V((x2,n2,z2))
        q=rz(-atan2(x2-x1,n2-n1))@rx(atan2(z2-z1,math.hypot(n2-n1,x2-x1)))
        length=(b-a).length
        if w<2.23 or length<3.51:continue
        count=max(2,round(length/1.79))
        for s in (-1,1):
            for i in range(count):
                u=a.lerp(b,(i+.5)/count)+q@X*(s*(w*.5-.312))
                put('WearPlate',u,q,(1.,(length-.307)/count/1.444,1.))
    # Deck expansion joints and discrete corner plates, not a course guide.
    for name,x0,x1,y0,y1,b,t,kind in LOTS+QUAYS:
        if kind not in ('deck','hall','low','dock') or name in ('CeramicSouth','FireHoodCrest'):continue
        w=x1-x0;d=y1-y0
        if min(w,d)<2.41:continue
        for s in (-1,1):
            for r in (-1,1):
                p0=V(((x0+x1)*.5+(w*.5-.747)*s,(y0+y1)*.5+(d*.5-.832)*r,t))
                if safe_drain(p0,.313):put('DeckClasp',p0)
            if kind=='hall' and name!='BellLanding':
                for i in (-1,1):
                    a=V(((x0+x1)*.5+(w*.5-.625)*s,(y0+y1)*.5+d*.226*i,t))
                    if safe_drain(a,.521):put('Scupper',a,rz(pi*.5))
seams()
def roof_foils():
    # Freezer, dye-rack and plinth front treatments. The existing painted
    # cyan lip and central jump glyphs always take priority over this relief.
    p=Part('Tray',67,48)
    B=p.box
    p.panel(0.,-.012,0.,1.92,.729,CAST,(.53,.51,.822,.69))
    for i in (-1,1):
        B(.915*i,-.031,0.,.059,.065,.762,COPPER)
        B(0.,-.03,.332*i,1.801,.074,.056,BOTTLE)
    for i in range(5):
        p.panel(.0,-.039,(i-2)*.109,1.71,.058,VERDIGRIS,(.51,.51,.96,.84))
    B(-.337,-.063,-.031,.057,.039,.588,COPPER)
    p.finish()
    for tag,a,b,c,d,h1,h2,kind in QUAYS+LOTS:
        if kind not in ('plinth','stack','lip') or (h2-h1)<1.19:continue
        for j in range(4):
            w,d0=(b-a,d-c) if not j%2 else (d-c,b-a)
            q=rz(j*pi*.5)
            if w<3.54:continue
            p0=V(((b+a)*.5,(c+d)*.5,(h1+h2)*.5)) - q@Y*(.5*d0)
            taken=footprint(tag,j,p0-Z*(h2-h1)*.5,w,h2-h1,False)
            for s in (-1,1):
                if w<5.26 and s==-1:continue
                width=min(2.196,w*.421)
                x=(w*.5-.337-width*.5)*s
                if abs(x)<width*.5+.57 and kind in ('stack','lip'):continue
                if taken(x,(h2-h1)*.5,width,.799,'plinth'):continue
                if clear(p0+q@(X*x-Y*.16),.114) and not approach(p0+q@X*x,.103):
                    put('Tray',p0+q@X*x,q,(width/1.92,1.,min(1.168,(h2-h1-.71)/.73)))
roof_foils()
def dry_panel():
    # The drying-house shutter is deliberately hollow below its old lid.
    p=Part('Dyeworks',107,72)
    B=p.box
    for k in range(21):
        x=(k-10)*.4322
        if abs(x)<1.583:continue
        tone=INDIGO if k%2 else CREPE
        for j in range(4):
            a=x+(j-2)*.094;b=a+.094
            def top(t,z):return (t,-.551-.021*cos((t-x)*37),z)
            p.quad(top(a,.204),top(b,.204),top(b,1.769),top(a,1.769),tone,(.52,.81,1.1,.64))
        B(x,-.579,1.651,.358,.029,.048,BRASS)
        B(x,-.577,.326,.358,.034,.017,FLAX)
        B(x,-.58,.384,.358,.031,.04,COIR)
        B(x,-.569,.986,.141,.036,.141,BOTTLE if k%2==0 else CREPE,q=ry(.785))
        if k%2==0:B(x,-.579,.956,.046,.061,.041,COPPER)
    B(0.,-.536,.137,9.096,.137,.126,FIR,.018)
    B(0.,-.535,1.812,9.101,.166,.154,FIR,.017)
    for x in (-4.328,-1.579,1.579,4.328):
        B(x,-.582,.978,.104,.079,1.643,COPPER,.014)
        for z in (.257,1.698):B(x,-.633,z,.157,.065,.093,BRASS,.014)
    p.finish()
    put('Dyeworks',(80.,55.8,9.35))
dry_panel()
