"""The dam promenade: tension arcs, suspended glass bridges, pearl towers and civic advertisements."""
def tower(x,y,rx,ry,high,variant=0):
    # Each tower is swept around a superellipse. Curved white ribs taper toward the crown.
    base=sea-.32
    n=20 if variant==0 else 16
    phase=R(-.16,.16)
    skew=choice(S)*rx*.19
    chamfer=.78 if variant==0 else .57
    def p(i,t,o=0):
        a=i*TW/n+phase
        f=lambda c:math.copysign(abs(c)**chamfer,c)
        q=1-.087*t+.04*sin(t*pi)
        return V((x+skew*t+f(cos(a))*(rx*q+o),y+f(sin(a))*(ry*q+o),base+(high-base)*t))
    # Window UVs are measured in metres, independent of tower size.
    for i in range(n):
        a,b,c,d=p(i,0),p(i+1,0),p(i+1,1),p(i,1)
        st=(b-a).length/21;sv=(high-base)/32
        face([a,b,c,d],'FFFFFF','curtain',rectuv(st,sv,i*.262,.35))
    face([p(i,1) for i in range(n)],white)
    for j in range(7 if high>20 else 4):
        h=high-j*(13 if high>20 else 16)
        if h<base+1:break
        t=(h-base)/(high-base)
        for i in range(n):
            a,b=p(i,t,.18),p(i+1,t,.18)
            face([a-V((0,0,.78)),b-V((0,0,.78)),b,a],white if j%2==0 else 'A7BFCF','alloy')
            if j==0:beam(a,b,.36,white,'alloy')
    for i in range(0,n,2 if variant else 4):
        a=p(i,.03,.28);b=p(i,1,.39)
        b.z+=R(1.3,4.6)
        beam(a,b,.54 if variant else .76,white,'satin')
        if i%4==0:
            a=p(i,.58,.86);b=p(i,1,.83)
            tube(a,b,.049,'BDE3E7','frost',5)
    if variant==0:
        for i in range(0,n,5):
            t=.44
            while t<.985:
                beam(p(i,t,.88),p((i+1)%n,min(1,t+.08),.86),.29,white)
                beam(p((i+1)%n,min(1,t+.08),.86),p(i,min(1,t+.16),.86),.29,white)
                t+=.16
    cyl(x+skew,y,high+1.2,rx*.43,2.4,aluminum,'alloy',n=16)
    cyl(x+skew,y,high+2.45,rx*.46,.18,white,n=16)
    if high>4:
        cyl(x+skew,y,high+7,.27,11,iron,'alloy');cyl(x+skew,y,high+12.5,.24,.26,brass,'filament')
def skyway(y,z,end,w=29):
    # Diagonal passenger galleries, with recessed window mullions, not gameplay track.
    A=V((-w,y,z));B=V((w,end,z+1.7))
    h=V((0,0,1))
    side=(B-A).cross(h).normalized()
    for t in (0,4.16):
        a=A+t*h;b=B+t*h
        prism([a-side*2.32,a+side*2.32,b+side*2.32,b-side*2.32],
              [a-side*2.32+h*.43,a+side*2.32+h*.43,b+side*2.32+h*.43,b-side*2.32+h*.43],white)
        for s in S:
            beam(a+side*2.26*s+h*.32,b+side*2.26*s+h*.32,.17,white,'frost' if t==0 else 'satin')
    for s in S:
        a=A+side*s*2.13;b=B+side*s*2.13
        tips=[a,b,b+h*4.3,a+h*4.3]
        face(tips,'FFFFFF','curtain',rectuv(3,.144,.2,.33),True)
        for j in range(1,18):
            pos=(A+side*s*2.33).lerp(B+side*s*2.33,j/18)
            beam(pos,pos+h*4.26,.15,white)
            if j%2:beam(pos,pos+h*4.28+(B-A)/18,.26,aluminum,'alloy')
