"""The pneumatic mail works at East Court. Metres (east, north, up).
The service floor never moves; just the 46 m woven belt has carrier motion.
COL_MailBelt is one body with its own north-running surface, not a volume.
"""
from ring_kit import *

FLOOR=8.18
W=96.
BRICK='ta8bec0'
PEWTER='p7e929f'
DENIM='p3c556b'
SLATEBLUE='m3e6880'
GOLD='me89553'
GINGER='mb85232'
CLOTH='335563'
WHITE='tede0c8'
RUBBER='a30414f'

def commuter():
    # Palm icon and the moving motor window are visible from the real
    # switch roof. No floating instructions or extra quest trigger.
    new('Postal_SortingDock',(96.,-74.,FLOOR))
    deck(96.,-79.8,FLOOR,6.,4.6,PEWTER,SLATEBLUE,.471,'MailDock')
    deck(98.5,-73.,8.1,1.,6.,PEWTER,SLATEBLUE,.41,'MailDock')
    for u in S:
        cast_post(96.+2.456*u,-80.72,FLOOR-.471,r=.261,mat=PINE)
        x=96.+1.716*u
        for y in (-77.965,-70.21,-61.431):
            if y>-77.5:cast_post(x,y,FLOOR-.427,r=.196,mat=PINE)
            for t in S:beam((x,y,5.59),(x,y+1.677*t,7.673),.149,COPPER)
        beam((x,-81.,7.599),(x,-58.1,7.599),.171,PINE)
    # The service catwalk stays below the luggage jump from the old office.
    for sign in S:
        x=99.27+sign*.214
        for y in (-78.823,-79.816):
            line((x-.199,y+.47,8.132),(x+.214,y,8.132),.088,STRAW)
    box((97.761,-79.283,8.206),(.831,.067,.022),BELL)
    box((97.363,-78.561,8.206),(.061,1.494,.019),BELL)
    for s in S:
        x=96.+s*1.288
        line((x,-80.81,8.211),(96.,-78.921,8.211),.135,MINT)
    # No furniture at the actual switch or its interact ray.
    phi=.869
    pt=V((101.266,-97.132,11.838));q=rz(phi)
    plaque(pt,'总 闸   ·   北 环 邮 带',4.073,.721,PINE,HALO,phi)
    take('MailSign',pt,(4.073,.163,.721),q)
    for s in S:
        v=pt+q@V((1.524*s,0.,-.798))
        block('MailLeg',v,(.171,.181,1.59),BELL,q)
    finish()
    new('Postal_Belt',(W,-54.5,FLOOR))
    # One uninterrupted sheet. Side paint and drive teeth sit flush.
    block('MailBelt',(W,-54.5,FLOOR-.192),(4.,46.,.384),RUBBER)
    for sign in S:
        x=W+sign*1.918
        box((x,-54.5,FLOOR-.196),(.158,46.,.404),SLATEBLUE)
        box((x,-54.5,FLOOR+.016),(.061,45.859,.009),BELL)
        box((x-sign*.212,-54.5,FLOOR+.008),(.125,45.99,.012),CLOTH)
        for y in (-77.082,-69.673,-61.742,-57.324,-52.473,-46.48,-41.389,-36.912,-31.877):
            cyl((x+sign*.09,y,FLOOR-.183),.139,.058,NICKEL,10,ry(pi*.5))
        # The copper throat is the empowered takeoff zone. The dull grey
        # strip beyond is a buffer where a rider comes to rest.
        box((x-sign*.164,-33.714,FLOOR+.023),(.426,2.913,.011),WARM)
        for y in (-35.089,-32.344):
            box((x-sign*.417,y,FLOOR+.028),(.658,.147,.021),CHALK)
        for y in (-34.828,-34.064,-33.305,-32.557):
            line((x-sign*.176,y-.114,FLOOR+.034),(x-sign*.352,y+.157,FLOOR+.034),.114,CLAY)
    deck(W,-30.534,FLOOR,4.,1.932,TAUPE,SLATEBLUE,.33,'MailDock')
    deck(W,-28.,5.9,6.,4.,DENIM,PINE,.37,'MailDock')
    for y in (-31.216,-30.942,-30.661):
        box((W,y,FLOOR+.027),(3.437,.074,.014),BLUE)
    edge((94.15,-29.592,FLOOR+.005),(97.849,-29.592,FLOOR+.005),STRAW)
    finish()
    # One batched, repeating tread strip. Its motion is bounded by one
    # 1.15 m pitch; it never intrudes onto a static walking surface.
    new('Moving_PostalTread',(W,-54.5,FLOOR))
    for i in range(39):
        y=-77.487+i*1.15
        box((W,y,FLOOR+.017),(3.203,.013,.013),DRAB)
        for s in S:
            x=W+s*1.403
            line((x,y+.016,FLOOR+.027),(x-s*.382,y+.391,FLOOR+.027),.073,'739da6')
            box((x+s*.217,y+.132,FLOOR+.021),(.059,.231,.012),NICKEL)
    finish()
    # A single light source mesh, including the small switch-side jewel.
    new('Moving_PostalLamp',(96.,-58.712,9.91))
    for y in (-77.294,-59.16,-39.65):
        for s in S:
            for i in range(4):
                box((96.+s*1.773,y+i*.614,FLOOR+.024),(.094,.295,.014),SEA)
    for s in S:
        box((96.+s*3.598,-59.172,11.532),(.418,.124,.177),SEA)
    cyl(pt+q@V((-1.807,-.113,0.)),.082,.068,SEA,12,q@rx(pi*.5))
    finish()

