"""North Works: twin-track piers, astronomical signal mast and lake silhouettes."""
section('06  /  North viaduct, clockwork repeater')
# The eight original spans share this new section, not a whole-district mesh.
master=None
for i in range(8):
    x=-154.+i*44
    name='Bridge_Work_%02d'%i
    if master:
        reuse(master,name,(x,127.,9.27))
        continue
    begin(name)
    for s in S:
        # Three web plates between the fluorescent level strip and the cantilevers.
        y=s*3.806
        truss((-21.89,y,-.779),(21.89,y,-.779),(0,0,.718),29,.121,IRON,ANTIQUE)
        box((0,y,-.861),(43.81,.249,.066),ZINC)
        for k in range(9):
            u=(k-4)*4.79
            box((u,y,-.397),(.217,.318,1.037),STEEL)
            box((u,y+s*.169,-.384),(.172,.046,.319),GOLD)
        u=s*10
        for v in S:
            box((u+v*.977,0.,-1.409),(.186,2.037,2.619),STEEL)
            for z in ((-.341,-3.26,-7.127) if v<0 else ()):
                box((u,0,z),(2.223,2.213,.186),ZINC)
    master=finish();master.location=(x,127.,9.27)
begin('Signal_Meridian',(2.,189.,35.))
centre=V((2.,189.,39.5))
# The sphere is a gimbal with a tilted ecliptic, bearing races and a central drive column.
# Preserve the three luminous hoops and the readable nameplate of the game.
tilt=Matrix.Rotation(.377,3,'Y')@Matrix.Rotation(.304,3,'X')
for radius,z,width,h,col in [(6.052,-.148,.232,.071,IRON),(6.111,0,.213,.261,GOLD),(6.052,.144,.221,.067,ZINC)]:
    ring(centre+tilt@(Z*z),radius,width,h,col,48,tilt)
for j in range(48):
    t=j*tau/48.
    q=tilt@R(t)
    p=centre+q@(X*6.094)
    box(p,(.79 if not j%4 else .4,.092,.334),BELL if j%4 else ZINC,q)
    if not j%6:pipe(p-q@(X*.451),p+q@(X*.358),.138,DRAB,8)
for z,diam in [(33.375,.72),(35.783,1.008),(39.49,1.201),(43.123,.868),(45.367,.521)]:
    post((2.,189.,z),diam,.465,STEEL,16)
    for s in S:
        ring((2.,189.,z+s*.247),diam,.123,.107,BELL,16)
for j in range(7):
    t=j*tau/7
    q=R(t)
    # Far-side rigid spokes at hub level; the deck remains clear by over ten metres.
    beam(centre+q@(X*1.026),centre+q@(X*5.538),.142,STEEL)
    a=centre+q@(X*5.511)
    pipe(a-Z*.326,a+Z*.342,.217,ZINC,8)
for s in S:
    x=2+s*5.9
    pipe((x,189.,36.39),(2+s*5.496,189.,39.61),.265,STEEL,10)
    pipe((2+s*5.467,188.58,39.49),(2+s*5.467,189.47,39.49),.427,IRON,12)
    pipe((2+s*5.467,188.469,39.49),(2+s*5.467,188.581,39.49),.309,GOLD,12)
    for z in (30.117 if s<0 else 32.294,):
        box((2.,188.343,z),(12.384,.316,.105),IRON)
        box((2.,188.162,z),(12.346,.082,.073),BELL)
    # Original pillars and braces remain clear of the receiving-plate leading edge.
    for z in (4.96,9.76,14.56,19.36,24.16,28.25):
        box((x,189.,z),(1.728,1.731,.323),STEEL)
        box((x,189.,z+.204),(1.61,1.61,.102),BELL)
    for j in S:
        box((x+j*.519,188.251,17.84),(.194,.114,24.053),IRON)
        box((x+j*.519,188.168,17.84),(.071,.043,23.914),ZINC)
    beam((x+s*.62,189.,14.591),(x+s*.602,189.,28.214),.165,DRAB)
