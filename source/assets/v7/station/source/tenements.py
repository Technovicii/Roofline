"""Section cuts, roof caps and recesses for the fourteen works estates."""
section('01  /  Rail workers’ courts')
def roof(w,d,h):
    # Main weather membrane with full per-bay UV density. No collision change.
    cols,rows=max(1,round(w/3.81)),max(1,round(d/3.81))
    for a in range(cols):
        for b in range(rows):
            x=(a/cols-.5)*w;y=(b/rows-.5)*d
            quad((x,y,h),(x+w/cols,y,h),(x+w/cols,y+d/rows,h),(x,y+d/rows,h),mix(FELT,rng.uniform(.58,.79)),(0,0,1,1) if (a+b)%2==0 else (1,1,0,0))
    # A flush, gasketed, non-interactive roof hatch integrated into the membrane.
    # It sits inside an edge bay rather than becoming a new platform.
    x=-w/2+1.91;y=-d/2+2.71
    for z,breadth,length,material in [(.003,1.894,2.074,COAL),(.009,1.731,1.911,STEEL),(.016,1.52,1.69,mix(TREAD,.7))]:
        box((x,y,h+z),(breadth,length,.003),material,limit=(4,))
    for s in S:
        box((x+s*.679,y,h+.019),(.049,1.612,.006),ZINC,limit=(4,))
        for j in S:box((x+s*.791,y+j*.539,h+.018),(.156,.289,.007),ANTIQUE,limit=(4,))
        box((x+s*.358,y-.45,h+.018),(.25,.155,.004),COAL,limit=(4,))
        box((x+s*.358,y-.45,h+.022),(.186,.052,.003),ZINC,limit=(4,))
    # Corner inspection drain, located within the old 20 mm coping.
    for s in S:
        x=s*(w*.5-.67);y=-s*(d*.5-.67)
        box((x,y,h+.009),(.86,.63,.011),STEEL)
        box((x,y,h+.016),(.67,.49,.013),VENT,limit=(4,))
def recess(a,b,h0,h1,panel,jamb,inset=.194):
    row(inset,a,b,h0,h1,panel)
    # The four splayed returns give the glass real shadow and depth.
    quad((a,0,h0),(a,inset,h0),(a,inset,h1),(a,0,h1),jamb)
    quad((b,inset,h0),(b,0,h0),(b,0,h1),(b,inset,h1),jamb)
    quad((a,0,h0),(b,0,h0),(b,inset,h0),(a,inset,h0),jamb)
    quad((a,inset,h1),(b,inset,h1),(b,0,h1),(a,0,h1),jamb)
def channel(x,z,w,h,t,d,y=0):
    # Rolled profiles are open along their mounting brackets.
    box((x,y-d*.5,z),(w,d,h),t,limit=(0,4,5) if w>h else (0,1,3))
