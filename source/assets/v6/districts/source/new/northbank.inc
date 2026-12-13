"""Northbank in October. Family workshops, the kite garden and the 15:20 northbound."""
def leafspray(p,r,phi,tint='FFFFFF'):
    u=V((cos(phi),sin(phi),R(-.42,.40)))*r;v=V((-sin(phi)*.24,cos(phi)*.24,R(.62,1.16)))*r
    face([p-u-v,p+u-v,p+u+v,p-u+v],tint,'leaf',rectuv())
def ginkgo(x,y,z=0,h=7.6,raised=True):
    bark=['62503D','614A39','81593B','463C33','604735']
    if raised:
        box(x,y,z+.167,2.67,2.52,.36,'A39780','satin',.19)
        box(x,y,z+.335,2.47,2.33,.072,'4D513B','satin',.17)
        hit(x,y,z+.18,2.67,2.52,.36,'Planter')
        hit(x,y,z+h*.24,.56,.55,h*.47,'Ginkgo')
    foot=V((x,y,z));fork=foot+V((R(-.17,.21),R(-.21,.24),h*.35))
    peak=fork+V((R(-.69,.69),R(-.48,.48),h*.57))
    tube(foot,fork,h*.042,bark,'satin',8,h*.025)
    tube(fork,peak,h*.029,bark,'satin',7,h*.004)
    for k in range(8):
        alpha=k*2.4+R(-.3,.3)
        q=V((cos(alpha),sin(alpha),0))
        f=fork.lerp(peak,k*.076)
        branch=f+q*R(.135,.227)*h+V((0,0,h*R(.11,.27)))
        tip=branch+q*R(.09,.16)*h+V((0,0,h*.144))
        tube(f,branch,h*.016,bark,'satin',5,h*.008)
        tube(branch,tip,h*.009,bark,'satin',5,.008)
        twig=branch+V((-sin(alpha)*h*.13,cos(alpha)*h*.14,h*.13))
        tube(branch,twig,h*.006,bark,'satin',4,.016)
        for pos in (twig,tip,branch.lerp(tip,.35)):
            tint=choice(['FFF5E4','FFFFFF','F5D2A8','FFC891','F9FFB9'])
            leafspray(pos,R(.14,.212)*h,alpha+.5,tint)
            leafspray(pos,R(.15,.223)*h,alpha+1.74,tint)
    for j in range(5):leafspray(peak,.256*h,j*.97)
    if raised:
        for j in range(13):
            dx=R(-1.13,1.13);dy=R(-1.03,1.03)
            p=V((x+dx,y+dy,z+.36))
            for s in S:
                face([p,p+V((.18,-.14,.02)),p+V((R(-.37,.37),R(-.4,.4),R(.21,.55)))],choice(['8F983C','778644','5E7244','A9A753']),two=True)
def lamp_post(x,y,s):
    cyl(x,y,.38,.17,.76,'3F5860','alloy',8,.11)
    cyl(x,y,2.31,.084,4.61,'34505A','alloy',8,.059)
    beam((x,y,4.23),(x-s*.71,y,4.56),.11,'31444A','alloy')
    cyl(x-s*.71,y,4.46,.36,.135,'374E52','alloy',10,.24)
    cyl(x-s*.71,y,4.32,.205,.18,'F3CD82','filament',10,.29)
    hit(x,y,2.3,.17,.17,4.6,'Lamp')
def folded(x,y,z,r,theta=0):
    # Folded kites tied into the renovated trellis.
    u=V((cos(theta),sin(theta),.17));v=V((.14,.23,1));p=V((x,y,z))
    corners=[p-u*r,p+v*r,p+u*r,p-v*r*1.63]
    ctr=p+V((0,-r*.34,-r*.23))
    inks=choice([['CC5736','F9C254','217B8C','E76B44'],['EED988','D6593A','34859A','92CCC9'],['E8C24C','2E7691','D99043','D84E4D']])
    for k,a in enumerate(corners):
        b=corners[(k+1)%4]
        face([a,b,ctr],inks[k],'satin',two=True)
        tube(a,b,r*.016,'7E5039',n=4)
    tube(corners[0],corners[2],.023,'8A6644',n=4)
    tube(corners[1],corners[3],.027,'8A6644',n=4)
    trail=[corners[3]+V((sin(k*.62)*r*.50,k*r*.13,-k*r*.24)) for k in range(10)]
    stroke(trail,r*.025,'CC5334','satin',4)
    for j in range(1,10,3):
        q=trail[j]
        for s in S:face([q,q+V((r*.29*s,.03,.12*r)),q+V((r*.31*s,.07,-.21*r))],inks[j%4],two=True)
