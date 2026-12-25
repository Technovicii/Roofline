"""Joinery, fittings and river stalls. Expects bellwork.py's artist API.
The outward-facing panel normal is -Y. Unless a piece already has a deep
legacy gutter or counter all new work is narrow relief on the existing slab.
Do not grow the playable stair or the graspable lips to accommodate a façade.
"""
def frame(p,x,y,z,w,h,b,d,tint,trim,bevel=.008):
    B=p.box
    for side in (-1,1):
        B(x+side*(w*.5-b*.5),y,z,b,d,h,tint,bevel)
        B(x,y,z+side*(h*.5-b*.5),w-b*2,d,b,tint,bevel)
        B(x+side*(w*.5-b),y-d*.484,z,b*.25,d*.32,h-b*2,trim)
        B(x,y-d*.484,z+side*(h*.5-b),w-b*2,d*.32,b*.25,trim)
def header(p,w,at,z,wood,trim,style=0):
    """Stepped mortise with diagonal open brackets. Shadow band backs the
    board so foreshortening reads as one continuous projecting timber."""
    n=max(1,round(w/.74));B=p.box
    B(0,at+.04,z,w,.15,.132,wood,.017)
    B(0,at-.017,z+.071,w+.03,.067,.042,trim,.006)
    for k in range(n):
        u=w*((k+.5)/n-.5)
        B(u,at-.04,z-.047,.086,.07,.154,wood)
        if not style: continue
        B(u,at-.063,z-.102,.168,.05,.061,trim)
        for s in [-1,1]:
            p.beam((u+(.028*s),at-.033,z-.128),(u+s*.194,at-.033,z-.031),.045,.059,wood)
def tsubo(p,x,y,z,h,clr,base,lid=True,n=10):
    scale=h*.31
    r=scale
    profile=[(0,r*.63),(.061*h,r*.67,base),(.17*h,r*.89),(.48*h,r),(.671*h,.903*r,clr),
        (.75*h,.68*r,clr),(.86*h,r*.49,clr),(.894*h,.65*r,base)]
    if lid:profile.extend([(.936*h,.58*r,base),(.952*h,.25*r,base),(h,r*.24,base)])
    else:profile.extend([(.898*h,.52*r,clr),(.83*h,.428*r,NIGHT)])
    p.lathe((x,y,z),profile,clr,n=n)
def shutter_slats(p,x,y,z,w,h,n,tone):
    p.panel(x,y+.007,z,w,h,INK)
    for j in range(n):
        d=h/n
        p.box(x,y,z-h*.5+d*(j+.5),w-.014,.024,d*.82,tone,q=rx(.21))
    for s in (-1,1):p.box(x+s*(w*.5-.024),y-.008,z,.044,.055,h,BOTTLE)
def leaf(p,x,y,z,w,h,ang,m,bend=.04):
    """Four opaque facets around a midrib; no transparent sorted layers."""
    a=V((x,y,z));b=a+V((w*cos(ang),w*sin(ang),h))
    left=V((-sin(ang),cos(ang),.08))*.035
    c=a.lerp(b,.58)+Z*bend
    p.shell([a,c-left,c+Z*.012,c+left,b],[
      ((0,1,2,3),m,(.45,.72,1.0,.72)),((3,2,1,4),m,(.72,1.,.71,1.14)),
      ],m)
def shrub(p,x,y,z,h,n=12):
    for k in range(n):
        a=(2.399*k)+R.uniform(-.19,.19)
        leaf(p,x,y,z,R.uniform(.32,.91)*h,R.uniform(.32,1.25)*h,a,R.choice(['481a258','4649860','4889d52','4788c55','4c6b055']),h*.35)
