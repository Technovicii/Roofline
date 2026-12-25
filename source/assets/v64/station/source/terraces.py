"""Westbound flue to the roof of the firing shed. Eastbound projector
bleachers to the wind tower. The ring's public stairs stay unobstructed."""
from ring_kit import *
PEAK=-161.21

def views():
    section('26 / Third shift overpass')
    new('IronGate_Launch',(PEAK,133.,13.))
    deck(PEAK,159.63,10.98,4.71,6.16,'p95716b',CLAY)
    ramp((PEAK,156.55,10.98),(PEAK,145.,16.34),3.68,'p987574',PEACOCK,True)
    deck(PEAK,142.63,16.34,4.71,4.74,'p937773',CLAY)
    footbridge((-171.34,142.63,16.34),(PEAK-2.355,142.63,16.34),3.18,OLD,CLAY)
    deck(-171.34,142.63,16.34,3.42,3.18,OLD,CLAY)
    ramp((-171.34,130.18,10.25),(-171.34,141.04,16.34),3.42,OLD,CLAY,True)
    # Upper ledge and the second pull over a freight roof.
    deck(PEAK,133.5,18.08,4.281,4.56,'p967453',CLAY)
    deck(PEAK,128.52,19.966,5.32,4.6,'p886652',CLAY)
    ramp((PEAK,126.22,19.966),(PEAK,117.11,23.843),4.4,'p946f6e',CLAY)
    deck(PEAK,114.023,23.843,5.74,6.174,'p97775f',CLAY)
    # Anchored truss legs rise beside the through ways.
    for s in S:
        for n,h in ((157.52,10.43),(142.031,15.79),(133.65,17.53),(113.536,23.293)):
            cast_post(PEAK+s*1.768,n,h,0.,.175,CLAY)
        cast_post(PEAK+s*2.41,128.9,9.166,10.25,.19,CLAY)
        cast_post(-171.34+s*1.271,142.94,15.79,0.,.205,CLAY)
    # Public via the covered transfer stairs, rather than a locked upper room.

    finish()

def balconies():
    new('EveningArcade',(-73.,178.,12.))

    footbridge((-114.5,179.327,12.),(-111.144,179.327,13.125),4.41,OLD,PEACOCK)
    footbridge((-114.5,185.66,12.),(-107.5,185.66,14.4),3.188,OLD,PEACOCK)
    footbridge((-82.5,168.17,14.4),(-77.,168.17,10.1),3.165,OLD,PEACOCK)
    footbridge((-59.,185.43,10.1),(-53.5,185.43,8.6),3.746,OLD,PEACOCK)
    footbridge((-68.23,164.5,10.1),(-68.23,159.5,11.),3.722,OLD,PEACOCK)
    footbridge((-49.,165.,8.6),(-49.,157.5,6.9),3.322,OLD,PEACOCK)
    # Western descent around the bleachers, returning from the tower.
    ramp((-50.471,180.81,8.6),(-36.5,180.81,15.22),4.36,LARCH,PEACOCK,True)
    deck(-34.123,180.81,15.22,4.754,4.36,LARCH,PEACOCK)
    footbridge((-34.123,178.63,15.22),(-34.123,171.41,15.22),3.971,LARCH,PEACOCK)
    deck(-34.123,168.18,15.22,5.93,6.46,LARCH,PINE)
    deck(-29.964,166.716,7.52,5.072,4.11,OLD,PINE)
    for s in S:
        cast_post(-34.484+s*1.42,180.91,6.07,8.6,.189,PEACOCK)
        cast_post(-34.534+s*1.42,168.73,6.07,8.6,.211,PINE)
        cast_post(-28.973,166.716+s*1.682,6.97,0.,.173,PINE)
    finish()
def build():
    views()
    balconies()
    theatre()
    steel()
    wayfinding()
    exits()