def lantern(x,y,z):
    cyl(x,y,z+.387,.023,.523,iron,n=5)
    planet(x,y,z,.234,.234,.34,['E76938','C9382A','D54727','CD5335'],10,5)
    for s in S:
        cyl(x,y,z+.292*s,.139,.059,'633927','alloy',10)
        cyl(x,y,z+.235*s,.185,.027,brass,'filament',10)
    cyl(x,y,z-.436,.047,.24,'DC5839',n=6)
def tape(x,y,z,s,col):
    box(x,y,z,.112,.36,.24,col,b=.015)
    box(x-s*.06,y,z+.01,.02,.28,.11,'E6D4B4')
    for q in S:tube((x-s*.082,y+q*.073,z+.02),(x-s*.056,y+q*.073,z+.02),.034,navy,n=7)
def workshop(s,y,kind):
    x=11.27*s
    # The shallow arcade is fully reachable; only the shop frontage has a collider.
    box(x,y,1.62,4.71,11.32,3.39,'49392D',b=.13)
    hit(x,y,1.66,4.71,11.32,3.42,'Shop')
    box(x-s*2.39,y,1.65,.121,10.88,2.81,'1D363A')
    for h in [.51,3.,3.22]:
        box(x-s*2.57,y,h,.54,11.59,.143,'BE834F',b=.04)
    for j in range(7):box(x-s*2.45,y-5.43+j*1.81,1.75,.32,.18,3.47,'97552D')
    # Striped rain hood, scalloped timber fascia, lanterns and the original name boards.
    for j in range(24):
        yy=y-5.67+j*.472
        dye='F7DFAF' if j%3==0 else ('A7452B' if kind==2 else '277275')
        face([(9.04*s,yy,3.44),(9.04*s,yy+.47,3.44),(7.37*s,yy+.47,2.91),(7.37*s,yy,2.91)],dye,two=True)
        box(7.37*s,yy+.235,2.804,.036,.46,.217,dye)
    for j in range(5):
        yy=y-4.6+j*2.3
        lantern(s*7.64,yy,2.42)
    box(s*7.97,y,.563,1.06,9.92,1.13,'8F522E',b=.087)
    hit(s*7.97,y,.563,1.06,9.92,1.13,'Counter')
    for j in range(24):box(s*7.42,y-4.8+j*.414,.516,.048,.37,.96,choice(['925634','A2613D','B57648']))
    box(s*7.97,y,1.138,1.26,10.04,.089,'C58C5A',b=.044)
    if kind==2:
        for j in range(7):
            yy=y-4.43+j*1.458
            xx=7.74*s
            cyl(xx,yy,1.245,.142,.149,'F8EEDD',n=13,end=.226)
            cyl(xx,yy,1.331,.201,.015,'CB793B',n=13)
            cyl(xx,yy,1.316,.234,.019,cobalt,n=13)
            for k in S:
                tube((xx+.14*k,yy-.16,1.358),(xx+.28+.031*k,yy+.26,1.385),.009,'6E3820',n=5)
                cyl(xx+.06*k,yy+.044*k,1.352,.052,.021,'75863D',n=6)
            x2=6.53*s
            cyl(x2,yy,.529,.265,.10,'96572F',n=10)
            for q in S:box(x2+q*.136,yy,.25,.089,.23,.48,iron)
            hit(x2,yy,.28,.51,.51,.56,'Stool')
    else:
        for k in range(4):
            yy=y+(k-1.5)*2.1
            # Open spools and tape cases preserved at Xu Yao's shop.
            box(s*8.38,yy,1.619,.36,1.32,.83,'49504D','alloy',.051)
            for q in S:
                tube((s*8.09,yy+q*.276,1.72),(s*8.23,yy+q*.276,1.72),.23,'CBB78B','alloy',16)
                tube((s*8.063,yy+q*.276,1.72),(s*8.17,yy+q*.276,1.72),.081,iron,'alloy',9)
                tape(7.66*s,yy+q*.292,1.3,s,choice(['C9753B','23837B','E3B34B']))
    sign(s*7.88,y,3.96,5.77,1.4425,kind,-s*pi*.5,True)
    sign(s*6.97,y-4.96,3.3,3.43,.858,kind,-s*.32,True)