# Crown: tapered instrument horn and conductor. Fixed, like the original.
lathe((2.,189.,45.255),[(0,.884),(.261,.927),(.47,.714),(.719,.438),(1.492,.313)],BELL,16)
ring((2.,189.,47.775),.474,.135,.149,STEEL,16)
post((2.,189.,48.725),.063,1.904,GOLD)
finish()
# Plate work seen from the glide and from underneath on a missed connection.
for i,(x,y,h,half,offset,dep) in enumerate([(2.,184.,21.96,2.23,3.,5.6),(-6.,149.,23.05,2.37,4.,5.61)]):
    begin('Bridge_Aerial_%d'%i,(x,y,h))
    for s in S:
        tx=x+s*half
        for v in S:
            yy=y+offset*v
            for k in range(4):
                z=h-(k+.15)*h*.25
                box((tx,yy,z),(.908,.921,.312),IRON)
                box((tx,yy,z-.157),(.826,.824,.085),ZINC)
            box((tx,yy-.308,h-6.78),(.422,.093,h*.54),STEEL)
        truss((tx,y-offset,h-.956),(tx,y+offset,h-.956),(0.,0.,.855),7,.123,IRON,GOLD)
        # Stiffeners remain inside the original deck, not an extra rail.
        for j in range(4):
            v=y-offset+offset*(.25+.5*j)
            box((tx,v,h-.972),(.358,.211,.086),BELL)
    if i==0:
        truss((-.731,181.12,21.19),(4.731,181.12,21.19),(0.,0.,.692),7,.089,IRON,GOLD)
        row(177.963,-.566,4.566,22.22,22.786,VENT)
        for side in S:
            for j in range(3):
                box((2.+side*(2.427-.273*j),177.935,22.518),(.089,.167,.815),BELL)
        for v in (-1,1):
            trim(2.+v*2.628,22.733,.267,1.342,STEEL,.18,178.054)
    finish()
section('07  /  Double-deck rail works')
master=None
for i in range(15):
    x=(i-7)*122./3.
    name='Signal_Pier_%d'%i
    if master:
        reuse(master,name,(x,228.,0.))
        continue
    begin(name)
    length=122./3.
    for n,(y,w,high,ht) in enumerate([(-2.897,6.51,14.44,1.83),(4.957,12.17,21.84,2.282)]):
        # Warren web and underside channel on each original beam, open to the lake.
        truss((-length*.498,y,high-ht),(length*.498,y,high-ht),(0,0,ht-.152),18,.192,IRON,ZINC)
        box((0,y,high-ht-.165),(length*.992,.472,.154),STEEL)
        box((0,y-.657,high+.249),(length*.986,.103,.161),ANTIQUE)
        for j in range(7):
            u=(j-3)*5.706
            box((u,y-.267,high+.489),(.258,.766,.966),STEEL)
            if j%2==0:
                box((u,y,high-ht*.5),(.253,.389,ht-.085),IRON)
        for z,c,r in [(3.022,IRON,1.141),(6.397,ZINC,.766),(high-4.396,STEEL,.686)]:
            box((0,n*10.68,z),(2.67+r,2.59+r+n*2.969,.414),c)
        s=2.71 if n==0 else 5.91
        for sign in S:
            v=n*10.68+s*sign
            for dz in (.831,1.16):
                box((0,v,high+dz+1.24),(.456,.461,.162),ANTIQUE)
            box((0,v,high+1.832),(.531,.519,.623),IRON)
        for j in S:
            beam((j*3.,y+.22,high),(j*.786,y+.22+w*.36,high-2.018),.215,IRON)
    # Spatial top beam and ceramic insulated hangers clear all moving stock.
    truss((0,-2.705,22.441),(0,2.705,22.441),(0,0,.654),6,.101,ZINC,IRON)
    truss((0,4.775,29.452),(0,16.584,29.452),(0,0,.871),11,.132,STEEL,ZINC)
    for s in S:
        for j in range(3):
            post((0,10.68+s*3.13,28.832+j*.159),.218,.069,ZINC,8)
    master=finish();master.location=(x,228.,0.)
section('08  /  Opposite bank, stepped workshops')
# An uneven middle horizon grows from the existing rocky shoreline only.
# Keep the north relay sightline, arch bridge and fast rail side clear.
clusters=(.301,.925,1.109,1.737,1.936,2.579,3.826,4.028,4.829,5.117,6.031)
for i,a in enumerate(clusters):
    def beach(angle):
        w=angle+.78
        return max(261/max(abs(cos(angle)),abs(sin(angle))),254)+12+6*sin(3*w)+5*cos(9*w)
    begin('Sky_Neighborhood_%02d'%i,(sin(a)*beach(a),cos(a)*beach(a),16.))
    for k in range(-1,2):
        t=a+k*.061
        r=beach(t)-rng.uniform(2.,7.)
        x,y=r*sin(t),r*cos(t)
        local((x,y,0),R(-t))
        w=rng.uniform(11.3,16.08);d=rng.uniform(12.1,16.)
        z=(21.+(i%3)*7.3)*(1 if k else 1.62)+rng.uniform(-3,3)
        if abs(y)>235. and abs(x)>177.:z*=.76
        box((0,0,1.),(w+3,d+3,21.),mix(LIME,.27))
        box((0,0,6.1),(w+1.46,d+1.46,10.),STEEL)
        box((0,0,10.877),(w+1.61,d+1.61,.316),ZINC)
        box((0,0,(z+11.)*.5),(w,d,z-11.),CITY,limit=(0,1,2,3))
        box((0,0,z-.168),(w+.515,d+.555,.655),IRON)
        for h in (-.79,.21):
            box((0,0,z+h),(w+.601,d+.614,.147),ANTIQUE)
        for s in S:
            box((s*(w*.5-.266),-d*.503,(z+11.)*.5),(.763,.829,z-10.),ZINC)
        if k==0:
            box((0,0,z+2.2),(w*.741,d*.771,4.37),STEEL)
            box((0,0,z+4.861),(w*.568,d*.595,1.55),IRON)
            if i%3==1:
                lathe((0,0,z+5.48),[(0.,3.476),(4.161,2.711),(9.118,.411)],ZINC,8)
                post((0,0,z+16.),.211,6.11,ANTIQUE)
            elif i%3==0:
                for s in S:
                    post((s*2.73,0,z+7.46),.694,4.267,GOLD,8)
                    post((s*2.73,0,z+9.42),.825,.247,STEEL,8)
        elif k<0:
            box((0,0,z+1.566),(w*.543,d*.832,3.13),IRON)
        else:
            box((0.,0.,z+1.523),(w*.873,d*.632,2.97),mix(FIRE,.76))
    local()
    finish()