# Prototype width 3.45 m; re-dimension a bay, not a whole building.
def shopfront():
    p=Part('SaffronBay',68,38)
    B=p.box
    frame(p,0,-.061,1.584,3.219,2.341,.103,.128,BLACKWOOD,OAK)
    for s in (-1,1):
        x=.776*s
        p.panel(x,-.056,1.501,1.447,1.289,SPAN,(.19,.27,.78,1.03))
        p.panel(x,-.066,2.423,1.457,.374,DAWN,(.97,1.13,.46,.44))
        B(x,-.099,.653,1.496,.088,.319,CHESTNUT,.012)
        B(x,-.127,.884,1.483,.096,.073,TEAK,.009)
        B(x,-.11,2.184,1.482,.083,.075,TEAK)
        for j in (-1,1):
            B(x+.662*j,-.138,.654,.037,.022,.27,OAK)
            B(x,-.141,.651+.109*j,1.318,.028,.029,OAK)
        for j in (-1,0,1):
            B(x+j*.364,-.107,2.415,.043,.043,.39,TEAK)
    B(0,-.119,1.587,.088,.064,2.245,OAK,.01)
    B(0,-.12,.466,3.231,.122,.086,COPPER,.011)
    B(0,-.071,.221,3.356,.087,.37,DARKBRICK,.019)
    header(p,3.381,-.092,2.736,FIR,BRASS)
    p.finish()
    p=Part('MoonCasement',68,38)
    frame(p,0,-.062,0.,2.652,2.068,.108,.152,BOTTLE,ASH)
    B=p.box
    for s in (-1,1):
        x=s*.609
        p.panel(x,-.052,0.,1.149,1.852,DAWN,(.19,.38,.714,.84))
        B(x,-.098,.353,1.12,.082,.058,TEAK)
        # A routed octagonal fanlight above layered daylight glass.
        for a in (-1,1):
            p.beam((x+a*.534,-.102,.528),(x+a*.246,-.102,.902),.052,.067,TEAK)
        B(x,-.11,-.574,1.116,.057,.043,TEAK)
    B(0,-.112,0,.076,.077,1.86,OAK,.01)
    for x in (-.977,.95):B(x,-.123,-.955,.144,.122,.174,COPPER,.018)
    B(0,-.127,-.989,2.772,.163,.075,TEAK,.01)
    p.finish()
    p=Part('CloudLattice',44,28,2)
    for s in (-1,1):
        x=s*.608
        for z in (.595,-.783):
            for j in range(-2,3):
                x0=x+j*.217
                p.box(x0,-.124,z,.024,.041,.437,OAK)
        for i in (-1,1):
            p.box(x+i*.52,-.093,-.082,.045,.027,.91,CHESTNUT)
        p.box(x,-.113,-.327,.704,.036,.059,BOTTLE)
        p.box(x,-.113,.088,.704,.036,.033,BOTTLE)
        for j in (-1,1):
            p.beam((x+j*.335,-.113,-.327),(x+j*.5,-.113,-.14),.035,.037,BOTTLE)
            p.beam((x+j*.335,-.113,.088),(x+j*.5,-.113,-.099),.035,.037,BOTTLE)
    p.finish()
shopfront()
def cabinets():
    # Every display is backed and secured under the timber sill. They remain
    # behind the pilasters, even at doors beside the player capsule.
    for style,name in enumerate(('TeaArchive','Weft','Ledgers','TeaShutter')):
        p=Part(name,39 if style<3 else 51,34,2 if style<3 else 1)
        B=p.box
        for s in (-1,1):
            a=.769*s
            p.panel(a,-.068,1.533,1.429,1.259,[BLACKWOOD,WINE,INDIGO,INK][style],(.29,.41,.64,.49))
            if style==3:
                shutter_slats(p,a,-.11,1.533,1.402,1.222,11,JADE)
                B(a,-.139,1.548,1.42,.042,.093,TEAK)
                p.box(a-s*.562,-.169,1.548,.102,.021,.087,COPPER,.01)
                continue
            if style==0:
                B(a,-.12,1.527,1.43,.119,.04,OAK,.006)
                for j in range(4):
                    k=a+(j-1.5)*.328
                    if j==(0 if s>0 else 3):
                        h=.196
                        p.lathe((k,-.127,1.548),[(0,.072),(h*.8,.103),(h,.112,CHINA)],CELADON,7)
                        shrub(p,k,-.121,1.548+h,.24,13)
                    else:
                        b=R.uniform(.255,.403)
                        B(k,-.122,1.542+.5*b,.232,.146,b,TEAK if j%2 else BOTTLE,.014)
                        B(k,-.193,1.53+.5*b,.121,.019,.172,EGG)
                        B(k,-.203,1.56+.5*b,.071,.006,.041,WINE)
                        B(k,-.13,1.553+b,.245,.156,.051,BRASS,.008)
                    tsubo(p,k,-.134,.923,R.uniform(.283,.414),[POT,CHALK,JADEITE,CHINA][j],BRASS,True,8)
            if style==1:
                # Curved bolts of silk hanging with one exposed edge per roll.
                B(a,-.127,2.047,1.408,.072,.068,BRASS,.009)
                for j in range(5):
                    k=a+(j-2)*.279
                    base=R.uniform(.88,1.49)
                    mat=[CINNAMON,CREPE,JADE,FLAX,INDIGO][(j+s)%5]
                    p.lathe((k,-.126,2.047),[(-.132,.065),(.132,.065)],mat,9,q=ry(pi/2))
                    for i in range(5):
                        z1=base+(2.047-base)*i/5
                        z2=z1+(2.047-base)/5
                        u=sin(i*.76+j*.5)*.017;v=sin((i+1)*.76+j*.5)*.017
                        p.quad((k-.127,-.176+u,z1),(k+.127,-.163+u,z1),(k+.127,-.163+v,z2),(k-.127,-.176+v,z2),mat,(.7,1.08,1.11,.82))
                    p.box(k,-.194,base+.034,.246,.015,.03,ASH)
            if style==2:
                for row,z in enumerate((.922,1.269,1.633)):
                    B(a,-.132,z,1.451,.101,.042,OAK,.005)
                    for j in range(3):
                        x=a+.457*(j-1)
                        wood=[FIR,CHESTNUT,TEAK][(j+s+row)%3]
                        B(x,-.136,z+.172,.439,.117,.273,wood,.014)
                        B(x,-.197,z+.21,.224,.023,.088,BRASS,.006)
                        B(x,-.211,z+.21,.186,.007,.056,CREPE)
                        B(x,-.209,z+.119,.106,.048,.039,BRASS,.008)
            B(a,-.109,2.067,1.47,.027,.087,TEAK)
        p.finish()
