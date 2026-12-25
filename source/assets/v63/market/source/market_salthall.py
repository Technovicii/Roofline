"""Silkwater Basin / white salt works. All core load-bearing surfaces
come from the same quays survey at authoring time and in the runtime.
The paper warehouse and lamp island now meet in this actual working loft."""
from quay_art import *
from market_trade import jar

# No invisible blockers in the work bay: posts are foot-sized or larger
# and each gets an exported collision locator. No scripted traversal.
SEAL='7f3c33'
SALMON='e58357'
CELADON='57a093'
SHELL='fbe4ab'
BEAM='w93522f'
LINEN='dbd5bb'
SHADE='g325a5b'
CHALK='d4ece4'
def post(x,n,height,r=.21):
    p=V((x,n,0.))
    box(p+Z*height*.5,(r*2.,r*2.,height),BEAM)
    col('SaltJamb',p+Z*(height*.5),(r*2.,r*2.,height))
    box(p+Z*.188,(r*2.18,r*2.18,.372),SLATE)
    for z in (.41,height-.49,height-.21):
        box(p+Z*z,(2.075*r,2.075*r,.133),COP)
    return p+Z*height

def wear(p,q=Q):
    u=trans(p,q)
    # Tide-cut notch in the step; unlike the decorative barge cornice,
    # the teal lip is level with each actual place where hands can get hold.
    for s in (-1.,1.):
        for k in (0,1):
            box(u(.188*s,-.024,-.243-.182*k),(.407,.036,.066),PAP,q@ry(.46*s))
    for s in (-1.,1.):
        box(u(s*.861,-.027,-.132),(.871,.034,.143),JADE,q)
        box(u(s*.912,-.051,-.138),(.111,.027,.144),TEA,q)
def linen(p,q,r,d):
    u=trans(p,q)
    flat(u(0,0,.021),r,d,TEA,q)
    flat(u(0,0,.028),r-.08,d-.137,CELADON,q)
    for i in (-1.,1.):
        flat(u(i*(r*.5-.175),0,.036),.079,d-.14,SHELL,q)
        for j in (-1.,1.):
            flat(u(i*(r*.5-.178),j*(d*.5-.25),.041),.211,.208,COP,q@rz(.785))
    # An abstract mineral crystal, repeated on both ends of the shipment.
    for rad,t,z in [(.61,INK,.039),(.491,PAP,.044),(.339,TEA,.049),(.169,SHELL,.054)]:
        flat(u(0,0,z),rad,rad,t,q@rz(pi*.25))

def kilnsign():
    # A left-facing wind mark on the opposite wall is visible under the
    # roller before exiting the loft. It points at the real corner, not
    # at a gap between buildings. Keep all relief at wall/paint depth.
    a=V((145.946,-76.282,5.567))
    q=rz(-pi/2);u=trans(a,q)
    plaque(u(.307,0,0),'北 炉',1.774,.656,TEA,PAP,-pi/2)
    box(u(-.937,0,0),(.727,.151,.656),SEAL,q,.036)
    for i in (-1.,1.):
        box(u(-.988,-.087,.095*i),(.317,.039,.082),SHELL,q@ry(-i*.647))
    # Both approaches align with the same crest. Inset paint, not
    # standing route markers: it never blocks side approaches or a camera.
    for x,n,z,rot in ((127.367,-78.,4.886,-pi/2),(142.59,-74.748,4.145,0.)):
        u=trans(V((x,n,z)),rz(rot))
        for k in (-1.,1.):
            flat(u(k*.547,0),.106,.972,CELADON,rz(rot))
            flat(u(k*.547,.361,.004),.119,.19,PAP,rz(rot))
            for i in (0,1):
                flat(u(k*.197,.129-i*.288,.005),.449,.106,JADE if i else SHELL,rz(rot-.462*k))
    # The side of the loft is tall enough to pass standing; preserve
    # the full width and add only a narrow mint counterfoil on the floor.
    for k in range(6):
        flat(V((136.108+k*.824,-74.352,4.136)),.629,.079,JADE if k%2==0 else TEA)

