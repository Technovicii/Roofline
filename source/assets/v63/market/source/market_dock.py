"""纸盐埠 • Silkwater Basin. Old bridge overhead; two low streets.
All surfaces use the same survey as the hang and vault checks.
"""
from quay_art import *
import market_trade as vessels
from market_passages import flight_mat

CEDAR='w925033'
OLIVE='w7b7345'
CANVAS='dfce95'
SEA='205763'
TAR='332e2a'
BARGES=['ReedBarge','CoastBarge','NorthLighter']
SCREENS=['WindowSouth','WindowNorth','WindowLintel']
CASES=['CrateFoot','CrateElbow','CraneTie','CraneRidge','CraneTop']

def board(tag,p,w,d,h):
    top=p+Z*h
    # The waterline is limewashed timber. No light emission is needed to
    # tell the near-black water and a low, dry landing apart.
    new('Cargo_'+tag,p)
    if tag in BARGES:
        hull(tag,p,w,d,h)
    else:
        color=SEA if tag.startswith(('Coast','Salt')) else CEDAR
        box(p+Z*(h*.5),(w-.025,d-.02,h-.062),color)
        for sign in (-1.,1.):
            a=top+X*sign*(w*.5-.072)
            box(a-Z*.127,(.138,d,.201),PAP)
            box(a-Z*.211,(.144,d,.067),TAR)
            b=top+Y*sign*(d*.5-.057)
            box(b-Z*.151,(w-.241,.136,.226),JADE)
        if tag in CASES:
            for sign in (-1.,1.):
                for j in (-1.,1.):
                    x=sign*(w*.5-.032)
                    v=p+X*x+Z*h*.5
                    beam(v+Y*((d-.24)*.5)-Z*(j*(h-.36)*.5),v-Y*((d-.24)*.5)+Z*(j*(h-.36)*.5),.081,BAM)
                    box(p+V((x,j*(d*.5-.131),h*.5)),(.134,.164,h-.163),INK)
                    a=p+V((x+.03*sign,j*(d*.5-.131),h*.76))
                    cyl(a,.067,.121,BRASS,8,ry(pi/2))
        elif tag in ('ReedUnder','SaltUnder'):
            for j in range(7):
                i=(-1. if tag=='SaltUnder' else 1.)
                a=top+V((i*(w*.5-.17),(j-3)*d/7,0.))
                pole(a-Z*3.612,a-Z*.061,.127,WALNUT,6)
                for n in (.39,.96,1.3):
                    cyl(a-Z*n,.166,.097,COP if n<1 else TEA,6)
    n=max(1,round(d/.447))
    for j in range(n):
        b=top+Y*((j+.5)*d/n-d*.5)
        box(b-Z*.048,(w-.154,d/n-.009,.093),[PLANK,'w8a6041','wbb8a56','w967047'][j%4])
        if not j%3:
            for sign in [-1,1]:cyl(b+X*sign*(w*.5-.284),.038,.021,TAR,6)
    for sign in [-1,1]:
        a=top+X*sign*(w*.5-.129)
        flat(a+Z*.009,.165,d-.124,CANVAS)
        for j in range(round(d/1.2)):
            flat(a+Y*((j+.5)*d/round(d/1.2)-d*.5)+Z*.017,.169,.118,SEA)
    finish()

def hull(tag,p,w,d,h):
    # Clinker skiff with a flared shape below the exact flat cargo plane.
    top=p+Z*h
    box(top-Z*.201,(w,d,.327),SEA)
    for j in range(5):
        b=top-Z*(.427+.235*j)
        box(b,(w-.114*j,d-.228*j,.255),[COP,WALNUT,CEDAR,TAR,TAR][j])
    for sign in (-1.,1.):
        for other in (-1.,1.):
            b=top+V((sign*(w*.5-.139),other*(d*.5-.211),0))
            cyl(b,.102,.214,BRASS,6)
            for j in range(3):
                ring(b+Z*(.063+.039*j),.137,.051,.047,BAM,8)
        for k in (-1,0,1):
            ring(top+X*(w*.5+.055)*sign+Y*k*1.567-Z*.544,.284,.154,.084,INK,12,ry(pi*.5))

