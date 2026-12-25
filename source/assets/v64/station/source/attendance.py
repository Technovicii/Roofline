"""Night-shift instruments in the two boarding-house loops.

Only the small split flap pivots move. The plate, brass pins and shell share
a static mesh. All measured dimensions are in metres east / north / up.
"""
from ring_kit import *

def scoreboard(tag,x,n,z,angle,paint):
    pivot=V((x,n,z))
    q=rz(angle)
    def u(s,t,h):
        return pivot+q@V((s,t,h))
    new("Cabinet_"+tag,pivot)
    # Sealed body on a single stone curb; the approach along the painted
    # gutter remains entirely clear. The reverse face reads from the lake.
    take('PunchCabinet',u(0.,0.,1.113),(2.114,.789,2.226),q)
    box(u(0,0,.108),(2.24,.926,.216),DRAB,q,.04)
    box(u(0,0,.638),(1.784,.672,.913),paint,q,.038)
    for s in S:
        box(u(s*.898,0.,.633),(.127,.728,.911),COPPER,q,.016)
        box(u(s*.924,0.,1.576),(.209,.768,1.069),BLUE,q,.039)
        # Flush brass rosettes and diagonal slots beside the hand crank.
        for k in (0,1):
            cyl(u(s*.924,-.385,1.201+.71*k),.047,.033,BELL,9,q@rx(pi*.5))
        cyl(u(s*1.039,0.,1.463),.211,.157,COPPER,12,q@ry(pi*.5))
        cyl(u(s*1.094,0.,1.463),.148,.104,NICKEL,10,q@ry(pi*.5))
    for k in range(6):
        box(u((k-2.5)*.225,-.352,.581),(.146,.045,.466),BLUE,q,.012)
        box(u((k-2.5)*.225,-.382,.569),(.094,.021,.183),DRAB,q)
        box(u((k-2.5)*.225,-.369,.743),(.118,.021,.052),STRAW,q)
    box(u(0.,.313,1.583),(1.693,.107,1.144),BLUE,q,.023)
    box(u(0.,0.,1.039),(2.081,.769,.138),COPPER,q,.031)
    box(u(0.,0.,2.003),(2.128,.783,.323),paint,q,.026)
    box(u(0.,-.026,2.185),(2.176,.857,.095),BELL,q,.024)
    box(u(0.,-.012,2.237),(2.193,.876,.076),BLUE,q,.022)
    for side in S:pole(u(side*.804,-.061,1.464),u(side*1.035,-.061,1.464),.084,BELL,9)
    labels={"East":"东  宿    ·    夜 班","West":"西  厂    ·    夜 班"}
    letters(u(0.,-.403,2.003),labels[tag],1.536,.205,HALO,angle)
    for s in S:
        box(u(s*.924,-.403,2.003),(.219,.042,.078),STRAW,q)
    finish()

    # Both faces share the same local horizontal axis. The runtime only
    # turns these inserts, never the frame or the collision shape.
    for name,txt,body,ink in [("Wait","换  班",BORDEAUX,CHALK),("In","到  班",PINE,SEA)]:
        new("Moving_"+tag+name,u(0.,-.061,1.464))
        box(u(0.,-.061,1.464),(1.615,.103,.704),body,q,.026)
        for s in S:
            box(u(0.,-.122,1.464+s*.311),(1.549,.014,.019),BELL,q)
            for h in (1.374,1.464,1.554):
                cyl(u(s*.709,-.124,h),.026,.021,ink,7,q@rx(pi*.5))
        letters(u(0.,-.127,1.464),txt,1.168,.465,ink,angle)
        finish()

def soleplate(x,n,z,w,d,angle=0.):
    # Broad, ridged reinforcement rather than a thin exact jump marker.
    v=V((x,n,z))
    q=rz(angle)
    box(v+V((0,0,.021)),(w,d,.034),COPPER,q,.009)
    for sign in S:
        box(v+q@V((0,sign*(d*.5-.084),.041)),(w-.081,.069,.012),STRAW,q)
        for side in S:
            cyl(v+q@V((side*(w*.5-.127),sign*(d*.5-.188),.048)),.049,.019,DRAB,6)
    for j in range(7):
        box(v+q@V((w*.109*(j-3),0.,.048)),(.041,d*.573,.021),BELL,q)

def setup():
    section("19 | Night shift")
    # Off-axis so a person coming up through the hatch sees the handover
    # panel next to the runner rather than behind the character's head.
    scoreboard("East",138.851,-14.426,8.2,pi*.5-.317,PEACOCK)
    scoreboard("West",-129.86,-21.881,10.2,-.511,CLAY)
    new("AshHatch",(-133.,-32.,6.))
    soleplate(-133.313,-38.333,4.42,2.941,1.228,-.162)
    soleplate(-132.694,-26.447,8.23,2.593,1.217)
    # Riveted arch on the aisle wall and a pair of swept corner strips.
    # These are visible when leaving the low pipe, before a jump is due.
    plaque((-133.893,-42.555,6.628),'滑  管    ·    登 台 换 班',5.898,.798,CLAY,CHALK,pi)
    for s in S:
        x=-133.893+s*2.404
        pole((x,-42.539,7.028),(x,-42.539,9.84),.037,DRAB)
    for offset in (-.427,.259):
        p=V((-134.162+offset,-40.253,4.467))
        line(p+V((-1.107,0,0)),p,.112,BELL)
        line(p,p+V((.672,.484,0)),.112,BELL)
    # The stair approaches this message, not a gap. It gives the two
    # verbs once and remains a useful visual landmark on the way back.
    finish()
    new("HouseShift",(141.8,-8.86,5.093))
    plaque((141.901,-8.913,5.778),'沿 墙    ·    翻 柜 换 班',5.032,.826,BLUE,CHALK,0.)
    for s in S:
        x=141.901+s*2.133
        box((x,-8.844,5.764),(.106,.084,1.131),COPPER)
    # Parallel copper drain at the turn after the horizontal wall. Leave
    # the platform centre clear to take the next jump on either flank.
    for y in (-11.778,-12.091):
        stripe=V((155.336,y,3.828))
        line(stripe+V((-1.397,0,0)),stripe+V((1.397,0,0)),.126 if y>-12 else .061,BELL)
    finish()