def town(s,y,span,rows):
    x=s*R(14.4,16.1);length=R(8,10.7);dye=choice(['E5D8B8','DEA86F','A8C4B9','DEC6B0','9FBEBC','D59B79'])
    h=rows*3.14+3.9
    box(x,y,h*.5-1.1,length,span,h+2.2,dye,b=.12)
    cityfront(x-s*length*.5,y,s,span)
    for j in range(rows):
        z=5.17+j*3.14
        xx=x-s*length*.5
        box(xx-s*.42,y,z-1.26,1.22,span+.18,.18,'ECD9B4')
        for k in range(4):
            yy=y+span*((k+.5)/4-.5)
            w=span*.192
            box(xx-s*.073,yy,z,.19,w,1.71,slate,'alloy')
            side=xx-s*.171
            face([(side,yy-w*.45,z-.78),(side,yy+w*.45,z-.78),(side,yy+w*.45,z+.78),(side,yy-w*.45,z+.78)],'FFFFFF','curtain',rectuv(.16,.15,k*.157,.3),True)
            box(side,yy,z,.11,.072,1.64,sand)
            if j%2==0 and (j+k)%3==0:
                for t in range(3):
                    box(side-s*.64,yy+.52*t-.51,z-.67,.47,.43,.34,'995837',b=.066)
                    planet(side-s*.65,yy+.52*t-.51,z-.37,.34,.37,.34,['7A983E','7D8737','A4A743'],6,3)
        for z1 in (z-.97,z-.43):
            tube((xx-s*1.01,y-span*.5,z1),(xx-s*1.01,y+span*.5,z1),.042,iron,'alloy',5)
        for t in range(8):box(xx-s*1.01,y+(t/7-.5)*span,z-.85,.051,.051,.91,iron,'alloy')
    box(x,y,h+.24,length+.64,span+.8,.53,'425D5A',b=.14)
    box(x,y,h+.61,length+.91,span+.94,.24,white,b=.09)
    box(x,y+.87,h+1.58,4.2,4.6,1.8,ash,b=.07)
    cyl(x,y-.91,h+2.34,.73,3.2,aluminum,'alloy')
def railset(x):
    box(x,281,-1.66,4.84,193,.71,'484644')
    for s in S:
        box(x+s*.786,281,-1.104,.143,193,.173,aluminum,'alloy')
        box(x+s*.786,281,-.998,.192,193,.056,white,'alloy')
    for j in range(251):
        box(x,185+j*.754,-1.255,2.68,.211,.162,'755440',b=.029)
def carriage(x,y,front=False,last=False):
    # Rounded 3.35 m section. The nose is lofted through seven different frames.
    shape=[(-1.32,-.27),(1.32,-.27),(1.55,-.14),(1.66,.25),(1.68,1.89),(1.59,2.38),(1.41,2.68),(.95,2.83),(-.95,2.83),(-1.41,2.68),(-1.59,2.38),(-1.68,1.89),(-1.66,.25),(-1.55,-.14)]
    def station(yy,wide=1,rise=1,up=0):
        return [(x+u*wide,yy,v*rise+up) for u,v in shape]
    def skin(a,b):
        # 'shape' winds counterclockwise in X/Z, i.e. toward -Y.
        for k in range(len(shape)):
            l=(k+1)%len(shape)
            color0=white if k not in (0,1,2,12,13) else '187373'
            face([a[k],b[k],b[l],a[l]],color0,'alloy')
    a=station(y);b=station(y+19.2)
    skin(a,b)
    if front:streamline(x,y,-1,station)
    else:face(a,white,'alloy')
    if last:streamline(x,y+19.2,1,station)
    else:face(b[::-1],white,'alloy')
    box(x,y+9.6,-.391,2.57,17.76,.34,iron,'alloy',.19)
    box(x,y+9.6,2.892,1.73,8.88,.24,aluminum,'alloy',.113)
    for j in range(15):box(x,y+7.82+j*.211,3.033,1.26,.107,.044,ash,'alloy')
    if not last:box(x,y+19.43,1.14,2.77,.47,2.62,iron,'alloy',.17)
    for s in S:
        xx=x+s*1.676
        box(xx,y+9.6,1.45,.048,19.19,1.17,'123B46','polar')
        box(xx,y+9.6,.744,.057,19.19,.127,'15787A','alloy')
        box(xx,y+9.6,.61,.045,19.19,.058,'EAB450','alloy')
        for j in range(8):
            yy=y+3.37+j*1.784
            box(xx+s*.041,yy,1.5,.053,1.56,.893,black,'alloy',.019)
            face([(xx+s*.077,yy-.709,1.132),(xx+s*.077,yy+.709,1.132),(xx+s*.077,yy+.709,1.863),(xx+s*.077,yy-.709,1.863)],'FFFFFF','curtain',rectuv(.143,.111,j*.14,.424),True)
        for offset in (1.39,17.83):
            yy=y+offset
            box(xx+s*.06,yy,1.084,.08,1.39,2.19,'287A77','alloy',.026)
            for t in S:
                box(xx+s*.12,yy+t*.328,1.496,.064,.449,.85,'183D4C','polar',.021)
            box(xx+s*.115,yy,1.086,.042,.028,2.13,sand,'alloy')
            box(xx+s*.13,yy,.103,.067,1.43,.098,sand,'alloy')
            cyl(x+s*1.43,yy,-.359,.12,.69,iron)
            for j in S:
                tube((x+s*.72,yy+j*.63,-.63),(x+s*1.21,yy+j*.63,-.63),.352,'373D43','alloy',n=12)
