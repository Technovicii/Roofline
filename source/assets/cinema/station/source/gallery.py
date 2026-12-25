"""Metered arrival spine and rolling post. All detailing hugs the surveyed volumes."""
section("10 • Arrivals / central reading gallery")
# Direct dimensions from the legacy serialised Blender survey. Above the existing
# Y braces the bay remains open to both platforms and the illuminated destinations.
_,x0,x1,y0,y1,lo,top,_=next(row0 for row0 in survey if row0[0]=='CentralHall')
n=round((y1-y0)/6.6)
gap=(y1-y0-1.36)/n
legs=[(y0+y1)*.5+(i-n*.5)*gap for i in range(n+1)]
basis=mix(ZINC,'354f4d')
wood=mix(BELL,'846745')
tile=mix(LIME,'a69479')
trim0=mix(BELL,.771)
def lining(a,b,w,h,t):
    # Thin pieces have a single bottom quad, never a floating card.
    x,y,z=a
    box(a,(w,b,h),t,limit=(0,1,2,3,5))
for j,y in enumerate(legs):
    begin('Infill_Arch_%d'%j,(0,y,3.8))
    for s in S:
        x=s*(x1-.51)
        for z,w,h,t in [(.142,.427,.252,basis),(.307,.422,.083,trim0),(.524,.364,.139,basis),
                        (.646,.337,.07,GOLD),(2.868,.327,.074,trim0),(3.028,.371,.211,basis),(3.161,.457,.084,trim0),(3.267,.492,.125,patina)]:
            box((x,y,z),(w,w,h),t)
        for r in S:
            box((x+r*.143,y,1.741),(.028,.264,2.248),basis)
            box((x,y+r*.151,1.741),(.285,.033,2.248),basis)
            for k in [-.077,0.,.077]:
                box((x+k,y+r*.171,1.741),(.022,.021,2.246),bronze)
        def bracept(angle,dy,radius):
            return (s*(3.615+radius*cos(angle)),y+dy,3.083+radius*sin(angle))
        for k in range(7):
            a,b=pi*k/14,pi*(k+1)/14
            beam(bracept(a,0,.853),bracept(b,0,.853),.236,patina,.145)
            beam(bracept(a,.0,.768),bracept(b,.0,.768),.201,trim0,.037)
            if not k%2:
                beam(bracept(a,0,.881),(s*4.411,y,4.071),.061,bronze)
    beam((-3.645,y,3.939),(3.645,y,3.939),.272,basis,.187)
    beam((-3.645,y,3.84),(3.645,y,3.84),.251,trim0,.048)
    for x in [-3.61,-2.278,0.,2.278,3.61]:
        box((x,y,3.916),(.237,.369,.239),patina)
        box((x,y,3.805),(.286,.407,.046),bronze)
    if j==n:finish();break
    c=y+gap*.5
    for s in S:
        # Small open dais along the existing glass light shelf. Deliberately
        # leave the powered Restored2 fixture at x=3.11 uninterrupted.
        for x in [.89,1.763,3.638,4.071]:
            lining((s*x,c,lo-.153),gap-.154,.066,.107,trim0)
        for x,w in [(.527,.72),(1.367,.752),(2.003,.365),(3.868,.359)]:
            for q in range(3):
                lining((s*x,c+(q-1)*gap/3,lo-.117),gap/3-.054,w,.069,wood if q!=1 else tile)
        for k in [-1,1]:
            lining((s*1.151,c+k*gap/6,lo-.194),.044,2.134,.059,bronze)
        # Double frosted fascia backed by a shadow box.
        lining((s*4.445,c,3.895),gap-1.369,.203,.433,basis)
        for h in (3.686,3.817,4.067):
            box((s*4.444,c,h),(.261,gap-1.318,.044),trim0)
        for k in range(11):
            u=c+(k-5)*(gap-1.526)/11
            box((s*4.444,u,3.948),(.224,(gap-1.61)/11-.036,.191),LIT if k%5 else PANE)
    # Shallow ribbed tympanum above the player's head. Keep the aisle centre
    # high; the existing suspended signs remain the brightest shapes below.
    for shift in (-1,1):
        z=3.997
        x=shift*.864
        ymid=c
        pad=(x,ymid,z)
        post(pad,.283,.146,basis,12)
        ring((x,ymid,3.932),.255,.07,.074,bronze,12)
        lathe(pad,[(-.197,.025),(-.184,.113),(-.143,.185),(-.081,.211)],LIT,12)
    finish()
