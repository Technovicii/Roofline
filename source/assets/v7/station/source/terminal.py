"""The old passenger terminal. Surveyed canopy frames, paired portals and ticket windows.
Nothing above the old roof lips or in the running centreline is a new platform.
"""
section('02  /  Wind rose and passenger concourse')
TO=Matrix.Rotation(pi/2,3,'X')
TOWARD=Matrix.Rotation(pi/2,3,'Y')
begin('Joinery_SouthMarquee',(0,-12.7,5.3))
# Three-level weather course at the bottom lip. Solid bronze ends interrupt the entablature.
for z,w,d,h,t in [(5.278,11.19,.21,.105,STEEL),(5.376,11.11,.19,.057,BELL),(7.69,11.31,.24,.083,ANTIQUE),(7.798,11.08,.21,.124,STEEL),(7.857,11.18,.25,.028,BELL)]:
    box((0,-14.81,z),(w,d,h),t)
for s in S:
    # Fluted pilaster, corner conduit and authentic gusset behind each end.
    x=5.99*s
    for z,width,depth,h,t in [(.146,1.315,1.314,.254,STEEL),(.323,1.27,1.27,.073,ZINC),(1.51,1.254,1.239,.082,BELL),(4.726,1.239,1.235,.13,STEEL),(5.086,1.306,1.314,.121,ANTIQUE),(7.836,1.361,1.348,.166,STEEL),(8.151,1.318,1.328,.074,BELL)]:
        box((x,-11.29,z),(width,depth,h),t)
    # Underside hangers take loads back to the rear piers. Keep entrance clear.
    beam((x,-11.762,3.42),(5.218*s,-14.623,5.249),.18,STEEL,.193)
    beam((x,-11.762,3.886),(5.293*s,-14.644,5.294),.077,GOLD)
    box((s*5.271,-12.999,5.224),(.293,3.711,.154),DRAB)
    box((s*5.271,-12.999,5.14),(.088,3.724,.051),ANTIQUE)
    for a in S:
        trim(x+a*.477,3.114,.099,3.092,GOLD,.078,-11.831)
        pipe((x+a*.457,-11.58,5.028),(x+a*.352,-11.58,7.82),.057,STEEL)
    trim(x,3.14,.348,2.89,STEEL,.044,-11.86)
    trim(x,3.126,.11,2.511,BELL,.066,-11.873)
    tag(x+.368*s,1.987,INSPECT,.247,-11.949)
    for j in range(3):
        # Deco stepped 'wings' with alternating cast and rolled faces.
        u=s*(5.341-j*.305)
        h=1.84-.283*j
        trim(u,6.558,.244,h,IRON,.161,-14.741)
        trim(u,6.558,.101,h-.117,BELL,.088,-14.87)
        trim(u,6.558,.047,h-.246,ZINC,.054,-14.936)
        trim(u,6.558+h*.5,.254,.081,ANTIQUE,.085,-14.856)
    for z in [5.844,7.244]:
        trim(s*3.864,z,.73,.038,ZINC,.022,-14.83)
    # Louvered side panels fill the dark ends of the sign without touching its text.
    local((s*5.435,-12.79,0),R(s*pi/2))
    trim(0,6.528,3.39,1.866,IRON,.127)
    for j in range(3):
        u=(j-1)*1.087
        row(-.139,u-.44,u+.44,5.81,7.237,VENT)
    local()
for i in range(-4,5):
    x=i*1.014
    box((x,-12.817,5.242),(.09,3.901,.145),STEEL)
    if i in [-3,0,3]:
        box((x,-12.796,5.122),(.396,2.716,.11),STEEL)
        box((x,-12.796,5.055),(.24,2.469,.057),LIT,limit=(5,))