def northbank():
    layer('A · the old city across the bay')
    tide(sea);skyline(87)
    for s in S:
        for j in range(7):
            y=-8+j*16.3
            town(s,y,15.77,rng.randint(2,4))
        if s<0:
            for j in range(3):town(s,202+j*17.8,17.34,rng.randint(1,3))
    layer('B · from the record shop to the noodle counter')
    for s in S:
        box(s*9.22,91.4,-.45,8.04,212.8,.87,'948F78',solid='Arcade')
        box(s*5.26,91.4,-.021,.114,212.8,.047,'A68766','alloy')
        for j in range(10):
            y=6+j*18.72
            lamp_post(s*5.49,y,s)
    workshop(-1,39,1);workshop(1,80,2)
    sign(0,7,5.11,6.4,1.6,0)
    for s in S:
        beam((s*5.51,7,0),(s*5.51,7,5.73),.241,iron,'alloy')
        beam((s*5.51,7,4.41),(s*2.74,7.2,4.92),.179,'C39865','alloy')
    beam((-5.62,7.23,5.57),(5.62,7.23,5.57),.25,iron,'alloy')
    layer('C · ginkgo trees of the restored street')
    for s in S:
        for j in range(13):
            y=R(-6,-3)+j*15.46 + (3.5 if s==-1 else -.41)
            if (s<0 and abs(y-39)<7) or (s>0 and abs(y-80)<7) or 151<y<174:continue
            ginkgo(s*R(6.76,7.55),y,-.012,R(6.42,9.67))
    # Hundreds of individually laid two-lobed fans. Raised just above the glazed pavers.
    for j in range(783):
        x=choice(S)*R(.41,5.17);y=R(-10,212)
        if x*x+(y-round(y/40)*40)**2<1.05:continue
        t=R(0,TW);w=R(.032,.11)
        p=[(x,y,.009)]+[(x+cos(t+k*.29)*w*(.78 if k==3 else 1),y+sin(t+k*.29)*w*(.78 if k==3 else 1),R(.009,.016)) for k in range(7)]
        face(p,choice(['DE9B23','BD7231','E7B43D','DDA82A','EFCC5C']))
    layer('D · Bailing kite garden')
    for s in S:
        box(s*17.11,121,-.53,13.77,48,.94,'8C9348')
        for j in range(5):
            ginkgo(s*R(13,21),103+8.17*j,-.14,R(6.2,9.34),False)
        for j in range(4):
            bench(s*8.89,106+9.65*j,True)
        sign(s*6.75,121.6,2.09,4.25,1.0625,3,-s*.31,True)
        for j in range(4):
            x=s*R(2.4,15);y=R(104,139);z=R(7.36,17.86)
            folded(x,y,z,R(.52,1.23),R(-.86,.86))
            tr=[(s*8+(x-s*8)*(k/10),y+9.1-k*.91,1.+(z-1)*(k/10)**1.87) for k in range(11)]
            stroke(tr,.012,'EFD9A2','satin',4)
    # The small glass sea remembered from the first evening.
    layer('E · mid-autumn strand')
    for s in S:
        for i in range(23):
            x=s*R(13.5,31);y=R(148,188)
            shard(x,y,sea,R(1.2,3.84),R(12,23),s*R(-.14,.39))
        for j in range(16):
            y=144+j*2.85
            cyl(s*12.74,y,.48,.09,1.02,iron,'alloy',8)
        for h in (.47,.99):tube((s*12.74,144,h),(s*12.74,187,h),.064,aluminum,'alloy',8)
        hit(s*12.74,165.5,.53,.17,43.2,1.06,'Promenade')
    sign(6.63,161.28,2.13,4.03,1.01,4,-.26,True)
    for j in range(17):wing(R(-26,23),R(132,218),R(4,21),R(.54,1.2),white)
    layer('F · Northbank platform one')
    railset(7.46)
    # A shelter with triangular laminated timber rafters. The platform's right side opens onto the coach.
    box(-8.69,226.3,-.441,6.98,57.16,.861,'979993',solid='Platform')
    box(-3.81,226.7,6.65,17.96,53.47,.36,'5F787A','alloy')
    for j in range(8):
        y=201+j*7.17
        for s in S:
            x=s*5.7-2.74
            if s<0:
                jamb(x,y,6.7)
                beam((x,y,3.34),(x+4.84,y,6.58),.35,'C0844B')
            else:
                jamb(x+1.26,y,6.7)
                hit(x+1.26,y,3.37,.79,.77,6.74,'Pillar')
                beam((x+1.26,y,4.06),(x-2.47,y,6.55),.31,'C0844B')
        box(-3.8,y,6.34,17.86,.38,.44,'CC995A')
        if j%2==0:bench(-6.06,y+3.44,True)
    for j in range(12):
        x=-11.68+j*1.4
        box(x,226.62,6.442,.15,53.45,.19,'A58554')
    for x in (-6.5,-.68,3.69):box(x,226.73,6.083,.135,52.47,.083,white,'filament')
    for y,j in ((204,5),(219,7),(237,6)):
        sign(-.77,y,4.814,5.413,1.353,j)
        for s in S:tube((-.77+s*2,y+.131,5.06),(-.77+s*2,y+.131,6.65),.042,iron)
    clock(3.27,211.2,4.1,.77,(15,18))
    beam((3.27,211.36,4.14),(3.27,211.36,6.68),.113,iron)
    for j in range(112):
        y=198.28+.492*j
        box(4.841,y,.008,.244,.469,.012,'E3AD3A')
        for k in range(3):box(4.78+.061*k,y,.017,.032,.412,.009,'F4C55E')
    for j in range(12):
        y=181+j*17.09
        box(10.57,y,3.88,.26,.29,10.74,slate,'alloy')
        beam((10.57,y,9),(6.27,y,8.1),.141,slate,'alloy')
        beam((10.57,y,5.84),(7.53,y,8.39),.14,slate,'alloy')
    for z in (7.59,8.06):tube((7.44,181,z),(7.44,369,z),.031,iron,n=4)
    # Separate mesh, so the story controller can send it north without carrying the canopy.
    autumn_details()
    layer('Departure')
    for j in range(4):carriage(7.46,225.9+j*19.66,j==0,j==3)
    northbound_cut()