def airgate(y,s=1):
    # Paired, canted steel feathers carry a suspended wind tunnel.
    def arc(a,r=7.9,f=0):
        return V((cos(a)*r,y+sin(a)*2.8*s+f,-.76+sin(a)*r))
    for j in range(22):
        a=j*pi/22;b=(j+1)*pi/22
        for f in (-1.38,1.38):
            beam(arc(a,7.12,f),arc(b,7.12,f),.36,white,'alloy')
            beam(arc(a,6.89,f),arc(b,6.89,f),.052,'C7E7F7','frost')
        if j%2==0:
            beam(arc(a,7.12,-1.38),arc(b,7.12,1.38),.24,'AFE1E8','alloy')
            face([arc(a,7.23,-1.38),arc(b,7.23,-1.38),arc(b,7.23,1.38),arc(a,7.23,1.38)],'7398AB','polar',two=True)
    for q in S:
        a=(q*7.08,y,-1.21);b=(q*4.91,y,-3.8)
        tube(a,b,.48,white,'alloy')
        box(q*6.73,y,-.98,3.72,3.36,.47,iron,'alloy',.12)
def updraft(x,y,z):
    cyl(x,y,z,2.18,.35,white,'alloy',28)
    cyl(x,y,z+.214,1.98,.15,iron,'alloy',28)
    ring(x,y,z+.31,1.78,.056,white,'frost')
    for j in range(8):
        a=TW*j/8
        face([(x+r*cos(a+d),y+r*sin(a+d),z+.31+h) for r,d,h in [(.23,0,.08),(1.68,.37,0),(1.43,.67,.07),(.25,.61,.19)]],aluminum,'alloy',two=True)
    cyl(x,y,z+.42,.39,.29,'49748B','alloy',16,.25)
def silverline():
    layer('A · offshore wind and the breakwater')
    tide(sea);skyline(108)
    # A string of offshore wind turbines dips towards the horizon at the finish.
    for j in range(13):
        x=(j-6)*37;y=R(320,410);z=R(-19.,-6.8)
        tube((x,y,sea),(x,y,z),2.01,'BFD3E2','alloy',10,.78)
        tube((x,y-2.7,z),(x,y+3.9,z),1.55,white,'alloy',9,1.)
        rot=R(0,pi)
        for k in range(3):
            a=rot+k*TW/3
            p=V((x,y-2.9,z));v=V((cos(a),0,sin(a)));u=V((-sin(a),0,cos(a)))
            face([p-u,p+v*6-u*1.6,p+v*26+u*.68,p+v*8+u*.44],white,two=True)
    for j in range(20):
        wing(R(-31,40),R(150,292),R(-6,14),R(.55,1.15),white)
    layer('B · the pearl banks')
    for j,(yy,h,ry) in enumerate([(-4,10,17),(31,52,16),(74,8,21),(121,78,16),(160,28,21),(202,34,14)]):
        for s in S:
            y=yy+(7 if s==1 else -6)+R(-2,2)
            r=R(11,16)
            x=s*(r+(R(7.9,11) if j%2==0 else R(11,18)))
            top=h if s==(-1)**j else h*R(.41,.83)-R(5,32)
            if j==4 and s>0:x=max(x,r+16.2)
            tower(x,y,r,ry,top,(j+s)%3==0)
    for j in range(7):
        s=choice(S)
        tower(s*R(52,71),j*39,17,R(13,17),R(12,46),1)
    layer('C · hurricane sky galleries')
    for a,z,b in [(31,15,48),(72,-10,84),(105,11,115),(121,24,118),(152,-16,163),(203,15,190)]:
        skyway(a,z,b)
    # Paired bowstrings and deck suspension stays.
    for j in range(13):
        y=-7+j*21
        for s in S:
            beam((s*4.75,y,-.85),(s*11.2,y,-8.1),.72,ice)
            box(s*5.06,y,-.65,.41,2.28,.94,white,'alloy',.09)
            box(s*4.8,y,-1.32,.46,19.3,.21,iron,'alloy')
            if j%3!=1:
                a=(s*6.8,y,8.34)
                tube((s*5.62,y,-1.5),a,.3,white,'alloy',8,.19)
                tube(a,(s*6.88,y,8.82),.093,white,'filament')
                for k in S:
                    for offset in (5,8.2):tube(a,(s*5.28,y+offset*k,-.42),.038,aluminum,'alloy',5)
            box(s*7.92,y,-1.49,5.9,3.71,.54,ash,'alloy',.19)
            if (j+s)%3==0:updraft(s*7.75,y,-1.12)
    for j,y in enumerate([11,87,92,128,152,192,231]):airgate(y,1 if j%2 else -1)
    layer('D · civic forums and the race')
    for j,y in enumerate([7,40,80,120,159,200,240]):
        s=(-1)**j
        for direction in S:
            xx=direction*5.67
            box(xx,y-.28,-.81,1.22,6,.36,slate,'alloy')
            box(xx,y,.8,.22,.43,3.58,white,'alloy')
            box(xx,y-.23,1.02,.083,.06,2.5,pal[2],'filament')
        x=s*5.89
        box(x,y,1.95,.37,.46,5.46,iron,'alloy',.048)
        sign(s*5.21,y-1.01,3.36,3.47,.8675,j,-s*.21)
        beam((x,y,3.34),(s*5.24,y-.88,3.34),.166,iron,'alloy')
        if j in (1,3,5):
            sign(-s*11.2,y+1.5,4.96,9,2.25,7,s*.73,True)
            # Northbank's civic hologram: model of the new skyline on a floating plinth.
            x=-s*8.6
            cyl(x,y,-.17,2.77,.48,ice,'alloy',28)
            ring(x,y,.09,2.35,.08,white,'frost')
            for ix in range(-2,3):
                for iy in range(-2,3):
                    if abs(ix)+abs(iy)>3:continue
                    h=R(.26,2.1)
                    box(x+ix*.57,y+iy*.62,h*.5+.085,.41,.44,h,choice([slate,ice,blue]),'polar',.044)
                    box(x+ix*.57,y+iy*.62,h+.097,.43,.46,.025,white,'frost')
    # The finish resolves to open sea. The rail is both modeled and solid.
    for j in range(-5,6):
        cyl(j,251,.52,.048,1.04,iron,'alloy',8)
    for z in [.3,.64,1.04]:tube((-5.18,251,z),(5.18,251,z),.036 if z<1 else .082,white,'alloy',8)
    hit(0,251,.52,10.4,.17,1.04,'Rail')
    silver_panels()
    wind_organ()