def theatre():
    """The shift cinema. A tiny silhouette of Cloudline local crosses a
    mountain diorama; two wide curtains hide the return completely.
    This is a public roof: the two aisles and the cross path stay open."""
    section('27 / Workers cinema')
    x=-95.; y=187.19; h=14.4
    new('Shift_Repertory',(x,y,h))
    # The curtain spans below and above the silhouetted local.
    block('Screen',(x,y,h+3.271),(13.98,.258,4.816),BLUE)
    for i in S:
        cast_post(x+i*6.765,y,6.,h,.18,CLAY)
        cast_post(x+i*4.72,y,1.16,h,.134,CLAY)
        box((x+5.446*i,y-.168,h+3.148),(3.104,.267,4.594),BORDEAUX)
        for j in range(7):
            xx=x+(4.081+j*.431)*i
            cyl((xx,y-.276,h+3.22),.171,4.496,CLAY if j%2 else SIENNA,8)
            cyl((xx,y-.276,h+1.049),.183,.113,BELL,8)
        # Curtains are backed by the screen; top rail conceals the edge.
        take('ScreenSide',(x+5.45*i,y-.271,h+3.23),(3.1,.33,4.5))
        box((x+6.924*i,y,h+3.25),(.237,.312,5.102),COPPER)
        for k in range(3):
            box((x+(6.16+.22*k)*i,y+.164,h+3.328),(.131,.12,4.364),PEACOCK)
    box((x,y,h+5.77),(14.39,.502,.21),BELL)
    box((x,y,h+.964),(13.99,.513,.175),CLAY)
    box((x,y-.154,h+3.302),(7.926,.02,4.414),'deb899')
    # Warm lunar skyline. Geometry, not a fetched still or copied film.
    cyl((x+1.837,y-.174,h+4.404),.682,.01,HALO,24,rx(pi/2))
    for b,(colour,levels) in enumerate([(PINE,[2.92,4.737,3.981,4.511,2.968,3.92,3.729,4.188,3.87]),
                                        ('364e79',[3.149,3.51,2.945,3.411,3.96,3.828,3.056,3.728,2.951]),
                                        (INK,[2.779,2.927,2.81,2.36,2.177,2.663,2.581,2.294,2.613])]):
        for j in range(8):
            u=x-3.971+.993*j
            v=y-.182-b*.007
            mesh([(u,v,h+1.11),(u+.993,v,h+1.11),(u+.993,v,h+levels[j+1]),(u,v,h+levels[j])],[(0,1,2,3)],colour)
    for j in range(7):
        xx=x-3.99+j*1.331
        box((xx,y-.218,h+1.564),(.127,.012,1.014),NICKEL)
        if j!=6:
            for s in S:beam((xx+.666,y-.217,h+1.409-.31*s),(xx+.666+.554*s,y-.217,h+1.947),.023,NICKEL)
    box((x,y-.218,h+2.063),(7.961,.014,.112),CREAM)
    box((x,y-.227,h+2.137),(7.972,.012,.054),PINE)
    bent_sign(x,y-.34,h+5.82,5.71,.819,'工 友 放 映 场   ·   晚 班',BORDEAUX,0,CHALK)
    bent_sign(x,y+.22,h+3.41,9.46,1.569,'放 映 中    ／    末 班 车',BLUE,pi,HALO)
    for j in range(9):
        box((x-3.685+j*.92,y-.377,h+1.021),(.21,.042,.083),WARM)
    for u in (-98.659,-91.34):
        for v in (180.198,182.334):
            bench(u,v,h)
            box((u,v-.248,h+.112),(2.521,.101,.134),BORDEAUX)
    # A portable twin reel projector at the end of the row, just north
    # of the short jump strip. Hard body has its own collision.
    u=-87.49;v=179.6
    floorbox('Projector',u,v,.72,1.29,h,h+1.22,BLUE)
    box((u,v,h+1.285),(.679,1.204,.53),PEACOCK,b=.056)
    for s in S:
        r=(u,v+s*.347,h+1.784)
        cyl(r,.299,.271,INK,18,ry(pi/2))
        for k in S:
            p=V(r)+V((k*.159,0,0))
            ring(p,.32,.049,.051,BELL,18,ry(pi/2))
            cyl(p,.055,.044,STRAW,8,ry(pi/2))
            for j in range(6):
                a=tau*j/6
                beam(p,p+V((0,.29*cos(a),.29*sin(a))),.029,COPPER)
    take('ProjectorHead',(u,v,h+1.606),(.477,1.322,.826))
    cyl((u-.102,v+.651,h+1.37),.153,.232,PINE,14,rx(pi/2))
    cyl((u-.102,v+.775,h+1.37),.128,.044,HALO,14,rx(pi/2))
    finish()
    new('Moving_Starlight',(x,y-.26,h+2.18))
    for j in range(3):
        u=x+(j-1)*.843
        box((u,y-.257,h+2.432),(.819,.031,.352),BORDEAUX)
        box((u,y-.269,h+2.631),(.81,.022,.048),INK)
        box((u,y-.278,h+2.295),(.813,.016,.038),STRAW)
        for k in range(4):box((u-.288+.184*k,y-.283,h+2.464),(.146,.011,.134),HALO if k!=j else WARM)
        for k in S:cyl((u+.286*k,y-.26,h+2.244),.081,.039,INK,10,rx(pi/2))
    box((x+1.223,y-.28,h+2.338),(.032,.039,.064),SUN)
    finish()