def streamline(x,y,sign,section):
    """Lofted twin cabs. Reflective glazing is part of the body, not a surface floating above it."""
    frames=[(0,1,1,0),(1.43,.995,.986,0),(2.14,.99,.94,0),(2.79,.967,.845,.005),(3.3,.948,.734,.015),
            (3.94,.91,.582,.016),(4.33,.87,.503,.025),(4.71,.8,.438,.055),(5.23,.68,.39,.072),
            (5.65,.47,.318,.105),(5.89,.31,.275,.154),(6.007,.155,.199,.212)]
    rings=[[V(p) for p in section(y+sign*d,w,h,b)] for d,w,h,b in frames]
    prev=rings[0];snout=sign<0
    for j,row in enumerate(rings[1:]):
        for k in range(len(row)):
            l=(k+1)%len(row)
            points=[row[k],prev[k],prev[l],row[l]]
            if not snout:points.reverse()
            dielectric=(1<=j<=4 and 5<=k<=9) or (j<=2 and k in (4,10))
            c='18484F' if k in (0,1,2,12,13) else 'EAE7D6'
            if dielectric:c=['172F43','1F4355','284C5F','152B40','213A49'][(k-5)%5]
            face(points,c,'polar' if dielectric else 'alloy')
        prev=row
    face(prev if snout else prev[::-1],'154A51','alloy')
    for n in (2,5):
        for k in range(5,10):tube(rings[n][k],rings[n][k+1],.029,iron,'alloy',5)
    for side in S:
        idx=(3,4) if side==1 else (12,11)
        for i in range(10):
            def pt(j,t):
                p=rings[j][idx[0]].lerp(rings[j][idx[1]],t)
                return p+V((side*.029,0,.015))
            for a,b,dye in ((.24,.344,'136C6B'),(.192,.221,'E0A44D')):
                face([pt(i,a),pt(i+1,a),pt(i+1,b),pt(i,b)],dye,'alloy',two=True)
        # Paired swept LED headlights, the cab framing and the wiper pivot.
        for i in range(7,10):
            def lamp(j,k):
                return rings[j][4 if side>0 else 11].lerp(rings[j][5 if side>0 else 10],k)+V((.044*side,sign*.021,.018))
            tube(lamp(i,.28),lamp(i+1,.28),.11,iron,'alloy',8)
            tube(lamp(i,.28)+V((side*.072,sign*.054,.034)),lamp(i+1,.28)+V((side*.072,sign*.054,.034)),.052,white,'frost' if not snout else 'filament',8)
        a=rings[5][7 if side==1 else 8]
        b=rings[4][8 if side==1 else 7]
        beam(a+V((0,.02*sign,.04)),a.lerp(b,.41)+V((0,.03*sign,.066)),.037,black)
        tube((x+side*.46,y+sign*5.69,.36),(x+side*.39,y+sign*5.89,.36),.075,iron,'alloy',7)
    box(x,y+sign*6.023,.397,.37,.039,.21,'224348','alloy',.018)

