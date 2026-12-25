"""West ferry. Cold brass, half-timbered shade and a portable shuttle.
The island is independently usable; there is no hard gate or invisible wall.
Coordinates in metres (east, north, up), native Blender authoring only.
"""
from quay_art import *
from market_hills import wind_post
TEAL='238287';RED='be4931';PALE='f3c77c';TARNISH='m548478'
SEALS=[(-163.35,70.45,9.5,RED,-1),(-139.,47.60,8.8,TEAL,1)]

def gutter():
    # Brick paving lives in a separate neighbourhood asset; these banks
    # occupy the narrow channels at its edges, not the running surface.
    new('DocksideDrain',(-167.,64.56,0.))
    for side,n in [(-1,62.236),(1,66.766)]:
        for j in range(12):
            a=V((-174.833+(j+.5)*1.221,n,.016))
            flat(a,1.209,.286,'203034')
            for s in (-1,1):
                flat(a+Y*s*.134+Z*.003,1.218,.031,'m6b877a')
            for i in range(8):
                flat(a+X*(i-3.5)*.15+Z*.007,.069,.243,'m786751')
            b=a+X*.446
            for dy in (-.107,.107):flat(b+Y*dy+Z*.009,.029,.036,COP)
        for j in range(4):
            a=V((-178.686+j*.911,n,.011))
            flat(a,.893,.322,INK)
            flat(a+Z*.002,.88,.18,'g4b7570')
    finish()
    # Mooring rings and worn tide stains below the quay. No geometry
    # above the ground plane to collide with a late free landing.
    p=V((-180.051,64.47,-.63));new('WestBerth',p)
    for j in range(17):
        u=p+Y*(j-8)*1.404
        box(u-Z*1.18,(.181,1.371,3.63),'c617373' if j%2 else 'c75826e')
        box(u+Z*.392,(.344,1.39,.414),'c5c726d')
        box(u-Z*2.674,(.206,1.393,1.23),TARNISH)
        if j%3==0:
            box(u-X*.166-Z*1.541,(.258,.258,3.63),WALNUT)
            ring(u+V((-.338,0,-.56)),.207,.057,.086,COP,10,ry(pi*.5))
    finish()

def launch_body():
    a=V((-173.32,66.799,0));new('TideBenchStatic',a)
    # Horizontal shuttles in the wall, flush door handles behind them.
    box(a+Z*1.254,(1.844,.304,2.426),TEA)
    col('PressLever',a+Z*1.212,(1.896,.475,2.424))
    for side in (-1.,1.):
        x=X*.825*side
        beam(a+x+Z*.142,a+x+Z*2.971,.185,WALNUT)
        y=a+x-Y*.168
        for k in range(3):
            box(y+Z*(.392+k*.779),(.159,.142,.224),BRASS)
        w=a+V((side*.386,-.188,.625))
        for j in [-1.,1.]:
            box(w+Y*.013+X*(.208*j),(.058,.12,.603),INK)
        for k in range(8):
            box(w+Z*(k-3.5)*.066,(.385,.053,.051),(TEAL if side>0 else RED) if k not in [1,6] else PALE)
        plaque(a+V((side*.417,-.188,1.878)),'西 棚' if side<0 else '东 茶',.701,.276,RED if side<0 else TEAL,PAP)
    plaque(a-Y*.224+Z*2.481,'逐 潮 递 梭',2.199,.479,INK,WHITE)
    for i in range(9):
        box(a-Y*.236+Z*2.916+X*(i-4)*.267,(.263,.873,.164),WALNUT if i%2 else TEA,rx(.15))
    w=a-Y*.267+Z*1.254
    cyl(w,.417,.107,INK,12,rx(pi*.5))
    finish()
    new("Tide_Crank",w)
    ring(w-Y*.21,.353,.071,.078,COP,15,rx(pi*.5))
    for j in range(3):
        v=ry(j*pi/3)@X*.36
        beam(w-Y*.215+v,w-Y*.215-v,.049,TEAL)
    cyl(w-Y*.216,.141,.198,BRASS,8,rx(pi*.5))
    # Asymmetric hand grip reads as a moving crank, even at a distance.
    cyl(w-Y*.291+X*.282,.064,.138,BRASS,8,rx(pi*.5))
    finish()
    # Two lamps on the real counter echo the individual spindles.
    for i,sign in enumerate((-1,1)):
        t=a+V((sign*.396,-.372,2.135))
        new('Tide_Desk_'+str(i),t)
        cyl(t,.102,.083,AMBER,10,rx(pi*.5))
        finish()

def roof_drum(i,x,n,z,tint,edge):
    a=V((x,n,z));new('SpindleCarpet_'+str(i),a)
    # The tread itself is flat woven reed. Small notches and brass pins
    # make it readable from either approach without placing CG rings.
    flat(a+Z*.042,3.54,3.161,tint)
    for k in range(11):
        flat(a+X*((k-5)*.311)+Z*.045,.016,3.13,'672e2a' if edge<0 else '215552')
    for s in (-1.,1.):
        flat(a+Y*s*1.327+Z*.048,3.54,.081,PALE)
        flat(a+Y*s*1.461+Z*.048,3.54,.034,'e8d2a4')
        for j in range(12):
            flat(a+X*(j-5.5)*.294+Y*s*1.68+Z*.045,.127,.203,PALE)
    dot=a+Z*.051
    pts=[dot+V((u,v,0)) for u,v in [(-1.334,0),(-.496,-.468),(.496,-.468),(1.334,0),(.496,.468),(-.496,.468)]]
    mesh(pts,[(0,1,2,3,4,5)],PAP)
    for j in range(5):flat(a+X*(j-2)*.186+Z*.054,.121,.786,tint)
    for s in (-1,1):flat(a+X*s*.867+Z*.054,.271,.084,TEA)
    # A loom and the coloured cloth are mounted outside the landing,
    # leaving a continuous roof edge and room to run beside them.
    n2=66.831 if edge<0 else 51.44
    root=V((-162.19 if edge<0 else -135.84,n2,z))
    q=Q if edge<0 else rz(pi)
    sign=q@X
    u=root-Z*1.8
    pole(u,root+Z*4.439,.084,COP)
    for off in [-1.54,-.27,2.742,4.266]:
        cyl(root+Z*off,.149,.129,BRASS,8)
    bar=root+Z*4.064
    pole(bar-sign*.211,bar+sign*2.127,.059,WALNUT)
    piece(bar+sign*1.002-Z*.06,q,1.926,3.382,tint,.064)
    pole(bar+sign*2.008,bar+sign*2.008-Z*.497,.033,INK)
    pearl(bar+sign*2.008-Z*.536)
    # Small horizontal reel visible from street level and across the roof.
    t=root+Z*.487
    b=t+sign*1.054
    cyl(b,.233,1.884,tint,12,ry(pi*.5))
    for j in [-1.,1.]:
        cyl(b+sign*j*.887,.374,.143,COP,10,ry(pi*.5))
        for k in range(3):cyl(b+sign*j*(.186+.081*k),.238,.029,PALE,12,ry(pi*.5))
    beam(t+sign*1.898,t-Z*1.076,.073,WALNUT)
    finish()
    new('Tide_Reel_'+str(i),b)
    for j in range(5):cyl(b+sign*(j-2)*.277,.245,.157,AMBER,12,ry(pi*.5))
    finish()

def build():
    section('11  /  Two shuttles at the ferry')
    gutter()
    launch_body()
    for i,row in enumerate(SEALS):roof_drum(i,*row)