def module(width,nfloors,style,salt):
    depth=23.
    high=nfloors*3.36
    basepaint=(mix(LIME,.72),mix(BRICK,.74),mix(FIRE,.864))[style]
    paint=(mix(LIME,'97b7ba'),mix(BRICK,'bc9894'),mix(LIME,'abb3b7'))[style]
    masters=[]
    for detail in (False,True):
        begin('Pattern')
        if not detail and not salt:roof(width,depth,high)
        for side in range(4):
            q=R(side*pi/2)
            span,dep=(depth,width) if side%2 else (width,depth)
            local(q@V((0,-dep*.5,0)),q)
            right=span/2;count=5 if span>=20 else 3
            step=(span-1.)/count
            if not detail:
                # Projecting coping matches the old collision-proxy shell overhang.
                channel(0,high-(.051 if salt else .039),span+.138,.114,ZINC,.067)
                channel(0,high-.18,span+.12,.143,paint,.055)
                channel(0,3.15,span,.26,paint,.158)
                channel(0,.23,span,.41,mix(LIME,.51),.061)
                # A rolled scupper cap over a slotted reveal; clearance < 24 mm.
                if not salt:
                    box((0,.113,high+.009),(span-.03,.238,.011),STEEL,limit=(4,))
                # Steel lintel / stone stringcourse distinguishes maintenance eras.
                if style==1:
                    channel(0,3.43,span,.194,mix(LIME,.719),.096)
                    channel(0,3.57,span,.049,STEEL,.117)
                elif style==2:
                    channel(0,high-.56,span,.26,DRAB,.142)
                    channel(0,high-.385,span,.094,BELL,.082)
                elif style==0:
                    channel(0,high-.45,span,.238,LIME,.097)
                for sign in S:
                    u=sign*(right-.514)
                    channel(u,high*.501,.427,high-.561,paint if style>0 else STEEL,.084)
                    channel(u,high*.52,.099,high-.994,BELL if style!=1 else IRON,.126)
                for col in range(count-1):
                    u=step*(col+1-count*.5)
                    if style==1:
                        channel(u,high*.5,.274,high-.47,basepaint,.079)
                        channel(u,3.114,.396,.358,ZINC,.134)
                    elif style==0:
                        channel(u,high*.5,.282,high-.47,STEEL,.109)
                        channel(u,high*.5,.109,high-.68,ZINC,.136)
                    else:
                        channel(u,1.779,.3,2.831,IRON,.119)
                    if not salt:
                        box((u,.101,high+.017),(.083,.286,.006),ANTIQUE,limit=(4,))
            else:
                drain(-right+.30,high-.18)
                for u in S:
                    tag(u*(step*.5-.31),1.96,INSPECT if u==1 else (WEST if style==1 else EAST),.328)
                if not salt:
                    for u in (-span*.279,span*.279):
                        box((u,.414,high+.008),(1.299,.269,.006),DRAB,limit=(4,))
                        box((u,.414,high+.015),(1.23,.17,.003),VENT,limit=(4,))
                channel(0,2.97,step*1.1,.071,BELL,.19)
                # Thin ornamental rib and a dated maintenance seam. No canopies outside the wall.
                channel(0,high-.41,span,.056,WHITE,.096)
            if detail and side in (1,3) and nfloors>=3:
                cx=(count//2-1)*step*(-1 if side==1 else 1)
                z=3.36*(nfloors-1)+.308
                channel(cx,z,1.716,.784,STEEL,.149)
                row(-.154,cx-.764,cx+.766,z-.301,z+.318,VENT)
                for k in (-1,1):
                    u=cx+k*.482
                    ring((u,-.169,z),.276,.032,.052,ZINC,12,Matrix.Rotation(pi/2,3,'X'))
                    for j in range(5):
                        a=j*tau/5.
                        beam((u,-.182,z),(u+.247*cos(a),-.182,z+.247*sin(a)),.025,IRON,.064)
                channel(cx,z+.407,1.781,.053,IRON,.183)
            for floor in range(nfloors):
                z=floor*3.36
                low=.492 if floor==0 else .85
                top=2.79 if floor==0 else 2.63
                pad=.65 if floor==0 else (.44,.56,.71)[style]
                for bay in range(count):
                    cx=(bay-(count-1)*.5)*step
                    door=bay==count//2 and not floor
                    gap=(.925 if door else step*.5-pad)
                    a,b=cx-gap,cx+gap
                    begin_x=-right if bay==0 else cx-step*.5
                    end_x=right if bay==count-1 else cx+step*.5
                    bottom=z+(.04 if door else low)
                    height=z+top
                    walltype=paint if floor==0 and style!=2 else basepaint
                    if not detail:
                        # Real openings, 4 reveals, no fully hidden box or floating window strip.
                        row(0,begin_x,a,z,z+3.36,walltype,cut=(0,0,(a-begin_x)/step,1))
                        row(0,b,end_x,z,z+3.36,walltype,cut=(1-(end_x-b)/step,0,1,1))
                        row(0,a,b,z,bottom,walltype,cut=(pad/step,0,1-pad/step,(bottom-z)/3.36))
                        row(0,a,b,height,z+3.36,walltype,cut=(pad/step,top/3.36,1-pad/step,1))
                        if door:
                            recess(a,b,bottom,height,DRAB,STEEL)
                            row(.167,a+.11,b-.11,1.15,2.57,LIT if style==2 else mix(PANE,.44))
                        else:
                            glass=rng.choices([PANE,LIT,ICE,VENT],weights=[57,21,9,13] if floor else [32,30,12,26])[0]
                            recess(a,b,bottom,height,mix(PANE,(.41,.62,.84)[(bay+side+floor)%3]) if glass==PANE else glass,STEEL if floor else IRON)
                        # Cast mullion plus an upper daylight scuttle, set well behind the coping.
                        row(.089,cx-.052,cx+.052,bottom,height,DRAB)
                        row(.093,a,b,height-.52,height-.44,STEEL)
                        # Matching the station's mullion language without painting window grids.
                        channel(cx,height+.054,gap*2+.13,.112,STEEL if style==0 else paint,.075)
                        if (floor or not door) and (style==0 or floor==0):
                            channel(cx,bottom-.045,gap*2+.115,.113,ZINC,.087)
                    else:
                        if floor and style!=0:
                            channel(cx,bottom-.021,gap*2+.20,.094,LIME,.103)
                        # A second set of perpendicular returns along the frame are needed at
                        # eye and rooftop height, particularly for oblique views of the shopfronts.
                        if not floor or floor==nfloors-1:
                            box((cx,.141,(height+bottom)*.5),(.104,.104,height-bottom),DRAB,limit=(1,3))
                            box((cx,.146,height-.48),(gap*2,.106,.08),STEEL,limit=(4,5))
                            for sign in S:
                                u=cx+sign*(gap-.042)
                                channel(u,(height+bottom)*.5,.089,height-bottom,IRON,.142,.101)
                        if style==1 and floor==nfloors-1:
                            # Rounded brick relieving arch stands proud of the dark lintel.
                            for k in range(4):
                                a0=(k/4.-.5)*2;a1=((k+1)/4.-.5)*2
                                pt=lambda f:(cx+f*gap,-.049,height+.129+.233*(1-f*f))
                                l,r=V(pt(a0)),V(pt(a1))
                                quad(l,r,r+Z*.118,l+Z*.118,ANTIQUE)
                                quad(l+Z*.118,r+Z*.118,r+Z*.118+Y*.049,l+Z*.118+Y*.049,paint)
                        for u in S:
                            x=cx+u*gap*.50
                            row(.127,x-.022,x+.022,bottom,height-.52,STEEL)
                        if door:
                            for s in S:channel(cx+s*.14,1.,.044,.52,BELL,.056,.115)
                        if floor==0 and not bay%2:
                            channel(cx,height+.018,gap*2+.18,.116,paint,.183)
                            if bay!=count//2:
                                row(-.187,cx-gap*.62,cx+gap*.62,height-.007,height+.023,LIT)
                if detail and floor==0:
                    for sign in S:
                        pier(sign*(right-.73),1.66,2.91,.25,paint)
        local()
        masters.append(finish())
    return masters
def service_room():
    begin('Cabin')
    w,d,h=10.,9.,2.4
    roof(w,d,h)
    for side in range(4):
        span,dep=(d,w) if side%2 else (w,d)
        q=R(side*pi/2);local(q@V((0,-dep/2,0)),q)
        wall(span,h,0,STEEL)
        trim(0,h-.11,span+.06,.21,ZINC,.082)
        for x in (-span/4,span/4):
            trim(x,1.2,2.7,1.26,COAL,.044)
            row(-.052,x-1.24,x+1.24,.67,1.67,VENT)
        if side==0:tag(0,1.,INSPECT,.61)
    local()
    return finish()
cache={}
room=None
N=0
# Read the V6.4 survey as measurement data only. All massing and facades are new mesh.
for i,(neighborhood,rows) in enumerate(tables['LOTS'].items()):
    for start in range(0,len(rows),3):
        group=None
        for index,(x,y,w,d,h) in enumerate(rows[start:start+3]):
            if (x,y) in [(-139,-32),(149,-18),(-132,146),(96,-45),(-65,-103)]:continue
            if group is None:
                group=obj('Recast_Court_%s_%02d'%(neighborhood,start))
            N+=1
            floors=max(2,round(h/3.36))
            width=16 if w<19 else 23
            style=(i+start//3+index)%3 if floors in (2,3) else (i+index)%2 if floors==4 else 1
            salt=(x,y)==(-95,177)
            key=(width,floors,style,salt)
            if key not in cache:cache[key]=module(*key)
            for k,piece in enumerate(cache[key]):
                if not piece.parent:o=piece;o.parent=group;o.location=(x,y,0.)
                else:o=obj('Lot',piece.data,(x,y,0.),group)
                o.name=('Fine' if k else 'CourtHouse')+'_%03d'%N
                o.scale=(w/width,d/23,h/(3.36*floors))
            if salt:
                # The original rain mirror is a single isolated pair of triangles.
                # Preserve all four positions, colors and UV phases of the V6.4 pour.
                begin('NorthWorksSaltRoof',(x,y,h),group)
                a=(w+.087)*.5;b=(d+.087)*.5
                quad((x-a,y-b,h+.02),(x+a,y-b,h+.02),(x+a,y+b,h+.02),(x-a,y+b,h+.02),LIME)
                UU[:]=[12.866406,1.-4.4535933,19.263594,1.-4.4535933,19.263594,1.+.92359316,12.866406,1.+.92359316]
                TT[:]=[31794/65535.,31794/65535.,28094/65535.,1.]*4
                finish()
            if h>=15.1:
                if room is None:
                    room=service_room()
                    o=room;o.parent=group
                else:o=obj('Cabin',room.data,parent=group)
                o.name='RoofCabin_%03d'%N
                o.location=(x+w*.121,y+d*.115,h)
                o.scale=(w*.435/10,d*.401/9,1)
print('North Works lots',N,'archetypes',len(cache),'(shared)')
