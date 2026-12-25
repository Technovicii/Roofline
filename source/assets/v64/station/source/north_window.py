"""Two entrances; a broken cable bridge and an operable underpass."""
from ring_kit import *
def witness(x,n,z,yaw=0):
    q=rz(yaw)
    def p(a,b):return V((x,n,z+.036))+q@V((a,b,0))
    for s in S:
        for t in S:
            line(p(s*1.127,t*.946),p(s*.673,t*.946),.072,BELL)
            line(p(s*1.103,t*.974),p(s*1.103,t*.653),.069,BELL)
    for y in (-.28,.193):line(p(-.428,y),p(.428,y),.047,CHALK)
    for a in (-.413,.413):line(p(a,-.28),p(a,.193),.047,CHALK)
    line(p(-.156,.263),p(.175,.263),.149,CHALK)
    ring(p(.004,-.046),.147,.043,.007,CHALK,16)
def postlamp(x,n,z,facing,height=2.56,base=DRAB,tone=HALO):
    q=rz(facing)
    take('SignalPole',(x,n,z+height/2),(.344,.344,height))
    lathe((x,n,z),[(0,.21),(.102,.194),(.134,.122),(.611,.097),(.684,.072),(height-.17,.072),(height-.11,.14),(height,.17)],base,9)
    box((x,n,z+height-.328),(.211,.282,.621),tone,q)
    box((x,n,z+height-.292),(.105,.297,.637),BELL,q)
    for d in (-.676,-.042):cyl((x,n,z+height+d),.204,.067,base,8)
def grill(x,n,z,w,h,yaw=0,m=BLUE):
    q=rz(yaw)
    p=V((x,n,z))
    take('RailLattice',p+V((0,0,h/2)),(w,.125,h),q)
    for k in (0,h):box(p+V((0,0,k)),(w+.033,.14,.13),m,q)
    for s in S:box(p+q@V((s*w/2,0,h*.5)),(.163,.147,h),m,q)
    count=max(1,round(w/1.68))
    for i in range(count):
        xx=(i/count-.5)*w
        for s in S:beam(p+q@V((xx,.0,h*.5+s*(h-.07)*.5)),p+q@V((xx+w/count,0,h*.5-s*(h-.07)*.5)),.053,m)