section('11 • Postal van / sorting hatch and brake gear')
for car in ['CarriageEast','Incoming']:
    _,x0,x1,y0,y1,low,h,_=next(item for item in survey if item[0]==car)
    begin('Infill_'+car,((x0+x1)*.5,(y0+y1)*.5,h*.5))
    w=max(x1-x0,y1-y0)
    d=min(x1-x0,y1-y0)
    for side in S:
        ang=(pi/2 if y1-y0>x1-x0 else 0)+(pi if side<0 else 0)
        local(((x0+x1)*.5,(y0+y1)*.5,low),R(ang))
        v=-.5*d
        # Reuse the pitch of the original vertical ribs.
        pitch0=w/round(w/1.1)
        for i in range(round(w/1.1)+1):
            x=(i-round(w/1.1)/2)*pitch0
            if abs(x)<1.14:continue
            if i==0 or i==round(w/1.1):continue
            for j in range(5):
                z=.784+(j+.5)*(h-1.18)/5
                t=mix(FIRE,.417-.032*((i+j)%4))
                trim(x,z,pitch0-.063,(h-1.18)/5-.014,t,.021,v+.015)
            if abs(x)>w*.39:
                trim(x,h-.743,pitch0-.22,.504,night,.048,v)
                for j in range(5):trim(x,h-.906+j*.078,pitch0-.27,.044,bronze,.073,v)
        trim(0,h*.5+.278,pitch0*2.93,h-.879,patina,.047,v)
        for s in S:
            x=s*.74*pitch0
            trim(x,h*.5+.269,pitch0*1.398,h-.967,basis,.027,v-.048)
            for j in range(4):
                trim(x+(j-1.5)*.305,h*.5-.013,.255,h-1.695,wood,.016,v-.076)
            trim(x,h-.644,pitch0*1.203,.349,night,.036,v-.079)
            for j in range(3):
                trim(x+(j-1)*.393,h-.637,.346,.276,mix(PANE,.89),.048,v-.079)
            trim(s*.177,1.633,.047,.27,trim0,.072,v-.092)
            trim(s*.182,1.395,.184,.112,bronze,.067,v-.092)
            for x in [s*1.426*pitch0,s*(w*.5-.233)]:
                trim(x,h*.5+.31,.082,h-.72,basis,.092,v-.036)
                for z in (.917,h-.654):
                    trim(x,z,.224,.112,trim0,.115,v-.033)
            # Elliptic journal covers aligned to the 4 wheel axles.
            bx=s*w*.315
            trim(bx,.499,2.204,.235,night,.047,v+.093)
            for k in S:
                u=bx+k*.64
                pipe((u,v+.09,.363),(u,v+.021,.363),.169,bronze,10)
                pipe((u,v+.064,.363),(u,v+.013,.363),.114,slate,10)
        trim(0,h-.312,3.936,.083,trim0,.084,v-.048)
        trim(0,.787,3.558,.066,trim0,.092,v-.044)
        tag(2.025*pitch0,1.336,INSPECT,.416,v-.013)
        trim(-2.026*pitch0,1.702,.873,.482,patina,.043,v-.019)
        trim(-2.026*pitch0,1.702,.664,.043,ivory,.034,v-.068)
        for k in (-1,1):
            trim(-2.026*pitch0,1.702+.088*k,.39,.042,ivory,.034,v-.068)
    local();finish()
section("12 • Landing surfaces / pressed alloy and wired glass")
# Landing marks, cabin latches and the camera's original path are retained.
# Real bevels; all trim crowns under 34 millimetres above the collision plane.
def bevel_plate(x,y,z,w,d,crown,r,pat,bead):
    p0=[];p1=[]
    for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]:
        p0.append((x+i*w/2,y+j*d/2,z))
        p1.append((x+i*(w/2-r),y+j*(d/2-r),z+crown))
    for i in range(4):quad(p0[i-1],p0[i],p1[i],p1[i-1],bead)
    quad(*p1,pat)