def parcel(x,y,h,w,d,t,i):
    # Padded brown envelopes, printed corner stamps, cord and routing slips.
    p=V((x,y,h+t/2));q=rz(i*.071)
    box(p,(w,d,t),['b88059','9d6148','dfbb83','b79873'][i%4],q,.017)
    box(p+q@V((.08*w,0.,0.)),(.047,d+.014,t+.009),CHALK,q)
    box(p+q@V((0.,-.098*d,0.)),(w+.012,.038,t+.014),VARNISH,q)
    top=p+q@V((-.224*w,.156*d,t*.5+.011))
    box(top,(w*.24,.181,.009),CANVAS,q)
    box(top+q@V((.022,.071,.009)),(.071,.041,.006),CLAY,q)
    for j in range(3):
        box(top+q@V((-.006,.025-j*.031,.007)),(.112,.013,.008),INK,q)

def workhall():
    new('Postal_Lobby',(96.,-45.,3.))
    # Two shopfronts broken by a cross street, not a cul-de-sac.
    for sign in S:
        x=96.+7.236*sign
        for y in (-58.636,-50.466,-39.034,-31.417):
            cast_post(x,y,13.43,r=.247,mat=PINE)
            for z in (3.51,7.264,10.247):
                box((x,y,z),(.673,.638,.238),GOLD,b=.031)
        for y,l in [(-54.518,7.881),(-35.373,7.02)]:
            block('MailWall',(x,y,3.895),(.428,l,7.79),BRICK)
            opening = sign<0 and y< -50.
            if opening:
                # The west access door is an actual cut, not an opaque
                # window covering the old stair. Space for a full jump.
                block('MailWall',(x,y,12.616),(.428,l,1.564),BRICK)
                for end in S:
                    lo,hi=(y-l*.5,-57.323) if end<0 else (-53.197,y+l*.5)
                    block('MailWall',(x,(lo+hi)*.5,9.871),(.428,hi-lo,3.936),BRICK)
                for t in S:
                    plaque((x+t*.286,-55.316,12.344),'西 梯   /   快 件',3.434,.612,BLUE,HALO,pi*.5*t)
            else:
                block('MailWall',(x,y,10.641),(.428,l,5.513),BRICK)
            for t in S:
                # Windows on both faces. Their frame stays inside the pier.
                for h in ((2.216,5.8) if opening else (2.216,5.8,10.448)):
                    transom(x+t*.181,y,h,l-.44,2.39,rz(pi*.5*t),BLUE,MIST,h<10.)
                box((x+t*.2,y,.561),(.227,l,.914),SLATEBLUE)
        box((x,-45.,7.59),(.616,27.66,.463),SLATEBLUE)
        box((x,-45.,7.901),(.647,27.68,.107),COPPER)
        for y in (-56.75,-52.43,-37.379,-32.887):
            pole((x-sign*.372,y,.33),(x-sign*.372,y,7.761),.089,GOLD)
        # Two shunting desks, staggered so the middle crossing is unbroken.
        u=96.+sign*4.971
        m=-53.393 if sign<0 else -36.952
        block('MailCounter',(u,m,.539),(2.285,4.359,1.078),PINE,b=.043)
        box((u,m,1.064),(2.351,4.412,.116),LARCH,b=.022)
        for j in range(4):
            box((u-sign*1.134,m+1.017*(j-1.5),.561),(.048,.869,.741),SLATEBLUE,b=.012)
            box((u-sign*1.173,m+1.017*(j-1.5),.771),(.041,.388,.037),BELL)
        for j in range(4):
            parcel(u+.76*(j%2-.5),m+.867*(j-1.5),1.133,.736,.524,.218+j*.086,j+sign)
    for sign in S:
        x=96.+1.938*sign
        for y in (-57.792,-51.431,-38.823,-32.062):
            cast_post(x,y,7.614,r=.184,mat=SLATEBLUE)
            beam((x,y,5.941),(x+sign*1.793,y,7.572),.216,PINE)
        for h in (6.997,7.334):
            beam((x,-58.901,h),(x,-31.78,h),.114,SLATEBLUE)
        for k in range(9):
            y=-56.5+2.811*k
            box((x-sign*.237,y,7.461),(.198,1.416,.122),BLUE)
            box((x-sign*.237,y,7.384),(.122,1.229,.055),HALO)
    plaque((96.,-59.038,5.73),'云 台   ·   分 拣 所',8.526,1.19,PINE)
    take('MailSign',(96.,-59.038,5.73),(8.526,.174,1.19))
    for s in S:
        for y in (-59.,-31.):
            x=96.+s*3.882
            pole((x,y,5.673),(x,y,7.7),.082,GOLD)
    plaque((96.,-30.913,5.73),'东 街   ／   分 拣 所',8.526,1.19,PINE,HALO,pi)
    take('MailSign',(96.,-30.913,5.73),(8.526,.174,1.19))
    finish()
    new('Postal_West',(91.75,-45.,8.18))
    deck(91.75,-43.76,FLOOR,4.5,32.48,PEWTER,BLUE,.42,'MailDock')
    slope_w=4.
    ramp((91.75,-19.,5.9),(91.75,-27.52,FLOOR),slope_w,PEWTER,PINE,True)
    ramp((86.23,-34.,0.),(86.23,-53.,FLOOR),3.184,OLD,PINE,True)
    deck(87.865,-55.31,FLOOR,3.77,4.62,PEWTER,PINE,.41,'MailDock')
    # Main access remains open below the stair. Low overhead steel lives
    # only on the west catwalk; step across the belt to bypass it.
    block('Shutter',(91.156,-45.,10.601),(5.376,.471,2.284),PINE)
    for k in range(17):
        x=88.884+.282*k
        box((x,-45.,9.599),(.134,.523,.236),STRAW,ry(-.419))
    for sign in S:
        plaque((91.664,-45.+sign*.277,10.816),'低 梁',2.618,.711,BLUE,HALO,pi if sign>0 else 0.)
    for y in (-53.434,-56.981):
        cast_post(86.64,y,7.729,r=.222,mat=SLATEBLUE)
    # Gangway across the gap to the existing eastern apartment.
    deck(100.25,-45.5,FLOOR,4.5,28.,PEWTER,BLUE,.42,'MailDock')
    edge((102.409,-47.,FLOOR),(102.409,-42.,FLOOR))
    edge((106.563,-47.,9.207),(106.563,-42.,9.207))
    finish()