def steel():
    """The access catwalk carries the early steam line. Limbs and climbing
    faces stay outside the pipework; no bar runs across the south exit."""
    section('28 / Steelwork by the fire brigade')
    new('IronGate_Detail',(PEAK,134.,12.))
    for s in S:
        # The high drums run on their own steel stringers, outside the
        # 3.4 m sprint line. Trusses only start well above the public walk.
        for x,y,z,base in [(PEAK+s*1.768,157.52,10.43,7.6),(PEAK+s*1.768,142.031,15.79,6.),
                          (PEAK+s*1.768,133.65,17.53,14.81),(PEAK+s*1.768,113.536,23.293,5.),
                          (PEAK+s*2.41,128.9,19.416,14.81),(-171.34+s*1.271,142.94,15.79,6.)]:
            for h in (base+.66,z-.63):
                box((x,y,h),(.435,.439,.162),COPPER)
                box((x,y,h-.15),(.44,.44,.062),STRAW)
            # Narrow braces under the beam rather than non-solid rails.
            for v in S:
                beam((x,y,z-1.83),(x,y+v*1.28,z-.049),.109,DRAB)
            for h in [base+.526,z-.26]:
                box((x,y-.221,h),(.147,.081,.165),BELL)
        for y,base,z in [(142.031,5.74,15.79),(113.536,5.11,23.293),(128.9,14.74,19.416),(133.65,14.74,17.53)]:
            span=2.41 if y==128.9 else 1.768
            count=max(1,round((z-base)/4.41))
            a,b=PEAK+s*span,PEAK-s*span
            for i in range(count):
                j=base+i*(z-base)/count;k=base+(i+1)*(z-base)/count
                beam((a,y+.062*s,j),(b,y+.062*s,k),.109,PEACOCK)
                beam((a,y,j),(b,y,j),.15,COPPER) if s<0 else None
                box((PEAK,y,(j+k)/2),(.42,.169,.36),CLAY)
        for a,b in [((PEAK,156.55,10.36),(PEAK,145.,15.72)),((PEAK,126.22,19.28),(PEAK,117.11,23.157))]:
            aa=V(a)+V((s*1.44,0,0));bb=V(b)+V((s*1.44,0,0));axis=ortho(bb-aa)
            pole(aa,bb,.163,COPPER,10)
            for j in range(5):ring(aa.lerp(bb,.074+.209*j),.195,.064,.148,PINE,10,axis)
        # Across the landing apron, one orange side lamp on each lip.
        for y,z,dx in [(162.67,10.98,1.994),(140.31,16.34,1.994),(135.73,18.08,1.82),
                      (130.74,19.966,2.21),(111.09,23.843,2.366)]:
            box((PEAK+s*dx,y,z+.045),(.287,.158,.082),WARM)
            box((PEAK+s*dx,y,z-.158),(.395,.248,.29),CLAY)
        box((PEAK+s*2.271,111.031,23.535),(.868,.281,.149),SUN)
    # Second deck catches the moon; the two bars signal a handhold.
    for y,z,w in [(162.677,10.98,1.806),(135.732,18.08,1.602),(130.777,19.966,1.952),
                  (166.599,9.70,2.263),(140.29,16.34,1.792)]:
        edge((PEAK-w,y,z+.063),(PEAK+w,y,z+.063))
    bent_sign(PEAK,162.81,10.479,3.584,.729,'红 炉 屋 脊',CLAY,pi,CHALK)
    bent_sign(PEAK,135.91,17.684,3.249,.657,'双 攀    ↑',PINE,pi,HALO)
    bent_sign(PEAK,110.771,23.291,5.176,.904,'高 炉    ／    北 环',CLAY,0,HALO)
    wing(PEAK,112.741,23.843,pi)
    edge((PEAK-1.978,110.998,23.901),(PEAK+1.978,110.998,23.901),TANGERINE)
    # Sloped wing emblem on the sawtooth roof, turned slightly east.
    for s in S:
        for i in range(2):
            def at(t):
                n=86.651+.744*t-.431*i
                return (-159.903+s*(.091+1.463*t-.287*i*t)+.063*t,n,15.42+(n-73.)*3.71/15.+.055)
            for j in range(6):line(at(j/6),at((j+1)/6),.115-.009*j,TANGERINE)
    landing(-156.15,127.,10.25,1.74,TANGERINE)
    # The diagonal seam distinguishes the public stairs from the jump.
    for x in (-172.453,-170.227):
        for i in range(5):box((x,128.49+i*.327,10.289),(.259,.103,.022),STRAW)
    edge((-145.546,179.369,9.761),(-145.546,184.27,9.761))
    edge((-139.426,179.369,12.06),(-139.426,184.27,12.06))
    bent_sign(-139.648,181.91,11.488,4.168,.774,'北 楼   ·   餐 车',PINE,-pi/2,CHALK)
    bent_sign(-145.339,181.91,9.031,4.168,.779,'西 厂   ·   火 台',CLAY,pi/2,CHALK)
    finish()