def tape(x,y,z,w,d,t):box((x,y,z),(w,d,.001),t,limit=(4,))
for nm in ['CentralHall','EastArcade','WestArcade','Viaduct','BlueTruss','EastTruss','StoreBridge','BayTruss']:
    _,x0,x1,y0,y1,low,h,kind=next(item for item in survey if item[0]==nm)
    center=((x0+x1)*.5,(y0+y1)*.5,h)
    begin('Plaza_'+nm,center)
    local(center,R(pi/2) if x1-x0>y1-y0 else I)
    w=min(x1-x0,y1-y0)
    d=max(x1-x0,y1-y0)
    nb=max(2,int(d//2.55)); period=d/nb
    a=kind=='awning'
    active=nm=='CentralHall'
    for s in S:
        for u,t,c in [(.184,basis,.059),(.236,bronze,.036)]:
            tape(s*(w*.5-u),0,.022,c,d-.042,t)
        if a:
            for x,ww,t in [(.159,.043,patina),(.142,.052,slate),(.438,.092,slate),(.426,.044,bronze)]:
                tape(s*x*w,0,.029,ww,d-.082,t)
        for k in range(nb):
            y=(k+.5-nb/2)*period
            if a:
                # Exposed steel spandrels surround a second layer of wired glass.
                bevel_plate(s*w*.29,y,.016,w*.265,period-.226,.012,.032,mix(PANE,.492+(k%3)*.059),patina)
                tape(s*w*.29,y,.031,.046,period-.182,slate)
                for b in S:
                    tape(s*w*.29,y+b*(period-.198)*.5,.032,w*.262,.049,bronze)
                    tape(s*w*(.29+b*.071),y,.03,.017,period-.218,cold)
                x=s*w*.13
                bevel_plate(x,y,.012,w*.044,period-.034,.017,.014,night,patina)
                for b in S:
                    tape(x,y+b*(period*.5-.177),.031,w*.031,.058,bronze)
            else:
                x=s*w*.369
                bevel_plate(x,y,.014,w*.096,period-.051,.012,.024,STEEL,basis)
                for b in S:
                    tape(x,y+b*(period*.5-.128),.028,w*.068,.094,bronze)
            # Protected rubber expansion joints and inset edge clips.
            x=s*(w*.5-.412)
            tape(x,y,.024,.129,period-.039,slate)
            for b in S:
                tape(x,y+b*(period*.5-.186),.027,.088,.114,ZINC)
            if k%3==0:
                tape(x,y,.027,.098,.315,bronze)
    if active:
        for k in range(nb):
            y=(k+.5-nb/2)*period
            tape(0,y+.5*period-.041,.03,1.997,.079,basis)
            for s in S:
                tape(.888*s,y,.029,.097,period-.154,bronze)
                for b in S:
                    tape(.743*s,y+b*(period*.5-.084),.031,.089,.116,slate)
    local();finish()
# Carry the aged pressings up from the luggage ramp and over the postal car.
for nm in ['LuggageRamp','LuggageTall','WestGoods','WestLoading','CarriageEast','Flatbed','Incoming','ParcelEast']:
    _,x0,x1,y0,y1,low,h,kind=next(item for item in survey if item[0]==nm)
    c=((x0+x1)*.5,(y0+y1)*.5,h)
    begin('Plaza_'+nm,c)
    local(c,R(pi/2) if x1-x0>y1-y0 else I)
    w=min(x1-x0,y1-y0)
    d=max(x1-x0,y1-y0)
    if kind=='mail':
        for k in range(8):
            y=(k-3.5)*.108*d
            bevel_plate(0,y,.007,w-.36,d*.108-.092,.018,.024,mix(ZINC,'415964' if k%3 else '465254'),STEEL)
            for s in S:
                tape(s*(w*.5-.399),y,.028,.051,d*.108-.127,bronze)
        for s in S:
            tape(s*(w*.5-.159),0,.022,.112,d-.097,slate)
    else:
        for s in S:
            for offset in (-.227,.227):
                x=s*(w*.5-.164)
                y=offset*d
                bevel_plate(x,y,.008,.161,.458,.021,.016,bronze,slate)
                for q in S:
                    tape(x,y+q*.126,.032,.057,.069,ZINC)
            # Rounded corner guards, inset screws; do not face over the lip.
            for q in S:
                x=s*(w*.5-.201);y=q*(d*.5-.201)
                bevel_plate(x,y,.006,.231,.231,.023,.016,STEEL,patina)
                tape(x,y,.032,.082,.072,bronze)
    local();finish()