def dryingfloor():
    # Tall openings on three sides; enough room for a camera to swing inside
    # without accidentally closing the player's stronger dock-side entry.
    new('SaltGallery',V((136.,-76.,0)))
    for x,n,h in [(131.33,-69.34,6.65),(140.68,-69.34,6.65),(131.34,-73.52,6.65),
                  (131.36,-79.68,3.70),(138.86,-79.74,6.65),(140.69,-79.72,6.65),
                  (143.92,-79.58,3.70),(143.89,-74.32,3.70),(143.86,-70.69,5.24)]:
        post(x,n,h)
    # The east loading ledge and north balcony are not walls.
    for n,x0,x1 in [(-69.34,131.16,140.68),(-73.52,131.16,140.68),(-79.74,135.63,140.68)]:
        box(((x0+x1)*.5,n,6.58),(x1-x0,.248,.16),INK)
        for i in range(int((x1-x0)/.63)):
            v=V((x0+.26+.63*i,n,6.77))
            box(v,(.131,.537,.184),COP)
    # Pinned, timber-framed north wall, leaving the loading steps exposed.
    for x,hue in [(131.972,SEAL),(138.575,TEA)]:
        w=1.113 if x<133 else 3.27
        p=V((x,-69.27,0))
        box(p+Z*3.34,(w,.221,6.58),BEAM)
        col('ScaleWall',p+Z*3.30,(w,.24,6.60))
        box(p+Z*3.3,(w-.117,.269,6.24),hue)
        for k in (0,1):
            z=1.72+3.011*k
            box(p+Z*z,(w-.201,.284,1.88),SHADE)
            for i in range(1,6):
                box(p+Z*z+X*(i-3)*(w-.226)/5.,(.052,.298,1.846),BAM)
            for i in (-1.,1.):
                box(p+Z*(z+.49*i),(w-.189,.299,.075),BAM)
    plaque((134.719,-68.907,6.17),'盐 行 · 晒 楼',3.71,.704,TEA,SHELL,pi)
    for x in (132.96,136.477):
        c=V((x,-68.85,5.32))
        pearl(c)
        pole(c+Z*.293,c+Z*.777,.033,COP,6)
    wear(V((134.677,-69.,1.77)),rz(pi))
    wear(V((134.677,-71.46,3.74)),rz(pi))
    wear(V((142.611,-73.9,5.89)))
    wear(V((141.,-72.,7.50)),rz(pi*.5))
    linen(V((133.111,-77.669,4.11)),rz(-pi/2),2.912,2.966)
    linen(V((139.555,-72.03,7.50)),rz(-pi/2),2.762,2.161)
    # Saltern screens below the apron, not a forbidden passage.
    for i in range(4):
        p=V((132.017+3.533*i,-79.763,2.84))
        box(p,(1.382,.196,1.436),BEAM)
        box(p,(1.178,.216,1.273),SHADE)
        for j in (-1,0,1):
            box(p+Z*.311*j,(1.153,.231,.054),BAM)
    # Physical anti-clipping wall behind the lower glass panels only.
    box((137.48,-79.738,1.879),(12.12,.157,3.737),'c563e31')
    col('SaltBack',(137.48,-79.738,1.879),(12.12,.212,3.737))
    # Relief tiles adhering to the back, at the side of the walk-through.
    for j in range(5):
        a=V((132.09+2.14*j,-79.447,.36))
        box(a+Z*.497,(1.821,.365,1.714),WALNUT)
        box(a+Z*.527,(1.707,.420,1.526),TEA)
        col('SaltBackBox',a+Z*.493,(1.81,.42,1.711))
        for k in range(3):
            b=a+Z*(.453*k)
            for m in range(3):
                v=b+X*((m-1)*.54)
                box(v,(.496,.477,.387),PLANK)
                box(v+Y*.241,(.241,.032,.083),INK)
    plaque((131.22,-76.69,3.421),'灯 楼 · 晒 盐 行',4.14,.57,TEA,PAP,-pi/2)
    # Rolling press: the real underside is at 5.39 (1.28 m headroom).
    a=V((138.87,-78.085,5.39))
    box(a+Z*.794,(.777,3.751,.927),SEAL)
    box(a+Z*.24,(.674,3.751,.478),BEAM)
    for i in (-1.,1.):
        box(a+X*i*.32+Z*.103,(.126,3.751,.205),COP)
        for j in range(12):
            v=a+X*i*.365+Y*((j-5.5)*.306)+Z*.154
            box(v,(.058,.124,.282),PAP if j%2 else INK,rx(.34))
        plaque(a+X*i*.411+Z*.726,'压 盐 · 低 梁',2.573,.472,INK,WHITE,i*pi/2)
    kilnsign()
    # Opposite strip deliberately has full clearance.
    for n in (-76.11,-79.85):
        for j in range(7):
            flat(V((137.344+j*.598,n,4.138)),.41,.068,SHELL)
    finish()