finish()
begin('Rivet_SouthMarquee',(0,-12.7,4.5))
for s in S:
    for a in S:
        x=s*5.378+a*.079
        for z in (5.588,7.44):
            pipe((x,-14.907,z),(x,-14.983,z),.04,ZINC,8)
    for j in range(2):
        x=s*(2.169+j*1.407)
        # Stamped machine casings, coin/latch apertures and corner strips. No change to blockers.
        for side in S:
            box((x+side*.161,-14.61,.459),(.043,1.462,.794),IRON)
            box((x+side*.198,-14.6,.879),(.027,1.492,.032),BELL)
        row(-15.327,x-.125,x+.125,.133,.716,VENT)
        trim(x,.785,.196,.054,BLACK,.029,-15.324)
        for y in (-15.03,-14.029):
            box((x,y,1.006),(.31,.188,.035),COAL)
            box((x,y,1.036),(.24,.048,.027),BELL)
        for a in S:
            trim(x+a*.127,.44,.028,.61,GOLD,.026,-15.327)
    for j in range(8):
        x=s*(.361+j*.638)
        pipe((x,-14.92,5.286),(x,-14.94,5.286),.026,GOLD,6)
finish()
begin('Joint_PlazaGrilles',(0,-27,.0))
for s in S:
    # Inset cast gullies across the original plaza paving. Keep wind-rose geometry exposed.
    for x,y,l in [(10.872*s,-33.,21.),(5.97*s,-16.24,6.17),(4.697*s,9.1,34.)]:
        box((x,y,.029),(.419,l,.018),COAL,limit=(4,))
        for d in S:
            box((x+d*.199,y,.039),(.037,l,.026),STEEL,limit=(4,))
        for j in range(round(l/1.29)):
            den=round(l/1.29)
            box((x,y+l*((j+.5)/den-.5),.042),(.342,l/den-.036,.014),VENT,limit=(4,))
    for x in [s*1.96,s*3.279]:
        box((x,-15.775,.021),(.747,.638,.014),COAL,limit=(4,))
        box((x,-15.775,.031),(.667,.537,.014),TREAD,limit=(4,))
finish()
for tag_,x0,x1,y0,y1,low,top,kind in survey:
    w=x1-x0;d=y1-y0;x=(x0+x1)*.5;y=(y0+y1)*.5
    if kind not in ('awning','arcade','overpass','link'):continue
    run,span=max(w,d),min(w,d)
    long=d>w
    q=R(pi/2) if long else I
    begin('Joint_'+tag_,(x,y,low))
    local((x,y,0),q)
    for s in S:
        # Channel girders over existing deck footprint; open fascia and sub-beam on the original sofft.
        v=s*(span*.5-.046)
        box((0,v,low+.039),(run-.047,.183,.098),IRON)
        box((0,v,low+.114),(run-.089,.231,.054),BELL)
        sections=max(2,round(run/1.96))
        for i in range(sections):
            u=run*((i+.5)/sections-.5)
            box((u,v+s*.012,low+.219),(.124,.064,.286),ZINC)
        if kind=='overpass' and s==-1: continue
        if kind!='link' and run>14.:
            truss((-run/2+.15,v-s*.291,low-.456),(run/2-.15,v-s*.291,low-.456),(0,0,.4),sections*2,.084,STEEL,GOLD)
    if kind=='awning':
        n=max(1,round(run/6.6))
        for i in range(n+1):
            u=(run-1.36)*(i/n-.5)
            for s in S:
                v=s*(span*.5-.51)
                base_z=low-.796
                box((u,v,base_z),(.334,.314,.112),GOLD)
                for side in S:
                    box((u+side*.113,v,1.902),(.046,.272,2.782),STEEL)
                    brace((u,v,low-.179),(u+side*.801,v,low-.179),(u,v,low-.907),.115,IRON)
                for across in S:
                    box((u,v+across*.123,1.845),(.17,.031,2.626),GOLD)
            if i==n:continue
            # Honed metal tiles on existing pedestrian roof between the glazed strips.
            count=round((run-1.36)/n/1.43)
            for j in range(count):
                u0=u+(j+.5)*(run-1.36)/n/count
                box((u0,0,top+.021),((run-1.36)/n/count-.033,span*.208,.011),mix(TREAD,.66),limit=(4,))
        for k in (-1,0,1):
            v=k*span*.229
            box((0,v,low-.152),(run-.22,.246,.094),STEEL)
            for j in range(max(1,n)):
                u=(run-1.36)*((j+.5)/n-.5)
                box((u,v,low-.205),(2.51,.168,.033),ICE if k else LIT,limit=(5,))
    local()
    finish()