def cityfront(x,y,s,span):
    """Painted concrete shop fronts and louvered shutters on the ground floors."""
    facade=x-s*.12
    hit(x+3.85*s,y,2.29,8.45,span-.05,4.6,'Facade')
    for h,w,dye in [(.21,.32,'4E5D5C'),(3.56,.45,'B78F66'),(3.76,.27,'567174')]:
        box(facade-s*.12,y,h,.53,span,w,dye,'alloy')
    for j in range(4):
        yy=y+span*((j+.5)/4-.5);w=span*.213
        box(facade,yy,1.85,.197,w,3.04,iron)
        a=facade-s*.113
        if j in (0,3):
            # Residential doors, handles and the transom
            for t in S:
                yf=yy+t*w*.237
                box(a,yf,1.721,.066,w*.449,2.72,'64513D','alloy')
                box(a-.045*s,yf,2.027,.036,w*.382,1.65,'254C56','polar')
                box(a-.075*s,yy+t*.18,1.27,.076,.042,.51,'C99F5C','alloy')
            box(a,yy,3.16,.074,w*.9,.177,'6F9694','polar')
        elif (j+round(y))%3==0:
            box(a,yy,1.84,.089,w*.94,2.86,'6D7F7E','alloy')
            for i in range(16):
                box(a-.047*s,yy,.57+i*.168,.052,w*.93,.035,'A09E8F','alloy')
            box(a-.086*s,yy,1.37,.108,.51,.089,iron,'alloy')
        else:
            face([(a,yy-w*.451,.548),(a,yy+w*.451,.548),(a,yy+w*.451,3.12),(a,yy-w*.451,3.12)],'ADC0C8','curtain',rectuv(.148,.164,.17*j,.44),True)
            for k in (-1,0,1):
                box(a-.062*s,yy+w*.23*k,1.85,.07,.084,2.72,'5E5548','alloy')
            box(a-.20*s,yy,.52,.42,w+.11,.21,'A2845F')
            for t in S:box(a-.062*s,yy,1.86+t*.868,.07,w,.08,'47423A','alloy')
        if j%2==1:
            tube((a-s*.08,yy+w*.536,.21),(a-s*.08,yy+w*.536,3.63),.068,'77776A','alloy')
            box(a-s*.22,yy,3.391,.46,1.3,.138,slate,'alloy',.034)
            box(a-s*.29,yy,3.302,.22,1.18,.051,'E7C586','filament')
    # Main and service addresses. Thin bronze sill, lintel ventilation and cable race.
    for k in range(2):
        tube((facade-.39*s,y-span*.49,3.77+.121*k),(facade-.39*s,y+span*.49,3.77+.121*k),.033,iron,'alloy',5)
    for side in S:
        xx=facade-.33*s;yy=y+side*span*.468
        box(xx,yy,1.76,.15,.253,.51,'A89777','alloy')
        box(xx-s*.097,yy,1.82,.063,.17,.13,slate,'alloy')