def crown():
    new('Postal_Crown',(96.,-48.,13.23))
    # Three oversailing ribs and a real roof access lane. The eastern
    # ramp does not meet any roof collider until reaching its top lip.
    deck(93.919,-48.81,13.43,10.212,19.482,PEWTER,BLUE,.362,'MailRoof')
    deck(101.11,-55.785,13.43,4.17,5.532,PEWTER,BLUE,.362,'MailRoof')
    deck(101.11,-37.511,13.43,4.17,3.12,PEWTER,BLUE,.362,'MailRoof')
    deck(93.919,-37.511,13.43,10.212,3.12,PEWTER,BLUE,.362,'MailRoof')
    ramp((100.833,-53.019,FLOOR),(100.833,-39.061,13.43),3.314,PEWTER,SLATEBLUE,True)
    for y in (-58.157,-54.962,-39.762):
        block('MailSign',(94.08,y,12.803),(10.03,.353,.51),SLATEBLUE)
        for s in S:
            x=96.+s*2.26
            box((x,y,12.463),(.314,.27,.188),GOLD)
            box((x,y,12.341),(.223,.212,.061),HALO)
        box((94.079,y,12.52),(9.874,.269,.051),BELL)
    # Offset the visible sign and takeoff chevrons to keep a central
    # landing silhouette visible behind a standing third-person runner.
    plaque((96.,-59.021,11.515),'北 环 快 件    /    分 拣 所',8.126,1.062,SLATEBLUE,HALO)
    take('MailSign',(96.,-59.021,11.515),(8.126,.188,1.062))
    for x in (92.844,98.97):pole((x,-59.,11.943),(x,-58.16,13.079),.089,GOLD)
    for s in S:
        x=96.+s*1.493
        for h in (11.796,12.043):
            pole((x,-56.32,h),(x,-39.741,h),.093,GOLD if h>12 else COPPER)
        for j in range(6):
            y=-55.981+j*2.897
            box((x,y,11.932),(.282,.161,.64),PINE,b=.024)
            box((x,y,11.573),(.156,.139,.104),HALO)
        for k in range(5):
            y=-54.835+k*3.191
            box((x,y,12.922),(.238,2.603,.299),BELL)
        for k in range(7):
            y=-57.925+k*3.537
            box((94.158+s*2.091,y,13.449),(3.588,.118,.021),NICKEL)
    for y in (-55.72,-37.643):
        box((91.49,y,13.46),(4.733,.093,.029),BELL)
    finish()