section('03  /  Passenger services and weathering')
for name,x0,x1,y0,y1,low,h,kind in survey:
    if kind not in ['ticket','storage','turquoise','jade','post','brass','rose','herb','scarlet','clinic']:continue
    x=(x0+x1)*.5;y=(y0+y1)*.5;w=x1-x0;d=y1-y0
    begin('Joint_Store_'+name,(x,y,0))
    for side in range(4):
        span,depth=(w,d) if side%2==0 else (d,w)
        q=R(side*pi/2);local(V((x,y,0))+q@V((0,-depth*.5,0)),q)
        n=max(2,round(span/3.8));pitch=span/n
        trim(0,h-.144,span+.051,.107,STEEL,.089)
        trim(0,.489,span,.047,ANTIQUE,.08)
        drain(-span*.5+.184,h-.095,-.166,.51)
        for j in range(n):
            cx=(j+.5-n*.5)*pitch
            if j:
                trim(cx-pitch*.5+.133,h*.5,.087,h-.94,STEEL,.047,-.105)
            if kind=='clinic' and abs(cx-4.49)<1.64:continue
            if h>4.74:
                row(-.087,cx-.176*pitch,cx+.176*pitch,h-1.265,h-.744,VENT)
            # Physical secondary sill, box-section reveal and weathered mullions.
            # Keep the reactive crosses, local labels, and old copper grilles in the clear.
            isdoor=j==(n-1)//2 and side%2==0
            if not isdoor:
                low_edge=1.517 if kind in ['storage','scarlet','turquoise'] else .964
                high_edge=min(h-.95,2.92)-.066
                # The boxes already have their own old bay frames. This insertion is
                # behind the replacement iron faces but just ahead of the old glass.
                half=(pitch-.94)*.5
                a=cx-half+.076;b=cx+half-.076
                tint=(j+side+len(name))%7
                panel=[mix(PANE,.71),LIT,mix(PANE,.31),ICE,mix(PANE,.52),LIT,mix(PANE,.37)][tint]
                row(-.115,a,b,low_edge,high_edge,panel)
                for u in [a,cx,b]:
                    box((u,-.141,(low_edge+high_edge)*.5),(.076,.077,high_edge-low_edge+.031),STEEL,limit=(0,1,3))
                for z in (high_edge-.422,high_edge):
                    box((cx,-.139,z),(b-a,.071,.068),IRON,limit=(0,4,5))
                trim(cx,.761,half*2+.192,.098,STEEL,.176)
                if kind in ('ticket','post','clinic','jade'):
                    for u in [(a+cx)*.5,(b+cx)*.5]:
                        row(-.146,u-.018,u+.018,low_edge,high_edge-.422,BELL)
            if isdoor:
                tag(cx-.5*pitch+.348,1.442,INSPECT,.317,-.057)
                # Bronze escutcheons and steel toe plates at the two ticket blocks.
                # Existing lettering and both physical handles remain uncovered.
                if kind in ('ticket','post','jade','storage','clinic'):
                    top=min(h-.95,2.92)
                    half=(pitch-1.36)*.47
                    for sign in S:
                        x0=cx+sign*(pitch-1.23)*.243
                        row(-.131,x0-half*.484,x0+half*.484,top*.251,top*.821,mix(PANE,.44))
                        box((x0,-.122,.334),(half,.049,.286),STEEL,limit=(0,1,3,4,5))
                        row(-.149,x0-half*.433,x0+half*.433,.329,.373,ANTIQUE)
                        for u in [x0+sign*half*.473,x0-sign*half*.472]:
                            box((u,-.133,top*.546),(.039,.039,top*.61),ZINC,limit=(0,1,3))
                        box((x0,-.147,top*.752),(half*.954,.039,.048),GOLD,limit=(0,4,5))
                        trim(cx+sign*.114,1.07,.114,.535,ANTIQUE,.014,-.132)
                trim(cx,.066,pitch-.714,.069,TREAD,.206,-.011)
            elif (j+side)%3==0 and span>9.:
                for u in (-1,1):
                    trim(cx+u*(pitch*.5-.587),1.776,.052,1.773,ANTIQUE,.083,-.084)
        # Strainer recessed in the existing 30 cm border around the roof, clear of indicators.
        box((span*.5-.724,.711,h+.012),(.47,.39,.013),TREAD,limit=(4,))
    local()
    finish()