def scales():
    p=V((119.5,-35.,-.44))
    new('BridgeGauge',p)
    # These are the original bridge piles, not extra objects in the path.
    for sign in [-1.,1.]:
        for side in (-1.,1.):
            u=p+V((sign*4.25,side*2.65,0))
            col('BridgePost',u-Z*1.789,(.5,.51,3.567))
            for i in range(15):
                box(u-Z*(.56+.156*i),(.528,.531,.032 if i%5 else .078),PAP if i%5 else CIN)
            for j in (-1,1):
                beam(u-Z*.887,u+X*j*.863-Z*.071,.105,BRASS)
        for x,title,tint in [(113.19,'低 檐 · 伏 行',DARK_RED),(125.8,'沿 水 栈 道',SEA)]:
            a=V((x,-35.+3.175*sign,-.242))
            q=Q if sign<0 else rz(pi)
            plaque(a,title,2.717,.403,tint,PAP,0 if sign<0 else pi)
            for j in (-1.,1.):
                b=a+X*1.659*j
                box(b,(.338,.123,.348),tint,q)
                for k in (-1.,1.):
                    d=b+Y*sign*.081+X*.065*k
                    box(d,(.088,.036,.333),PAP,q@ry(.36))
    finish()
    # One sign on each street, still readable when seen down the approach.
    for i,(x,n,yaw,text) in enumerate([(115.22,-16.214,pi,'纸 盐 埠'),(123.84,-11.55,pi,'盐 工 栈')]):
        a=V((x,n,0.));new('QuayCalligraphy_'+str(i),a)
        pole(a,a+Z*3.531,.095,WALNUT,8)
        col('WharfPost',a+Z*1.752,(.209,.207,3.505))
        j=1 if not i else -1
        beam(a-X*.716*j+Z*3.391,a+X*1.334*j+Z*3.391,.125,COP)
        b=a+X*.582*j
        for s in (-1,1):
            pole(b+V((s*.617,.001,2.849)),b+V((s*.617,.001,3.421)),.024,BAM,5)
            plaque(b+Y*.092*s+Z*2.834,text,1.951,.58,DARK_RED if not i else SEA,PAP,yaw if s>0 else 0)
        pearl(b+X*.437*j+Z*2.019)
        pole(b+X*.437*j+Z*2.19,b+X*.437*j+Z*2.584,.034,CANVAS,6)
        finish()

def high_shutter():
    # Open centre for landing. The clear area is 3.8 m wide by 2.98 high;
    # the frame sides, lintel and plank lip are all exact physical objects.
    a=V((114.91,-78.,4.34));new('RedShippingFrame',a)
    for tag in SCREENS:
        _,p,w,d,h,_=row_info(MAP[tag])
        box(p+Z*h*.5,(w,d,h),TEA if tag=='WindowLintel' else DARK_RED)
        for i in [-1,1]:
            x=i*(w*.5+.037)
            if tag=='WindowLintel':
                box(p+X*x+Z*(h*.37),(.061,d,.065),PAP)
            else:
                for j in range(6):
                    b=p+X*x+Y*(j-2.5)*d/6.
                    box(b+Z*(h*.5),(.055,d/6.-.051,h-.58),RUST if not j%3 else CIN)
                    for z in (.324,h-.324):
                        cyl(b+Z*z,.048,.129,COP,6,ry(pi*.5))
                for z in [.141,h*.5,h-.141]:
                    box(p+X*x+Z*z,(.077,d,.084),PLANK)
    plaque(a+X*.283+Z*3.275,'伞 行 货 窗',3.21,.517,DARK_RED,PAP,pi*.5)
    box(a+Z*3.589-Y*.252,(.979,8.809,.127),INK)
    for j in range(28):
        b=a+V((0,(j-14.5)*.296,3.691))
        pole(b-X*.544+Z*.153,b+X*.62-Z*.118,.106,TEA,6)
    for sign in (-1.,1.):
        c=a+Y*sign*1.937
        box(c+Z*1.475,(.468,.107,2.951),BAM)
        box(c+X*.234+Z*1.524,(.041,.103,2.968),JADE)
        for i in (0,1,2):
            box(c+X*.221+Z*(.259+i*1.144),(.066,.135,.146),BRASS)
        b=c+Y*sign*.706
        pole(b+X*.227+Z*3.529,b+X*.685+Z*3.277,.054,COP)
        pole(b+X*.685+Z*3.277,b+X*.685+Z*2.671,.023,BAM)
        pearl(b+X*.685+Z*2.447)
    # Deck supports and drop-side crane rails behind the opening.
    for x in [111.56,114.455]:
        for n in (-81.32,-74.18):
            u=V((x,n,0.))
            box(u-Z*.042,(.343,.341,7.721),CEDAR)
            col('WharfPost',u-Z*.042,(.343,.341,7.721))
            for j in [0,1,2,3,4]:
                box(u+Z*(1.415*j-2.622),(.393,.395,.167),INK if not j%2 else COP)
    for i in (0,1,2):
        p=V((112.412,-84.21-i*2.912,3.841+2.*i))
        for j in (-1.,1.):
            point=p+X*j*.469
            beam(point,point-X*1.1-Y*1.33-Z*.428,.128,TEA)
            pole(point,point-Z*p.z-Z*3.9,.111,WALNUT,8)
            col('WharfJack',point-Z*(p.z*.5+1.948),(.247,.247,p.z+3.896))
            cyl(point-Z*.896,.161,.112,COP,8)
    finish()
    a=V((124.579,-78.,4.85));new('LighterWing',a)
    flight_mat(a,pi/2,CORAL)
    for y in (-75.713,-81.613):
        for x in (123.79,127.37):
            u=V((x,y,0.))
            pole(u-Z*4.72,u+Z*4.212,.166,TEA)
            col('SaltCantilever',u,(.347,.347,8.373))
            for z in [3.12,3.56,1.782,-.428]:
                cyl(u+Z*z,.211,.147,BRASS if z>.5 else CEDAR,9)
            beam(u+Z*2.586,u+Z*4.111-X*(1 if x>125 else -1)*.885,.134,WALNUT)
    for x in (124.61,127.50):
        for y in (-69.76,-74.04):
            u=V((x,y,0))
            pole(u-Z*4.72,u+Z*.214,.182,TEA)
            cyl(u-Z*.991,.241,.217,COP,8)
    finish()

