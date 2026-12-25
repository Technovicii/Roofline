"""The last water for the orchard / saltworkers' switchback.
Open the valve in person and the two earthen filters fill. The greenhouse
floor, top road, both windwells and eaves remain independent of task flags.
Geometry in east/north/elevation. Run through market_model.py.
"""
from quay_art import *
from market_hills import exposed_pipe,spray
from math import sqrt

GILT='dfbb72'
SAGE='3c8066'
HAZE='e9e5ce'
CLAY='984734'
WET='g399788'
WATER='g65adb6'
SILVER='ma6c8b5'

def winged_leaf(center,basis,scale,tone):
    a=center
    pts=[a+basis@V((x*scale,y*scale,z*scale)) for x,y,z in (
        (.0,.0,.0),(.28,-.193,.098),(.584,-.193,.0),
        (.947,.0,.181),(.58,.217,.067),(.24,.128,.13),(.39,0.,.212))]
    faces=[(6,j,(j+1)%6) for j in range(6)]
    mesh(pts,faces+[f[::-1] for f in faces],tone)

def garden_rail():
    # Side hems flank, not span, the ramp: overflying the pitch
    # or approaching along the street are both legal.
    p=V((-102.,0.,0.));new('FlowerIncline',p)
    for j in (-1,1):
        step=V((j*1.813,.05,0.))
        for u0,u1 in [(.046,.422),(.424,.871),(.874,.989)]:
            a=p+step+V((0.,11*u0,6.8*u0-.178))
            b=p+step+V((0.,11*u1,6.8*u1-.178))
            exposed_pipe(a,b,.118,WET)
        u=V((-102.+j*2.928,11.194,6.8))
        # Mounted from the side cornices, outside the direct take-off line.
        q=u-Z*.714
        if j<0:q.x=-104.99
        beam(q+X*.983,q-X*.42,.137,WALNUT)
        pole(q-Z*.17,q+Z*4.265,.085,COP)
        pole(q+Z*4.17-X*.133*j,q+Z*4.17+X*1.626*j,.054,BAM)
        piece(q+Z*4.146+X*.806*j,Q,1.507,4.235,'5a925e')
        pearl(q+Z*3.368+X*1.551*j)
        for n in range(3):
            v=q+X*(.323+n*.371)*j+Z*4.181
            spray(v,rz(1.141*n),.526,'e9a244')
        for z in (.767,3.991,4.186):
            cyl(q+Z*z,.147,.086,BRASS,9)
        if j>0:
            plaque(q+V((.814,-.363,.367)),'花 架',1.874,.663,TEA,WHITE)
    finish()
    # Escalating planting beds along the side cornices; the central 8 m
    # of roof is left clear. Their bowed stems indicate the direction of wind.
    for k,(x,y,w,z) in enumerate([(-89.17,18.,10.74,6.8),(-89.22,36.23,9.4,7.62),(-92.01,53.23,9.94,9.9),
                                 (-106.18,62.1,4.31,11.84),(-94.34,79.96,3.2,13.83)]):
        p=V((x,y,z));new('FlowerCrowns_'+str(k),p)
        # The hanging bed is fixed against the *exterior* wall, below
        # the lip. It cannot be mistaken for a solid roof step.
        u=p+X*(1.494 if k in [0,1] else -2.198 if k==3 else 1.364)
        u-=Z*.64
        box(u,(.576,w,.596),TEA)
        box(u+Z*.284,(.621,w+.143,.112),COP)
        for j in range(6):
            a=u+Y*((j-2.5)*w*.167)
            box(a-Z*.521,(.51,.141,.591),WALNUT)
            q=rz(.618*j+1.711*k)
            v=a+Z*.337
            spray(v,q,.694+.241*(j%3),['eaa330','eb8d70','f2c666','d45946'][((j//2)+k)%4])
            for b in range(3):winged_leaf(v,q@rz(b*2.1),.715,['588256','92b865','355c47'][b])
        finish()

def spigots():
    # Two real taps mounted over the two existing jars. The north one
    # drives a small winding-wheel, the south one simply drips.
    for side in [1,-1]:
        a=V((-153.538,74.+side*3.477,11.75));new('OrchardPipe_'+str(side),a)
        top=a+V((-.797,.0,2.974))
        for p,b,r,t in [(a-X*.797,top,.099,PATINA),
                         (top,top+X*.791,.074,COP),
                         (top+X*.791,top+X*.791-Z*.221,.083,BRASS)]:
            exposed_pipe(p,b,r,t)
        for h in (.17,1.088,2.506):
            cyl(a-X*.797+Z*h,.18,.148,TEA,9)
        cyl(a+Z*2.772,.131,.078,TEA,10)
        if side==1:
            b=a+V((-.018,.26,2.118))
            pole(b-X*.863,b+X*.246,.046,COP)
            beam(b-X*.763-Z*.562,b-X*.167,.075,WALNUT)
            finish()
            new('Lit_1_OrchardWheel',b)
            for k in [-1,1]:
                ring(b+X*k*.106,.379,.037,.054,BAM,18,ry(pi*.5))
                for i in range(3):
                    d=rx(i*pi/3)@Y*.392
                    beam(b+X*k*.106-d,b+X*k*.106+d,.052,TEA)
            for i in range(9):
                q=rx(tau*i/9)
                box(b+q@Y*.361,(.268,.126,.149),COP if i%2 else CLAY,q@rx(.506))
            cyl(b,.088,.311,BRASS,12,ry(pi*.5))
        finish()
        new('Lit_1_Aquifer_'+str(side),a)
        # Slender tapering streams and small concentric menisci.
        ring(a+Z*2.671,.055,.018,.061,WATER,8)
        pole(a+Z*2.728,a+Z*1.117,.047,WATER,9)
        pole(a+X*.042+Z*2.714,a+X*.042+Z*1.172,.012,HAZE,6)
        for j in range(3):ring(a+Z*(1.197+.007*j),.127+.098*j,.013,.017,'9fd3be',16)
        for j in range(6):
            q=rz(j*2.396)
            p=a+q@X*.052+Z*1.184
            pole(p,p+q@X*.104+Z*(.102+.082*(j%2)),.016,WATER,5)
        finish()

def pan(base,q,length,number):
    # Shallow outside pans with baked flat crystallisation palettes.
    a=trans(base,q)
    new('BrineVat_'+str(number),base)
    sample=random.Random(574+number)
    box(a(.0,0.,-.114),(length,1.021,.225),RUST,q)
    for side in (-1,1):
        box(a(.0,side*.513,.013),(length+.072,.091,.127),BAM,q)
        box(a(side*length*.5,.0,.013),(.094,1.04,.20),BAM,q)
        for k in (.223,.855):
            beam(a(side*(length*.5-k),.45,-.661),a(side*(length*.5-k),-.397,-.133),.083,TEA)
    flat(a(0,0,.014),length-.133,.939,'g438180',q)
    # Sparse blue-white facets in the sun; no luminous pixels or trail.
    for j in range(round(length*3)):
        t=sample.uniform(.066,.259)
        b=a(sample.uniform(-length*.5+.23,length*.5-.23),sample.uniform(-.272,.293),.013)
        cyl(b+Z*(.353*t),t,.7*t,['badace','dfe3c9','aec6bc','f1ebc5'][j%4],5,q@rz(sample.uniform(.01,tau)))
    # Hanging wooden rake. The small salt chute on the right wall
    # reaches down into the drying shed rather than crossing the street.
    r=a(length*.25,-.55,.014)
    pole(r-X*.01,r-Z*1.441,.036,BAM)
    beam(r-Z*1.381-q@X*.314,r-Z*1.381+q@X*.314,.069,INK)
    for j in range(6):pole(r-Z*1.392+q@X*(j-2.5)*.107,r-Z*1.573+q@X*(j-2.5)*.107,.021,TEA,4)
    finish()

def saltsteps():
    # The narrow weather vanes are attached outside the turning corners.
    # All clearance over the existing take-offs, updrafts and grips remains.
    for k,(x,y,z,yaw,l) in enumerate([
        (153.,50.51,6.65,pi,7.86),(136.4,51.52,5.91,pi,8.1),
        (129.43,15.,7.75,-pi*.5,6.885),(152.,22.54,9.57,pi,9.57),
        (175.55,16.,12.39,pi*.5,7.992),(175.55,-3.,14.61,pi*.5,7.71),
        (175.55,-19.,17.05,pi*.5,7.5),(169.98,-44.52,19.61,0.,7.67),
        (154.,-44.543,22.07,0.,5.691),(139.,-44.54,24.39,0.,6.72),
        (133.45,-21.58,26.92,-pi*.5,6.04)]):
        p=V((x,y,z));q=rz(yaw)
        pan(p,q,l,k)
        if k not in (1,4,7,9):continue
        b=p+q@X*(l*.5-.42)
        new('SaltVane_'+str(k),b)
        pole(b-Z*1.263,b+Z*2.287,.057,COP)
        for h in (.207,1.91,2.254):cyl(b+Z*h,.102,.119,PATINA,7)
        d=q@Y*1.141
        pole(b+Z*2.126,b-d+Z*2.126,.043,BAM)
        piece(b-d*.52+Z*2.107,q@rz(pi*.5),.938,1.41,'298098',.062)
        pearl(b-d*.974+Z*1.756)
        finish()

def build():
    section('10  /  A little water for the seedlings')
    garden_rail()
    spigots()
    saltsteps()