def north():
    section('13 | Last train window')
    new('WardNorth_Cables',(130.,156.,13.))
    edge((131.46,130.935,10.298),(137.64,130.935,10.298))
    edge((131.46,135.076,12.543),(137.64,135.076,12.543))
    for x in (131.435,137.654):
        for j in range(3):box((x,134.813,11.013+.377*j),(.317,.148,.067),MINT)
    bent_sign(134.44,134.717,11.465,5.364,.913,'观 景 窗    ↑',BLUE,0,CHALK)
    ramp((129.,157.,12.5),(129.,160.33,13.55),4.12,'p839595',PEACOCK,True)
    edge((126.94,160.3,13.567),(131.06,160.3,13.567))
    deck(129.,167.922,14.103,4.12,6.156,'p829496',BLUE,.61)
    edge((126.94,164.89,14.124),(131.06,164.89,14.124))
    for s in S:
        cast_post(129.+s*1.632,168.021,13.493,r=.237)
        beam((129.+s*1.024,157.,10.754),(129.+s*1.024,160.164,13.026),.192,DRAB)
        box((129.+s*1.38,154.73,12.539),(.094,4.12,.016),BELL)
    for x in (119.71,136.619):
        floorbox('Louvers',x,173.6,3.14,3.89,14.9,16.478,'p586466')
        for j in range(5):box((x,171.598,15.236+j*.203),(2.837,.108,.079),NICKEL)
        ring((x,173.6,16.5),1.28,.107,.079,BELL,16)
        cyl((x,173.6,16.504),1.18,.047,BLUE,16)
        for j in range(9):
            a=tau*j/9
            box((x+.627*cos(a),173.6+.627*sin(a),16.579),(.96,.27,.071),DRAB,rz(a+.21))
    finish()
    new('WardNorth_Window',(127.,187.,16.))
    # Salvaged clerestory cross-section framing the railway over the lake.
    for s in S:
        x=127.+s*6.682
        for n in (184.037,191.677):
            cast_post(x,n,4.473,14.9,.227,PEACOCK)
            box((x,n,18.897),(.592,.593,.171),BELL)
            beam((x,n,17.412),(x-1.991*s,n,19.021),.157,BLUE)
        grill(x,187.856,14.91,7.48,.911,pi*.5,PEACOCK)
        bench(x-s*1.081,188.624,14.919,pi*s*.5)
        postlamp(x+s*1.559,191.639,14.922,0.,2.93,PINE)
        for n in (185.008,190.644):cyl((x,n,16.042),.278,.061,BELL,12)
    for s in S:
        a=(127.+s*7.31,187.887,19.439);b=(127.,187.887,20.887)
        ramp(a,b,8.672,GLASS,BLUE,False,False,'Canopy',.23)
        for n in (183.51,185.616,187.887,190.128,192.244):
            beam((a[0],n,19.481),(b[0],n,20.927),.074,PEACOCK)
            if n in (183.51,192.244):beam((a[0],n,19.106),(b[0],n,20.563),.198,DRAB)
    block('Header',(127.,183.947,19.176),(13.778,.473,.914),BLUE)
    letters((127.,183.671,19.144),'北 岸   ·   车 窗',6.76,.592,HALO)
    letters((127.,184.192,19.144),'观 景   ／   末 班 车',6.775,.59,CHALK,pi)
    # Narrow station approach flag: lit only while a real local train
    # is crossing the observer's field. No prompt or extra collectible.
    for xx in (124.923,126.676):
        beam((xx,191.918,19.84),(xx,194.29,19.73),.119,DRAB)
        pole((xx,193.91,19.74),(xx,193.91,18.747),.039,BELL)
        beam((xx,192.18,19.91),(xx,193.85,18.828),.064,PEACOCK)
    a=.181;q=rz(a)
    p=V((125.79,193.91,18.427))
    box(p,(2.53,.198,.731),PINE,q,.06)
    for v in (-1,1):
        box(p+q@V((0,-.093,.298*v)),(2.32,.063,.026),BELL,q)
        box(p+q@V((.924*v,-.122,0)),(.294,.08,.197),BLUE,q)
    letters(p+q@V((0,-.106,0)),'来  车',1.58,.428,'8c7958',a)
    finish()
    new('Moving_Inbound',p)
    letters(p+q@V((0,-.117,0)),'来  车',1.58,.428,SUN,a)
    for v in (-1,1):box(p+q@V((.924*v,-.166,0)),(.217,.02,.122),HALO,q)
    finish()
    new('WardNorth_Threads',(127.,188.,14.9))
    witness(127,188,14.919,.617)
    for shift in (-3.,3.):box((127.+shift,187.84,14.938),(.061,7.27,.018),BELL)
    finish()
    new('WardNorth_Transfer',(142.,177.,14.))
    for x,z in [(139.43,14.932),(145.57,13.733)]:edge((x,181.49,z),(x,186.97,z))
    footbridge((139.5,176.58,14.9),(145.5,176.58,13.7),3.81,'p648492',PINE)
    for s in S:block('Upright',(142.5,176.58+s*1.718,15.757),(.329,.361,2.909),PINE)
    block('Shutter',(142.5,176.58,16.304),(.354,3.435,1.465),BLUE)
    for s in S:bent_sign(142.5+s*.23,176.58,16.423,2.671,.716,'低 桥',BLUE,s*pi*.5,CHALK)
    box((142.5,176.58,15.649),(.384,3.523,.121),WARM)
    for y in (176.58-1.361,176.58+1.361):
        beam((139.5,y,12.233),(142.51,y,13.538),.213,PEACOCK)
        beam((145.5,y,12.042),(142.51,y,13.538),.213,PEACOCK)
    wing(154.,168.447,13.721,pi,1.13)
    edge((151.286,166.532,13.73),(156.71,166.532,13.73),TANGERINE)
    finish()
    new('WardNorth_ShoreStair',(174.,178.,6.))
    ramp((175.46,156.,0.),(175.46,179.,8.4),3.989,OLD,PEACOCK,True)
    deck(176.433,181.,8.4,6.134,4.0,OLD,PINE)
    ramp((175.46,183.,8.4),(175.46,190.08,12.4),3.989,OLD,PINE,True)
    deck(173.972,191.647,12.4,6.944,3.134,'p5f8481',PINE)
    for u,v,h in [(175.46,177.,7.25),(175.46,182.,7.85),(172.424,191.633,11.85),(176.702,191.633,11.85)]:
        cast_post(u,v,h,r=.313)
    bent_sign(173.994,189.942,12.094,5.192,.694,'北 岸  ←',BLUE,0,CHALK)
    edge((170.439,189.912,13.743),(170.439,193.021,13.743))
    finish()