cabinets()
def embankment():
    p=Part('DockWindow',72,42)
    # Window atlas: 50/64 of one bay; datum = 32/64 of a 3.287 m storey.
    # Keep the original 40/64 pane and district's fading light untouched.
    B=p.box
    for s in (-1,1):
        B(1.009*s,.004,0.,.129,.118,2.012,CHESTNUT)
        B(.964*s,-.053,0.,.031,.032,1.94,OAK)
    B(0,.008, .924,2.136,.131,.151,TEAK)
    B(0,-.026,.979,2.248,.158,.079,FIR)
    B(0,-.066,-.924,2.271,.171,.127,TEAK)
    B(0,-.116,-.872,2.302,.087,.049,BRASS)
    B(0,.018,0,.136,.107,1.854,BLACKWOOD)
    B(0,-.035,.357,1.943,.043,.055,BLACKWOOD)
    p.finish()
    p=Part('DockLace',34,32,2)
    # Half-height sun screen, framed handhold and a drainage kerf.
    for s in (-1,1):
        for j in (0,1,2):
            p.box(s*(.268+.221*j),-.028,.609,.034,.044,.494,FIR)
        p.box(.713*s,-.029,-1.066,.093,.169,.181,BLACKWOOD,.012)
        p.beam((.713*s,-.022,-1.23),(.713*s,-.122,-.961),.066,.062,BRASS)
    p.box(0.,-.03,.077,1.944,.051,.036,FIR)
    p.box(0.,-.009,-1.287,2.699,.093,.136,TEAK,.01)
    p.finish()
    p=Part('ReedShade',57,38)
    # Ribbed half-deployed bamboo shade on bronze roller; without a plane of
    # specular transparency that may sort against silk or foliage.
    B=p.box
    p.rod((-.483,-.087,.57),(.483,-.087,.57),.051,COPPER,8)
    B(0,-.092,.045,.896,.037,.96,COIR)
    for i in range(9):B(0,-.12,.46-.098*i,.891,.019,.024,FLAX if i%2 else TEAK)
    for s in (-1,1):B(.31*s,-.124,.05,.024,.022,.98,BLACKWOOD)
    B(0,-.11,-.458,.947,.06,.063,BOTTLE,.008)
    p.finish()
    p=Part('RainHeader',78,49)
    # Width at the eave; 9 cm half-round gutter with rolled seam.
    B=p.box
    B(0,-.046,-.43,3.31,.134,.122,CHESTNUT)
    B(0,-.091,-.364,3.306,.104,.061,TEAK)
    p.rod((-1.65,-.101,-.283),(1.65,-.101,-.283),.083,VERDIGRIS,7)
    B(0,-.177,-.239,3.297,.038,.029,BRASS)
    for x in (-1.27,-.49,.34,1.17):
        B(x,-.088,-.463,.117,.174,.222,BOTTLE)
        B(x,-.122,-.378,.17,.121,.14,OAK)
    p.finish()
    p=Part('DropPipe',55,47)
    B=p.box
    p.rod((0,-.126,.16),(0,-.126,2.81),.058,VERDIGRIS,7)
    for z in (.32,1.098,2.493):
        B(0,-.044,z,.188,.068,.128,CAST,.011)
        p.lathe((0,-.126,z),[(-.051,.061),(-.044,.074),(.031,.074)],COPPER,7,caps=False)
    p.rod((0,-.126,2.744),(0,-.087,2.971),.071,PIPETIN,8)
    p.rod((0,-.087,2.94),(0,-.12,3.21),.071,PIPETIN,8)
    p.rod((0,-.126,.226),(0,.009,-.01),.063,CAST,8)
    p.finish()
