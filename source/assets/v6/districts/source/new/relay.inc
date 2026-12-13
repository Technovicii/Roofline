"""Central Relay: a public reading room on one side and a lifeboat shed on the other.
The six interaction positions are common to the winter hearing, the race and dawn."""
def clock(x,y,z,r,time=(6,41)):
    for d,b,c in [(.23,1.06,iron),(.17,1.01,sand),(.13,.946,'EBEAD6')]:
        tube((x,y+d,z),(x,y+d-.085,z),r*b,c,'alloy' if d>.14 else 'satin',36)
    for k in range(12):
        a=k*pi/6
        def q(t):return (x+sin(a)*t*r,y+.014,z+cos(a)*t*r)
        beam(q(.72 if k%3==0 else .79),q(.87),r*.053,iron)
    for k,a in enumerate([time[0]*pi/6+time[1]*pi/360,time[1]*pi/30]):
        l=r*(.55 if k==0 else .76)
        beam((x,y-.029-k*.04,z),(x+l*sin(a),y-.029-k*.04,z+l*cos(a)),.061*r if k==0 else .037*r,iron)
    tube((x,y-.14,z),(x,y,z),r*.07,bronze,n=12)
def jamb(x,y,h):
    box(x,y,h*.5,.62,.61,h,iron,'alloy',.065)
    box(x,y,.55,.87,.86,1.18,ash,'satin',.055)
    for s in S:
        box(x+s*.275,y-.31,h*.5,.058,.072,h,aluminum,'alloy')
    box(x,y-.347,2.48,.083,.068,1.87,brass,'filament')
def indoor(a,b,w=14.7,high=8.7,typ=0):
    y=(a+b)/2;d=b-a
    for s in S:
        # Real side circulation plinths kept behind tactile barrier curbs.
        x=s*(w+5.2)*.5
        box(x,y,-.32,w-5.2,d,.62,['435C62','576572'][typ])
        stretches=[(a,b)] if s<0 or a!=69 else [(a,83.27),(85.84,b)]
        for ca,cb in stretches:
            box(s*5.38,(ca+cb)*.5,.18,.34,cb-ca,.36,slate,'alloy',.047)
            hit(s*5.38,(ca+cb)*.5,.18,.34,cb-ca,.36,'Curb')
        # A podium and perimeter curb, identical collision width to the model.
        hit(x,y,-.32,w-5.2,d,.62,'Arcade')
        # Anchor the public buildings into their marine caissons; no floating end rooms.
        for yy in (a+.93,b-1.08):
            xx=s*(w*.71)
            box(xx,yy,(sea-1.1)*.5,1.48,1.49,-sea+1.3,slate,'alloy',.13)
            box(xx,yy,-.986,2.04,2.21,.68,ash,'alloy',.17)
            beam((xx,yy,-6.5),(s*3.,yy,-.72),.52,ash,'alloy')
            if s==1:beam((-xx,yy,-1.1),(xx,yy,-1.1),.42,iron,'alloy')
        # Brass-framed glass above the reading booths; black wainscot below.
        box(s*w,y,1.25,.26,d,2.7,iron)
        face([(s*w,a,2.6),(s*w,b,2.6),(s*w,b,high+.8),(s*w,a,high+.8)],'FFFFFF','curtain',rectuv(d/19,.27,0.,.34),True)
        for height in (2.6,high):
            box(s*w,y,height,.54,d,.35,slate,'alloy')
        for k in range(ceil(d/3)):
            box(s*(w-.11),a+k*3,high*.5,.36,.17,high+.21,aluminum,'alloy')
        box(s*(w-2.7),y,high+.36,5.73,d,.38,iron)
        box(s*(w-4.8),y,high-.05,.11,d,.07,brass,'filament')
        for k in range(5):
            box(s*(w-1.-k*.79),y,high-.08,.11,d,.43,['C38B56','916038'][k%2])
    count=round(d/6)
    for i in range(count+1):
        yy=a+i*d/count
        for s in S:
            x=s*(w-4.77);jamb(x,yy,high)
            beam((x,yy,high-3.5),(x-s*3.63,yy,high+.3),.34,ash,'alloy')
            beam((x,yy,high-3.5),(x+s*2.9,yy,high+.12),.34,ash,'alloy')
            box(x,yy,high+.49,.25,.71,.62,bronze)
        # Bowstring skylights, translucent look with a large central opening.
        for j in range(12):
            def arc(k,u=0):return V(((w-4.6)*cos(k*pi/12),yy+u,high+sin(k*pi/12)*3.68))
            beam(arc(j),arc(j+1),.29,white,'alloy')
            if i<count and j not in (4,5,6,7):
                face([arc(j,.05),arc(j+1,.05),arc(j+1,d/count-.05),arc(j,d/count-.05)],'FFFFFF','curtain',rectuv(.18,.1,j*.15,.31),True)
                if j%2==0:beam(arc(j),arc(j,d/count),.155,ash)
        if not i%2:
            for s in S:
                x=s*3.87
                tube((x,yy,high-.91),(x,yy,high+3.13),.033,iron,n=5)
                tube((x,yy,high-1.07),(x,yy,high-.81),.58,slate,'alloy',12,.38)
                cyl(x,yy,high-1.074,.497,.061,white,'filament')
