"""Twin engines: exposed, broken climbing bay in the west; an open
arched hall over a flight in the east. Ordinary crossings remain below."""
from ring_kit import *

def postal_queue(x,y,z,w):
    for s in S:
        for i in [0,1]:
            a=x+s*(w*.5-1.1-1.58*i)
            block('Gate',(a,y,z+.493),(.449,1.43,.986),BLUE,b=.051)
            box((a,y,z+.971),(.468,1.379,.064),NICKEL)
            box((a,y-.421,z+1.009),(.353,.43,.044),MINT)
            box((a,y-.722,z+.786),(.244,.011,.055),HALO)

def west():
    section('02 / Red kiln')
    new('WestPortico',(-143,16,6))
    ramp((-143,5,0),(-143,25,5.4),8.,OLD,CLAY,True)
    deck(-143,32,5.4,10.,14.,'pb27c62',CLAY)
    postal_queue(-143,29,5.4,10)
    for x in (-147,-139):cast_post(x,36.5,4.85,0,.38,CLAY)
    for s in S:
        x=-143+6.32*s
        cast_post(x,10,11.,0,.593,CLAY)
        box((x,9.344,4.643),(.32,.177,6.1),BORDEAUX)
        box((x,9.182,4.646),(.111,.126,6.04),WARM)
    block('Header',(-143,10,9.24),(14.4,1.17,2.91),BORDEAUX)
    letters((-143,9.385,9.57),'０１    红 炉 检 修 厂',12.81,1.304,HALO)
    letters((-143,9.37,8.35),'W E S T    •    M A I N T E N A N C E',10.18,.552,WARM)
    for s in S:
        for j in range(5):
            # Set the five markers into the running edge rather than midair.
            y=8.41+j*.611
            z=(y-5.)*.27+.088
            box((-143+s*3.864,y,z),(.111,.313,.063),BELL,rx(.264))
            box((-143+s*3.864,y,z+.034),(.065,.223,.015),MINT,rx(.264))
        for i in range(5):
            y=34.8+i*.77
            box((-142.98+s*1.879,y,5.413),(.165,.44,.021),MINT,rz(s*.409))
    edge((-138,39,5.4),(-148,39,5.4))
    finish()
    new('WestInterruptedBeam',(-143,55,7))
    deck(-141.25,49.9,5.72,6.7,12.,'p987058',CLAY,1.04)
    edge((-144.6,43.9,5.72),(-137.9,43.9,5.72))
    for y in (45.3,54.24):
        for x in (-143.85,-138.65):cast_post(x,y,4.68,0,.286,CLAY)
    flat(-142.85,61.45,7.4,11.1,8.19,'ca56e54',CLAY,tag='Grab')
    # Brass numbering and weathered foothold reflectors on the grab.
    for x in [-145.83,-139.88]:
        box((x,55.852,6.937),(.19,.051,1.96),DRAB)
        for z in [6.22,6.65,7.08,7.5]:box((x,55.82,z),(.221,.028,.117),CREAM,ry(.465))
    letters((-142.82,55.84,6.91),'01  /  A',2.394,.627,CHALK)
    edge((-146.55,55.9,8.19),(-139.15,55.9,8.19))
    edge((-139.15,67.,8.19),(-146.55,67.,8.19))
    flat(-145.,77.,10.,12.,10.42,'cb36951',CLAY,tag='Grab')
    edge((-150.,71.,10.42),(-140.,71.,10.42))
    landing(-145.,78.,10.42,1.55)
    for x in (-149.,-141.):box((x,78.,10.434),(.156,7,.022),TANGERINE)
    for x in [-149.22,-140.78]:
        for y in (72.4,81.):box((x,y,10.494),(.56,.56,.122),BELL,b=.021)
    finish()
    new('WestService',(-155,58,8))
    ramp((-162.,23.,0),(-162.,46.,8.19),5.,OLD,CLAY,True)
    deck(-162.,52.5,8.19,5.,13.,TAUPE,CLAY)
    deck(-155.6,61.5,8.19,18.1,5,TAUPE,CLAY)
    block('Shutter',(-162.,54.9,10.241),(5.29,.345,1.599),BLUE)
    for s in S:
        block('DoorPost',(-162.+s*2.52,54.9,9.42),(.3,.46,2.59),DRAB)
        box((-162.,54.9+s*.203,9.55),(5.1,.048,.112),WARM)
    bent_sign(-162,54.498,10.16,4.19,.817,'低 梁',CLAY,0,HALO)
    deck(-155.05,66.34,8.19,4.5,4.68,OLD,CLAY)
    deck(-154.98,74.,8.19,4.68,6.5,OLD,CLAY)
    deck(-151.32,74.,8.19,2.64,4.07,OLD,CLAY)
    edge((-150.,77.21,10.42),(-150.,71.4,10.42))
    for x,y in [(-162.,48.),(-162.,61.),(-155.62,62.),(-154.78,75.8)]:cast_post(x,y,7.64,0,.366,CLAY)
    ramp((-119.,35.,0.),(-138.,35.,5.4),4.,TAUPE,CLAY)
    finish()
    new('WestCrown',(-145,85,20))
    for x,top in [(-153.,41.),(-136.,36.)]:
        y=85.3
        floorbox('StackBase',x,y,5.6,5.6,0,9.8,CLAY)
        take('Stack',(x,y,(9.8+top)/2),(3.16,3.16,top-9.8))
        lathe((x,y,9.8),[(0.,2.19),(1.2,2.15),(1.56,1.935),(top-10.,1.53)],'cb65842',22)
        for j in range(4):
            z=top-1.27-j*2.578
            cyl((x,y,z),1.753,.841,CREAM if j%2==0 else COPPER,19)
            ring((x,y,z-.448),1.783,.173,.111,BORDEAUX,19)
        ring((x,y,top),1.759,.344,.436,DRAB,19)
        cyl((x,y,top+.312),.28,.257,SIGNAL,11)
    block('Nameplate',(-145.,84.,13.45),(9.53,1.26,3.588),CLAY)
    letters((-145.,83.34,13.6),'01   西   供   电',8.41,1.37,HALO)
    for s in S:cast_post(-145.+3.86*s,84,11.666,0,.356,CLAY)
    finish()
    new('WestReturn',(-143.,72.,1))
    for y in (41.,69.):
        for x in (-145.,-142.,-139.):box((x,y,.056),(1.39,.18,.019),WARM)
    for x in (-131.,-120.):ramp((x,72,0),(x,53,5.72),4.25,TAUPE,CLAY)
    deck(-128.95,50.43,5.72,17.9,5.14,TAUPE,CLAY)
    deck(-119.,50.43,5.72,2.,5.14,TAUPE,CLAY)
    for x in (-135.,-124.):cast_post(x,49.61,5.17,0,.382,CLAY)
    bent_sign(-131.,53.136,5.18,5.41,.88,'↑  二 层',CLAY,pi)
    finish()
    for s in S:
        x=-143.+s*21.
        new('WestMachineHall_'+str(s),(x,46,9))
        for j in range(6):
            y=13.+j*15.
            xx=-143.+s*31.
            cast_post(xx,y,16.6,0,.476,CLAY)
            cast_post(-143.+s*11.,y,15.,0,.41,BLUE)
            beam((xx,y,9.5),(xx-s*6.2,y,15.1),.32,BELL)
            beam((xx-s*20.,y,10.),(xx-s*14.,y,15.1),.32,CLAY)
            box((x,y,15.1),(20.42,.31,.35),BLUE)
            if j%2==0:
                xx2=-143.+s*31.19
                transom(xx2,y+7.42,9.24,14.03,6.95,rz(-pi/2*s),CLAY,GLASS)
                take('Sash',(xx2,y+7.42,9.24),(.28,14.03,6.95))
            if j==5:continue
            ramp((x,y,15.42),(x,y+15.,19.13),20.8,CLAY,BLUE,tag='ShedRoof',th=.436)
            block('Ridge',(x,y+15.,17.12),(20.65,.29,3.5),GLASS)
            for n in range(7):box((x-9.9+n*3.3,y+14.813,17.19),(.13,.121,3.21),BELL)
            for k in S:box((x+k*4.56,y+3.5,14.79),(2.117,.3,.153),HALO)
        finish()

