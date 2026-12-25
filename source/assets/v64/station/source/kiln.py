"""Return loop through the factory's five sawtooth roofs."""
from ring_kit import *
from math import atan

def kiln():
    section("14 | Return of the furnace roofs")
    new('Kiln_Welcome',(-164.,-18.,4.6))
    ramp((-156.,-17.881,0.),(-178.,-17.881,10.3),3.615,'p957b6d',CLAY,True)
    for t in S:
        yy=-17.881+t*2.377
        cast_post(-159.72,yy,6.847,r=.236,mat=CLAY)
        beam((-159.72,yy,4.57),(-159.72,yy-t*1.42,6.547),.156,BLUE)
        for x in (-167.,-175.):cast_post(x,-17.881+1.247*t,(-x-156.)*.46818-.393,r=.212,mat=BLUE)
    block('Header',(-159.72,-17.881,6.338),(.581,5.433,1.118),CLAY)
    letters((-159.411,-17.881,6.373),'红炉厂  ·  屋脊',4.769,.64,HALO,pi/2)
    letters((-160.02,-17.881,6.373),'云台  ／  南广场',4.718,.609,CHALK,-pi/2)
    for j in range(3):
        for side in S:line((-151.-j*1.211,-17.881+side*.71,.054),(-151.46-j*1.211,-17.881,.054),.087,STRAW)
    finish()
    new('Kiln_HeatReturn',(-178.,-2.,12.))
    ramp((-181.,-5.5,10.3),(-181.,5.,14.6),3.711,'p986846',BLUE,True)
    deck(-177.25,7.295,14.6,11.6,4.59,'p976648',CLAY)
    for x in (-182.43,-172.18):cast_post(x,7.28,14.05,r=.387,mat=CLAY)
    ramp((-185.74,9.699,12.),(-185.74,6.21,13.56),3.22,'p986846',CLAY,True)
    footbridge((-185.74,6.21,13.56),(-183.05,6.21,14.6),2.398,'p986846',BLUE)
    for sign in S:
        j=sign*1.042
        beam((-181.+j,-5.5,8.155),(-181.+j,3.,13.309),.241,DRAB)
        box((-181.+j,-7.78,10.342),(.072,4.314,.022),BELL)
    edge((-174.51,9.54,14.628),(-171.539,9.54,14.628))
    edge((-173.98,13.044,15.477),(-166.319,13.044,15.477))
    bent_sign(-181.,9.772,13.343,3.717,1.091,'炉 顶  ↖',CLAY,pi,CHALK)
    finish()
    for j in range(3):
        n=20.44+30.*j;x=-164.
        new("Kiln_Services%d"%j,(x,n,17.))
        # Leave the two gutters open; the scanner is never a forced path.
        a=atan(3.71/15.);q=rx(a)
        for s in S:
            xx=x+7.81*s
            for u in (0,.584):
                beam((xx+s*u,n-7.121,15.626),(xx+s*u,n+7.,19.117),.154,COPPER)
                for v in (-5.,-2.5,0.,2.5,5.):box((xx+s*u,n+v,17.373+v*3.71/15.),(.258,.177,.243),DRAB,q)
            for yy in (n-(1.516 if j==0 and s<0 else 3.625),n+1.836):
                z=15.42+(yy-(13.+j*30.))*3.71/15.
                if s<0 and j==2:continue
                p=V((xx-s*1.847,yy,z))
                block("RoofExtract",p+q@V((0.,0.,.272)),(1.386,1.716,.544),'p546368',q,.065)
                for k in range(-3,4):box(p+q@V((0,.211*k,.558)),(1.07,.097,.031),NICKEL,q)
                for sign in S:box(p+q@V((sign*.581,0.,.57)),(.074,1.63,.054),BELL,q)
        if j<2:
            p=V((x,n,15.42+(n-13.-30.*j)*3.71/15.))
            for sign in S:
                dx=sign*3.477
                block('Upright',p+q@V((dx,0.,1.583)),(.327,.397,3.166),CLAY,q)
                for dz in (1.083,1.536,2.473):box(p+q@V((dx,0.,dz)),(.366,.458,.092),BELL,q)
            block('Shutter',p+q@V((0.,0.,2.154)),(6.723,.419,1.684),BLUE,q)
            for s in S:
                v=p+q@V((0.,.278*s,2.155))
                bent_sign(v.x,v.y+.129*s,v.z-.065,4.558,.928,'低 梁   ·   '+str(j+1),BLUE,pi if s>0 else 0.,CHALK)
            box(p+q@V((0.,0.,1.367)),(6.73,.442,.094),WARM,q)
        finish()

    new('Kiln_Dial',(-164.,82.5,17.77))
    q=rx(atan(3.71/15.))
    z=15.42+(82.5-73.)*3.71/15.
    p=V((-164.,82.5,z))
    for s in S:
        xx=-164.+s*1.193
        box((xx,82.5,z+.056),(.077,1.915,.033),BELL,q)
        for k in S:box((xx-s*.246,82.5+k*.886,z+.057+k*.218),(.539,.082,.03),BELL,q)
    ring(p+q@V((0,0,.044)),.421,.055,.021,CANVAS,16,q)
    x=-167.884;y=85.64
    base=15.42+(y-73.)*3.71/15.
    cast_post(x,y,2.917,base,.164,DRAB)
    for level in (base+2.001,base+2.382,base+2.811):cyl((x,y,level),.252,.116,BELL)
    finish()
    new('Moving_Cups',(x,y,base+2.89))
    cyl((x,y,base+2.89),.189,.522,PINE)
    for k in range(3):
        a=tau*k/3
        b=V((x+1.414*cos(a),y+1.414*sin(a),base+2.937))
        pole((x,y,base+2.937),b,.043,DRAB)
        lathe(b,[(-.299,.076),(-.186,.217),(0,.316),(.104,.316),(.104,.27),(-.107,.193)],COPPER,10,rz(a)@rx(pi/2),False)
        ring(b+rz(a)@V((0,-.094,0)),.313,.031,.053,WARM,10,rz(a)@rx(pi/2))
    finish()
    new('Kiln_Wing',(-171.811,84.,18.22))
    q=rx(atan(3.71/15.));p=V((-172.2,84.,15.42+11.*3.71/15.))
    for s in S:
        for j in range(2):
            for k in range(6):
                def at(t):return p+q@V((-.68*t+.412*j,s*(.084+1.684*t-.221*j*t),.037))
                line(at(k/6),at((k+1)/6),.127-.008*k,TANGERINE)
    beam((-174.184,81.29,17.531),(-174.184,86.8,18.871),.092,TANGERINE)
    finish()

    new('Kiln_ShiftWalk',(-163.,66.,19.21))
    footbridge((-153.753,67.32,17.727),(-132.247,67.32,17.727),3.311,'p8b6753',BLUE)
    for x in (-154.849,-131.151):
        for n in (65.612,69.028):box((x,n,17.735+(n-67.32)*.247),(.862,.135,.089),BELL)
    for s in S:
        p1=V((-153.55,67.32+s*1.611,17.184))
        p2=V((-132.45,67.32+s*1.611,17.184))
        for j in range(7):
            a=p1.lerp(p2,j/7);b=p1.lerp(p2,(j+1)/7)
            pole(a,b,.136,COPPER)
            ring(a,.161,.049,.081,NICKEL,8,ry(pi/2))
    finish()
    new('Kiln_Bypass',(-110.5,46.,15.))
    ramp((-110.031,37.5,10.9),(-110.031,50.25,17.61),3.063,'p8e6a51',CLAY,True)
    deck(-110.036,52.227,17.61,3.128,3.954,'p866854',CLAY)
    for sign in S:
        x=-110.031+sign*1.079
        cast_post(x,52.9,5.86,11.2,.137,BLUE)
    bent_sign(-110.025,49.878,16.723,2.881,.494,'红 炉  ／  屋 脊',CLAY,0,CHALK)
    finish()
    new('Kiln_BackLoop',(-193.,56.,13.5))
    footbridge((-192.,72.,12.2),(-192.,67.5,14.4),3.587,'p798184',DRAB)
    for x,z,n in [(-193.,14.4,40.5),(-193.,12.,35.5)]:
        edge((x-2.321,n+(.05 if n>40 else -.05),z+.029),(x+2.321,n+(.05 if n>40 else -.05),z+.029))
    footbridge((-189.,6.5,12.),(-189.,-5.5,10.3),3.357,'p88837b',PEACOCK)
    finish()