section('03b  /  Tea gallery and funicular fittings')
# Ginkgo workshops. The recessed side of each tea tower looks onto an existing arcade.
# No shop is a false pass-through; every bay begins above a solid water table.
WOOD=mix(BELL,'bc8b78'); JADE=mix(LIME,'7ba89a'); VERD=mix(LIME,'597874')
for idx,s in enumerate(S):
    x=-111.+s*19.6
    begin('Porch_Ginkgo_%d'%idx,(x,-101.5,2.79))
    for outward in S:
        q=R(outward*pi/2)
        local((x+outward*3.,-101.5,0.),q)
        for z,h,m in [(.245,.349,STEEL),(.796,.153,BELL),(3.749,.21,VERD),(4.988,.26,JADE),(5.274,.076,ANTIQUE)]:
            trim(0,z,29.97,h,m,.164)
        for k in range(-4,5):
            u=k*3.27
            if k==0:
                # Ginkgo fan medallion cut into the central blind panel, not an entry door.
                trim(0,2.866,3.128,3.74,VERD,.107)
                trim(0,2.837,2.794,3.337,JADE,.128)
                for r,d,t in [(1.269,.108,BELL),(1.104,.031,WHITE)]:
                    ring((0,-.153,2.856),r,d,.069,t,24,TO)
                origin=V((0,-.198,2.187))
                for j in range(15):
                    a=(j-7)*.166
                    ray=V((sin(a),0,cos(a)))
                    target=origin+ray*(1.441-.309*abs(j-7)/7)
                    beam(origin+ray*.31,target,.059,ANTIQUE if j%2 else GOLD,.117,hint=Y)
                trim(0,2.286,.079,.612,BELL,.117,-.115)
                continue
            # Backlit tea screens live behind real projecting jambs.
            glass=LIT if (k+idx)%3 else mix(PANE,.43)
            row(-.032,u-1.457,u+1.457,1.014,3.593,glass)
            for z in (1.04,1.533,3.075,3.592):
                trim(u,z,3.029,.103,WOOD,.136)
            for j in range(-3,4):
                trim(u+j*.462,2.332,.101 if j%3==0 else .062,2.526,VERD if j%3==0 else WOOD,.122)
            row(-.039,u-1.401,u+1.401,3.939,4.766,VENT)
            for j in range(-2,3):
                trim(u+.61*j,4.339,.091,.862,JADE,.098)
        for j in range(-4,6):
            u=(j-.5)*3.27
            trim(u,2.707,.25,4.432,VERD,.169)
            trim(u,2.728,.077,4.344,ANTIQUE,.197)
            for z in (.962,3.749,4.78):
                trim(u,z,.451,.172,ZINC,.181)
        for j in (-4,-2,2,4):
            # Hinged metal eaves and flush soffit lamps; maximum proud depth 0.34 m, well overhead.
            u=j*3.27
            trim(u,4.913,3.11,.086,STEEL,.297)
            box((u,-.258,4.859),(2.481,.138,.051),LIT,limit=(5,))
    local()
    finish()
