"""Elevated switchgear outside Yuntai West.

The lower inspection floor, exposed shutter teeth and the old crossing
street share one footprint. The overhead ring doubles as a sight line
towards the sawtooth factory and the existing high bridge.
"""
from ring_kit import *

C=-110.25
N=-2.28
L=5.372
H=10.876
R=9.18
RED='m884437'
FELT='m52494a'
BRONZE='mbd8555'

def tang(i,r,h):
    a=i*pi/8
    return V((C+cos(a)*r,N+sin(a)*r,h))

def works():
    section("20 | Return ash turntable")
    new("Ashwheel_Platform",(C,N,3.))
    # A fixed drum and two square bearing seats. Lower stair landings
    # remain clear; there is no collision across the through street.
    lathe((C,N,0),[(0.,2.746),(.39,2.746),(.592,2.23),(1.061,2.08),(1.24,2.34),(4.592,2.34),(4.91,2.692)],FELT,16)
    for i in range(16):
        q=rz(i*pi*.125)
        take('Bearing',tang(i,2.183,2.46),(.368,.985,4.92),q)
        for mode in [1.846,3.479]:
            box(tang(i,2.342,mode),(.094,.226,.144),BRONZE,q,.011)
        if i%2==0:box(tang(i,2.396,2.746),(.166,.194,2.953),RED,q)
    for h,r,m in [(.404,2.739,NICKEL),(1.213,2.374,BRONZE),(3.847,2.439,CLAY),(4.117,2.42,PEACOCK)]:
        ring((C,N,h),r,.105,.214,m,16)
    # Northeast and southwest feeds. Neither stair crosses the centre.
    deck(C,N,L,8.472,8.691,'p7b7467',RED,.493,'MetalTable')
    for i in (2,6,10,14):
        beam(tang(i,2.21,2.79),tang(i,5.121,4.889),.279,RED)
    ramp((-95.774,N,0.),(C+4.236,N,L),3.861,'p839197',RED,True)
    ramp((-122.262,-19.756,0.),(-122.262,-6.733,L),3.07,'p879595',RED,True)
    deck(-122.262,-5.318,L,3.07,2.83,'p879595',RED,.442,'MetalTable')
    footbridge((-120.727,-5.318,L),(C-4.236,-5.318,L),2.811,'p879595',RED,tag="MetalTable")
    for xx,n,h in [(-122.146,-5.31,L),(-119.647,-5.743,L),(-102.026,-2.971,3.021)]:
        cast_post(xx,n,h-.452,r=.196,mat=RED)
    # Raised gear boxes are separate, walkable contacts. The central
    # service spine can be climbed without ever touching the outside roofs.
    for i,(n,z,w,d) in enumerate([(-2.39,6.663,3.298,3.172),(1.644,8.111,3.416,2.544),(3.929,9.393,3.031,1.861)]):
        deck(C,n,z,w,d,'p9e7b5b',CLAY,.542,"MetalTable")
        edge((C-w*.5,n-d*.5,z+.005),(C+w*.5,n-d*.5,z+.005))
        if not i:
            cyl((C,n,5.771),1.425,.724,BLUE,12)
            ring((C,n,5.908),1.431,.174,.136,BELL,16)
            take("Gearcase",(C,n,5.757),(2.752,2.714,.772))
        else:
            for sign in S:
                x=C+sign*(w*.5-.314)
                p=(x,n,z-.55)
                foot=(x,1.717 if i==1 else 1.961,L)
                beam(foot,p,.162,BLUE)
                if i==1:take("Gearcase",(x,n,(L+z-.552)*.5),(.161,.161,z-.552-L))
    # Street-level signs stay below deck level to preserve lines of sight
    # for the running camera, particularly when turning out of the south ramp.
    plaque((-122.198,-6.658,4.636),"回 炉    ／    检 修 梯",3.425,.641,CLAY,CHALK,0.)
    plaque((C+2.83,N+4.412,4.636),"←  下 层    ／    东 梯",4.781,.689,BLUE,CHALK,pi)
    finish()

def tooth(i):
    # Rectangular contact on every individual tooth. Small overlapping
    # corners meet on alternating metal gauges rather than coplanar faces.
    a=i*pi*.125
    q=rz(a)
    height=H+(i%2)*.009
    r=R
    new_edge=tang(i,r,height)
    def at(x,n,z):
        return new_edge+q@V((x,n,z))
    block("Turntable",at(0,0,-.329),(3.493,4.391,.658),'p956959' if i%2 else 'p767f86',q)
    for side in S:
        box(at(side*1.734,0,-.289),(.129,4.358,.504),RED,q)
        for n in (-1.49,0.,1.49):
            box(at(side*1.759,n,-.341),(.211,.176,.421),BRONZE,q,.012)
    box(at(1.521,0,.022),(.076,3.772,.024),STRAW,q)
    for side in S:
        if (i+side)%16 in (3,9):
            edge(at(-1.663,side*2.165,.009),at(1.656,side*2.165,.009))
            for j in range(5):
                box(at((j-2)*.534,side*1.829,.025),(.216,.17,.022),MINT,q)
    for k in (-1,0,1):
        box(at(-1.355,.995*k,.027),(.112,.423,.031),NICKEL,q)
    # Accompany the edge with spring shoes, not spikes above foot height.
    box(at(0.,0.,-.689),(2.718,1.463,.47),BLUE,q)
    for off in S:
        box(at(off*.762,0.,-.927),(.243,1.598,.538),RED,q)
    for side in S:
        pole(at(-1.323,side*.694,-.979),at(1.323,side*.694,-.979),.149,BELL,9)