def autumn_details():
    layer('G · ginkgo gutters and the train concourse')
    # Small expansion gaps and dark drain sleeves keep the long axial path in scale.
    for side in S:
        for j in range(49):
            y=-7+4.1*j;x=side*4.59
            box(x,y,.005,.12,4.082,.008,'9A8774','alloy')
            box(x-.117*side,y,.005,.029,4.081,.009,'A97747','alloy')
            if j%2:
                box(x-.027*side,y+.65,.01,.346,.91,.012,'49514D','satin',.04)
                for k in range(7):box(x-.028*side,y+.328+.102*k,.016,.26,.048,.006,'8E8872','alloy')
    ring(-6.64,239.2,-.003,.68,.063,brass,'alloy')
    ring(-6.64,239.2,-.002,.789,.017,brass,'filament')
    for t in range(3):box(-5.59-t*.245,239.2,-.003,.095,1.27,.009,'C79B54','alloy')
    # Two departure boards, a ticket machine and an enamel station roundel.
    for y in (207.,235.):
        x=-8.995
        box(x,y,1.03,.88,1.8,2.06,'536469','alloy',.111,'Ticket')
        box(x+.456,y,1.44,.052,1.51,.86,black,'alloy')
        box(x+.487,y,1.47,.021,1.27,.63,'58B5B2','polar')
        for k in range(3):box(x+.506,y-.18,1.61-.128*k,.016,.74,.049,white,'frost')
        box(x+.491,y,.78,.137,.92,.147,black,'alloy')
        box(x+.574,y,.74,.224,.966,.049,'C99746','alloy')
    # A narrow estuary pier and receding bents keep the station anchored after the train leaves.
    for j in range(13):
        yy=189+j*14.2
        box(7.45,yy,-8.19,1.49,1.44,13.67,'647D81','alloy',.18)
        beam((7.46,yy,-6.62),(5.62,yy,-1.67),.504,'6B8589','alloy')
        beam((7.46,yy,-6.62),(9.32,yy,-1.67),.504,'6B8589','alloy')
    for s in S:
        for j in range(9):
            y=256+11.1*j
            x=s*R(24,38)
            box(x,y,-7.84,17.6,10.72,14.6,'607D77')
            ginkgo(x-s*4.24,y,-.688,R(5.93,8.34),False)

def far_windows(x,y,w,d,h,j):
    # Facades of the inhabited shore are painted with reflections of the bay and copper trim.
    # No extra calls to the district's random stream: collision transforms are immutable.
    if h<sea+3:return
    for s in S:
        x0=x+s*(w*.5+.042);y0=y+s*(d*.5+.042)
        for side in [0,1]:
            length=d if not side else w
            def pt(u,v):return (x0,y+u,v) if not side else (x+u,y0,v)
            a=length*.40
            face([pt(-a,sea+.27),pt(a,sea+.27),pt(a,h-.39),pt(-a,h-.39)],
                 ('83999B','A4BAB5','8DABA9','B99679')[j%4],'curtain',rectuv(length/33,(h-sea)/34,j*.137,.19),True)
            for k in range(1,max(1,int((h-sea)/5))):
                v=h-4.65*k
                beam(pt(-a,v),pt(a,v),.14,'9F9882','alloy')
        # The roofs are stepped to keep the skyline from forming a flat wall.
        if s>0 and h>2:
            box(x,y,h+.117,w*.97,d*.97,.20,'DBCEAC','satin',.39)
            if j%4==0:
                cyl(x,y,h+3.18,1.35,3.17,'8E9EA3','alloy',n=10)
                cyl(x,y,h+4.83,1.41,.216,'AA8E5A','alloy',n=10)