begin('Joint_TeaPortico',(-70.,-101.5,3.))
for y in (-94.,-109.):
    for side in S:
        x=-74.689;v=y+side*2.884
        for z in (1.018,3.561,5.492,5.859):
            box((x,v,z),(.644,.644,.199),BRICK if z==3.561 else JADE)
            box((x,v,z+.128),(.677,.669,.075),GOLD)
        for k in S:
            box((x+.269,v+k*.163,3.13),(.074,.06,4.991),BELL)
            beam((x,v,4.14),(x,v+k*1.345,6.089),.143,GOLD)
        box((x+.303,v,2.217),(.057,.342,1.503),VERD)
    truss((-74.682,y-2.884,5.348),(-74.682,y+2.884,5.348),(0,0,.584),8,.118,VERD,GOLD)
for y in (-94.,-101.5,-109.):
    for x in (-73.027,-69.829,-66.631):
        post((x,y,5.666),.219,.184,ANTIQUE,12)
        ring((x,y,5.346),.446,.072,.079,JADE,12)
        for n in range(4):
            a=pi*.5*n+.785
            box((x+.371*cos(a),y+.371*sin(a),5.033),(.039,.039,.578),GOLD)
finish()
# Lift chains, tension bearings and buffers sit on the outside of the two original
# safety envelopes. All stock, moving decks, LIVE strips and lettering are left free.
begin('Joint_SouthFunicular',(0.,-22.52,3.62))
for center in (-7.82,7.82):
    freight=center<0.
    hw=1.271 if freight else 1.924
    hd=1.19 if freight else 1.887
    top=7.39 if freight else 5.94
    for j in S:
        for sign in S:
            x=center+j*hw;y=-22.52+sign*hd
            for z in ([.662,2.611,4.679,5.509,7.204] if freight else [.551,3.641,5.709]):
                box((x,y,z),(.286 if freight else .39,.286 if freight else .39,.197),STEEL)
                box((x,y,z-.133),(.231 if freight else .367,.231 if freight else .367,.053),GOLD)
            for u in S:
                # Flange visible in 3/4 view; behind the existing green status cuffs.
                x1=x+.089*u
                if freight:
                    box((x1,y+sign*.123,3.64),(.045,.059,6.823),ZINC)
                else:
                    for z,h in [(1.952,3.191),(5.242,1.044)]:
                        box((x1,y+sign*.163,z),(.038,.053,h),ZINC)
            if sign<0:
                tag(x,1.386,INSPECT,.253,y-(.182 if freight else .206))
        x=center+j*hw
        for y in (-22.52-hd,-22.52+hd):
            cx=x-j*.283
            tube=V((cx,y,top-.289))
            if freight:continue
            ring(tube,.214,.083,.136,ANTIQUE,12,TO)
            pipe(tube-Y*.117,tube+Y*.117,.081,ZINC,8)
            for k in range(3):
                a=pi*k/3.
                u=V((cos(a),0,sin(a)))*.191
                beam(tube-u,tube+u,.039,STEEL)
            beam((x,y,top-.884),(x-j*.717,y,top-.057),.091,IRON)
        if freight:
            # Clamped guide rods entirely outboard of the medicine carrier.
            pipe((x+j*.119,-22.52,.243),(x+j*.119,-22.52,6.631),.062,IRON,8)
            for z in (.634,2.607,4.805,6.567):
                box((x,-22.52,z),(.407,.22,.137),BELL)
    for z in ((6.118,7.165) if freight else (6.118,7.357)):
        y=-23.835 if freight else -24.52
        box((center,y,z),(2*hw+.387,.224,.098),GOLD)
finish()
