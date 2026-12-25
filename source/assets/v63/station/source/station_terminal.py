"""Cloudbank Terminal / Yuntai Station — Roofline 6.4 central wing (Blender 4.3).
Run with: blender -b --factory-startup -t 2 -P station_terminal.py
All buildings are in the same coordinate system. The authoritative survey is
in game/openstory/station.gd; solid guides named COL_ remain editable empties.
North is +Y, Blender's up is +Z. The platform clock and the 21:42 train are
reused from the 6.2 railway stock, now set into a two-way open terminus.
"""
import sys, ast, re
from pathlib import Path
sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
OUT=HERE.parent
ASSETS=OUT.parent.parent
ROOT=ASSETS.parent
sys.path.insert(0,str(ASSETS/'v62'/'setpieces'/'source'))
import station as S
from platforms import *
from mathutils import Matrix
HERE=Path(__file__).resolve().parent
OUT=HERE.parent
T.BASE=HERE
T.DIST=OUT
R=random.Random(632142)
T.begin('YUNTAI   /   Eight ways home')
survey=(ROOT/'game'/'openstory'/'station.gd').read_text(encoding='utf8')
def parse_table(name):
    return ast.literal_eval(re.search(r'const '+name+r' := (\[.*?\n\])',survey,re.S)[1])
lots=parse_table('SURVEY')
slopes=parse_table('SLOPES')
PINE='m20404a'; RUFOUS='m96423b'; PETROL='m1d6269'; FIR='m406568'; ASH='6b746f'
BRONZE='mb87540'; CREAM='efdfbc'; STUCCO='cded2bc'; DECK='m66818a'
ICEBLUE='5fbcbb'; NIGHT='1c303d'; PLASTER='cf1e5d3'; OCHRE='d88d49'
LIME='e7e5a6'; TEAL='m427d7f'; MAROON='7c3338'
def solid(key,p,sz,material,bev=0):
    box(p,sz,material,b=bev);col(key,p,sz)
def intro(name,p=(0,0,0)):
    new(name,p)
def label(p,txt,width,height,hue=MOON,yaw=0):
    # inlay, not floating billboards
    plaque(p,txt,width,height,PINE,hue,yaw)
def bar(x,y,a,b,q,color):
    box((x,y,(a+b)/2),(q,q,b-a),color)
def tread(x,y,z,w,d,m):
    # Raised safety tiles and toe marks sit only a centimetre above the deck.
    box((x,y,z+.009),(w,d,.013),m)
def marks(x,y,w,d,h,tone=HONEY):
    tone = "b89f74" if tone==HONEY else tone
    # Liftable ledges share a readable edge treatment, not a prescribed route.
    for s in (-1,1):
        tread(x+s*(w/2-.121),y,h,.099,d-.22,tone)
        tread(x,y+s*(d/2-.121),h,w-.22,.099,tone)
        for i in (-1,1):
            tread(x+s*(w/2-.121),y+i*(d/2-.713),h+.008,.141,.43,CREAM)
            tread(x+i*(w/2-.713),y+s*(d/2-.121),h+.008,.43,.141,CREAM)
def surround(x,y,w,d,z,dz,m):
    for s in [-1,1]:
        box((x+s*w*.5,y,z),(.06,d,dz),m)
        box((x,y+s*d*.5,z),(w,.06,dz),m)