def wayfinding():
    new('Evening_Signs',(-73.,176.,11.3))
    # The launch pads and low ledge are visible to the opposite bank.
    # There are no scan rings to hit, and every flat can be used freely.
    for x,y,z,w in [(-111.198,179.327,13.125,2.074),(-107.423,179.327,14.4,2.269),
                     (-82.58,177.,14.4,2.139),(-76.922,177.,10.10,2.143),
                     (-59.075,177.,10.10,2.117),(-53.412,177.,8.6,2.147),
                     (-27.512,166.716,7.52,1.823),(-32.569,166.716,8.6,1.817)]:
        edge((x,y-w,z+.06),(x,y+w,z+.06))
        for s in S:
            box((x,y+s*(w-.274),z+.073),(.199,.235,.078),TANGERINE)
    bent_sign(-107.658,179.27,13.877,5.996,.768,'露 天 影 场',BORDEAUX,-pi/2,HALO)
    bent_sign(-27.28,166.716,7.121,3.968,.79,'接 台   ／   北 楼',PINE,pi/2,HALO)
    bent_sign(-31.021,168.18,14.752,5.149,.837,'风 塔   ·   看 台',PINE,pi/2,HALO)
    wing(-32.964,168.18,15.22,-pi*.5)
    wing(-9.95,165.644,10.71,pi*.5,.824)
    landing(-7.542,165.,10.71,1.28,TANGERINE)
    landing(-29.964,166.716,7.52,1.211,TANGERINE)
    for s in S:
        box((-31.261,168.18+2.609*s,15.264),(.221,.462,.087),WARM)
        box((-27.505,166.716+1.853*s,7.41),(.296,.346,.189),PINE)
        box((-27.405,166.716+1.853*s,7.486),(.147,.176,.098),SEA)
        # High stair scaffolding leaves 3.3 m headroom at the right side,
        # and is reachable from the public street stair at the back.
        for y in (168.73,180.91):
            x=-34.534+1.42*s
            beam((x,y,13.481),(x-s*2.84,y,14.59),.091,PEACOCK)
        for i in range(6):
            x=-52.258+i*.256
            box((x,180.81+s*1.498,8.649),(.109,.36,.018),STRAW)
    for x,y,z in [(-114.989,185.66,12.),(-82.998,168.17,14.4),(-59.453,185.43,10.1),
                  (-68.23,165.031,10.1),(-49.,165.537,8.6)]:
        for s in S:box((x,y+s*1.183,z+.046),(.768,.13,.024),STRAW,rz(s*.546))
    finish()

def exits():
    # Gold stair at the west end, low slotted throat in the middle,
    # broad standing-height access east. None of the marks is a trigger.
    new('Evening_StairLanterns',(-46.,180.81,8.6))
    for s in S:
        y=180.81+s*2.244
        for x in (-46.928,-45.86):
            box((x,y+s*.883,8.652),(.081,1.732,.021),STRAW)
        for i in range(6):
            x=-48.863+.727*i
            z=8.60+(x+50.471)*6.62/13.971-.177
            box((x,y,z),(.283,.107,.183),TANGERINE,ry(-.442))
        for i in range(3):
            x=-43.048+.371*(i-1)
            n=y+s*(.931+i*.27)
            line((x-.204,n+s*.496,8.658),(x+.366,n,8.657),.108,MINT)
        for i in range(3):
            x=-51.86
            n=180.81+s*(3.461+.377*i)
            for t in S:line((x+.451*t,n+.225*s,8.66),(x,n-.143*s,8.66),.092,STRAW)
    finish()