def cross_sign(y,j,z=4.19,w=5.8):
    sign(0,y,z,w,w*.25,j)
    for s in S:
        x=s*w*.37
        tube((x,y+.09,z+.24),(x,y+.09,8.93),.041,iron,'alloy')
    box(0,y+.09,8.84,20,.26,.32,slate,'alloy')
def chair(x,y,up=False):
    for s in S:
        beam((x+s*.213,y-.225,.03),(x+s*.213,y+.22,.48),.044,aluminum,'alloy')
        beam((x+s*.213,y+.203,.03),(x+s*.213,y-.20,.48),.044,iron,'alloy')
    box(x,y,.485,.55,.46,.077,'5F938F' if up else '395C6A','satin',.056)
    box(x,y-.22,.69,.52,.073,.43,'2F4857','satin',.021)
    box(x,y-.184,.76,.48,.077,.25,'598A90','satin',.021)
def files(x,y,z,angle=0):
    box(x,y,z+.024,.42,.366,.045,'C29A66',b=.014)
    paper=V((x+.043,y-.03,z+.054))
    ex=V((cos(angle),sin(angle),0));ey=V((-sin(angle),cos(angle),0))
    face([paper+ex*(i*.146)+ey*(j*.19) for i,j in ((-1,-1),(1,-1),(1,1),(-1,1))],'FFF9E8')
    for j,length in enumerate([.135,.173,.241,.19,.084]):
        p=paper-ex*.12+ey*(.127-j*.052)+V((0,0,.003))
        face([p,p+ex*length,p+ex*length+ey*.009,p+ey*.009],iron if j else 'AD4A37')
    stamp=paper+ex*.084-ey*.086
    ring(stamp.x,stamp.y,stamp.z+.003,.033,.006,'B4463D','satin',14)
def table(x,y,documents=False):
    box(x,y,.881,3.36,1,.127,'AE7247','satin',.064)
    box(x,y-.37,.47,3.08,.12,.74,iron,'alloy')
    for s in S:
        box(x+1.33*s,y,.416,.11,.9,.83,slate,'alloy')
        if documents:files(x+.88*s,y,.945,s*.27)
        tube((x+s*1.2,y-.24,.951),(x+s*1.2,y+.067,1.24),.024,iron,n=5)
        tube((x+s*1.2,y+.067,1.24),(x+s*1.2,y+.18,1.25),.039,black,n=6)
    if documents:files(x,y,.945,.08)
    hit(x,y,.476,3.36,1,.952,'Table')
def shelf(x,y,s):
    box(x+.43*s,y,1.72,.16,4.18,3.44,iron,'alloy')
    for q in S:box(x,y+q*2.04,1.68,.94,.084,3.36,'85654B')
    for j in range(6):
        h=.31+j*.566
        box(x,y,h,.91,4.04,.066,'AC8960','satin',.021)
        for k in range(7):
            yy=y+(k-3)*.55
            if rng.random()<.14:continue
            box(x+R(-.034,.047),yy,h+.24,.76,.51,.394,choice(['B09068','9D845F','B6AB89','829194','AF754A']),b=.026)
            box(x-s*.422,yy,h+.27,.021,.26,.13,'DDD2B1')
            box(x-s*.443,yy,h+.266,.02,.12,.027,inkdark)
        box(x-s*.46,y,h-.026,.026,3.94,.029,bronze,'alloy')
    hit(x,y,1.73,1.,4.16,3.46,'Archive')