def headland(x,y,rx,ry,h,tea=False):
    # A tile of sloping faulted basalt with an irregular, amber-green upper lip.
    n=12
    levels=[]
    a0=R(0,2*pi)
    for j in range(4):
        vs=[]
        for i in range(n):
            a=TW*i/n+a0;scale=[1.,.90,.72,.40][j]
            r=scale+R(-.094,.125)
            z=[sea-.54,sea+h*.38,sea+h*.81,sea+h][j]
            vs.append(V((x+rx*r*cos(a)+j*rx*.073,y+ry*r*sin(a),z+R(-.074,.057)*h)))
        levels.append(vs)
    for j in range(3):
        low=levels[j];high=levels[j+1]
        palette=['485B59','4C5A5D','626E69','626C68','776E65'] if j<2 else ['748051','7F875A','AB8849','7C7240','768855']
        for i in range(n):
            k=(i+1)%n
            face([low[i],low[k],high[k]],choice(palette))
            face([low[i],high[k],high[i]],choice(palette))
    cap=V((x+.14*rx,y,sea+h*1.013))
    for i in range(n):face([levels[3][i],levels[3][(i+1)%n],cap],choice(['858749','C79342','A88042']))
    if tea:
        # Deliberately loose crowns along each ridge, not a repeated skyline silhouette.
        for i in range(17):
            p=levels[3][i%n].lerp(cap,R(.13,.93))
            planet(*p,R(1.28,3.65),R(1.24,3.6),R(1.38,2.54),choice(['838342','879052','B89444','A87531','B56A2E']),6,3)
def northbound_cut():
    # Keep the visible end of the line in the hillside. The train animation never
    # reaches the portal; the tail remains safely behind the platform edge.
    layer('H · between the sea and the hill')
    for i in range(8):
        headland((i-4)*34.9,397.+R(-8,12),R(32,57),R(25,39),R(42,77),True)
    for x,y,rx,ry,h in [(-44,311,25,34,30),(48,304,25,33,38),(-14,365,17,13,24),(30,364,19,15,26),(-35,260,13,28,22),(44,239,17,28,19)]:
        headland(x,y,rx,ry,h,True)
    for s in S:
        for j in range(12):
            x=7.4+s*R(12.1,22.5);y=R(339.6,358.7)
            headland(x,y,R(2.5,5.3),R(2.6,6.8),R(9,23))
    x=7.46;y=362.0
    # Recessed horseshoe portal, layered lining and reflective platform safety lights.
    box(x,y+8.3,-.56,29.1,15.7,26.27,'4D5754','satin',1.28)
    box(x,y+.14,5.38,23.18,1.8,14.9,'798481','satin',.54)
    box(x,y-1.12,2.51,7.59,.2,7.9,'172734')
    for k in range(18):
        def curve(i,r,offset):
            a=i*pi/18
            return (x+r*cos(a),y+offset,6.40+r*sin(a))
        face([curve(k,3.8,-1.17),curve(k+1,3.8,-1.17),(x,y-1.17,6.37)],dark,two=True)
        for r,t,c in [(3.8,-1.21,iron),(4.12,-1.35,'B2B5A2'),(4.51,-1.45,'A08B72')]:
            beam(curve(k,r,t),curve(k+1,r,t),.38,c,'alloy')
    for s in S:
        for i in range(3):
            box(x+s*(3.78+i*.37),y-1.28,2.64,.39,.49,7.72,['364444','B5B5A6','91897B'][i])
        box(x+s*4.02,y-1.61,3.7,.21,.12,2.71,'FFBB51','filament')
        box(x+s*7.3,y-1.09,5.05,2.97,.19,11.1,'60706E')
    box(x,y-1.56,11.75,22.96,.32,.44,'C8B28D')
    box(x,y-1.66,11.29,8.62,.19,.14,white,'filament')
    # Coastal pilots' light opposite the platform. Red bands link it to the old harbour.
    x=27.8;y=270.
    headland(x,y,8,9,14,False)
    cyl(x,y,6.4,1.8,14,'E4DFC9','satin',16,1.14)
    for k in range(2):
        cyl(x,y,4.78+k*5.02,1.658-k*.235,1.85,'9B4533','satin',16,1.564-k*.235)
    cyl(x,y,13.58,1.86,.35,iron,'alloy',16)
    cyl(x,y,14.53,.94,1.58,'F7DDAD','filament',12)
    cyl(x,y,15.46,1.58,.97,'31554F','alloy',16,.42)
    for j in range(8):
        a=j*pi*.25
        cyl(x+cos(a)*.97,y+sin(a)*.97,14.43,.064,1.86,iron,'alloy',6)
    for j in range(16):
        a=TW*j/16;b=TW*(j+1)/16
        p=(x+1.79*cos(a),y+1.79*sin(a),14.49)
        tube(p,(x+1.79*cos(b),y+1.79*sin(b),14.49),.05,iron,'alloy',5)
        tube(p,(p[0],p[1],13.64),.045,iron,'alloy',5)
    tube((x,y,15.28),(x,y,17.87),.052,iron,'alloy',5)