def shore_trades(m):
    # A pair of warehouses on the two shores. The first rack is empty
    # until the repaired umbrella has been opened at the canteen.
    p=V((115.934,-84.12,3.155));new('Packstand',p)
    box(p-Z*.153,(1.231,4.239,.291),PLANK)
    for i in (-1,1):
        b=p+Y*i*1.724
        beam(b-X*2.113-Z*1.86,b+X*.431-Z*.271,.199,CEDAR)
        beam(b-X*2.112-Z*.273,b+X*.416-Z*.273,.172,INK)
        beam(b+X*.061,b+X*.061+Z*2.334,.097,WALNUT)
    beam(p+Z*2.289-Y*2.014,p+Z*2.289+Y*2.014,.098,COP)
    plaque(p+X*.65-Z*.16,'纸 伞 埠',2.782,.542,TEA,CANVAS,pi*.5)
    finish()
    new('Lit_2_PaperRoute',p)
    for i in [-1.,0.,1.]:
        b=p+Y*1.229*i
        pole(b,b+Z*1.508,.037,BAM)
        lathe(b,[(.32,.076),(.69,.159),(1.178,.218),(1.301,.144),(1.46,.027)],CIN if not i else OCHRE,10)
        ring(b+Z*.726,.171,.046,.067,PAP)
        pole(b+Z*1.47,b+Z*2.271,.015,WALNUT)
    for i in [-1.,1.]:
        b=p+Y*1.667*i+Z*1.866+X*.25
        pearl(b)
        cyl(b,.234,.044,AMBER,7)
    finish()
    a=V((127.66,-61.227,.031));new('SaltPiles',a)
    for j in (0,1):
        p=a+V((-1.223*j,-.56,.008))
        box(p-Z*.251,(1.217,1.63,.498),PLANK)
        vessels.jar(p,.426,'g537473' if j else 'c974633',False)
        col('SaltJar',p+Z*.108,(.916,.908,1.253))
        beam(p-Z*.493,p+V((.069,-1.417,-2.433)),.117,INK)
    finish()

def build(m):
    section('13  /  Slipway, hollow bridge and receiving shutter')
    for row in LOTS:
        if row[-1]!='freight' or row[0] in SCREENS:continue
        board(*row_info(row)[:-1])
    scales()
    high_shutter()
    shore_trades(m)