def millworks():
    for k,(x,n,z,rot) in enumerate([(147.698,-72.109,9.8,pi/2),(153.89,-62.493,11.7,0)]):
        p=V((x,n,z))
        new('SaltDryingApproach_'+str(k),p)
        linen(p,rz(rot),3.133,2.434)
        if not k:
            wear(V((146.,-72.109,9.8)),rz(-pi*.5))
            plaque((145.849,-73.925,8.33),'北 炉 · 灯 楼',3.408,.694,INK,PAP,-pi*.5)
        else:
            wear(V((153.89,-64.,11.7)))
            plaque((155.971,-64.142,10.237),'北 炉 · 借 风',3.886,.696,SEAL,PAP)
        finish()
    # A long bed of salt, raked by hand. A free diagonal run cuts no corners.
    p=V((156.819,-76.,9.80));new('DriftBed',p)
    box(p+Z*.276,(2.839,7.488,.554),TEA)
    box(p+Z*.574,(2.606,7.239,.119),WALNUT)
    col('SaltBed',p+Z*.458,(2.744,7.331,.917))
    for i in range(9):
        b=p+Y*(i-4)*.777
        for j in [-1,0,1]:
            lathe(b+X*j*.807+Z*.579,[(.0,.524),(.174,.462),(.361+.078*sin(i*3.88+j),.111)],CHALK if (i+j)%3 else SHELL,6)
    for i in (-1.,1.):
        b=p+X*i*1.275
        box(b+Z*.71,(.111,7.6,.438),BAM)
        box(p+Y*i*3.639+Z*.71,(2.471,.111,.438),BAM)
    finish()
    # The frame nearest the vent has open braces, not a solid invisible tower.
    o=V((154.,-52.21,20.04));new('WindKiln',o)
    wear(o)
    wear(V((154.,-48.89,21.27)))
    for sign in (-1.,1.):
        x=154.+sign*2.378
        for n,b,t in [(-51.,11.7,19.27),(-47.011,11.7,20.43)]:
            center=V((x,n,.5*(b+t)))
            box(center,(.301,.315,t-b),BEAM)
            col('FluePost',center,(.308,.323,t-b))
            for h in (b+.211,b+1.321,t-1.173,t-.279):
                box((x,n,h),(.351,.351,.164),COP)
        beam((x,-50.87,15.359),(x,-47.024,19.588),.121,TEA)
        beam((x,-50.931,18.99),(x,-47.022,15.249),.121,TEA)
        box((x,-49.038,14.82),(.176,4.15,.191),INK)
        # The bearings for an active wooden winnower above the recovery deck.
        p=V((x,-52.308,17.981))
        piece(p+Z*1.731,Q,.586,2.78,'376b7c')
        pearl(p-Z*1.207)
        for z in (16.059,17.91,18.951):
            box((x,-51.545,z),(.195,1.43,.161),BEAM)
    plaque((154.,-52.421,18.69),'灯 楼 · 接 风 台',3.538,.593,TEA,PAP)
    for s in (-1.,1.):
        pole((154.+s*1.411,-52.323,18.888),(154.+s*1.411,-52.144,19.54),.032,COP,6)
    # Re-entry net: physical planks with a taut brass inlay, never a trampoline.
    for i in range(6):
        flat(V((154.,-45.52-.563*i,11.731)),5.214,.029,TEA)
    for i in range(8):
        flat(V((151.554+i*.697,-46.93,11.732)),.029,3.061,TEA)
    # Two ceramic emission rings line the rim. Flight-adjacent embellishment
    # stays flush with the actual floor, leaving the entire centre clear.
    b=V((154.,-56.65,11.734))
    inlay(b,3.574,.084,SEAL,32)
    for k in range(16):
        q=rz(pi*k/8.)
        flat(b+q@Y*3.625,.156,.212,COP,q)
    finish()

def build():
    section('14  /  Sea salt: undercroft · press · drying terrace · flue')
    dryingfloor()
    millworks()
    beacon()

def beacon():
    # Guo's own paper star is still missing from the ledger when he writes
    # the letter. Only his real reply completes the print. The plaque hangs
    # high between the original east pillars, leaving their floor open.
    q=rz(-pi/2)
    a=V((157.147,-15.,31.914))
    u=trans(a,q)
    new('HomewardRoll',a)
    box(a,(4.718,.17,1.677),INK,q)
    col('HomewardRoll',a,(.195,4.717,1.677))
    for s in (-1.,1.):
        x=s*1.853
        pole(u(x,0,.768),u(x,0,1.309),.035,COP,6)
        box(u(s*2.309,-.089,0.),(.104,.113,1.716),BEAM,q)
        box(u(0,-.089,s*.801),(4.711,.113,.076),BRASS,q)
        box(u(0,.089,s*.801),(4.711,.113,.076),BEAM,q)
        box(u(s*2.308,.089,0.),(.111,.113,1.701),BEAM,q)
    # The name slips are individually printed, not a network leaderboard.
    # Small square stars flank a single larger envelope kept for the clerk.
    def star(p,r,tint,shadow):
        pts=[p-q@Y*(r*.244)]
        for i in range(10):
            angle=i*tau/10
            v=r*(1. if i%2==0 else .518)
            pts.append(p+q@V((v*sin(angle),.0,v*cos(angle))))
        for i in range(10):
            mesh([pts[0],pts[1+(i+1)%10],pts[i+1]],[(0,1,2)],tint if i%2 else shadow)
    for j in (-1.,1.):
        for x in range(3):
            for y in (-.327,.327):
                p=u(j*(.909+x*.516),-.119,y+.035*sin(x*2.117+y))
                box(p,(.422,.056,.538),SHELL,q)
                box(p-q@Y*.036-Z*.165,(.242,.031,.027),SEAL,q)
                star(p-q@Y*.047+Z*.036,.166,SALMON,AMBER)
    plaque(u(0,-.151,-.444),'郭',.774,.518,SEAL,WHITE,-pi*.5)
    star(u(0,-.153,.207),.516,'5d704d','646044')
    star(u(0,-.195,.207),.426,INK,INK)
    finish()
    p=u(0,-.26,.207)
    new('GuoHomeStar',p)
    star(p,.49,AMBER,WHITE)
    finish()