embankment()
def roofwork():
    # None of these units extends above 26 mm of the finished roof deck.
    p=Part('Scupper',56,42,2)
    B=p.box
    B(0,0,.0066,.746,.458,.0121,CAST,.002)
    for s in (-1,1):
        B(0,s*.208,.0118,.718,.044,.0165,COPPER,.002)
        B(s*.34,0,.0118,.045,.373,.0165,COPPER,.002)
        for j in (-1,1):p.lathe((s*.33,j*.199,.018),[(0,.019),(.005,.016)],BRASS,6)
    for j in range(-8,9):
        B(.037*j,0,.014,.016,.374,.008,PIPETIN)
    B(0,0,.014,.65,.025,.009,COPPER)
    p.finish()
    p=Part('Clearway',52,38,2)
    B=p.box
    B(0,0,.0051,1.048,.686,.0119,CAST)
    B(.0,0,.0131,.959,.604,.0073,VERDIGRIS)
    for s in (-1,1):
        B(s*.501,0,.0132,.041,.686,.0079,SILVER)
        B(0,s*.318,.0132,.949,.041,.0079,COPPER)
        B(s*.309,.308,.0194,.121,.051,.0115,BRASS,.002)
        for j in range(4):
            B(s*.488,j*.186-.275,.018,.042,.032,.007,LIMESTONE,.003)
    for k in range(4):B(0.,-.172+.112*k,.0183,.713,.029,.0068,CAST)
    B(.339,-.061,.019,.097,.224,.011,CHINA)
    p.finish()
    p=Part('LeadFold',48,44)
    B=p.box
    # 3.1 m strip along an existing flat roof, folded return below parapet.
    B(0,.0,.01,3.096,.101,.009,COPPER)
    B(0,.048,.0152,3.09,.017,.004,BRASS)
    for x in (-1.447,-.693,.152,.856):
        B(x,0,.0131,.065,.128,.008,CAST)
    p.finish()
roofwork()
def brellas():
    p=Part('TeaCircle',74,60)
    # A palm-stitched oilpaper canopy, tension ribs hanging from brass
    # ferrules, relieved scallops. All within the existing canopy envelope.
    h=1.999*1.08
    p.lathe((0,0,0),[(.081,.265),(.194,.252),(.25,.235),(.326,.254),(.554,.252),(.619,.265),(.649,.289),(.664,.304)],TEAK,24)
    for z,rad,ht in [(.248,.26,.045),(.551,.259,.037),(.709,.791,.054),(.772,.79,.019),(.047,.352,.034)]:
        p.lathe((0,0,z),[(-ht*.5,rad*.974),(-ht*.31,rad),(ht*.32,rad),(ht*.5,rad*.98,HIGHLIGHT)],BRASS,32,caps=False)
    for s in (-1,1):
        a=(s*1.129,0,0)
        for z,r,w in ((.085,.27,.042),(.421,.277,.032),(.492,.267,.017)):
            p.lathe(a,[(z-.5*w,r*.974),(z-.34*w,r),(z+.41*w,r),(z+.5*w,r*.979)],COPPER,16,caps=False)
        for i in range(14):
            p.at(a,rz(tau*i/14));p.box(0,-.256,.256,.061,.032,.29,FIR,.008)
        p.at()
    for i in range(12):
        p.at((0,0,0),rz(tau*i/12))
        p.rod((0,-.032,1.278),(0,-1.179,h-.249),.017,OAK,6)
        p.rod((0,-.071,h-.052),(0,-1.179,h-.246),.018,TEAK,6)
        p.rod((0,-1.15,h-.24),(0,-1.993,h-.515),.018,TEAK,6)
        p.rod((0,-1.99,h-.49),(0,-2.049,h-.613),.022,BRASS,6)
        p.rod((0,-2.037,h-.682),(0,-2.037,h-.598),.013,OAK,5)
        p.lathe((0,-2.037,h-.698),[(0,.026),(.026,.032),(.044,.016)],BRASS,7)
        p.box(0,-.259,.408,.059,.022,.169,BOTTLE,.007)
        for j in range(2):
            lo=tau/24*j;hi=lo+tau/24
            r=2.051
            z0=h-.65-.171*(j%2);z1=h-.65-.171*(1-j%2)
            def pt(t,z):return (r*sin(t),-r*cos(t),z)
            p.rod(pt(lo,z0),pt(hi,z1),.011,CREPE,5)
    p.at()
    p.lathe((0,0,1.299),[(-.072,.058),(-.042,.085),(.04,.084),(.072,.061)],BRASS,12)
    p.finish()
brellas()