section('09  /  Illuminated cornices across the lake')
# The original shared Vista generator placed these 80 structures once, author-time.
# Match its survey, not any game RNG. The 80 forward corners were independently
# compared to Lanterns in the V6.4 GLB. Retain the original responsive course at
# h-4-3*k around all four sides (rain and restored-light owners remain untouched).
sites=random.Random(6412)
for bank,datum in enumerate((.49,1.21,2.11,2.75,3.28,4.25,5.23,5.6)):
    m=datum+.185
    begin('Sky_Arcades_%02d'%bank,(sin(m)*beach(m),cos(m)*beach(m),18.))
    for k in range(10):
        a=datum+.039*k
        w=sites.uniform(9,20)
        h=sites.uniform(17,52)
        shade=sites.uniform(.48,.9)
        x,y=sin(a)*beach(a),cos(a)*beach(a)
        # Leave the southern railway's stone arches completely open.
        floor_z=22.051 if y < -246. else -.212
        local((x,y,0.),R(-a))
        core=mix(CITY,shade*.716)
        color=[STEEL,ANTIQUE,mix(IRON,.47),mix(LIME,.36)][(k+bank)%4]
        # Four-sided window and service curtain, with horizontal reveals
        # at the existing lit bands rather than a replacement emission strip.
        levels=[h-4.-3.*j for j in range(k%4,-1,-1)]+[h+.273]
        low=floor_z
        for position,z in enumerate(levels):
            top=z-.218
            if top-low>.82:
                strata=2 if top-low>26. else 1
                for run in range(strata):
                    u=low+run*(top-low)/strata
                    v=u+(top-low)/strata
                    box((0,0,(u+v)*.5),(w+.224,16.21,v-u),core if (position==0 or k%2==0) else color,limit=(0,1,2,3))
                if position==0 and top>floor_z+3.1:
                    for sign in S:
                        box((sign*(w*.5-.384),-8.151,(floor_z+top)*.5),(.811,.544,top-floor_z),color)
                    box((0.,-8.14,top-1.401),(w+.369,.395,.191),ZINC)
            low=z+1.141
        # Crown return, self-supporting mechanical enclosure and rail-ward fins.
        # Preserve old spire-centres at k=0,4,8.
        box((0,0,h+.085),(w+.538,16.55,.339),mix(IRON,.49))
        box((0,0,h+.359),(w+.285,16.283,.128),ZINC)
        box((0,0,h+2.749),(w*.69+.136,12.151,4.591),color,limit=(0,1,2,3))
        box((0,0,h+5.15),(w*.69+.657,12.53,.366),STEEL)
        if k%3!=1:
            row(-6.13,-w*.297,w*.297,h+1.447,h+3.87,mix(VENT,.47))
        kind=(k+bank)%5
        if kind==0:
            for sign in S:
                box((sign*w*.239,0,h+6.828),(1.156,9.,3.351),color)
            box((0,0,h+7.998),(w*.524,9.43,.496),STEEL)
        elif kind==1 and k%4!=0:
            # Low sawtooth crown on the industrial bank.
            for s in S:
                box((0,s*2.579,h+6.183),(w*.583,5.341,.25),mix(IRON,.68),Matrix.Rotation(-s*.328,3,'X'))
                box((0,s*2.33,h+5.743),(w*.463,3.81,.883),color)
        elif kind==2:
            ring((0.,0.,h+6.571),2.751,.142,2.551,DRAB,8)
        elif kind==3:
            for sign in S:
                box((w*.189*sign,0.,h+5.711),(w*.17,8.432,.791),color)
        else:
            # Tapered masonry bell housing. The wind tower remains the hero.
            lathe((0.,0.,h+5.274),[(0.,3.47),(.663,3.51),(1.86,2.711),(4.391,.411)],IRON,8)
            post((0,0,h+9.81),.315,.607,ANTIQUE)
    local()
    finish()