def facade(tag,x,y,w,d,h,style):
    pigment,paint,accent={
       'ticket':('ce3d7b7',PETROL,HONEY),'storage':('cb97d60',PINE,OCHRE),
       'scarlet':('cb36354',MAROON,HONEY),'rose':('cbd8268',PINE,CREAM),
       'jade':('c77a4a4',PINE,HONEY),'brass':('cd5ad87',RUFOUS,CREAM),
       'herb':('cd0ba8f',TEAL,CREAM),'clinic':('cd7dfd2',PETROL,ICEBLUE),
       'post':('c9db6a3',PINE,ICEBLUE),'turquoise':('c7baeb5',PINE,HONEY)
    }[style]
    box((x,y,h*.5),(w,d,h),pigment,b=.055)
    surround(x,y,w,d,.244,.46,paint)
    surround(x,y,w,d,h-.45,.172,paint)
    surround(x,y,w,d,h-.304,.047,BRONZE)
    box((x,y,h-.045),(w+.024,d+.024,.098),DECK if style in ['post','jade','ticket','brass','herb'] else 'cadb6bb')
    marks(x,y,w,d,h,ICEBLUE if style in ['clinic','post','jade','herb'] else HONEY)
    if w>10 and d>9:
        for j in range(1,round(w/3.1)):
            tread(x+w*(j/round(w/3.1)-.5),y,h,.021,d-.59,NIGHT)
        for j in range(1,round(d/3.1)):
            tread(x,y+d*(j/round(d/3.1)-.5),h,w-.59,.022,NIGHT)
    # Bay lighting is per opening: brass mullions, individual inset doors and grilles.
    for wall in range(4):
        q=rz(wall*pi*.5)
        ln,depth=(w,d) if wall%2==0 else (d,w)
        ext=V((x,y,0))+q@V((0,-depth*.5,0))
        def section_box(u,v,z,du,dv,dz,c):
            box(ext+q@V((u,-v,z)),(du,dv,dz),c,q)
        n=max(2,round(ln/3.8))
        step=ln/n
        for k in range(n):
            cx=(k+.5-n*.5)*step
            width=step-.94
            door=(k==(n-1)//2 and wall%2==0)
            top=min(h-.95,2.92)
            if door:
                section_box(cx,.034,top*.5,width,.066,top,paint)
                section_box(cx,.083,top*.48,width-.27,.038,top-.36,NIGHT)
                for s in (-1,1):
                    section_box(cx+s*(width-.29)*.243,.106,top*.55,(width-.42)*.47,.027,top*.62,'g366572')
                    section_box(cx+.112*s,.14,1.07,.052,.062,.37,BRONZE)
                section_box(cx,.142,top-.124,width-.17,.035,.067,GOLD if tag in ['Telegraph','Clinic','CabinetWest','CabinetEast','Offload'] else accent)
            else:
                hei=top-.88
                cent=top-hei*.5
                section_box(cx,.019,cent,width,.048,hei,paint)
                glass=R.choice(['g284d59','g325260','g455d6e','g325260','bd936a','f3ce93'])
                section_box(cx,.044,cent,width-.21,.025,hei-.213,glass)
                section_box(cx,.07,cent,.067,.036,hei,paint)
                section_box(cx,.076,top-.46,width,.043,.068,paint)
                section_box(cx,.078,.822,width+.22,.159,.104,STUCCO)
                if style in ['storage','scarlet','turquoise']:
                    for j in range(3):
                        section_box(cx,.08,1.042+j*.17,width-.11,.045,.051,DECK)
            section_box(cx-step*.5+.126,.041,(h-.4)*.5,.163,.13,h-.4,STUCCO)
            if h>4.74:
                section_box(cx,.033,h-1.006,width,.039,.57,paint)
                for f in (-1,0,1):
                    section_box(cx+f*width*.286,.058,h-1.006,width*.245,.032,.383,R.choice(['g477788','g304b57','cba66d']))
            if h>6.8:
                section_box(cx,.024,4.35,width,.054,1.53,paint)
                for f in (-1,1):section_box(cx+f*width*.23,.063,4.35,width*.421,.037,1.312,'g49727c')
    signs={
       'CabinetWest':('西口  ·  检票',0),'CabinetEast':('东口  ·  候车',0),
       'Offload':('行包房 / PARCEL',pi),'RelayHall':('西  ·  信号楼',pi*.5),
       'Clinic':('医务室    ２４h',pi*.5),'Telegraph':('邮 电 局',-pi*.5),
       'StationWorkshop':('抢修工坊',0),'RailHouse':('折返库',0),
       'MainControl':('东控制室',-pi*.5),'TeaRooms':('茶铺  ·  凉饮',0),
       'NorthTea':('站北  ·  候车茶亭',0),'ClockOffice':('钟楼广播台',0),
       'ParcelHouse':('行 包 转 运',pi*.5),'EastHotel':('静河旅社',pi),
       'NorthParcel':('西站台',0),'EastDivider':('检修库',-pi*.5)
    }
    if tag in signs:
        txt,yaw=signs[tag]
        span=d if abs(cos(yaw))>.5 else w
        p=V((x,y,min(3.42,h-.58)))+rz(yaw)@V((0,-span*.5-.172,0))
        label(p,txt,min(5.4,(w if abs(cos(yaw))>.5 else d)*.75),.72 if h>4 else .63,MOON,yaw)
    if style=='clinic':
        # An unlit cross on three façades, lit by delivery of the medical case.
        for yaw in (0,pi*.5,pi):
            q=rz(yaw);l=d if abs(cos(yaw))>.5 else w
            c=V((x,y,3.026))+q@V((4.49,-l*.5-.184,0))
            box(c,(1.76,.15,1.76),PINE,q,.061)
            for dim in [(1.41,.072,.391),(.391,.072,1.41)]:box(c+q@V((0,-.102,0)),dim,'dd785f',q)
def girder(tag,x,y,w,d,lo,h,mode):
    longitudinal=d>w
    beam_length=max(w,d)
    span_w=min(w,d)
    center=V((x,y,0))
    q=rz(pi*.5) if longitudinal else T.Q
    def v(a,b,c):return center+q@V((a,b,c))
    tint=PETROL if mode in ['awning','overpass'] else BRONZE if mode=='arcade' else RUFOUS
    box((x,y,(lo+h)*.5),(w,d,h-lo),tint,b=.037)
    box((x,y,h-.06),(w-.03,d-.03,.122),'m708c94' if mode=='awning' else 'cc0c4bc')
    marks(x,y,w,d,h,ICEBLUE if mode in ['awning','link'] else HONEY)
    for s in (-1,1):
        box(v(0,s*span_w*.485,lo+.169),(beam_length,.17,.18),PINE,q)
        box(v(0,s*span_w*.486,lo+.272),(beam_length,.17,.029),BRONZE,q)
    count=max(2,int(beam_length//2.55))
    for i in range(count):
        u=(i+.5-count*.5)*beam_length/count
        box(v(u,0,h+.005),(.029,span_w-.63,.01),FIR,q)
        if mode=='awning':
            for s in (-1,1):
                box(v(u,s*span_w*.29,h+.015),(beam_length/count-.26,span_w*.263,.019),'g427181',q)
                box(v(u,s*span_w*.29,h+.026),(beam_length/count-.31,.049,.018),DECK,q)
            box(v(u,0,lo-.036),(.143,span_w-.31,.088),PINE,q)
        if i%2==0:
            for s in (-1,1):
                box(v(u,s*(span_w*.5-.22),lo+.039),(.63,.15,.074),CREAM,q)
    if mode=='link':return
    if mode=='overpass':
        xs=[(-24,0),(-12.05,0),(-5.85,0),(5.95,0),(12.09,0),(23,0)]
        for xx,_ in xs:
            for delta in (-1,1):
                base=(xx,y+delta*2.47,0)
                post(base,lo,.261,PINE)
                for s in (-1,1):
                    beam((xx,base[1],lo-1.43),(xx+s*1.4,base[1],lo-.094),.127,BRONZE)
        label((0,y-3.146,4.94),'北 天 桥     ０２ ／ ０３',7.5,.71,MOON)
        return
    if tag=='Crossing':stations=[-17.2,-12.1,-5.,5.,12.1,17.2]
    elif tag=='NorthStaging':stations=[-6.5,-3.7,3.7,6.5]
    else:
        n=max(1,round(beam_length/6.6))
        stations=[(beam_length-1.36)*(m/n-.5) for m in range(n+1)]
    for u in stations:
        for s in (-1,1):
            v0=s*(span_w*.5-.51)
            p=v(u,v0,0)
            post(p,lo,.21 if mode=='arcade' else .235,tint)
            beam(v(u,v0,lo-1.03),v(u,v0-.919*s,lo-.046),.116,BRONZE)
            for side in (-1,1):
                beam(v(u,v0,lo-1.01),v(u+side,v0,lo-.03),.101,PINE)
        box(v(u,0,lo-.041),(.237,span_w-.24,.106),PINE,q)
    if tag=='CentralHall':
        for yy in [-6.6,5.5,17.8,24.6]:
            label((-2.41,yy,3.4),'０２     北岸',2.79,.652,HONEY)
            label((2.41,yy,3.4),'０３     云台',2.79,.652,MOON)
            letters((-2.41,yy+.092,3.397),'出 站    ↑',2.019,.413,MOON,pi)
            letters((2.41,yy+.092,3.397),'东 口   ←',2.019,.413,MOON,pi)
            for xx in [-3.31,-1.62,1.57,3.28]:bar(xx,yy,3.7,lo,.043,PINE)
def post(base,h,a,tint):
    x,y,z=base
    solid('Pier',(x,y,z+h*.5),(a,a,h),tint)
    for zh,hh in [(.24,.48),(h-.13,.26)]:
        box((x,y,zh),(.317,.317,hh),PINE)
        box((x,y,zh+.47*hh),(.349,.349,.071),BRONZE)
def slope(x,a,z0,b,z1,width):
    # Exactly the same sloped box as the shared physics implementation.
    theta=math.atan((z1-z0)/(b-a))
    q=rx(theta)
    c=V((x,(a+b)/2,(z0+z1)/2))
    l=math.hypot(b-a,z1-z0)
    def v(u,v,t):return c+q@V((u,v,t))
    box(v(0,0,-.125),(width,l,.25),'c99a8a8',q)
    for s in (-1,1):
        box(v(s*(width*.5-.162),0,-.056),(.181,l,.131),'9f8468',q)
        box(v(s*(width*.5-.342),0,-.04),(.071,l,.096),INK,q)
        for j in range(9):
            box(v(s*(width*.5-.162),l*(j/9-.45),.014),(.169,.266,.012),ICEBLUE if j not in [0,8] else CREAM,q)
    for j in range(round(l/.562)):
        u=(j+.5)/round(l/.562)
        box(v(0,(u-.5)*l,.004),(width-.783,.047,.016),FIR,q)
        if j%4==0:
            for sign in (-1,1):
                box(v(sign*(width*.5-.17),(u-.5)*l,.027),(.126,.117,.019),STEEL,q)
                box(v(sign*(width*.5-.17),(u-.5)*l,.038),(.052,.026,.003),NIGHT,q)
    for f in (.51,.771):
        z=z0+(z1-z0)*f-.23
        for s in (-1,1):post((x+s*(width*.5-.287),a+(b-a)*f,0),z,.178,PINE)
def basic(tag,x,y,w,d,lo,h,style):
    ht=h-lo
    mid=(h+lo)*.5
    if style=='local':return
    if style=='paving':
        ground(x,y,w,d,lo,h)
    elif style=='stair':
        box((x,y,mid),(w,d,ht),'c8ca6ad',b=.044)
        for z,colr,dz in [(h-.13,BRONZE,.16),(h-.26,MOON,.039),(lo+.11,PINE,.182)]:
            surround(x,y,w,d,z,dz,colr)
        for i in range(round(w/.54)):
            xx=x+w*((i+.5)/round(w/.54)-.5)
            for sign in (-1,1):
                box((xx,y+sign*d*.5,mid-.06),(.14,.035,ht*.61),PINE)
        marks(x,y,w,d,h)
    elif style=='aerial':
        for i in (-1,1):
            for j in (-1,1):
                bar(x+i*.81,y+j*.81,lo,h,.207,RUFOUS)
        for k in range(7):
            z=lo+k*1.9
            for s in [-1,1]:
                beam((x-.81,y+s*.81,z),(x+.81,y+s*.81,z+1.9),.132,STEEL)
                beam((x+.81,y+s*.81,z),(x-.81,y+s*.81,z+1.9),.132,STEEL)
                beam((x+s*.81,y-.81,z),(x+s*.81,y+.81,z+1.9),.132,STEEL)
                beam((x+s*.81,y+.81,z),(x+s*.81,y-.81,z+1.9),.132,STEEL)
            box((x,y,z+.03),(1.87,1.87,.184),HONEY if k%2 else RUFOUS)
        cyl((x,y,h-.077),1.62,.156,PINE,16)
        for z in (h-.46,h-4.32,h-8.08):
            ring((x,y,z),1.77,.173,.33,HONEY,16)
            for j in range(6):
                ang=j*pi/3
                pole((x+.77*cos(ang),y+.77*sin(ang),z-1.11),(x+1.76*cos(ang),y+1.76*sin(ang),z),.049,PINE)
        cyl((x,y,h+2.155),.133,4.45,RUFOUS,10)
        for k in range(3):
            z=h+.75+k*1.17
            box((x,y,z),(3.15,.15,.18),PINE)
            for s in (-1,1):
                cyl((x+s*1.5,y,z),.142,.83,CREAM,10)
        # Shallow parabolic collector facing the waiting concourse.
        for k in [0,1]:
            pos=V((x+1.04,y-.87,h-2.3-4.*k)); q=rz(.64)@rx(1.19)
            T.lathe(pos,[(-.236,.15),(-.019,1.29),(.11,1.58),(.177,1.58),(.055,1.25),(-.136,.143)],CREAM,24,q,False,False)
            for u in (-1,1):
                pole(pos+q@V((u*1.24,0,.025)),pos+q@V((0,0,.891)),.039,PINE,5)
            cyl(pos+q@V((0,0,.896)),.156,.191,BRONZE,8,q)
    elif style=='clock':
        box((x,y,mid),(w,d,ht),'cbd7053')
        box((x,y,lo+3.25),(w+.021,d+.022,6.47),STUCCO)
        for s in (-1,1):
            for k in (-1,1):
                bar(x+s*(w*.5-.125),y+k*(d*.5-.128),lo,h,.341,PINE)
                for z in [lo+.27,lo+5.75,h-7.,h-1.68,h-.42]:
                    box((x+s*(w*.5-.125),y+k*(d*.5-.128),z),(.51,.51,.223),BRONZE)
            for z in [lo+2.6,lo+8.1,h-1.01]:
                for i in (-1,0,1):
                    ht0=2.12 if z<h-3 else .84
                    box((x+i*1.22,y+s*(d/2+.031),z),(.7,.089,ht0),PINE)
                    box((x+i*1.22,y+s*(d/2+.061),z),(.29,.129,ht0-.22),HONEY if i!=0 else 'g233846')
                    box((x+s*(w/2+.041),y+i*.934,z),(.101,.58,ht0),PINE)
                    box((x+s*(w/2+.09),y+i*.934,z),(.074,.16,ht0-.22),HONEY)
        for zz,m,hh in [(lo+.21,PINE,.44),(lo+5.61,BRONZE,.25),(h-6.94,CREAM,.391),(h-6.61,PINE,.191),(h-1.68,PINE,.288),(h-.251,STUCCO,.484)]:
            box((x,y,zz),(w+.39,d+.41,hh),m)
        S.clock(x,y-2.121,h-4.14,1.94)
        # Two additional clock faces to orient a player on the side streets.
        for yaw in (-pi*.5,pi*.5,pi):
            q=rz(yaw)
            center=V((x,y,h-4.14))+q@V((0,-(d if yaw==pi else w)/2-.19,0))
            face=q@rx(pi*.5)
            cyl(center,1.692,.23,PINE,32,face)
            ring(center+q@V((0,-.149,0)),1.600,.064,.159,BRONZE,32,face)
            cyl(center+q@V((0,-.127,0)),1.507,.083,MOON,32,face)
            for j in range(12):
                a=j*pi/6
                box(center+q@V((cos(a)*1.32,-.216,sin(a)*1.32)),(.19,.09,.061),INK,q@ry(-a))
            for a,t in [(.9*pi,.77),(1.1*pi,1.16)]:
                beam(center+q@V((0,-.27,0)),center+q@V((t*cos(a),-.27,t*sin(a))),.079,NIGHT)
        box((x,y,h-.04),(w+.81,d+.71,.24),FIR)
        T.lathe((x,y,h),[(.0,3.4),(.62,2.51),(2.21,1.94),(3.51,.67),(3.62,.61)],PETROL,8,rz(pi/8))
        for j in range(8):
            a=(j+.5)*pi/4
            pole((x+3.42*cos(a),y+3.42*sin(a),h),(x+1.965*cos(a),y+1.965*sin(a),h+2.21),.06,BRONZE)
            pole((x+1.965*cos(a),y+1.965*sin(a),h+2.21),(x+.68*cos(a),y+.68*sin(a),h+3.51),.05,BRONZE)
        bar(x,y,h+3.5,h+7.24,.15,PINE)
        cyl((x,y,h+3.72),.61,.21,GOLD,12)
        for k in range(3):
            box((x,y,h+4.53+k*.683),(3.14-k*.31,.067,.147),BRONZE)
        label((x,y-2.19,lo+4.97),'广   播   台',3.21,.641,MOON)
    elif style=='header':
        box((x,y,mid),(w,d,ht),PINE,b=.118)
        for z in (lo+.134,h-.134):
            box((x,y,z),(w+.211,d+.127,.135),BRONZE)
            box((x,y,z+.051),(w-.191,d+.157,.046),GOLD)
        # The old brass azimuth dial above the marquee overlooks both ends of
        # the station. Its bezel echoes the wind rose on the square below.
        marks(x,y,w,d,h,BRONZE)
        for r,t,m in [(1.411,.065,HONEY),(1.227,.028,CREAM)]:
            ring((x,y,h+.023),r,t,.015,m,48)
        for j in range(32):
            a=j*pi/16
            box((x+1.028*cos(a),y+1.028*sin(a),h+.023),
                (.37 if j%8==0 else .172,.066 if j%4==0 else .039,.015),
                HONEY if j%4==0 else CREAM,rz(a))
        letters((x,y-d*.5-.057,mid+.293),'云   台   车   站',7.89,1.121,MOON)
        letters((x,y-d*.5-.057,mid-.66),'Y U N T A I    T E R M I N A L',6.172,.248,HONEY)
        letters((x,y+d*.5+.062,mid),'站 前 广 场    ／    ＥＸＩＴ',8.24,.812,MOON,pi)
        for s in [-1,1]:
            for k in range(3):
                box((x+s*(w*.5-.59-k*.242),y,mid),(.092,d+.044,ht-.831),HONEY)
    elif style=='portico':
        box((x,y,mid),(w,d,ht),STUCCO,b=.08)
        for k in [-1,1]:
            box((x+k*.31,y,mid),(.098,d+.042,ht-.38),BRONZE)
        box((x,y,.68),(w+.09,d+.064,1.36),PINE)
        for z in [1.37,4.923,h-.17]:
            box((x,y,z),(w+.16,d+.17,.217),PETROL)
        T.lathe((x,y,h),[(0,.64),(.189,.73),(.28,.63),(.69,.29),(.88,.19)],BRONZE,12)
        cyl((x,y,h+1.),.136,.343,MOON,12)
        s=1 if x>0 else -1
        beam((x,y,3.75),(x-s*1.86,y,5.322),.282,BRONZE)
        pole((x,y,3.41),(x-s*2.27,y,5.34),.056,PINE)
        # Short bronze cantilevers carry the front of the widened marquee.
        beam((x,y-.42,3.32),(x-s*.87,y-3.25,5.33),.212,PINE)
        beam((x,y-.58,3.88),(x-s*.87,y-3.23,5.33),.089,BRONZE)
    elif style=='mail':
        # Free-standing post wagons with two bogies, vertical slats and a lid.
        q=rz(pi*.5) if w>d else T.Q
        wid=min(w,d); n=max(w,d)
        c=V((x,y,lo))
        def v(u,y,z):return c+q@V((u,y,z))
        box(v(0,0,.532),(wid-.09,n-.11,.393),PINE,q,.091)
        box(v(0,0,ht*.5+.326),(wid-.045,n-.069,ht-.648),RUFOUS if tag!='Flatbed' else DECK,q)
        for s in (-1,1):
            for z in (.68,ht-.093):
                box(v(0,0,z),(wid,n,.15),PINE,q)
            box(v(s*(wid/2-.015),0,ht-.253),(.041,n-.14,.103),HONEY,q)
            for j in range(round(n/1.1)):
                yy=((j+.5)/round(n/1.1)-.5)*n
                box(v(s*(wid/2-.012),yy,(ht+.631)/2),(.086,.061,ht-.61),BRONZE,q)
            for p in [-1,1]:
                for angle in [-1,1]:
                    yy=p*n*.315+.64*angle
                    cyl(v(s*(wid*.5-.32),yy,.352),.334,.291,NIGHT,10,q@ry(pi*.5))
        box(v(0,0,ht-.065),(wid,n,.13),'m6b7d7e',q)
        for j in range(9):
            box(v(0,n*(j-4)*.108,ht+.005),(wid-.07,.051,.013),PINE,q)
    elif style=='baggage':
        # Old insulated carriers. The steel edging, dark split planks,
        # steamer ticket and hold-down straps are local to this carriage.
        medical=tag in ("LuggageRamp","LuggageTall")
        frame="m45555a" if medical else "m6b5d52"
        boards=["wdda976","wd9b78e","we2b47f","wc99975"]
        box((x,y,mid),(w,d,ht),"wddb390",b=.026)
        for m,z in [(frame,lo+.127),("m91765c",h-.099)]:surround(x,y,w,d,z,.128,m)
        for s in (-1,1):
            for k in (-1,1):
                bar(x+s*(w*.5-.061),y+k*(d*.5-.061),lo,h,.159,PINE)
                box((x+s*(w*.5-.059),y+k*(d*.5-.058),h-.106),(.194,.193,.174),STEEL)
            for j in range(5):
                z=lo+.188+(ht-.356)*(j+.5)/5.
                box((x,y+s*(d*.5-.001),z),(w-.231,.023,(ht-.38)/5.),boards[(j+1)%4])
                box((x+s*(w*.5-.001),y,z),(.023,d-.227,(ht-.38)/5.),boards[(j+2)%4])
            box((x+s*w*.337,y,h-.026),(.099,d,.072),PINE)
            box((x,y+s*d*.311,h-.028),(w,.091,.073),PINE)
            for k in (-1,1):
                xx=x+k*w*.337
                yy=y+s*d*.311
                box((xx,y+s*(d*.5+.016),mid),(.101,.043,ht-.022),frame)
                box((x+k*(w*.5+.016),yy,mid),(.043,.101,ht-.022),frame)
                for z in [h-.098,lo+.131]:
                    box((xx,y+s*(d*.5+.044),z),(.061,.027,.056),STEEL)
                    box((x+k*(w*.5+.044),yy,z),(.027,.061,.056),STEEL)
            if medical:
                box((x,y+s*(d*.5+.021),mid),(1.271,.032,.529),CREAM)
                for u,v in [(.314,.116),(.102,.352)]:
                    box((x+.382*s,y+s*(d*.5+.04),mid),(u,.019,v),'8d443a')
                letters((x-.167*s,y+s*(d*.5+.043),mid),'17  A' if tag=="LuggageRamp" else '17  B',.559,.227,NIGHT,pi if s>0 else 0.)
                box((x+s*(w*.5+.021),y,mid),(.032,1.047,.451),PINE)
                letters((x+s*(w*.5+.043),y,mid),'医 用',.739,.251,CREAM,s*pi/2)
        for j in range(6):
            box((x,y+d*(j/6.-.5),h+.002),(w-.221,.013,.009),frame)
        for j in (-1,1):
            box((x+j*(w*.5-.44),y-d/2+.134,h+.014),(.603,.105,.021),ICEBLUE)
        if medical:
            for j in range(7):
                xx=x-1.286+j*.427
                yy=y-d*.5-.017
                z=lo+.22+.015*(j%3)
                box((xx,yy,z),(.173,.021,.014),'836a51',ry(.039*j))
                box((xx-j*.013,yy,z+.035),(.068,.017,.009),'715944',ry(.071*j))
    elif style=='vent':
        box((x,y,mid),(w,d,ht),FIR,b=.045)
        box((x,y,h-.081),(w,d,.153),HONEY,b=.024)
        for s in (-1,1):
            for k in range(4):
                box((x,y+s*d*.496,lo+.143+k*.132),(w-.41,.075,.063),PINE,rx(s*.19))
    elif style=='shutter':
        box((x,y,mid),(w,d,ht),PINE)
        box((x,y,lo+.094),(w+.036,d,.16),HONEY)
        for s in (-1,1):
            for j in range(8):
                box((x+s*w*.5,y+(j-3.5)*.622,mid),(.038,.241,.77),HONEY,rx(s*.42))
    elif style=='stanchion':
        box((x,y,mid),(w,d,ht),PINE)
        box((x,y,lo+.263),(w+.019,d+.036,.113),HONEY)
    elif style in ['arcade','awning','overpass','link']:
        girder(tag,x,y,w,d,lo,h,style)
    else:
        facade(tag,x,y,w,d,h,style)
def ground(x,y,w,d,lo,h):
    box((x,y,(lo+h)*.5),(w,d,h-lo),'aaeacb0')
    # A public concourse and pedestrian priority crossings with flush tracks.
    for x0,y0,w0,d0 in [(0,-29,41,43),(0,17.75,12,50.5),(0,52,27,18),(-25,-21,8,76),(24,10,5,56),(-45.5,0,33,7),(14.75,4,13.5,5),(31.25,4,9.5,5)]:
        box((x0,y0,.001),(w0,d0,.016),'cded6cb')
        for j in range(1,round(w0/2.12)):
            xx=x0+w0*(j/round(w0/2.12)-.5)
            box((xx,y0,.011),(.024,d0,.005),ASH)
        for j in range(1,round(d0/2.12)):
            yy=y0+d0*(j/round(d0/2.12)-.5)
            box((x0,yy,.011),(w0,.027,.005),ASH)
    for k in (-1,1):
        xx=-9.5 if k<0 else 9.
        box((xx,24.5,.013),(4.51,68,.017),'a84888b')
        for j in range(89):
            dd=-8.62+j*.748
            box((xx,dd,.011),(3.12,.206,.041),'w857862')
        for side in (-1,1):
            for v,sz,cl in [(1.05,.16,STEEL),(1.177,.07,PINE),(2.566,.131,'cca9776'),(2.775,.048,'cabb1ab')]:
                box((xx+side*v,24.5,.036),(sz,67.81,.019),cl)
        for j in range(51):
            yy=-8.39+j*1.27
            for delta in [.16,.38]:
                box((xx-k*(2.891+delta),yy,.022),(.072,.654,.021),OCHRE)
        # Concrete-set rails, plate connectors and four-stud fishplates.
        # The heads are flush and traversable. Only exposed lengths need
        # tertiary detail, avoiding hidden geometry underneath the coaches.
        for side in (-1,1):
            rail=xx+side*1.05
            for offset,hue in [(-.071,NIGHT),(.046,"mb3b7b7")]:
                box((rail+offset,24.5,.048),(.031,67.81,.006),hue)
            for j in range(12):
                yy=-7.14+j*5.71
                if k<0 and yy<37.8 or (k>0 and -7.62<yy<20.41):continue
                box((rail+side*.13,yy,.047),(.224,.771,.023),"m806c5a")
                box((rail,yy,.053),(.147,.041,.006),NIGHT)
                for r in (-.306,-.141,.141,.306):
                    cyl((rail+side*.181,yy+r,.064),.034,.024,STEEL,6)
            for yy in (40.91,49.02,56.91):
                box((rail+side*.204,yy,.048),(.21,1.999,.023),PINE)
                for j in range(4):
                    box((rail+side*.187,yy+.41*(j-1.5),.069),(.212,.073,.023),BRONZE,rz(side*.31))
    # Rails of the short parcel siding under the east-west wagon.
    for n in range(24):
        box((-45.02+n*.786,-20.5,.013),(.205,2.97,.034),'w857862')
    for s in [-1,1]:
        box((-36.,-20.5+s*1.16,.036),(18.61,.146,.024),STEEL)
    # Brass rose in the waiting square; converging rings are not a quest marker.
    for rad,m,wt in [(9.521,BRONZE,.21),(9.187,PINE,.152),(7.619,BRONZE,.092),(6.763,PINE,.057),(4.76,BRONZE,.055)]:
        ring((0,-29,.029),rad,wt,.021,m,72)
    for j in range(48):
        a=j*pi/24
        box((8.41*cos(a),-29+8.41*sin(a),.037),(.941 if j%3==0 else .392,.143 if j%3==0 else .074,.014),PINE,rz(a))
    for i in range(8):
        a=i*pi*.25
        q=rz(a)
        c=V((0,-29,.049))
        vs=[c+q@V(v) for v in [(0,.71,0),(.46,1.81,0),(0,6.48 if i%2==0 else 4.33,0),(-.46,1.81,0)]]
        mesh(vs,[(0,1,2)],PETROL);mesh(vs,[(2,3,0)],BRONZE)
    # Edge streets get drainage strips and slow-lane markers.
    for xx in [-63.8,-22.,21.,64.]:
        for offset in [-.144,.144]:
            box((xx+offset,0,.017),(.089,125,.009),ASH)
        for k in range(31):
            box((xx,-60+k*4,.024),(.157,1.73,.011),CREAM)
    for x0,y0 in [(-20.74,-16),(20.74,-15),(-21,4),(21,6),(-21,46),(21,25)]:
        for j in range(8):
            box((x0,y0+(j-3.5)*.59,.036),(6.46,.268,.012),"ccbcbbe")
            if j in (1,2,5,7):
                xx=x0+(-2 if j%2 else .85)
                for k in range(4):
                    box((xx+.19*k,y0+(j-3.5)*.59-.079+.019*k,.047),(.074+.028*j,.021+.007*k,.009),"c727b75",rz(.162*k))
def planted(x,y,index,scale):
    box((x,y,.201),(2.27,2.27,.402),STUCCO,b=.054)
    col('Planter',(x,y,.203),(2.27,2.27,.406))
    box((x,y,.408),(1.91,1.91,.014),'5f5047')
    col('Trunk',(x,y,1.68),(.548,.548,2.86))
    T.tree(x,y,.36,scale,index)
    # Local fallen leaves, not sprite particles in the player's face.
    for j in range(66):
        a=R.random()*tau; rad=R.uniform(1.81,4.22); r=R.uniform(.048,.151)
        p=V((x+rad*cos(a),y+sin(a)*rad,.027+R.random()*.017))
        q=rz(a)
        vs=[p+(q@V(v))*r for v in [(0,-1.,.1),(.68,-.26,.13),(.46,.27,0),(.0,.931,.2),(-.5,.4,0),(-.631,-.33,.1)]]
        mesh(vs,[(0,1,2,3,4,5)],R.choice(T.orchre))
def lamp(x,y,h):
    col('Hearth',(x,y,h*.5),(.216,.216,h))
    cyl((x,y,h*.5),.111,h,PINE,9)
    T.lathe((x,y,0),[(0,.317),(.22,.273),(.264,.178),(.577,.152),(.661,.114)],BRONZE,10)
    for z in (h-.85,h-.62,h-.21):cyl((x,y,z),.141,.047,"m917d63",11)
    cyl((x,y,1.273),.12,.287,CREAM,9)
    cyl((x,y,1.379),.122,.044,"m6b6667",9)
    for k in range(4):
        a=k*pi/2+pi*.25
        cyl((x+.24*cos(a),y+.24*sin(a),.225),.043,.098,STEEL,6)
    box((x,y-.113,1.859),(.121,.057,.233),TEAL)
    box((x,y-.144,1.909),(.071,.013,.029),CREAM)
    for s in [-1,1]:
        xx=x+s*.891
        beam((x,y,h-.91),(xx,y,h-.233),.097,FIR)
        beam((x,y,h-.233),(xx,y,h-.233),.114,FIR)
        T.lathe((xx,y,h-.277),[(-.144,.461),(-.064,.46),(.167,.186),(.31,.051)],PINE,12)
        ring((xx,y,h-.412),.466,.05,.037,HONEY,14)
        T.lathe((xx,y,h-.421),[(-.285,.081),(-.241,.202),(-.127,.271),(0,.312)],MOON,12)
def entrance_marks():
    section('07  •  Passenger services')
    intro('AmberWhistles',(0,-29,0))
    for x,y,h in [(-7.6,-20.2,4.6),(7.6,-20.2,4.6),(-13.2,-37.,4.83),(13.2,-37.,4.83),
                  (-24.6,-16,4.21),(21,-8,4.64),(-25.,26.4,4.77),(22,31.5,4.77),
                  (-9.,51,4.22),(12.,51,4.22),(-45,-20,4.39),(44,1,4.87)]:
        lamp(x,y,h)
    for x,y,n in [(3.36,2.5,4),(3.36,15.4,4),(3.36,20.7,4),(-3.43,9.02,3),(-3.43,17.3,4),
                  (-13.,-28.96,4),(15.62,-28.96,4),(-26.28,2.5,3),(11.4,48.12,4)]:
        S.longbench(x,y,n)
    # A pair of physical mechanical timetable boards by the concourse.
    for x,y in [(-15.5,-17.59),(15.5,-17.59)]:
        S.board(x,y,2.331)
        for s in (-1,1):solid('TimetableLeg',(x+s*1.34,y,.692),(.188,.213,1.384),BRONZE)
    # Ticket gates do not require an explicit crossing; keep both sides open.
    for sign in [-1,1]:
        for j in range(2):
            x=sign*(2.169+j*1.407);y=-14.6
            solid('Turnstile',(x,y,.483),(.354,1.44,.961),PETROL,.055)
            box((x,y,.928),(.411,1.481,.11),STEEL,b=.039)
            box((x,y-.59,.99),(.31,.21,.048),ICE)
        for y in [42.18,43.78]:
            x=-9.5 if sign<0 else 9.
            solid('Buffer',(x,y,.46),(2.71,.46,.912),PINE)
            for k in range(-2,3):box((x+k*.511,y-.235,.511),(.193,.039,.633),HONEY,ry(.343))
    for x,y in [(-19.75,-28.5),(14.2,-36.8),(-20.,-45.11),(16.3,-43.),(-23.22,17.16),
                (-6.78,49.77),(29.7,48.7),(47.61,-44.32),(2.5,-60.94),(-45.7,-49.),
                (46.2,22.11),(-60.88,34.1),(25.62,19.2)]:
        # Keep the planted deck clear of routes on the southwest roofs.
        if (x,y) in [(-45.7,-49.),(47.61,-44.32)]:continue
        planted(x,y,int(abs(x+y)),R.uniform(.79,1.077))
    finish()
def backcloth():
    section('08  •  City seam and skyline')
    intro('EsplanadeWalls',(0,0,0))
    # A low parapet, street masonry and the raised northern line mark a real
    # perimeter. The vast, uninterrupted playable plaza ends at the parapet.
    for s in (-1,1):
        for vertical in (True,False):
            c=V((67.65*s,0,0)) if vertical else V((0,65.65*s,0))
            q=rz(pi*.5) if vertical else T.Q
            n=131.86 if vertical else 135.97
            sz=(.68,n,1.138) if vertical else (n,.68,1.138)
            solid('Boundary',c+V((0,0,.569)),sz,STUCCO)
            box(c+V((0,0,1.076)),(n,.739,.158),PINE,q)
            for i in range(-12,13):
                box(c+q@V((i*5.37,0,.534)),(.44,.77,1.07),BRONZE,q)
    for x in [-120.,-98.,-76.,-54.,-32.,-10.,12.,34.,56.,78.,100.,122.]:
        box((x,73.8,1.21),(2.53,3.66,18.1),'c9a9992')
        box((x,73.8,9.21),(6.63,4.95,1.05),STUCCO)
        for m in (-1,1):
            beam((x,73.8,5.9),(x+7.21*m,73.8,10.1),.93,'c938774')
            bar(x+m*1.6,73.8+m*2.51,11.22,16.33,.149,PINE)
        beam((x-1.6,71.29,16.21),(x+1.6,76.31,16.21),.177,PINE)
        span((x-22,73.8,15.94),(x,73.8,15.94),1.12,.04,NIGHT)
    box((0,73.8,10.83),(278,5.17,1.21),'cdbc4a6')
    for s in (-1,1):
        box((0,73.8+s*2.47,11.54),(278,.21,.42),PINE)
        box((0,73.8+s*2.55,11.46),(278,.115,.065),MOON)
    finish()
    # Real rooflines, fire stairs and warm flats outside the play boundary.
    intro('HillFlats',(0,0,0))
    for j in range(4):
        for k in range(-7,8):
            a=R.uniform(5.8,11.81);w=R.uniform(8.,11.92)
            depth=R.uniform(8,11.7)
            x=k*12.3
            y=R.uniform(77.2,82.63)
            if j==1:y+=10.4
            x,y=[(x,-y),(x,y),(-y,x),(y,x)][j]
            ht=R.uniform(6.48,22.33) if k%4 else R.uniform(24.,36.)
            tint=R.choice(['fd2cbc4','f98b3bf','fe2bea7','fb2bebd','febd5b5'])
            box((x,y,(ht-11)*.5),(w,depth,ht+11.),tint)
            box((x,y,ht-.07),(w+.251,depth+.298,.231),SMOKE)
            box((x+.6,y-.477,ht+.71),(w*.571,depth*.63,1.42),ASH)
            if k%3==0:
                cyl((x,y,ht+2.87),1.47,2.76,BRONZE,10)
                for z in [ht+1.73,ht+3.11,ht+4.161]:ring((x,y,z),1.54,.159,.147,PINE,10)
                bar(x+2.4,y+1.61,ht,ht+4.47,.096,FIR)
    for k in range(64):
        a=k*tau/64.
        dx=R.uniform(125,192)
        x=cos(a)*dx;y=sin(a)*dx
        w=R.uniform(14.,24.5);ht=R.uniform(12.,52.)
        box((x,y,(ht-31)*.5),(w,w*.84,ht+31.),R.choice(['f98a0bc','faaaabe','fdfcbb5','f94a7b6']))
        box((x,y,ht),(w*.8,w*.62,2.71),SMOKE)
    box((0,0,-9.7),(310,310,.52),'416372')
    finish()
def night_train():
    section('09  •  The first service after the call')
    intro('NightLocal',(0,73.8,11.44))
    # Cloudbank electric local: articulated couplers, clerestory doors,
    # powered bogies, and a single diamond pickup under the wire.
    y=73.8
    for i in (-1,0,1):
        x=i*13.024
        box((x,y,13.41),(12.82,3.07,3.08),PETROL,b=.212)
        box((x,y,14.754),(12.844,3.097,.292),CREAM,b=.061)
        box((x,y,13.71),(12.845,3.119,1.052),NIGHT,b=.094)
        box((x,y,12.634),(12.861,3.126,.316),TEAL)
        box((x,y,12.861),(12.868,3.153,.091),HONEY)
        box((x,y,12.04),(12.643,3.037,.337),DECK,b=.136)
        if i<1:box((x+6.501,y,13.531),(.421,2.411,2.404),NIGHT)
        for s in (-1,1):
            # Underframe axle boxes have a real rolling contact plane.
            u=x+s*4.053
            box((u,y,11.842),(2.728,2.422,.448),PINE)
            for k in (-1,1):
                for side in (-1,1):
                    cyl((u+.897*k,y+side*.922,11.821),.348,.264,NIGHT,9,rx(pi*.5))
                    cyl((u+.897*k,y+side*1.083,11.821),.129,.11,BRONZE,8,rx(pi*.5))
            box((u,y,14.994),(2.367,1.739,.311),SMOKE,b=.064)
            for k in range(6):box((u-.759+.306*k,y,15.161),(.158,1.277,.051),PINE)
            v=y+1.574*s
            for j in range(-5,6):
                if abs(j) in (3,4):continue
                xx=x+j*1.071
                box((xx,v,13.693),(.892,.064,.765),MOON if (i+j)%4!=2 else HONEY)
                box((xx,v+s*.048,13.909),(.928,.033,.036),FIR)
                if (j+3*i+s)%4==1:
                    box((xx,v+s*.05,13.445),(.286,.072,.31),NIGHT)
                    cyl((xx,v+s*.061,13.614),.104,.091,NIGHT,8,rx(pi/2))
            for k in (-1,1):
                uu=x+3.748*k
                box((uu,v,13.202),(1.947,.065,2.437),PINE)
                for t in (-1,1):
                    box((uu+.464*t,v+s*.032,13.186),(.85,.04,2.286),CREAM if not i else OCHRE)
                    box((uu+.464*t,v+s*.059,13.689),(.558,.047,.82),NIGHT)
                    box((uu+.464*t,v+s*.089,13.674),(.44,.038,.668),MOON)
                box((uu,v+s*.065,12.103),(1.841,.094,.057),OCHRE)
            if s==i:
                for j in (-1,1):
                    cyl((x+s*6.441,y+j*1.011,12.517),.163,.112,MOON if s==1 else '+',10,ry(pi*.5))
                    box((x+s*6.458,y+j*.601,13.702),(.097,1.137,.819),'g335568')
                box((x+s*6.466,y,14.427),(.114,1.274,.153),HONEY)
    for sign in (-1,1):
        a=V((0.,y+sign*.473,15.121))
        b=V((0.,y+sign*.479,17.036))
        for k in (-1,1):
            t=V((k*1.134,y+sign*.478,16.094))
            pole(a,t,.063,DECK)
            pole(t,b,.054,DECK)
    box((0.,y,15.004),(2.231,1.748,.264),PINE)
    box((0.,y,17.062),(.118,2.06,.081),BRONZE)
    finish()
def live_signals():
    section('10  •  A restored district')
    # Each result is an independent, reversible visual layer in the same frame.
    intro('Restored0')
    for x,y,h in [(-54.7,24.9,24.99),(36.,39.,32.44)]:
        cyl((x,y,h),.301,.591,'+',16)
        for k in range(4):ring((x,y,h-.68-k*.68),.31+k*.33,.064,.088,GOLD,24)
    for z in [12.62,15.12,17.54]:
        ring((-54.7,24.9,z),1.49,.097,.123,ICE,16)
    for s in (-1,1):
        for k in (-1,1):
            bar(36+s*2.699,39+k*2.001,10.,24.89,.15,GOLD)
    finish()
    intro('Restored1')
    for yaw in (0,pi*.5,pi):
        q=rz(yaw);l=18 if abs(cos(yaw))>.5 else 20
        c=V((-45,-34,3.026))+q@V((4.49,-l*.5-.184,0))
        for dim in [(1.41,.082,.391),(.391,.082,1.41)]:box(c+q@V((0,-.131,0)),dim,ICE,q)
    for s in [-1,1]:
        box((-45+s*9.88,-34,5.232),(.135,17.64,.023),ICE)
        box((-45,-34+s*8.88,5.232),(19.79,.139,.023),ICE)
    finish()
    intro('Restored2')
    for x,y0,y1,h,w in [(0,-10,27,4.21,10),(-16,5,25,4.52,6),(16,1,22,4.64,6)]:
        for s in [-1,1]:
            box((x+s*(w*.5+.034),(y0+y1)*.5,h+.26),(.087,y1-y0,.127),GOLD)
            for j in range(6):
                y=y0+(j+.5)*(y1-y0)/6
                box((x+s*w*.311,y,h-.074),(.416,2.468,.105),MOON)
                box((x+s*w*.337,y,.052),(.147,1.21,.03),GOLD)
    for s in [-1,1]:box((0,32.5+s*3.02,5.701),(56.66,.101,.137),GOLD)
    for x in [-5.99,5.99]:
        box((x,-11.913,3.178),(.271,.081,3.196),MOON)
    finish()
def run():
    section('01  •  Measured blocks, pedestrian streets & tracks')
    for tag,west,east,south,north,base,top,mode in lots:
        if mode=='local':continue
        x=(east+west)/2;y=(north+south)/2
        intro(tag,(x,y,top))
        basic(tag,x,y,east-west,north-south,base,top,mode)
        finish()
    section('02  •  Walkable ramps')
    for n,dims in enumerate(slopes):
        intro('Slope%d'%n,(dims[0],dims[1],0));slope(*dims);finish()
    # The 21:42 stock is a hand modeled three-car unit from the original
    # story. It has its own contact box here, so the train roof is playable.
    S.last_local()
    local=bpy.data.objects['LastLocal']
    local.location=V((-9.5,13.2,.657))
    for car in [-1,0,1]:
        for sign in (-1,1):
            col('VentCap',(-9.5,14.66+15.32*car+4.346*sign,3.659),(2.073,2.812,.218))
    entrance_marks();backcloth();night_train();live_signals()
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                view=area.spaces.active
                view.shading.color_type='VERTEX'
                view.region_3d.view_location=(0.,0.,5.)
                view.region_3d.view_distance=105.
    for img in bpy.data.images:
        if img.source=="FILE" and img.filepath and not img.packed_file:
            img.filepath=bpy.path.relpath(bpy.path.abspath(img.filepath),start=str(HERE))
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/'station_terminal.blend'),compress=True,relative_remap=False)
    # Static batches follow the footprint of their street; no moving entity
    # or collision locator is ever joined into an opaque batch.
    grouped={}
    exempt=('Restored','NightLocal','LastLocal','LastGlass','HillFlats','Esplanade','AmberWhistles')
    for ob in bpy.context.scene.objects:
        if ob.type!='MESH' or ob.name.startswith(exempt):continue
        x,y,z=ob.location
        col_idx=0 if x < -19 else 2 if x>19 else 1
        row_idx=0 if y<0 else 1
        grouped.setdefault(f'District_{col_idx}_{row_idx}',[]).append(ob)
    bpy.ops.object.select_all(action='DESELECT')
    for tag,objects in grouped.items():
        if len(objects)>1:
            for obj in objects:obj.select_set(True)
            bpy.context.view_layer.objects.active=objects[0]
            bpy.ops.object.join()
        objects[0].name=tag
        objects[0].data.name=tag
        objects[0].select_set(False)
    print('stats',T.triangles,'triangles',T.ncol,'ancillary contacts',sum(len(ob.data.materials) for ob in bpy.context.scene.objects if ob.type=='MESH'),'surfaces')
    bpy.ops.export_scene.gltf(filepath=str(OUT/'station_terminal.glb'),export_format='GLB',export_vertex_color='ACTIVE',
          export_normals=True,export_texcoords=True,export_animations=False,export_cameras=False,
          export_lights=False,export_yup=True,export_extras=False)
if __name__=='__main__':run()