def bins():
    new('Postal_Racks',(96.,-20.,8.4))
    # The low gap is continuous between both recovery points.
    for x,y,h,l in [(96.,-20.,10.32,4.53),(96.,-15.7,11.85,4.07),(96.,-10.842,13.58,5.646)]:
        deck(x,y,h,4.19,l,PEWTER,BLUE,.44,'MailDock')
        edge((x-1.962,y-l*.5+.081,h+.014),(x+1.962,y-l*.5+.081,h+.014))
        for sign in S:
            for u in S:
                # All uprights sit at the perimeter of the recovery lane.
                xx=x+sign*1.957
                yy=y+u*(l*.5-.297)
                cast_post(xx,yy,h-6.34,5.9,.113,SLATEBLUE)
            beam((x+sign*1.957,y-l*.5+.183,6.146),(x+sign*1.957,y+l*.5-.183,h-.521),.093,COPPER)
    for j,(y,h,d) in enumerate([(-22.728,7.093,2.436),(-20.232,8.697,2.556)]):
        x=99.328
        flat(x,y,2.466,d,h,'me16647',CLAY,5.9,'MailBin',False)
        top=h-.294
        for row in range(3 if j else 1):
            for k in range(3):
                n=x+.726*(k-1)
                box((n,y-d*.5-.042,top-.747*row),(.672,.062,.482),GINGER,b=.014)
                box((n,y-d*.5-.081,top-.747*row+.039),(.319,.048,.12),BLUE)
                box((n,y-d*.5-.103,top-.747*row+.012),(.256,.017,.053),CHALK)
        for sign in S:
            box((x+sign*1.09,y,h+.014),(.066,d-.1,.022),STRAW)
        edge((98.275,y-d*.5+.038,h),(100.381,y-d*.5+.038,h),STRAW)
    wing(96.,-9.72,13.58,.158,.783)
    for s in S:
        x=96.+s*1.862
        box((x,-21.629,10.037),(.162,.158,.133),HALO)
    # The window sill and the missed-jump floor have different messages.
    plaque((96.,-22.403,9.836),'北 环   ·   交 接 窗',4.023,.661,PINE)
    plaque((96.,-22.369,9.067),'←  回 梯     红 柜  →',3.844,.581,BLUE,CHALK)
    take('MailSign',(96.,-22.396,9.519),(4.019,.27,1.429))
    finish()

def runner_edges():
    # Survey paint on the three existing roofs, not extra catch boxes.
    # A shallow mint nosing on the old stair shows where to land across
    # the alley. The main street and the stair underneath are unchanged.
    new("Postal_EastExchange",(92.,51.,7.30))
    landing(91.,21.,5.8,1.81)
    edge((89.03,28.927,5.831),(92.97,28.927,5.831),WARM)
    edge((88.942,33.562,7.332),(93.057,33.562,7.332))
    edge((93.286,56.408,7.332),(96.22,56.408,7.332),WARM)
    for sign in S:
        x=94.988+sign*.843
        line((x,54.334,7.341),(95.272,55.334,7.341),.124,CHALK)
    a,b,p,f,u,n,q=frame((102.,53.,0.),(93.,67.,10.5))
    for t in (.669,.719,.762):
        box(a.lerp(b,t)+n*.032,(3.11,.112,.018),MINT,q)
    finish()
    new("Postal_EastWing",(84.,113.,12.23))
    wing(84.,112.179,12.207,0.,.955)
    edge((81.574,114.431,12.224),(86.426,114.431,12.224),WARM)
    landing(84.,127.,10.25,1.521)
    finish()

def build():
    section('24 · Dispatch / sorting floor')
    commuter()
    workhall()
    crown()
    bins()
    runner_edges()