def silver_panels():
    # Reflective lane studs, split chequer, embedded rails and ceramic movement joints.
    layer('E · launch index and split rails')
    for s in S:
        for i in range(64):
            y=-7.5+i*4
            if any(abs(y-k)<3.6 for k in (20,99,181,220)):continue
            x=3.87*s
            box(x,y,.006,.089,3.94,.008,'6E8898','alloy')
            box(x+.154*s,y,.006,.032,3.94,.008,'C58046','alloy')
            box(x-.23*s,y+1.36,.007,.34,.12,.009,'476A80','alloy')
            if i%2==0:
                box(x+.537*s,y-.67,.006,.48,.92,.008,'7393A3','alloy',.034)
                for k in range(6):box(x+.537*s,y-.98+k*.118,.012,.369,.052,.005,'263C4C','alloy')
        for i in range(6):
            y=(i+1)*40-7.24
            x=2.94*s
            for k in range(3):
                t=y+k*.53
                face([(x-.33,t-.15,.009),(x,t+.04,.009),(x,t+.19,.009),(x-.33,t,.009)],'508798','alloy')
                face([(x,t+.04,.009),(x+.33,t-.15,.009),(x+.33,t,.009),(x,t+.19,.009)],'508798','alloy')
        for i in range(5):
            y=34+40*i
            # Floor service boxes on the side, clear of the playable collision volume.
            xx=s*6.28
            box(xx,y,-.99,2.47,5.04,1.1,ash,'alloy',.18)
            box(xx,y,-.41,1.86,4.8,.097,white,'alloy',.13)
            for j in range(9):
                box(xx,y-1.87+j*.47,-.31,1.41,.117,.093,slate,'alloy')
            beam((xx,y-2.,-.28),(xx-s*.83,y-1.31,-2.73),.277,aluminum,'alloy')
    for y in (82.8,236.3):
        for k in range(24):
            for j in range(2):
                box((k-11.5)*.293,y+.293*j,.007,.291,.291,.008,'37546C' if (j+k)%2==0 else 'B1CBD3','satin')
    for j,y in enumerate([20.,99.,181.,220.]):
        s=(-1)**j
        for r in S:
            for k in range(12):
                xx=(k-5.5)*.716
                if xx*s>3.1:continue
                box(xx,y+r*1.89,.011,.51,.172,.009,'D68143','alloy')
        for k in range(8):
            yy=y-2.+k*.58
            box(s*3.5,yy,.011,.18,.39,.008,'3B97A0','alloy')
    # Glass walls double as tactile wall-run surfaces along a short right-hand and left-hand bank.
    for s,y in [(1,100),(-1,181)]:
        # Both face the bypass, leaving its 1.96 m ledge clear and walkable.
        x=-s*5.46
        box(x,y,1.46,.51,13.29,4.09,'526D7B','alloy',.066,'Windwall')
        xx=x+s*.266
        face([(xx,y-6.58,.19),(xx,y+6.58,.19),(xx,y+6.58,3.2),(xx,y-6.58,3.2)],'FFFFFF','curtain',rectuv(.744,.204,.02,.33),True)
        for k in range(7):
            box(xx,y-6.58+k*2.19,1.72,.033,.071,3.23,aluminum,'alloy')
        for z,c in ((.22,'alloy'),(1.357,'frost'),(3.32,'alloy')):
            box(xx+s*.031,y,z,.034,13.11,.069,white,c)
        for q in S:
            box(x,y+6.68*q,1.64,.38,.08,3.42,'DD864B','alloy')
    # Four clusters of very distant shoreline reflective strips. Piers alone break the sunset.
    for i in range(176):
        y=R(271,504);x=R(-88,100)+.18*(y-242)
        box(x,y,sea+.19,R(.71,13.1),R(.16,.581),.024,choice(['E4A567','FFA075','90B4C3']),'filament' if i%5==1 else 'alloy')

