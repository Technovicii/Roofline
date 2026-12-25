"""The festival strand: direct passive access, or a powered ascent."""
from ring_kit import *
from north_window import witness,postlamp

def south():
    section('15 | Lights along the sill')
    new('Sill_Abutment',(-18.,-179.,6.492))
    ramp((-21.,-165.75,0.),(-21.,-188.,10.2),4.568,'cbaad9c',PINE,True)
    for s in S:
        for n in (-176.17,-184.96):cast_post(-21.+s*1.74,n,(-n-165.75)*10.2/22.25-.392,r=.231,mat=DRAB)
    deck(-14.29,-185.938,10.2,6.12,4.124,'p807e71',PINE)
    footbridge((-11.23,-185.593,10.2),(-3.78,-185.593,10.2),3.14,OLD,PINE)
    deck(.859,-184.106,10.2,9.278,6.724,'p6e8586',PINE)
    for x in (-3.18,4.898):
        for n in (-181.51,-186.71):cast_post(x,n,9.65,r=.302)
    for x in (-15.915,-12.665):cast_post(x,-185.042,9.65,r=.281)
    for x in (-23.811,-18.189):cast_post(x,-171.112,6.202,r=.22,mat=PINE)
    block('Header',(-21.,-171.112,6.104),(6.533,.426,.91),BLUE)
    letters((-21.,-170.879,6.118),'南 岸  ·  灯 廊',5.825,.616,CHALK,pi)
    bent_sign(.638,-180.553,9.173,7.016,1.458,'落 台     ／     灯 廊',BLUE,pi,CHALK)
    edge((-3.621,-180.82,10.245),(5.31,-180.82,10.245))
    edge((.122,-187.581,12.341),(5.447,-187.581,12.341))
    finish()
    new('Sill_Counterweight',(28.,-201.36,13.55))
    deck(26.5,-201.14,13.893,4.98,4.173,'p907361',CLAY,.783)
    for s in S:
        n=-201.14+s*2.397
        cast_post(26.5,n,17.611,r=.197,mat=DRAB)
        box((26.5,n,14.134),(.477,.517,.497),BELL)
        pole((26.5,n,17.586),(26.5,-201.14+s*1.088,18.712),.159,BLUE)
        for x in (24.325,28.675):pole((26.5,n,17.11),(x,-201.14+s*2.078,13.459),.056,DRAB)
    block('Beam',(26.5,-201.14,18.713),(.41,3.47,.36),PINE)
    bent_sign(26.184,-201.14,18.411,3.648,.63,'提 货 臂',BLUE,-pi*.5,CHALK)
    edge((24.062,-203.113,13.921),(24.062,-199.15,13.921))
    edge((29.069,-203.113,15.237),(29.069,-199.15,15.237))
    for i in range(3):
        for x,z in [(24.458,13.938),(28.137,13.938)]:
            box((x+.193*i,-201.14,z),(.073,2.915,.022),STRAW,rz(.1))
    finish()
    new('Sill_Ribbon',(56.,-201.36,16.75))
    deck(57.559,-201.432,15.576,1.872,4.127,'p947462',PINE,.661)
    for t in S:pole((58.513,-201.432+t*1.83,13.62),(56.815,-201.432+t*1.83,14.941),.143,BLUE)
    edge((52.913,-203.526,15.241),(52.913,-199.437,15.241))
    edge((56.667,-203.427,15.617),(56.667,-199.437,15.617))
    edge((58.595,-203.52,17.544),(58.595,-199.43,17.544))
    for x in (42.25,70.74):
        base=15.2 if x<45 else 17.5
        yy=-197.592 if x<45 else -197.641
        transom(x,yy,base+1.228,5.511,1.35,Q,BLUE,GLASS,True)
        box((x,yy-.107,base+2.117),(5.951,.306,.128),PEACOCK)
        for j in S:box((x+j*3.037,yy+.012,base+1.121),(.258,.144,2.21),DRAB)
    wing(75.518,-188.921,17.541,-.293,1.29)
    edge((73.183,-187.07,17.541),(77.976,-187.07,17.541),TANGERINE)
    edge((76.632,-172.473,12.931),(87.48,-172.473,12.931))
    wing(53.391,-161.89,10.835,pi*.5,1.07)
    finish()
    new('Sill_FarLanterns',(70.,-201.68,19.38))
    witness(70.,-201.5,17.535,1.931)
    for x in (62.33,79.34):
        cast_post(x,-204.233,5.929,17.5,.148,PINE)
        ring((x,-204.233,23.313),.318,.042,.162,BELL,12)
        cyl((x,-204.233,23.521),.176,.206,HALO,12)
        box((x,-204.083,19.189),(.183,.087,.432),STRAW)
    def wire(t):return V((62.33+t*17.01,-204.233,23.173-5.43*t*(1.-t)))
    for j in range(14):pole(wire(j/14.),wire((j+1)/14.),.048,PINE,6)
    finish()
    # Nested paper shades. The ribs and tassels remain readable after
    # the restoration, and the internal paper is carried by the same pivot.
    for j in range(1,12):
        u=wire(j/12.)
        new("Moving_Shore%02d"%j,u)
        pole(u,u-V((0,0,.378)),.021,BELL)
        for h,r in ((.377,.242),(1.061,.224)):cyl(u-V((0,0,h)),r,.062,BELL,8)
        lathe(u,[(-1.036,.226),(-.879,.296),(-.519,.296),(-.403,.226)],'gb15441' if j%3 else 'ga96543',10)
        for a in range(5):
            angle=a*tau/5.+.175
            v=u+V((.309*cos(angle),.309*sin(angle),0))
            pole(v-V((0.,0.,.893)),v-V((0.,0.,.514)),.017,CLAY,5)
            for z,other in ((.418,.514),(1.031,.893)):
                pole(u+V((.239*cos(angle),.239*sin(angle),-z)),v-V((0,0,other)),.017,CLAY,5)
        for h in (.539,.872):ring(u-V((0,0,h)),.322,.031,.038,BELL,10)
        for t in (-1,0,1):
            base=u+V((t*.072,0.,-1.07))
            pole(base,base+V((t*.023,0.,-.291+.085*abs(t))),.032,VERMILION)
        finish()
        new("Moving_Inlay%02d"%j,u)
        lathe(u,[(-1.032,.236),(-.879,.304),(-.519,.304),(-.414,.236)],SUN if j%3 else HALO,10)
        finish()
    new('Sill_Preview',(98.,-189.,12.))
    footbridge((81.5,-192.563,17.5),(88.5,-192.563,13.1),3.39,'p8e7967',PINE)
    for s in S:postlamp(92.049,-195.82+s*6.38,13.1,pi*.5,2.064)
    ramp((105.,-187.5,13.1),(105.,-177.5,14.7),3.632,OLD,PINE)
    finish()
    new('Sill_Down', (111.,-151.,9.))
    ramp((114.,-152.5,14.7),(114.,-143.27,9.671),3.668,'p6c8d91',PINE,True)
    deck(114.,-141.05,9.671,4.721,4.44,'p84908a',BLUE)
    for x in (112.27,115.73):cast_post(x,-140.171,9.121,r=.318)
    ramp((114.,-138.83,9.671),(114.,-119.7,0),3.668,OLD,PINE,True)
    finish()
