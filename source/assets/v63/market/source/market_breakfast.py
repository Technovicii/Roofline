"""Chen's two buns and the one for Lin Du. The unserved bag is a
separate mesh, not a new task, trigger, or additional collision shape."""
from quay_art import *
PAPER='ffda96'
LINER='f7bc71'
FLOUR='fff5cf'
HOE='743d29'

def bun(p,q):
    # Spiral inward to the hand-pinched knot. Alternating ridges are made
    # in the dough profile rather than painted into the window material.
    bands=[]
    for z,r,pleat,spin in [(0.,.114,0.,0),(.047,.173,.012,0),(.131,.183,.024,.07),
      (.208,.143,.078,.13),(.252,.074,.191,.205),(.277,.043,.249,.32),(.263,.019,.106,.482)]:
        def point(i):
            a=i*pi/9+spin
            radius=r*(1.+pleat*(1. if i%2 else -1.))
            return (cos(a)*radius,sin(a)*radius,z+(.041*pleat if i%2 else 0.))
        bands.append([point(i) for i in range(18)])
    loft(p,bands,FLOUR,q,True,True)
    for k in (1,4,7,12,16):
        a=rz(k*pi/9+.184)
        pole(p+a@X*.074+Z*.252,p+a@X*.102+Z*.232,.006,HOE,4)

def serving(p,q):
    u=trans(p,q)
    # Recessed display, with the inside shelf and the outer sill at the
    # same depth. No collision changes to the market's streets or roof.
    for j in range(7):
        box(u((j-3)*.958,.313,1.961),(.062,.053,2.169),PLANK,q)
    for h in (1.926,2.746):
        box(u(0,.289,h),(6.406,.085,.053),BAM,q)
    box(u(0,.106,.902),(6.741,.547,.108),BEAM_HUE,q,.018)
    box(u(0,-.165,.902),(6.528,.021,.034),COP,q)
    for j,x in enumerate((-2.89,-2.14,-1.39,-.64,2.536,2.926)):
        r=.258 if j<4 else .168
        count=1+(j+1)%3
        a=u(x,.067,.962)
        for i in range(count):
            b=a+Z*(.171*i)
            cyl(b+Z*.085,r,.168,'d6974a',13)
            for z in (.017,.147):ring(b+Z*z,r+.008,.038,.027,HOE,13)
        h=count*.171
        lathe(a,[(h,r+.022),(h+.046,r+.023),(h+.107,r*.55),(h+.112,.074)],'ffc66e',13)
        ring(a+Z*(h+.103),r*.4,.023,.021,HOE,13)
        pole(a+Z*(h+.135)-Y*.048,a+Z*(h+.135)+Y*.048,.023,HOE,5)
    # Matte warm cloth against the jade shop window isolates the three
    # silhouettes from the background, even from the default follow view.
    box(u(1.163,.305,1.439),(2.24,.033,.946),TEA,q)
    box(u(1.163,.084,1.115),(2.214,.491,.294),'b45235',q,.036)
    box(u(1.163,.068,1.255),(2.274,.556,.087),PAPER,q,.018)
    for i in (-1,1):
        box(u(1.163+i*1.04,.058,1.335),(.043,.492,.106),HOE,q)
    for i in range(3):
        x=.47+.685*i
        cyl(u(x,.072,1.307),.224,.028,CIN,14)
        cyl(u(x,.072,1.327),.196,.018,PAPER,14)
        if i<2:bun(u(x,.072,1.338),q)
    finish()
    # The receipt has reached Chen in person. Leave the new portion in
    # a split paper bag, with a tag instead of a floating UI indicator.
    a=u(1.84,.072,1.338)
    new('ChenThirdBun',a)
    v=trans(a,q)
    bun(a+Z*.086,q)
    points=[(-.192,-.204),(.177,-.204),(.236,-.108),(.226,.152),(.143,.206),(-.16,.197),(-.227,.135),(-.224,-.155)]
    loft(a,[[(x*.73,y*.783,.0) for x,y in points],[(x,y,z) for (x,y),z in zip(points,[.174,.132,.193,.291,.246,.302,.242,.189])]],LINER,q,False)
    for i in (-1.,1.):
        box(v(.188*i,-.179,.195),(.109,.021,.149),PAPER,q@ry(i*.285))
    box(v(0,-.212,.089),(.481,.029,.235),PAPER,q@ry(.051),.008)
    box(v(0,-.232,.088),(.435,.011,.211),'973328',q@ry(.051))
    # Two slightly offset imprints on the greasy flap are legible up close.
    letters(v(-.094,-.242,.099),'林',.17,.176,'fff1ae',-pi/2)
    letters(v(.095,-.242,.084),'渡',.178,.173,'fff1ae',-pi/2)
    # A pair of stylised curls retained as part of this small still life.
    for side in (-1.,1.):
        vs=[];faces=[]
        for i in range(10):
            f=i/9.
            dz=.369+f*(.207 if side<0. else .156)
            half=.012*sin(f*pi)**.62+.0008
            cx=side*.058+.025*sin(5.65*f)
            vs.extend([v(cx-half,0,dz),v(cx+half,0,dz)])
            if i:
                k=i*2
                faces.append((k-2,k-1,k+1,k))
        mesh(vs,faces,'f7dca2')
    finish()

BEAM_HUE='w934421'