def wind_organ():
    # Not on the race line. The cassette inspection deck leads to the bridge's tuned pipe organ.
    layer('F · Aeolian resonator / tape 02')
    slab(9.10,167.4,174.65,7.80,'Tape')
    for y in [167.49,174.55]:
        for j in range(5):
            x=5.5+1.8*j
            tube((x,y,-.15),(x,y,1.01),.057,iron,'alloy',6)
        for z in [.41,1.03]:tube((5.48,y,z),(12.84,y,z),.054,white,'alloy',8)
        hit(9.1,y,.51,7.4,.12,1.02,'Rail')
        beam((5.07,y,-4.23),(12.93,y,-.62),.48,slate,'alloy')
        beam((5.07,y,-4.23),(5.07,y,-.49),.48,slate,'alloy')
    box(12.19,171,.52,1.27,6.66,1.04,iron,'alloy',.18,'Organ')
    for j in range(11):
        yy=168.24+j*.547
        top=2.3+2.47*(.5+.5*cos(j*.71))
        cyl(12.18,yy,top*.5+.51,.19,top,choice(['C48950','C7AC84','B3C2BB']),'alloy',10)
        for z in [1.24,top+.44]:cyl(12.18,yy,z,.217,.11,white,'alloy',12)
        cyl(12.18,yy,top+.511,.158,.015,iron,'alloy',10)
        tube((11.97,yy,1.61),(12.17,yy,1.61),.108,iron,'alloy',9)
    box(11.51,171,.81,.042,5.98,.042,white,'frost')
    for j in range(3):
        x=6.17+j*.68
        box(x,171,.012,.15,1.55,.012,'528080','alloy')
        box(x,171,.021,.033,1.14,.004,'6CB9B6','frost')
    ring(9.35,171,.013,.72,.063,'B38F5C','alloy')
    ring(9.35,171,.013,.86,.017,'5CCCCC','frost')