def lifepack(x,y):
    for j in range(2):
        z=.31+j*.614
        box(x,y,z,1.67,1.16,.58,'427472','satin',.082)
        box(x,y,z+.211,1.73,1.21,.096,'AFC4C0','alloy',.047)
        for s in S:box(x+.61*s,y,z,.068,1.24,.59,slate,'alloy')
        box(x,y-.585,z-.043,.37,.04,.11,white)
        box(x,y-.592,z-.043,.11,.04,.37,white)
    hit(x,y,.615,1.74,1.26,1.23,'Shelter')
def relay():
    global inkdark
    inkdark='475151'
    layer('A · civil engineering')
    tide(sea);skyline(70)
    for s in S:
        for j in range(5):
            y=j*54+10
            x=s*R(23,39)
            h=R(5,29);w=R(7,13)
            tower(x,y,w,16,h,1)
    # Vaulted shell / north-facing rooflights.
    layer('B · public hearing loggia')
    indoor(-13,51)
    cross_sign(9,0,4.83,6.54)
    cross_sign(45,1,4.33,5.7)
    for side in S:
        x=side*7.46
        for yy in [4,13]:bench(x,yy,True)
        for j in range(5):
            for k in range(4):
                chair(side*(6.42+k*.815),27+j*1.37,(k+j)%4==1)
            hit(x+side*.2,27+j*1.37,.46,3.15,.56,.92,'Seats')
        table(x,40.96,True)
        chair(x,42.)
        sign(side*8.02,44,2.94,4.85,1.2125,1,-side*.20,True)
        clock(side*6.55,17.2,4.43,.96)
        beam((side*6.55,17.41,4.43),(side*6.55,17.41,8.98),.087,aluminum)
    layer('C · parallel ramps and emergency crossing')
    for j in range(1,5):
        y=40*j+20
        for s in S:
            x=s*3.26
            # Alternate east/west collapses, centerline open to the ocean.
            trouble=(s>0)==(j%2==1)
            for p in S:
                xx=x+p*1.94
                for t in S:
                    a=y+9*t;b=y+(1.63 if trouble else .02)*t
                    tube((xx,a,-.74),(xx,b,-.74),.144,iron,'alloy')
                    if abs(xx)<3:
                        beam((xx,a,-.27),(xx,b,-.27),.14,brass,'filament')
            if trouble:
                for a in S:
                    for k in range(5):
                        xx=x+(k-2)*.67
                        yy=y+a*1.47
                        tube((xx,yy,-.33),(xx+R(-.17,.17),yy-a*R(.31,.74),R(-1.24,-.59)),.049,bronze,'alloy')
            # Safety rail suspended on the outside of the fork, not across the center.
            xx=s*5.53
            for t in S:
                yy=y+t*8.74
                jamb(xx,yy,3.8)
                beam((s*5.34,yy,-.17),(s*9.56,yy,-7.36),.64,slate)
                tube((xx,yy,3.58),(xx,y,-.32),.069,aluminum,'alloy')
            tube((xx,y-9,.7),(xx,y+9,.7),.061,iron,'alloy')
            tube((xx,y-9,.75),(xx,y+9,.75),.029,brass,'filament')
            if j in (1,3):sign(s*6.03,y-7.66,2.56,3.14,.785,2 if s==1 else 3,-s*.48,True)
    layer('D · stacks and recorded dispatches')
    for j in range(2,5):
        y=j*40
        indoor(y-11,y+11,13.8,8.1,1)
        cross_sign(y+5,j,4.37,5.48)
        for s in S:
            if j<4:
                for k in (-1,0,1):shelf(s*8.47,y+k*5.9,s)
                table(s*6.38,y+1.46,True)
            else:
                table(s*6.56,y+.91,True)
                for q in S:
                    x=s*7.95+.71*q
                    chair(x,y+2.47)
                    box(x,y+2.21,1.2,1.11,.088,.69,black,b=.031)
                    box(x,y+2.144,1.19,.98,.051,.56,'3F797F','polar')
                    for t in range(4):
                        box(x-.08,y+2.106,1.35-t*.095,R(.41,.76),.024,.029,ice)
                sign(s*7.73,y+5.03,2.93,4.54,1.135,4,-s*.23,True)
    ring(6.9,84.55,-.003,.649,.05,brass,'alloy')
    ring(6.9,84.55,-.003,.732,.018,brass,'filament')
    layer('E · evacuation gallery / dawn terrace')
    indoor(189,213,15.2,9.73)
    # A second entrance opposite the movable bridge; preserve the sight line to dawn.
    indoor(223.8,233.8,13.5,8.97)
    for s in S:
        for yy,direction in [(212.42,-1),(224.38,1)]:
            x=s*5.94
            box(x,yy,-1.18,1.23,1.18,1.91,slate,'alloy',.083)
            tube((x-.69,yy,-.77),(x+.69,yy,-.77),.543,bronze,'alloy',n=16)
            tube((x-.706,yy,-.77),(x+.706,yy,-.77),.316,iron,'alloy',n=12)
            box(x,yy,.35,.47,.61,.75,'B77638','alloy',.08)
            cyl(x,yy,.873,.146,.348,brass,'filament')
            cyl(x,yy,1.075,.173,.064,iron,'alloy')
            # Tilting deck scissor brackets and amber dock plates stay on both banks.
            beam((x,yy,-1.38),(x,yy+4.8*direction,-6.45),.26,slate,'alloy')
            tube((x,yy,-1.38),(x,yy+2.68*direction,-4.25),.24,aluminum,'alloy',n=8)
            box(x+2*s,yy,.72,3.56,.266,1.46,iron,'alloy',.033,'Gate')
            box(x+2*s,yy-.16,.97,3.38,.034,.122,sand,'filament')
            for t in range(6):
                xx=x+s*(.32+.569*t)
                beam((xx,yy-.16,.22),(xx+s*.25,yy-.16,.74),.139,'DF8D44','alloy')
    for yy,direction in [(212.42,-1),(224.38,1)]:
        for i in range(13):
            x=(i-6)*.73
            box(x,yy,.006,.563,.151,.009,'E9B354','alloy')
            box(x,yy+direction*.32,.006,.536,.033,.009,iron,'alloy')
            if i in (1,3,6,9,11):box(x,yy-direction*.28,.007,.38,.118,.01,brass,'filament')

    cross_sign(200,5)
    cross_sign(230,6,5.49,6.55)
    for s in S:
        for j in range(4):
            yy=193+4.76*j
            x=s*7.85
            if j in [1,3,5]:
                bench(x,yy,True)
            else:
                lifepack(x,yy)
                lifepack(x+s*1.88,yy)
        sign(s*8.75,210,3.02,4.8,1.2,7,-s*.4,True)
        for i in range(7):
            yy=233.8+i*2.86
            cyl(s*5.04,yy,.52,.06,1.04,aluminum,'alloy',8)
        tube((s*5.04,233.8,1.08),(s*5.04,251,1.08),.071,sand,'alloy',8)
        hit(s*5.04,242.4,.54,.12,17.2,1.08,'Rail')
    for i in range(9):cyl((i-4)*1.26,251,.52,.058,1.04,aluminum,'alloy',8)
    for z in (.31,.68,1.07):tube((-5.04,251,z),(5.04,251,z),.042 if z<1 else .072,ice,'alloy',8)
    hit(0,251,.54,10.08,.14,1.08,'Rail')
    # The salt flats visible from the same hearing hall on day four.
    for j in range(42):
        x=R(-43,43);y=R(270,345)
        shard(x,y,sea,R(.9,3.2),R(3,18),R(-.45,.45))
    for j in range(17):wing(R(-22,22),R(254,292),R(.4,11),R(.41,1.37),ice)
    # The four restored platforms are one independently switchable art group.
    # Their collision spans the complete walkable width; no rail obstructs side motion.
    layer('DawnBridge')
    for k in range(4):
        y=60+40*k
        hit(0,y,-.31,2.60,18,.62,'DawnBridge')
        box(0,y,-.375,2.59,17.99,.49,iron,'alloy')
        box(0,y,-.081,2.58,17.996,.144,'5B5651')
        for j in range(60):
            yy=y-8.85+j*.30
            box(0,yy,-.056,2.47,.293,.112,choice(['AB804E','C1905E','B38B61','AE7C4E','B48956']),'satin',.014)
        for s in S:
            box(1.239*s,y,-.066,.103,17.986,.144,brass,'alloy')
            box(1.084*s,y,-.023,.043,17.984,.054,ash,'alloy')
            for j in range(9):
                yy=y-8.+2*j
                box(1.151*s,yy,.004,.058,.63,.010,brass,'filament')
                for q in S:
                    cyl(1.151*s,yy+.373*q,.004,.028,.012,iron,'alloy',6)
        for j in range(3):
            yy=y-7.5+j*7.5
            for s in S:
                pts=[(0.,yy-.19,.005),(.39*s,yy+.145,.005),(.12*s,yy+.052,.005),(0.,yy-.037,.005)]
                face(pts if s==1 else pts[::-1],'FADE9D','alloy')