def crown():
    new("Ashwheel_Overhead",(C,N,H))
    for i in range(16):
        if i in (3,9):continue
        tooth(i)
    # Ribbed rail is below the open cuts, so one can fall cleanly
    # into the yard, not clip through a painted but nonexistent deck.
    for i in range(16):
        j=(i+1)%16
        if i in (2,3,8,9):continue
        for r in (8.53,10.04):
            beam(tang(i,r,H-1.24),tang(j,r,H-1.24),.142,RED)
            beam(tang(i,r,H-1.24),tang(j,r,H-.642),.104,BRONZE)
    # Four honest bearings on the outside carry the elevated walkway.
    # Coordinates deliberately spare the public path near north=4.
    for i in (1,6,8,13):
        loc=tang(i,R+.519,0.)
        if i==8:loc.y=.521
        if i==1:loc.y=-.334
        cast_post(loc.x,loc.y,H-.807,r=.283,mat=CLAY)
        for s in S:
            beam((loc.x,loc.y,7.895),tang(i+s*.43,R,9.967),.253,RED)
            cyl((loc.x,loc.y,5.134+.213*s),.452,.138,BRONZE,8)
    # The south chute projects over the service road. Headroom at the
    # lower intersection exceeds four metres.
    deck(C,-15.673,H,5.413,5.129,'p908177',RED,.713,"MetalTable")
    for side in S:
        x=C+side*2.346
        cast_post(x,-16.031,H-.621,r=.211,mat=RED)
        box((x,-15.677,H+.033),(.071,4.23,.038),STRAW)
    edge((C-2.664,-18.229,H+.017),(C+2.664,-18.229,H+.017))
    edge((C-1.611,N+R+1.721,H+.016),(C+1.668,N+R+1.721,H+.016))
    plaque((C,-18.308,10.218),"回 炉 转 盘    ／    01",4.946,.688,RED,HALO)
    # A broad amber V points toward the old flyover above the factory.
    for i in S:
        line((C+.644+i*.561,N+R-.334,H+.041),(C+.744,N+R+.416,H+.041),.184,STRAW)
    finish()

def leads():
    # Plates and drains lie entirely on the original roof footprint.
    new("Ashwheel_Approach",(-110.,-23.,9.34))
    edge((-118.955,-26.43,9.366),(-118.955,-21.726,9.366))
    edge((-113.326,-20.521,9.352),(-107.167,-20.521,9.352))
    for x in (-118.341,-101.616):
        box((x,-32.292,9.363),(.252,20.738,.043),DRAB)
        for n in (-39.74,-31.576,-26.733):
            box((x,n,9.391),(.36,.683,.039),PINE)
            for j in S:
                box((x+.096*j,n,9.414),(.062,.597,.016),FELT)
    for n in (-37.942,-31.669,-25.614):
        box((-110.,n,9.352),(15.93,.059,.027),FELT)
    # Pairs of old cable fairleads on the return side.
    for x in (-111.939,-107.135):
        for y in (-38.371,-40.222):
            cyl((x,y,9.378),.347,.087,DRAB,10)
            for s in S:box((x+.213*s,y,9.398),(.152,.614,.067),BELL)
        pole((x,-38.373,9.414),(x,-40.262,9.414),.102,CLAY,9)
    finish()
    new("Ashwheel_Prepare",(-125.,-27.,10.2))
    edge((-125.018,-29.924,10.212),(-125.018,-22.786,10.212))
    # Old porcelain rail plaque suspended on the east washroom wall.
    plaque((-124.738,-27.96,9.061),"←   洗 灰 房    ／    三 层",6.283,.962,PINE,CHALK,pi*.5)
    for n in (-27.33,-25.821,-24.321):
        for sign in S:
            line((-126.642,n+sign*.485,10.233),(-125.994,n,10.233),.138,BELL)
    # Last washhouse roof panel. Parallel strips stay below the wing
    # plane and give the eye an edge before the six-metre crossing.
    for y in (-23.733,-24.002):
        line((-131.613,y,10.245),(-127.26,y,10.245),.074,STRAW)
    for y in (-30.959,-33.16,-34.118):
        box((-126.98,y,10.213),(2.988,.056,.02),DRAB)
    # Landing inside the old high approach, outside the crossing width.
    edge((-111.467,12.522,10.914),(-104.923,12.522,10.914))
    finish()

def setup():
    works()
    crown()
    leads()