def east():
    section('03 / Blue hour')
    new('EastHour',(132.,14.,19.))
    for x in (119.,145.):
        floorbox('Pylon',x,14,7.1,10,0,29.8,'c508584')
        for h in (4.3,9.9,15.5,21.1,26.7):
            transom(x,8.927,h,5.96,3.71,Q,PINE,GLASS,True)
            for s in S:
                # Ribbed sidewalls and enamel seam trims tie the clock
                # pylons into the street when seen from either side.
                xx=x+s*3.57
                transom(xx,14.,h,6.9,3.23,rz(s*pi/2),DRAB,GLASS,True)
                box((xx,14.,h-2.04),(.202,9.98,.175),PEACOCK)
                box((xx+s*.12,14.,h-2.047),(.054,9.981,.043),BELL)
                if h==9.9:
                    bent_sign(xx+s*.18,13.92,8.08,5.76,.893,'青钟厅  02',PINE,s*pi/2,HALO)
        for s in S:
            for j in S:
                box((x+s*3.518,14.+j*4.706,14.921),(.119,.281,29.68),DRAB)
        for j in S:
            box((x+j*3.3,8.894,14.81),(.307,.319,29.49),PINE)
            box((x+j*3.3,8.71,15.11),(.102,.132,28.93),MINT)
        lathe((x,14.,29.8),[(0,4.068),(.61,4.019),(2.661,2.759),(3.56,2.62),(4.38,1.104),(6.85,.197)],PEACOCK,8,rz(pi/8))
        pole((x,14.,35.),(x,14.,39.),.157,BLUE)
        cyl((x,14.,38.),.472,.328,SUN,16)
    block('ArchFoot',(132,14.,17.13),(19.,3.38,1.94),BLUE)
    block('ClockWall',(132,14.,24.17),(19.,2.89,12.25),PEACOCK)
    for j in range(-8,9):box((132+j,12.457,24.19),(.133,.227,11.76),MINT)
    clock(132.,11.901,24.01,5.124)
    letters((132,12.245,17.18),'０２     青 钟 候 车 厅',16.88,1.32,HALO)
    for j in range(-2,3):
        for s in S:box((132+j*3.213,14.+s*1.23,30.56),(3.11-abs(j)*.49,.534,.772),PINE)
    block('Cornice',(132,14.,30.44),(20.,3.64,.48),PINE)
    finish()
    new('Moving_Sweep',(132.,11.393,24.01))
    p=V((132.,11.393,24.01))
    beam(p-V((0,0,.656)),p+V((0,0,3.853)),.116,SIENNA)
    ring(p-V((0,0,.744)),.265,.113,.127,CLAY,12,rx(pi/2))
    cyl(p,.196,.165,BELL,12,rx(pi/2));finish()
    new('EastSteps',(132,32,8))
    ramp((132,1,0),(132,26,8.55),8.6,OLD,PEACOCK,True)
    deck(132,32.,8.55,12.,12.,'ccbd7d5')
    postal_queue(132,30.,8.55,12.)
    for u in S:
        cast_post(132+u*5,29.,8.,0,.37)
        cast_post(132+u*5,36.,8.,0,.37)
    ramp((132,38.,8.55),(132,56.,15.2),7.1,OLD,PEACOCK,True)
    deck(132,63.,15.2,11.,14.,'p52868d',PEACOCK)
    for u in S:
        for v in S:cast_post(132+u*4.955,63+v*5.832,14.65,0,.477,PINE)
        # Inset service ducts, only two low beacons per wall.
        box((132+u*5.357,63.,14.515),(.259,12.872,.331),PINE)
        for j in (-2,-1,0,1,2):
            yy=63.+j*2.74
            box((132+u*5.372,yy,14.414),(.295,.177,.624),DRAB)
            if j in (-2,2): box((132+u*5.489,yy,14.576),(.101,.846,.084),HALO)
    wing(132,68.13,15.2,r=1.83)
    edge((137.5,70.,15.2),(126.5,70.,15.2),TANGERINE)
    # The upper step is flush with the launch surface. Advertising
    # cannot protrude into the opening, so it sits on the receiver fascia.
    bent_sign(135.,87.834,10.647,9.15,.911,'青 钟 厅   ／   配 电 层',PINE,0,CHALK)
    finish()
    new('EastReceivers',(135.,95.,11.5))
    deck(135.,95.,11.5,11.8,14.,'p6b8e94',PEACOCK,1.61,'GlideCatch')
    edge((129.1,88.,11.5),(140.9,88.,11.5));landing(135.,97.,11.5,1.92)
    for u in S:
        for v in S:cast_post(135.+u*5.21,95.+v*6.,9.89,0,.491,PINE)
        box((135.+u*5.272,94.71,11.555),(.132,8.8,.109),MINT)
        cast_post(135.+u*4.6,101.2,15.482,0,.273,BLUE)
    block('GlideHeader',(135.,101.194,15.178),(9.518,.58,2.088),PINE)
    letters((135.,100.88,15.216),'02    东   供   电',8.98,1.049,HALO)
    deck(135,79,5.31,28.,20.,TAUPE,PINE)
    deck(145,63,5.31,4.3,12.,TAUPE,PINE)
    ramp((145,73.,5.31),(145,53.,15.2),4.832,OLD,PEACOCK,True)
    deck(145,49.,15.2,4.832,8.,OLD,PINE)
    deck(139.65,52.5,15.2,5.868,9.,OLD,PINE)
    deck(139.65,60.,15.2,5.868,6.,OLD,PINE)
    ramp((122.,102.,0),(122.,89.,5.31),3.75,OLD,PEACOCK,True)
    for x in (123.,147.):
        for y in (71.,86.):cast_post(x,y,4.76,0,.318)
    for y in (49.,77.):cast_post(145.,y,14.65 if y<55 else 4.76,0,.319)
    # Recover from a short jump: visible switchback to the wing
    # without crossing a street or passing through the lift grating.
    for s in S:
        x=145+s*2.73
        cast_post(x,73.6,4.258,5.31,.146,PINE)
        box((x-.157,73.6,7.496),(.021,.118,1.318),MINT)
    block('Header',(145.,73.61,9.176),(5.842,.331,.891),PINE)
    letters((145.,73.811,9.205),'回 翼 台    ↑',4.95,.51,HALO,pi)
    letters((145.,73.429,9.205),'回 翼 台    ↑',4.95,.51,HALO,0)
    for y in (79.34,78.84):
        for s in S:
            line((139.12,y+s*.831,5.338),(139.8,y,5.338),.116,MINT)
    # Subtle projection beyond the stair foot gives room for glass trim.
    for y in (58.,63.,67.):
        height=5.31+(73.-y)*.4945
        for s in S:
            xx=145.+s*1.918
            if height>=6.:cast_post(xx,y,height-5.31-.426,5.31,.146,PINE)
    for s in S:
        beam((145+s*2.273,57.,4.731),(145+s*2.273,53.,14.64),.164,DRAB)
    for x in [128.,135.,142.]:line((x,78.,5.326),(x+1.37,78.,5.326),.111,STRAW)
    finish()
    new('EastMidDeck',(158.,41.,7))
    deck(154.5,32,8.55,33,7,TAUPE,PEACOCK)
    for x in [144.,169.]:cast_post(x,32.,8.,0,.515)
    ramp((171.,10.,0),(171.,28.5,8.55),5.,OLD,PEACOCK,True)
    deck(172.25,32.,8.55,2.5,7,TAUPE,PEACOCK)
    deck(169.,48.,8.55,4.,25.,OLD,PEACOCK)
    deck(169.,80.5,8.55,4.,32.,TAUPE,PEACOCK)
    edge((171.,60.5,8.55),(167.,60.5,8.55))
    edge((167.,64.5,8.55),(171.,64.5,8.55))
    for y in [44.,57.,68.,92.]:cast_post(169.,y,8.,0,.415)
    finish()
    for k in range(3):
        y0=20.+k*30.
        new('EastBowedGlass_'+str(k),(133,y0+15,21))
        for i in range(2):
            y=y0+i*15
            for s in S:
                xx=133.+s*28.
                cast_post(xx,y,21.,0,.53,PINE)
                # The first eastern pier opens above the new angled wing
                # deck. Keep the brace up against the roof, not at eye
                # level, and fold the low truss back to the arch here.
                apron=k==0 and i==0 and s==1
                beam((xx,y,20.736 if apron else 16.8),(xx-6.*s,y,22.3),.39,BELL)
                if (k+i)%2==1:
                    lights=[(38.5,6.1,12.875),(45.55,8.,11.65)] if s==-1 and k==0 else [(y+7.5,14.1,12.875)]
                    for cy,length,top in lights:
                        h=top-5.125
                        transom(xx,cy,top-h*.5,length,h,rz(-pi*s/2),PINE,GLASS,True)
                        take('ArchWindow',(xx,cy,top-h*.5),(.26,length,h))
                    # Keep the cut glass window tied to the stair frame.
                    if len(lights)==2:
                        block('Header',(xx,45.,17.884),(.33,9.985,.733),PINE)
                        letters((xx-.188,45.,17.884),'02    东厅  ／  二层',6.52,.573,HALO,-pi/2)
            def pt(t):
                a=t*.143-.999
                return V((133.+32.9*sin(a),y,4.05+30.83*cos(a)))
            for j in range(14):
                a,b,c=pt(j),pt(j+1),pt(j+.5)-V((0,0,1.107))
                beam(a,b,.222,BLUE);beam(a,c,.122,PEACOCK);beam(b,c,.122,PEACOCK)
                clearance=k==0 and i==0 and j==13
                beam(a-V((0,0,1.27)),b if clearance else b-V((0,0,1.27)),.134,BLUE)
                if j%3==1:box(c,(1.44,.32,.179),HALO)
        for j in range(14):
            def arch(t):
                a=t*.143-.999
                return (133.+33.15*sin(a),y0+15.,4.05+31.64*cos(a))
            a,b,c,f,s,n,q=frame(arch(j),arch(j+1))
            block('Vault',c-n*.172,(30.,(b-a).length,.344),GLASS if j in (3,4,9,10) else (PEACOCK if j%3==0 else DRAB),q)
            box(c+n*.009,(30.,.218,.073),BELL,q)
            if j not in (3,4,9,10):box(c-n*.377,(29.84,.26,.119),PINE,q)
        finish()
